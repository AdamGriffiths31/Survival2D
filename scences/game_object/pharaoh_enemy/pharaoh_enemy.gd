extends EnemyBody
## Pharaoh's Revenant alternates fixed floor sigils with a royal cross.
## Both attacks are telegraphed before damage and stay anchored while he moves.

enum State {CHASE, WINDUP, RECOVERY}
enum Attack {SIGILS, CROSS}
const TRIGGER_RANGE := 220.0
const SIGIL_RADIUS := 29.0
const CROSS_RANGE := 164.0
const CROSS_HALF_WIDTH := 13.0
const WINDUP_TIME := 1.25
const WAVE_TIME := 0.36
const RECOVERY_TIME := 1.65
const ATTACK_DAMAGE := 2
const WINDUP_SPEED := 0.65
const RECOVERY_SPEED := 0.75

var state := State.CHASE
var attack := Attack.SIGILS
var phase_time := 0.0
var cast_count := 0
var cast_hit := false
var attack_origin := Vector2.ZERO
var attack_axis := Vector2.RIGHT
var sigils: Array[Vector2] = []
var gait := 0.0
var telegraph_drawn := false
@onready var sprite: Sprite2D = $Visuals/Sprite2D

func _ready() -> void:
	super._ready()
	$AnimationPlayer.stop()

func _physics_process(delta: float) -> void:
	if not is_alive():
		return
	var player := velocity_component.get_player() as CharacterBody2D
	if not is_instance_valid(player):
		return
	phase_time += delta
	var speed := 1.0
	match state:
		State.CHASE:
			if phase_time >= 0.7 and global_position.distance_squared_to(player.global_position) <= TRIGGER_RANGE*TRIGGER_RANGE:
				begin_cast(player)
		State.WINDUP:
			speed = WINDUP_SPEED
			if phase_time >= WINDUP_TIME:
				begin_attack()
		State.RECOVERY:
			speed = RECOVERY_SPEED
			resolve_attack(player)
			if phase_time >= RECOVERY_TIME:
				state = State.CHASE
				phase_time = 0.0
	var direction := velocity_component.chase_direction(player, delta, true)
	velocity_component.accelerate_in_direction(direction*speed,delta)
	velocity_component.move(self)
	face_movement()
	gait += delta*speed
	sprite.position.y = -roundf(absf(sin(gait*TAU*1.7)))
	var telegraph := state != State.CHASE and not (state == State.RECOVERY and phase_time > WAVE_TIME)
	if telegraph or telegraph_drawn:
		queue_redraw()
	telegraph_drawn = telegraph

func begin_cast(player: Node2D) -> void:
	state = State.WINDUP
	phase_time = 0.0
	attack = Attack.SIGILS if cast_count%2==0 else Attack.CROSS
	cast_count += 1
	cast_hit = false
	attack_origin = global_position
	attack_axis = global_position.direction_to(player.global_position)
	if attack_axis.is_zero_approx():
		attack_axis = Vector2.RIGHT
	var center := player.global_position
	var side := attack_axis.orthogonal()*58.0
	sigils.assign([center, center+side, center-side])

func begin_attack() -> void:
	state = State.RECOVERY
	phase_time = 0.0
	$CurseAudio.play()

func is_dangerous_at(point: Vector2) -> bool:
	if attack == Attack.SIGILS:
		for center in sigils:
			if point.distance_squared_to(center) <= SIGIL_RADIUS*SIGIL_RADIUS:
				return true
		return false
	var relative := point-attack_origin
	var along := absf(relative.dot(attack_axis))
	var across := absf(relative.dot(attack_axis.orthogonal()))
	return (along <= CROSS_RANGE and across <= CROSS_HALF_WIDTH) or (across <= CROSS_RANGE and along <= CROSS_HALF_WIDTH)

func resolve_attack(player: CharacterBody2D) -> void:
	if cast_hit or phase_time > WAVE_TIME:
		return
	if is_dangerous_at(player.global_position):
		cast_hit = true
		player.take_damage(ATTACK_DAMAGE)

func draw_strip(axis: Vector2, fill: Color, outline: Color) -> void:
	var origin := to_local(attack_origin)
	var side := axis.orthogonal()*CROSS_HALF_WIDTH
	var reach := axis*CROSS_RANGE
	var corners := PackedVector2Array([origin-reach-side,origin+reach-side,origin+reach+side,origin-reach+side])
	draw_colored_polygon(corners,fill)
	corners.append(corners[0])
	draw_polyline(corners,outline,2.0)

func _draw() -> void:
	if state == State.CHASE or (state == State.RECOVERY and phase_time > WAVE_TIME):
		return
	var progress := clampf(phase_time/WINDUP_TIME,0.0,1.0)
	var fill := Color(0.64,0.15,0.22,0.16+progress*0.18)
	var outline := Color("eda75f")
	if state == State.RECOVERY:
		var fade := 1.0-phase_time/WAVE_TIME
		fill = Color(0.9,0.56,0.18,0.40*fade)
		outline = Color(1.0,0.91,0.68,fade)
	if attack == Attack.SIGILS:
		for point in sigils:
			var center := to_local(point)
			draw_circle(center,SIGIL_RADIUS,fill)
			draw_arc(center,SIGIL_RADIUS,0.0,TAU,32,outline,3.0)
			draw_rect(Rect2(center-Vector2(3,9),Vector2(6,18)),outline)
			draw_rect(Rect2(center-Vector2(9,3),Vector2(18,6)),outline)
			if state == State.WINDUP:
				draw_arc(center,SIGIL_RADIUS-4.0,-PI/2.0,-PI/2.0+TAU*progress,32,Color("fff1b6"),2.0)
	else:
		draw_strip(attack_axis,fill,outline)
		draw_strip(attack_axis.orthogonal(),fill,outline)
