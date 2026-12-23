extends "res://scences/game_object/basic_enemy/basic_enemy.gd"

var is_moving := false


func _physics_process(delta: float) -> void:
	if is_moving:
		velocity_component.accelerate_to_player(delta)
	else:
		velocity_component.decelerate(delta)
	velocity_component.move(self)
	face_movement(-1.0)


func set_is_moving(moving: bool) -> void:
	is_moving = moving
