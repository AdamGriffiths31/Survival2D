extends "res://test/helpers/arena_fixture.gd"

const Catalog := preload("res://scripts/upgrade_catalog.gd")
const UpgradeCard := preload("res://scences/ui/ability_upgrade_card.gd")
const BUSES := ["music", "sfx"]
var saved_audio := {}
var temporary_settings := ""


func before_each() -> void:
	for title: String in BUSES:
		var bus := AudioServer.get_bus_index(title)
		saved_audio[title] = [AudioServer.get_bus_volume_db(bus), AudioServer.is_bus_mute(bus)]


func after_each() -> void:
	await super.after_each()
	for title: String in saved_audio:
		var bus := AudioServer.get_bus_index(title)
		AudioServer.set_bus_volume_db(bus, saved_audio[title][0])
		AudioServer.set_bus_mute(bus, saved_audio[title][1])
	saved_audio.clear()
	if not temporary_settings.is_empty() and FileAccess.file_exists(temporary_settings):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary_settings))
	temporary_settings = ""


func _assert_guide_cards(cards: Array, expected: Array) -> void:
	assert_eq(cards.size(), expected.size())
	for i in mini(cards.size(), expected.size()):
		var upgrade: AbilityUpgrade = load("res://resources/upgrades/%s.tres" % expected[i])
		var card: Panel = cards[i]
		assert_eq(card.name, StringName(upgrade.id))
		assert_eq(card.get_node("UpgradeLimit").get_meta("levels"), upgrade.max_quantity)
		var labels := card.get_children().filter(func(child): return child is Label)
		assert_eq(labels.size(), 2)
		assert_eq(labels[0].text, upgrade.name)
		assert_eq(labels[1].text, UpgradeCard.effect_for(upgrade.id))
		assert_true(card.tooltip_text.contains(UpgradeCard.effect_for(upgrade.id)))
		if Catalog.exclusive_alternative(upgrade) != null:
			assert_true(card.tooltip_text.contains(Catalog.exclusive_alternative(upgrade).name))


func test_every_guide_card_renders_its_real_upgrade_paths_and_ranks() -> void:
	var menu := await load_scene(MENU)
	menu.upgrades_button.pressed.emit()
	await wait_idle_frames(1)
	var guide = menu.upgrade_guide
	var expected_names := ["Sword", "Axe", "Lightning Staff", "Ballista", "Sunstone Obelisk", "Movement"]
	var shared := [
		["sword_damage", "sword_rate"],
		["axe_damage"],
		["lightning_damage", "lightning_chain", "lightning_rate"],
		["ballista_damage", "ballista_rate", "ballista_range"],
		["obelisk_radius"],
		["player_speed"],
	]
	var branches := [
		["sword_crescent", "sword_duelist"], ["axe_size", "axe_twin"],
		["lightning_static", "lightning_overcharge"], ["ballista_pierce", "ballista_mobile"],
		["obelisk_deep", "obelisk_roaming"], [],
	]
	assert_eq(guide.cards.size(), 6)
	for i in expected_names.size():
		assert_eq(guide.cards[i].text, expected_names[i])
		guide.cards[i].pressed.emit()
		await wait_idle_frames(2)
		assert_eq(guide.selected, i)
		assert_true(guide.path_map.visible)
		assert_false(guide.gallery.visible)
		_assert_guide_cards(guide.path_map.shared_cards, shared[i])
		_assert_guide_cards(guide.path_map.branch_cards, branches[i])
		guide.back_button.pressed.emit()
		await wait_idle_frames(1)
		assert_true(guide.gallery.visible)
		assert_false(guide.path_map.visible)
		assert_eq(get_viewport().gui_get_focus_owner(), guide.cards[i])
	guide.back_button.pressed.emit()
	await wait_idle_frames(1)
	assert_true(menu.main_controls.visible)


func test_bestiary_contains_all_seven_live_texture_portraits() -> void:
	var menu := await load_scene(MENU)
	menu.bestiary_button.pressed.emit()
	await wait_idle_frames(2)
	var gallery = menu.bestiary
	var ids := ["Rat", "Wizard", "Brute", "Wraith", "Mummy", "Colossus", "Pharaoh"]
	var paths := [
		"res://scences/game_object/basic_enemy/basic_enemy.png",
		"res://scences/game_object/wizard_enemy.png",
		"res://scences/game_object/brute_enemy/brute.svg",
		"res://scences/game_object/wraith_enemy/wraith.png",
		"res://scences/game_object/mummy_enemy/mummy.svg",
		"res://scences/game_object/colossus_enemy/colossus.png",
		"res://scences/game_object/pharaoh_enemy/pharaoh.svg",
	]
	assert_eq(gallery.cards.size(), 7)
	assert_eq(gallery.rows.get_child_count(), 2)
	for i in ids.size():
		assert_eq(gallery.cards[i].name, StringName(ids[i]))
		var texture: Texture2D = gallery.PORTRAITS[i].texture
		assert_not_null(texture)
		assert_eq(texture.resource_path, paths[i])
		assert_gt(texture.get_width(), 0)
		assert_gt(texture.get_height(), 0)
	gallery.back_button.pressed.emit()
	await wait_idle_frames(1)
	assert_true(menu.main_controls.visible)
	assert_false(gallery.visible)


func _load_settings_menu(path: String) -> Node:
	var packed: PackedScene = load(MENU)
	var menu := packed.instantiate()
	menu.settings_path = path
	get_tree().root.add_child(menu)
	get_tree().current_scene = menu
	await wait_idle_frames(3)
	return menu


func test_audio_sliders_set_real_bus_levels_and_persist_to_next_menu() -> void:
	# Isolate disk writes from the player's real user:// settings.
	temporary_settings = "res://tmp/logs/gut_audio_%d.cfg" % Time.get_ticks_usec()
	var config := ConfigFile.new()
	config.set_value("audio", "music", 37)
	config.set_value("audio", "sfx", 62)
	assert_eq(config.save(temporary_settings), OK)
	var menu := await _load_settings_menu(temporary_settings)
	assert_eq(menu.music_percent, 37)
	assert_eq(menu.effects_percent, 62)
	menu.settings_button.pressed.emit()
	await wait_idle_frames(1)
	menu.music_slider.value = 25.0
	menu.effects_slider.value = 0.0
	await wait_idle_frames(2)
	var music := AudioServer.get_bus_index("music")
	var effects := AudioServer.get_bus_index("sfx")
	assert_almost_eq(AudioServer.get_bus_volume_db(music), linear_to_db(0.25), 0.01)
	assert_false(AudioServer.is_bus_mute(music))
	assert_true(AudioServer.is_bus_mute(effects))
	var saved := ConfigFile.new()
	assert_eq(saved.load(temporary_settings), OK)
	assert_eq(saved.get_value("audio", "music"), 25)
	assert_eq(saved.get_value("audio", "sfx"), 0)
	menu.queue_free()
	get_tree().current_scene = null
	await wait_idle_frames(2)
	AudioServer.set_bus_volume_db(music, 0.0)
	AudioServer.set_bus_mute(effects, false)
	var fresh := await _load_settings_menu(temporary_settings)
	assert_eq(fresh.music_slider.value, 25.0)
	assert_eq(fresh.effects_slider.value, 0.0)
	assert_almost_eq(AudioServer.get_bus_volume_db(music), linear_to_db(0.25), 0.01)
	assert_true(AudioServer.is_bus_mute(effects))
	fresh.effects_slider.value = 40.0
	assert_false(AudioServer.is_bus_mute(effects))
	assert_almost_eq(AudioServer.get_bus_volume_db(effects), linear_to_db(0.4), 0.01)


func test_crypt_music_switches_to_looping_track_and_returns_to_normal() -> void:
	var normal_track: AudioStream = MusicPlayer.normal_track
	var normal_gain: float = MusicPlayer.normal_volume
	await load_scene(ROYAL_CRYPT)
	assert_true(MusicPlayer.crypt_active)
	assert_eq(MusicPlayer.stream, MusicPlayer.crypt_track)
	assert_eq(MusicPlayer.crypt_track.loop_mode, AudioStreamWAV.LOOP_FORWARD)
	assert_eq(MusicPlayer.crypt_track.loop_begin, 0)
	assert_gt(MusicPlayer.crypt_track.loop_end, 0)
	assert_almost_eq(MusicPlayer.volume_db, -22.0, 0.001)
	MusicPlayer.set_crypt_theme(false)
	assert_false(MusicPlayer.crypt_active)
	assert_eq(MusicPlayer.stream, normal_track)
	assert_almost_eq(MusicPlayer.volume_db, normal_gain, 0.001)


func test_hud_tracks_health_time_level_and_xp_after_an_upgrade() -> void:
	var scene := await load_scene(SUN_COURT)
	scene.get_node("EnemyManager").stop_spawning()
	var player = scene.get_node("%Player")
	var timer = scene.get_node("ArenaTimeUI")
	var hearts = timer.get_node("Hearts")
	var xp = scene.get_node("ExperienceBar")
	assert_eq(hearts.filled, 10)
	assert_eq(xp.level, 0)
	assert_eq(xp.current, 0)
	assert_eq(xp.target, 1)
	assert_true(player.take_damage(2))
	assert_eq(hearts.filled, 8)
	assert_eq(hearts.previous, 10)
	assert_gt(hearts.flash, 0.0)
	await wait_physics_frames(65)
	assert_between(timer.seconds, 1, 2)
	scene.get_node("ExperienceManager").increment_experience(4.0)
	var screen := await wait_for_upgrade(scene)
	assert_not_null(screen)
	assert_eq(xp.level, 1)
	assert_eq(xp.current, 3)
	assert_eq(xp.target, 6)
	assert_false(xp.visible)
	assert_false(timer.visible)
	screen.get_node("%CardContainer").get_child(0).select_card()
	assert_true(await wait_for_condition(func(): return scene.get_node("UpgradeManager").active_screen == null))
	assert_true(xp.visible)
	assert_true(timer.visible)
	assert_true(await wait_for_condition(func(): return is_equal_approx(xp.fill, 0.5), 1.0))
