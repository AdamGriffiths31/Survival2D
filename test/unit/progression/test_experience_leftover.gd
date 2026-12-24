extends GutTest

const ExperienceScene := preload("res://scences/manager/experience_manager.tscn")


func _manager(crypt := false, canyon := false) -> Node:
	var manager := ExperienceScene.instantiate()
	manager.crypt_progression = crypt
	manager.canyon_progression = canyon
	add_child_autofree(manager)
	return manager


func test_sun_court_keeps_leftover_xp_after_a_level() -> void:
	var manager := _manager()
	manager.increment_experience(4.0)
	assert_eq(manager.current_level, 1)
	assert_eq(manager.current_experience, 3.0)
	assert_eq(manager.target_experience, 6)
	assert_eq(manager.total_experience, 4.0)


func test_ember_canyon_keeps_leftover_xp_after_a_level() -> void:
	var manager := _manager(false, true)
	manager.increment_experience(4.0)
	assert_eq(manager.current_level, 1)
	assert_eq(manager.current_experience, 3.0)
	assert_eq(manager.target_experience, 5)
	assert_eq(manager.experience_growth(), 4)


func test_royal_crypt_keeps_leftover_xp_after_a_level() -> void:
	var manager := _manager(true, false)
	manager.increment_experience(3.0)
	assert_eq(manager.current_level, 1)
	assert_eq(manager.current_experience, 2.0)
	assert_eq(manager.target_experience, 4)
	assert_eq(manager.experience_growth(), 3)


func test_one_pickup_can_cross_more_than_one_sun_court_level() -> void:
	var manager := _manager()
	manager.increment_experience(10.0)
	assert_eq(manager.current_level, 2)
	assert_eq(manager.current_experience, 3.0)
	assert_eq(manager.target_experience, 11)
