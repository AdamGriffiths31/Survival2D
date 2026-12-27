extends "res://test/helpers/weapon_fixture.gd"

const VIAL := preload("res://scences/game_object/experience_vial/experience_vial.tscn")


func _spawn_vial(scene: Node, point: Vector2) -> Node2D:
	var vial := VIAL.instantiate() as Node2D
	var entities := scene.get_node("Entites") as Node2D
	vial.position = entities.to_local(point)
	entities.add_child(vial)
	return vial


func _select_upgrade(manager: Node) -> void:
	var screen = manager.active_screen
	assert_not_null(screen, "Collected XP should open a real upgrade selection")
	assert_true(get_tree().paused)
	if not is_instance_valid(screen):
		return
	screen.get_node("%CardContainer").get_children()[0].select_card()
	assert_true(await wait_for_condition(func(): return manager.active_screen == null and not get_tree().paused))


func test_pickup_collision_collects_once_and_crosses_multiple_levels() -> void:
	var scene := await load_combat_arena()
	var player := scene.get_node("%Player") as Node2D
	var experience := scene.get_node("ExperienceManager")
	var upgrades := scene.get_node("UpgradeManager")
	watch_signals(experience)
	var vial := _spawn_vial(scene, player.global_position + Vector2(85, 0))
	await wait_physics_frames(10)
	assert_false(vial.collecting, "A distant vial cannot collect itself")
	assert_eq(experience.total_experience, 0.0)
	var id := vial.get_instance_id()
	player.global_position += Vector2(45, 0)
	assert_true(await wait_for_condition(func(): return experience.total_experience == 1.0))
	assert_true(await wait_for_condition(func(): return not is_instance_id_valid(id)))
	assert_eq(experience.current_level, 1)
	assert_eq(experience.current_experience, 0.0)
	assert_eq(experience.target_experience, 6)
	assert_signal_emit_count(experience, "level_up", 1)
	await _select_upgrade(upgrades)

	# Concurrent overlapping pickups drive actual collection tweens and XP signals.
	# Sun Court needs six more XP for level two; the seventh remains as progress.
	var vial_ids: Array[int] = []
	for i in 7:
		vial_ids.append(_spawn_vial(scene, player.global_position + Vector2(20 + 2 * i, 0)).get_instance_id())
	assert_true(await wait_for_condition(func(): return experience.current_level == 2))
	assert_signal_emit_count(experience, "level_up", 2)
	await _select_upgrade(upgrades)
	assert_true(await wait_for_condition(func(): return experience.total_experience == 8.0))
	for vial_id in vial_ids:
		assert_true(await wait_for_condition(func(): return not is_instance_id_valid(vial_id)))
	assert_eq(experience.current_level, 2)
	assert_eq(experience.current_experience, 1.0)
	assert_eq(experience.target_experience, 11)
	await wait_physics_frames(35)
	assert_eq(experience.total_experience, 8.0, "Each vial awards exactly one XP")
	assert_signal_emit_count(experience, "level_up", 2, "No duplicate level-ups after pickups are gone")
