extends CharacterBody2D

const Stats = preload("res://scripts/combat_stats.gd")

@onready var damage_interval_timer = $DamageIntervalTimer
@onready var health_component = $HealthComponent
@onready var abilities = $Abilities
@onready var animation_player = $AnimationPlayer
@onready var visuals = $Visuals
@onready var velocity_component = $VelocityComponent


var touch_movement := Vector2.ZERO
var touching_enemies: Array[Node2D] = []


func _ready() -> void:
	velocity_component.max_speed = int(Stats.value("player_speed"))
	$CollisionArea2D.body_entered.connect(on_body_entered)
	$CollisionArea2D.body_exited.connect(on_body_exited)
	damage_interval_timer.timeout.connect(on_damage_interval_timer_timeout)
	health_component.health_changed.connect(on_health_changed)
	GameEvents.ability_upgrade_added.connect(on_ability_upgrade_added)

func _physics_process(delta: float) -> void:
	velocity_component.accelerate_in_direction(get_movement_vector().normalized(), delta)
	velocity_component.move(self)

	# Animate actual movement, not just held keys. Keep the last facing at rest.
	if velocity.length_squared() > 4.0:
		animation_player.play("walk")
	elif animation_player.current_animation == "walk":
		animation_player.play("RESET")
	if absf(velocity.x) > 2.0:
		visuals.scale.x = signf(velocity.x)

func get_movement_vector() -> Vector2:
	if touch_movement != Vector2.ZERO:
		return touch_movement
	return Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_up", "move_down"))

func check_deal_damage():
	touching_enemies = touching_enemies.filter(func(enemy): return is_instance_valid(enemy) and enemy is EnemyBody and enemy.is_alive())
	if touching_enemies.is_empty() or not damage_interval_timer.is_stopped():
		return
	# Share the cooldown across the crowd and apply only the strongest hit.
	var damage := 0
	for enemy in touching_enemies:
		# The first lethal hit can leave a mummy pending collapse until deferred processing.
		if enemy.health_component.current_health > 0.0:
			damage = maxi(damage, enemy.contact_damage)
	if damage > 0:
		take_damage(damage)


func take_damage(damage: int) -> bool:
	if not damage_interval_timer.is_stopped() or health_component.current_health <= 0:
		return false
	health_component.damage(damage)
	damage_interval_timer.start()
	return true
	
func on_body_entered(other_body: Node2D):
	touching_enemies.append(other_body)
	check_deal_damage()

func on_body_exited(other_body: Node2D):
	touching_enemies.erase(other_body)

func on_damage_interval_timer_timeout():
	check_deal_damage()

func on_health_changed():
	GameEvents.emit_player_damaged()
	$HitRandomStreamPlayer.play_random()
	
func on_ability_upgrade_added(ability_upgrade: AbilityUpgrade, current_upgrades: Dictionary):
	if  ability_upgrade is Ability:
		var ability = ability_upgrade as Ability
		abilities.add_child(ability.ability_controller_scene.instantiate())
	elif ability_upgrade.id == "player_speed":
		velocity_component.max_speed = int(Stats.value(ability_upgrade.id, Stats.rank(current_upgrades, ability_upgrade.id)))
