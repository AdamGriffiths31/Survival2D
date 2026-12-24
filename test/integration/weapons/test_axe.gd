extends "res://test/helpers/weapon_fixture.gd"

const AXE_SCENE := preload("res://scences/ability/axe_ability/axe_ability.tscn")


func active_axes(scene: Node) -> Array[Node]:
	return scene.get_node("Foreground").get_children().filter(
		func(child): return child.scene_file_path == AXE_SCENE.resource_path
	)


func collision_radius(axe: Node) -> float:
	return axe.get_node("HitboxComponent/CollisionShape2D").shape.radius


func target_on_orbit(scene: Node, axe: Node, rotations: float, radius: float) -> EnemyBody:
	# Place the rat's hurtbox center on the orbit, rather than its foot origin.
	var player: Node2D = scene.get_node("%Player")
	var point: Vector2 = player.global_position + axe.base_rotation.rotated(rotations * TAU) * radius
	return spawn_target(scene, point + Vector2(0, 4))


func outside_base_reach_target(scene: Node, axe: Node, base_radius: float) -> EnemyBody:
	# Use the live target's collision center and radius. The center is beyond
	# the base blade's entire 100-unit orbit plus both collision radii.
	var player: Node2D = scene.get_node("%Player")
	var target := spawn_target(scene, player.global_position + Vector2(300, 0))
	var hurt_shape: CollisionShape2D = target.get_node("HurtboxComponent/CollisionShape2D")
	var reach: float = 100.0 + base_radius + hurt_shape.shape.radius + 1.0
	var hurt_offset := hurt_shape.global_position - target.global_position
	target.global_position = player.global_position + axe.base_rotation.rotated(1.98 * TAU) * reach - hurt_offset
	return target


func test_axe_fires_on_its_timer_hits_and_expires() -> void:
	var scene := await load_combat_arena()
	apply_weapon_upgrade(scene, "axe")
	var controller := weapon_controller(scene, "AxeAbilityController")
	var timer: Timer = controller.get_node("Timer")
	assert_almost_eq(timer.wait_time, 3.5, 0.01)
	assert_false(timer.is_stopped(), "Acquiring Axe starts its automatic timer")
	var start_tick := Engine.get_physics_frames()
	await wait_physics_frames(190)
	assert_eq(active_axes(scene).size(), 0, "Axe does not spawn before the cooldown")
	assert_true(await wait_for_condition(func(): return active_axes(scene).size() == 1, 0.5))
	var axes := active_axes(scene)
	assert_eq(axes.size(), 1, "One base blade spawns")
	if axes.is_empty():
		return
	var axe := axes[0] as Node2D
	var first_spawn_tick := Engine.get_physics_frames()
	assert_between(first_spawn_tick - start_tick, 205, 215, "Automatic cast occurs at 3.5 seconds")
	assert_almost_eq(axe.get_node("HitboxComponent").damage, 10.0, 0.01)
	var target := target_on_orbit(scene, axe, 1.5, 75.0)
	var distant := outside_base_reach_target(scene, axe, collision_radius(axe))
	await wait_physics_frames(60)
	var player: Node2D = scene.get_node("%Player")
	var distance := axe.global_position.distance_to(player.global_position)
	assert_between(distance, 25.0, 40.0, "The blade moves outward over time")
	assert_almost_eq(target.get_node("HealthComponent").current_health, 100.0, 0.01)
	assert_true(await wait_for_condition(
		func(): return target.get_node("HealthComponent").current_health < 100.0, 2.0
	), "The moving blade physically overlaps and damages the rat")
	assert_almost_eq(target.get_node("HealthComponent").current_health, 90.0, 0.01)
	assert_true(await wait_for_condition(func(): return active_axes(scene).is_empty(), 1.5))
	assert_eq(active_axes(scene).size(), 0, "The spinning axe expires")
	assert_between(Engine.get_physics_frames() - first_spawn_tick, 175, 185,
		"The axe remains active for three seconds")
	assert_almost_eq(distant.get_node("HealthComponent").current_health, 100.0, 0.01,
		"A target beyond the normal maximum orbit and hitbox remains undamaged")
	assert_true(await wait_for_condition(func(): return active_axes(scene).size() == 1, 0.8),
		"The timer spawns the next blade")
	assert_between(Engine.get_physics_frames() - first_spawn_tick, 205, 215,
		"The next cast follows the 3.5-second cooldown")
	timer.stop()


func test_axe_damage_upgrades_change_real_hit_damage() -> void:
	var scene := await load_combat_arena()
	apply_weapon_upgrade(scene, "axe")
	apply_weapon_upgrade(scene, "axe_damage")
	apply_weapon_upgrade(scene, "axe_damage")
	var controller := weapon_controller(scene, "AxeAbilityController")
	controller.get_node("Timer").stop()
	assert_almost_eq(controller.damage, 12.0, 0.01)
	controller.on_timer_timeout()
	var axes := active_axes(scene)
	assert_eq(axes.size(), 1)
	assert_almost_eq(axes[0].get_node("HitboxComponent").damage, 12.0, 0.01)
	var target := target_on_orbit(scene, axes[0], 1.5, 75.0)
	assert_true(await wait_for_condition(
		func(): return target.get_node("HealthComponent").current_health < 100.0, 3.0
	))
	assert_almost_eq(target.get_node("HealthComponent").current_health, 88.0, 0.01)


func test_great_axe_enlarges_sprite_and_hitbox_and_hits_beyond_base_reach() -> void:
	var scene := await load_combat_arena()
	apply_weapon_upgrade(scene, "axe")
	apply_weapon_upgrade(scene, "axe_size")
	var controller := weapon_controller(scene, "AxeAbilityController")
	controller.get_node("Timer").stop()
	assert_almost_eq(controller.blade_scale, 1.2, 0.01)
	apply_weapon_upgrade(scene, "axe_size")
	assert_almost_eq(controller.blade_scale, 1.4, 0.01)
	apply_weapon_upgrade(scene, "axe_size")
	apply_weapon_upgrade(scene, "axe_size")
	apply_weapon_upgrade(scene, "axe_twin")
	assert_almost_eq(controller.blade_scale, 1.6, 0.01, "Great Axe caps at rank 3")
	assert_false(controller.twin, "The exclusive Twin Axes branch cannot be applied")
	var baseline = AXE_SCENE.instantiate()
	var base_radius := collision_radius(baseline)
	baseline.free()
	controller.on_timer_timeout()
	var axes := active_axes(scene)
	assert_eq(axes.size(), 1)
	var axe := axes[0]
	assert_eq(axe.get_node("Sprite2D").scale, Vector2.ONE * 1.6)
	assert_almost_eq(collision_radius(axe), base_radius * 1.6, 0.01)
	assert_almost_eq(axe.get_node("HitboxComponent").damage, 10.0, 0.01)
	var target := outside_base_reach_target(scene, axe, base_radius)
	assert_true(await wait_for_condition(
		func(): return target.get_node("HealthComponent").current_health < 100.0, 3.0
	), "The enlarged collision shape reaches a target inaccessible to a base Axe")
	assert_almost_eq(target.get_node("HealthComponent").current_health, 90.0, 0.01)


func test_twin_axes_orbit_opposite_each_other_and_deal_reduced_damage() -> void:
	var scene := await load_combat_arena()
	apply_weapon_upgrade(scene, "axe")
	apply_weapon_upgrade(scene, "axe_damage")
	apply_weapon_upgrade(scene, "axe_damage")
	apply_weapon_upgrade(scene, "axe_twin")
	apply_weapon_upgrade(scene, "axe_size")
	var controller := weapon_controller(scene, "AxeAbilityController")
	controller.get_node("Timer").stop()
	assert_true(controller.twin)
	assert_almost_eq(controller.blade_scale, 1.0, 0.01, "The exclusive Great Axe branch is blocked")
	controller.on_timer_timeout()
	var axes := active_axes(scene)
	assert_eq(axes.size(), 2)
	if axes.size() != 2:
		return
	var first := axes[0] as Node2D
	var second := axes[1] as Node2D
	assert_almost_eq(first.base_rotation.dot(second.base_rotation), -1.0, 0.001)
	var results: Array[Array] = [[], []]
	for i in range(2):
		assert_almost_eq(axes[i].get_node("HitboxComponent").damage, 9.0, 0.01,
			"Each twin deals 75% of the upgraded 12 damage")
		assert_eq(axes[i].get_node("Sprite2D").scale, Vector2.ONE)
		var target := target_on_orbit(scene, axes[i], 1.5, 75.0)
		var health := target.get_node("HealthComponent")
		var hits := results[i]
		health.health_changed.connect(func(): hits.append(health.current_health))
	await wait_physics_frames(60)
	var player: Node2D = scene.get_node("%Player")
	var first_offset := first.global_position - player.global_position
	var second_offset := second.global_position - player.global_position
	assert_gt(first_offset.length(), 25.0)
	assert_almost_eq(first_offset.length(), second_offset.length(), 0.01)
	assert_lt((first_offset + second_offset).length(), 0.1, "Twin blades remain 180 degrees apart during their moving orbit")
	assert_true(await wait_for_condition(func(): return not results[0].is_empty() and not results[1].is_empty(), 2.0))
	if not results[0].is_empty() and not results[1].is_empty():
		assert_almost_eq(float(results[0][0]), 91.0, 0.01, "First target takes a reduced-damage physical hit")
		assert_almost_eq(float(results[1][0]), 91.0, 0.01, "Opposite target takes a reduced-damage physical hit")
