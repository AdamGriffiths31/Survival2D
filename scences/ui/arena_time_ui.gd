extends CanvasLayer

@export var arena_time_manager: Node
@onready var hud = $Display
var seconds := -1
var angle := 0.0
var urgency := 0.0


func _ready():
	hud.draw.connect(draw_timer)
	get_viewport().size_changed.connect(hud.queue_redraw)


func _process(_delta):
	if not arena_time_manager:
		return
	var elapsed = arena_time_manager.get_time_elapsed()
	var flip = fmod(elapsed, 30.0)
	var next_angle = PI * smoothstep(0.0, 0.5, flip) if not arena_time_manager.spawning_finished and elapsed >= 30 and flip < 0.5 else 0.0
	if seconds == int(elapsed) and angle == next_angle:
		return
	seconds = int(elapsed)
	angle = next_angle
	urgency = clampf(1.0 - arena_time_manager.timer.time_left / 60.0, 0, 1)
	hud.queue_redraw()


func draw_timer():
	var center = floori(hud.get_viewport_rect().size.x / 2)
	hud.plate(center - 46, 8, 92, 36)
	var text = "%02d:%02d" % [maxi(0, seconds) / 60, maxi(0, seconds) % 60]
	hud.draw_string(hud.FONT, Vector2(center - 22, 35), text, HORIZONTAL_ALIGNMENT_CENTER, 62, 24, hud.IVORY.lerp(hud.RED, urgency))
	hud.draw_set_transform(Vector2(center - 29, 26), angle)
	for side in [-1, 1]:
		hud.box(-6, side * 8 - 1, 13, 2, hud.GOLD)
		for j in 6:
			hud.box(-j, side * (1 + j), 1, 2, hud.GOLD)
			hud.box(j, side * (1 + j), 1, 2, hud.GOLD)
		hud.box(-2, side * 4, 5, 2, Color("ec9342"))
	hud.box(0, -3, 1, 8, Color("e9a14a"))
	hud.draw_set_transform(Vector2.ZERO)
