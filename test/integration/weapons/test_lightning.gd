extends "res://test/helpers/weapon_fixture.gd"


func _unlock_staff(scene: Node) -> Node2D:
	apply_weapon_upgrade(scene, "lightning")
	var staff := weapon_controller(scene, "LightningStaff") as Node2D
	staff.set_physics_process(false)
	return staff


func _start_staff(staff: Node2D) -> void:
	staff.cooldown = 0.0
	staff.set_physics_process(true)


func _health(enemy: EnemyBody) -> float:
	return enemy.health_component.current_health


func test_base_cast_hits_three_unique_enemies_once_in_nearest_order() -> void:
	var scene := await load_combat_arena()
	var staff := _unlock_staff(scene)
	var player := scene.get_node("%Player") as Node2D
	var first := spawn_target(scene, player.global_position + Vector2(30, 0))
	var second := spawn_target(scene, player.global_position + Vector2(80, 0))
	var third := spawn_target(scene, player.global_position + Vector2(130, 0))
	var fourth := spawn_target(scene, player.global_position + Vector2(180, 0))
	await wait_physics_frames(2)
	assert_eq(staff.damage, 8)
	assert_eq(staff.max_targets, 3)
	_start_staff(staff)
	assert_true(await wait_for_condition(func(): return _health(first) < 100.0, 0.5))
	assert_eq(_health(first), 92.0)
	assert_eq(_health(second), 100.0, "Subsequent strikes must wait for the chain jump")
	await wait_physics_frames(15)
	assert_eq(_health(first), 92.0, "The first target cannot be struck twice in one cast")
	assert_eq(_health(second), 92.0)
	assert_eq(_health(third), 92.0)
	assert_eq(_health(fourth), 100.0, "The base cast stops after three distinct targets")


func test_initial_and_chain_distance_limits_are_inclusive() -> void:
	var scene := await load_combat_arena()
	var staff := _unlock_staff(scene)
	var origin: Vector2 = scene.get_node("%Player").global_position
	var first := spawn_target(scene, origin + Vector2(141, 0))
	var second := spawn_target(scene, origin + Vector2(200, 0))
	var too_far := spawn_target(scene, origin + Vector2(261, 0))
	await wait_physics_frames(2)
	_start_staff(staff)
	await wait_physics_frames(12)
	assert_eq(_health(first), 100.0, "No initial strike beyond 140 units")
	assert_eq(_health(second), 100.0, "No chain without an initial strike")
	first.global_position = origin + Vector2(140, 0)
	assert_true(await wait_for_condition(func(): return _health(second) < 100.0, 0.5),
		"The first strike at 140 units should chain to a target exactly 60 units away")
	await wait_physics_frames(8)
	assert_eq(_health(first), 92.0)
	assert_eq(_health(second), 92.0)
	assert_eq(_health(too_far), 100.0, "A 61-unit chain jump is too far")


func test_primary_and_chain_strikes_respect_line_of_sight() -> void:
	var scene := await load_combat_arena()
	var staff := _unlock_staff(scene)
	var origin: Vector2 = scene.get_node("%Player").global_position
	spawn_test_wall(scene, origin + Vector2(20, 0), Vector2(4, 60))
	var blocked := spawn_target(scene, origin + Vector2(35, 0))
	var first_visible := spawn_target(scene, origin + Vector2(0, 40))
	var second_visible := spawn_target(scene, origin + Vector2(0, 95))
	await wait_physics_frames(2)
	_start_staff(staff)
	await wait_physics_frames(15)
	assert_eq(_health(first_visible), 92.0, "Skip the closer foe behind the wall")
	assert_eq(_health(second_visible), 92.0, "Chain to the visible foe rather than a closer blocked foe")
	assert_eq(_health(blocked), 100.0, "No strike penetrates a wall")


func test_chain_continues_from_a_lethal_impact() -> void:
	var scene := await load_combat_arena()
	var staff := _unlock_staff(scene)
	var origin: Vector2 = scene.get_node("%Player").global_position
	var first := spawn_target(scene, origin + Vector2(40, 0), 8.0)
	var second := spawn_target(scene, origin + Vector2(95, 0))
	var third := spawn_target(scene, origin + Vector2(150, 0))
	await wait_physics_frames(2)
	_start_staff(staff)
	await wait_physics_frames(15)
	assert_false(is_instance_valid(first), "The first impact should actually kill the foe")
	assert_eq(_health(second), 92.0)
	assert_eq(_health(third), 92.0, "The final enemy is outside the initial range but within the chain range")


func test_upgrades_change_each_live_rank_and_max_chain_hits_eight() -> void:
	var scene := await load_combat_arena()
	var staff := _unlock_staff(scene)
	assert_eq(staff.damage, 8)
	assert_eq(staff.max_targets, 3)
	assert_almost_eq(staff.interval, 2.0, 0.0001)
	for rank in range(1, 6):
		apply_weapon_upgrade(scene, "lightning_damage")
		apply_weapon_upgrade(scene, "lightning_chain")
		apply_weapon_upgrade(scene, "lightning_rate")
		assert_eq(staff.damage, 8 + 4 * rank, "Voltage rank %s" % rank)
		assert_eq(staff.max_targets, 3 + rank, "Chain Lightning rank %s" % rank)
		assert_almost_eq(staff.interval, 2.0 - 0.2 * rank, 0.0001, "Storm Speed rank %s" % rank)
	# Over-cap attempts through the real upgrade manager must leave the controller unchanged.
	apply_weapon_upgrade(scene, "lightning_damage")
	apply_weapon_upgrade(scene, "lightning_chain")
	apply_weapon_upgrade(scene, "lightning_rate")
	assert_eq(staff.damage, 28)
	assert_eq(staff.max_targets, 8)
	assert_almost_eq(staff.interval, 1.0, 0.0001)
	var origin: Vector2 = scene.get_node("%Player").global_position
	var targets: Array[EnemyBody] = []
	for index in 9:
		targets.append(spawn_target(scene, origin + Vector2(30 + index * 18, 0)))
	await wait_physics_frames(2)
	_start_staff(staff)
	await wait_physics_frames(40)
	for index in 8:
		assert_eq(_health(targets[index]), 72.0, "Target %s takes exactly one upgraded strike" % index)
	assert_eq(_health(targets[8]), 100.0, "The ninth target exceeds maximum chain capacity")


func test_cast_interval_and_storm_speed_change_actual_recast_timing() -> void:
	var scene := await load_combat_arena()
	var staff := _unlock_staff(scene)
	var target := spawn_target(scene, scene.get_node("%Player").global_position + Vector2(30, 0))
	await wait_physics_frames(2)
	_start_staff(staff)
	assert_true(await wait_for_condition(func(): return _health(target) < 100.0, 0.5))
	assert_eq(_health(target), 92.0)
	await wait_physics_frames(110)
	assert_eq(_health(target), 92.0, "No new base cast before two seconds")
	assert_true(await wait_for_condition(func(): return _health(target) < 92.0, 0.25))
	assert_eq(_health(target), 84.0)
	for rank in 5:
		apply_weapon_upgrade(scene, "lightning_rate")
	assert_almost_eq(staff.interval, 1.0, 0.0001)
	assert_lte(staff.cooldown, 1.0, "Upgrading also clamps the current cooldown")
	await wait_physics_frames(50)
	assert_eq(_health(target), 84.0, "No new cast before the upgraded interval")
	assert_true(await wait_for_condition(func(): return _health(target) < 84.0, 0.25))
	assert_eq(_health(target), 76.0)


func test_static_field_slows_all_struck_targets_and_expires() -> void:
	var scene := await load_combat_arena()
	var staff := _unlock_staff(scene)
	apply_weapon_upgrade(scene, "lightning_static")
	apply_weapon_upgrade(scene, "lightning_overcharge")
	assert_true(staff.static_field)
	assert_false(staff.overcharge, "Static Field locks its alternative")
	var origin: Vector2 = scene.get_node("%Player").global_position
	var first := spawn_target(scene, origin + Vector2(30, 0))
	var second := spawn_target(scene, origin + Vector2(80, 0))
	await wait_physics_frames(2)
	_start_staff(staff)
	await wait_physics_frames(10)
	for enemy in [first, second]:
		assert_eq(_health(enemy), 92.0)
		assert_almost_eq(enemy.velocity_component.speed_scale, 0.75, 0.0001)
		assert_gt(enemy.velocity_component.slow_remaining, 1.0)
	await wait_physics_frames(40)
	for enemy in [first, second]:
		assert_almost_eq(enemy.velocity_component.speed_scale, 0.75, 0.0001,
			"Slow remains active before the 1.2-second expiry")
	await wait_physics_frames(30)
	for enemy in [first, second]:
		assert_almost_eq(enemy.velocity_component.speed_scale, 1.0, 0.0001)
		assert_true(enemy.velocity_component.slow_effects.is_empty())
		assert_eq(_health(enemy), 92.0, "Slowing and expiry must not cause extra damage")


func test_overcharge_boosts_only_the_first_strike_each_cast() -> void:
	var scene := await load_combat_arena()
	var staff := _unlock_staff(scene)
	apply_weapon_upgrade(scene, "lightning_overcharge")
	apply_weapon_upgrade(scene, "lightning_static")
	apply_weapon_upgrade(scene, "lightning_damage")
	assert_true(staff.overcharge)
	assert_false(staff.static_field, "Overcharge locks its alternative")
	var origin: Vector2 = scene.get_node("%Player").global_position
	var first := spawn_target(scene, origin + Vector2(30, 0))
	var second := spawn_target(scene, origin + Vector2(80, 0))
	var third := spawn_target(scene, origin + Vector2(130, 0))
	await wait_physics_frames(2)
	_start_staff(staff)
	await wait_physics_frames(15)
	assert_eq(_health(first), 79.0, "First hit: 12 × 1.75 = 21 damage")
	assert_eq(_health(second), 88.0)
	assert_eq(_health(third), 88.0)
	for enemy in [first, second, third]:
		assert_almost_eq(enemy.velocity_component.speed_scale, 1.0, 0.0001)
	assert_true(await wait_for_condition(func(): return _health(third) < 88.0, 2.0))
	assert_eq(_health(first), 58.0, "The next cast again boosts its first strike")
	assert_eq(_health(second), 76.0)
	assert_eq(_health(third), 76.0)
