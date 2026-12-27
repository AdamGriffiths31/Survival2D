extends GutTest

const Stats := preload("res://scripts/combat_stats.gd")
const Enemies := preload("res://scripts/enemy_catalog.gd")


func test_enemy_speed_holds_until_thirty_seconds_then_reaches_the_goal() -> void:
	assert_eq(Stats.enemy_speed(40, 65, 0.0, 300.0), 40)
	assert_eq(Stats.enemy_speed(40, 65, 30.0, 300.0), 40)
	assert_eq(Stats.enemy_speed(40, 65, 300.0, 300.0), 65)
	assert_eq(Stats.enemy_speed(60, 85, 450.0, 450.0), 85)
	assert_eq(Stats.enemy_speed(25, 55, 600.0, 600.0), 55)
	var midway := Stats.enemy_speed(40, 65, 165.0, 300.0)
	assert_gt(midway, 40)
	assert_lt(midway, 65)
	assert_eq(Stats.enemy_speed(42, 0, 600.0, 600.0), 42)


func test_catalog_speed_goals_match_the_live_ramp() -> void:
	assert_eq(Enemies.by_id("rat").speed_goal, 65)
	assert_eq(Enemies.by_id("wizard").speed_goal, 85)
	assert_eq(Enemies.by_id("brute").speed_goal, 55)
	assert_eq(Enemies.by_id("mummy").speed_goal, 0)
	assert_eq(Enemies.by_id("wraith").speed_goal, 0)
