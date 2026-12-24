extends "res://test/helpers/weapon_fixture.gd"

const Catalog := preload("res://scripts/upgrade_catalog.gd")


func _available(manager: Node, id: String) -> bool:
	return manager.upgrade_pool.items.any(func(entry): return entry.item.id == id)


func _rank(manager: Node, id: String) -> int:
	return manager.current_upgrades.get(id, {}).get("quantity", 0)


func _assert_exclusive(base: String, choice: String, rejected: String) -> void:
	var scene := await load_combat_arena()
	var manager := scene.get_node("UpgradeManager")
	assert_false(_available(manager, choice), "Locked before base upgrade")
	assert_false(_available(manager, rejected), "Locked before base upgrade")
	apply_weapon_upgrade(scene, choice)
	assert_eq(_rank(manager, choice), 0)
	apply_weapon_upgrade(scene, base)
	assert_true(_available(manager, choice))
	assert_true(_available(manager, rejected))
	apply_weapon_upgrade(scene, choice)
	assert_eq(_rank(manager, choice), 1)
	var upgrade: AbilityUpgrade = load("res://resources/upgrades/%s.tres" % choice)
	if upgrade.max_quantity == 1:
		assert_false(_available(manager, choice), "One-rank specialization leaves pool")
		apply_weapon_upgrade(scene, choice)
		assert_eq(_rank(manager, choice), 1)
	assert_false(_available(manager, rejected), "Alternative is removed from selection")
	apply_weapon_upgrade(scene, rejected)
	assert_eq(_rank(manager, rejected), 0, "Alternative cannot be applied directly")


func test_great_axe_excludes_twin_axes() -> void:
	await _assert_exclusive("axe", "axe_size", "axe_twin")


func test_twin_axes_excludes_great_axe() -> void:
	await _assert_exclusive("axe", "axe_twin", "axe_size")


func test_static_field_excludes_overcharge() -> void:
	await _assert_exclusive("lightning", "lightning_static", "lightning_overcharge")


func test_overcharge_excludes_static_field() -> void:
	await _assert_exclusive("lightning", "lightning_overcharge", "lightning_static")


func test_piercing_bolts_excludes_mobile_mount() -> void:
	await _assert_exclusive("ballista", "ballista_pierce", "ballista_mobile")


func test_mobile_mount_excludes_piercing_bolts() -> void:
	await _assert_exclusive("ballista", "ballista_mobile", "ballista_pierce")


func test_crescent_slash_excludes_duelist_edge() -> void:
	await _assert_exclusive("sword_damage", "sword_crescent", "sword_duelist")


func test_duelist_edge_excludes_crescent_slash() -> void:
	await _assert_exclusive("sword_rate", "sword_duelist", "sword_crescent")


func test_deep_sands_excludes_roaming_relic() -> void:
	await _assert_exclusive("obelisk", "obelisk_deep", "obelisk_roaming")


func test_roaming_relic_excludes_deep_sands() -> void:
	await _assert_exclusive("obelisk", "obelisk_roaming", "obelisk_deep")


func test_capped_ranks_leave_pool_and_reject_extra_ranks() -> void:
	var scene := await load_combat_arena()
	var manager := scene.get_node("UpgradeManager")
	for id in ["axe", "lightning", "ballista", "obelisk"]:
		apply_weapon_upgrade(scene, id)
		assert_eq(_rank(manager, id), 1)
		assert_false(_available(manager, id))
		apply_weapon_upgrade(scene, id)
		assert_eq(_rank(manager, id), 1)
	# A representative route from each pair plus every repeatable capped stat.
	var caps := {"axe_size": 3, "lightning_damage": 5, "lightning_chain": 5, "lightning_rate": 5,
		"lightning_static": 1, "ballista_damage": 5, "ballista_range": 5, "ballista_rate": 5,
		"ballista_pierce": 1, "sword_rate": 10, "sword_crescent": 1, "obelisk_radius": 3,
		"obelisk_deep": 1, "player_speed": 2}
	# Dictionary preserves insertion order; sword_rate opens the sword routes.
	for id: String in caps:
		assert_true(_available(manager, id), "%s available" % id)
		for rank in range(1, caps[id] + 1):
			apply_weapon_upgrade(scene, id)
			assert_eq(_rank(manager, id), rank, "%s rank" % id)
		assert_false(_available(manager, id), "%s capped" % id)
		apply_weapon_upgrade(scene, id)
		assert_eq(_rank(manager, id), caps[id], "%s rejects extra rank" % id)
	assert_eq(scene.get_node("%Player").velocity_component.max_speed, 108)


func test_unlimited_damage_remains_in_pool() -> void:
	var scene := await load_combat_arena()
	var manager := scene.get_node("UpgradeManager")
	apply_weapon_upgrade(scene, "axe")
	for id in ["sword_damage", "axe_damage"]:
		for rank in range(1, 13):
			apply_weapon_upgrade(scene, id)
			assert_eq(_rank(manager, id), rank, "%s rank" % id)
			assert_true(_available(manager, id))
	assert_eq(weapon_controller(scene, "SwordAbilityController").damage, 76.0)
	assert_eq(weapon_controller(scene, "AxeAbilityController").damage, 22.0)


func test_upgrade_choices_are_distinct_eligible_and_not_duplicated_in_pool() -> void:
	var scene := await load_combat_arena()
	var manager := scene.get_node("UpgradeManager")
	for id in ["axe", "lightning", "ballista", "obelisk", "sword_damage", "sword_rate", "sword_damage"]:
		apply_weapon_upgrade(scene, id)
	var ids := {}
	for entry in manager.upgrade_pool.items:
		assert_false(ids.has(entry.item.id), "No duplicate pool entry: %s" % entry.item.id)
		ids[entry.item.id] = true
	for _i in 20:
		var picks: Array = manager.pick_upgrade()
		assert_eq(picks.size(), 2)
		assert_ne(picks[0], picks[1], "A level-up never offers the same card twice")
		assert_true(_available(manager, picks[0].id))
		assert_true(_available(manager, picks[1].id))


func test_move_speed_ranks_change_actual_player_velocity() -> void:
	var scene := await load_combat_arena()
	var player = scene.get_node("%Player")
	for rank in range(3):
		if rank > 0:
			apply_weapon_upgrade(scene, "player_speed")
		player.global_position = Vector2.ZERO
		player.velocity = Vector2.ZERO
		player.velocity_component.velocity = Vector2.ZERO
		Input.action_press("move_right")
		await wait_physics_frames(90)
		var actual_speed: float = player.velocity.x
		Input.action_release("move_right")
		assert_almost_eq(actual_speed, 90.0 + 9.0 * rank, 0.5, "Move speed rank %d" % rank)
		assert_gt(player.global_position.x, 0.0)
