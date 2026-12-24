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
