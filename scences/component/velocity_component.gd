extends Node
class_name VelocityComponent

@export var max_speed: int = 40
@export var acceleration: float = 5
@export_range(0.0, 1.0) var slow_resistance := 0.0
var velocity := Vector2.ZERO
var slow_remaining := 0.0
var speed_scale := 1.0
var slow_effects := {}
var player_target: Node2D
var navigation: ArenaNavigation
var navigation_checked := false
var route_refresh := 0.0
var route_waypoint := Vector2.ZERO
var route_direct := true
@onready var actor := owner as Node2D
@onready var body_shape := actor.get_node_or_null("CollisionShape2D") as CollisionShape2D if is_instance_valid(actor) else null


func _ready() -> void:
	set_physics_process(false)


func get_player() -> Node2D:
	if not is_instance_valid(player_target):
		player_target = get_tree().get_first_node_in_group("player") as Node2D
	return player_target


func _physics_process(delta: float):
	for source in slow_effects.keys():
		var effect: Vector2 = slow_effects[source]
		effect.y -= delta
		if effect.y <= 0:
			slow_effects.erase(source)
		else:
			slow_effects[source] = effect
	refresh_slow()
	if slow_effects.is_empty():
		set_physics_process(false)


func apply_slow(multiplier: float, duration: float, source := "default"):
	var effect: Vector2 = slow_effects.get(source, Vector2(1.0, 0.0))
	effect.x = minf(effect.x, lerpf(multiplier, 1.0, slow_resistance))
	effect.y = maxf(effect.y, duration)
	slow_effects[source] = effect
	refresh_slow()
	set_physics_process(true)


func refresh_slow() -> void:
	speed_scale = 1.0
	slow_remaining = 0.0
	for effect: Vector2 in slow_effects.values():
		speed_scale = minf(speed_scale, effect.x)
		slow_remaining = maxf(slow_remaining, effect.y)


func move(character_body: CharacterBody2D):
	# move_and_slide() applies the physics timestep itself.
	character_body.velocity = velocity
	character_body.move_and_slide()
	velocity = character_body.velocity


func accelerate_in_direction(direction: Vector2, delta: float):
	var desired_velocity = direction * max_speed * speed_scale
	velocity = velocity.lerp(desired_velocity, 1 - exp(-acceleration * delta))


func accelerate_to_player(delta: float):
	var player := get_player()
	if actor == null or player == null:
		return
	accelerate_in_direction(chase_direction(player, delta), delta)

func chase_direction(player: Node2D, delta: float, large := false) -> Vector2:
	if not navigation_checked:
		navigation = get_tree().get_first_node_in_group("arena_navigation") as ArenaNavigation
		navigation_checked = true
	var start := actor.global_position
	var target := player.global_position
	if not is_instance_valid(navigation):
		return start.direction_to(target)
	# Near the destination, use actual body clearance instead of the conservative grid margin.
	# Otherwise every pursuer can converge on a single projected grid cell beside a wall.
	var distance_squared := start.distance_squared_to(target)
	var close_contact := distance_squared < (24.0 if large else 32.0) ** 2 and navigation.segment_clear(start, target, 0.0)
	if close_contact or (distance_squared < 96.0 ** 2 and has_clear_approach(start, target)):
		route_refresh = 0.0 # Replan immediately if the player moves behind the obstacle.
		route_direct = true
		route_waypoint = target
		return start.direction_to(target)
	route_refresh -= delta
	if route_refresh <= 0.0 or (not route_direct and start.distance_squared_to(route_waypoint) < 16.0):
		# Grid clearance is around the physical collision centre, not the sprite's feet.
		var offset := body_shape.global_position - start if is_instance_valid(body_shape) else Vector2.ZERO
		var small := not large and is_instance_valid(body_shape) and body_shape.shape is CircleShape2D and (body_shape.shape as CircleShape2D).radius <= 6.0
		route_waypoint = navigation.chase_waypoint(start + offset, target + offset, large, small) - offset
		route_direct = route_waypoint.is_equal_approx(target)
		route_refresh = 0.20 + float(actor.get_instance_id() % 7) * 0.015
	return start.direction_to(target if route_direct else route_waypoint)


func has_clear_approach(start: Vector2, target: Vector2) -> bool:
	if not is_instance_valid(body_shape) or not body_shape.shape is CircleShape2D:
		return false
	var radius := (body_shape.shape as CircleShape2D).radius
	var offset := body_shape.global_position - start
	# The larger enemy body need only reach contact range, not the player's exact centre.
	var contact := target.move_toward(start, 20.0 if radius >= 16.0 else 8.0)
	return navigation.segment_clear(start + offset, contact + offset, radius)


func invalidate_route() -> void:
	route_refresh = 0.0


func decelerate(delta: float):
	accelerate_in_direction(Vector2.ZERO, delta)
