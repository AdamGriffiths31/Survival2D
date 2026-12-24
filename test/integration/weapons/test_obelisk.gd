extends "res://test/helpers/weapon_fixture.gd"


func _deploy_obelisk(scene: Node, point: Vector2) -> Node:
	apply_weapon_upgrade(scene, "obelisk")
	var controller := weapon_controller(scene, "ObeliskController")
	assert_true(controller.can_place(point), "Clear ground should accept an obelisk")
	controller.place(point)
	assert_not_null(controller.deployed, "Placement creates the live field")
	return controller


func test_base_field_includes_radius_boundary_without_dealing_damage() -> void:
	var scene := await load_combat_arena()
	var point := Vector2(48, 0)
	var controller := _deploy_obelisk(scene, point)
	assert_almost_eq(controller.deployed.radius, 52.0, 0.001)
	var edge := spawn_target(scene, point + Vector2(52, 0))
	var outside := spawn_target(scene, point + Vector2(0, 53))
	await wait_physics_frames(24)
	assert_almost_eq(edge.velocity_component.speed_scale, 0.4, 0.001, "Exactly on the radius is inside")
	assert_almost_eq(outside.velocity_component.speed_scale, 1.0, 0.001, "Beyond the radius stays normal")
	assert_eq(edge.health_component.current_health, 100.0)
	assert_eq(outside.health_component.current_health, 100.0)
	assert_false(controller.can_redeploy(), "Base obelisk stays fixed for the run")


func test_wider_vortex_grows_live_field_and_preview_at_each_rank() -> void:
	var scene := await load_combat_arena()
	var point := Vector2(48, 0)
	var controller := _deploy_obelisk(scene, point)
	var targets := [
		spawn_target(scene, point + Vector2(57, 0)),
		spawn_target(scene, point + Vector2(0, 67)),
		spawn_target(scene, point + Vector2(0, -77)),
	]
	await wait_physics_frames(12)
	for target in targets:
		assert_almost_eq(target.velocity_component.speed_scale, 1.0, 0.001)
	for rank in range(1, 4):
		apply_weapon_upgrade(scene, "obelisk_radius")
		var expected_radius := 52.0 + 10.0 * rank
		assert_almost_eq(controller.deployed.radius, expected_radius, 0.001)
		assert_almost_eq(controller.preview.radius, expected_radius, 0.001)
		await wait_physics_frames(12)
		for idx in range(targets.size()):
			var expected_slow := 0.4 if idx < rank else 1.0
			assert_almost_eq(targets[idx].velocity_component.speed_scale, expected_slow, 0.001,
				"Rank %d, target %d" % [rank, idx + 1])
			assert_eq(targets[idx].health_component.current_health, 100.0)
	apply_weapon_upgrade(scene, "obelisk_radius")
	assert_almost_eq(controller.deployed.radius, 82.0, 0.001, "Wider Vortex caps at three ranks")


func test_deep_sands_increases_the_actual_slow_without_damage() -> void:
	var scene := await load_combat_arena()
	var point := Vector2(48, 0)
	var controller := _deploy_obelisk(scene, point)
	var target := spawn_target(scene, point + Vector2(40, 0))
	await wait_physics_frames(12)
	assert_almost_eq(target.velocity_component.speed_scale, 0.4, 0.001)
	apply_weapon_upgrade(scene, "obelisk_deep")
	assert_almost_eq(controller.preview.speed_multiplier, 0.25, 0.001)
	await wait_physics_frames(24)
	assert_almost_eq(target.velocity_component.speed_scale, 0.25, 0.001)
	assert_eq(target.health_component.current_health, 100.0)
	assert_almost_eq(controller.deployed.radius, 52.0, 0.001, "Deep Sands changes slow, not radius")


func test_wall_occludes_field_until_line_of_sight_is_restored() -> void:
	var scene := await load_combat_arena()
	var point := Vector2(48, 0)
	_deploy_obelisk(scene, point)
	var wall := spawn_test_wall(scene, point + Vector2(20, 0), Vector2(4, 30))
	var blocked := spawn_target(scene, point + Vector2(40, 0))
	var clear := spawn_target(scene, point + Vector2(0, -40))
	await wait_physics_frames(12)
	assert_almost_eq(blocked.velocity_component.speed_scale, 1.0, 0.001)
	assert_almost_eq(clear.velocity_component.speed_scale, 0.4, 0.001)
	wall.queue_free()
	await wait_physics_frames(18)
	assert_almost_eq(blocked.velocity_component.speed_scale, 0.4, 0.001)


func test_obelisk_expiry_preserves_independent_static_field_slow() -> void:
	var scene := await load_combat_arena()
	var point := Vector2(48, 0)
	_deploy_obelisk(scene, point)
	var target := spawn_target(scene, point + Vector2(40, 0))
	await wait_physics_frames(12)
	assert_almost_eq(target.velocity_component.speed_scale, 0.4, 0.001)
	apply_weapon_upgrade(scene, "lightning")
	apply_weapon_upgrade(scene, "lightning_static")
	var staff := weapon_controller(scene, "LightningStaff")
	var struck := await wait_for_condition(func(): return target.health_component.current_health < 100.0)
	assert_true(struck, "Static Field must hit the live target")
	staff.set_physics_process(false)
	assert_eq(target.health_component.current_health, 92.0)
	assert_almost_eq(target.velocity_component.speed_scale, 0.4, 0.001, "Strongest slow wins instead of multiplying")
	target.global_position = point + Vector2(100, 0)
	await wait_physics_frames(2)
	assert_almost_eq(target.velocity_component.speed_scale, 0.4, 0.001, "The exiting enemy retains the temporary slow")
	var light_only := await wait_for_condition(func(): return is_equal_approx(target.velocity_component.speed_scale, 0.75), 0.5)
	assert_true(light_only, "Obelisk expires first but Lightning remains")
	var expired := await wait_for_condition(func(): return is_equal_approx(target.velocity_component.speed_scale, 1.0), 1.5)
	assert_true(expired, "Movement returns to normal after Lightning also expires")
	assert_eq(target.health_component.current_health, 92.0, "No further damage from the control field")


func test_roaming_relic_redeploys_after_real_cooldown_and_moves_the_field() -> void:
	var scene := await load_combat_arena()
	var first := Vector2(48, 0)
	var second := Vector2(-48, 0)
	apply_weapon_upgrade(scene, "obelisk")
	apply_weapon_upgrade(scene, "obelisk_roaming")
	var controller := weapon_controller(scene, "ObeliskController")
	assert_true(controller.can_place(first))
	controller.place(first)
	var deployed: Node2D = controller.deployed
	assert_not_null(deployed)
	assert_almost_eq(controller.redeploy_remaining, 20.0, 0.001)
	assert_false(controller.can_redeploy())
	assert_false(controller.can_place(second))
	controller.place(second)
	assert_eq(deployed.global_position, first, "Cooldown rejects early relocation")
	var old_target := spawn_target(scene, first + Vector2(35, 0))
	var new_target := spawn_target(scene, second + Vector2(-35, 0))
	await wait_physics_frames(30)
	assert_almost_eq(old_target.velocity_component.speed_scale, 0.4, 0.001)
	assert_almost_eq(new_target.velocity_component.speed_scale, 1.0, 0.001)
	assert_true(controller.redeploy_remaining < 20.0 and controller.redeploy_remaining > 19.0,
		"Cooldown ticks as gameplay advances")
	assert_false(controller.can_redeploy())
	var available := await wait_for_condition(func(): return controller.can_redeploy(), 21.0)
	assert_true(available, "Cooldown eventually completes without manually overwriting it")
	assert_true(controller.can_place(second))
	controller.place(second)
	assert_eq(controller.deployed, deployed, "Redeployment preserves the live node")
	assert_eq(deployed.global_position, second)
	assert_eq(get_tree().get_nodes_in_group("obelisks").size(), 1, "No duplicate field is created")
	assert_almost_eq(controller.redeploy_remaining, 20.0, 0.001, "Successful relocation starts the cooldown again")
	assert_false(controller.can_redeploy())
	await wait_physics_frames(24)
	assert_almost_eq(old_target.velocity_component.speed_scale, 1.0, 0.001)
	assert_almost_eq(new_target.velocity_component.speed_scale, 0.4, 0.001)
	assert_eq(old_target.health_component.current_health, 100.0)
	assert_eq(new_target.health_component.current_health, 100.0)
