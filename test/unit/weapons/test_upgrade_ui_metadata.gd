extends GutTest

const Catalog := preload("res://scripts/upgrade_catalog.gd")
const UpgradeCard := preload("res://scences/ui/ability_upgrade_card.gd")
const PathMap := preload("res://scences/ui/upgrade_path_map.gd")

const EXPECTED_CARDS := {
	"lightning": [0, "CHAIN", "Chained lightning", ""],
	"axe": [1, "ORBIT", "Spinning axe", ""],
	"ballista": [2, "DEPLOY", "Deployable turret", "Press Q to place."],
	"sword_damage": [3, "SWORD", "Increased damage", ""],
	"sword_rate": [4, "SWORD", "Reduced cooldown", ""],
	"sword_crescent": [3, "CRESCENT", "Wider strikes", "Locks Duelist's Edge."],
	"sword_duelist": [4, "DUELIST", "Stronger vs elites", "Locks Crescent Slash."],
	"axe_damage": [5, "AXE", "Increased damage", ""],
	"axe_size": [5, "SIZE", "Larger blade", "Locks Twin Axes."],
	"axe_twin": [1, "TWIN", "Extra axe", "Locks Great Axe."],
	"player_speed": [6, "MOVEMENT", "Faster movement", ""],
	"lightning_damage": [7, "STAFF", "Increased damage", ""],
	"lightning_chain": [8, "STAFF", "More targets", ""],
	"lightning_rate": [9, "STAFF", "Reduced cooldown", ""],
	"lightning_static": [8, "STATIC", "Slows enemies", "Locks Overcharge."],
	"lightning_overcharge": [7, "SURGE", "Stronger first hit", "Locks Static Field."],
	"ballista_damage": [10, "BALLISTA", "Increased damage", ""],
	"ballista_range": [11, "BALLISTA", "Increased range", ""],
	"ballista_rate": [12, "BALLISTA", "Faster reload", ""],
	"ballista_pierce": [10, "PIERCE", "Bolts pierce foes", "Locks Mobile Mount."],
	"ballista_mobile": [11, "MOBILE", "Relocatable turret", "Locks Piercing Bolts."],
	"obelisk": [13, "CONTROL", "Slows nearby foes", "Press E to place."],
	"obelisk_radius": [14, "OBELISK", "Larger slow field", ""],
	"obelisk_deep": [15, "DEEP", "Stronger slow", "Locks Roaming Relic."],
	"obelisk_roaming": [13, "ROAMING", "Relocatable relic", "Locks Deep Sands."],
	"ember_trail": [16, "TRAIL", "Burning footsteps", ""],
	"ember_damage": [17, "EMBER", "Increased damage", ""],
	"ember_wildfire": [18, "WILDFIRE", "Wider flames", "Locks Lingering Embers."],
	"ember_lingering": [19, "LINGER", "Longer-lasting flames", "Locks Wildfire."],
}


func test_every_upgrade_resource_carries_its_card_copy() -> void:
	for id: String in EXPECTED_CARDS:
		var upgrade: AbilityUpgrade = Catalog.by_id(id)
		assert_not_null(upgrade, id)
		assert_eq(upgrade.icon_tile, EXPECTED_CARDS[id][0], id)
		assert_eq(upgrade.card_family, EXPECTED_CARDS[id][1], id)
		assert_eq(UpgradeCard.effect_for(id), EXPECTED_CARDS[id][2], id)
		assert_eq(UpgradeCard.note_for(id), EXPECTED_CARDS[id][3], id)
		assert_eq(upgrade.accent.a, 1.0, id)


func test_guide_paths_and_synergy_links_come_from_resources() -> void:
	var paths := Catalog.paths()
	assert_eq(paths.map(func(path): return path.name), ["Sword", "Axe", "Lightning Staff", "Ballista", "Sunstone Obelisk", "Movement", "Ember Trail"])
	assert_eq(PathMap.information("sword").shared.map(func(upgrade): return upgrade.id), ["sword_damage", "sword_rate"])
	assert_eq(PathMap.information("lightning").summary, "Chains lightning between enemies")
	assert_eq(PathMap.information("ballista").summary, "Deployable turret  |  Q then click")
	assert_eq(Catalog.exclusive_alternative(Catalog.by_id("axe_size")).id, "axe_twin")
	assert_eq(Catalog.exclusive_alternative(Catalog.by_id("obelisk_deep")).id, "obelisk_roaming")
	assert_eq(Catalog.shared_for("axe").map(func(upgrade): return upgrade.id), ["axe_damage"])
	assert_eq(Catalog.LIGHTNING.ability_controller_scene.resource_path, "res://scences/ability/lightning/staff.tscn")
