extends "res://scences/ability/placeable_controller.gd"

const Stats = preload("res://scripts/combat_stats.gd")
const Obelisk = preload("res://scences/ability/obelisk/obelisk.gd")

func weapon_name() -> String:
	return "Obelisk"

func shortcut() -> Key:
	return KEY_E

func upgrade_prefix() -> String:
	return "obelisk_"

func create_device() -> Node2D:
	return Obelisk.new()

func has_mobile_mount() -> bool:
	return Stats.rank(upgrades, "obelisk_roaming") > 0

func redeploy_interval() -> float:
	return Stats.OBELISK_REDEPLOY_TIME
