extends EnemyBody
## A mummy can reform once; hitting the vulnerable pile defeats it for good.

const STANDING = preload("res://scences/game_object/mummy_enemy/mummy.svg")
const PILE = preload("res://scences/game_object/mummy_enemy/bandage_pile.svg")
const REFORM_SECONDS := 2.5
var reforming := false
var reform_left := 0.0
var gait := 0.0
@onready var sprite: Sprite2D = $Visuals/Sprite2D
@onready var hurt_shape: CollisionShape2D = $HurtboxComponent/CollisionShape2D
@onready var mummy_health: MummyHealthComponent = $HealthComponent

func _ready() -> void:
	super._ready()
	mummy_health.collapsed.connect(begin_reform)
	$AnimationPlayer.stop()

func begin_reform() -> void:
	reforming = true
	reform_left = REFORM_SECONDS
	contact_damage = 0
	velocity = Vector2.ZERO
	velocity_component.velocity = Vector2.ZERO
	sprite.position = Vector2.ZERO
	sprite.texture = PILE
	sprite.offset = Vector2(0,-5)
	body_shape.position = Vector2(0,-3)
	hurt_shape.position = Vector2(0,-4)
	$DeathComponent/GPUParticles2D.texture = PILE
	queue_redraw()

func finish_reform() -> void:
	reforming = false
	contact_damage = 1
	sprite.texture = STANDING
	sprite.offset = Vector2(0,-13)
	body_shape.position = Vector2(0,-9)
	hurt_shape.position = Vector2(0,-12)
	$DeathComponent/GPUParticles2D.texture = STANDING
	velocity_component.invalidate_route()
	mummy_health.restore_after_reform()
	var player = velocity_component.get_player()
	if is_instance_valid(player):
		player.check_deal_damage()
	queue_redraw()

func is_alive() -> bool:
	# A first lethal hit is only a pending collapse, even before its deferred callback.
	# Clearance must not declare victory during that brief transition.
	return super.is_alive() or (not is_queued_for_deletion() and not health_component.death_emitted and not mummy_health.revival_spent)


func _physics_process(delta: float) -> void:
	if health_component.current_health <= 0.0:
		return
	if reforming:
		reform_left = maxf(0.0,reform_left-delta)
		queue_redraw()
		if reform_left == 0.0:
			finish_reform()
		return
	super._physics_process(delta)
	gait += delta
	sprite.position.y = -roundf(absf(sin(gait*TAU*2.0)))

func _draw() -> void:
	if not reforming:
		return
	var progress := 1.0 - reform_left / REFORM_SECONDS
	draw_arc(Vector2.ZERO,15.0,0.0,TAU,24,Color("49313b"),2.0)
	draw_arc(Vector2.ZERO,15.0,-PI/2.0,-PI/2.0+TAU*progress,24,Color("56d4b9"),2.0)
