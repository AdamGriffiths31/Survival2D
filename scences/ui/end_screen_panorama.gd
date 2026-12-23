extends "res://scences/ui/relic_hud.gd"

## Pixel-art Sun Court panorama, shared by both run outcomes.
var victory := true
var crypt := false
var canyon := false
var stats := ["00:00", "0", "0"]

func star(x, y, color):
	box(x - 3, y, 7, 1, color)
	box(x, y - 3, 1, 7, color)
	diamond(x, y, 1, color)

func _draw():
	plate(76, 44, 488, 269)
	if crypt:
		draw_crypt_header()
	else:
		var sky = ["22666e", "468b87", "90b293", "ffd48b", "ffab58"] if victory else ["241f43", "453058", "774263", "bb5a55", "e07758"]
		for j in 5:
			box(82, 50 + j * 19, 476, 19, sky[j])
		for i in 38:
			var x = 89 + (i * 89) % 456
			var y = 56 + (i * 23) % 62
			if i % 7 == 0:
				star(x, y, IVORY)
			else:
				box(x, y, 2, 2, "ffe7a798")
		for j in range(-28, 29, 2):
			var half = roundi(sqrt(784 - j * j))
			if j > 8 and j % 6 == 0:
				continue
			box(320 - half, 94 + j, 2 * half, 2, "fff4af" if victory else "ff9971")
		for j in 238:
			var x = 82 + j * 2
			var height = roundi(25 + sin(j * 0.062) * 8 + cos(j * 0.112) * 4)
			box(x, 148 - height, 2, height, "bc7141" if victory else "88404b")
			height = roundi(12 + sin(j * 0.092 + 0.8) * 6 + cos(j * 0.05) * 3)
			box(x, 148 - height, 2, height, INK)
		for side in [-1, 1]:
			for k in 3:
				var x = 320 + side * (194 - k * 30)
				var height = [54, 38, 22][k if victory or side == 1 else 2 - k]
				box(x - 8, 139 - height, 16, height + 5, INK)
				box(x - 11, 140 - height, 22, 5, INK)
				box(x - 12, 136 - height, 24, 3, INK)
				box(x + side * 4, 148 - height, 2, height - 18, "72404a")

	centered_text("VICTORY" if victory else "DEFEAT", 320, 163, 44, GOLD if victory else "ff997a", 7)
	centered_text(result_subtitle(), 320, 186, 18, IVORY)
	for side in [-1, 1]:
		box(320 + side * 126 - 43, 180, 86, 1, COPPER)
		diamond(320 + side * 79, 180, 3, GOLD)

	for i in 3:
		var x = 320 + (i - 1) * 121
		centered_text(["TIME", "LEVEL", "XP"][i], x, 212, 16, GOLD)
		centered_text(stats[i], x, 241, 26, IVORY)
		if i < 2:
			box(x + 60, 202, 1, 39, "694456")
			diamond(x + 60, 221, 3, GOLD)

	# These backplates align with real SoundButtons in the scene.
	var y = 257
	var width = 169
	bevel(145, y + 3, width, 36, INK)
	bevel(145, y, width, 36, INK)
	bevel(147, y + 2, width - 4, 32, "bb6233", 4)
	bevel(147, y + 2, width - 4, 28, GOLD, 4)
	box(152, y + 3, width - 14, 2, IVORY)
	bevel(326, y + 3, width, 36, INK)
	bevel(326, y, width, 36, INK)
	bevel(328, y + 2, width - 4, 32, "9b6448", 4)
	bevel(330, y + 4, width - 8, 28, "452d40", 3)

func result_subtitle() -> String:
	if crypt:
		return "Royal Crypt secured." if victory else "Lost in the Royal Crypt."
	if canyon:
		return "Ember Canyon secured." if victory else "Lost in Ember Canyon."
	return "Sun Court stands." if victory else "Sun Court has fallen."


func draw_crypt_header():
	# Keep the doorway above the VICTORY/DEFEAT title row.
	box(82,50,476,72,"392a39")
	for y in range(50,122,18):
		for x in range(82,558,34):
			box(x,y,33,17,"986146" if victory else "69404a")
			box(x+1,y+1,31,2,"c88b56" if victory else "936052")
	for side in [-1,1]:
		for k in 2:
			var x = 320+side*(190-k*36)
			box(x-10,52,20,68,INK)
			box(x-8,54,16,64,"bd8251")
			box(x-5,62,10,42,"287879" if victory else "47525d")
			diamond(x,80,5,GOLD)
			box(x-13,54,26,7,GOLD)
			box(x-13,112,26,7,GOLD)
	plate(278,52,84,66)
	box(293,58,54,54,"1e1b2c")
	box(301,64,38,44,"b77940")
	box(305,68,30,36,GOLD)
	box(310,72,20,11,IVORY)
	for y in range(86,104,6):
		box(308,y,24,2,TEAL)
