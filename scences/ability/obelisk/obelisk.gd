extends Node2D
## A stationary control field. It affects movement only, never health.
const Stats = preload("res://scripts/combat_stats.gd")
const SPRITE = preload("res://scences/ability/obelisk/obelisk.png")
const SCAN_INTERVAL := 0.12
const SLOW_DURATION := 0.18
var preview := false
var valid := false
var radius := Stats.value("obelisk_radius")
var speed_multiplier := Stats.OBELISK_SLOW
var scan_remaining := 0.0
var elapsed := 0.0
var field: Node2D

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	field = Node2D.new()
	field.z_index = 0
	field.draw.connect(draw_field)
	add_child(field)
	field.show_behind_parent = true
	set_physics_process(not preview)
	if not preview:
		add_to_group("obelisks")

func configure(upgrades: Dictionary) -> void:
	radius = Stats.value("obelisk_radius", Stats.rank(upgrades, "obelisk_radius"))
	speed_multiplier = Stats.OBELISK_DEEP_SLOW if Stats.rank(upgrades, "obelisk_deep") > 0 else Stats.OBELISK_SLOW
	queue_redraw()
	if is_instance_valid(field):
		field.queue_redraw()

func _physics_process(delta: float) -> void:
	elapsed += delta
	scan_remaining -= delta
	if scan_remaining <= 0.0:
		scan_remaining = SCAN_INTERVAL
		slow_enemies()
	field.queue_redraw()

func _process(_delta: float) -> void:
	if preview:
		field.queue_redraw()

func slow_enemies() -> void:
	var radius_squared := radius * radius
	var space := get_world_2d().direct_space_state
	var ray := PhysicsRayQueryParameters2D.create(global_position, global_position, 1)
	for enemy: EnemyBody in get_tree().get_nodes_in_group("enemy"):
		if not enemy.is_alive() or enemy.global_position.distance_squared_to(global_position) > radius_squared:
			continue
		# Walls and tomb pillars break the effect; it cannot control adjoining rooms.
		ray.to = enemy.global_position
		if space.intersect_ray(ray).is_empty():
			enemy.velocity_component.apply_slow(speed_multiplier, SLOW_DURATION, "obelisk")

func draw_field() -> void:
	var color := Color("a681b9")
	if preview:
		color = Color("78ff9c") if valid else Color("ff4646")
		field.draw_circle(Vector2.ZERO, radius, Color(color, 0.13))
		field.draw_arc(Vector2.ZERO, radius, 0, TAU, 64, color, 1.5)
		return
	field.draw_circle(Vector2.ZERO, radius, Color("805d9b35"))
	for i in 16:
		var a := i * TAU / 16.0 + elapsed * 0.13
		field.draw_arc(Vector2.ZERO, radius - 1, a, a + 0.20, 5, Color(color, 0.92), 1.8)
	for i in 3:
		var r := radius * (0.28 + i * 0.24)
		var a := elapsed * (0.65 - i * 0.16) + i * 2.1
		field.draw_arc(Vector2.ZERO, r, a, a + 2.3, 16, Color("f9dca399"), 1.6)
	for i in 12:
		var r := radius * (0.35 + 0.05 * (i % 8))
		var a := i * 2.399 + elapsed * (0.6 + 0.035 * i)
		var p := Vector2.from_angle(a) * r
		field.draw_rect(Rect2(p.round(), Vector2(2, 1)), Color("fff3ce85"))

func _draw() -> void:
	draw_texture(SPRITE, Vector2(-18, -36))
