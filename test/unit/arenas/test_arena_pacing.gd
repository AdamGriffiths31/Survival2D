extends GutTest

const Sun := preload("res://scripts/horde_pacing.gd")
const Canyon := preload("res://scripts/ember_canyon_pacing.gd")
const Crypt := preload("res://scripts/royal_crypt_pacing.gd")


func test_arena_durations_match_the_three_runs() -> void:
	assert_eq(Canyon.DURATION, 450.0)
	assert_eq(Crypt.DURATION, 600.0)
	assert_eq(Sun.WAVE_TIMES[0], 30.0)
	assert_eq(Canyon.WAVE_TIMES[0], 30.0)
	assert_eq(Crypt.WAVE_TIMES[0], 30.0)


func test_sun_court_pressure_rises_across_the_five_minute_run() -> void:
	assert_eq(Sun.visible_goal(0.0), 8.0)
	assert_eq(Sun.visible_goal(300.0), 96.0)
	assert_gt(Sun.population_cap(300.0), Sun.population_cap(30.0))
	assert_eq(Sun.flank_chance(0.0), 0.0)
	assert_gt(Sun.flank_chance(30.0), 0.0)


func test_ember_canyon_uses_more_doors_and_a_finite_finale() -> void:
	assert_eq(Canyon.door_count(0.0, false), 1)
	assert_eq(Canyon.door_count(30.0, false), 2)
	assert_eq(Canyon.door_count(150.0, false), 3)
	assert_eq(Canyon.door_count(330.0, false), 4)
	assert_eq(Canyon.FINAL_WAVE_SIZE, 200)
	assert_eq(Canyon.FINAL_WAVE_LIVE_CAP, 140)
	assert_eq(Canyon.experience_growth(1), 4)
	assert_eq(Canyon.experience_growth(5), 5)
	assert_eq(Canyon.experience_growth(9), 6)
	assert_gt(Canyon.population_cap(450.0), Canyon.population_cap(0.0))


func test_royal_crypt_adds_mummies_after_two_minutes() -> void:
	assert_eq(Crypt.mummy_weight(119.0, 0), 0)
	assert_gt(Crypt.mummy_weight(120.0, 0), 0)
	assert_eq(Crypt.mummy_weight(120.0, 4), 0)
	assert_eq(Crypt.door_count(0.0, false), 1)
	assert_eq(Crypt.door_count(179.0, false), 2)
	assert_eq(Crypt.door_count(180.0, false), 3)
	assert_eq(Crypt.experience_growth(1), 3)
	assert_eq(Crypt.experience_growth(5), 4)
	assert_eq(Crypt.experience_growth(9), 6)
	assert_gt(Crypt.population_cap(600.0), Crypt.population_cap(0.0))


func test_early_spawn_weights_stay_rat_heavy() -> void:
	assert_eq(Sun.enemy_weights(0.0, 0, 0), {"rat": 100, "wizard": 0, "brute": 0})
	assert_eq(Canyon.enemy_weights(0.0, 0, 0), {"rat": 100, "wizard": 0, "brute": 0})
	assert_eq(Crypt.enemy_weights(0.0, 0, 0), {"rat": 100, "wizard": 0, "brute": 0})
	var canyon_late := Canyon.enemy_weights(360.0, 0, 0)
	assert_gt(canyon_late.wizard, 0)
	assert_gt(canyon_late.brute, 0)
