extends Node2D

const TouchMode = preload("res://scripts/touch_mode.gd")
const Stats = preload("res://scripts/combat_stats.gd")
const Turret = preload("res://scences/ability/ballista/ballista.gd")

const FOOTPRINT = 13.0

var touch_mode := TouchMode.enabled()
var turret: Turret
var upgrades := {}
var aiming := false
var redeploy_remaining := 0.0
var footprint := CircleShape2D.new()
@onready var player = get_tree().get_first_node_in_group("player")
@onready var preview = Turret.new()
@onready var status: Label = $HUD/Status

func _ready():
	GameEvents.ability_upgrade_added.connect(on_upgrade)
	footprint.radius = FOOTPRINT
	status.visible = not touch_mode
	preview.preview = true
	preview.modulate.a = 0.78
	preview.visible = false
	preview.z_index = 3
	add_child(preview)


func on_upgrade(upgrade: AbilityUpgrade, current: Dictionary):
	if not upgrade.id.begins_with("ballista_"):
		return
	upgrades = current
	preview.configure(upgrades)
	if turret:
		turret.configure(upgrades)


func has_mobile_mount() -> bool:
	return Stats.rank(upgrades, "ballista_mobile") > 0


func can_redeploy() -> bool:
	return is_instance_valid(turret) and has_mobile_mount() and redeploy_remaining <= 0.0


func _process(delta):
	redeploy_remaining = maxf(0.0, redeploy_remaining - delta)
	if touch_mode:
		return
	if aiming:
		preview.global_position = get_global_mouse_position()
		preview.valid = can_place(preview.global_position)
		preview.queue_redraw()
		status.text = (("Left click: Redeploy" if turret else "Left click: Place") if preview.valid else "Blocked") + "    Right click: Cancel"
	else:
		if not turret:
			status.text = "[Q]  Place Ballista"
		elif can_redeploy():
			status.text = "[Q]  Redeploy Ballista"
		elif has_mobile_mount():
			status.text = "Ballista redeploy: %ds" % ceili(redeploy_remaining)
		else:
			status.text = ""


func _unhandled_input(event):
	if touch_mode:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_Q and (not turret or can_redeploy()):
			set_aiming(not aiming)
		elif aiming and event.keycode == KEY_ESCAPE:
			set_aiming(false)
		else:
			return
	elif aiming and event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			set_aiming(false)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			place(get_canvas_transform().affine_inverse() * event.position)
		else:
			return
	else:
		return
	get_viewport().set_input_as_handled()


func set_aiming(enabled: bool):
	aiming = enabled
	preview.visible = enabled


func can_place(point: Vector2) -> bool:
	if turret and not can_redeploy():
		return false
	if player.global_position.distance_to(point) < FOOTPRINT + 6:
		return false
	var space = get_world_2d().direct_space_state
	var query = PhysicsShapeQueryParameters2D.new()
	query.shape = footprint
	query.transform = Transform2D(0, point)
	query.collision_mask = 1 | 8 # Terrain and enemies
	if not space.intersect_shape(query, 1).is_empty():
		return false
	# A visible patch beyond the perimeter wall is outside the arena.
	return space.intersect_ray(PhysicsRayQueryParameters2D.create(player.global_position, point, 1)).is_empty()


func place(point: Vector2):
	if not can_place(point):
		return
	if not turret:
		turret = Turret.new()
		turret.configure(upgrades)
		get_tree().get_first_node_in_group("entities_layer").add_child(turret)
	turret.global_position = point
	if has_mobile_mount():
		redeploy_remaining = Stats.BALLISTA_REDEPLOY_TIME
	set_aiming(false)
