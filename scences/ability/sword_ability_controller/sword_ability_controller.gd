extends Node

const Stats = preload("res://scripts/combat_stats.gd")
const Targeting = preload("res://scripts/enemy_targeting.gd")
const MAX_RANGE = 150.0

@export var sword_ability: PackedScene

var damage := Stats.value("sword_damage")
var crescent := false
var duelist := false


func _ready() -> void:
	$Timer.wait_time = Stats.value("sword_rate")
	$Timer.timeout.connect(on_timer_timeout)
	GameEvents.ability_upgrade_added.connect(ability_upgrade_added)


func on_timer_timeout():
	var player = get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return

	var target := Targeting.nearest(player, player.global_position, MAX_RANGE, duelist)
	if target == null:
		return

	var sword = sword_ability.instantiate() as SwordAbility
	get_tree().get_first_node_in_group("foreground_layer").add_child(sword)
	sword.hitbox_component.damage = damage
	if crescent:
		sword.scale = Vector2.ONE * Stats.SWORD_CRESCENT_SCALE
	if duelist:
		sword.hitbox_component.elite_multiplier = Stats.SWORD_DUELIST_DAMAGE
	sword.global_position = target.global_position + Vector2.RIGHT.rotated(randf_range(0, TAU)) * 4
	sword.rotation = (target.global_position - sword.global_position).angle()


func ability_upgrade_added(upgrade: AbilityUpgrade, current: Dictionary):
	var level = Stats.rank(current, upgrade.id)
	match upgrade.id:
		"sword_rate":
			$Timer.start(Stats.value(upgrade.id, level))
		"sword_damage":
			damage = Stats.value(upgrade.id, level)
		"sword_crescent":
			crescent = true
		"sword_duelist":
			duelist = true
