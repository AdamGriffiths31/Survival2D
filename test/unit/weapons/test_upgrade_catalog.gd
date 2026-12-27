extends GutTest

const Catalog := preload("res://scripts/upgrade_catalog.gd")
const PAIRS := {
	"axe": ["axe_size", "axe_twin"],
	"lightning": ["lightning_static", "lightning_overcharge"],
	"ballista": ["ballista_pierce", "ballista_mobile"],
	"sword": ["sword_crescent", "sword_duelist"],
	"obelisk": ["obelisk_deep", "obelisk_roaming"],
	"ember_trail": ["ember_wildfire", "ember_lingering"],
}


func _ids(resources: Array) -> Array:
	return resources.map(func(resource): return resource.id)


func test_initial_pool_contains_only_base_abilities() -> void:
	assert_eq(_ids(Catalog.STARTING), ["lightning", "ballista", "axe", "sword_rate", "sword_damage", "player_speed", "obelisk", "ember_trail"])


func test_followups_are_specific_to_each_weapon() -> void:
	var expected := {
		"axe": ["axe_damage", "axe_size", "axe_twin"],
		"lightning": ["lightning_damage", "lightning_chain", "lightning_rate", "lightning_static", "lightning_overcharge"],
		"ballista": ["ballista_damage", "ballista_rate", "ballista_range", "ballista_pierce", "ballista_mobile"],
		"sword_damage": ["sword_crescent", "sword_duelist"],
		"sword_rate": ["sword_crescent", "sword_duelist"],
		"obelisk": ["obelisk_radius", "obelisk_deep", "obelisk_roaming"],
		"player_speed": [],
		"ember_trail": ["ember_damage", "ember_wildfire", "ember_lingering"],
	}
	for id: String in expected:
		assert_eq(_ids(Catalog.followups_for(id)), expected[id], id)


func test_specialization_pairs_are_symmetric_and_equal_weight() -> void:
	for weapon: String in PAIRS:
		assert_eq(_ids(Catalog.SPECIALIZATIONS[weapon]), PAIRS[weapon])
		var first: AbilityUpgrade = Catalog.SPECIALIZATIONS[weapon][0]
		var second: AbilityUpgrade = Catalog.SPECIALIZATIONS[weapon][1]
		assert_eq(Catalog.exclusive_alternative(first), second)
		assert_eq(Catalog.exclusive_alternative(second), first)
		assert_eq(Catalog.weight(first), 5)
		assert_eq(Catalog.weight(second), 5)
	assert_null(Catalog.exclusive_alternative(Catalog.PLAYER_SPEED))
	assert_null(Catalog.exclusive_alternative(Catalog.SWORD_DAMAGE))


func test_upgrade_max_ranks_and_weights_match_catalogue() -> void:
	var expected := {
		"axe": [1, 10], "axe_damage": [0, 10], "axe_size": [3, 5], "axe_twin": [1, 5],
		"lightning": [1, 10], "lightning_damage": [5, 8], "lightning_chain": [5, 8],
		"lightning_rate": [5, 8], "lightning_static": [1, 5], "lightning_overcharge": [1, 5],
		"ballista": [1, 10], "ballista_damage": [5, 8], "ballista_range": [5, 8],
		"ballista_rate": [5, 8], "ballista_pierce": [1, 5], "ballista_mobile": [1, 5],
		"sword_damage": [0, 10], "sword_rate": [10, 10], "sword_crescent": [1, 5], "sword_duelist": [1, 5],
		"obelisk": [1, 10], "obelisk_radius": [3, 5], "obelisk_deep": [1, 5], "obelisk_roaming": [1, 5],
		"player_speed": [2, 5],
		"ember_trail": [1, 10], "ember_damage": [4, 8], "ember_wildfire": [1, 5], "ember_lingering": [1, 5],
	}
	for id: String in expected:
		var upgrade: AbilityUpgrade = load("res://resources/upgrades/%s.tres" % id)
		assert_eq(upgrade.id, id)
		assert_eq(upgrade.max_quantity, expected[id][0], "%s max rank" % id)
		assert_eq(Catalog.weight(upgrade), expected[id][1], "%s selection weight" % id)
