extends "res://scences/game_object/basic_enemy/basic_enemy.gd"
## A slow, massive guardian. Its ground slam always announces its full radius.

enum State {CHASE, WINDUP, RECOVERY}
const TRIGGER_RANGE := 122.0
const SLAM_RADIUS := 104.0
const WINDUP_TIME := 1.4
const WAVE_TIME := 0.42
const RECOVERY_TIME := 1.65
const SLAM_DAMAGE := 2
const WINDUP_SPEED := 0.65
const RECOVERY_SPEED := 0.45

var state := State.CHASE
var phase_time := 0.0
var wave_radius := 0.0
var wave_origin := Vector2.ZERO
var wave_hit := false
var gait := 0.0
var telegraph_drawn := false
@onready var sprite: Sprite2D = $Visuals/Sprite2D
@onready var core: Node2D = $CoreGlow


func _ready():
	super._ready()
	$AnimationPlayer.stop()
	core.draw.connect(draw_core)


func _physics_process(delta: float):
	if not is_alive():
		return
	var player = velocity_component.get_player() as CharacterBody2D
	if player == null:
		return
	phase_time += delta
	match state:
		State.CHASE:
			advance_toward_player(player, delta, 1.0)
			if global_position.distance_squared_to(player.global_position) <= TRIGGER_RANGE * TRIGGER_RANGE:
				begin_windup()
		State.WINDUP:
			advance_toward_player(player, delta, WINDUP_SPEED)
			if phase_time >= WINDUP_TIME:
				begin_slam()
		State.RECOVERY:
			advance_toward_player(player, delta, RECOVERY_SPEED)
			advance_wave(player)
			if phase_time >= RECOVERY_TIME:
				state = State.CHASE
				phase_time = 0.0
	var telegraph := state != State.CHASE
	if telegraph or telegraph_drawn:
		queue_redraw()
		core.queue_redraw()
	telegraph_drawn = telegraph


func advance_toward_player(player: CharacterBody2D, delta: float, speed_scale: float):
	var direction = velocity_component.chase_direction(player, delta, true)
	velocity_component.accelerate_in_direction(direction * speed_scale, delta)
	velocity_component.move(self)
	gait += delta * speed_scale
	sprite.position.y = -roundf(absf(sin(gait * TAU * 2)))


func begin_windup():
	state = State.WINDUP
	phase_time = 0.0


func begin_slam():
	state = State.RECOVERY
	phase_time = 0.0
	wave_radius = 0.0
	wave_origin = global_position
	wave_hit = false
	$SlamAudio.play()


func advance_wave(player: CharacterBody2D):
	var previous_radius := wave_radius
	wave_radius = SLAM_RADIUS * clampf(phase_time / WAVE_TIME, 0.0, 1.0)
	if wave_hit or previous_radius >= SLAM_RADIUS:
		return
	var distance = wave_origin.distance_to(player.global_position)
	# One hit per expanding front; stepping behind a passed wave is safe.
	if distance <= wave_radius and distance >= maxf(0.0, previous_radius - 8.0):
		wave_hit = true
		player.take_damage(SLAM_DAMAGE)


func draw_core():
	if state != State.WINDUP:
		return
	var progress = clampf(phase_time / WINDUP_TIME, 0.0, 1.0)
	var pulse = 0.5 + 0.5 * sin(phase_time * 18.0)
	core.draw_circle(Vector2.ZERO, 11 + pulse * 3, Color(0.2, 0.95, 0.78, 0.12 + progress * 0.18))
	core.draw_circle(Vector2.ZERO, 4 + pulse * 2, Color(0.8, 1.0, 0.93, 0.35 + progress * 0.4))


func _draw():
	if state == State.WINDUP:
		var progress = clampf(phase_time / WINDUP_TIME, 0.0, 1.0)
		draw_circle(Vector2.ZERO, SLAM_RADIUS, Color(0.75, 0.13, 0.20, 0.18 + progress * 0.12))
		draw_arc(Vector2.ZERO, SLAM_RADIUS, 0, TAU, 96, Color("702f3a"), 6)
		draw_arc(Vector2.ZERO, SLAM_RADIUS, 0, TAU, 96, Color("ffb45e"), 3)
		draw_arc(Vector2.ZERO, SLAM_RADIUS - 5, -PI / 2, -PI / 2 + TAU * progress, 96, Color("ffefba"), 3)
	elif state == State.RECOVERY and phase_time < WAVE_TIME:
		var fade = 1.0 - phase_time / WAVE_TIME
		var center = to_local(wave_origin)
		draw_arc(center, maxf(2, wave_radius), 0, TAU, 96, Color(0.25, 0.1, 0.16, fade), 9)
		draw_arc(center, maxf(2, wave_radius), 0, TAU, 96, Color(1, 0.8, 0.42, fade), 5)
		draw_arc(center, maxf(2, wave_radius), 0, TAU, 96, Color(1, 1, 0.85, fade), 1.5)
