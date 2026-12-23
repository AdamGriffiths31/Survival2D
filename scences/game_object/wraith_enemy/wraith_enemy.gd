extends "res://scences/game_object/basic_enemy/basic_enemy.gd"
## A rare pursuer that glides through the crowd, but not through terrain.

var drift_time := 0.0


func _ready():
	super._ready()
	$AnimationPlayer.stop()


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	drift_time += delta
	$Visuals/Sprite2D.position.y = -roundf(1.0 + sin(drift_time * TAU * 2.5))
