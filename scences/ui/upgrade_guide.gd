extends "res://scences/ui/relic_hud.gd"
## Read-only field guide to every available upgrade, grouped by weapon.

signal closed

const TouchMode = preload("res://scripts/touch_mode.gd")
const Catalog = preload("res://scripts/upgrade_catalog.gd")
const Stats = preload("res://scripts/combat_stats.gd")
const BUTTON = preload("res://scences/ui/sound_button.tscn")
const THEME = preload("res://resources/theme/relic_menu.tres")
const HEADING_FONT = preload("res://resources/theme/fonts/DejaVuSans-Bold.ttf")
const STAT_FONT = preload("res://resources/theme/fonts/DejaVuSansMono.ttf")
const RANK_FONT = preload("res://resources/theme/fonts/DejaVuSansMono-Bold.ttf")
const DETAIL_COLOR = Color("e9cdb6")
const TABS = ["Sword", "Axe", "Lightning", "Ballista", "Player"]
const TAB_COLORS = [Color("e0a5c5"), Color("f4ab70"), TEAL, Color("a1c9f5"), Color("b9d57a")]

var selected := 0
var tabs: Array[Button] = []


func _ready():
	for i in TABS.size():
		var tab = make_button(TABS[i], Rect2(24 + 119 * i, 64, 116, 32))
		tab.pressed.connect(select_tab.bind(i))
		tabs.append(tab)
	make_button("Back", Rect2(526, 20, 90, 33)).pressed.connect(func(): closed.emit())


func make_button(title: String, bounds: Rect2) -> Button:
	var button = BUTTON.instantiate() as Button
	button.text = title
	button.theme = THEME
	button.add_theme_font_override("font", HEADING_FONT)
	button.add_theme_font_size_override("font_size", 16)
	button.position = bounds.position
	button.size = bounds.size
	add_child(button)
	return button


func select_tab(index: int):
	selected = index
	queue_redraw()


func focus_tab():
	tabs[selected].grab_focus()


func text_at(value: String, x: float, y: float, size_: int, color: Color, font: Font = null):
	draw_string(font if font != null else ThemeDB.fallback_font, Vector2(x, y), value, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, color)


func right_text(value: String, x: float, y: float, color: Color):
	var width := RANK_FONT.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	text_at(value, x - width, y, 14, color.lightened(0.30), RANK_FONT)


func rank_label(upgrade: AbilityUpgrade) -> String:
	return "UNLIMITED" if upgrade.max_quantity == 0 else ("ONCE" if upgrade.max_quantity == 1 else "MAX %d" % upgrade.max_quantity)


func detail(upgrade: AbilityUpgrade) -> String:
	var id = upgrade.id
	var rank = upgrade.max_quantity
	match id:
		"sword_damage":
			return "Rank 1: %d damage. Later ranks: +%.2f damage" % [Stats.value(id, 1), Stats.SWORD_DAMAGE_STEP]
		"axe_damage":
			return "+%.2f damage per rank (+%d%% of base)" % [Stats.value(id, 1) - Stats.value(id), Stats.damage_bonus(id)]
		"sword_rate":
			return "-0.15s per rank  |  %.2fs to %.2fs cooldown" % [Stats.value(id, 1), Stats.value(id, rank)]
		"axe_size":
			return "+%d%% size per rank" % roundi((Stats.value(id, 1) - 1) * 100)
		"axe_twin":
			return "%d%% damage per axe" % roundi(Stats.AXE_TWIN_DAMAGE * 100)
		"lightning_damage", "ballista_damage":
			return "+%d damage per rank  |  %d to %d DMG" % [Stats.value(id, 1) - Stats.value(id), Stats.value(id, 1), Stats.value(id, rank)]
		"lightning_chain":
			return "+1 enemy per rank  |  %d to %d targets" % [Stats.value(id, 1), Stats.value(id, rank)]
		"lightning_rate", "ballista_rate":
			return "-0.2s per rank  |  %.1fs to %.1fs between attacks" % [Stats.value(id, 1), Stats.value(id, rank)]
		"ballista_range":
			return "+30px per rank  |  %d to %d px reach" % [Stats.value(id, 1), Stats.value(id, rank)]
		"player_speed":
			return "+9px/s per rank  |  %d to %d px/s" % [Stats.value(id, 1), Stats.value(id, rank)]
	return upgrade.description


func row(upgrade: AbilityUpgrade, y: int, color: Color):
	box(34, y, 572, 47, Color("462c3f"))
	box(34, y, 3, 47, color)
	text_at(upgrade.name, 46, y + 19, 19, IVORY, HEADING_FONT)
	right_text(rank_label(upgrade), 596, y + 17, color)
	text_at(detail(upgrade), 46, y + 39, 15, DETAIL_COLOR, STAT_FONT)


func branch(upgrade: AbilityUpgrade, x: int, secondary: String):
	box(x, 182, 280, 78, Color("462c3f"))
	box(x, 182, 280, 2, TAB_COLORS[1])
	text_at(upgrade.name, x + 12, 204, 19, IVORY, HEADING_FONT)
	right_text(rank_label(upgrade), x + 268, 200, TAB_COLORS[1])
	text_at(detail(upgrade), x + 12, 227, 16, GOLD, STAT_FONT)
	text_at(secondary, x + 12, 249, 15, DETAIL_COLOR)


func specialization_card(upgrade: AbilityUpgrade, x: int, color: Color):
	box(x, 166, 280, 60, Color("462c3f"))
	box(x, 166, 280, 2, color)
	text_at(upgrade.name, x + 9, 186, 17, IVORY, HEADING_FONT)
	right_text("ONCE", x + 272, 184, color)
	var lines = specialization_lines(upgrade)
	text_at(lines[0], x + 9, 205, 14, GOLD, STAT_FONT)
	text_at(lines[1], x + 9, 220, 14, DETAIL_COLOR)


func specialization_lines(upgrade: AbilityUpgrade) -> Array[String]:
	match upgrade.id:
		"lightning_static":
			return ["-%d%% speed for %.1fs" % [roundi(100 * (1.0 - Stats.LIGHTNING_SLOW)), Stats.LIGHTNING_SLOW_TIME], "Slows foes; boss resists."]
		"lightning_overcharge":
			return ["+%d%% first-strike DMG" % roundi(100 * (Stats.LIGHTNING_OVERCHARGE - 1.0)), "Other jumps stay normal."]
		"ballista_pierce":
			return ["Up to %d targets per bolt" % Stats.BALLISTA_PIERCE_TARGETS, "Later hits: %d%% damage." % roundi(Stats.BALLISTA_PIERCE_DAMAGE * 100)]
		"ballista_mobile":
			return ["Redeploy every %ds" % Stats.BALLISTA_REDEPLOY_TIME, "Tap Ballista, choose a spot." if TouchMode.enabled() else "Press Q, then choose a spot."]
		"sword_crescent":
			return ["+%d%% strike size" % roundi(100 * (Stats.SWORD_CRESCENT_SCALE - 1.0)), "Larger swipe and hitbox."]
		"sword_duelist":
			return ["+%d%% damage to elites" % roundi(100 * (Stats.SWORD_DUELIST_DAMAGE - 1.0)), "Prioritises %d+ HP foes." % Stats.SWORD_DUELIST_MIN_HEALTH]
	return [upgrade.name, upgrade.description]


func compact_row(upgrade: AbilityUpgrade, y: int, color: Color):
	box(34, y, 572, 29, Color("462c3f"))
	box(34, y, 3, 29, color)
	text_at(upgrade.name, 46, y + 20, 16, IVORY, HEADING_FONT)
	var id = upgrade.id
	var rank = upgrade.max_quantity
	var stats = ""
	match id:
		"lightning_damage", "ballista_damage":
			stats = "+%d/rank | %d to %d DMG" % [Stats.value(id, 1) - Stats.value(id), Stats.value(id, 1), Stats.value(id, rank)]
		"lightning_chain":
			stats = "+1/rank | %d to %d targets" % [Stats.value(id, 1), Stats.value(id, rank)]
		"lightning_rate", "ballista_rate":
			stats = "-0.2s/rank | %.1fs to %.1fs" % [Stats.value(id, 1), Stats.value(id, rank)]
		"ballista_range":
			stats = "+30px/rank | %d to %d px" % [Stats.value(id, 1), Stats.value(id, rank)]
		"sword_damage":
			stats = "rank 1: %d DMG, then +%.2f" % [Stats.value(id, 1), Stats.SWORD_DAMAGE_STEP]
		"sword_rate":
			stats = "-0.15s/rank | %.2fs to %.2fs" % [Stats.value(id, 1), Stats.value(id, rank)]
	text_at(stats, 237, y + 20, 14, DETAIL_COLOR, STAT_FONT)
	right_text(rank_label(upgrade), 596, y + 19, color)


func draw_specializations(pair: Array, upgrades: Array, color: Color, footer_text := "Choose one specialization. Normal upgrades remain available."):
	specialization_card(pair[0], 34, color)
	specialization_card(pair[1], 326, color)
	for i in upgrades.size():
		compact_row(upgrades[i], 230 + i * 30, color)
	footer(footer_text)


func footer(message: String):
	draw_string(ThemeDB.fallback_font, Vector2(24, 338), message, HORIZONTAL_ALIGNMENT_CENTER, 592, 15, GOLD)


func _draw():
	var viewport := get_viewport_rect().size
	box(-position.x, -position.y, viewport.x, viewport.y, Color("1a1324dc"))
	plate(10, 8, 620, 344)
	text_at("UPGRADE GUIDE", 24, 39, 27, GOLD, FONT)
	text_at("Choose a weapon to explore its upgrade path.", 24, 55, 14, IVORY)
	bevel(526, 20, 90, 33, COPPER, 4)
	bevel(528, 22, 86, 29, INK, 3)
	for i in TABS.size():
		var x = 24 + 119 * i
		bevel(x, 64, 116, 32, TAB_COLORS[i] if i == selected else COPPER, 4)
		bevel(x + 2, 66, 112, 28, Color("65434a") if i == selected else INK, 3)

	var color = TAB_COLORS[selected]
	var title: String
	var summary: String
	var status: String
	var upgrades: Array
	match selected:
		0:
			title = "Sword"
			status = "STARTER WEAPON"
			summary = "%d damage  |  %.1fs cooldown  |  nearest enemy" % [Stats.value("sword_damage"), Stats.value("sword_rate")]
			upgrades = [Catalog.SWORD_DAMAGE, Catalog.SWORD_RATE]
		1:
			title = Catalog.AXE.name
			status = "UNLOCK FIRST"
			summary = "%d damage  |  every %.1fs  |  outward spiral" % [Stats.value("axe_damage"), Stats.AXE_INTERVAL]
			upgrades = Catalog.FOLLOWUPS["axe"]
		2:
			title = Catalog.LIGHTNING.name
			status = "UNLOCK FIRST"
			summary = "%d damage  |  %.1fs cooldown  |  %d targets" % [Stats.value("lightning_damage"), Stats.value("lightning_rate"), Stats.value("lightning_chain")]
			upgrades = Catalog.FOLLOWUPS["lightning"]
		3:
			title = Catalog.BALLISTA.name
			status = "UNLOCK FIRST"
			summary = "%d damage  |  %.1fs reload  |  %s" % [Stats.value("ballista_damage"), Stats.value("ballista_rate"), "Tap Ballista to place" if TouchMode.enabled() else "Q then click to place"]
			upgrades = Catalog.FOLLOWUPS["ballista"]
		4:
			title = "Player"
			status = "AVAILABLE FROM START"
			summary = "%d px/s base movement speed" % Stats.value("player_speed")
			upgrades = [Catalog.PLAYER_SPEED]

	box(24, 105, 592, 53, Color("513246"))
	box(24, 105, 4, 53, color)
	text_at(title, 36, 127, 19, color, HEADING_FONT)
	right_text(status, 606, 125, color)
	text_at(summary, 36, 148, 16, IVORY)
	if selected == 1:
		box(319, 158, 2, 12, COPPER)
		box(170, 170, 300, 1, COPPER)
		box(170, 170, 1, 12, COPPER)
		box(469, 170, 1, 12, COPPER)
		branch(Catalog.GREAT_AXE, 34, "Up to %d%% larger blade and hitbox." % roundi((Stats.value("axe_size", Catalog.GREAT_AXE.max_quantity) - 1) * 100))
		branch(Catalog.TWIN_AXES, 326, "2 axes, opposite directions.")
		row(Catalog.AXE_DAMAGE, 270, color)
		footer("Choose one specialization. Axe Damage is available to both.")
	elif selected == 0:
		draw_specializations(Catalog.SPECIALIZATIONS["sword"], upgrades, color, "Choose one after your first Sword upgrade. Shared ranks remain.")
	elif selected == 2:
		draw_specializations(Catalog.SPECIALIZATIONS["lightning"], upgrades, color)
	elif selected == 3:
		draw_specializations(Catalog.SPECIALIZATIONS["ballista"], upgrades, color)
	else:
		for i in upgrades.size():
			box(319, 158 + i * 52, 2, 8, COPPER)
			row(upgrades[i], 166 + i * 52, color)
		footer("Level up to pick an upgrade. Ranks stack within a run.")
