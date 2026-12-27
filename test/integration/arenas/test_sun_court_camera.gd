extends "res://test/helpers/arena_fixture.gd"


func test_sun_court_camera_keeps_the_view_inside_the_arena_edges() -> void:
	var scene := await load_scene(SUN_COURT)
	var camera: Camera2D = scene.get_node("GameCamera")
	var player: Node2D = scene.get_node("%Player")
	var tiles: TileMap = scene.get_node("TileMap")
	var bounds: Rect2 = scene.get_node("SunCourtNavigation").floor_bounds
	var root := get_tree().root
	var original_size := root.size
	var original_scale_size := root.content_scale_size
	var original_scale_mode := root.content_scale_mode
	root.content_scale_size = Vector2i.ZERO
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	for viewport_size in [Vector2i(640, 360), Vector2i(800, 360), Vector2i(840, 360)]:
		root.size = viewport_size
		await wait_idle_frames(2)
		assert_eq(root.get_visible_rect().size, Vector2(viewport_size))
		for player_position in [
			Vector2(bounds.position.x + 36, 0),
			Vector2(bounds.end.x - 36, 0),
			Vector2(0, bounds.position.y + 36),
			Vector2(0, bounds.end.y - 16),
		]:
			player.global_position = player_position
			camera.global_position = player_position
			camera.force_update_scroll()
			await wait_idle_frames(2)
			var screen_size := root.get_visible_rect().size
			var transform := root.get_canvas_transform()
			var visible := Rect2(transform.affine_inverse() * Vector2.ZERO, screen_size / camera.zoom)
			assert_true(visible.position.x >= bounds.position.x - 0.1, "West edge stays inside the arena")
			assert_true(visible.end.x <= bounds.end.x + 0.1, "East edge stays inside the arena")
			assert_true(visible.position.y >= bounds.position.y - 0.1, "North edge stays inside the arena")
			if player_position.y > 0:
				assert_true((transform * player_position).y < screen_size.y - 32, "South player stays above the XP HUD")
				var sample := tiles.local_to_map(tiles.to_local(Vector2(0, bounds.end.y + 24)))
				var floor_tile := tiles.local_to_map(tiles.to_local(Vector2.ZERO))
				assert_eq(tiles.get_cell_atlas_coords(0, sample), tiles.get_cell_atlas_coords(0, floor_tile), "South HUD margin uses sand rather than maroon")
				assert_eq(tiles.get_cell_tile_data(0, sample).get_collision_polygons_count(0), 0, "South padding is cosmetic")
	root.content_scale_mode = original_scale_mode
	root.content_scale_size = original_scale_size
	root.size = original_size
