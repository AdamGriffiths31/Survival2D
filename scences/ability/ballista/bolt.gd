extends Node2D

const Stats = preload("res://scripts/combat_stats.gd")
const SPEED = 390.0
var damage: int
var remaining: float
var hit_limit := 1
var struck: Array[RID] = []

func _physics_process(delta):
	var travel = minf(remaining, SPEED * delta)
	var end = global_position + Vector2.RIGHT.rotated(rotation) * travel
	# Sweep the full step so fast bolts cannot skip small enemies.
	var ray = PhysicsRayQueryParameters2D.create(global_position, end, 1 | 8)
	ray.hit_from_inside = true
	var space = get_world_2d().direct_space_state
	while struck.size() < hit_limit:
		ray.exclude = struck
		var hit = space.intersect_ray(ray)
		if hit.is_empty():
			break
		var enemy := hit.collider as EnemyBody
		if enemy == null or not enemy.is_in_group("enemy"):
			queue_free()
			return
		var dealt = damage if struck.is_empty() else roundi(damage * Stats.BALLISTA_PIERCE_DAMAGE)
		enemy.hurtbox_component.apply_hit(dealt)
		struck.append(hit.rid)
		if struck.size() == hit_limit:
			queue_free()
			return
	global_position = end
	remaining -= travel
	if remaining <= 0:
		queue_free()


func _draw():
	draw_line(Vector2(-30,0),Vector2.ZERO,Color("7fe4ff99") if hit_limit > 1 else Color("ffec9466"),3)
	draw_rect(Rect2(-14,-2,14,4),Color("442a35"))
	draw_rect(Rect2(-14,-1,13,2),Color("ffde75"))
	draw_colored_polygon(PackedVector2Array([Vector2(-4,-3),Vector2(2,0),Vector2(-4,3)]),Color("fffadd"))
