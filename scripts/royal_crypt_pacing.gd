extends RefCounted
## A ten-minute curve for the smaller, enclosed door-spawn arena.
## These values are independent of Sun Court's five-minute horde pacing.

const DURATION := 600.0
const WAVE_TIMES := [30.0, 90.0, 150.0, 210.0, 270.0, 330.0, 390.0, 450.0, 510.0, 570.0]
const WAVE_SIZES := [10, 12, 12, 14, 14, 16, 16, 18, 18, 20]
const WAVE_GROUP_SIZE := 4
const WAVE_GROUP_INTERVAL := 0.60
const TWO_DOOR_GROUP_INTERVAL := 0.90
const WAVE_WARNING_DELAY := 0.8
const GOAL_TIMES := [0.0, 30.0, 90.0, 150.0, 240.0, 330.0, 420.0, 510.0, 600.0]
const POPULATION_GOALS := [6.0, 12.0, 16.0, 21.0, 27.0, 33.0, 40.0, 48.0, 55.0]
const REGULAR_INTERVALS := [1.25, 1.25, 1.22, 1.15, 1.05, 0.95, 0.88, 0.78, 0.70]
const WRAITH_FIRST_RANGE := Vector2(120.0, 150.0)
const WRAITH_REPEAT_RANGE := Vector2(42.0, 60.0)


static func curve(elapsed: float, values: Array) -> float:
	for i in range(1, GOAL_TIMES.size()):
		if elapsed <= GOAL_TIMES[i]:
			var fraction := clampf(inverse_lerp(GOAL_TIMES[i-1], GOAL_TIMES[i], elapsed), 0.0, 1.0)
			return lerpf(values[i-1], values[i], fraction)
	return values[-1]


static func population_goal(elapsed: float) -> float:
	return curve(elapsed, POPULATION_GOALS)


static func population_cap(elapsed: float) -> int:
	# A small room needs a live-population budget, rather than the outdoor screen goal.
	return roundi(population_goal(elapsed) + lerpf(10.0, 16.0, clampf(elapsed / DURATION, 0.0, 1.0)))


static func spawn_interval(elapsed: float, population: int, nearby: int) -> float:
	var goal := population_goal(elapsed)
	var base := curve(elapsed, REGULAR_INTERVALS)
	# Don't accelerate just because the camera is facing away from the crowd.
	if population >= goal + 4.0 or nearby >= maxf(5.0, goal * 0.55):
		return maxf(base, 1.65)
	if elapsed >= 60.0 and population < goal * 0.55 and nearby < goal * 0.25:
		return base * 0.85
	return base


static func flank_chance(_elapsed: float) -> float:
	# Door order is configured separately; radial flanking is only for Sun Court.
	return 0.0


static func enemy_weights(elapsed: float, wizard_alive: int, brute_alive: int, _horde := false) -> Dictionary:
	var weights := {"rat": 100, "wizard": 0, "brute": 0}
	if elapsed >= 510.0:
		weights = {"rat": 40, "wizard": 40, "brute": 20}
	elif elapsed >= 420.0:
		weights = {"rat": 45, "wizard": 35, "brute": 20}
	elif elapsed >= 330.0:
		weights = {"rat": 55, "wizard": 30, "brute": 15}
	elif elapsed >= 240.0:
		weights = {"rat": 60, "wizard": 30, "brute": 10}
	elif elapsed >= 150.0:
		weights = {"rat": 65, "wizard": 25, "brute": 10}
	elif elapsed >= 90.0:
		weights = {"rat": 75, "wizard": 20, "brute": 5}
	elif elapsed >= 30.0:
		weights = {"rat": 85, "wizard": 15, "brute": 0}

	var wizard_limit := 8 if elapsed < 90.0 else (12 if elapsed < 180.0 else (16 if elapsed < 330.0 else 22))
	var brute_limit := 4 if elapsed < 150.0 else (6 if elapsed < 240.0 else (10 if elapsed < 420.0 else 14))
	if wizard_alive >= wizard_limit:
		weights.rat += weights.wizard
		weights.wizard = 0
	if brute_alive >= brute_limit:
		weights.rat += weights.brute
		weights.brute = 0
	return weights


static func mummy_weight(elapsed: float, mummy_alive: int) -> int:
	if elapsed < 120.0:
		return 0
	var limit := 4 if elapsed < 240.0 else (6 if elapsed < 420.0 else 8)
	if mummy_alive >= limit:
		return 0
	return 8 if elapsed < 240.0 else (12 if elapsed < 420.0 else 16)


static func door_count(elapsed: float, horde: bool) -> int:
	if horde:
		return 2 if elapsed < 150.0 else (3 if elapsed < 390.0 else 4)
	return 1 if elapsed < 30.0 else (2 if elapsed < 180.0 else (3 if elapsed < 420.0 else 4))


static func experience_growth(new_level: int) -> int:
	# Establish a viable build sooner without modifying weapon stats or upgrade caps.
	return 3 if new_level < 5 else (4 if new_level < 9 else 6)
