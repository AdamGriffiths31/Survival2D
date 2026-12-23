extends CanvasLayer

@export var experience_manager: Node
@onready var hud = $Display

var level := 0
var current := 0
var target := 1
var fill := 0.0
var flash := 0.0
var shimmer := 0.0


func _ready():
	hud.draw.connect(draw_experience)
	get_viewport().size_changed.connect(hud.queue_redraw)
	experience_manager.experience_updated.connect(on_experience_updated)
	experience_manager.level_up.connect(on_level_up)
	on_experience_updated(experience_manager.current_experience, experience_manager.target_experience)


func on_experience_updated(amount: float, goal: float):
	current = int(amount)
	target = int(goal)
	if current == 0:
		fill = 0
	shimmer = 0.45
	hud.queue_redraw()


func on_level_up(new_level: int):
	level = new_level
	flash = 0.65


func _process(delta):
	var ratio = float(current) / target
	if fill == ratio and flash == 0 and shimmer == 0:
		return
	fill = move_toward(fill, ratio, delta * 2.5)
	flash = maxf(0, flash - delta)
	shimmer = maxf(0, shimmer - delta)
	hud.queue_redraw()


func draw_experience():
	var viewport = hud.get_viewport_rect().size
	var y = viewport.y - 18
	var width = viewport.x - 95
	hud.bevel(43, y - 8, width + 19, 17, hud.INK, 4)
	hud.bevel(45, y - 6, width + 15, 13, hud.GOLD, 3)
	hud.bar(68, y - 3, width, 7, fill)
	if shimmer > 0 and fill > 0:
		var length = roundi(width * fill)
		hud.box(68 + roundi(maxi(length - 6, 0) * (1 - shimmer / 0.45)), y - 3, mini(length, 6), 6, Color("ffffff66"))
	hud.jewel(viewport.x - 25, y, 10)
	hud.plate(12, y - 14, 54, 27, true)
	if flash > 0:
		hud.bevel(15, y - 11, 48, 21, Color(hud.GOLD, flash), 4)
	hud.draw_string(hud.FONT, Vector2(12, y + 5), "LV %d" % level, HORIZONTAL_ALIGNMENT_CENTER, 54, 16, hud.INK)
	var text = "%d / %d XP" % [current, target]
	var pos = Vector2(viewport.x - 157, y - 12)
	hud.draw_string_outline(hud.FONT, pos, text, HORIZONTAL_ALIGNMENT_RIGHT, 134, 16, 3, hud.INK)
	hud.draw_string(hud.FONT, pos, text, HORIZONTAL_ALIGNMENT_RIGHT, 134, 16, hud.IVORY)
