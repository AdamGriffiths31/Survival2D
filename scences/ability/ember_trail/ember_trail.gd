extends Node2D
## A single floor effect: distance-based embers, one burn per foe per pulse.

const Stats = preload("res://scripts/combat_stats.gd")
const SPACING := 14.0
const PULSE_INTERVAL := 0.5
const TELEPORT_THRESHOLD := 48.0
const INK := Color("492837")
const HEAT := Color("f07a35")
const GOLD := Color("ffd173")
const HOT := Color("fff0b5")
var flame_edge := PackedVector2Array([Vector2(-6, 2), Vector2(-7, -2), Vector2(-5, -6), Vector2(-3, -4), Vector2(-1, -11), Vector2(2, -6), Vector2(4, -8), Vector2(6, -2), Vector2(5, 2), Vector2(1, 4), Vector2(-3, 4)])
var flame_body := PackedVector2Array([Vector2(-4, 1), Vector2(-5, -2), Vector2(-3, -4), Vector2(-1, -2), Vector2(0, -8), Vector2(2, -3), Vector2(4, -4), Vector2(4, 1), Vector2(1, 3), Vector2(-2, 3)])
var flame_heart := PackedVector2Array([Vector2(-2, 1), Vector2(-1, -2), Vector2(1, -5), Vector2(3, -1), Vector2(2, 2), Vector2(0, 2)])

@onready var player: Node2D = get_tree().get_first_node_in_group("player")
var damage := Stats.value("ember_damage")
var radius := Stats.EMBER_RADIUS
var lifetime := Stats.EMBER_LIFETIME
# Vector3 holds world x/y and the simulation time at which this patch expires.
var patches: Array[Vector3] = []
var elapsed := 0.0
var pulse_left := PULSE_INTERVAL
var last_position := Vector2.ZERO
var distance_left := SPACING
var field: Node2D


func _ready() -> void:
	last_position = player.global_position
	# One floor canvas below the actors, never a node or particle emitter per patch.
	var entities := get_tree().get_first_node_in_group("entities_layer")
	field = Node2D.new()
	field.name = "EmberTrailField"
	var arena := entities.get_parent()
	arena.add_child(field)
	arena.move_child(field, entities.get_index())
	field.draw.connect(draw_trail)
	GameEvents.ability_upgrade_added.connect(on_upgrade)


func _exit_tree() -> void:
	if is_instance_valid(field):
		field.queue_free()


func on_upgrade(upgrade: AbilityUpgrade, current: Dictionary) -> void:
	match upgrade.id:
		"ember_damage":
			damage = Stats.value(upgrade.id, Stats.rank(current, upgrade.id))
		"ember_wildfire":
			radius = Stats.EMBER_RADIUS * Stats.EMBER_WILDFIRE_SCALE
		"ember_lingering":
			lifetime = Stats.EMBER_LINGERING_LIFETIME


func _physics_process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	elapsed += delta
	var had_patches := not patches.is_empty()
	while not patches.is_empty() and patches[0].z <= elapsed:
		patches.pop_front()
	leave_trail(player.global_position)
	pulse_left -= delta
	if pulse_left <= 0.00001:
		pulse_left += PULSE_INTERVAL
		burn_enemies()
	if (had_patches or not patches.is_empty()) and is_instance_valid(field):
		field.queue_redraw()


func leave_trail(point: Vector2) -> void:
	var displacement := point - last_position
	var distance := displacement.length()
	if distance > TELEPORT_THRESHOLD:
		# A restart, spawn or teleport must not paint a line through the map.
		last_position = point
		distance_left = SPACING
		return
	if distance <= 0.00001:
		return
	var direction := displacement / distance
	while distance >= distance_left:
		var patch_point := last_position + direction * distance_left
		patches.append(Vector3(patch_point.x, patch_point.y, elapsed + lifetime))
		distance -= distance_left
		last_position = patch_point
		distance_left = SPACING
	distance_left -= distance
	last_position = point


func burn_enemies() -> void:
	if patches.is_empty():
		return
	var space := get_world_2d().direct_space_state
	var ray := PhysicsRayQueryParameters2D.create(Vector2.ZERO, Vector2.ZERO, 1)
	var reach := radius * radius
	for enemy: EnemyBody in get_tree().get_nodes_in_group("enemy"):
		if not enemy.is_alive():
			continue
		var point := enemy.global_position
		for patch in patches:
			var center := Vector2(patch.x, patch.y)
			if center.distance_squared_to(point) > reach:
				continue
			ray.from = center
			ray.to = point
			if center.is_equal_approx(point) or space.intersect_ray(ray).is_empty():
				enemy.hurtbox_component.apply_hit(damage)
				break # Overlapping embers never multiply the damage.


func draw_trail() -> void:
	for patch in patches:
		var point := Vector2(patch.x, patch.y).round()
		var remaining := patch.z - elapsed
		var fade := clampf(remaining / 0.6, 0.0, 1.0)
		var heat := 0.42 + 0.58 * clampf(remaining / lifetime, 0.0, 1.0)
		var phase := elapsed * 10.0 + patch.x * 0.13 + patch.y * 0.17
		var flicker := 1.0 + 0.09 * sin(phase)
		var size := radius / Stats.EMBER_RADIUS
		# The coal bed marks the actual damage radius, including Wildfire.
		field.draw_circle(point, radius, Color(INK, 0.18 * fade))
		field.draw_circle(point, radius * 0.63, Color(HEAT, 0.18 * fade))
		field.draw_set_transform(point, 0.0, Vector2(size, size * flicker * heat))
		field.draw_colored_polygon(flame_edge, Color(INK, fade))
		field.draw_colored_polygon(flame_body, Color(HEAT, fade))
		field.draw_colored_polygon(flame_heart, Color(GOLD, fade * heat))
		field.draw_rect(Rect2(0, 0, 1, 2), Color(HOT, fade * heat))
		field.draw_set_transform(Vector2.ZERO)
		var spark := point + Vector2(-6 * size, -2 * size - 3 * sin(phase)).round()
		field.draw_rect(Rect2(spark, Vector2(2, 2)), Color(GOLD, fade * heat))
		if sin(phase + 1.0) > 0.1:
			var rising := point + Vector2(5 * size, -8 * size - 2 * cos(phase)).round()
			field.draw_rect(Rect2(rising, Vector2(1, 2)), Color(HOT, fade * heat))
