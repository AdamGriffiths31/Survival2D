extends Node

signal time_expired

@onready var timer: Timer = $Timer

var spawning_finished := false
var overtime_elapsed := 0.0


func _ready():
	timer.timeout.connect(on_timeout)


func configure_duration(seconds: float) -> void:
	timer.start(seconds)


func _process(delta):
	if spawning_finished:
		overtime_elapsed += delta


func on_timeout():
	if spawning_finished:
		return
	spawning_finished = true
	time_expired.emit()


func get_time_elapsed() -> float:
	if spawning_finished:
		return timer.wait_time + overtime_elapsed
	return timer.wait_time - timer.time_left
