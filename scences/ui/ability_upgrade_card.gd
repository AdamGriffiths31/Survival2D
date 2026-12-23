extends Control

signal selected

const TouchMode = preload("res://scripts/touch_mode.gd")
const Stats = preload("res://scripts/combat_stats.gd")
const ATLAS = preload("res://assets/ui/desert_relics.png")
const CARD_SIZE = Vector2(196, 249)
const INK = Color("302035")
const GOLD = Color("ffca6a")
const TEAL = Color("276b6a")
const RUST = Color("954528")
const BLUE = Color("354f76")
const PLUM = Color("733958")

# Tile in the four-column atlas, accent, family, short description.
const CARDS = {
	"lightning": [0, TEAL, "CHAIN", "Shock up to 3 enemies."],
	"axe": [1, RUST, "ORBIT", "Spin an axe around you."],
	"ballista": [2, BLUE, "DEPLOY", "Press Q to place it once."],
	"sword_damage": [3, PLUM, "SWORD", "Hit harder with each strike."],
	"sword_rate": [4, PLUM, "SWORD", "Shorten the attack delay."],
	"sword_crescent": [3, PLUM, "CRESCENT", "Locks Duelist's Edge."],
	"sword_duelist": [4, PLUM, "DUELIST", "Locks Crescent Slash."],
	"axe_damage": [5, RUST, "AXE", "Strengthen every axe hit."],
	"axe_size": [5, RUST, "SIZE", "Locks Twin Axes."],
	"axe_twin": [1, RUST, "TWIN", "Locks Great Axe."],
	"player_speed": [6, Color("506332"), "MOVEMENT", "Run faster in any direction."],
	"lightning_damage": [7, TEAL, "STAFF", "Boost every lightning hit."],
	"lightning_chain": [8, TEAL, "STAFF", "Jump to one more enemy."],
	"lightning_rate": [9, TEAL, "STAFF", "Cast lightning more often."],
	"lightning_static": [8, TEAL, "STATIC", "Locks Overcharge."],
	"lightning_overcharge": [7, TEAL, "SURGE", "Locks Static Field."],
	"ballista_damage": [10, BLUE, "BALLISTA", "Strengthen every bolt."],
	"ballista_range": [11, BLUE, "BALLISTA", "Reach more distant foes."],
	"ballista_rate": [12, BLUE, "BALLISTA", "Fire bolts more often."],
	"ballista_pierce": [10, BLUE, "PIERCE", "Locks Mobile Mount."],
	"ballista_mobile": [11, BLUE, "MOBILE", "Locks Piercing Bolts."],
}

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
	var card = CARDS.get(upgrade.id, [0, TEAL, "UPGRADE", upgrade.description])
	tile = card[0]
	accent = card[1]
	tag = card[2]
	if upgrade.max_quantity != 1:
		tag += "  %d" % rank
		if upgrade.max_quantity > 0:
			tag += "/%d" % upgrade.max_quantity
	name_label.text = upgrade.name
	description_label.text = "Tap Ballista to place." if upgrade.id == "ballista" and TouchMode.enabled() else card[3]
	stat = format_stat(upgrade.id, rank)
	queue_redraw()


func format_stat(id: String, rank: int) -> String:
	match id:
		"lightning":
			return "%d DMG every %ds" % [Stats.value("lightning_damage"), Stats.value("lightning_rate")]
		"axe":
			return "%d DMG every %.1fs" % [Stats.value("axe_damage"), Stats.AXE_INTERVAL]
		"ballista":
			return "%d DMG every %.1fs" % [Stats.value("ballista_damage"), Stats.value("ballista_rate")]
		"sword_damage":
			return "%s DMG" % damage_text(Stats.value(id, rank))
		"axe_damage":
			return "+%d%% base DMG" % Stats.damage_bonus(id)
		"axe_size":
			return "+%d%% blade size" % roundi((Stats.value(id, rank) - 1.0) * 100)
		"axe_twin":
			return "2 axes, %d%% DMG each" % roundi(Stats.AXE_TWIN_DAMAGE * 100)
		"sword_rate":
			return "%.2fs cooldown" % Stats.value(id, rank)
		"sword_crescent":
			return "+%d%% strike size" % roundi(100 * (Stats.SWORD_CRESCENT_SCALE - 1.0))
		"sword_duelist":
			return "+%d%% elite DMG" % roundi(100 * (Stats.SWORD_DUELIST_DAMAGE - 1.0))
		"lightning_damage", "ballista_damage":
			return "%d DMG" % Stats.value(id, rank)
		"lightning_rate":
			return "%.1fs cooldown" % Stats.value(id, rank)
		"ballista_rate":
			return "%.1fs reload" % Stats.value(id, rank)
		"lightning_chain":
			return "%d targets" % Stats.value(id, rank)
		"lightning_static":
			return "-%d%% speed for %.1fs" % [roundi(100 * (1.0 - Stats.LIGHTNING_SLOW)), Stats.LIGHTNING_SLOW_TIME]
		"lightning_overcharge":
			return "+%d%% first hit" % roundi(100 * (Stats.LIGHTNING_OVERCHARGE - 1.0))
		"ballista_range":
			return "%d px range" % Stats.value(id, rank)
		"ballista_pierce":
			return "Up to %d foes" % Stats.BALLISTA_PIERCE_TARGETS
		"ballista_mobile":
			return "Redeploy every %ds" % Stats.BALLISTA_REDEPLOY_TIME
		"player_speed":
			return "%d px/s" % Stats.value(id, rank)
	return ""


func damage_text(amount: float) -> String:
	if is_equal_approx(amount, roundf(amount)):
		return "%d" % roundi(amount)
	return "%.2f" % amount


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
