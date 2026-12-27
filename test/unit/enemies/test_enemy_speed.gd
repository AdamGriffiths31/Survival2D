extends GutTest

const Stats := preload("res://scripts/combat_stats.gd")


func test_enemy_speed_holds_until_thirty_seconds_then_reaches_the_goal() -> void:
	assert_eq(Stats.enemy_speed(40, 0, 0.0, 300.0), 40)
	assert_eq(Stats.enemy_speed(40, 0, 30.0, 300.0), 40)
	assert_eq(Stats.enemy_speed(40, 0, 300.0, 300.0), 65)
	assert_eq(Stats.enemy_speed(60, 1, 450.0, 450.0), 85)
	assert_eq(Stats.enemy_speed(25, 2, 600.0, 600.0), 55)
	var midway := Stats.enemy_speed(40, 0, 165.0, 300.0)
	assert_gt(midway, 40)
	assert_lt(midway, 65)
