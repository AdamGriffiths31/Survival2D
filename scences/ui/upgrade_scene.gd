extends CanvasLayer

signal upgrade_selected(upgrade: AbilityUpgrade)

const FrameBudget = preload("res://scripts/interface_frame_budget.gd")

@export var upgrade_card_scene: PackedScene
@onready var card_container: HBoxContainer = $%CardContainer

var closing := false

func _ready():
	FrameBudget.acquire()
	get_tree().paused = true
	get_tree().call_group("gameplay_hud", "hide")
	$ColorRect.draw.connect(draw_header)

func _exit_tree() -> void:
	FrameBudget.release()


func draw_header():
	var gold = Color("ffca6a")
	# Back the title with an opaque plaque.
	for i in 7:
		$ColorRect.draw_rect(Rect2(257 + i, 18 - i, 126 - i * 2, 30 + 2 * i), Color("302035"))
	$ColorRect.draw_rect(Rect2(273, 12, 94, 2), gold)
	for side in [-1, 1]:
		var x = 320 + side * 106
		$ColorRect.draw_rect(Rect2(x - 30, 39, 60, 2), gold)
		for i in range(-4, 5):
			var width = 9 - 2 * absi(i)
			$ColorRect.draw_rect(Rect2(320 + side * 70 - width / 2, 40 + i, width, 1), gold)

func set_ability_upgrades(upgrades: Array[AbilityUpgrade], current: Dictionary = {}):
	if upgrades.all(func(upgrade): return upgrade is Ability):
		$ColorRect/Prompt.text = "Choose a weapon"
	var delay := 0.0
	for upgrade in upgrades:
		var card_instance = upgrade_card_scene.instantiate()
		card_container.add_child(card_instance)
		var rank = current.get(upgrade.id, {}).get("quantity", 0) + 1
		card_instance.set_ability_upgrade(upgrade, rank)
		card_instance.play_in(delay)
		card_instance.selected.connect(on_upgrade_selected.bind(upgrade))
		delay += 0.2
		
func on_upgrade_selected(upgrade: AbilityUpgrade):
	if closing:
		return
	closing = true
	upgrade_selected.emit(upgrade)
	$AnimationPlayer.play("out")
	await $AnimationPlayer.animation_finished
	queue_free()
