extends Node

signal horde_started(count: int)

const Pacing = preload("res://scripts/horde_pacing.gd")
const CryptPacing = preload("res://scripts/royal_crypt_pacing.gd")
const COLOSSUS = preload("res://scences/game_object/colossus_enemy/colossus_enemy.tscn")
const PHARAOH = preload("res://scences/game_object/pharaoh_enemy/pharaoh_enemy.tscn")
const WRAITH = preload("res://scences/game_object/wraith_enemy/wraith_enemy.tscn")
const MUMMY = preload("res://scences/game_object/mummy_enemy/mummy_enemy.tscn")
const SPAWN_RADIUS = 380.0
const MIN_SPAWN_DISTANCE = 155.0
const EDGE_MARGIN = 28.0
const RECYCLE_DISTANCE = 420.0

@export var basic_enemy_scene: PackedScene
@export var wizard_enemy_scene: PackedScene
@export var brute_enemy_scene: PackedScene
@export var arena_time_manager: Node

@onready var timer = $Timer

var enemy_table = WeightedTable.new()
var current_weights := Vector3i.ZERO
var current_mummy_weight := 0
var pressure_rng := RandomNumberGenerator.new()
var last_heading := Vector2.RIGHT
var wave_heading := Vector2.RIGHT
var wave_index := 0
var wave_pending := 0
var wave_member_index := 0
var wave_spawn_at := 0.0
var horde_arrivals := 0
var recycled_count := 0
var spawning_stopped := false
var boss_spawned := false
var wraith_rng := RandomNumberGenerator.new()
var wraith_spawn_at := 0.0
var player_target: CharacterBody2D
var crypt: RoyalCryptArena
var pacing = Pacing


func _ready() -> void:
	# Separate positional rolls from the weighted upgrade/enemy selections.
	pressure_rng.seed = randi()
	wraith_rng.seed = pressure_rng.seed ^ 5179
	wraith_spawn_at = wraith_rng.randf_range(45.0, 60.0)
	update_enemy_table(Vector3i(100, 0, 0))
	timer.timeout.connect(on_timer_timeout)


func configure_crypt(arena: RoyalCryptArena) -> void:
	crypt = arena
	pacing = CryptPacing
	var interval: Vector2 = CryptPacing.WRAITH_FIRST_RANGE
	wraith_spawn_at = wraith_rng.randf_range(interval.x, interval.y)


func get_player() -> CharacterBody2D:
	if not is_instance_valid(player_target):
		player_target = get_tree().get_first_node_in_group("player") as CharacterBody2D
	return player_target


func stop_spawning():
	spawning_stopped = true
	wave_pending = 0
	timer.stop()
	if is_instance_valid(crypt):
		crypt.clear_warning()


func spawn_boss() -> CharacterBody2D:
	# This is the single exception to the ordinary spawn cutoff.
	if not spawning_stopped or boss_spawned:
		return null
	var player := get_player()
	if player == null:
		return null
	var spot = crypt.pick_boss_spawn(player) if is_instance_valid(crypt) else find_boss_position(player)
	if spot == null:
		return null
	var boss_scene := PHARAOH if is_instance_valid(crypt) else COLOSSUS
	var boss = boss_scene.instantiate() as CharacterBody2D
	var layer = get_tree().get_first_node_in_group("entities_layer") as Node2D
	boss.position = layer.to_local(spot)
	layer.add_child(boss)
	boss_spawned = true
	if is_instance_valid(crypt):
		crypt.record_arrival(boss)
	return boss


func find_boss_position(player: Node2D):
	var space = player.get_world_2d().direct_space_state
	var view = get_viewport().get_visible_rect().grow(-30)
	var transform = get_viewport().canvas_transform
	var footprint := CircleShape2D.new()
	footprint.radius = 25.0
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = footprint
	query.collision_mask = 1 | 8
	# Prefer a visible entrance, safely beyond the slam radius. Fall back outside view.
	for visible_first in [true, false]:
		for radius in [180.0, 220.0, 270.0, 340.0, 400.0]:
			for i in 24:
				var direction = Vector2.RIGHT.rotated(last_heading.angle() + i * TAU / 24.0)
				var point = player.global_position + direction * radius
				if visible_first and not view.has_point(transform * point):
					continue
				var ray = PhysicsRayQueryParameters2D.create(player.global_position, point, 1)
				if not space.intersect_ray(ray).is_empty():
					continue
				query.transform = Transform2D(0, point + Vector2.UP * 12)
				if space.intersect_shape(query, 1).is_empty():
					return point
	return null


func _process(_delta: float) -> void:
	if spawning_stopped:
		return
	var player := get_player()
	if player == null or arena_time_manager.timer.is_stopped():
		return

	var movement = player.get_movement_vector()
	if movement.length_squared() > 0:
		last_heading = movement.normalized()
	elif player.velocity.length_squared() > 16:
		last_heading = player.velocity.normalized()

	var elapsed: float = arena_time_manager.get_time_elapsed()
	if elapsed >= arena_time_manager.timer.wait_time:
		return
	if wave_index < pacing.WAVE_TIMES.size() and elapsed >= pacing.WAVE_TIMES[wave_index]:
		wave_pending = pacing.WAVE_SIZES[wave_index]
		wave_member_index = 0
		wave_index += 1
		wave_spawn_at = elapsed
		if is_instance_valid(crypt):
			crypt.warn_horde(elapsed)
			wave_spawn_at += CryptPacing.WAVE_WARNING_DELAY
		wave_heading = last_heading
		horde_started.emit(wave_pending)

	if wave_pending <= 0:
		try_spawn_wraith(player, elapsed)
		return
	if elapsed < wave_spawn_at:
		return

	# Meter arrivals. Outdoor flanks leave a rear lane; indoor hordes use announced doors.
	var group_size = mini(pacing.WAVE_GROUP_SIZE, wave_pending)
	var enemies := living_enemies()
	for i in group_size:
		var angle = [0.0, -PI / 2.0, PI / 2.0][wave_member_index % 3]
		if spawn_or_recycle(player, elapsed, true, wave_heading.rotated(angle), enemies, true):
			horde_arrivals += 1
		wave_member_index += 1
	# A blocked door consumes its scheduled attempt, so crowds never pile up in a queue.
	wave_pending -= group_size
	var group_interval: float = pacing.WAVE_GROUP_INTERVAL
	if is_instance_valid(crypt) and crypt.wave_doors.size() == 2:
		# Two doorways need a little longer to release each group without crowding.
		group_interval = CryptPacing.TWO_DOOR_GROUP_INTERVAL
	wave_spawn_at = elapsed + group_interval


func try_spawn_wraith(player: Node2D, elapsed: float):
	if spawning_stopped or elapsed < wraith_spawn_at or elapsed >= arena_time_manager.timer.wait_time:
		return
	var enemies = living_enemies()
	var heading = last_heading.rotated(wraith_rng.randf_range(-PI, PI))
	var spot = crypt.pick_spawn(player, enemies, elapsed, false, 0) if is_instance_valid(crypt) else pick_edge_position(player, heading, enemies)
	if spot == null and not is_instance_valid(crypt):
		spot = get_spawn_position(player, enemies)
	if spot == null:
		wraith_spawn_at = elapsed + 1.0
		return
	var wraith := WRAITH.instantiate() as EnemyBody
	var layer = get_tree().get_first_node_in_group("entities_layer") as Node2D
	wraith.position = layer.to_local(spot)
	wraith_spawn_at = INF
	layer.add_child(wraith)
	if is_instance_valid(crypt):
		crypt.record_arrival(wraith)
	wraith.health_component.died.connect(schedule_next_wraith)


func schedule_next_wraith():
	var interval := CryptPacing.WRAITH_REPEAT_RANGE if is_instance_valid(crypt) else Vector2(18.0, 30.0)
	wraith_spawn_at = arena_time_manager.get_time_elapsed() + wraith_rng.randf_range(interval.x, interval.y)


func get_spawn_weights(elapsed: float, wizard_alive: int, brute_alive: int) -> Vector3i:
	if is_instance_valid(crypt):
		return CryptPacing.enemy_weights(elapsed, wizard_alive, brute_alive)
	# Basic / wizard / brute, with progressively tougher mixes.
	var weights := Vector3i(100, 0, 0)
	if elapsed >= 225:
		weights = Vector3i(40, 40, 20)
	elif elapsed >= 150:
		weights = Vector3i(45, 35, 20)
	elif elapsed >= 90:
		weights = Vector3i(55, 30, 15)
	elif elapsed >= 45:
		weights = Vector3i(65, 25, 10)
	elif elapsed >= 20:
		weights = Vector3i(80, 20, 0)

	var wizard_limit = 20 if elapsed < 90 else (30 if elapsed < 150 else 35)
	var brute_limit = 8 if elapsed < 90 else (12 if elapsed < 150 else (16 if elapsed < 225 else 20))
	if wizard_alive >= wizard_limit:
		weights.x += weights.y
		weights.y = 0
	if brute_alive >= brute_limit:
		weights.x += weights.z
		weights.z = 0
	return weights


func update_enemy_table(weights: Vector3i, mummy_weight := 0) -> void:
	if current_weights == weights and current_mummy_weight == mummy_weight:
		return
	current_weights = weights
	current_mummy_weight = mummy_weight
	weights.x -= mummy_weight
	enemy_table.clear()
	var scenes = [basic_enemy_scene, wizard_enemy_scene, brute_enemy_scene]
	for i in 3:
		if weights[i] > 0:
			enemy_table.add_item(scenes[i], weights[i])
	if mummy_weight > 0:
		enemy_table.add_item(MUMMY, mummy_weight)


func living_enemies() -> Array[Node]:
	var living: Array[Node] = []
	for enemy: EnemyBody in get_tree().get_nodes_in_group("enemy"):
		if enemy.is_alive():
			living.append(enemy)
	return living


func has_living_enemies() -> bool:
	for enemy: EnemyBody in get_tree().get_nodes_in_group("enemy"):
		if enemy.is_alive():
			return true
	return false


func count_tough_enemies() -> Vector2i:
	return tough_counts(living_enemies())


func tough_counts(enemies: Array[Node]) -> Vector2i:
	var living := Vector2i.ZERO
	for enemy in enemies:
		if enemy.scene_file_path == wizard_enemy_scene.resource_path:
			living.x += 1
		elif enemy.scene_file_path == brute_enemy_scene.resource_path:
			living.y += 1
	return living


func screen_counts(player: Node2D, enemies: Array[Node]) -> Vector2i:
	var view = get_viewport().get_visible_rect()
	var transform = get_viewport().canvas_transform
	var counts := Vector2i.ZERO
	for enemy in enemies:
		if view.has_point(transform * enemy.global_position):
			counts.x += 1
		if player.global_position.distance_squared_to(enemy.global_position) <= 22500:
			counts.y += 1
	return counts


func on_timer_timeout() -> void:
	if spawning_stopped or arena_time_manager.timer.is_stopped():
		return
	var player := get_player()
	if player == null:
		return
	var elapsed: float = arena_time_manager.get_time_elapsed()
	var enemies = living_enemies()
	var counts = screen_counts(player, enemies)
	var pressure: int = enemies.size() if is_instance_valid(crypt) else counts.x
	var interval: float = pacing.spawn_interval(elapsed, pressure, counts.y)
	timer.start(interval)

	var flank = elapsed >= 30 and pressure_rng.randf() < pacing.flank_chance(elapsed)
	var direction = last_heading.rotated(pressure_rng.randf_range(-1.25, 1.25))
	spawn_or_recycle(player, elapsed, flank, direction, enemies)


func valid_spawn(player: Node2D, point: Vector2, enemies: Array[Node], leave_rear_open: bool = false) -> bool:
	var view = get_viewport().get_visible_rect()
	var transform = get_viewport().canvas_transform
	if view.grow(6.0).has_point(transform * point):
		return false
	var offset = point - player.global_position
	if offset.length_squared() < MIN_SPAWN_DISTANCE * MIN_SPAWN_DISTANCE:
		return false
	if leave_rear_open and offset.normalized().dot(wave_heading) < -0.25:
		return false
	var query = PhysicsRayQueryParameters2D.create(player.global_position, point, 1)
	if not player.get_world_2d().direct_space_state.intersect_ray(query).is_empty():
		return false
	for enemy in enemies:
		if enemy.global_position.distance_squared_to(point) < 400:
			return false
	return true


func pick_edge_position(player: Node2D, desired: Vector2, enemies: Array[Node], leave_rear_open: bool = false):
	var viewport = get_viewport().get_visible_rect()
	var transform = get_viewport().canvas_transform
	var origin = transform * player.global_position
	var expanded = viewport.grow(EDGE_MARGIN)
	for attempt in 14:
		var jitter = pressure_rng.randf_range(-0.50, 0.50)
		if attempt >= 8:
			jitter += pressure_rng.randf_range(-1.2, 1.2)
		var direction = desired.rotated(jitter).normalized()
		var tx = INF
		var ty = INF
		if direction.x > 0.001:
			tx = (expanded.end.x - origin.x) / direction.x
		elif direction.x < -0.001:
			tx = (expanded.position.x - origin.x) / direction.x
		if direction.y > 0.001:
			ty = (expanded.end.y - origin.y) / direction.y
		elif direction.y < -0.001:
			ty = (expanded.position.y - origin.y) / direction.y
		var distance = minf(tx, ty)
		if distance <= 0 or distance == INF:
			continue
		var point = transform.affine_inverse() * (origin + direction * distance)
		if valid_spawn(player, point, enemies, leave_rear_open):
			return point
	return null


func get_spawn_position(player: Node2D, enemies: Array[Node], leave_rear_open: bool = false):
	# Regular radial spawns remain available if a particular edge is blocked.
	var direction = Vector2.RIGHT.rotated(randf_range(0, TAU))
	for i in 8:
		var point = player.global_position + direction * SPAWN_RADIUS
		if valid_spawn(player, point, enemies, leave_rear_open):
			return point
		direction = direction.rotated(PI / 2.0 if i != 3 else PI / 4.0)
	# Never put an enemy inside the visible arena or behind a blocked wall just to make a spawn.
	return null


func try_recycle(player: Node2D, enemies: Array[Node], direction: Vector2, leave_rear_open: bool) -> bool:
	# Only recycle enemies far outside the player's view, keeping current HP/type.
	var view = get_viewport().get_visible_rect().grow(120)
	var transform = get_viewport().canvas_transform
	var farthest = RECYCLE_DISTANCE * RECYCLE_DISTANCE
	var candidate: EnemyBody
	for enemy in enemies:
		if enemy.scene_file_path == WRAITH.resource_path or view.has_point(transform * enemy.global_position):
			continue
		var distance = enemy.global_position.distance_squared_to(player.global_position)
		if distance > farthest:
			farthest = distance
			candidate = enemy
	if candidate == null:
		return false
	var spot = pick_edge_position(player, direction, enemies, leave_rear_open)
	if spot == null:
		return false
	candidate.global_position = spot
	candidate.velocity = Vector2.ZERO
	candidate.velocity_component.velocity = Vector2.ZERO
	recycled_count += 1
	return true


func spawn_or_recycle(player: Node2D, elapsed: float, flank: bool, direction: Vector2, enemies: Array[Node], leave_rear_open: bool = false) -> bool:
	if spawning_stopped or elapsed >= arena_time_manager.timer.wait_time:
		return false
	if (is_instance_valid(crypt) or elapsed >= 30.0) and enemies.size() >= pacing.population_cap(elapsed):
		# If there is no eligible off-screen enemy, wait instead of adding to the backlog.
		# Indoor crowds stay physically present; never teleport them to another door.
		return false if is_instance_valid(crypt) else try_recycle(player, enemies, direction, leave_rear_open)

	var spot = null
	if is_instance_valid(crypt):
		spot = crypt.pick_spawn(player, enemies, elapsed, leave_rear_open, wave_member_index)
	else:
		spot = pick_edge_position(player, direction, enemies, leave_rear_open) if flank else null
		if spot == null:
			spot = get_spawn_position(player, enemies, leave_rear_open)
	if spot == null:
		return false

	var tough = tough_counts(enemies)
	var mummy_weight := 0
	if is_instance_valid(crypt):
		var mummy_alive := 0
		for enemy in enemies:
			if enemy.scene_file_path == MUMMY.resource_path:
				mummy_alive += 1
		mummy_weight = CryptPacing.mummy_weight(elapsed, mummy_alive)
	update_enemy_table(get_spawn_weights(elapsed, tough.x, tough.y), mummy_weight)
	var enemy_scene = enemy_table.pick_item()
	var enemy = enemy_scene.instantiate() as Node2D
	var layer = get_tree().get_first_node_in_group("entities_layer") as Node2D
	enemy.position = layer.to_local(spot)
	layer.add_child(enemy)
	enemies.append(enemy)
	if is_instance_valid(crypt):
		crypt.record_arrival(enemy)
	return true
