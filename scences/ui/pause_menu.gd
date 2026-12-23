extends CanvasLayer
## Escape pauses a run and offers Resume or Main menu.

const FrameBudget = preload("res://scripts/interface_frame_budget.gd")

@onready var resume_button: Button = $%ResumeButton
@onready var menu_button: Button = $%MenuButton

var open := false
var resume_paused := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	resume_button.pressed.connect(close_pause)
	menu_button.pressed.connect(quit_to_menu)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	var main := get_tree().current_scene
	if main != null and main.get("run_finished"):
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
	resume_paused = get_tree().paused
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
	get_tree().paused = resume_paused
	_restore_focus()


func _restore_focus() -> void:
	var cards := get_tree().get_nodes_in_group("upgrade_card")
	for card in cards:
		if card is Control and card.visible and not card.disabled:
			card.grab_focus()
			return
	get_viewport().gui_release_focus()


func quit_to_menu() -> void:
	if open:
		open = false
		visible = false
		FrameBudget.release()
	SceneRouter.return_to_menu()
