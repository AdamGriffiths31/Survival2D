extends "res://scences/ability/placeable_controller.gd"

const Stats = preload("res://scripts/combat_stats.gd")
const Turret = preload("res://scences/ability/ballista/ballista.gd")

var turret: Turret:
	get:
		return deployed as Turret

func weapon_name() -> String:
	return "Ballista"

func shortcut() -> Key:
	return KEY_Q

func upgrade_prefix() -> String:
	return "ballista_"

func create_device() -> Node2D:
	return Turret.new()

func has_mobile_mount() -> bool:
	return Stats.rank(upgrades, "ballista_mobile") > 0

func redeploy_interval() -> float:
	return Stats.BALLISTA_REDEPLOY_TIME
