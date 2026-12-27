extends Node

const TouchMode = preload("res://scripts/touch_mode.gd")
const TouchControls = preload("res://scences/ui/touch_controls.gd")
const CryptPacing = preload("res://scripts/royal_crypt_pacing.gd")
const CanyonPacing = preload("res://scripts/ember_canyon_pacing.gd")

@export var end_screen_scene: PackedScene
var crypt: RoyalCryptArena
var canyon: EmberCanyonArena

var touch_controls: CanvasLayer
var run_finished := false
var clearance_active := false
var boss: CharacterBody2D
var boss_arrived := false
var boss_retry := 0.0


func _ready():
	crypt = get_node_or_null("RoyalCryptArena") as RoyalCryptArena
	canyon = get_node_or_null("EmberCanyonArena") as EmberCanyonArena
	MusicPlayer.set_crypt_theme(is_instance_valid(crypt))
	if is_instance_valid(crypt):
		configure_crypt()
	elif is_instance_valid(canyon):
		configure_canyon()
	else:
		configure_sun_court_camera()
	$%Player.health_component.died.connect(on_player_died)
	$ArenaTimeManager.time_expired.connect(begin_clearance)
	if TouchMode.enabled():
		touch_controls = TouchControls.new()
		touch_controls.name = "TouchControls"
		add_child(touch_controls)


func _exit_tree() -> void:
	var pool := get_node_or_null("/root/SfxPool")
	if pool != null:
		pool.stop_all()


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
	# Keep the perimeter in view without showing the maroon exterior on
	# the sides or north. The HUD needs a little extra room at the south
	# wall, so cover only that visible margin with non-colliding sand.
	const XP_MARGIN := 48
	camera.limit_left = floori(top_left.x)
	camera.limit_top = floori(top_left.y)
	camera.limit_right = ceili(bottom_right.x)
	camera.limit_bottom = ceili(bottom_right.y) + XP_MARGIN
	var sand_cell := tilemap.local_to_map(tilemap.to_local(Vector2.ZERO))
	var sand_source := tilemap.get_cell_source_id(0, sand_cell)
	var sand_atlas := tilemap.get_cell_atlas_coords(0, sand_cell)
	var margin_rows := ceili(float(XP_MARGIN) / tilemap.tile_set.tile_size.y)
	for y in range(max_cell.y + 1, max_cell.y + 1 + margin_rows):
		for x in range(min_cell.x, max_cell.x + 1):
			tilemap.set_cell(0, Vector2i(x, y), sand_source, sand_atlas)
	var navigation := SunCourtNavigation.new()
	navigation.name = "SunCourtNavigation"
	add_child(navigation)
	navigation.configure(tilemap, get_node_or_null("Desert"), Rect2(top_left, bottom_right - top_left))


func configure_crypt() -> void:
	$ArenaTimeManager.configure_duration(CryptPacing.DURATION)
	$EnemyManager.configure_crypt(crypt)
	$ExperienceManager.crypt_progression = true
	configure_bounded_camera(crypt.BOUNDS, crypt.PLAYER_START)


func configure_canyon() -> void:
	$ArenaTimeManager.configure_duration(CanyonPacing.DURATION)
	$EnemyManager.configure_canyon(canyon)
	$ExperienceManager.canyon_progression = true
	configure_bounded_camera(canyon.BOUNDS, canyon.PLAYER_START)


func configure_bounded_camera(bounds: Rect2, spawn: Vector2) -> void:
	$%Player.global_position = spawn
	var camera: Camera2D = $GameCamera
	camera.limit_left = int(bounds.position.x)
	camera.limit_right = int(bounds.end.x)
	camera.limit_top = int(bounds.position.y)
	camera.limit_bottom = int(bounds.end.y)
	camera.global_position = spawn
	camera.reset_smoothing()
	get_viewport().size_changed.connect(fit_bounded_camera)
	fit_bounded_camera()


func fit_bounded_camera() -> void:
	var viewport := get_viewport().get_visible_rect().size
	var bounds := crypt.BOUNDS.size if is_instance_valid(crypt) else canyon.BOUNDS.size
	var fit := maxf(1.0, maxf(viewport.x / bounds.x, viewport.y / bounds.y))
	$GameCamera.zoom = Vector2.ONE * fit


func begin_clearance():
	if run_finished or clearance_active:
		return
	clearance_active = true
	$EnemyManager.stop_spawning()
	if is_instance_valid(canyon):
		$EnemyManager.start_final_horde()
	else:
		try_spawn_boss()


func try_spawn_boss():
	boss = $EnemyManager.spawn_boss()
	boss_arrived = is_instance_valid(boss)
	boss_retry = 0.25


func _process(delta):
	if not clearance_active or run_finished:
		return
	if is_instance_valid(canyon):
		if not $EnemyManager.final_horde_complete():
			return
	else:
		if not boss_arrived:
			boss_retry -= delta
			if boss_retry <= 0:
				try_spawn_boss()
		if not boss_arrived:
			return
	if not $EnemyManager.has_living_enemies():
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
