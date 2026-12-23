extends Area2D
class_name HitboxComponent

const Stats = preload("res://scripts/combat_stats.gd")

var damage = 0
var elite_multiplier := 1.0


func damage_against(max_health: float) -> float:
	return damage * elite_multiplier if max_health >= Stats.SWORD_DUELIST_MIN_HEALTH else damage
