extends "res://test/helpers/arena_fixture.gd"


func test_sword_damage_rank_one_sets_live_damage_to_ten() -> void:
	var scene := await load_scene(SUN_COURT)
	var sword: Node = scene.get_node("%Player").abilities.get_node("SwordAbilityController")
	assert_eq(sword.damage, 5.0)
	scene.get_node("UpgradeManager").apply_upgrade(load("res://resources/upgrades/sword_damage.tres"))
	assert_eq(sword.damage, 10.0)
	scene.get_node("UpgradeManager").apply_upgrade(load("res://resources/upgrades/sword_damage.tres"))
	assert_eq(sword.damage, 16.0)
