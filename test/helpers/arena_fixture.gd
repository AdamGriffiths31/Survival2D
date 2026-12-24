extends GutTest
## Shared scene loading for arena and menu integration tests.

const SUN_COURT := "res://scences/main/main.tscn"
const EMBER_CANYON := "res://scences/main/ember_canyon_main.tscn"
const ROYAL_CRYPT := "res://scences/main/royal_crypt_main.tscn"
const MENU := "res://scences/ui/start_menu.tscn"


const FixtureFrameBudget := preload("res://scripts/interface_frame_budget.gd")
const FIXTURE_SCENES := [SUN_COURT, EMBER_CANYON, ROYAL_CRYPT, MENU]
var fixture_audio: Array[Vector2] = []
var fixture_window: Dictionary = {}
var fixture_fps := 0
var fixture_quit_on_back := true
var fixture_crypt_music := false


func before_each() -> void:
	var window := get_tree().root
	fixture_window = {
		"size": window.size, "min_size": window.min_size,
		"content_scale_size": window.content_scale_size,
		"content_scale_mode": window.content_scale_mode,
		"content_scale_aspect": window.content_scale_aspect,
	}
	fixture_fps = Engine.max_fps
	fixture_quit_on_back = get_tree().quit_on_go_back
	fixture_crypt_music = MusicPlayer.crypt_active
	fixture_audio.clear()
	for bus in AudioServer.bus_count:
		fixture_audio.append(Vector2(AudioServer.get_bus_volume_db(bus), float(AudioServer.is_bus_mute(bus))))


func after_each() -> void:
	get_tree().paused = false
	var scene := get_tree().current_scene
	if scene != null and scene != self:
		scene.queue_free()
		get_tree().current_scene = null
	await wait_idle_frames(2)

	# Flush/release simulated input after removing the scene so held actions
	# cannot move or interact with the next fixture.
	Input.flush_buffered_events()
	for action in InputMap.get_actions():
		if Input.is_action_pressed(action):
			Input.action_release(action)

	# Detect product teardown bugs before restoring test-specific globals.
	# Never forcibly reset FrameBudget holders or router transition flags.
	# Report failures only: successful fixture checks must not turn a test
	# with no behavioral assertions into a passing test.
	if FixtureFrameBudget.holders != 0:
		fail_test("Scene cleanup must release interface frame budgets")
	if Engine.max_fps != fixture_fps:
		fail_test("Scene cleanup must restore its previous FPS cap")
	if get_tree().quit_on_go_back != fixture_quit_on_back:
		fail_test("Scene cleanup must restore Android Back behavior")
	if SceneRouter.is_busy():
		fail_test("Fixture must not leave a pending scene transition")
	var leaked: Array[String] = []
	for child in get_tree().root.get_children():
		if child.scene_file_path in FIXTURE_SCENES:
			leaked.append(child.scene_file_path)
	for group in ["player", "enemy", "arena_navigation", "foreground_layer", "entities_layer"]:
		if not get_tree().get_nodes_in_group(group).is_empty():
			leaked.append(group)
	if not leaked.is_empty():
		fail_test("Gameplay nodes must leave the tree: %s" % str(leaked))
	# Tests explicitly free their active scene rather than returning to the
	# menu via SceneRouter, so drop only its restart resource after cleanup.
	if not SceneRouter.is_busy():
		SceneRouter.current_resource = null

	var window := get_tree().root
	window.min_size = fixture_window.min_size
	window.content_scale_mode = fixture_window.content_scale_mode
	window.content_scale_aspect = fixture_window.content_scale_aspect
	window.content_scale_size = fixture_window.content_scale_size
	window.size = fixture_window.size
	get_tree().quit_on_go_back = fixture_quit_on_back
	MusicPlayer.set_crypt_theme(fixture_crypt_music)
	for bus in fixture_audio.size():
		AudioServer.set_bus_volume_db(bus, fixture_audio[bus].x)
		AudioServer.set_bus_mute(bus, bool(fixture_audio[bus].y))


func load_scene(path: String) -> Node:
	get_tree().paused = false
	var packed := load(path) as PackedScene
	if packed == null:
		fail_test("Scene should load: %s" % path)
		return null
	var scene := packed.instantiate()
	get_tree().root.add_child(scene)
	get_tree().current_scene = scene
	await wait_idle_frames(3)
	await wait_physics_frames(2)
	return scene


func tap_cancel() -> void:
	var pressed := InputEventAction.new()
	pressed.action = "ui_cancel"
	pressed.pressed = true
	Input.parse_input_event(pressed)
	var released := InputEventAction.new()
	released.action = "ui_cancel"
	released.pressed = false
	Input.parse_input_event(released)
	await wait_idle_frames(2)


func tap_key(keycode: Key) -> void:
	var pressed := InputEventKey.new()
	pressed.pressed = true
	pressed.keycode = keycode
	pressed.physical_keycode = keycode
	Input.parse_input_event(pressed)
	var released := InputEventKey.new()
	released.pressed = false
	released.keycode = keycode
	released.physical_keycode = keycode
	Input.parse_input_event(released)
	await wait_idle_frames(2)


func wait_for_upgrade(scene: Node, timeout_frames := 30) -> CanvasLayer:
	for _i in timeout_frames:
		var manager := scene.get_node("UpgradeManager")
		if manager.active_screen != null:
			await wait_idle_frames(2)
			return manager.active_screen
		await wait_idle_frames(1)
	return null


func wait_for_condition(condition: Callable, timeout_seconds := 2.0) -> bool:
	# SceneTree physics_frame is emitted even when the game is paused.
	# Count simulation time, not rendered frames, so animation waits work
	# at different render rates and GUT's pausable timers cannot stall.
	var ticks := ceili(timeout_seconds * Engine.physics_ticks_per_second)
	for _i in ticks:
		if condition.call():
			return true
		await get_tree().physics_frame
	return condition.call()
