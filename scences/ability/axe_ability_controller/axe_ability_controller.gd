extends Node

const Stats = preload("res://scripts/combat_stats.gd")

@export var axe_ability_scene: PackedScene

var damage := Stats.value("axe_damage")
var blade_scale := 1.0
var twin := false


func _ready():
	$Timer.wait_time = Stats.AXE_INTERVAL
	$Timer.timeout.connect(on_timer_timeout)
	GameEvents.ability_upgrade_added.connect(ability_upgrade_added)


func on_timer_timeout():
	var player = get_tree().get_first_node_in_group("player") as Node2D
	var foreground = get_tree().get_first_node_in_group("foreground_layer") as Node2D
	if player == null or foreground == null:
		return

	var direction := Vector2.RIGHT.rotated(randf_range(0, TAU))
	spawn_axe(foreground, player.global_position, direction)
	if twin:
		spawn_axe(foreground, player.global_position, -direction)


func spawn_axe(foreground: Node2D, origin: Vector2, direction: Vector2):
	var axe = axe_ability_scene.instantiate()
	axe.base_rotation = direction
	axe.blade_scale = blade_scale
	foreground.add_child(axe)
	axe.global_position = origin
	axe.hitbox_component.damage = damage * Stats.AXE_TWIN_DAMAGE if twin else damage


func ability_upgrade_added(upgrade: AbilityUpgrade, current: Dictionary):
	match upgrade.id:
		"axe_damage":
			damage = Stats.value(upgrade.id, Stats.rank(current, upgrade.id))
		"axe_size":
			blade_scale = Stats.value(upgrade.id, Stats.rank(current, upgrade.id))
		"axe_twin":
			twin = true
