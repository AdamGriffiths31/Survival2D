extends RefCounted
## The availability rules and guide use the same upgrade resources.
const AXE = preload("res://resources/upgrades/axe.tres")
const GREAT_AXE = preload("res://resources/upgrades/axe_size.tres")
const TWIN_AXES = preload("res://resources/upgrades/axe_twin.tres")
const LIGHTNING = preload("res://resources/upgrades/lightning.tres")
const STATIC_FIELD = preload("res://resources/upgrades/lightning_static.tres")
const OVERCHARGE = preload("res://resources/upgrades/lightning_overcharge.tres")
const BALLISTA = preload("res://resources/upgrades/ballista.tres")
const PIERCING_BOLTS = preload("res://resources/upgrades/ballista_pierce.tres")
const MOBILE_MOUNT = preload("res://resources/upgrades/ballista_mobile.tres")
const SWORD_DAMAGE = preload("res://resources/upgrades/sword_damage.tres")
const SWORD_RATE = preload("res://resources/upgrades/sword_rate.tres")
const CRESCENT_SLASH = preload("res://resources/upgrades/sword_crescent.tres")
const DUELIST_EDGE = preload("res://resources/upgrades/sword_duelist.tres")
const PLAYER_SPEED = preload("res://resources/upgrades/player_speed.tres")
const AXE_DAMAGE = preload("res://resources/upgrades/axe_damage.tres")
const OBELISK = preload("res://resources/upgrades/obelisk.tres")
const OBELISK_RADIUS = preload("res://resources/upgrades/obelisk_radius.tres")
const DEEP_SANDS = preload("res://resources/upgrades/obelisk_deep.tres")
const ROAMING_RELIC = preload("res://resources/upgrades/obelisk_roaming.tres")

const STARTING = [LIGHTNING, BALLISTA, AXE, SWORD_RATE, SWORD_DAMAGE, PLAYER_SPEED, OBELISK]
const SPECIALIZATIONS = {
	"axe": [GREAT_AXE, TWIN_AXES],
	"lightning": [STATIC_FIELD, OVERCHARGE],
	"ballista": [PIERCING_BOLTS, MOBILE_MOUNT],
	"sword": [CRESCENT_SLASH, DUELIST_EDGE],
	"obelisk": [DEEP_SANDS, ROAMING_RELIC],
}
# Shared stat upgrades. Specializations are added by followups_for().
const FOLLOWUPS = {
	"axe": [AXE_DAMAGE],
	"obelisk": [OBELISK_RADIUS],
	"lightning": [
		preload("res://resources/upgrades/lightning_damage.tres"),
		preload("res://resources/upgrades/lightning_chain.tres"),
		preload("res://resources/upgrades/lightning_rate.tres"),
	],
	"ballista": [
		preload("res://resources/upgrades/ballista_damage.tres"),
		preload("res://resources/upgrades/ballista_rate.tres"),
		preload("res://resources/upgrades/ballista_range.tres"),
	],
}


static func followups_for(id: String) -> Array:
	var weapon := "sword" if id == SWORD_DAMAGE.id or id == SWORD_RATE.id else id
	var followups: Array = FOLLOWUPS.get(weapon, []).duplicate()
	followups.append_array(SPECIALIZATIONS.get(weapon, []))
	return followups


static func weight(upgrade: AbilityUpgrade) -> int:
	if exclusive_alternative(upgrade) != null:
		return 5
	if upgrade in FOLLOWUPS["lightning"] or upgrade in FOLLOWUPS["ballista"]:
		return 8
	return 10 if (upgrade in STARTING and upgrade != PLAYER_SPEED) or upgrade == AXE_DAMAGE else 5


static func exclusive_alternative(upgrade: AbilityUpgrade) -> AbilityUpgrade:
	for pair in SPECIALIZATIONS.values():
		if upgrade in pair:
			return pair[1] if upgrade == pair[0] else pair[0]
	return null
