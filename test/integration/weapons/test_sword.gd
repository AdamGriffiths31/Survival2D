extends "res://test/helpers/weapon_fixture.gd"

const Stats := preload("res://scripts/combat_stats.gd")


func _controller(scene: Node) -> Node:
	return weapon_controller(scene, "SwordAbilityController")


func _swords() -> Array[SwordAbility]:
	var swords: Array[SwordAbility] = []
	for child in get_tree().get_first_node_in_group("foreground_layer").get_children():
		if child is SwordAbility:
			swords.append(child)
	return swords


func _attack(controller: Node) -> SwordAbility:
	controller.on_timer_timeout()
	var swords := _swords()
	assert_eq(swords.size(), 1, "One target should spawn exactly one sword")
	return swords[0] if not swords.is_empty() else null


func _finish_swing(sword: SwordAbility) -> void:
	var sword_id := sword.get_instance_id()
	assert_true(await wait_for_condition(func(): return not is_instance_id_valid(sword_id)),
		"The sword animation should finish and free the attack")


func test_sword_damage_reaches_the_target_once_per_swing() -> void:
	var scene := await load_combat_arena()
	var controller := _controller(scene)
	var target := spawn_target(scene, Vector2(80, 0))
	var farther := spawn_target(scene, Vector2(-120, 0))
	await wait_physics_frames(2)
	var sword := _attack(controller)
	assert_almost_eq(sword.global_position.distance_to(target.global_position), 4.0, 0.01)
	await _finish_swing(sword)
	assert_eq(target.health_component.current_health, 95.0, "Base sword deals 5 damage once")
	assert_eq(farther.health_component.current_health, 100.0, "Only the nearer isolated target was hit")

	apply_weapon_upgrade(scene, "sword_damage")
	apply_weapon_upgrade(scene, "sword_damage")
	sword = _attack(controller)
	await _finish_swing(sword)
	assert_eq(target.health_component.current_health, 79.0, "Rank 2 deals 16 real damage")


func test_sword_strict_range_and_no_target() -> void:
	var scene := await load_combat_arena()
	var controller := _controller(scene)
	controller.on_timer_timeout()
	assert_eq(_swords().size(), 0, "No enemies means no sword swing")
	var target := spawn_target(scene, Vector2(150, 0))
	await wait_physics_frames(2)
	controller.on_timer_timeout()
	assert_eq(_swords().size(), 0, "A target at the exact 150-unit boundary is out of range")
	assert_eq(target.health_component.current_health, 100.0)
	target.global_position = Vector2(149, 0)
	await wait_physics_frames(2)
	var sword := _attack(controller)
	await _finish_swing(sword)
	assert_eq(target.health_component.current_health, 95.0, "Just inside range is a valid real hit")


func test_sword_quickness_updates_live_timer_and_respects_rank_limit() -> void:
	var scene := await load_combat_arena()
	var controller := _controller(scene)
	var timer: Timer = controller.get_node("Timer")
	assert_almost_eq(timer.wait_time, 1.5, 0.001)
	apply_weapon_upgrade(scene, "sword_rate")
	assert_almost_eq(timer.wait_time, 1.35, 0.001)
	assert_false(timer.is_stopped(), "The upgrade restarts the real repeating attack timer")
	var target := spawn_target(scene, Vector2(90, 0))
	await wait_physics_frames(30)
	assert_eq(target.health_component.current_health, 100.0, "The upgraded cooldown must elapse first")
	assert_eq(_swords().size(), 0)
	assert_true(await wait_for_condition(func(): return target.health_component.current_health < 100.0),
		"The automatic timer eventually triggers real damage")
	timer.stop()
	assert_eq(target.health_component.current_health, 95.0)
	for i in 9:
		apply_weapon_upgrade(scene, "sword_rate")
	assert_almost_eq(timer.wait_time, 0.05, 0.001, "Rank 10 uses the nonzero timer floor")
	apply_weapon_upgrade(scene, "sword_rate")
	assert_eq(Stats.rank(scene.get_node("UpgradeManager").current_upgrades, "sword_rate"), 10)
	assert_almost_eq(timer.wait_time, 0.05, 0.001, "Rank 11 is rejected")
	timer.stop()


func _spawn_edge_target(scene: Node, sword: SwordAbility) -> EnemyBody:
	# At 40 units along the sword's local Y axis, the rat's hurt circle is
	# outside the original 24-unit edge but inside the enlarged 33.6-unit edge.
	# Compensate the rat hurtbox's actual (0,-4) center offset in world space.
	var point := sword.global_position + Vector2(10, 40).rotated(sword.global_rotation) + Vector2(0, 4)
	return spawn_target(scene, point)


func test_crescent_slash_hits_the_real_expanded_collision_area() -> void:
	var scene := await load_combat_arena()
	var controller := _controller(scene)
	var primary := spawn_target(scene, Vector2(80, 0))
	await wait_physics_frames(2)
	var sword := _attack(controller)
	var edge := _spawn_edge_target(scene, sword)
	await _finish_swing(sword)
	assert_eq(primary.health_component.current_health, 95.0)
	assert_eq(edge.health_component.current_health, 100.0, "Normal sword misses this fringe target")
	edge.queue_free()
	await wait_physics_frames(2)

	apply_weapon_upgrade(scene, "sword_damage")
	apply_weapon_upgrade(scene, "sword_crescent")
	apply_weapon_upgrade(scene, "sword_duelist")
	assert_true(controller.crescent)
	assert_false(controller.duelist, "Crescent locks the competing route")
	sword = _attack(controller)
	assert_eq(sword.scale, Vector2(1.4, 1.4))
	edge = _spawn_edge_target(scene, sword)
	await _finish_swing(sword)
	assert_eq(primary.health_component.current_health, 85.0)
	assert_eq(edge.health_component.current_health, 90.0, "Crescent hits the fringe target for normal sword damage")


func test_duelist_prefers_max_health_and_only_boosts_elite_hits() -> void:
	var scene := await load_combat_arena()
	var controller := _controller(scene)
	apply_weapon_upgrade(scene, "sword_damage")
	apply_weapon_upgrade(scene, "sword_duelist")
	apply_weapon_upgrade(scene, "sword_crescent")
	assert_true(controller.duelist)
	assert_false(controller.crescent, "Duelist locks the competing route")
	var ordinary := spawn_target(scene, Vector2(60, 0), 19.0)
	var threshold := spawn_target(scene, Vector2(0, 95), 20.0)
	var elite := spawn_target(scene, Vector2(0, -110), 60.0)
	var outside := spawn_target(scene, Vector2(-160, 0), 100.0)
	elite.health_component.damage(41.0) # Current HP < 20; eligibility uses maximum HP.
	await wait_physics_frames(2)
	var sword := _attack(controller)
	assert_almost_eq(sword.global_position.distance_to(elite.global_position), 4.0, 0.01)
	await _finish_swing(sword)
	assert_eq(elite.health_component.current_health, 4.0, "Duelist deals 15 damage based on maximum HP")
	assert_eq(ordinary.health_component.current_health, 19.0)
	assert_eq(threshold.health_component.current_health, 20.0)
	assert_eq(outside.health_component.current_health, 100.0, "High-HP enemy outside attack range must not be selected")
	elite.queue_free()
	await wait_physics_frames(2)
	sword = _attack(controller)
	await _finish_swing(sword)
	assert_eq(threshold.health_component.current_health, 5.0, "Exactly 20 maximum HP qualifies for bonus")
	assert_eq(ordinary.health_component.current_health, 19.0)
	threshold.queue_free()
	await wait_physics_frames(2)
	sword = _attack(controller)
	await _finish_swing(sword)
	assert_eq(ordinary.health_component.current_health, 9.0, "Duelist ordinary enemies take normal 10 damage")
