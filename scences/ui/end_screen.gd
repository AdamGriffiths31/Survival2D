extends CanvasLayer

const FrameBudget = preload("res://scripts/interface_frame_budget.gd")

@onready var panel_container = $%PanelContainer
@onready var panorama = $%Panorama
var defeat := false
var elapsed_seconds := 0
var run_level := 0
var total_xp := 0

func _ready():
	FrameBudget.acquire()
	var main = get_tree().current_scene
	if main:
		panorama.crypt = is_instance_valid(main.get("crypt"))
		panorama.canyon = is_instance_valid(main.get("canyon"))
		var timer_manager = main.get_node_or_null("ArenaTimeManager")
		var xp_manager = main.get_node_or_null("ExperienceManager")
		if timer_manager:
			elapsed_seconds = int(timer_manager.get_time_elapsed())
		if xp_manager:
			run_level = xp_manager.current_level
			total_xp = int(xp_manager.total_experience)
	get_tree().call_group("gameplay_hud", "hide")
	update_result()
	panel_container.pivot_offset = panel_container.size / 2
	panel_container.scale = Vector2.ZERO
	var tween = create_tween()
	tween.tween_property(panel_container, "scale", Vector2.ONE, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	get_tree().paused = true
	$%RestartButton.pressed.connect(on_restart_button_pressed)
	$%QuitButton.pressed.connect(on_quit_button_pressed)
	play_jingle(defeat)

func _exit_tree() -> void:
	FrameBudget.release()


func set_defeat():
	defeat = true

func update_result():
	panorama.victory = not defeat
	panorama.stats = ["%02d:%02d" % [elapsed_seconds / 60, elapsed_seconds % 60], str(run_level), str(total_xp)]
	panorama.queue_redraw()
	$%ColorRect.color = Color("36152dbe") if defeat else Color("281831b5")
	$%RestartButton.text = "Try again" if defeat else "Play again"

func on_restart_button_pressed():
	SceneRouter.restart_stage()

func on_quit_button_pressed():
	SceneRouter.return_to_menu()

func play_jingle(is_defeat: bool = false):
	if is_defeat:
		$DefeatStreamPlayer.play()
	else:
		$VictoryStreamPlayer.play()
