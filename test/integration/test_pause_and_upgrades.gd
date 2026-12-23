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
	# The tree may be paused here, and a paused SceneTree timer would never finish.
	await wait_idle_frames(20)
	# The choice may finish, but Escape during the close must not resume play
	# underneath an open pause menu or a still-pending upgrade.
	if scene.get_node("PauseMenu").open:
		assert_true(get_tree().paused)
	elif scene.get_node("UpgradeManager").active_screen != null or scene.get_node("UpgradeManager").pending_levels > 0:
		assert_true(get_tree().paused)
	else:
		assert_eq(scene.get_node("UpgradeManager").current_upgrades.size(), 1)


func test_queued_level_up_focuses_a_card_on_the_next_screen() -> void:
	var scene := await load_scene(SUN_COURT)
	scene.get_node("ExperienceManager").increment_experience(7.0)
	var first := await wait_for_upgrade(scene)
	assert_not_null(first)
	assert_eq(scene.get_node("ExperienceManager").current_level, 2)
	var cards := first.get_node("%CardContainer").get_children()
	cards[0].select_card()
	var second: CanvasLayer = null
	for _i in 40:
		await wait_idle_frames(1)
		var active = scene.get_node("UpgradeManager").active_screen
		if active != null and active != first:
			second = active
			break
	assert_not_null(second, "The second queued level-up should open")
	await wait_idle_frames(3)
	var focused := get_viewport().gui_get_focus_owner()
	assert_not_null(focused, "The next upgrade screen should focus a card")
	assert_true(focused.is_in_group("upgrade_card"))
	assert_true(get_tree().paused)
