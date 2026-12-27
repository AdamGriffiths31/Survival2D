extends CharacterBody2D
class_name EnemyBody

@export var contact_damage: int = 1
var enemy_id := ""

@onready var visuals: Node2D = $Visuals
@onready var velocity_component: VelocityComponent = $VelocityComponent
@onready var health_component: HealthComponent = $HealthComponent
@onready var hurtbox_component: HurtboxComponent = $HurtboxComponent
@onready var body_shape: CollisionShape2D = $CollisionShape2D
var death_burst_texture: Texture2D

const DEATH_EFFECT := preload("res://scences/component/death_component.tscn")


func _ready() -> void:
	hurtbox_component.hit.connect(on_hit)
	health_component.died.connect(on_died)
	death_burst_texture = $Visuals/Sprite2D.texture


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
	var pool := get_node_or_null("/root/SfxPool")
	if pool != null:
		pool.play_hit(global_position)


func on_died() -> void:
	var layer := get_tree().get_first_node_in_group("entities_layer")
	if layer == null:
		return
	var effect := DEATH_EFFECT.instantiate() as Node2D
	layer.add_child(effect)
	effect.burst(death_burst_texture, global_position)
