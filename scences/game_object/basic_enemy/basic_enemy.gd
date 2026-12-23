extends CharacterBody2D
class_name EnemyBody

@export var contact_damage: int = 1

@onready var visuals: Node2D = $Visuals
@onready var velocity_component: VelocityComponent = $VelocityComponent
@onready var health_component: HealthComponent = $HealthComponent
@onready var hurtbox_component: HurtboxComponent = $HurtboxComponent
@onready var body_shape: CollisionShape2D = $CollisionShape2D
@onready var hit_audio = $HitRandomAudioPlayerComponent


func _ready() -> void:
	hurtbox_component.hit.connect(on_hit)


func _physics_process(delta: float) -> void:
	velocity_component.accelerate_to_player(delta)
	velocity_component.move(self)
	face_movement()


func face_movement(facing_sign := 1.0) -> void:
	var move_sign := signf(velocity.x)
	if move_sign != 0.0:
		visuals.scale = Vector2(move_sign * facing_sign, 1)


func is_alive() -> bool:
	return not is_queued_for_deletion() and health_component.current_health > 0


func on_hit() -> void:
	hit_audio.play_random()
