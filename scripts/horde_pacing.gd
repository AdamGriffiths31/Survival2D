extends RefCounted
## Tunable pacing targets and horde schedule for the five-minute arena.

const WAVE_TIMES := [30.0, 90.0, 150.0, 210.0, 270.0]
const WAVE_SIZES := [12, 12, 14, 16, 18]
const WAVE_GROUP_SIZE := 4
const WAVE_GROUP_INTERVAL := 0.45

const GOAL_TIMES := [0.0, 30.0, 60.0, 90.0, 150.0, 210.0, 270.0, 300.0]
const VISIBLE_GOALS := [8.0, 24.0, 38.0, 48.0, 60.0, 75.0, 88.0, 96.0]


static func visible_goal(elapsed: float) -> float:
	for i in range(1, GOAL_TIMES.size()):
		if elapsed <= GOAL_TIMES[i]:
			var fraction = clampf(inverse_lerp(GOAL_TIMES[i - 1], GOAL_TIMES[i], elapsed), 0.0, 1.0)
			return lerpf(VISIBLE_GOALS[i - 1], VISIBLE_GOALS[i], fraction)
	return VISIBLE_GOALS[-1]


static func spawn_interval(elapsed: float, visible: int, nearby: int) -> float:
	# Preserve the quiet start, then accelerate only as much as local pressure needs.
	if elapsed < 30.0:
		return 1.0 - elapsed / 600.0
	var target = visible_goal(elapsed)
	var base = lerpf(0.8, 0.4, clampf((elapsed - 30.0) / 270.0, 0, 1))
	if visible > target + 15 and nearby > target * 0.25:
		return maxf(base, 1.15)
	if visible < target * 0.75 or nearby < target * 0.18:
		return base * 0.75
	return base


static func population_cap(elapsed: float) -> int:
	# Allow some off-screen enemies, but not an unbounded backlog.
	return maxi(90, roundi(visible_goal(elapsed) * 2.0))


static func flank_chance(elapsed: float) -> float:
	if elapsed < 30.0:
		return 0.0
	return lerpf(0.55, 0.75, clampf((elapsed - 30.0) / 270.0, 0, 1))


static func enemy_weights(elapsed: float, wizard_alive: int, brute_alive: int, _horde := false) -> Dictionary:
	# Rat / wizard / brute, with progressively tougher mixes.
	var weights := {"rat": 100, "wizard": 0, "brute": 0}
	if elapsed >= 225:
		weights = {"rat": 40, "wizard": 40, "brute": 20}
	elif elapsed >= 150:
		weights = {"rat": 45, "wizard": 35, "brute": 20}
	elif elapsed >= 90:
		weights = {"rat": 55, "wizard": 30, "brute": 15}
	elif elapsed >= 45:
		weights = {"rat": 65, "wizard": 25, "brute": 10}
	elif elapsed >= 20:
		weights = {"rat": 80, "wizard": 20, "brute": 0}

	var wizard_limit := 20 if elapsed < 90 else (30 if elapsed < 150 else 35)
	var brute_limit := 8 if elapsed < 90 else (12 if elapsed < 150 else (16 if elapsed < 225 else 20))
	if wizard_alive >= wizard_limit:
		weights.rat += weights.wizard
		weights.wizard = 0
	if brute_alive >= brute_limit:
		weights.rat += weights.brute
		weights.brute = 0
	return weights
