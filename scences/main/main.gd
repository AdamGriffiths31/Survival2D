extends Node

const CryptPacing = preload("res://scripts/royal_crypt_pacing.gd")

@export var end_screen_scene: PackedScene
var crypt: RoyalCryptArena

var run_finished := false
var clearance_active := false
var boss: CharacterBody2D
var boss_arrived := false
var boss_retry := 0.0


func _ready():
	crypt = get_node_or_null("RoyalCryptArena") as RoyalCryptArena
	MusicPlayer.set_crypt_theme(is_instance_valid(crypt))
	if is_instance_valid(crypt):
		configure_crypt()
	$%Player.health_component.died.connect(on_player_died)
	$ArenaTimeManager.time_expired.connect(begin_clearance)


func configure_crypt() -> void:
	$ArenaTimeManager.configure_duration(CryptPacing.DURATION)
	$EnemyManager.configure_crypt(crypt)
	$ExperienceManager.crypt_progression = true
	$%Player.global_position = crypt.PLAYER_START
	var camera: Camera2D = $GameCamera
	camera.limit_left = int(crypt.BOUNDS.position.x)
	camera.limit_right = int(crypt.BOUNDS.end.x)
	camera.limit_top = int(crypt.BOUNDS.position.y)
	camera.limit_bottom = int(crypt.BOUNDS.end.y)
	camera.global_position = $%Player.global_position
	camera.reset_smoothing()


func begin_clearance():
	if run_finished or clearance_active:
		return
	clearance_active = true
	$EnemyManager.stop_spawning()
	try_spawn_boss()


func try_spawn_boss():
	boss = $EnemyManager.spawn_boss()
	boss_arrived = is_instance_valid(boss)
	boss_retry = 0.25


func _process(delta):
	if not clearance_active or run_finished:
		return
	if not boss_arrived:
		boss_retry -= delta
		if boss_retry <= 0:
			try_spawn_boss()
	if boss_arrived and not $EnemyManager.has_living_enemies():
		# A simultaneous lethal hit takes precedence over an empty arena.
		var player = get_tree().get_first_node_in_group("player")
		finish_run(player == null or player.health_component.current_health <= 0)


func on_player_died():
	finish_run(true)


func finish_run(defeat: bool):
	# Completion and lethal damage can occur on the same frame.
	if run_finished:
		return
	run_finished = true
	$EnemyManager.stop_spawning()
	$UpgradeManager.cancel_upgrades()
	var result = end_screen_scene.instantiate()
	if defeat:
		result.set_defeat()
	add_child(result)
