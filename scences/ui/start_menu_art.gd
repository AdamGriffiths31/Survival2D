extends "res://scences/ui/relic_hud.gd"

const VERSION_FONT = preload("res://resources/theme/fonts/DejaVuSansMono.ttf")

var settings_open := false
var levels_open := false
var music_percent := 100
var effects_percent := 100

func divider(cx, y, half):
	box(cx - half, y, half * 2, 1, Color("a65734"))
	diamond(cx, y, 5, GOLD)
	for side in [-1, 1]:
		diamond(cx + side * (half - 3), y, 2, GOLD)

func button_back(x, y, w, h, primary = false):
	bevel(x, y + 3, w, h, Color("160f24"), 5)
	bevel(x, y, w, h, GOLD if primary else Color("a96b4d"), 5)
	bevel(x + 2, y + 2, w - 4, h - 4, Color("bb6233") if primary else INK, 4)
	if primary:
		bevel(x + 2, y + 2, w - 4, h - 8, GOLD, 4)
		box(x + 7, y + 3, w - 14, 2, IVORY)
	else:
		box(x + 8, y + 3, w - 16, 1, Color("704554"))

func _draw():
	var viewport := get_viewport_rect().size
	box(0, -position.y, viewport.x, viewport.y, Color("24182755"))
	plate(15, 15, 259, 330)
	for yy in [31, 329]:
		for xx in [31, 257]:
			diamond(xx, yy, 6, GOLD)
			diamond(xx, yy, 3, TEAL)
	var tagline_center := 465.0 + (viewport.x - 640.0) / 2.0
	for i in 6:
		box(tagline_center - 165 + i * 61, 330, 42, 1, Color("ffca6a90"))
	centered_text("SURVIVE  ·  LEVEL UP  ·  ENDURE", tagline_center, 347, 15, IVORY, 3)
	var version := str(ProjectSettings.get_setting("application/config/version", ""))
	if not version.is_empty():
		var label := "v" + version
		var label_width := VERSION_FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_string(VERSION_FONT, Vector2(viewport.x - label_width - 12, viewport.y - position.y - 7), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("e9cdb6b5"))
	if levels_open:
		centered_text("CHOOSE ARENA", 144, 91, 30, GOLD, 3)
		divider(144, 110, 92)
		centered_text("WHERE WILL YOU FIGHT?", 144, 134, 15, IVORY)
		button_back(41, 151, 207, 45, true)
		centered_text("Open desert / 5 min", 144, 211, 15, IVORY)
		button_back(41, 222, 207, 45, true)
		centered_text("Burial chamber / 10 min", 144, 282, 15, IVORY)
		button_back(41, 296, 207, 29)
	elif settings_open:
		centered_text("SETTINGS", 144, 84, 41, GOLD, 4)
		divider(144, 101, 92)
		centered_text("MUSIC  %d%%" % music_percent, 144, 137, 22, IVORY)
		centered_text("SOUND FX  %d%%" % effects_percent, 144, 213, 22, IVORY)
		button_back(41, 279, 207, 35, true)
	else:
		centered_text("DESERT", 144, 72, 49, TEAL, 4)
		centered_text("SURVIVAL", 144, 124, 49, GOLD, 6)
		divider(144, 140, 92)
		centered_text("SURVIVE THE HORDE", 144, 164, 18, IVORY)
		button_back(41, 184, 207, 42, true)
		button_back(41, 231, 207, 29)
		button_back(41, 264, 207, 29)
		button_back(41, 297, 207, 29)
