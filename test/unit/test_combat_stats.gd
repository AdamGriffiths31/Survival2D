extends GutTest

const Stats := preload("res://scripts/combat_stats.gd")


func test_sword_damage_starts_at_five_then_ten_then_adds_six() -> void:
	assert_eq(Stats.value("sword_damage", 0), 5.0)
	assert_eq(Stats.value("sword_damage", 1), 10.0)
	assert_eq(Stats.value("sword_damage", 2), 16.0)
	assert_eq(Stats.value("sword_damage", 3), 22.0)
	assert_eq(Stats.value("sword_damage", 4), 28.0)


func test_sword_rate_never_falls_below_the_timer_floor() -> void:
	assert_eq(Stats.value("sword_rate", 0), 1.5)
	assert_almost_eq(Stats.value("sword_rate", 9), 0.15, 0.0001)
	assert_eq(Stats.value("sword_rate", 10), 0.05)
	assert_eq(Stats.value("sword_rate", 12), 0.05)


func test_enemy_speed_holds_until_thirty_seconds_then_reaches_the_goal() -> void:
	assert_eq(Stats.enemy_speed(40, 0, 0.0, 300.0), 40)
	assert_eq(Stats.enemy_speed(40, 0, 30.0, 300.0), 40)
	assert_eq(Stats.enemy_speed(40, 0, 300.0, 300.0), 65)
	assert_eq(Stats.enemy_speed(60, 1, 450.0, 450.0), 85)
	assert_eq(Stats.enemy_speed(25, 2, 600.0, 600.0), 55)
	var midway := Stats.enemy_speed(40, 0, 165.0, 300.0)
	assert_gt(midway, 40)
	assert_lt(midway, 65)
