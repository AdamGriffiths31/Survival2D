extends Node

@export var experience_manager: Node
@export var upgrade_screen_scene: PackedScene

var current_upgrades = {}
var upgrade_pool := WeightedTable.new()
var pending_levels := 0
var active_screen: CanvasLayer
var run_ended := false

const Catalog = preload("res://scripts/upgrade_catalog.gd")
const LIGHTNING = Catalog.LIGHTNING
var upgrade_sword_rate = Catalog.SWORD_RATE


func _ready():
	for upgrade in Catalog.STARTING:
		upgrade_pool.add_item(upgrade, Catalog.weight(upgrade))
	experience_manager.level_up.connect(on_level_up)


func unlock_followups(upgrade: AbilityUpgrade):
	for followup in Catalog.followups_for(upgrade.id):
		var locked_by = Catalog.exclusive_alternative(followup)
		if current_upgrades.has(followup.id) or (locked_by != null and current_upgrades.has(locked_by.id)):
			continue
		if not upgrade_pool.items.any(func(item): return item.item == followup):
			upgrade_pool.add_item(followup, Catalog.weight(followup))
	var alternative = Catalog.exclusive_alternative(upgrade)
	if alternative != null:
		upgrade_pool.remove_item(alternative)


func apply_upgrade(upgrade: AbilityUpgrade):
	if run_ended or not upgrade_pool.items.any(func(item): return item.item == upgrade):
		return
	var entry = current_upgrades.get(upgrade.id, {"resource": upgrade, "quantity": 0})
	if upgrade.max_quantity > 0 and entry.quantity >= upgrade.max_quantity:
		return
	entry.quantity += 1
	current_upgrades[upgrade.id] = entry
	if upgrade.max_quantity > 0 and entry.quantity == upgrade.max_quantity:
		upgrade_pool.remove_item(upgrade)
	if entry.quantity == 1:
		unlock_followups(upgrade)
	GameEvents.emit_ability_upgrade_added(upgrade, current_upgrades)


func pick_upgrade() -> Array[AbilityUpgrade]:
	var chosen: Array[AbilityUpgrade] = []
	for i in mini(2, upgrade_pool.items.size()):
		var upgrade = upgrade_pool.pick_item(chosen)
		if upgrade != null:
			chosen.append(upgrade)
	return chosen


func on_level_up(_current_level: int):
	if run_ended:
		return
	pending_levels += 1
	if active_screen == null:
		show_next_upgrade()


func show_next_upgrade():
	if run_ended or active_screen != null or not is_inside_tree():
		return
	var chosen = pick_upgrade() if pending_levels > 0 else []
	if chosen.is_empty():
		pending_levels = 0
		get_tree().call_group("gameplay_hud", "show")
		if not _pause_menu_open():
			get_tree().paused = false
		return

	pending_levels -= 1
	active_screen = upgrade_screen_scene.instantiate()
	add_child(active_screen)
	active_screen.set_ability_upgrades(chosen, current_upgrades)
	active_screen.upgrade_selected.connect(apply_upgrade)
	active_screen.tree_exited.connect(on_upgrade_closed)


func _pause_menu_open() -> bool:
	var scene := get_tree().current_scene
	if scene == null:
		return false
	var pause := scene.get_node_or_null("PauseMenu")
	return pause != null and pause.open


func on_upgrade_closed():
	active_screen = null
	if run_ended or not is_inside_tree():
		return
	show_next_upgrade.call_deferred()


func _exit_tree() -> void:
	# Scene changes free the upgrade screen; ignore the deferred close callback.
	run_ended = true
	pending_levels = 0


func cancel_upgrades():
	# End-of-run UI owns the pause from this point onward.
	run_ended = true
	pending_levels = 0
	if is_instance_valid(active_screen):
		active_screen.queue_free()
