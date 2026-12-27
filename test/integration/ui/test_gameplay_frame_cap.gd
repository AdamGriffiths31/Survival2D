extends "res://test/helpers/weapon_fixture.gd"

const TouchControls := preload("res://scences/ui/touch_controls.gd")
var original_cap := 0


func before_each() -> void:
	super.before_each()
	original_cap = Engine.max_fps
	Engine.max_fps = 144
	fixture_fps = 144


func after_each() -> void:
	await super.after_each()
	Engine.max_fps = original_cap


func test_held_direction_upgrade_keeps_combat_frame_cap_and_speed() -> void:
	var scene := await load_combat_arena()
	var player = scene.get_node("%Player")
	var manager := scene.get_node("UpgradeManager")
	manager.upgrade_pool.clear()
	manager.upgrade_pool.add_item(load("res://resources/upgrades/sword_damage.tres"), 10)
	Input.action_press("move_right")
	await wait_physics_frames(24)
	assert_almost_eq(player.velocity.length(), 90.0, 0.5)
	scene.get_node("ExperienceManager").increment_experience(1.0)
	assert_not_null(await wait_for_upgrade(scene))
	var position: Vector2 = player.global_position
	assert_true(get_tree().paused)
	assert_eq(Engine.max_fps, 144)
	await wait_physics_frames(15)
	assert_eq(player.global_position, position)
	await tap_key(KEY_1)
	var cap_changed := false
	for i in 120:
		if Engine.max_fps != 144:
			cap_changed = true
		if manager.active_screen == null:
			break
		await get_tree().physics_frame
	assert_false(cap_changed, "The frame cap must not change during the closing animation")
	assert_null(manager.active_screen)
	assert_false(get_tree().paused)
	var maximum := 0.0
	var previous: Vector2 = player.global_position
	for i in 15:
		await get_tree().physics_frame
		maximum = maxf(maximum, player.global_position.distance_to(previous) * Engine.physics_ticks_per_second)
		previous = player.global_position
	Input.action_release("move_right")
	assert_between(maximum, 89.0, 90.1, "Held movement resumes at its normal cap")
	assert_eq(Engine.max_fps, 144)


func test_pause_overlay_and_nested_upgrade_keep_combat_frame_cap() -> void:
	var scene := await load_combat_arena()
	await tap_cancel()
	assert_true(get_tree().paused)
	assert_eq(Engine.max_fps, 144)
	await tap_cancel()
	assert_false(get_tree().paused)
	assert_eq(Engine.max_fps, 144)
	scene.get_node("ExperienceManager").increment_experience(1.0)
	assert_not_null(await wait_for_upgrade(scene))
	await tap_cancel()
	assert_true(scene.get_node("PauseMenu").open)
	assert_eq(Engine.max_fps, 144)
	await tap_cancel()
	assert_false(scene.get_node("PauseMenu").open)
	assert_true(get_tree().paused)
	assert_eq(Engine.max_fps, 144)


func test_touch_placement_and_focus_loss_keep_combat_frame_cap() -> void:
	var scene := await load_combat_arena()
	var touch := TouchControls.new()
	scene.add_child(touch)
	scene.touch_controls = touch
	await wait_idle_frames(1)
	apply_weapon_upgrade(scene, "ballista")
	var controller := weapon_controller(scene, "BallistaController")
	controller.touch_mode = true
	touch.begin_placement()
	assert_true(touch.placement_active)
	assert_true(get_tree().paused)
	assert_eq(Engine.max_fps, 144)
	touch.cancel_placement()
	assert_false(get_tree().paused)
	assert_eq(Engine.max_fps, 144)
	touch.begin_placement()
	touch.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_true(get_tree().paused)
	assert_false(touch.placement_active)
	assert_eq(Engine.max_fps, 144)
	scene.get_node("PauseMenu").close_pause()
	assert_false(get_tree().paused)
	assert_eq(Engine.max_fps, 144)


func test_standalone_menu_and_terminal_result_still_conserve_frames() -> void:
	var menu := await load_scene(MENU)
	assert_eq(Engine.max_fps, 60)
	SceneRouter.start_stage(SUN_COURT)
	var entered := await _wait_for_stage(SUN_COURT)
	assert_true(entered)
	if not entered:
		return
	var scene := get_tree().current_scene
	assert_eq(Engine.max_fps, 144)
	scene.finish_run(true)
	assert_eq(Engine.max_fps, 60)
	assert_true(get_tree().paused)
	var old_id := scene.get_instance_id()
	SceneRouter.restart_stage()
	var restarted := await _wait_for_stage(SUN_COURT, old_id)
	assert_true(restarted)
	if not restarted:
		return
	assert_eq(Engine.max_fps, 144)
	assert_false(get_tree().paused)
	SceneRouter.return_to_menu()
	assert_true(await _wait_for_stage(MENU))
	assert_eq(Engine.max_fps, 60)


func _wait_for_stage(path: String, previous_id := 0) -> bool:
	# Threaded asset loading uses wall time, not artificially accelerated physics.
	var deadline := Time.get_ticks_msec() + 10000
	while Time.get_ticks_msec() < deadline:
		var scene := get_tree().current_scene
		if is_instance_valid(scene) and scene.scene_file_path == path and scene.get_instance_id() != previous_id and not SceneRouter.is_busy():
			return true
		await get_tree().process_frame
	return false
