extends "res://test/helpers/arena_fixture.gd"


func _assert_run_nodes(scene: Node, duration: float) -> void:
	var player := scene.get_node_or_null("%Player")
	assert_not_null(player, "Arena should contain the player")
	assert_eq(player.health_component.current_health, 10.0)
	var timer := scene.get_node("ArenaTimeManager")
	assert_almost_eq(timer.timer.wait_time, duration, 0.01)
	assert_false(timer.timer.is_stopped())
	assert_not_null(scene.get_node_or_null("UpgradeManager"))
	assert_not_null(scene.get_node_or_null("PauseMenu"))
	assert_not_null(scene.get_node_or_null("ExperienceManager"))


func test_sun_court_loads_with_the_run_nodes() -> void:
	var scene := await load_scene(SUN_COURT)
	_assert_run_nodes(scene, 300.0)
	assert_eq(scene.get_node("%Player").global_position, Vector2.ZERO)
	assert_false(scene.get_node("ExperienceManager").crypt_progression)
	assert_false(scene.get_node("ExperienceManager").canyon_progression)
	assert_false(MusicPlayer.crypt_active)


func test_ember_canyon_loads_with_the_run_nodes() -> void:
	var scene := await load_scene(EMBER_CANYON)
	_assert_run_nodes(scene, 450.0)
	assert_eq(scene.get_node("%Player").global_position, Vector2(8, -72))
	assert_true(scene.get_node("ExperienceManager").canyon_progression)
	assert_not_null(scene.get_node_or_null("EmberCanyonArena"))
	assert_false(MusicPlayer.crypt_active)


func test_royal_crypt_loads_with_the_run_nodes() -> void:
	var scene := await load_scene(ROYAL_CRYPT)
	_assert_run_nodes(scene, 600.0)
	assert_eq(scene.get_node("%Player").global_position, Vector2(0, 115))
	assert_true(scene.get_node("ExperienceManager").crypt_progression)
	assert_not_null(scene.get_node_or_null("RoyalCryptArena"))
	assert_true(MusicPlayer.crypt_active)
