extends Node2D

const INK = Color("302035")
const GOLD = Color("ffca6a")
const COPPER = Color("a65734")
const IVORY = Color("fff3ce")
const TEAL = Color("31c5af")
const RED = Color("eb5050")
const FONT = preload("res://resources/theme/Rockboxcond12.ttf")


func box(x, y, w, h, color):
	draw_rect(Rect2(x, y, w, h), Color(color))


func bevel(x, y, w, h, color, radius = 5):
	box(x, y + radius, w, h - radius * 2, color)
	for i in radius:
		var inset = radius - i
		box(x + inset, y + i, w - 2 * inset, 1, color)
		box(x + inset, y + h - i - 1, w - 2 * inset, 1, color)


func plate(x, y, w, h, light = false):
	bevel(x, y + 2, w, h, Color("3720349a"), 6)
	bevel(x, y, w, h, INK, 6)
	bevel(x + 2, y + 2, w - 4, h - 4, Color("a65734"), 5)
	bevel(x + 2, y + 2, w - 4, h - 6, GOLD, 5)
	bevel(x + 4, y + 4, w - 8, h - 8, Color("733b30") if light else Color("593344"), 4)
	bevel(x + 5, y + 5, w - 10, h - 10, Color("ffe3a3") if light else INK, 3)


func diamond(x, y, radius, color):
	for j in range(-radius, radius + 1):
		var half = radius - absi(j)
		box(x - half, y + j, half * 2 + 1, 1, color)


func jewel(x, y, radius):
	diamond(x, y, radius, INK)
	diamond(x, y, radius - 2, GOLD)
	diamond(x, y, radius - 4, Color("1f615e"))
	diamond(x, y - 1, radius - 5, TEAL)
	box(x - 1, y - 2, 2, 2, IVORY)


func bar(x, y, width, height, ratio):
	var filled = roundi(width * clampf(ratio, 0, 1))
	bevel(x - 2, y - 2, width + 4, height + 4, INK, 2)
	box(x, y, width, height, Color("604052"))
	box(x, y, width, 2, Color("462a3c"))
	if filled == 0:
		return
	box(x, y, filled, height, Color("15666d"))
	box(x, y, filled, height - 2, TEAL)
	box(x, y, filled, 2, Color("8ef6ce"))
	var edge = mini(filled, 2)
	box(x + filled - edge, y, edge, height - 1, IVORY)


func centered_text(value, x, y, font_size, color, outline = 0):
	var pos = Vector2(x - 150, y)
	if outline:
		draw_string_outline(FONT, pos, value, HORIZONTAL_ALIGNMENT_CENTER, 300, font_size, outline, INK)
	draw_string(FONT, pos, value, HORIZONTAL_ALIGNMENT_CENTER, 300, font_size, Color(color))
