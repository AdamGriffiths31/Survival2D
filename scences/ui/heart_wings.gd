extends "res://scences/ui/relic_hud.gd"

const HEART = [" kk kk ", "krrkrrk", "kwrrrrk", "krrrrok", " krook ", "  kok  ", "   k   "]
const COLORS = {"k": INK, "w": IVORY, "r": RED, "o": Color("af3346")}
const FLASH_DURATION = 0.24

var health: HealthComponent
var filled := 0
var previous := 0
var flash := 0.0
var pulse := 0.0


func _ready():
	var player = get_tree().get_first_node_in_group("player")
	if not player.is_node_ready():
		await player.ready
	health = player.health_component
	filled = ceili(health.current_health)
	health.health_changed.connect(update_hearts)
	get_viewport().size_changed.connect(queue_redraw)
	queue_redraw()


func update_hearts():
	previous = filled
	filled = ceili(health.current_health)
	flash = FLASH_DURATION if previous > filled and filled > 0 else 0.0
	pulse = 0.0
	queue_redraw()


func _process(delta):
	var critical = filled > 0 and filled < 3
	if flash > 0 or critical:
		flash = maxf(0, flash - delta)
		if critical:
			pulse += delta
		queue_redraw()


func _draw():
	var center = floori(get_viewport_rect().size.x / 2)
	bevel(center - 136, 15, 272, 23, INK, 6)
	bevel(center - 134, 17, 268, 19, GOLD, 5)
	bevel(center - 132, 19, 264, 15, Color("572e39"), 4)
	for side in [-1, 1]:
		jewel(center + side * 138, 26, 7)
	for i in 10:
		var x = center + (-123 if i < 5 else 59) + (i % 5) * 16
		var lost = i >= filled and i < previous and flash > 0
		var beat = 0.15 * pow(maxf(0, sin(pulse * 9)), 3) if i < filled else 0.0
		draw_set_transform(Vector2(x, 26), 0, Vector2.ONE * (1.0 + beat))
		for row in HEART.size():
			for col in HEART[row].length():
				var pixel = HEART[row][col]
				if pixel == " ":
					continue
				var color: Color = COLORS[pixel]
				if i >= filled and pixel != "k":
					color = Color("96656a")
					if lost:
						color = color.lerp(IVORY, flash / FLASH_DURATION)
				box(col * 2 - 7, row * 2 - 7, 2, 2, color)
