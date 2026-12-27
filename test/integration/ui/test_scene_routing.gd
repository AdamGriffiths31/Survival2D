extends "res://test/helpers/arena_fixture.gd"
## The actual selector and pause/result buttons are wired through SceneRouter.


func _wait_for_route(path: String) -> bool:
	# Threaded scene loading is bounded by wall time, not simulated frames.
	# A fixed-FPS headless test can otherwise run thousands of frames before
	# a loader thread finishes deserializing large arena resources.
	var deadline := Time.get_ticks_msec() + 10000
	while Time.get_ticks_msec() < deadline:
		var active := get_tree().current_scene
		if is_instance_valid(active) and active.scene_file_path == path and not SceneRouter.is_busy():
			return true
		await get_tree().process_frame
	return false


func _choose_stage(button_name: String, stage: String, duration: float) -> Node:
	var menu := await load_scene(MENU)
	var menu_id := menu.get_instance_id()
	menu.start_button.pressed.emit()
	await wait_idle_frames(1)
	assert_true(menu.level_controls.visible)
	var button: Button = menu.level_controls.get_node(button_name)
	assert_true(button.visible)
	assert_false(button.disabled)
	button.pressed.emit()
	assert_true(SceneRouter.is_busy(), "Stage selection should go through the router")
	assert_true(await _wait_for_route(stage), "Selector should arrive at the requested arena")
	var scene := get_tree().current_scene
	assert_not_null(scene)
	if not is_instance_valid(scene) or scene.scene_file_path != stage:
		return null
	assert_false(is_instance_id_valid(menu_id))
	assert_false(get_tree().paused)
	assert_almost_eq(scene.get_node("ArenaTimeManager").timer.wait_time, duration, 0.001)
	assert_eq(SceneRouter.current_resource.resource_path, stage)
	return scene


func _return_from_pause(scene: Node) -> void:
	await tap_cancel()
	var pause := scene.get_node("PauseMenu")
	assert_true(pause.open)
	assert_true(get_tree().paused)
	var old_id := scene.get_instance_id()
	pause.get_node("%MenuButton").pressed.emit()
	await _assert_returned_menu(old_id)


func _assert_returned_menu(old_id: int) -> void:
	assert_true(await _wait_for_route(MENU), "Return button should route to the menu")
	var menu := get_tree().current_scene
	assert_not_null(menu)
	if is_instance_valid(menu) and menu.scene_file_path == MENU:
		assert_true(menu.main_controls.visible)
	assert_false(is_instance_id_valid(old_id))
	assert_false(get_tree().paused)
	assert_null(SceneRouter.current_resource, "Menu must not retain the previous stage resource")
	assert_null(get_tree().get_first_node_in_group("player"))


func test_sun_court_selector_button_and_pause_menu_return() -> void:
	var scene := await _choose_stage("DesertButton", SUN_COURT, 300.0)
	if is_instance_valid(scene):
		await _return_from_pause(scene)


func test_ember_canyon_selector_button_and_pause_menu_return() -> void:
	var scene := await _choose_stage("CanyonButton", EMBER_CANYON, 450.0)
	if is_instance_valid(scene):
		await _return_from_pause(scene)


func test_royal_crypt_selector_button_and_defeat_screen_return() -> void:
	var scene := await _choose_stage("CryptButton", ROYAL_CRYPT, 600.0)
	if not is_instance_valid(scene):
		return
	assert_false(scene.clearance_active)
	var enemies := scene.get_node("EnemyManager")
	assert_false(enemies.spawning_stopped)
	var player := scene.get_node("%Player")
	player.health_component.damage(player.health_component.current_health)
	assert_true(await wait_for_condition(func(): return scene.run_finished, 1.0))
	assert_true(enemies.spawning_stopped)
	assert_true(enemies.timer.is_stopped())
	assert_false(scene.boss_arrived)
	var result := scene.get_node_or_null("EndScreen")
	assert_not_null(result)
	if not is_instance_valid(result):
		return
	assert_true(result.defeat)
	var old_id := scene.get_instance_id()
	result.get_node("%QuitButton").pressed.emit()
	await _assert_returned_menu(old_id)
