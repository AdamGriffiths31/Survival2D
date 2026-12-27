extends SceneTree
## Standalone input-dispatch smoke test: the game receives real viewport events,
## without GUT's GUI intercepting them. Run with -- --touch-controls.

const MENU := "res://scences/ui/start_menu.tscn"
const SUN_COURT := "res://scences/main/main.tscn"
const TouchMode := preload("res://scripts/touch_mode.gd")

var failed := 0
var checks := 0


func _initialize() -> void:
	call_deferred("_run")


func check(condition: bool, label: String) -> bool:
	checks += 1
	print("INPUT_DISPATCH ", "PASS" if condition else "FAIL", " ", label)
	if not condition:
		failed += 1
	return condition


func _screen_touch(point: Vector2, pressed: bool, index := 0) -> void:
	var event := InputEventScreenTouch.new()
	event.position = point
	event.index = index
	event.pressed = pressed
	root.push_input(event, true)
	await process_frame


func _tap(point: Vector2) -> void:
	await _screen_touch(point, true)
	await _screen_touch(point, false)


func _drag(point: Vector2, index := 0) -> void:
	var event := InputEventScreenDrag.new()
	event.position = point
	event.index = index
	root.push_input(event, true)
	await process_frame


func _click_button(button: Button) -> void:
	var point := button.get_global_rect().get_center()
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = pressed
		root.push_input(event, true)
		await process_frame


func _open_sun_court_from_menu() -> Node:
	var menu: Node = load(MENU).instantiate()
	root.add_child(menu)
	current_scene = menu
	await process_frame
	await process_frame
	await _click_button(menu.start_button)
	if not check(menu.level_controls.visible and not menu.main_controls.visible,
			"real viewport Start click opens arena selector"):
		return null
	await _click_button(menu.desert_button)
	# Loading normally runs on a background thread. Yield engine frames until
	# SceneRouter has installed the requested PackedScene, with a bounded wait.
	var deadline := Time.get_ticks_msec() + 10000
	while Time.get_ticks_msec() < deadline:
		if is_instance_valid(current_scene) and current_scene.scene_file_path == SUN_COURT:
			break
		await process_frame
	if not check(is_instance_valid(current_scene) and current_scene.scene_file_path == SUN_COURT,
			"real arena-button click routes to Sun Court"):
		return null
	await process_frame
	await physics_frame
	return current_scene


func _check_joystick(scene: Node) -> void:
	var touch = scene.touch_controls
	var player = scene.get_node("%Player")
	var origin := Vector2(120, 100)
	var before: Vector2 = player.global_position
	await _screen_touch(origin, true)
	check(touch.finger == 0 and player.touch_movement == Vector2.ZERO,
		"touch press acquires the joystick finger at zero displacement")
	await _drag(origin + Vector2(35, 0))
	check(player.touch_movement.is_equal_approx(Vector2.RIGHT),
		"touch drag changes actual player movement input")
	for i in 12:
		await physics_frame
	check(player.global_position.x > before.x + 2.0,
		"held joystick causes actual physics movement")
	await _screen_touch(origin + Vector2(35, 0), false)
	check(touch.finger == -1 and player.touch_movement == Vector2.ZERO,
		"touch release clears movement and releases the finger")


func _check_placement(scene: Node) -> void:
	var touch = scene.touch_controls
	var player = scene.get_node("%Player")
	scene.get_node("UpgradeManager").apply_upgrade(load("res://resources/upgrades/ballista.tres"))
	await process_frame
	var weapon = touch.controller()
	if not check(is_instance_valid(weapon), "fixture unlocks real Ballista controller"):
		return
	var button: Vector2 = touch.place_bounds().get_center()
	await _tap(button)
	if not check(touch.placement == weapon and paused and weapon.aiming and not weapon.preview.visible,
			"dispatched Place tap opens paused, unselected preview"):
		return

	# Test the actual invalid-location and Confirm taps while the tree is paused.
	await _tap(weapon.get_canvas_transform() * player.global_position)
	check(touch.selected_point and weapon.preview.visible and not weapon.preview.valid,
		"tap on player footprint selects an invalid point")
	await _tap(button)
	check(touch.placement == weapon and paused and not is_instance_valid(weapon.deployed),
		"invalid Confirm tap cannot deploy or unpause")

	var point: Vector2 = player.global_position + Vector2(0, 48)
	if not check(weapon.can_place(point), "fixture contains a clear nearby placement point"):
		return
	await _tap(weapon.get_canvas_transform() * point)
	check(touch.selected_point and weapon.preview.visible and weapon.preview.valid,
		"real viewport tap selects valid world point")
	await _tap(button)
	if check(is_instance_valid(weapon.deployed), "valid Confirm tap deploys the Ballista"):
		check(weapon.deployed.global_position.distance_to(point) < 0.1,
			"device appears at exact selected world point")
	check(not is_instance_valid(touch.placement) and not paused and not weapon.aiming,
		"successful deployment clears modal placement and resumes")


func _run() -> void:
	if not check(TouchMode.enabled(), "--touch-controls enabled"):
		quit(1)
		return
	var scene := await _open_sun_court_from_menu()
	if not is_instance_valid(scene):
		quit(1)
		return
	if not check(is_instance_valid(scene.touch_controls), "actual arena installed touch controls"):
		quit(1)
		return
	scene.get_node("EnemyManager").stop_spawning()
	scene.get_node("ArenaTimeManager").timer.stop()
	scene.get_node("%Player").abilities.get_node("SwordAbilityController/Timer").stop()
	await _check_joystick(scene)
	await _check_placement(scene)
	if failed == 0:
		print("Input dispatch checks passed: ", checks)
		print("INPUT_DISPATCH_OK")
	else:
		print("INPUT_DISPATCH_FAILED checks=", checks, " failed=", failed)
	quit(0 if failed == 0 else 1)
