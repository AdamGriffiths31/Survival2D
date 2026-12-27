extends "res://test/helpers/weapon_fixture.gd"
## Real placement, aiming and projectile behaviour for the Ballista.

const BOLT := preload("res://scences/ability/ballista/bolt.gd")


func _unlock_ballista(scene: Node) -> Node:
	apply_weapon_upgrade(scene, "ballista")
	return weapon_controller(scene, "BallistaController")


func _deploy(controller: Node, point: Vector2) -> Node2D:
	assert_true(controller.can_place(point), "Fixture point must be open")
	controller.place(point)
	assert_not_null(controller.deployed)
	return controller.deployed


func _click_world(controller: Node, point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = controller.get_canvas_transform() * point
	event.global_position = event.position
	event.pressed = true
	# GUT's own GUI consumes mouse events; invoke the game's unhandled
	# placement entry point with the same viewport-local event.
	controller._unhandled_input(event)
	var released := event.duplicate() as InputEventMouseButton
	released.pressed = false
	controller._unhandled_input(released)
	await wait_idle_frames(2)


func test_desktop_placement_rejects_blocked_points_and_deploys_on_valid_click() -> void:
	var scene := await load_combat_arena()
	var player_position: Vector2 = scene.get_node("%Player").global_position
	var controller := _unlock_ballista(scene)
	spawn_test_wall(scene, player_position + Vector2(45, 0), Vector2(8, 32))
	spawn_target(scene, player_position + Vector2(-60, 0))
	apply_weapon_upgrade(scene, "obelisk")
	var obelisk := weapon_controller(scene, "ObeliskController")
	obelisk.place(player_position + Vector2(0, -60))
	await wait_physics_frames(2)
	assert_not_null(obelisk.deployed)
	assert_false(controller.can_place(player_position + Vector2(10, 0)), "Player footprint")
	assert_false(controller.can_place(player_position + Vector2(45, 0)), "Wall footprint")
	assert_false(controller.can_place(player_position + Vector2(85, 0)), "A wall blocks placement beyond it")
	assert_false(controller.can_place(player_position + Vector2(-60, 0)), "Enemy footprint")
	assert_false(controller.can_place(player_position + Vector2(0, -60)), "Other deployable footprint")
	var clear := player_position + Vector2(0, 48)
	assert_true(controller.can_place(clear))
	await tap_key(KEY_Q)
	assert_true(controller.aiming)
	await _click_world(controller, player_position + Vector2(85, 0))
	assert_null(controller.deployed)
	assert_true(controller.aiming, "A rejected click leaves aiming active")
	await _click_world(controller, clear)
	assert_not_null(controller.deployed, "The valid click must deploy the device")
	if not is_instance_valid(controller.deployed):
		return
	assert_almost_eq(controller.deployed.global_position, clear, Vector2(0.01, 0.01))
	assert_false(controller.aiming)
	assert_false(controller.preview.visible)
	assert_false(controller.can_open(), "A standard Ballista cannot be placed twice")


func test_shots_hit_one_target_and_obey_reload_interval() -> void:
	var scene := await load_combat_arena()
	var controller := _unlock_ballista(scene)
	var origin := Vector2(48, 0)
	var turret := _deploy(controller, origin)
	# Align each target's body circle with the Ballista pivot.
	var first := spawn_target(scene, origin + Vector2(60, -4))
	var behind := spawn_target(scene, origin + Vector2(100, -4))
	assert_eq(turret.damage, 10)
	assert_eq(turret.hit_limit, 1)
	assert_almost_eq(turret.interval, 1.5, 0.001)
	assert_true(await wait_for_condition(func(): return first.health_component.current_health < 100.0, 0.7),
		"An actual bolt should reach the nearer target")
	assert_almost_eq(first.health_component.current_health, 90.0, 0.001)
	assert_almost_eq(behind.health_component.current_health, 100.0, 0.001)
	assert_gt(turret.reload, 0.0)
	await wait_physics_frames(30)
	assert_almost_eq(first.health_component.current_health, 90.0, 0.001,
		"Cannot shoot again during the cooldown")
	assert_true(await wait_for_condition(func(): return first.health_component.current_health < 90.0, 1.5))
	assert_almost_eq(first.health_component.current_health, 80.0, 0.001)
	assert_almost_eq(behind.health_component.current_health, 100.0, 0.001)


func test_targeting_skips_a_closer_enemy_behind_a_wall() -> void:
	var scene := await load_combat_arena()
	var controller := _unlock_ballista(scene)
	var origin := Vector2(48, 0)
	spawn_test_wall(scene, origin + Vector2(35, -9), Vector2(6, 32))
	await wait_physics_frames(2)
	var turret := _deploy(controller, origin)
	var hidden := spawn_target(scene, origin + Vector2(60, -4))
	var visible := spawn_target(scene, origin + Vector2(0, -100))
	assert_true(await wait_for_condition(func(): return visible.health_component.current_health < 100.0, 0.8))
	assert_almost_eq(visible.health_component.current_health, 90.0, 0.001)
	assert_almost_eq(hidden.health_component.current_health, 100.0, 0.001)
	assert_almost_eq(turret.heading, -PI / 2.0, 0.05)


func test_range_upgrade_enables_a_previously_unreachable_target() -> void:
	var scene := await load_combat_arena()
	var controller := _unlock_ballista(scene)
	var origin := Vector2(48, 0)
	var turret := _deploy(controller, origin)
	var distant := spawn_target(scene, origin + Vector2(200, -4))
	await wait_physics_frames(48)
	assert_eq(distant.health_component.current_health, 100.0)
	assert_lte(turret.reload, 0.0, "Out-of-range target must not consume a shot")
	apply_weapon_upgrade(scene, "ballista_range")
	assert_almost_eq(turret.attack_range, 180.0, 0.001)
	await wait_physics_frames(48)
	assert_eq(distant.health_component.current_health, 100.0)
	apply_weapon_upgrade(scene, "ballista_range")
	assert_almost_eq(turret.attack_range, 210.0, 0.001)
	assert_true(await wait_for_condition(func(): return distant.health_component.current_health < 100.0, 1.0))
	assert_eq(distant.health_component.current_health, 90.0)


func test_stat_upgrades_update_preview_and_deployed_ballista_to_rank_caps() -> void:
	var scene := await load_combat_arena()
	var controller := _unlock_ballista(scene)
	apply_weapon_upgrade(scene, "ballista_damage")
	apply_weapon_upgrade(scene, "ballista_range")
	apply_weapon_upgrade(scene, "ballista_rate")
	assert_eq(controller.preview.damage, 15)
	assert_almost_eq(controller.preview.attack_range, 180.0, 0.001)
	assert_almost_eq(controller.preview.interval, 1.3, 0.001)
	var turret := _deploy(controller, Vector2(48, 0))
	assert_eq(turret.damage, 15)
	assert_almost_eq(turret.attack_range, 180.0, 0.001)
	assert_almost_eq(turret.interval, 1.3, 0.001)
	for rank in range(2, 6):
		apply_weapon_upgrade(scene, "ballista_damage")
		apply_weapon_upgrade(scene, "ballista_range")
		apply_weapon_upgrade(scene, "ballista_rate")
		assert_eq(turret.damage, 10 + 5 * rank)
		assert_almost_eq(turret.attack_range, 150.0 + 30.0 * rank, 0.001)
		assert_almost_eq(turret.interval, 1.5 - 0.2 * rank, 0.001)
	# Rank 5 is the cap; extra requests may not alter stats.
	apply_weapon_upgrade(scene, "ballista_damage")
	apply_weapon_upgrade(scene, "ballista_range")
	apply_weapon_upgrade(scene, "ballista_rate")
	assert_eq(turret.damage, 35)
	assert_almost_eq(turret.attack_range, 300.0, 0.001)
	assert_almost_eq(turret.interval, 0.5, 0.001)
	assert_eq(controller.preview.damage, 35)


func test_piercing_bolt_hits_three_distinct_targets_at_reduced_followup_damage() -> void:
	var scene := await load_combat_arena()
	var controller := _unlock_ballista(scene)
	apply_weapon_upgrade(scene, "ballista_damage")
	apply_weapon_upgrade(scene, "ballista_pierce")
	var origin := Vector2(48, 0)
	var turret := _deploy(controller, origin)
	var targets: Array[EnemyBody] = []
	for distance in [34, 62, 90, 118]:
		targets.append(spawn_target(scene, origin + Vector2(distance, -4)))
	assert_eq(turret.hit_limit, 3)
	assert_eq(turret.damage, 15)
	assert_true(await wait_for_condition(func(): return targets[2].health_component.current_health < 100.0, 0.8))
	await wait_physics_frames(8)
	assert_eq(targets[0].health_component.current_health, 85.0, "First hit deals full damage once")
	assert_eq(targets[1].health_component.current_health, 91.0, "Second hit deals 60% once")
	assert_eq(targets[2].health_component.current_health, 91.0, "Third hit deals 60% once")
	assert_eq(targets[3].health_component.current_health, 100.0, "Fourth target is outside hit quota")


func test_mobile_mount_relocates_same_ballista_only_after_cooldown() -> void:
	var scene := await load_combat_arena()
	var controller := _unlock_ballista(scene)
	apply_weapon_upgrade(scene, "ballista_mobile")
	var first := Vector2(48, 0)
	var second := Vector2(0, 48)
	var turret := _deploy(controller, first)
	assert_almost_eq(controller.redeploy_remaining, 20.0, 0.001)
	assert_false(controller.can_redeploy())
	controller.place(second)
	assert_eq(turret.global_position, first, "Cooldown must prevent early relocation")
	await wait_physics_frames(6)
	assert_lt(controller.redeploy_remaining, 20.0)
	assert_gt(controller.redeploy_remaining, 0.0)
	assert_true(await wait_for_condition(func(): return controller.can_redeploy(), 21.0))
	assert_eq(controller.redeploy_remaining, 0.0)
	await tap_key(KEY_Q)
	assert_true(controller.aiming)
	await _click_world(controller, second)
	assert_eq(controller.deployed, turret, "Relocation must not create another Ballista")
	assert_almost_eq(turret.global_position, second, Vector2(0.01, 0.01))
	assert_eq(get_tree().get_nodes_in_group("ballistas").size(), 1)
	assert_false(controller.aiming)
	assert_false(controller.can_redeploy())
	assert_gt(controller.redeploy_remaining, 19.0, "Relocation starts a fresh cooldown")


func _live_bolt(scene: Node) -> Node2D:
	for child in scene.get_tree().get_first_node_in_group("foreground_layer").get_children():
		if child.get_script() == BOLT:
			return child
	return null


func test_in_flight_bolt_cannot_cross_a_new_obstacle() -> void:
	var scene := await load_combat_arena()
	var controller := _unlock_ballista(scene)
	var origin := Vector2(48, 0)
	var turret := _deploy(controller, origin)
	var target := spawn_target(scene, origin + Vector2(125, -4))
	assert_true(await wait_for_condition(func(): return is_instance_valid(_live_bolt(scene)), 0.3))
	var bolt := _live_bolt(scene)
	assert_not_null(bolt)
	if not is_instance_valid(bolt):
		return
	var bolt_id := bolt.get_instance_id()
	spawn_test_wall(scene, origin + Vector2(75, -9), Vector2(8, 32))
	assert_true(await wait_for_condition(func(): return not is_instance_id_valid(bolt_id), 0.7),
		"An obstacle between the projectile and target absorbs it")
	assert_eq(target.health_component.current_health, 100.0)
	assert_gt(turret.reload, 0.0)


func test_missed_projectile_expires_at_its_travel_limit() -> void:
	var scene := await load_combat_arena()
	var controller := _unlock_ballista(scene)
	var origin := Vector2(48, 0)
	var turret := _deploy(controller, origin)
	var target := spawn_target(scene, origin + Vector2(125, -4))
	assert_true(await wait_for_condition(func(): return is_instance_valid(_live_bolt(scene)), 0.3))
	var bolt := _live_bolt(scene)
	assert_not_null(bolt)
	if not is_instance_valid(bolt):
		return
	# A live target moves out of the bolt's original path, leaving the shot
	# with no collider to terminate it before its range expires.
	target.global_position += Vector2(0, 60)
	var travelled := 0.0
	for _frame in 40:
		if not is_instance_valid(bolt):
			break
		travelled = bolt.global_position.distance_to(origin + turret.PIVOT)
		await get_tree().physics_frame
	assert_false(is_instance_valid(bolt))
	assert_between(travelled, 163.0, 170.1, "Bolt travels at most attack range plus 20")
	assert_eq(target.health_component.current_health, 100.0)
