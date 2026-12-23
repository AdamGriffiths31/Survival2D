extends "res://scences/ui/relic_hud.gd"
## Read-only field guide to every available upgrade, grouped by weapon.

signal closed

const PathMap = preload("res://scences/ui/upgrade_path_map.gd")
const BUTTON = preload("res://scences/ui/sound_button.tscn")
const THEME = preload("res://resources/theme/relic_menu.tres")
const HEADING_FONT = preload("res://resources/theme/fonts/DejaVuSans-Bold.ttf")
const DETAIL_COLOR = Color("e9cdb6")
# One record per path. Adding another category automatically creates a card.
const PATHS = [
	{"id": "sword", "name": "Sword", "icon": 3, "color": Color("e0a5c5")},
	{"id": "axe", "name": "Axe", "icon": 1, "color": Color("f4ab70")},
	{"id": "lightning", "name": "Lightning Staff", "icon": 0, "color": TEAL},
	{"id": "ballista", "name": "Ballista", "icon": 2, "color": Color("a1c9f5")},
	{"id": "obelisk", "name": "Sunstone Obelisk", "icon": 13, "color": Color("c3a3ea")},
	{"id": "movement", "name": "Movement", "icon": 6, "color": Color("b9d57a")},
]
const ATLAS = preload("res://assets/ui/desert_relics.png")
const CARD_SIZE := Vector2(90, 151)
const CARD_GAP := 8

var selected := -1
var last_selected := 0
var cards: Array[Button] = []
var gallery: ScrollContainer
var grid: GridContainer
var back_button: Button
var path_map: ScrollContainer
var detail_top := 8.0
var detail_height := 344.0


func _ready():
	gallery = ScrollContainer.new()
	gallery.name = "Gallery"
	gallery.position = Vector2(34, 108)
	gallery.size = Vector2(592, 220)
	gallery.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	gallery.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	gallery.follow_focus = true
	gallery.scroll_deadzone = 8
	add_child(gallery)
	grid = GridContainer.new()
	grid.name = "Cards"
	grid.columns = 6
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", CARD_GAP)
	grid.add_theme_constant_override("v_separation", CARD_GAP)
	gallery.add_child(grid)
	for i in PATHS.size():
		var card := make_card(PATHS[i], i)
		cards.append(card)
	path_map = PathMap.new()
	path_map.name = "PathMap"
	path_map.position = Vector2(26, 75)
	path_map.size = Vector2(600, 264)
	add_child(path_map)
	back_button = make_button("Back", Rect2(526, 20, 90, 33), self)
	back_button.pressed.connect(go_back)
	open_gallery(false)


func make_button(title: String, bounds: Rect2, parent: Node) -> Button:
	var button = BUTTON.instantiate() as Button
	button.text = title
	button.theme = THEME
	button.add_theme_font_override("font", HEADING_FONT)
	button.add_theme_font_size_override("font_size", 16)
	button.position = bounds.position
	button.size = bounds.size
	parent.add_child(button)
	return button


func card_style(fill: Color, border: Color, thickness: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(thickness)
	style.set_corner_radius_all(5)
	return style


func make_card(path: Dictionary, index: int) -> Button:
	var card := make_button(path.name, Rect2(Vector2.ZERO, CARD_SIZE), grid)
	card.custom_minimum_size = CARD_SIZE
	card.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	card.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var color: Color = path.color
	card.add_theme_stylebox_override("normal", card_style(Color("3b283b"), color, 2))
	card.add_theme_stylebox_override("hover", card_style(Color("513246"), color.lightened(0.25), 2))
	card.add_theme_stylebox_override("pressed", card_style(Color("65434a"), GOLD, 2))
	var focus := card_style(Color.TRANSPARENT, GOLD, 3)
	focus.draw_center = false
	card.add_theme_stylebox_override("focus", focus)
	# Keep the native button label for assistive technology and draw the artwork/name ourselves.
	for name in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		card.add_theme_color_override(name, Color.TRANSPARENT)
	card.draw.connect(draw_gallery_card.bind(card, path))
	card.pressed.connect(open_path.bind(index))
	return card


func draw_gallery_card(card: Button, path: Dictionary) -> void:
	var tile: int = path.icon
	var region := Rect2(Vector2(tile % 4, floori(tile / 4.0)) * Vector2(196, 249) + Vector2(49, 17), Vector2(98, 87))
	var icon := Rect2(7, 7, CARD_SIZE.x - 14, 84)
	card.draw_texture_rect_region(ATLAS, icon, region)
	card.draw_rect(icon, path.color, false, 1)
	card.draw_line(Vector2(12, 99), Vector2(CARD_SIZE.x - 12, 99), path.color)
	var labels: PackedStringArray = path.name.split(" ")
	var baseline := 128.0 if labels.size() == 1 else 117.0
	for label in labels:
		card.draw_string(HEADING_FONT, Vector2(0, baseline), label, HORIZONTAL_ALIGNMENT_CENTER, CARD_SIZE.x, 13, IVORY)
		baseline += 17


func open_path(index: int) -> void:
	if index < 0 or index >= PATHS.size():
		return
	selected = index
	last_selected = index
	gallery.hide()
	path_map.show_path(PATHS[index])
	fit_detail_panel()
	back_button.grab_focus()
	queue_redraw()


func fit_detail_panel() -> void:
	var body_height := clampf(path_map.content.custom_minimum_size.y, 78.0, 264.0)
	detail_height = body_height + 68.0
	detail_top = (360.0 - detail_height) / 2.0
	path_map.position = Vector2(26, detail_top + 59)
	path_map.size = Vector2(600, body_height)
	back_button.position.y = detail_top + 12


func open_gallery(restore_focus := true) -> void:
	selected = -1
	path_map.hide()
	back_button.position.y = 20
	gallery.show()
	if restore_focus and is_visible_in_tree():
		cards[last_selected].grab_focus()
	queue_redraw()


func begin_browsing() -> void:
	last_selected = 0
	gallery.scroll_vertical = 0
	open_gallery()


func go_back() -> void:
	if selected >= 0:
		open_gallery()
	else:
		closed.emit()


func text_at(value: String, x: float, y: float, size_: int, color: Color, font: Font = null):
	draw_string(font if font != null else ThemeDB.fallback_font, Vector2(x, y), value, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, color)


func _draw():
	var viewport := get_viewport_rect().size
	box(-position.x, -position.y, viewport.x, viewport.y, Color("1a1324dc"))
	if selected < 0:
		plate(10, 8, 620, 344)
		bevel(526, 20, 90, 33, COPPER, 4)
		bevel(528, 22, 86, 29, INK, 3)
		text_at("UPGRADE GUIDE", 24, 39, 27, GOLD, FONT)
		text_at("Weapons and movement", 24, 55, 14, IVORY)
		return
	plate(10, detail_top, 620, detail_height)
	bevel(526, detail_top + 12, 90, 33, COPPER, 4)
	bevel(528, detail_top + 14, 86, 29, INK, 3)
	var path: Dictionary = PATHS[selected]
	var icon := Rect2(25, detail_top + 10, 63, 37)
	draw_texture_rect_region(ATLAS, icon, PathMap.icon_region(path.icon))
	draw_rect(icon, path.color, false, 1)
	text_at(path.name.to_upper(), 97, detail_top + 30, 27, GOLD, FONT)
	text_at(PathMap.information(path.id).summary, 97, detail_top + 47, 13, IVORY)
	box(26, detail_top + 54, 588, 1, Color("694455"))
