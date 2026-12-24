extends "res://test/helpers/arena_fixture.gd"


func test_menu_opens_arenas_upgrades_bestiary_and_settings() -> void:
	var menu := await load_scene(MENU)
	assert_true(menu.main_controls.visible)
	menu.start_button.pressed.emit()
	await wait_idle_frames(1)
	assert_true(menu.level_controls.visible)
	assert_eq(menu.desert_button.text, "SUN COURT")
	assert_eq(menu.canyon_button.text, "EMBER CANYON")
	assert_eq(menu.crypt_button.text, "ROYAL CRYPT")
	await tap_cancel()
	assert_true(menu.main_controls.visible)

	menu.upgrades_button.pressed.emit()
	await wait_idle_frames(1)
	assert_true(menu.upgrade_guide.visible)
	assert_eq(menu.upgrade_guide.cards.size(), 6)
	await tap_cancel()
	assert_true(menu.main_controls.visible)

	menu.bestiary_button.pressed.emit()
	await wait_idle_frames(1)
	assert_true(menu.bestiary.visible)
	await tap_cancel()
	assert_true(menu.main_controls.visible)

	menu.settings_button.pressed.emit()
	await wait_idle_frames(1)
	assert_true(menu.settings_controls.visible)
	await tap_cancel()
	assert_true(menu.main_controls.visible)


func test_upgrade_guide_opens_a_weapon_path_and_returns() -> void:
	var menu := await load_scene(MENU)
	menu.show_upgrade_guide(true)
	await wait_idle_frames(1)
	menu.upgrade_guide.cards[0].pressed.emit()
	await wait_idle_frames(1)
	assert_true(menu.upgrade_guide.path_map.visible)
	await tap_cancel()
	assert_true(menu.upgrade_guide.visible)
	assert_false(menu.upgrade_guide.path_map.visible)
	await tap_cancel()
	assert_true(menu.main_controls.visible)
