extends ScrollContainer
## Read-only weapon progression map. Gameplay resources supply ranks and effects.

const Catalog = preload("res://scripts/upgrade_catalog.gd")
const TouchMode = preload("res://scripts/touch_mode.gd")
const UpgradeCard = preload("res://scences/ui/ability_upgrade_card.gd")
const Atlas = preload("res://assets/ui/desert_relics.png")
const HEADING = preload("res://resources/theme/fonts/DejaVuSans-Bold.ttf")
const MONO = preload("res://resources/theme/fonts/DejaVuSansMono.ttf")
const GOLD = Color("ffca6a")
const IVORY = Color("fff3ce")
const MUTED = Color("e9cdb6")
const CARD = Color("402b3d")
const LINE = Color("694455")
const WIDTH := 580.0
const SHARED_X := 354.0
const BRANCH_X := 106.0
const BRANCH_HEIGHT := 58.0
const BRANCH_GAP := 12.0
const ROW_HEIGHT := 50.0
const ROW_GAP := 6.0
const CARD_TOP := 23.0
const ROOT_WIDTH := 82.0

var content: Control
var branch_cards: Array[Panel] = []
var shared_cards: Array[Panel] = []
var path_color := GOLD
var path_data: Dictionary


func _ready() -> void:
	horizontal_scroll_mode = SCROLL_MODE_DISABLED
	vertical_scroll_mode = SCROLL_MODE_AUTO
	scroll_deadzone = 8


static func information(id: String) -> Dictionary:
	match id:
		"sword":
			return {"summary": "Automatically strikes nearby enemies", "requirement": "After your first Sword upgrade", "shared": [Catalog.SWORD_DAMAGE, Catalog.SWORD_RATE]}
		"axe":
			return {"summary": "A spinning blade sweeps nearby enemies", "requirement": "Unlock the weapon first", "shared": Catalog.FOLLOWUPS[id]}
		"lightning":
			return {"summary": "Chains lightning between enemies", "requirement": "Unlock the weapon first", "shared": Catalog.FOLLOWUPS[id]}
		"ballista":
			return {"summary": "Deployable turret  |  %s" % ("Tap to place" if TouchMode.enabled() else "Q then click"), "requirement": "Unlock the weapon first", "shared": Catalog.FOLLOWUPS[id]}
		"obelisk":
			return {"summary": "Slows nearby enemies  |  %s" % ("Tap to place" if TouchMode.enabled() else "E then click"), "requirement": "Unlock the weapon first", "shared": Catalog.FOLLOWUPS[id]}
		"movement":
			return {"summary": "Improve your mobility", "requirement": "Available from start", "shared": [Catalog.PLAYER_SPEED]}
	return {"summary": "", "requirement": "", "shared": Catalog.FOLLOWUPS.get(id, [])}


func show_path(path: Dictionary) -> void:
	render_path(path, information(path.id), Catalog.SPECIALIZATIONS.get(path.id, []))


func render_path(path: Dictionary, details: Dictionary, branches: Array) -> void:
	if is_instance_valid(content):
		remove_child(content)
		content.queue_free()
	branch_cards.clear()
	shared_cards.clear()
	path_data = details
	path_color = path.color
	content = Control.new()
	content.name = "PathContent"
	content.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(content)
	var shared: Array = path_data.shared
	var has_branches := not branches.is_empty()
	var shared_x := SHARED_X if has_branches else 0.0
	var shared_width := WIDTH - shared_x
	var branch_height := CARD_TOP + branches.size() * (BRANCH_HEIGHT + BRANCH_GAP) - BRANCH_GAP if has_branches else 0.0
	var shared_height := CARD_TOP + shared.size() * (ROW_HEIGHT + ROW_GAP) - ROW_GAP
	var content_height := maxf(branch_height, shared_height) + 4.0
	content.custom_minimum_size = Vector2(WIDTH, content_height)
	content.size = content.custom_minimum_size

	if has_branches:
		label(content, "SPECIALIZATION PATHS", Rect2(0, 0, 340, 18), 14, GOLD, MONO)
		var centers: Array[float] = []
		for i in branches.size():
			var y := CARD_TOP + i * (BRANCH_HEIGHT + BRANCH_GAP)
			centers.append(y + BRANCH_HEIGHT / 2.0)
			branch_cards.append(compact_card(branches[i], Rect2(BRANCH_X, y, 340.0 - BRANCH_X, BRANCH_HEIGHT), true))
		var root_center: float = (centers.front() + centers.back()) / 2.0
		var starter := panel(content, Rect2(0, root_center - 31, ROOT_WIDTH, 62), path_color)
		starter.tooltip_text = path_data.requirement
		starter.mouse_filter = Control.MOUSE_FILTER_PASS
		add_icon(starter, path.icon, Rect2(5, 4, ROOT_WIDTH - 10, 38))
		var root_name: String = "Lightning" if path.id == "lightning" else ("Obelisk" if path.id == "obelisk" else path.name)
		label(starter, root_name, Rect2(3, 43, ROOT_WIDTH - 6, 16), 13, IVORY, HEADING, HORIZONTAL_ALIGNMENT_CENTER)
		content.draw.connect(draw_connections.bind(content, centers, root_center))
	label(content, "SHARED UPGRADES" if has_branches else "AVAILABLE FROM START", Rect2(shared_x, 0, shared_width, 18), 14, GOLD, MONO)
	for i in shared.size():
		shared_cards.append(compact_card(shared[i], Rect2(shared_x, CARD_TOP + i * (ROW_HEIGHT + ROW_GAP), shared_width, ROW_HEIGHT), false))
	scroll_vertical = 0
	show()


func draw_connections(canvas: Control, centers: Array[float], root_center: float) -> void:
	var junction := (ROOT_WIDTH + BRANCH_X) / 2.0
	canvas.draw_line(Vector2(ROOT_WIDTH, root_center), Vector2(junction, root_center), path_color, 1.5)
	canvas.draw_line(Vector2(junction, centers.front()), Vector2(junction, centers.back()), path_color, 1.5)
	for y in centers:
		canvas.draw_line(Vector2(junction, y), Vector2(BRANCH_X, y), path_color, 1.5)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(junction, root_center - 4), Vector2(junction + 4, root_center), Vector2(junction, root_center + 4), Vector2(junction - 4, root_center)]), GOLD)
	canvas.draw_line(Vector2(347, 0), Vector2(347, canvas.size.y), LINE, 1)


func panel(parent: Control, bounds: Rect2, border: Color) -> Panel:
	var result := Panel.new()
	result.position = bounds.position
	result.size = bounds.size
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = CARD
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	result.add_theme_stylebox_override("panel", style)
	parent.add_child(result)
	return result


func label(parent: Control, value: String, bounds: Rect2, font_size: int, color: Color, face: Font = null, alignment := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var result := Label.new()
	result.text = value
	result.position = bounds.position
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.horizontal_alignment = alignment
	result.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	result.add_theme_font_override("font", face if face else ThemeDB.fallback_font)
	result.add_theme_font_size_override("font_size", font_size)
	result.add_theme_color_override("font_color", color)
	result.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	parent.add_child(result)
	result.size = bounds.size
	return result


static func icon_region(tile: int) -> Rect2:
	return Rect2(Vector2(tile % 4, floori(tile / 4.0)) * Vector2(196, 249) + Vector2(16, 15), Vector2(164, 91))


func add_icon(parent: Control, tile: int, bounds: Rect2) -> void:
	var image := TextureRect.new()
	var texture := AtlasTexture.new()
	texture.atlas = Atlas
	texture.region = icon_region(tile)
	image.texture = texture
	image.position = bounds.position
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(image)
	image.size = bounds.size


func tile_for(upgrade: AbilityUpgrade) -> int:
	return UpgradeCard.CARDS.get(upgrade.id, [0])[0]


func add_limit(parent: Control, levels: int, right: float, y: float) -> void:
	var limit := Control.new()
	limit.name = "UpgradeLimit"
	limit.set_meta("levels", levels)
	var width := maxf(16.0, levels * 9.0)
	limit.position = Vector2(right - width, y)
	limit.size = Vector2(width, 13)
	limit.mouse_filter = Control.MOUSE_FILTER_PASS
	limit.tooltip_text = "Unlimited upgrades" if levels == 0 else ("%d upgrade level" % levels if levels == 1 else "%d upgrade levels" % levels)
	parent.add_child(limit)
	limit.draw.connect(draw_limit.bind(limit, levels, path_color))


func draw_limit(limit: Control, levels: int, color: Color) -> void:
	if levels == 0:
		limit.draw_string(HEADING, Vector2(0, 12), String.chr(0x221e), HORIZONTAL_ALIGNMENT_RIGHT, limit.size.x, 15, color)
		return
	for i in levels:
		var center := Vector2(limit.size.x - 5.0 - i * 9.0, 6.0)
		for radius in [3.5, 1.5]:
			var points := PackedVector2Array([center + Vector2(0, -radius), center + Vector2(radius, 0), center + Vector2(0, radius), center + Vector2(-radius, 0)])
			limit.draw_colored_polygon(points, color if radius > 2.0 else CARD)


func compact_card(upgrade: AbilityUpgrade, bounds: Rect2, exclusive: bool) -> Panel:
	var card := panel(content, bounds, path_color if exclusive else LINE)
	card.name = upgrade.id
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.tooltip_text = tooltip_for(upgrade)
	add_icon(card, tile_for(upgrade), Rect2(6, 5, 57, 37))
	var width := bounds.size.x - 71
	# Specializations have at most three diamonds. Shared cards keep the rank row separate from the heading.
	var title_width := width - maxf(16.0, upgrade.max_quantity * 9.0) - 3.0 if exclusive else width
	label(card, upgrade.name, Rect2(68, 4, title_width, 18), 14, IVORY, HEADING)
	var effect := label(card, UpgradeCard.effect_for(upgrade.id), Rect2(68, 22, width, 32 if exclusive else 17), 12, GOLD, MONO)
	if exclusive:
		effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		effect.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		effect.size = Vector2(width, 32)
	add_limit(card, upgrade.max_quantity, bounds.size.x - 6, 4 if exclusive else 36)
	return card


func tooltip_for(upgrade: AbilityUpgrade) -> String:
	var effect := UpgradeCard.effect_for(upgrade.id)
	var note := UpgradeCard.note_for(upgrade.id)
	return effect if note.is_empty() else effect + ". " + note
