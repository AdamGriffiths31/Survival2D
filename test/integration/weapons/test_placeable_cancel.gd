extends "res://test/helpers/arena_fixture.gd"


func _unlock(scene: Node, id: String, controller_name: String) -> Node:
	scene.get_node("EnemyManager").stop_spawning()
	scene.get_node("UpgradeManager").apply_upgrade(load("res://resources/upgrades/%s.tres" % id))
	await wait_idle_frames(2)
	var controller: Node = scene.get_node("%Player").abilities.get_node_or_null(controller_name)
	assert_not_null(controller)
	return controller


func _check_cancel(scene: Node, controller: Node, key: Key) -> void:
	await tap_key(key)
	assert_true(controller.aiming, "The placement shortcut should open aiming")
	assert_true(controller.preview.visible)
	await tap_key(KEY_ESCAPE)
	assert_false(controller.aiming, "Escape should cancel aiming")
	assert_false(controller.preview.visible, "Escape should hide the preview")
	assert_false(scene.get_node("PauseMenu").open, "Cancelling aiming must not open pause")
	assert_false(get_tree().paused)
	await tap_key(KEY_ESCAPE)
	assert_true(scene.get_node("PauseMenu").open, "The next Escape should pause normally")
	assert_true(get_tree().paused)
	await tap_key(KEY_ESCAPE)
	assert_false(scene.get_node("PauseMenu").open)
	assert_false(get_tree().paused)


func test_escape_cancels_ballista_then_allows_normal_pause() -> void:
	var scene := await load_scene(SUN_COURT)
	var controller := await _unlock(scene, "ballista", "BallistaController")
	await _check_cancel(scene, controller, KEY_Q)
	assert_null(controller.deployed)


func test_escape_cancels_obelisk_then_allows_normal_pause() -> void:
	var scene := await load_scene(ROYAL_CRYPT)
	var controller := await _unlock(scene, "obelisk", "ObeliskController")
	await _check_cancel(scene, controller, KEY_E)
	assert_null(controller.deployed)


func test_escape_cancels_only_the_current_placement_preview() -> void:
	var scene := await load_scene(EMBER_CANYON)
	var ballista := await _unlock(scene, "ballista", "BallistaController")
	var obelisk := await _unlock(scene, "obelisk", "ObeliskController")
	await tap_key(KEY_Q)
	assert_true(ballista.aiming)
	await tap_key(KEY_E)
	assert_false(ballista.aiming)
	assert_false(ballista.preview.visible)
	assert_true(obelisk.aiming)
	await tap_cancel()
	assert_false(obelisk.aiming)
	assert_false(obelisk.preview.visible)
	assert_false(scene.get_node("PauseMenu").open)
	assert_false(get_tree().paused)


func test_cancel_redeploy_keeps_the_original_ballista() -> void:
	var scene := await load_scene(SUN_COURT)
	var controller := await _unlock(scene, "ballista", "BallistaController")
	scene.get_node("UpgradeManager").apply_upgrade(load("res://resources/upgrades/ballista_mobile.tres"))
	var point: Vector2 = scene.get_node("%Player").global_position + Vector2(48, 0)
	assert_true(controller.can_place(point))
	controller.place(point)
	var original: Node2D = controller.deployed
	assert_not_null(original)
	controller.redeploy_remaining = 0.0
	assert_true(controller.can_redeploy())
	await _check_cancel(scene, controller, KEY_Q)
	assert_eq(controller.deployed, original)
	assert_eq(original.global_position, point)
	assert_almost_eq(controller.redeploy_remaining, 0.0, 0.001)




func test_cancel_redeploy_keeps_the_original_obelisk() -> void:
	var scene := await load_scene(SUN_COURT)
	var controller := await _unlock(scene, "obelisk", "ObeliskController")
	scene.get_node("UpgradeManager").apply_upgrade(load("res://resources/upgrades/obelisk_roaming.tres"))
	var point: Vector2 = scene.get_node("%Player").global_position + Vector2(48, 0)
	assert_true(controller.can_place(point))
	controller.place(point)
	var original: Node2D = controller.deployed
	assert_not_null(original)
	controller.redeploy_remaining = 0.0
	assert_true(controller.can_redeploy())
	await _check_cancel(scene, controller, KEY_E)
	assert_eq(controller.deployed, original)
	assert_eq(original.global_position, point)
	assert_almost_eq(controller.redeploy_remaining, 0.0, 0.001)


func test_touch_placement_cancel_preserves_pause_ownership() -> void:
	var scene := await load_scene(SUN_COURT)
	var controller := await _unlock(scene, "ballista", "BallistaController")
	var touch: CanvasLayer = load("res://scences/ui/touch_controls.gd").new()
	touch.name = "TouchControls"
	scene.add_child(touch)
	scene.touch_controls = touch
	controller.touch_mode = true
	await wait_idle_frames(1)
	touch.begin_placement("BallistaController")
	assert_eq(touch.placement, controller)
	assert_true(controller.aiming)
	assert_true(get_tree().paused)
	await tap_cancel()
	assert_null(touch.placement)
	assert_false(touch.placement_budget)
	assert_false(controller.aiming)
	assert_false(controller.preview.visible)
	assert_false(scene.get_node("PauseMenu").open)
	assert_false(get_tree().paused)
	await tap_cancel()
	assert_true(scene.get_node("PauseMenu").open)
	assert_true(get_tree().paused)



func test_right_click_cancels_either_desktop_preview_without_pausing() -> void:
	var scene := await load_scene(SUN_COURT)
	var ballista := await _unlock(scene, "ballista", "BallistaController")
	var obelisk := await _unlock(scene, "obelisk", "ObeliskController")
	for controller in [ballista, obelisk]:
		await tap_key(controller.shortcut())
		assert_true(controller.aiming)
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_RIGHT
		event.pressed = true
		controller._unhandled_input(event)
		assert_false(controller.aiming)
		assert_false(controller.preview.visible)
		assert_null(controller.deployed)
		assert_false(scene.get_node("PauseMenu").open)
		assert_false(get_tree().paused)
