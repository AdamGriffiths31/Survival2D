extends RefCounted
## Intermediate seven-and-a-half minute arena: pressure comes from numbers and opposing entrances.
const DURATION := 450.0
const WAVE_TIMES := [30.0, 90.0, 150.0, 210.0, 270.0, 330.0, 390.0]
const WAVE_SIZES := [16, 18, 20, 22, 24, 26, 30]
const WAVE_GROUP_SIZE := 4
const WAVE_GROUP_INTERVAL := 0.45
const TWO_DOOR_GROUP_INTERVAL := 0.65
const WAVE_WARNING_DELAY := 0.8
# Finite, all-entrance finale instead of a boss. Keep the live crowd bounded.
const FINAL_WAVE_SIZE := 200
const FINAL_WAVE_LIVE_CAP := 140
const FINAL_WAVE_GROUP_SIZE := 4
const FINAL_WAVE_GROUP_INTERVAL := 0.55
const WRAITH_FIRST_RANGE := Vector2(90.0, 120.0)
const WRAITH_REPEAT_RANGE := Vector2(30.0, 45.0)
const GOAL_TIMES := [0.0, 30.0, 90.0, 150.0, 240.0, 330.0, 390.0, 450.0]
const POPULATION_GOALS := [8.0, 24.0, 34.0, 44.0, 56.0, 68.0, 78.0, 90.0]
const REGULAR_INTERVALS := [1.15, 0.95, 0.78, 0.68, 0.59, 0.51, 0.46, 0.42]


static func curve(elapsed: float, values: Array) -> float:
	for i in range(1, GOAL_TIMES.size()):
		if elapsed <= GOAL_TIMES[i]:
			var fraction := clampf(inverse_lerp(GOAL_TIMES[i - 1], GOAL_TIMES[i], elapsed), 0.0, 1.0)
			return lerpf(values[i - 1], values[i], fraction)
	return values[-1]


static func population_cap(elapsed: float) -> int:
	return roundi(curve(elapsed, POPULATION_GOALS) + lerpf(12.0, 24.0, clampf(elapsed / DURATION, 0.0, 1.0)))


static func spawn_interval(elapsed: float, population: int, nearby: int) -> float:
	var goal := curve(elapsed, POPULATION_GOALS)
	var base := curve(elapsed, REGULAR_INTERVALS)
	if population >= goal + 5.0 or nearby >= maxf(6.0, goal * 0.68):
		return maxf(base, 1.20)
	if elapsed >= 60.0 and population < goal * 0.55 and nearby < goal * 0.25:
		return base * 0.82
	return base


static func flank_chance(_elapsed: float) -> float:
	return 0.0


static func door_count(elapsed: float, horde: bool) -> int:
	if horde:
		return 2 if elapsed < 150.0 else (3 if elapsed < 330.0 else 4)
	return 1 if elapsed < 30.0 else (2 if elapsed < 150.0 else (3 if elapsed < 330.0 else 4))


static func enemy_weights(elapsed: float, wizard_alive: int, brute_alive: int, horde := false) -> Dictionary:
	var weights := {"rat": 100, "wizard": 0, "brute": 0}
	if elapsed >= 360.0:
		weights = {"rat": 55, "wizard": 30, "brute": 15}
	elif elapsed >= 270.0:
		weights = {"rat": 60, "wizard": 28, "brute": 12}
	elif elapsed >= 180.0:
		weights = {"rat": 65, "wizard": 25, "brute": 10}
	elif elapsed >= 90.0:
		weights = {"rat": 75, "wizard": 20, "brute": 5}
	elif elapsed >= 30.0:
		weights = {"rat": 85, "wizard": 15, "brute": 0}
	if horde:
		# Only scheduled hordes gain wizard escorts; regular spawns remain rat-heavy.
		var escort_share := 20 if elapsed < 90.0 else (25 if elapsed < 150.0 else (30 if elapsed < 270.0 else 35))
		var extra := maxi(0, escort_share - int(weights.wizard))
		weights.rat -= extra
		weights.wizard += extra
	var wizard_limit := 12 if elapsed < 90.0 else (18 if elapsed < 180.0 else (24 if elapsed < 330.0 else 28))
	var brute_limit := 6 if elapsed < 150.0 else (10 if elapsed < 270.0 else 16)
	if wizard_alive >= wizard_limit:
		weights.rat += weights.wizard
		weights.wizard = 0
	if brute_alive >= brute_limit:
		weights.rat += weights.brute
		weights.brute = 0
	return weights


static func experience_growth(new_level: int) -> int:
	return 4 if new_level < 5 else (5 if new_level < 9 else 6)
