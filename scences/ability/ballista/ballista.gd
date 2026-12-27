extends Node2D

const Stats = preload("res://scripts/combat_stats.gd")
const Targeting = preload("res://scripts/enemy_targeting.gd")
const Bolt = preload("res://scences/ability/ballista/bolt.gd")
const PIVOT = Vector2(0,-9)
const INK = Color("392739")
const BRASS = Color("f6bd55")

var preview := false
var valid := false
var attack_range := Stats.value("ballista_range")
var interval := Stats.value("ballista_rate")
var damage := int(Stats.value("ballista_damage"))
var hit_limit := 1
var reload := 0.0
var heading := -PI/4
var scan_delay := 0.0
var drawn_heading := INF
var drawn_kick := -1.0
var drawn_loaded := false
var drawn_valid := false

func _ready():
	if preview:
		set_physics_process(false)
	else:
		add_to_group("ballistas")


func configure(upgrades: Dictionary):
	damage = int(Stats.value("ballista_damage", Stats.rank(upgrades, "ballista_damage")))
	attack_range = Stats.value("ballista_range", Stats.rank(upgrades, "ballista_range"))
	interval = Stats.value("ballista_rate", Stats.rank(upgrades, "ballista_rate"))
	hit_limit = Stats.BALLISTA_PIERCE_TARGETS if Stats.rank(upgrades, "ballista_pierce") > 0 else 1
	reload = minf(reload, interval)


func _physics_process(delta):
	reload -= delta
	scan_delay -= delta
	if scan_delay <= 0:
		scan_delay = 0.08
		track_enemy()
	# Reload itself ticks every frame. Only the drawn recoil, loaded pose,
	# heading, and preview validity should request another redraw.
	var kick := _kick()
	var loaded := reload < 0.5
	if heading != drawn_heading or kick != drawn_kick or loaded != drawn_loaded or valid != drawn_valid:
		drawn_heading = heading
		drawn_kick = kick
		drawn_loaded = loaded
		drawn_valid = valid
		queue_redraw()


func track_enemy():
	var origin = global_position + PIVOT
	var target := Targeting.visible(self, global_position, attack_range, origin, true)
	if not target:
		return
	var offset = target.body_shape.global_position - origin
	heading = (offset + target.velocity * (offset.length() / Bolt.SPEED)).angle()
	if reload > 0:
		return
	var bolt = Bolt.new()
	bolt.damage = damage
	bolt.hit_limit = hit_limit
	bolt.remaining = attack_range + 20.0
	get_tree().get_first_node_in_group("foreground_layer").add_child(bolt)
	bolt.global_position = origin
	bolt.rotation = heading
	reload = interval


func _kick() -> float:
	return maxf(0.0, (reload - interval + 0.18) * 22.0)


func _draw():
	if preview:
		var tint = Color("78ff9c") if valid else Color("ff4646")
		draw_circle(Vector2.ZERO, attack_range, Color(tint,0.13))
		draw_arc(Vector2.ZERO, attack_range, 0, TAU, 100, tint, 1.5)
		draw_circle(Vector2.ZERO, 16, Color(tint,0.7), false, 2)
	draw_circle(Vector2(1,-1), 11, Color("4b283761"))
	for side in [-1,1]:
		var foot = Vector2(side*10,3)
		draw_line(PIVOT,foot,INK,6)
		draw_line(PIVOT,foot,Color("b66537"),3)
		draw_rect(Rect2(foot.x-2,foot.y-2,4,3),BRASS)
	draw_circle(PIVOT,8,INK)
	draw_circle(PIVOT,6,Color("aa5936"))
	draw_circle(PIVOT,4,BRASS)
	var kick = _kick()
	draw_set_transform(PIVOT - Vector2.RIGHT.rotated(heading)*kick, heading)
	draw_rect(Rect2(-12,-4,25,8),INK)
	draw_rect(Rect2(-11,-2,22,4),Color("db8540"))
	for side in [-1,1]:
		var arm = PackedVector2Array([Vector2(8,0), Vector2(5,side*10),Vector2(-2,side*15)])
		draw_polyline(arm,INK,6)
		draw_polyline(arm,BRASS,2)
		draw_line(arm[2],Vector2(-9 if reload < 0.5 else 3,0),INK,1)
		draw_rect(Rect2(-4,side*15-2,4,4),Color("83dbcb"))
	if reload < 0.5:
		draw_rect(Rect2(-9,-1,22,2),Color("fff2c4"))
		draw_colored_polygon(PackedVector2Array([Vector2(11,-3),Vector2(17,0),Vector2(11,3)]),INK)
	draw_set_transform(Vector2.ZERO)
