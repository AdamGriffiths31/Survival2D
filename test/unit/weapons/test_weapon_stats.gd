extends GutTest

const Stats := preload("res://scripts/combat_stats.gd")


func _assert_curve(id: String, values: Array) -> void:
	for rank in values.size():
		assert_almost_eq(Stats.value(id, rank), float(values[rank]), 0.0001, "%s rank %d" % [id, rank])


func test_axe_damage_and_size_curves() -> void:
	_assert_curve("axe_damage", [10.0, 11.0, 12.0, 13.0, 14.0])
	_assert_curve("axe_size", [1.0, 1.2, 1.4, 1.6])
	assert_eq(Stats.AXE_INTERVAL, 3.5)
	assert_eq(Stats.AXE_TWIN_DAMAGE, 0.75)


func test_lightning_upgrade_curves() -> void:
	_assert_curve("lightning_damage", [8.0, 12.0, 16.0, 20.0, 24.0, 28.0])
	_assert_curve("lightning_chain", [3.0, 4.0, 5.0, 6.0, 7.0, 8.0])
	_assert_curve("lightning_rate", [2.0, 1.8, 1.6, 1.4, 1.2, 1.0])
	assert_eq(Stats.LIGHTNING_SLOW, 0.75)
	assert_eq(Stats.LIGHTNING_SLOW_TIME, 1.2)
	assert_eq(Stats.LIGHTNING_OVERCHARGE, 1.75)


func test_ballista_upgrade_curves() -> void:
	_assert_curve("ballista_damage", [10.0, 15.0, 20.0, 25.0, 30.0, 35.0])
	_assert_curve("ballista_range", [150.0, 180.0, 210.0, 240.0, 270.0, 300.0])
	_assert_curve("ballista_rate", [1.5, 1.3, 1.1, 0.9, 0.7, 0.5])
	assert_eq(Stats.BALLISTA_PIERCE_TARGETS, 3)
	assert_eq(Stats.BALLISTA_PIERCE_DAMAGE, 0.6)
	assert_eq(Stats.BALLISTA_REDEPLOY_TIME, 20.0)


func test_obelisk_upgrade_curves() -> void:
	_assert_curve("obelisk_radius", [52.0, 62.0, 72.0, 82.0])
	assert_eq(Stats.OBELISK_SLOW, 0.4)
	assert_eq(Stats.OBELISK_DEEP_SLOW, 0.25)
	assert_eq(Stats.OBELISK_REDEPLOY_TIME, 20.0)


func test_player_speed_curve() -> void:
	_assert_curve("player_speed", [90.0, 99.0, 108.0])

func test_ember_trail_damage_and_specialization_values() -> void:
	_assert_curve("ember_damage", [2.0, 3.0, 4.0, 5.0, 6.0])
	assert_almost_eq(Stats.EMBER_RADIUS, 11.0, 0.0001)
	assert_almost_eq(Stats.EMBER_LIFETIME, 2.4, 0.0001)
	assert_almost_eq(Stats.EMBER_WILDFIRE_SCALE, 1.5, 0.0001)
	assert_almost_eq(Stats.EMBER_LINGERING_LIFETIME, 4.0, 0.0001)
