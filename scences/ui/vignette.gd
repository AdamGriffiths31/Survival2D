extends CanvasLayer

func _ready():
	# Each scene needs its own material; the packed sub-resource is otherwise shared.
	var rect := $ColorRect as ColorRect
	rect.material = (rect.material as ShaderMaterial).duplicate()
	$AnimationPlayer.play("RESET")
	GameEvents.player_damaged.connect(on_player_damaged)

func on_player_damaged():
	$AnimationPlayer.play("hit")
