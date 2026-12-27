extends SceneTree
## Confirms --touch-controls enables touch mode and adds the run controls.
## GUT cannot receive that flag, so this check runs as its own Godot process.

const TouchMode := preload("res://scripts/touch_mode.gd")


func _initialize() -> void:
	if not TouchMode.enabled():
		push_error("Touch mode stayed off with --touch-controls")
		quit(1)
		return
	var packed := load("res://scences/main/main.tscn") as PackedScene
	var scene := packed.instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	var touch = scene.get("touch_controls")
	if touch == null:
		push_error("Touch controls were not added to the arena")
		quit(1)
		return
	if quit_on_go_back:
		push_error("Touch mode still quits on Android Back")
		quit(1)
		return
	print("TOUCH_MODE_OK")
	quit(0)
