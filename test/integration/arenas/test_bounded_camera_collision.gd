extends "res://test/helpers/weapon_fixture.gd"


func check_camera(scene: Node, bounds: Rect2, positions: Array[Vector2]) -> void:
	var camera := scene.get_node("GameCamera") as Camera2D
	var player := scene.get_node("%Player") as CharacterBody2D
	var root := get_tree().root
	var original_size := root.size
	var original_scale_size := root.content_scale_size
	var original_scale_mode := root.content_scale_mode
	root.content_scale_size = Vector2i.ZERO
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	# Include a viewport wider than either arena so the fit zoom is exercised.
	for viewport_size in [Vector2i(640, 360), Vector2i(800, 360), Vector2i(840, 360), Vector2i(1200, 360)]:
		root.size = viewport_size
		await wait_idle_frames(2)
		assert_eq(root.get_visible_rect().size, Vector2(viewport_size))
		var expected_zoom := maxf(1.0, maxf(viewport_size.x / bounds.size.x, viewport_size.y / bounds.size.y))
		assert_almost_eq(camera.zoom.x, expected_zoom, 0.001)
		assert_almost_eq(camera.zoom.y, expected_zoom, 0.001)
		for position in positions:
			player.global_position = position
			camera.global_position = position
			camera.force_update_scroll()
			await wait_idle_frames(2)
			var viewport := root.get_visible_rect().size
			var transform := root.get_canvas_transform()
			var visible := Rect2(transform.affine_inverse() * Vector2.ZERO, viewport / camera.zoom)
			assert_true(visible.position.x >= bounds.position.x - 1.0, "West remains within arena artwork")
			assert_true(visible.end.x <= bounds.end.x + 1.0, "East remains within arena artwork")
			assert_true(visible.position.y >= bounds.position.y - 1.0, "North remains within arena artwork")
			assert_true(visible.end.y <= bounds.end.y + 1.0, "South remains within arena artwork")
			assert_true(Rect2(Vector2.ZERO, viewport).has_point(transform * player.global_position),
				"Player remains inside the visible camera at the arena edge")
	root.content_scale_mode = original_scale_mode
	root.content_scale_size = original_scale_size
	root.size = original_size


func test_canyon_camera_stays_on_the_map_at_desktop_and_wide_viewports() -> void:
	var scene := await load_combat_arena(EMBER_CANYON)
	var arena := scene.get_node("EmberCanyonArena") as EmberCanyonArena
	await check_camera(scene, arena.BOUNDS, [
		Vector2(0, -250), Vector2(0, 250), Vector2(-480, 110), Vector2(480, 80)
	])


func test_crypt_camera_stays_on_the_map_at_desktop_and_wide_viewports() -> void:
	var scene := await load_combat_arena(ROYAL_CRYPT)
	var arena := scene.get_node("RoyalCryptArena") as RoyalCryptArena
	await check_camera(scene, arena.BOUNDS, [
		Vector2(0, -220), Vector2(0, 220), Vector2(-360, 0), Vector2(360, 0)
	])


func check_wall_collision(scene: Node, start: Vector2, direction: String, limit: float,
		towards_right: bool) -> void:
	var player := scene.get_node("%Player") as CharacterBody2D
	player.global_position = start
	player.velocity_component.velocity = Vector2.ZERO
	await wait_physics_frames(2)
	Input.action_press(direction)
	await wait_physics_frames(75)
	Input.action_release(direction)
	await wait_physics_frames(4)
	assert_gt(absf(player.global_position.x - start.x), 10.0, "The player really moved towards the wall")
	if towards_right:
		assert_true(player.global_position.x <= limit + 0.5, "Collision prevents crossing this wall")
		assert_true(player.global_position.x >= limit - 2.0, "Player reaches the physical edge")
	else:
		assert_true(player.global_position.x >= limit - 0.5, "Collision prevents crossing this wall")
		assert_true(player.global_position.x <= limit + 2.0, "Player reaches the physical edge")


func test_canyon_pillar_and_outer_perimeter_block_player_movement() -> void:
	var scene := await load_combat_arena(EMBER_CANYON)
	var arena := scene.get_node("EmberCanyonArena") as EmberCanyonArena
	var pillar_right := arena.map_point(Vector2(264, 230)).x
	await check_wall_collision(scene, Vector2(-50, 70), "move_left", pillar_right + 5.0, false)
	await check_wall_collision(scene, Vector2(460, 80), "move_right", arena.floor_bounds.end.x - 5.0, true)


func test_crypt_pillar_and_outer_perimeter_block_player_movement() -> void:
	var scene := await load_combat_arena(ROYAL_CRYPT)
	var arena := scene.get_node("RoyalCryptArena") as RoyalCryptArena
	await check_wall_collision(scene, Vector2(-95, 96), "move_left", -120.0, false)
	await check_wall_collision(scene, Vector2(350, 0), "move_right", arena.floor_bounds.end.x - 5.0, true)
