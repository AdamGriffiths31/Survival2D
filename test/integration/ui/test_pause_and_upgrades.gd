extends "res://test/helpers/arena_fixture.gd"


func test_escape_pauses_and_escape_again_resumes() -> void:
	var scene := await load_scene(SUN_COURT)
	var pause := scene.get_node("PauseMenu")
	assert_false(pause.open)
	await tap_cancel()
	assert_true(pause.open)
	assert_true(get_tree().paused)
	assert_true(pause.visible)
	await tap_cancel()
	assert_false(pause.open)
	assert_false(get_tree().paused)


func test_number_keys_are_ignored_while_the_upgrade_is_paused() -> void:
	var scene := await load_scene(SUN_COURT)
	scene.get_node("ExperienceManager").increment_experience(1.0)
	var screen := await wait_for_upgrade(scene)
	assert_not_null(screen, "Level-up should open the upgrade screen")
	await tap_cancel()
	assert_true(scene.get_node("PauseMenu").open)
	await tap_key(KEY_1)
	await tap_key(KEY_2)
	assert_true(is_instance_valid(screen))
	assert_eq(scene.get_node("UpgradeManager").current_upgrades.size(), 0)
	assert_true(get_tree().paused)


func test_main_menu_from_a_paused_upgrade_returns_to_the_title() -> void:
	var scene := await load_scene(SUN_COURT)
	scene.get_node("ExperienceManager").increment_experience(1.0)
	assert_not_null(await wait_for_upgrade(scene))
	await tap_cancel()
	var pause := scene.get_node("PauseMenu")
	assert_true(pause.open)
	pause.get_node("%MenuButton").pressed.emit()
	await wait_idle_frames(4)
	var menu := get_tree().current_scene
	assert_not_null(menu)
	assert_eq(menu.scene_file_path, MENU)
	assert_false(get_tree().paused)


func test_choosing_a_card_and_pressing_escape_immediately_keeps_pause_ownership() -> void:
	var scene := await load_scene(SUN_COURT)
	scene.get_node("ExperienceManager").increment_experience(1.0)
	var screen := await wait_for_upgrade(scene)
	assert_not_null(screen)
	var cards := screen.get_node("%CardContainer").get_children()
	assert_gt(cards.size(), 0)
	cards[0].select_card()
	await tap_cancel()
	# Let the outgoing upgrade animation finish while the pause menu owns
	# the pause. The fixture waits on physics ticks even when the game is paused.
	var manager := scene.get_node("UpgradeManager")
	await wait_for_condition(func(): return manager.active_screen == null)
	assert_null(manager.active_screen, "The selected upgrade should finish closing")
	assert_eq(manager.current_upgrades.size(), 1)
	assert_true(scene.get_node("PauseMenu").open)
	assert_true(get_tree().paused)


func test_queued_level_up_focuses_a_card_on_the_next_screen() -> void:
	var scene := await load_scene(SUN_COURT)
	scene.get_node("ExperienceManager").increment_experience(7.0)
	var first := await wait_for_upgrade(scene)
	assert_not_null(first)
	assert_eq(scene.get_node("ExperienceManager").current_level, 2)
	var manager := scene.get_node("UpgradeManager")
	var first_id := first.get_instance_id()
	var cards := first.get_node("%CardContainer").get_children()
	cards[0].select_card()
	await wait_for_condition(func():
		var active: CanvasLayer = manager.active_screen
		return is_instance_valid(active) and active.get_instance_id() != first_id
	)
	var second: CanvasLayer = manager.active_screen
	assert_true(is_instance_valid(second) and second.get_instance_id() != first_id,
		"The second queued level-up should open")
	await wait_idle_frames(2)
	var focused := get_viewport().gui_get_focus_owner()
	assert_true(is_instance_valid(focused) and focused.is_in_group("upgrade_card"),
		"The next upgrade screen should focus a card")
	assert_true(get_tree().paused)
