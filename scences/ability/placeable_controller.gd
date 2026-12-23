extends Node2D
## Shared preview, placement validation, controls and redeployment for deployables.
const TouchMode = preload("res://scripts/touch_mode.gd")
const FOOTPRINT := 13.0
var touch_mode := TouchMode.enabled()
var deployed
var preview
var upgrades := {}
var aiming := false
var redeploy_remaining := 0.0
var footprint := CircleShape2D.new()
@onready var player = get_tree().get_first_node_in_group("player")
@onready var status: Label = $HUD/Status

func weapon_name() -> String:
	return ""

func shortcut() -> Key:
	return KEY_NONE

func upgrade_prefix() -> String:
	return ""

func create_device() -> Node2D:
	return null

func has_mobile_mount() -> bool:
	return false

func redeploy_interval() -> float:
	return 0.0

func _ready() -> void:
	add_to_group("placeable_controllers")
	GameEvents.ability_upgrade_added.connect(on_upgrade)
	footprint.radius = FOOTPRINT
	status.visible = not touch_mode
	preview = create_device()
	preview.preview = true
	preview.modulate.a = 0.78
	preview.visible = false
	preview.z_index = 3
	add_child(preview)

func on_upgrade(upgrade: AbilityUpgrade, current: Dictionary) -> void:
	if not upgrade.id.begins_with(upgrade_prefix()):
		return
	upgrades = current
	preview.configure(upgrades)
	if is_instance_valid(deployed):
		deployed.configure(upgrades)

func can_redeploy() -> bool:
	return is_instance_valid(deployed) and has_mobile_mount() and redeploy_remaining <= 0.0

func can_open() -> bool:
	return not is_instance_valid(deployed) or can_redeploy()

func _process(delta: float) -> void:
	redeploy_remaining = maxf(0.0, redeploy_remaining - delta)
	if touch_mode:
		return
	var key_label := OS.get_keycode_string(shortcut())
	if aiming:
		preview.global_position = get_global_mouse_position()
		preview.valid = can_place(preview.global_position)
		preview.queue_redraw()
		status.text = (("Left click: Redeploy" if deployed else "Left click: Place") if preview.valid else "Blocked") + "    Right click: Cancel"
	elif can_open():
		status.text = "[%s]  %s %s" % [key_label, "Redeploy" if deployed else "Place", weapon_name()]
	elif has_mobile_mount():
		status.text = "%s redeploy: %ds" % [weapon_name(), ceili(redeploy_remaining)]
	else:
		status.text = ""

func _unhandled_input(event: InputEvent) -> void:
	if touch_mode:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == shortcut() and can_open():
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

func set_aiming(enabled: bool) -> void:
	if enabled:
		for controller in get_tree().get_nodes_in_group("placeable_controllers"):
			if controller != self and controller.aiming:
				controller.set_aiming(false)
	aiming = enabled
	preview.visible = enabled

func can_place(point: Vector2) -> bool:
	if not can_open():
		return false
	if player.global_position.distance_to(point) < FOOTPRINT + 6.0:
		return false
	for controller in get_tree().get_nodes_in_group("placeable_controllers"):
		if controller != self and is_instance_valid(controller.deployed) and controller.deployed.global_position.distance_to(point) < FOOTPRINT * 2.0:
			return false
	var space = get_world_2d().direct_space_state
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = footprint
	query.transform = Transform2D(0, point)
	query.collision_mask = 1 | 8
	if not space.intersect_shape(query, 1).is_empty():
		return false
	return space.intersect_ray(PhysicsRayQueryParameters2D.create(player.global_position, point, 1)).is_empty()

func place(point: Vector2) -> void:
	if not can_place(point):
		return
	if not is_instance_valid(deployed):
		deployed = create_device()
		deployed.configure(upgrades)
		# Position before entering the scene so the first field is at the correct location.
		var entities := get_tree().get_first_node_in_group("entities_layer") as Node2D
		deployed.position = entities.to_local(point)
		entities.add_child(deployed)
	deployed.global_position = point
	if has_mobile_mount():
		redeploy_remaining = redeploy_interval()
	set_aiming(false)
