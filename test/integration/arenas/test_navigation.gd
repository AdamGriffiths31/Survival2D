extends "res://test/helpers/weapon_fixture.gd"

const WIZARD := preload("res://scences/game_object/wizard_enemy/wizard_enemy.tscn")
const BRUTE := preload("res://scences/game_object/brute_enemy/brute_enemy.tscn")
const WRAITH := preload("res://scences/game_object/wraith_enemy/wraith_enemy.tscn")
const PHARAOH := preload("res://scences/game_object/pharaoh_enemy/pharaoh_enemy.tscn")


func route_arena(path: String) -> Node:
	var scene := await load_combat_arena(path)
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if scene.is_ancestor_of(enemy):
			enemy.queue_free()
	var player := scene.get_node("%Player")
	# Keep the pursuit fixture alive; enemies still move and touch it normally.
	player.health_component.max_health = 10000.0
	player.health_component.current_health = 10000.0
	await wait_physics_frames(2)
	return scene


func navigation(scene: Node) -> ArenaNavigation:
	return scene.get_node("SunCourtNavigation") if scene.has_node("SunCourtNavigation") else (
		scene.get_node("EmberCanyonArena") if scene.has_node("EmberCanyonArena") else scene.get_node("RoyalCryptArena")
	)


func spawn_pursuer(scene: Node, enemy_scene: PackedScene, start: Vector2, collision_center := false) -> EnemyBody:
	var enemy := enemy_scene.instantiate() as EnemyBody
	var entities := scene.get_node("Entites") as Node2D
	var offset: Vector2 = enemy.get_node("CollisionShape2D").position if collision_center else Vector2.ZERO
	enemy.position = entities.to_local(start) - offset
	entities.add_child(enemy)
	return enemy


func terrain_clear(actor: Node2D) -> bool:
	var body := actor.get_node("CollisionShape2D") as CollisionShape2D
	var shape := CircleShape2D.new()
	# Allow half a pixel for collision-contact tolerance, not penetration.
	shape.radius = maxf(0.1, body.shape.radius - 0.5)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.collision_mask = 1
	query.transform = Transform2D(0, body.global_position)
	return actor.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


func route_result(enemy: EnemyBody, player: Node2D, timeout: float, reach: float) -> Dictionary:
	var closest := enemy.global_position.distance_to(player.global_position)
	var max_y := enemy.global_position.y
	var last := enemy.global_position
	var distance := 0.0
	var safe := terrain_clear(enemy)
	var sample_ticks := 10
	var samples := ceili(timeout * Engine.physics_ticks_per_second / sample_ticks)
	for _i in samples:
		for _tick in sample_ticks:
			await get_tree().physics_frame
		var point := enemy.global_position
		closest = minf(closest, point.distance_to(player.global_position))
		max_y = maxf(max_y, point.y)
		distance += last.distance_to(point)
		last = point
		safe = safe and terrain_clear(enemy)
		if closest < reach:
			break
	return {"closest": closest, "max_y": max_y, "distance": distance, "safe": safe}


func check_pursuit(scene: Node, enemy_scene: PackedScene, start: Vector2, finish: Vector2,
		timeout: float, reach := 18.0, centers := false, direct_blocked := true) -> Dictionary:
	var player := scene.get_node("%Player") as CharacterBody2D
	var body := player.get_node("CollisionShape2D") as CollisionShape2D
	player.global_position = finish - body.position if centers else finish
	await wait_physics_frames(2)
	var enemy := spawn_pursuer(scene, enemy_scene, start, centers)
	var label := "%s: %s to %s" % [enemy_scene.resource_path.get_file(), start, finish]
	# Confirm expected physical obstruction, including the boss regression
	# where a genuinely clear approach must not be mistaken for a blocked one.
	var enemy_body := enemy.get_node("CollisionShape2D") as CollisionShape2D
	var offset := enemy_body.global_position - enemy.global_position
	var clear := navigation(scene).segment_clear(enemy_body.global_position,
		player.global_position + offset, enemy_body.shape.radius)
	assert_eq(clear, not direct_blocked, label + " direct approach matches fixture geometry")
	var result := await route_result(enemy, player, timeout, reach)
	assert_lt(float(result.closest), reach, "%s reaches player: %s" % [label, result])
	assert_true(bool(result.safe), label + " never penetrates terrain")
	enemy.queue_free()
	await wait_physics_frames(2)
	return result


func test_sun_court_enemies_route_around_rectangular_and_polygon_landmarks() -> void:
	var scene := await route_arena(SUN_COURT)
	# The west court pillar and oasis pond both trapped direct pursuit previously.
	await check_pursuit(scene, RAT, Vector2(-177, -62), Vector2(-31, -62), 12.0, 18.0, true)
	await check_pursuit(scene, WIZARD, Vector2(-898, -432), Vector2(-662, -432), 14.0, 18.0, true)
	await check_pursuit(scene, BRUTE, Vector2(814, 10), Vector2(986, 10), 16.0, 18.0, true)


func test_canyon_mesa_routes_use_short_northern_approach() -> void:
	var scene := await route_arena(EMBER_CANYON)
	var finish := Vector2(-238.8, -89.75)
	for pair in [[RAT, Vector2(-5, -3)], [WIZARD, Vector2(0, -76)], [BRUTE, Vector2(0, -115)]]:
		var result := await check_pursuit(scene, pair[0], pair[1], finish, 24.0)
		assert_lt(float(result.max_y), 64.0, "Avoid the long southern detour")
		assert_lt(float(result.distance), 500.0, "Take the short mesa route")


func test_canyon_pillar_and_narrow_pocket_remain_reachable() -> void:
	var scene := await route_arena(EMBER_CANYON)
	var pillar := await check_pursuit(scene, WIZARD, Vector2(-31, -34), Vector2(-148, 54.5), 14.0)
	assert_lt(float(pillar.max_y), 80.0, "Pillar pursuit avoids the southern detour")
	# A player tucked beside the southwestern pillar previously trapped the
	# smaller enemy grid on the wrong side. Test both slow and fast enemies.
	await check_pursuit(scene, RAT, Vector2(-300, 170), Vector2(-368, 213), 12.0)
	await check_pursuit(scene, WRAITH, Vector2(-430, 135), Vector2(-368, 213), 12.0)


func test_crypt_pillars_and_tomb_are_routable_for_regular_and_boss_bodies() -> void:
	var scene := await route_arena(ROYAL_CRYPT)
	await check_pursuit(scene, RAT, Vector2(96, 96), Vector2(205, 96), 12.0)
	await check_pursuit(scene, WIZARD, Vector2(-96, 0), Vector2(96, 0), 12.0)
	# This previously sent the large body on a 300+ unit detour.
	var boss := await check_pursuit(scene, PHARAOH, Vector2(96, 32), Vector2(64, 128), 8.0, 35.0, false, false)
	assert_lt(float(boss.distance), 160.0, "Pharaoh takes the clear short approach")
	await check_pursuit(scene, PHARAOH, Vector2(-96, 0), Vector2(96, 0), 18.0, 35.0)


func test_enemy_replans_when_player_moves_behind_sun_court_pillar() -> void:
	var scene := await route_arena(SUN_COURT)
	var player := scene.get_node("%Player") as CharacterBody2D
	player.global_position = Vector2(-240, -57)
	var enemy := spawn_pursuer(scene, RAT, Vector2(-177, -62), true)
	await wait_physics_frames(12)
	assert_true(enemy.velocity_component.route_direct, "Initially chase directly on the clear side")
	player.global_position = Vector2(-31, -57)
	assert_true(await wait_for_condition(func(): return not enemy.velocity_component.route_direct, 0.5),
		"Enemy replans shortly after its target moves behind the pillar")
	var result := await route_result(enemy, player, 12.0, 18.0)
	assert_lt(float(result.closest), 18.0, "The same enemy reaches the moved target")
	assert_true(bool(result.safe), "Replanned route does not penetrate terrain")


func check_grid(nav: ArenaNavigation, grid: AStarGrid2D, radius: float, label: String) -> void:
	var walkable: Dictionary = {}
	var cells: Array[Vector2i] = []
	for y in range(grid.region.position.y, grid.region.end.y):
		for x in range(grid.region.position.x, grid.region.end.x):
			var cell := Vector2i(x, y)
			if not grid.is_point_solid(cell):
				walkable[cell] = true
				cells.append(cell)
	assert_gt(cells.size(), 100, label + " has walkable cells")
	if cells.is_empty():
		return
	# Only-if-no-obstacles diagonals cannot connect disconnected cardinal
	# regions, so a cardinal flood fill checks connectivity in linear time.
	assert_eq(grid.diagonal_mode, AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES)
	var visited := {cells[0]: true}
	var queue: Array[Vector2i] = [cells[0]]
	var cursor := 0
	while cursor < queue.size():
		var cell := queue[cursor]
		cursor += 1
		for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = cell + step
			if walkable.has(next) and not visited.has(next):
				visited[next] = true
				queue.append(next)
	assert_eq(visited.size(), cells.size(), label + " has one connected walkable region")
	assert_false(grid.get_point_path(cells.front(), cells.back()).is_empty(), label + " returns a real AStar route")
	# Compare deterministic samples to actual collision bodies, not just the
	# same obstacle list that built the grid.
	var shape := CircleShape2D.new()
	shape.radius = radius
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.collision_mask = 1
	var safe := true
	var stride := maxi(1, floori(cells.size() / 24.0))
	for i in range(0, cells.size(), stride):
		query.transform = Transform2D(0, grid.get_point_position(cells[i]))
		safe = safe and nav.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()
	assert_true(safe, label + " walkable samples retain real physical body clearance")


func test_sun_court_grids_are_connected_with_body_clearance() -> void:
	var scene := await route_arena(SUN_COURT)
	var nav := navigation(scene)
	check_grid(nav, nav.small_grid, 5.0, "Sun small")
	check_grid(nav, nav.normal_grid, 10.0, "Sun normal")
	check_grid(nav, nav.boss_grid, 17.0, "Sun boss")


func test_canyon_grids_are_connected_with_body_clearance() -> void:
	var scene := await route_arena(EMBER_CANYON)
	var nav := navigation(scene)
	check_grid(nav, nav.small_grid, 5.0, "Canyon small")
	check_grid(nav, nav.normal_grid, 10.0, "Canyon normal")
	check_grid(nav, nav.boss_grid, 17.0, "Canyon boss")


func test_crypt_grids_are_connected_with_body_clearance() -> void:
	var scene := await route_arena(ROYAL_CRYPT)
	var nav := navigation(scene)
	check_grid(nav, nav.small_grid, 5.0, "Crypt small")
	check_grid(nav, nav.normal_grid, 10.0, "Crypt normal")
	check_grid(nav, nav.boss_grid, 17.0, "Crypt boss")
