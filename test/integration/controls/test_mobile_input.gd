extends "res://test/helpers/weapon_fixture.gd"

const TouchControls := preload("res://scences/ui/touch_controls.gd")


func _touch_scene() -> Node:
	var scene := await load_combat_arena()
	var touch := TouchControls.new()
	touch.name = "TouchControls"
	scene.add_child(touch)
	scene.touch_controls = touch
	await wait_idle_frames(1)
	return scene


func _press(touch: CanvasLayer, index: int, at: Vector2, pressed := true) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = pressed
	touch._input(event)


func _drag(touch: CanvasLayer, index: int, at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = at
	touch._input(event)


func _tap(touch: CanvasLayer, at: Vector2, index := 0) -> void:
	_press(touch, index, at)
	_press(touch, index, at, false)


func _add_weapon(scene: Node, id: String, controller_name: String) -> Node:
	apply_weapon_upgrade(scene, id)
	var controller := weapon_controller(scene, controller_name)
	controller.touch_mode = true
	scene.touch_controls.refresh_ballista_button()
	return controller


func _world_tap(touch: CanvasLayer, scene: Node, point: Vector2) -> void:
	var screen_position: Vector2 = scene.get_node("%Player").get_canvas_transform() * point
	_tap(touch, screen_position)


func test_floating_joystick_has_deadzone_caps_drag_and_moves_player() -> void:
	var scene := await _touch_scene()
	var touch = scene.touch_controls
	var player = scene.get_node("%Player")
	var start: Vector2 = player.global_position
	var origin := Vector2(140, 100)
	assert_eq(touch.finger, -1)
	_press(touch, 3, origin)
	assert_eq(touch.finger, 3)
	assert_eq(touch.origin, origin)
	_drag(touch, 3, origin + Vector2(4, 0))
	assert_eq(player.touch_movement, Vector2.ZERO)
	_drag(touch, 3, origin + Vector2(100, 100))
	assert_almost_eq(touch.displacement.length(), 38.0, 0.001)
	assert_almost_eq(player.touch_movement.length(), 1.0, 0.001)
	assert_almost_eq(player.touch_movement.x, player.touch_movement.y, 0.001)
	await wait_physics_frames(30)
	assert_gt(player.global_position.x, start.x)
	assert_gt(player.global_position.y, start.y)
	_press(touch, 3, origin, false)
	assert_eq(touch.finger, -1)
	assert_eq(player.touch_movement, Vector2.ZERO)
	assert_eq(touch.displacement, Vector2.ZERO)


func test_other_fingers_do_not_steal_or_release_movement() -> void:
	var scene := await _touch_scene()
	var touch = scene.touch_controls
	var player = scene.get_node("%Player")
	var origin := Vector2(150, 100)
	_press(touch, 0, origin)
	_drag(touch, 0, origin + Vector2(35, 0))
	assert_eq(player.touch_movement, Vector2.RIGHT)
	_press(touch, 1, Vector2(220, 100))
	_drag(touch, 1, Vector2(220, 150))
	assert_eq(touch.finger, 0)
	assert_eq(player.touch_movement, Vector2.RIGHT)
	_press(touch, 1, Vector2(220, 150), false)
	assert_eq(player.touch_movement, Vector2.RIGHT)
	_press(touch, 0, origin, false)
	assert_eq(player.touch_movement, Vector2.ZERO)
	assert_eq(touch.finger, -1)


func test_pause_during_drag_clears_movement_and_requires_new_press() -> void:
	var scene := await _touch_scene()
	var touch = scene.touch_controls
	var player = scene.get_node("%Player")
	_press(touch, 0, Vector2(140, 100))
	_drag(touch, 0, Vector2(175, 100))
	assert_eq(player.touch_movement, Vector2.RIGHT)
	_tap(touch, touch.pause_bounds().get_center(), 1)
	assert_true(scene.get_node("PauseMenu").open)
	assert_true(get_tree().paused)
	assert_eq(touch.finger, -1)
	assert_eq(player.touch_movement, Vector2.ZERO)
	var stopped_at: Vector2 = player.global_position
	await wait_physics_frames(15)
	assert_eq(player.global_position, stopped_at)
	scene.get_node("PauseMenu").close_pause()
	_drag(touch, 0, Vector2(195, 100))
	assert_eq(player.touch_movement, Vector2.ZERO, "The old finger is ignored after resume")
	_press(touch, 2, Vector2(200, 125))
	_drag(touch, 2, Vector2(230, 125))
	assert_eq(player.touch_movement, Vector2.RIGHT)
	_press(touch, 2, Vector2(230, 125), false)


func test_touch_ballista_rejects_invalid_position_then_confirms_valid_tap() -> void:
	var scene := await _touch_scene()
	var touch = scene.touch_controls
	var player = scene.get_node("%Player")
	var ballista := _add_weapon(scene, "ballista", "BallistaController")
	_tap(touch, touch.place_bounds().get_center())
	assert_eq(touch.placement, ballista)
	assert_true(get_tree().paused)
	assert_false(ballista.preview.visible)
	_tap(touch, touch.place_bounds().get_center())
	assert_null(ballista.deployed, "Confirm before selecting a point does nothing")
	_world_tap(touch, scene, player.global_position)
	assert_true(touch.selected_point)
	assert_false(ballista.preview.valid)
	_tap(touch, touch.place_bounds().get_center())
	assert_null(ballista.deployed)
	assert_true(get_tree().paused)
	var point: Vector2 = player.global_position + Vector2(48, 0)
	_world_tap(touch, scene, point)
	assert_true(ballista.preview.valid)
	_tap(touch, touch.place_bounds().get_center())
	assert_not_null(ballista.deployed)
	assert_true(ballista.deployed.global_position.is_equal_approx(point))
	assert_null(touch.placement)
	assert_false(touch.placement_budget)
	assert_false(get_tree().paused)
	assert_eq(player.touch_movement, Vector2.ZERO)


func test_touch_two_weapon_buttons_and_actual_relocation() -> void:
	var scene := await _touch_scene()
	var touch = scene.touch_controls
	var player = scene.get_node("%Player")
	var ballista := _add_weapon(scene, "ballista", "BallistaController")
	apply_weapon_upgrade(scene, "ballista_mobile")
	var obelisk := _add_weapon(scene, "obelisk", "ObeliskController")
	apply_weapon_upgrade(scene, "obelisk_roaming")
	assert_false(touch.place_bounds().intersects(touch.obelisk_bounds()))
	_tap(touch, touch.place_bounds().get_center())
	var first: Vector2 = player.global_position + Vector2(48, 0)
	_world_tap(touch, scene, first)
	_tap(touch, touch.place_bounds().get_center())
	assert_not_null(ballista.deployed)
	_tap(touch, touch.obelisk_bounds().get_center())
	assert_eq(touch.placement, obelisk)
	var second: Vector2 = player.global_position + Vector2(-48, 0)
	_world_tap(touch, scene, second)
	_tap(touch, touch.place_bounds().get_center())
	assert_not_null(obelisk.deployed)
	assert_true(obelisk.deployed.global_position.is_equal_approx(second))
	var original: Node2D = obelisk.deployed
	# Cooldown itself has a full simulation-time regression in the weapon tests.
	obelisk.redeploy_remaining = 0.0
	touch.refresh_ballista_button()
	assert_true(touch.obelisk_label.begins_with("Move "))
	_tap(touch, touch.obelisk_bounds().get_center())
	var destination: Vector2 = player.global_position + Vector2(0, -65)
	_world_tap(touch, scene, destination)
	assert_true(obelisk.preview.valid)
	_tap(touch, touch.place_bounds().get_center())
	assert_eq(obelisk.deployed, original)
	assert_true(original.global_position.is_equal_approx(destination))
	assert_true(ballista.deployed.global_position.is_equal_approx(first))
	assert_false(get_tree().paused)


func test_android_back_cancels_placement_before_pausing() -> void:
	var scene := await _touch_scene()
	var touch = scene.touch_controls
	var ballista := _add_weapon(scene, "ballista", "BallistaController")
	_tap(touch, touch.place_bounds().get_center())
	touch.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	assert_null(touch.placement)
	assert_false(ballista.aiming)
	assert_false(get_tree().paused)
	touch.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	assert_true(scene.get_node("PauseMenu").open)
	assert_true(get_tree().paused)


func test_focus_loss_during_placement_transfers_pause_ownership() -> void:
	var scene := await _touch_scene()
	var touch = scene.touch_controls
	var ballista := _add_weapon(scene, "ballista", "BallistaController")
	_tap(touch, touch.place_bounds().get_center())
	touch.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_null(touch.placement)
	assert_false(ballista.aiming)
	assert_false(touch.placement_budget)
	assert_true(scene.get_node("PauseMenu").open)
	assert_true(get_tree().paused)
	touch.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	assert_true(get_tree().paused)
	scene.get_node("PauseMenu").close_pause()
	assert_false(get_tree().paused)


func test_focus_loss_during_upgrade_preserves_the_pending_card() -> void:
	var scene := await _touch_scene()
	var touch = scene.touch_controls
	var manager := scene.get_node("UpgradeManager")
	scene.get_node("ExperienceManager").increment_experience(1.0)
	var screen := await wait_for_upgrade(scene)
	assert_not_null(screen)
	touch.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_true(scene.get_node("PauseMenu").open)
	assert_true(get_tree().paused)
	touch.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	scene.get_node("PauseMenu").close_pause()
	assert_true(get_tree().paused, "Upgrade still owns pause after resume")
	assert_eq(manager.active_screen, screen)
	screen.get_node("%CardContainer").get_child(0).select_card()
	assert_true(await wait_for_condition(func(): return manager.active_screen == null))
	assert_false(get_tree().paused)
	assert_eq(manager.current_upgrades.size(), 1)




func test_keyboard_diagonal_normalizes_and_release_decelerates() -> void:
	var scene := await load_combat_arena()
	var player = scene.get_node("%Player")
	Input.action_press("move_right")
	Input.action_press("move_down")
	await wait_physics_frames(60)
	var speed: Vector2 = player.velocity
	Input.action_release("move_right")
	Input.action_release("move_down")
	assert_almost_eq(speed.length(), 90.0, 0.5)
	assert_almost_eq(speed.x, speed.y, 0.5)
	assert_gt(player.global_position.x, 0.0)
	assert_gt(player.global_position.y, 0.0)
	await wait_physics_frames(90)
	assert_lt(player.velocity.length(), 0.5)


func test_touch_buttons_relayout_inside_wide_viewports_and_clear_held_touch() -> void:
	var scene := await _touch_scene()
	var touch = scene.touch_controls
	_add_weapon(scene, "ballista", "BallistaController")
	_add_weapon(scene, "obelisk", "ObeliskController")
	var root := get_tree().root
	var original_size := root.size
	var original_scale_size := root.content_scale_size
	var original_scale_mode := root.content_scale_mode
	root.content_scale_size = Vector2i.ZERO
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	for size in [Vector2i(640, 360), Vector2i(800, 360), Vector2i(840, 360)]:
		_press(touch, 1, Vector2(140, 100))
		_drag(touch, 1, Vector2(180, 100))
		root.size = size
		await wait_idle_frames(2)
		var view := root.get_visible_rect()
		assert_eq(view.size, Vector2(size))
		assert_true(view.encloses(touch.pause_bounds()))
		assert_true(view.encloses(touch.place_bounds()))
		assert_true(view.encloses(touch.obelisk_bounds()))
		assert_true(view.encloses(touch.cancel_bounds()))
		assert_false(touch.place_bounds().intersects(touch.obelisk_bounds()))
		if size != Vector2i(640, 360):
			assert_eq(touch.finger, -1, "A viewport change invalidates the old touch")
			assert_eq(scene.get_node("%Player").touch_movement, Vector2.ZERO)
		_press(touch, 1, Vector2(180, 100), false)
	root.content_scale_mode = original_scale_mode
	root.content_scale_size = original_scale_size
	root.size = original_size
