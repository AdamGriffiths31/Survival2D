extends Node
class_name HealthComponent

signal died
signal health_changed

@export var max_health: float = 10
var current_health: float
var death_emitted := false


func _ready():
	current_health = max_health


func damage(damage_amount: float):
	if current_health <= 0 or damage_amount <= 0:
		return
	current_health = maxf(current_health - damage_amount, 0)
	health_changed.emit()
	# Defer only the lethal hit, so multiple hits in a physics frame cannot emit
	# several death signals or award the same XP drop more than once.
	if current_health == 0:
		check_death.call_deferred()


func get_health_percent() -> float:
	return clampf(current_health / max_health, 0, 1) if max_health > 0 else 0.0


func check_death():
	if current_health > 0 or death_emitted:
		return
	death_emitted = true
	died.emit()
	if is_instance_valid(owner):
		owner.queue_free()
