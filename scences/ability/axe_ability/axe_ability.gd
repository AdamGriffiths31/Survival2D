extends Node2D

const MAX_RADIUS = 100

@onready var hitbox_component: HitboxComponent = $HitboxComponent
@onready var player := get_tree().get_first_node_in_group("player") as Node2D

var base_rotation := Vector2.ZERO
var blade_scale := 1.0

func _ready():
	if base_rotation == Vector2.ZERO:
		base_rotation = Vector2.RIGHT.rotated(randf_range(0, TAU))
	$Sprite2D.scale = Vector2.ONE * blade_scale
	if not is_equal_approx(blade_scale, 1.0):
		var collision: CollisionShape2D = $HitboxComponent/CollisionShape2D
		var shape := collision.shape.duplicate() as CircleShape2D
		shape.radius *= blade_scale
		collision.shape = shape
	var tween = create_tween()
	tween.tween_method(tween_method,0.0,2.0,3)
	tween.tween_callback(queue_free)

func tween_method(rotations: float):
	var percent = rotations / 2
	var current_radius = percent * MAX_RADIUS
	var current_direction = base_rotation.rotated(rotations * TAU)
	
	if not is_instance_valid(player):
		return
	global_position = player.global_position + (current_direction * current_radius)
