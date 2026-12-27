extends "res://test/helpers/weapon_fixture.gd"


func _health(enemy: EnemyBody) -> float:
	return enemy.health_component.current_health


func _trail(scene: Node) -> Node2D:
	apply_weapon_upgrade(scene, "ember_trail")
	return weapon_controller(scene, "EmberTrail")


func test_actual_movement_leaves_world_anchored_trail_and_stationary_player_leaves_none() -> void:
	var scene := await load_combat_arena()
	var player = scene.get_node("%Player")
	var trail = _trail(scene)
	await wait_physics_frames(60)
	assert_eq(trail.patches.size(), 0, "Standing still must not create embers")
	var origin: Vector2 = player.global_position
	player.touch_movement = Vector2.RIGHT
	await wait_physics_frames(36)
	player.touch_movement = Vector2.ZERO
	await wait_physics_frames(12)
	assert_gt(trail.patches.size(), 2)
	var first: Vector3 = trail.patches[0]
	var point := Vector2(first.x, first.y)
	assert_gt(player.global_position.distance_to(point), 20.0)
	assert_almost_eq(point.y, origin.y, 1.0)
	assert_almost_eq(point.x - origin.x, 14.0, 1.0)
	var enemy := spawn_target(scene, point)
	assert_true(await wait_for_condition(func(): return _health(enemy) < 100.0, 0.6))
	assert_eq(_health(enemy), 98.0)
	assert_eq(trail.patches[0], first, "The trail stays on the floor rather than following the player")
	assert_true(await wait_for_condition(func(): return trail.patches.is_empty(), 3.0))
	var hp := _health(enemy)
	await wait_physics_frames(60)
	assert_eq(_health(enemy), hp, "Expired embers stop dealing damage")


func test_overlapping_patches_hit_each_enemy_only_once_per_pulse() -> void:
	var scene := await load_combat_arena()
	var trail = _trail(scene)
	var center: Vector2 = scene.get_node("%Player").global_position + Vector2(80, 0)
	trail.patches.assign([Vector3(center.x - 4, center.y, 10), Vector3(center.x + 4, center.y, 10)])
	var one := spawn_target(scene, center)
	var two := spawn_target(scene, center + Vector2(0, 7))
	var outside := spawn_target(scene, center + Vector2(0, 35))
	await wait_physics_frames(32)
	assert_eq(_health(one), 98.0)
	assert_eq(_health(two), 98.0)
	assert_eq(_health(outside), 100.0)
	await wait_physics_frames(30)
	assert_eq(_health(one), 96.0)
	assert_eq(_health(two), 96.0)


func test_wall_blocks_burn_across_a_pillar() -> void:
	var scene := await load_combat_arena()
	var trail = _trail(scene)
	var center: Vector2 = scene.get_node("%Player").global_position + Vector2(80, 0)
	trail.patches.assign([Vector3(center.x, center.y, 10)])
	var target := spawn_target(scene, center + Vector2(10, 0))
	spawn_test_wall(scene, center + Vector2(5, 0), Vector2(2, 20))
	await wait_physics_frames(35)
	assert_eq(_health(target), 100.0)


func test_wildfire_widens_real_damage_area_and_locks_lingering() -> void:
	var scene := await load_combat_arena()
	var trail = _trail(scene)
	apply_weapon_upgrade(scene, "ember_wildfire")
	apply_weapon_upgrade(scene, "ember_lingering")
	apply_weapon_upgrade(scene, "ember_damage")
	apply_weapon_upgrade(scene, "ember_damage")
	assert_almost_eq(trail.radius, 16.5, 0.01)
	assert_almost_eq(trail.lifetime, 2.4, 0.01)
	assert_eq(trail.damage, 4.0)
	var center: Vector2 = scene.get_node("%Player").global_position + Vector2(80, 0)
	trail.patches.assign([Vector3(center.x, center.y, 10)])
	var extra := spawn_target(scene, center + Vector2(14, 0))
	var outside := spawn_target(scene, center + Vector2(20, 0))
	await wait_physics_frames(32)
	assert_eq(_health(extra), 96.0)
	assert_eq(_health(outside), 100.0)
	for i in 5:
		apply_weapon_upgrade(scene, "ember_damage")
	assert_eq(trail.damage, 6.0, "Four damage ranks are the cap")


func test_lingering_extends_new_patch_lifetime_and_locks_wildfire() -> void:
	var scene := await load_combat_arena()
	var trail = _trail(scene)
	apply_weapon_upgrade(scene, "ember_lingering")
	apply_weapon_upgrade(scene, "ember_wildfire")
	assert_almost_eq(trail.radius, 11.0, 0.01)
	assert_almost_eq(trail.lifetime, 4.0, 0.01)
	trail.leave_trail(trail.last_position + Vector2(15, 0))
	assert_eq(trail.patches.size(), 1)
	var patch: Vector3 = trail.patches[0]
	assert_almost_eq(patch.z - trail.elapsed, 4.0, 0.01)
	# A teleport must not create dozens of embers across the map.
	trail.leave_trail(trail.last_position + Vector2(300, 0))
	assert_eq(trail.patches.size(), 1)

func test_flame_field_is_behind_actors_and_released_with_controller() -> void:
	var scene := await load_combat_arena()
	var trail = _trail(scene)
	var field: Node2D = trail.field
	assert_eq(field.get_parent(), scene)
	assert_lt(field.get_index(), scene.get_node("Entites").get_index())
	var id := field.get_instance_id()
	trail.queue_free()
	assert_true(await wait_for_condition(func(): return not is_instance_id_valid(id), 0.5))
