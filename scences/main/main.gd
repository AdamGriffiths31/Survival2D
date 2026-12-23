extends Node

const TouchMode = preload("res://scripts/touch_mode.gd")
const TouchControls = preload("res://scences/ui/touch_controls.gd")
const CryptPacing = preload("res://scripts/royal_crypt_pacing.gd")

@export var end_screen_scene: PackedScene
var crypt: RoyalCryptArena

var touch_controls: CanvasLayer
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
	else:
		configure_sun_court_camera()
	$%Player.health_component.died.connect(on_player_died)
	$ArenaTimeManager.time_expired.connect(begin_clearance)
	if TouchMode.enabled():
		touch_controls = TouchControls.new()
		touch_controls.name = "TouchControls"
		add_child(touch_controls)


func configure_sun_court_camera() -> void:
	var tilemap := get_node_or_null("TileMap") as TileMap
	if tilemap == null or tilemap.tile_set == null:
		return
	var half := Vector2(tilemap.tile_set.tile_size) * 0.5
	var min_cell := Vector2i(9999, 9999)
	var max_cell := Vector2i(-9999, -9999)
	var found := false
	for cell in tilemap.get_used_cells(0):
		var data := tilemap.get_cell_tile_data(0, cell)
		if data == null or data.get_collision_polygons_count(0) == 0:
			continue
		found = true
		min_cell.x = mini(min_cell.x, cell.x)
		min_cell.y = mini(min_cell.y, cell.y)
		max_cell.x = maxi(max_cell.x, cell.x)
		max_cell.y = maxi(max_cell.y, cell.y)
	if not found:
		return
	var top_left := tilemap.to_global(tilemap.map_to_local(min_cell) - half)
	var bottom_right := tilemap.to_global(tilemap.map_to_local(max_cell) + half)
	var camera: Camera2D = $GameCamera
	# Leave a small margin so the player stays above the XP bar at the south wall.
	const EDGE_MARGIN := 48
	camera.limit_left = int(floor(top_left.x)) - EDGE_MARGIN
	camera.limit_top = int(floor(top_left.y)) - EDGE_MARGIN
	camera.limit_right = int(ceil(bottom_right.x)) + EDGE_MARGIN
	camera.limit_bottom = int(ceil(bottom_right.y)) + EDGE_MARGIN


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
	get_viewport().size_changed.connect(fit_crypt_camera)
	fit_crypt_camera()


func fit_crypt_camera() -> void:
	var viewport := get_viewport().get_visible_rect().size
	var bounds := crypt.BOUNDS.size
	var fit := maxf(1.0, maxf(viewport.x / bounds.x, viewport.y / bounds.y))
	$GameCamera.zoom = Vector2.ONE * fit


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
