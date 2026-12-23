extends "res://scences/ui/relic_hud.gd"
## Visual-only enemy gallery. All portraits use the live game textures.

signal closed

const BUTTON = preload("res://scences/ui/sound_button.tscn")
const THEME = preload("res://resources/theme/relic_menu.tres")
const CARD_SIZE := Vector2(132, 122)
const COLUMNS := 4
const PORTRAITS = [
	{"id": "Rat", "texture": preload("res://scences/game_object/basic_enemy/basic_enemy.png"), "color": Color("8a664d")},
	{"id": "Wizard", "texture": preload("res://scences/game_object/wizard_enemy.png"), "color": Color("b36b49")},
	{"id": "Brute", "texture": preload("res://scences/game_object/brute_enemy/brute.svg"), "color": Color("92648a")},
	{"id": "Wraith", "texture": preload("res://scences/game_object/wraith_enemy/wraith.png"), "color": Color("438a85")},
	{"id": "Mummy", "texture": preload("res://scences/game_object/mummy_enemy/mummy.svg"), "color": Color("a9976e")},
	{"id": "Colossus", "texture": preload("res://scences/game_object/colossus_enemy/colossus.png"), "color": Color("b48a4e")},
	{"id": "Pharaoh", "texture": preload("res://scences/game_object/pharaoh_enemy/pharaoh.svg"), "color": Color("c99e62")},
]

var gallery: ScrollContainer
var rows: VBoxContainer
var cards: Array[Control] = []
var back_button: Button


func _ready() -> void:
	gallery = ScrollContainer.new()
	gallery.name = "Gallery"
	gallery.position = Vector2(35, 65)
	gallery.size = Vector2(570, 272)
	gallery.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	gallery.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	gallery.scroll_deadzone = 8
	add_child(gallery)
	rows = VBoxContainer.new()
	rows.name = "PortraitRows"
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rows.add_theme_constant_override("separation", 12)
	gallery.add_child(rows)
	for portrait in PORTRAITS:
		add_portrait(portrait)

	back_button = BUTTON.instantiate() as Button
	back_button.name = "BackButton"
	back_button.theme = THEME
	back_button.text = "Back"
	back_button.position = Vector2(526, 20)
	back_button.size = Vector2(90, 33)
	add_child(back_button)
	back_button.pressed.connect(func(): closed.emit())


func add_portrait(portrait: Dictionary) -> void:
	if cards.size() % COLUMNS == 0:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 9)
		rows.add_child(row)
	var card := Control.new()
	card.name = portrait.id
	card.custom_minimum_size = CARD_SIZE
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	card.draw.connect(draw_portrait.bind(card, portrait))
	rows.get_child(-1).add_child(card)
	cards.append(card)


func begin_browsing() -> void:
	gallery.scroll_vertical = 0
	back_button.grab_focus()


func draw_portrait(card: Control, portrait: Dictionary) -> void:
	var color: Color = portrait.color
	var background := Color("402b3d").lerp(color, 0.14)
	var outer := StyleBoxFlat.new()
	outer.bg_color = background
	outer.border_color = color
	outer.set_border_width_all(2)
	outer.set_corner_radius_all(5)
	card.draw_style_box(outer, Rect2(Vector2.ZERO, card.size))
	var texture: Texture2D = portrait.texture
	var center := card.size / 2.0
	var sprite_scale := floorf(minf((card.size.x - 28) / texture.get_width(), (card.size.y - 16) / texture.get_height()))
	sprite_scale = clampf(sprite_scale, 1.0, 4.0)
	var shadow_size := Vector2(minf(card.size.x * 0.25, texture.get_width() * sprite_scale * 0.48), 7.0)
	card.draw_set_transform(center + Vector2(0, texture.get_height() * sprite_scale * 0.39), 0, shadow_size)
	card.draw_circle(Vector2.ZERO, 1.0, Color("1b16256a"))
	card.draw_set_transform(Vector2.ZERO)
	var size := texture.get_size() * sprite_scale
	card.draw_texture_rect(texture, Rect2((center - size / 2).round(), size), false)


func _draw() -> void:
	var viewport := get_viewport_rect().size
	box(-position.x, -position.y, viewport.x, viewport.y, Color("1a1324dc"))
	plate(10, 8, 620, 344)
	bevel(526, 20, 90, 33, COPPER, 4)
	bevel(528, 22, 86, 29, INK, 3)
	draw_string(FONT, Vector2(24, 45), "BESTIARY", HORIZONTAL_ALIGNMENT_LEFT, -1, 29, GOLD)
