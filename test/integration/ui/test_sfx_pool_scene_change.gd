extends "res://test/helpers/arena_fixture.gd"


func test_returning_to_the_menu_stops_combat_audio() -> void:
	var scene := await load_scene(SUN_COURT)
	var pool := get_node("/root/SfxPool")
	pool.play_hit(scene.get_node("%Player").global_position)
	pool.play_death(scene.get_node("%Player").global_position)
	assert_gt(pool.playing_count(), 0, "Combat sounds should be playing before the scene change")
	SceneRouter.return_to_menu()
	assert_true(await _wait_for_menu())
	assert_eq(pool.playing_count(), 0, "Returning to the menu should stop pooled combat audio")
	for player in pool.players:
		assert_null(player.stream)


func test_leaving_the_arena_stops_combat_audio() -> void:
	var scene := await load_scene(SUN_COURT)
	var pool := get_node("/root/SfxPool")
	pool.play_hit(scene.get_node("%Player").global_position)
	assert_gt(pool.playing_count(), 0)
	scene.queue_free()
	get_tree().current_scene = null
	await wait_idle_frames(2)
	assert_eq(pool.playing_count(), 0, "Leaving the arena should stop pooled combat audio")


func _wait_for_menu() -> bool:
	var deadline := Time.get_ticks_msec() + 10000
	while Time.get_ticks_msec() < deadline:
		var active := get_tree().current_scene
		if is_instance_valid(active) and active.scene_file_path == MENU and not SceneRouter.is_busy():
			return true
		await get_tree().process_frame
	return false
