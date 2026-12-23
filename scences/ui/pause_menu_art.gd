extends "res://scences/ui/relic_hud.gd"
## Branded pause overlay. The actual controls are sibling Buttons.

func _draw():
	var size := get_viewport_rect().size
	# Darken the encounter without obscuring the player or battlefield.
	for i in 14:
		var width := size.x * 0.70 / 14.0
		box(i * width, -position.y, ceilf(width), size.y, Color(0.09, 0.06, 0.14, 0.45 * (1 - i / 14.0)))
	plate(16, 45, 246, 270)
	for x in [30, 248]:
		for y in [60, 300]:
			jewel(x, y, 6)
	centered_text("DESERT", 139, 87, 25, TEAL, 3)
	centered_text("SURVIVAL", 139, 111, 27, GOLD, 4)
	box(48, 124, 182, 1, COPPER)
	for x in [48, 230]:
		diamond(x, 124, 3, GOLD)
	jewel(139, 124, 7)
	centered_text("PAUSED", 139, 171, 39, IVORY, 5)
	action_back(41, 187, true)
	action_back(41, 241, false)


func action_back(x: int, y: int, primary: bool):
	const WIDTH := 196
	bevel(x, y + 3, WIDTH, 42, Color("160f24"), 5)
	bevel(x, y, WIDTH, 42, GOLD if primary else Color("9e674d"), 5)
	bevel(x + 2, y + 2, WIDTH - 4, 38, Color("a65a35") if primary else Color("462d43"), 4)
	bevel(x + 3, y + 3, WIDTH - 6, 34, GOLD if primary else INK, 3)
	if primary:
		box(x + 8, y + 4, WIDTH - 16, 2, IVORY)
		draw_colored_polygon(PackedVector2Array([Vector2(x + 18, y + 12), Vector2(x + 18, y + 29), Vector2(x + 30, y + 20)]), INK)
	else:
		box(x + 15, y + 12, 13, 18, Color("ad775b"))
		box(x + 17, y + 14, 9, 15, INK)
		box(x + 22, y + 22, 2, 2, GOLD)
