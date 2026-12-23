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
	get_viewport().size_changed.connect($ColorRect.queue_redraw)

func _exit_tree() -> void:
	FrameBudget.release()


func draw_header():
	var gold = Color("ffca6a")
	var center := floori($ColorRect.size.x / 2.0)
	# Back the title with an opaque plaque.
	for i in 7:
		$ColorRect.draw_rect(Rect2(center - 63 + i, 18 - i, 126 - i * 2, 30 + 2 * i), Color("302035"))
	$ColorRect.draw_rect(Rect2(center - 47, 12, 94, 2), gold)
	for side in [-1, 1]:
		var x = center + side * 106
		$ColorRect.draw_rect(Rect2(x - 30, 39, 60, 2), gold)
		for i in range(-4, 5):
			var width = 9 - 2 * absi(i)
			$ColorRect.draw_rect(Rect2(center + side * 70 - width / 2, 40 + i, width, 1), gold)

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
	call_deferred("_focus_first_card")


func _focus_first_card() -> void:
	var cards := card_container.get_children()
	if cards.is_empty():
		return
	for i in cards.size():
		var card: Control = cards[i]
		if i > 0:
			card.focus_neighbor_left = cards[i - 1].get_path()
		if i < cards.size() - 1:
			card.focus_neighbor_right = cards[i + 1].get_path()
	if not _pause_menu_open():
		cards[0].grab_focus()


func _pause_menu_open() -> bool:
	var scene := get_tree().current_scene
	if scene == null:
		return false
	var pause := scene.get_node_or_null("PauseMenu")
	return pause != null and pause.open


func _unhandled_input(event: InputEvent) -> void:
	if closing or _pause_menu_open():
		return
	var cards := card_container.get_children()
	if event is InputEventKey and event.pressed and not event.echo:
		var index := -1
		if event.keycode == KEY_1 or event.keycode == KEY_KP_1:
			index = 0
		elif event.keycode == KEY_2 or event.keycode == KEY_KP_2:
			index = 1
		if index >= 0 and index < cards.size():
			cards[index].select_card()
			get_viewport().set_input_as_handled()
		
func on_upgrade_selected(upgrade: AbilityUpgrade):
	if closing:
		return
	closing = true
	upgrade_selected.emit(upgrade)
	$AnimationPlayer.play("out")
	await $AnimationPlayer.animation_finished
	queue_free()
