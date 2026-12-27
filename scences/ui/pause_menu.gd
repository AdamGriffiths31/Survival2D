extends CanvasLayer
## Escape pauses a run and offers Resume or Main menu.

const FrameBudget = preload("res://scripts/interface_frame_budget.gd")

@onready var resume_button: Button = $%ResumeButton
@onready var menu_button: Button = $%MenuButton

var open := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	resume_button.pressed.connect(close_pause)
	menu_button.pressed.connect(quit_to_menu)
	get_viewport().size_changed.connect(layout_viewport)
	layout_viewport()


func layout_viewport() -> void:
	var offset := (get_viewport().get_visible_rect().size.y - 360.0) / 2.0
	$Panel.position.y = 45.0 + offset
	$Art.position.y = offset
	$Art.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	var main := get_tree().current_scene
	if main != null and main.get("run_finished"):
		return
	var touch = main.get("touch_controls") if main != null else null
	if is_instance_valid(touch) and is_instance_valid(touch.placement):
		touch.cancel_placement()
		get_viewport().set_input_as_handled()
		return
	# Placement cancellation takes priority over opening the pause menu.
	# Handle it here alongside touch placement, independent of node input order.
	if not open:
		for controller in get_tree().get_nodes_in_group("placeable_controllers"):
			if controller.aiming:
				controller.set_aiming(false)
				get_viewport().set_input_as_handled()
				return
	if open:
		close_pause()
	else:
		open_pause()
	get_viewport().set_input_as_handled()


func open_pause() -> void:
	if open:
		return
	open = true
	get_tree().paused = true
	visible = true
	FrameBudget.acquire()
	resume_button.grab_focus()


func close_pause() -> void:
	if not open:
		return
	open = false
	visible = false
	FrameBudget.release()
	# The upgrade screen may have closed while this overlay was open.
	get_tree().paused = _upgrade_screen_open()
	_restore_focus()


func _upgrade_screen_open() -> bool:
	var scene := get_tree().current_scene
	if scene == null:
		return false
	var upgrades := scene.get_node_or_null("UpgradeManager")
	if upgrades == null:
		return false
	return upgrades.active_screen != null or upgrades.pending_levels > 0


func _process(_delta: float) -> void:
	if not open:
		return
	get_tree().paused = true
	var focus := get_viewport().gui_get_focus_owner()
	if focus != resume_button and focus != menu_button:
		resume_button.grab_focus()


func _restore_focus() -> void:
	var cards := get_tree().get_nodes_in_group("upgrade_card")
	for card in cards:
		if card is Control and card.visible and not card.disabled:
			card.grab_focus()
			return
	get_viewport().gui_release_focus()


func _exit_tree() -> void:
	if open:
		open = false
		FrameBudget.release()


func quit_to_menu() -> void:
	if open:
		open = false
		visible = false
		FrameBudget.release()
	SceneRouter.return_to_menu()
