extends Node2D

const Stats = preload("res://scripts/combat_stats.gd")
const Targeting = preload("res://scripts/enemy_targeting.gd")
const Arc = preload("res://scences/ability/lightning/arc.gd")
const RANGE = 140.0
const CHAIN_RANGE = 60.0
const JUMP_DELAY = 0.05
const GLOW_DURATION = 0.4
const TIP = Vector2(11, -12)

@onready var player: Node2D = get_tree().get_first_node_in_group("player")
var damage := int(Stats.value("lightning_damage"))
var max_targets := int(Stats.value("lightning_chain"))
var interval := Stats.value("lightning_rate")
var static_field := false
var overcharge := false
var glow := 0.0
var cooldown := 0.0
var jump_timer := 0.0
var struck: Array[int] = []
var last_position: Vector2


func _ready():
	GameEvents.ability_upgrade_added.connect(on_upgrade)


func on_upgrade(upgrade: AbilityUpgrade, current: Dictionary):
	match upgrade.id:
		"lightning_damage":
			damage = int(Stats.value(upgrade.id, Stats.rank(current, upgrade.id)))
		"lightning_chain":
			max_targets = int(Stats.value(upgrade.id, Stats.rank(current, upgrade.id)))
		"lightning_rate":
			interval = Stats.value(upgrade.id, Stats.rank(current, upgrade.id))
			cooldown = minf(cooldown, interval)
		"lightning_static":
			static_field = true
		"lightning_overcharge":
			overcharge = true


func _physics_process(delta):
	cooldown -= delta
	if struck.is_empty():
		if cooldown > 0:
			return
	else:
		jump_timer -= delta
		if jump_timer > 0.00001:
			return

	var first = struck.is_empty()
	var source = player.global_position if first else last_position
	var target = nearest_enemy(source, RANGE if first else CHAIN_RANGE)
	if not target:
		if first:
			cooldown = 0.1
		struck.clear()
		return

	if first:
		cooldown = interval
	glow = 1.0
	queue_redraw()
	struck.append(target.get_instance_id())
	# Keep the impact position even if this hit kills the enemy.
	last_position = target.global_position
	var arc = Arc.new()
	arc.start = player.global_position + TIP if first else source + Vector2.UP * 6
	arc.end = last_position + Vector2.UP * 6
	arc.style = "static" if static_field else ("overcharge" if first and overcharge else "")
	get_tree().get_first_node_in_group("foreground_layer").add_child(arc)
	var hit_damage = roundi(damage * Stats.LIGHTNING_OVERCHARGE) if first and overcharge else damage
	target.hurtbox_component.apply_hit(hit_damage)
	if static_field:
		target.velocity_component.apply_slow(Stats.LIGHTNING_SLOW, Stats.LIGHTNING_SLOW_TIME)
	jump_timer = JUMP_DELAY
	if struck.size() >= max_targets:
		struck.clear()


func nearest_enemy(source: Vector2, radius: float) -> EnemyBody:
	return Targeting.visible(self, source, radius, source, false, struck)


func _process(delta):
	global_position = player.global_position
	if glow > 0:
		glow = maxf(0.0, glow - delta / GLOW_DURATION)
		queue_redraw()


func _draw():
	var base = Vector2(7, 2)
	draw_line(base, TIP, Color("32233f"), 4)
	draw_line(base, TIP, Color("ecac49"), 2)
	if glow > 0:
		for radius in range(12, 6, -1):
			draw_circle(TIP, radius, Color(0.18, 0.7, 1.0, glow * 0.09))
	draw_circle(TIP, 6, Color("569aff55").lerp(Color("67eaffbb"), glow))
	draw_circle(TIP, 4, Color("36285d").lerp(Color("399fff"), glow))
	draw_circle(TIP, 3, Color("43baff").lerp(Color("afffff"), glow))
	draw_circle(TIP, 1.5 + glow, Color.WHITE)
