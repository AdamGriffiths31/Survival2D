extends RefCounted
## Base combat values and per-rank changes. Cards and abilities share these rules.

const AXE_INTERVAL := 3.5
const AXE_TWIN_DAMAGE := 0.75
const LIGHTNING_SLOW := 0.75
const LIGHTNING_SLOW_TIME := 1.2
const LIGHTNING_OVERCHARGE := 1.75
const BALLISTA_PIERCE_TARGETS := 3
const BALLISTA_PIERCE_DAMAGE := 0.6
const BALLISTA_REDEPLOY_TIME := 20.0
const OBELISK_REDEPLOY_TIME := 20.0
const OBELISK_SLOW := 0.4
const OBELISK_DEEP_SLOW := 0.25
const SWORD_CRESCENT_SCALE := 1.4
const SWORD_DUELIST_DAMAGE := 1.5
const SWORD_DUELIST_MIN_HEALTH := 20.0
const SWORD_DAMAGE_BASE := 5.0
const SWORD_DAMAGE_FIRST := 10.0
const SWORD_DAMAGE_STEP := 6.0
const EMBER_RADIUS := 11.0
const EMBER_LIFETIME := 2.4
const EMBER_WILDFIRE_SCALE := 1.5
const EMBER_LINGERING_LIFETIME := 4.0
const ENEMY_SPEED_RAMP_START := 30.0
const STATS = {
	"sword_damage": [SWORD_DAMAGE_BASE, SWORD_DAMAGE_STEP],
	"sword_rate": [1.5, -0.15],
	"axe_damage": [10.0, 1.0],
	"axe_size": [1.0, 0.2],
	"player_speed": [90.0, 9.0],
	"lightning_damage": [8.0, 4.0],
	"lightning_chain": [3.0, 1.0],
	"lightning_rate": [2.0, -0.2],
	"ballista_damage": [10.0, 5.0],
	"ballista_range": [150.0, 30.0],
	"ballista_rate": [1.5, -0.2],
	"obelisk_radius": [52.0, 10.0],
	"ember_damage": [2.0, 1.0],
}


static func rank(upgrades: Dictionary, id: String) -> int:
	return upgrades.get(id, {}).get("quantity", 0)


static func value(id: String, level: int = 0) -> float:
	if id == "sword_damage":
		# Rank 1 reaches 10 so a rat dies in one hit. Later ranks add 6 flat damage.
		if level <= 0:
			return SWORD_DAMAGE_BASE
		return SWORD_DAMAGE_FIRST + SWORD_DAMAGE_STEP * (level - 1)
	var rule: Array = STATS[id]
	var result = rule[0] + rule[1] * level
	# A zero-length Timer is invalid at the final Sword Quickness rank.
	return maxf(0.05, result) if id.ends_with("_rate") else result


static func damage_bonus(id: String) -> int:
	var rule: Array = STATS[id]
	return roundi(rule[1] / rule[0] * 100.0)


# Apply at spawn, relative to the current arena duration. Existing enemies are unchanged.
static func enemy_speed(base_speed: int, speed_goal: int, elapsed: float, duration: float) -> int:
	if speed_goal <= 0:
		return base_speed
	var ramp_end := maxf(duration, ENEMY_SPEED_RAMP_START + 1.0)
	var fraction := clampf(inverse_lerp(ENEMY_SPEED_RAMP_START, ramp_end, elapsed), 0.0, 1.0)
	return roundi(lerpf(base_speed, speed_goal, fraction))
