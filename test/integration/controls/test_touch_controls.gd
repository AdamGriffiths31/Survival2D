extends "res://test/helpers/arena_fixture.gd"

const TouchControls := preload("res://scences/ui/touch_controls.gd")
const TouchMode := preload("res://scripts/touch_mode.gd")


func _install_touch(scene: Node) -> CanvasLayer:
	# GUT treats --touch-controls as an unknown option, so the arena is put into
	# the same touch state main.gd uses when that flag is present.
	assert_false(TouchMode.enabled(), "This pass runs without --touch-controls")
	assert_null(scene.get("touch_controls"))
	var touch := TouchControls.new()
	touch.name = "TouchControls"
	scene.add_child(touch)
	scene.touch_controls = touch
	await wait_idle_frames(1)
	return touch


func test_focus_loss_pauses_and_focus_return_does_not_resume() -> void:
	var scene := await load_scene(SUN_COURT)
	var touch := await _install_touch(scene)
	assert_false(scene.get_node("PauseMenu").open)
	touch.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await wait_idle_frames(1)
	assert_true(scene.get_node("PauseMenu").open)
	assert_true(get_tree().paused)
	touch.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	await wait_idle_frames(1)
	assert_true(scene.get_node("PauseMenu").open)
	assert_true(get_tree().paused)


func test_android_back_pauses_instead_of_quitting() -> void:
	var scene := await load_scene(SUN_COURT)
	var touch := await _install_touch(scene)
	assert_false(get_tree().quit_on_go_back)
	touch.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await wait_idle_frames(1)
	assert_true(scene.get_node("PauseMenu").open)
	assert_true(get_tree().paused)
	assert_true(is_instance_valid(scene))
	assert_eq(get_tree().current_scene, scene)
