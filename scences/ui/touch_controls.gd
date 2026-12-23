extends CanvasLayer
## Floating joystick and modal touch placement for deployable weapons.
const HUD = preload("res://scences/ui/relic_hud.gd")
const PlaceableController = preload("res://scences/ability/placeable_controller.gd")
const FrameBudget = preload("res://scripts/interface_frame_budget.gd")
const FONT = preload("res://resources/theme/fonts/DejaVuSans-Bold.ttf")
const RADIUS := 38.0
const DEADZONE := 8.0
var main: Node
var player: CharacterBody2D
var pause_menu: CanvasLayer
var upgrades: Node
var art: Node2D
var finger := -1
var origin := Vector2.ZERO
var displacement := Vector2.ZERO
var placement: PlaceableController
var selected_point := false
var previous_mouse_emulation := false
var previous_quit_on_back := true
var placement_budget := false
var ballista_label := ""
var ballista_enabled := false
var obelisk_label := ""
var obelisk_enabled := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	previous_mouse_emulation = Input.emulate_touch_from_mouse
	previous_quit_on_back = get_tree().quit_on_go_back
	get_tree().quit_on_go_back = false
	if not OS.has_feature("mobile"):
		Input.emulate_touch_from_mouse = true
	layer = 2
	main = get_parent()
	pause_menu = main.get_node("PauseMenu")
	upgrades = main.get_node("UpgradeManager")
	player = get_tree().get_first_node_in_group("player")
	art = HUD.new()
	add_child(art)
	art.draw.connect(draw_controls)
	get_viewport().size_changed.connect(on_viewport_resize)


func on_viewport_resize() -> void:
	# Touch coordinates belong to the previous viewport until a new press.
	clear_movement()
	art.queue_redraw()

func controller(node_name := "BallistaController") -> PlaceableController:
	return player.abilities.get_node_or_null(node_name) as PlaceableController if is_instance_valid(player) else null

func blocked() -> bool:
	return main.run_finished or pause_menu.open or upgrades.active_screen != null or upgrades.pending_levels > 0

func _process(_delta: float) -> void:
	if placement_budget and not is_instance_valid(placement):
		cancel_placement()
	if blocked() or (get_tree().paused and not is_instance_valid(placement)):
		if placement_budget:
			cancel_placement()
		clear_movement()
		art.visible = false
		return
	art.visible = true
	refresh_ballista_button()


func refresh_ballista_button() -> void:
	var ballista := button_state(controller())
	var obelisk := button_state(controller("ObeliskController"))
	if ballista.label != ballista_label or ballista.enabled != ballista_enabled or obelisk.label != obelisk_label or obelisk.enabled != obelisk_enabled:
		ballista_label = ballista.label
		ballista_enabled = ballista.enabled
		obelisk_label = obelisk.label
		obelisk_enabled = obelisk.enabled
		art.queue_redraw()

func button_state(weapon: PlaceableController) -> Dictionary:
	if not is_instance_valid(weapon):
		return {"label": "", "enabled": false}
	if weapon.can_open():
		return {"label": ("Move " if weapon.deployed else "") + weapon.weapon_name(), "enabled": true}
	return {"label": "%s %ds" % [weapon.weapon_name(), ceili(weapon.redeploy_remaining)] if weapon.has_mobile_mount() else "", "enabled": false}

func clear_movement() -> void:
	if finger != -1 and is_instance_valid(art):
		art.queue_redraw()
	finger = -1
	displacement = Vector2.ZERO
	if is_instance_valid(player):
		player.touch_movement = Vector2.ZERO

func _notification(what: int) -> void:
	if what not in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_GO_BACK_REQUEST]:
		return
	clear_movement()
	if not is_node_ready() or not is_instance_valid(main) or main != get_tree().current_scene or main.run_finished:
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		# Android Back acts like Escape, rather than terminating a live run.
		if placement_budget:
			cancel_placement()
		elif pause_menu.open:
			pause_menu.close_pause()
		else:
			pause_menu.open_pause()
		return
	# Transfer pause ownership before cancelling any placement preview.
	# Focus returning never resumes a run automatically.
	pause_menu.open_pause()
	cancel_placement()

func _exit_tree() -> void:
	clear_movement()
	Input.emulate_touch_from_mouse = previous_mouse_emulation
	get_tree().quit_on_go_back = previous_quit_on_back
	release_placement_budget()

func pause_bounds() -> Rect2:
	return Rect2(get_viewport().get_visible_rect().size.x - 56, 8, 48, 42)

func place_bounds() -> Rect2:
	var size := get_viewport().get_visible_rect().size
	return Rect2(size.x - 142, size.y - 94, 132, 48)

func obelisk_bounds() -> Rect2:
	var bounds := place_bounds()
	if not ballista_label.is_empty():
		bounds.position.y -= 54
	return bounds

func cancel_bounds() -> Rect2:
	return Rect2(10, get_viewport().get_visible_rect().size.y - 94, 112, 48)

func can_open_placement(node_name := "BallistaController") -> bool:
	var weapon := controller(node_name)
	return is_instance_valid(weapon) and weapon.can_open()

func begin_placement(node_name := "BallistaController") -> void:
	if blocked() or get_tree().paused or not can_open_placement(node_name):
		return
	clear_movement()
	placement = controller(node_name)
	selected_point = false
	placement.set_aiming(true)
	placement.preview.hide()
	get_tree().paused = true
	FrameBudget.acquire()
	placement_budget = true
	art.queue_redraw()

func release_placement_budget() -> void:
	if placement_budget:
		placement_budget = false
		FrameBudget.release()

func cancel_placement() -> void:
	if not placement_budget:
		return
	if is_instance_valid(placement):
		placement.set_aiming(false)
	placement = null
	selected_point = false
	release_placement_budget()
	art.queue_redraw()
	if not blocked():
		get_tree().paused = false

func update_placement(position: Vector2) -> void:
	var point := placement.get_canvas_transform().affine_inverse() * position
	placement.preview.global_position = point
	placement.preview.valid = placement.can_place(point)
	placement.preview.show()
	placement.preview.queue_redraw()
	selected_point = true
	art.queue_redraw()

func confirm_placement() -> void:
	if selected_point and placement.can_place(placement.preview.global_position):
		placement.place(placement.preview.global_position)
		cancel_placement()

func _input(event: InputEvent) -> void:
	if blocked() or (get_tree().paused and not is_instance_valid(placement)):
		return
	if event is InputEventScreenTouch:
		get_viewport().set_input_as_handled()
		if not event.pressed:
			if event.index == finger:
				clear_movement()
			return
		if event.canceled:
			return
		var pos: Vector2 = event.position
		refresh_ballista_button()
		if is_instance_valid(placement):
			if cancel_bounds().has_point(pos):
				cancel_placement()
			elif place_bounds().has_point(pos):
				confirm_placement()
			else:
				update_placement(pos)
			return
		if pause_bounds().has_point(pos):
			clear_movement()
			pause_menu.open_pause()
		elif not ballista_label.is_empty() and place_bounds().has_point(pos):
			begin_placement()
		elif not obelisk_label.is_empty() and obelisk_bounds().has_point(pos):
			begin_placement("ObeliskController")
		elif finger == -1:
			finger = event.index
			origin = pos
			displacement = Vector2.ZERO
			art.queue_redraw()
	elif event is InputEventScreenDrag:
		get_viewport().set_input_as_handled()
		if not is_instance_valid(placement) and event.index == finger:
			displacement = (event.position - origin).limit_length(RADIUS)
			player.touch_movement = displacement.normalized() if displacement.length() >= DEADZONE else Vector2.ZERO
			art.queue_redraw()

func draw_button(bounds: Rect2, label: String, enabled: bool = true) -> void:
	art.plate(bounds.position.x, bounds.position.y, bounds.size.x, bounds.size.y)
	var color := HUD.IVORY if enabled else Color("b09a9a")
	art.draw_string(FONT, Vector2(bounds.position.x, bounds.position.y + 30), label, HORIZONTAL_ALIGNMENT_CENTER, bounds.size.x, 13, color)

func draw_controls() -> void:
	if is_instance_valid(placement):
		draw_button(cancel_bounds(), "Cancel")
		draw_button(place_bounds(), "Confirm", selected_point and placement.preview.valid)
		return
	var pause := pause_bounds()
	art.plate(pause.position.x, pause.position.y, pause.size.x, pause.size.y)
	for x in [-6, 3]:
		art.draw_rect(Rect2(pause.get_center() + Vector2(x, -10), Vector2(5, 20)), HUD.GOLD)
	if not ballista_label.is_empty():
		draw_button(place_bounds(), ballista_label, ballista_enabled)
	if not obelisk_label.is_empty():
		draw_button(obelisk_bounds(), obelisk_label, obelisk_enabled)
	if finger != -1:
		art.draw_circle(origin, RADIUS, Color(0.16, 0.10, 0.18, 0.27))
		art.draw_arc(origin, RADIUS, 0, TAU, 48, Color(1, 0.82, 0.46, 0.35), 2)
		art.draw_circle(origin + displacement, 13, Color(1, 0.82, 0.46, 0.45))
