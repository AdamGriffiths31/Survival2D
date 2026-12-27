extends Node2D
## One-shot death burst. Spawned when an enemy dies, not kept on live enemies.

func burst(texture: Texture2D, at: Vector2) -> void:
	global_position = at
	$GPUParticles2D.texture = texture
	$AnimationPlayer.play("default")
	var pool := get_node_or_null("/root/SfxPool")
	if pool != null:
		pool.play_death(at)
