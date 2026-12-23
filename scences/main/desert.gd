extends Node2D

# Cosmetic details use their own seed so spawn and upgrade rolls stay independent.
func _draw():
	var rng = RandomNumberGenerator.new()
	draw_sand_details(rng)
	rng.seed = 419
	for i in 780:
		var p = Vector2(rng.randi_range(-1090,1090), rng.randi_range(-700,700))
		var near_landmark = false
		for landmark in get_children():
			var extent = landmark.detail_margin()
			if Rect2(landmark.position - extent, extent * 2).has_point(p):
				near_landmark = true
				break
		if near_landmark:
			continue
		if i % 6 == 0:
			draw_rect(Rect2(p,Vector2(12,4)),Color("a9684b"))
			draw_rect(Rect2(p+Vector2(2,-3),Vector2(7,5)),Color("c68255"))
			draw_rect(Rect2(p+Vector2(2,-3),Vector2(5,2)),Color("ffda91"))
		else:
			for j in 3:
				var tip = p + Vector2(j*3,rng.randi_range(-4,0))
				draw_rect(Rect2(tip,Vector2(2,5)),Color("b87743"))
				draw_rect(Rect2(tip,Vector2(2,2)),Color("ffdc96"))


func draw_sand_details(rng: RandomNumberGenerator):
	rng.seed = 790
	# Jitter the patches so there are quiet gaps between them.
	for row in range(-5, 6):
		for col in range(-6, 7):
			var p = Vector2(col * 166 + rng.randi_range(-56, 56), row * 125 + rng.randi_range(-39, 39))
			if rng.randf() < 0.18 or p.length() < 104:
				continue
			var width = rng.randi_range(15, 30)
			var bend = rng.randf_range(-0.7, 0.7)
			for line in rng.randi_range(2, 4):
				var origin = p + Vector2(rng.randi_range(-12, 12), line * 7)
				var span = width - line * 3
				for x in range(-span, span):
					var t = float(x) / span
					var offset = Vector2(2 * x, roundf(5 * t * (t + bend)))
					var fade = 1 - absf(t)
					draw_rect(Rect2(origin + offset, Vector2(2, 5)), Color("ffdb91", fade * 0.32))
					draw_rect(Rect2(origin + offset, Vector2(2, 1)), Color("fff0b0", fade * 0.63))
			if rng.randf() < 0.65:
				draw_scrub(p + Vector2(width, 25), rng)


func draw_scrub(p: Vector2, rng: RandomNumberGenerator):
	for i in rng.randi_range(3, 7):
		var stone = p + Vector2(rng.randi_range(-23, 21), rng.randi_range(-8, 8))
		var w = rng.randi_range(3, 7)
		draw_rect(Rect2(stone, Vector2(w + 1, 2)), Color("c98959"))
		draw_rect(Rect2(stone - Vector2(0, 1), Vector2(w, 2)), Color("ffda95"))
		draw_rect(Rect2(stone + Vector2(1, -2), Vector2(w - 2, 1)), Color("ffebb4"))
	for i in 2:
		var base = p + Vector2(i * 10, i * 3)
		draw_rect(Rect2(base - Vector2(5, 0), Vector2(12, 2)), Color("ce8b52"))
		for blade in range(-2, 3):
			var height = rng.randi_range(4, 8) - absi(blade)
			for y in height:
				var tip = base + Vector2(blade * (1 + floori(y / 3.0)), -y)
				draw_rect(Rect2(tip, Vector2(2, 1)), Color("ffe597") if y >= height - 2 else Color("b49649"))
