extends Control

signal selected

const TouchMode = preload("res://scripts/touch_mode.gd")
const Catalog = preload("res://scripts/upgrade_catalog.gd")
const ATLAS = preload("res://assets/ui/desert_relics.png")
const CARD_SIZE = Vector2(196, 249)
const INK = Color("302035")
const GOLD = Color("ffca6a")
const TEAL = Color("276b6a")


@onready var name_label: Label = $%NameLabel
@onready var description_label: Label = $%DescriptionLabel

var disabled := false
var hovered := false
var tile := 0
var tag := ""
var stat := ""
var accent := TEAL


func _ready():
	focus_mode = Control.FOCUS_ALL
	gui_input.connect(on_gui_input)
	mouse_entered.connect(on_mouse_entered)
	mouse_exited.connect(on_mouse_exited)
	focus_entered.connect(on_focus_entered)
	focus_exited.connect(on_focus_exited)


func set_ability_upgrade(upgrade: AbilityUpgrade, rank: int = 1):
	tile = upgrade.icon_tile
	accent = upgrade.accent
	tag = upgrade.card_family
	if upgrade.max_quantity != 1:
		tag += "  %d" % rank
		if upgrade.max_quantity > 0:
			tag += "/%d" % upgrade.max_quantity
	name_label.text = upgrade.name
	description_label.text = note_for(upgrade.id)
	stat = effect_for(upgrade.id)
	queue_redraw()


static func effect_for(id: String) -> String:
	var upgrade := Catalog.by_id(id)
	return upgrade.card_effect if upgrade != null else "Improved ability"


static func note_for(id: String) -> String:
	var upgrade := Catalog.by_id(id)
	if upgrade == null:
		return ""
	if TouchMode.enabled() and not upgrade.touch_note.is_empty():
		return upgrade.touch_note
	return upgrade.card_note


func _draw():
	var source = Vector2(tile % 4, floori(tile / 4.0)) * CARD_SIZE
	draw_texture_rect_region(ATLAS, Rect2(Vector2.ZERO, CARD_SIZE), Rect2(source, CARD_SIZE))
	var font = get_theme_default_font()
	var half = maxf(35, ceilf(font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x / 2) + 10)
	for i in 5:
		draw_rect(Rect2(98 - half + i, 101 - i, half * 2 - 2 * i, 12 + 2 * i), INK)
	draw_string(font, Vector2(0, 113), tag, HORIZONTAL_ALIGNMENT_CENTER, 196, 16, GOLD)
	draw_string(font, Vector2(0, 214), stat, HORIZONTAL_ALIGNMENT_CENTER, 196, 20, accent)
	if hovered or has_focus():
		draw_rect(Rect2(16, 14, 164, 92), Color("ffefbc22"))
		draw_rect(Rect2(38, 5, 120, 3), Color("fff6cc"))
	if has_focus():
		draw_rect(Rect2(8, 8, 180, 233), GOLD, false, 3.0)


func play_in(delay: float = 0):
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate = Color.TRANSPARENT
	await get_tree().create_timer(delay).timeout
	if disabled:
		return
	$AnimationPlayer.play("in")
	mouse_filter = Control.MOUSE_FILTER_STOP


func play_discard():
	disabled = true
	$HoverAnimationPlayer.stop()
	$AnimationPlayer.play("discard")


func _pause_menu_open() -> bool:
	var scene := get_tree().current_scene
	if scene == null:
		return false
	var pause := scene.get_node_or_null("PauseMenu")
	return pause != null and pause.open


func select_card():
	if disabled or _pause_menu_open():
		return
	disabled = true
	$HoverAnimationPlayer.stop()
	$AnimationPlayer.play("selected")
	for other_card in get_tree().get_nodes_in_group("upgrade_card"):
		if other_card != self:
			other_card.play_discard()
	await $AnimationPlayer.animation_finished
	selected.emit()


func on_gui_input(event: InputEvent):
	if event.is_action_pressed("left_click"):
		select_card()


func _unhandled_input(event: InputEvent) -> void:
	if disabled or not has_focus():
		return
	if event.is_action_pressed("ui_accept"):
		select_card()
		get_viewport().set_input_as_handled()


func on_mouse_entered():
	if disabled:
		return
	hovered = true
	if not _pause_menu_open():
		grab_focus()
	$HoverAnimationPlayer.play("Hover")
	queue_redraw()


func on_mouse_exited():
	hovered = false
	queue_redraw()


func on_focus_entered():
	if disabled:
		return
	hovered = true
	$HoverAnimationPlayer.play("Hover")
	queue_redraw()


func on_focus_exited():
	hovered = false
	queue_redraw()
