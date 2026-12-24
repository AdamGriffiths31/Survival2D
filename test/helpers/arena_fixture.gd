extends GutTest
## Shared scene loading for arena and menu integration tests.

const SUN_COURT := "res://scences/main/main.tscn"
const EMBER_CANYON := "res://scences/main/ember_canyon_main.tscn"
const ROYAL_CRYPT := "res://scences/main/royal_crypt_main.tscn"
const MENU := "res://scences/ui/start_menu.tscn"


func after_each() -> void:
	get_tree().paused = false
	var scene := get_tree().current_scene
	if scene != null and scene != self:
		scene.queue_free()
		get_tree().current_scene = null
	await wait_idle_frames(2)
	MusicPlayer.set_crypt_theme(false)


func load_scene(path: String) -> Node:
	get_tree().paused = false
	var packed := load(path) as PackedScene
	assert_not_null(packed, "Scene should load: %s" % path)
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
