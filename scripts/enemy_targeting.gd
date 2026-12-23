extends RefCounted
## Shared single-pass target selection. Direct sword attacks prefer first ties;
## line-of-sight weapons retain the last equally near target.

enum Aim { DIRECT, VISIBLE_CENTER, VISIBLE_BODY }

const Stats = preload("res://scripts/combat_stats.gd")


static func nearest(context: Node2D, center: Vector2, reach: float, prefer_elites := false) -> EnemyBody:
	return select(context, center, reach, Aim.DIRECT, center, [], prefer_elites)


static func visible(context: Node2D, center: Vector2, reach: float, ray_origin: Vector2,
		body_aim := false, excluded: Array[int] = []) -> EnemyBody:
	var aim := Aim.VISIBLE_BODY if body_aim else Aim.VISIBLE_CENTER
	return select(context, center, reach, aim, ray_origin, excluded, false)


static func select(context: Node2D, center: Vector2, reach: float, aim: Aim,
		ray_origin: Vector2, excluded: Array[int], prefer_elites: bool) -> EnemyBody:
	var best: EnemyBody
	var range_squared := reach * reach
	var best_distance := range_squared
	var best_priority := 0.0
	var direct := aim == Aim.DIRECT
	var space: PhysicsDirectSpaceState2D
	var ray: PhysicsRayQueryParameters2D
	if not direct:
		space = context.get_world_2d().direct_space_state
		ray = PhysicsRayQueryParameters2D.create(ray_origin, ray_origin, 1)

	for enemy: EnemyBody in context.get_tree().get_nodes_in_group("enemy"):
		var distance := center.distance_squared_to(enemy.global_position)
		if distance > range_squared or (direct and distance == range_squared):
			continue
		if not enemy.is_alive() or enemy.get_instance_id() in excluded:
			continue
		var priority := 0.0
		if prefer_elites and enemy.health_component.max_health >= Stats.SWORD_DUELIST_MIN_HEALTH:
			priority = enemy.health_component.max_health
		if priority < best_priority:
			continue
		if priority == best_priority and (distance > best_distance or (direct and distance == best_distance)):
			continue
		if not direct:
			ray.to = enemy.body_shape.global_position if aim == Aim.VISIBLE_BODY else enemy.global_position
			if not space.intersect_ray(ray).is_empty():
				continue
		best = enemy
		best_distance = distance
		best_priority = priority
	return best
