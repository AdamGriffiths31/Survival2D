extends Node2D

const DURATION = 0.48
var start: Vector2
var end: Vector2
var points := PackedVector2Array()
var age := 0.0
var style := ""


func _ready():
	var rng = RandomNumberGenerator.new()
	var normal = (end - start).normalized().orthogonal()
	var steps = maxi(2, ceili(start.distance_to(end) / 7.0))
	points.append(start)
	for i in range(1, steps):
		points.append(start.lerp(end, float(i) / steps) + normal * rng.randf_range(-5, 5))
	points.append(end)


func _process(delta):
	age += delta
	if age >= DURATION:
		queue_free()
		return
	modulate.a = 1.0 - pow(age / DURATION, 2)
	queue_redraw()


func _draw():
	var t = age / DURATION
	draw_polyline(points, Color("464aff44"), 9)
	draw_polyline(points, Color("2845c7"), 5)
	var accent = Color("7fffd4") if style == "static" else (Color("ffce6e") if style == "overcharge" else Color("43deff"))
	draw_polyline(points, accent, 4 if style == "overcharge" else 3)
	draw_polyline(points, Color.WHITE, 1.4)
	draw_circle(end, 12, Color("488aff55"))
	draw_circle(end, 3 + t * 10, accent, false, 1.5)
	for i in 7:
		var ray = Vector2.RIGHT.rotated(i * TAU / 7.0 + end.x)
		var tip = end + ray * (6 + t * (10 + i % 3 * 4))
		draw_line(tip - ray * 4, tip, Color("ebffff"), 1.5)
