extends Node2D
## Title screen: cropped arena scenery and decorative actors, with no live run.
const FrameBudget = preload("res://scripts/interface_frame_budget.gd")
const TouchMode = preload("res://scripts/touch_mode.gd")
enum Page { HOME, LEVELS, SETTINGS, UPGRADES, BESTIARY }
const PLAYER = preload("res://scences/game_object/player/player.png")
const BRUTE = preload("res://scences/game_object/brute_enemy/brute.svg")
const WIZARD = preload("res://scences/game_object/wizard_enemy.png")
const ENEMY = preload("res://scences/game_object/basic_enemy/basic_enemy.png")
const VIAL = preload("res://scences/game_object/experience_vial/experience_vial.png")

@onready var menu_window: Window = get_tree().root
@onready var menu_scale_mode = menu_window.content_scale_mode
@onready var world = $World
@onready var art = $UILayer/Art
@onready var main_controls = $UILayer/MainControls
@onready var settings_controls = $UILayer/SettingsControls
@onready var level_controls = $UILayer/LevelControls
@onready var desert_button = $UILayer/LevelControls/DesertButton
@onready var canyon_button = $UILayer/LevelControls/CanyonButton
@onready var crypt_button = $UILayer/LevelControls/CryptButton
@onready var level_back_button = $UILayer/LevelControls/BackButton
@onready var upgrade_guide = $UILayer/UpgradeGuide
@onready var upgrades_button: Button = $UILayer/MainControls/UpgradesButton
@onready var bestiary = $UILayer/Bestiary
@onready var bestiary_button: Button = $UILayer/MainControls/BestiaryButton

var settings_path := "user://desert_survival_settings.cfg"
var actors: Array[Dictionary] = []
var elapsed := 0.0
var selected_stage: Button
var previous_quit_on_back := true
@onready var start_button: Button = $UILayer/MainControls/StartButton
@onready var settings_button: Button = $UILayer/MainControls/SettingsButton
@onready var quit_button: Button = $UILayer/MainControls/QuitButton
@onready var back_button: Button = $UILayer/SettingsControls/BackButton
@onready var music_slider: HSlider = $UILayer/SettingsControls/MusicSlider
@onready var effects_slider: HSlider = $UILayer/SettingsControls/EffectsSlider
var music_percent := 100
var effects_percent := 100

func _ready():
	MusicPlayer.set_crypt_theme(false)
	FrameBudget.acquire()
	menu_window.min_size = menu_window.content_scale_size
	previous_quit_on_back = get_tree().quit_on_go_back
	if TouchMode.enabled():
		get_tree().quit_on_go_back = false
	build_backdrop()
	build_controls()
	get_viewport().size_changed.connect(layout_viewport)
	layout_viewport()
	load_settings()
	SceneRouter.transition_failed.connect(on_stage_load_failed)
	show_page(Page.HOME, start_button)

func layout_viewport() -> void:
	var viewport := get_viewport_rect().size
	var base := Vector2(640, 360)
	var extra := (viewport - base) / 2.0
	# The title screen's decorative scene is cropped to the original 16:9
	# composition. Scale it uniformly to cover wider/taller canvas areas.
	var backdrop_scale := maxf(viewport.x / base.x, viewport.y / base.y)
	world.scale = Vector2.ONE * backdrop_scale
	world.position = viewport / 2.0 + Vector2(-40, 0) * backdrop_scale
	for controls in [main_controls, level_controls, settings_controls]:
		controls.position.y = extra.y
	art.position.y = extra.y
	art.queue_redraw()
	upgrade_guide.position = extra
	upgrade_guide.queue_redraw()
	bestiary.position = extra
	bestiary.queue_redraw()


func build_backdrop():
	# Static arena scenes are already instanced in the menu; actors are cosmetic.
	add_actor(PLAYER, Vector2(156, 40), Vector2(0, -10), 0)
	var positions = [Vector2(45, -102), Vector2(224, -70), Vector2(200, 110), Vector2(47, 126), Vector2(282, 52)]
	var textures = [BRUTE, ENEMY, WIZARD]
	var offsets = [Vector2(0, -12), Vector2(0, -4), Vector2(0, -11)]
	for i in positions.size():
		add_actor(textures[i % 3], positions[i], offsets[i % 3], i + 1)
	for point in [Vector2(67, 31), Vector2(196, -26), Vector2(152, 105)]:
		var vial = Sprite2D.new()
		vial.texture = VIAL
		vial.position = point
		world.add_child(vial)

func add_actor(texture: Texture2D, spot: Vector2, offset: Vector2, phase: int):
	var sprite = Sprite2D.new()
	sprite.texture = texture
	if texture == PLAYER:
		sprite.hframes = 3
	sprite.offset = offset
	sprite.position = spot
	world.add_child(sprite)
	actors.append({"sprite": sprite, "spot": spot, "phase": phase})

func _process(delta):
	elapsed += delta
	for actor in actors:
		var phase: int = actor.phase
		var sprite: Sprite2D = actor.sprite
		var spot: Vector2 = actor.spot
		var displacement = Vector2(0, sin(elapsed * 3.0)) if phase == 0 else Vector2(sin(elapsed * 0.8 + phase) * 14, cos(elapsed * 0.65 + phase) * 7)
		sprite.position = (spot + displacement).round()
		if phase != 0:
			sprite.flip_h = cos(elapsed * 0.8 + phase) < 0

func slider_knob(center: Color) -> ImageTexture:
	var img = Image.create(14, 18, false, Image.FORMAT_RGBA8)
	img.fill(Color.TRANSPARENT)
	img.fill_rect(Rect2i(1, 3, 12, 12), Color("302035"))
	img.fill_rect(Rect2i(3, 1, 8, 16), Color("302035"))
	img.fill_rect(Rect2i(2, 4, 10, 10), Color("ffca6a"))
	img.fill_rect(Rect2i(4, 2, 6, 14), Color("ffca6a"))
	img.fill_rect(Rect2i(4, 5, 6, 8), center)
	img.fill_rect(Rect2i(5, 5, 4, 2), Color("fff3ce"))
	return ImageTexture.create_from_image(img)

func build_controls():
	var knob = slider_knob(Color("31c5af"))
	var highlight = slider_knob(Color("fff3ce"))
	for slider in [music_slider, effects_slider]:
		slider.add_theme_icon_override("grabber", knob)
		slider.add_theme_icon_override("grabber_highlight", highlight)
	start_button.pressed.connect(func(): show_levels(true))
	desert_button.pressed.connect(start_game.bind(SceneRouter.SUN_COURT, desert_button))
	canyon_button.pressed.connect(start_game.bind(SceneRouter.EMBER_CANYON, canyon_button))
	crypt_button.pressed.connect(start_game.bind(SceneRouter.ROYAL_CRYPT, crypt_button))
	level_back_button.pressed.connect(func(): show_levels(false))
	settings_button.pressed.connect(func(): show_settings(true))
	upgrades_button.pressed.connect(func(): show_upgrade_guide(true))
	upgrade_guide.closed.connect(func(): show_upgrade_guide(false))
	bestiary_button.pressed.connect(func(): show_bestiary(true))
	bestiary.closed.connect(func(): show_bestiary(false))
	quit_button.pressed.connect(quit_game)
	back_button.pressed.connect(func(): show_settings(false))
	music_slider.value_changed.connect(func(value): change_volume("music", value))
	effects_slider.value_changed.connect(func(value): change_volume("sfx", value))

func show_page(page: Page, focus: Control = null) -> void:
	main_controls.visible = page == Page.HOME
	level_controls.visible = page == Page.LEVELS
	settings_controls.visible = page == Page.SETTINGS
	upgrade_guide.visible = page == Page.UPGRADES
	bestiary.visible = page == Page.BESTIARY
	var gallery_open: bool = upgrade_guide.visible or bestiary.visible
	art.visible = not gallery_open
	art.levels_open = level_controls.visible
	art.settings_open = settings_controls.visible
	art.queue_redraw()
	# Keep the guide crisp at window resolution; other pages retain pixel art.
	menu_window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS if gallery_open else menu_scale_mode
	if upgrade_guide.visible:
		upgrade_guide.begin_browsing()
	elif bestiary.visible:
		bestiary.begin_browsing()
	elif focus != null:
		focus.grab_focus()


func show_levels(open: bool) -> void:
	if not SceneRouter.is_busy():
		reset_stage_buttons()
		show_page(Page.LEVELS if open else Page.HOME, desert_button if open else start_button)


func show_settings(open: bool, set_focus: bool = true) -> void:
	var focus: Control = music_slider if open else settings_button
	show_page(Page.SETTINGS if open else Page.HOME, focus if set_focus else null)


func show_upgrade_guide(open: bool) -> void:
	show_page(Page.UPGRADES if open else Page.HOME, upgrades_button)


func show_bestiary(open: bool) -> void:
	show_page(Page.BESTIARY if open else Page.HOME, bestiary_button)


func _exit_tree():
	FrameBudget.release()
	if TouchMode.enabled():
		get_tree().quit_on_go_back = previous_quit_on_back
	if is_instance_valid(menu_window) and ((is_instance_valid(upgrade_guide) and upgrade_guide.visible) or (is_instance_valid(bestiary) and bestiary.visible)):
		menu_window.content_scale_mode = menu_scale_mode


func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST or not TouchMode.enabled() or not is_node_ready():
		return
	if not SceneRouter.is_busy() and not return_to_home():
		quit_game()


func _unhandled_input(event):
	if not SceneRouter.is_busy() and event.is_action_pressed("ui_cancel") and return_to_home():
		get_viewport().set_input_as_handled()


func return_to_home() -> bool:
	if upgrade_guide.visible:
		upgrade_guide.go_back()
	elif bestiary.visible:
		show_bestiary(false)
	elif settings_controls.visible:
		show_settings(false)
	elif level_controls.visible:
		show_levels(false)
	else:
		return false
	return true

func bus_percent(bus_name: String) -> int:
	var bus = AudioServer.get_bus_index(bus_name)
	if AudioServer.is_bus_mute(bus):
		return 0
	return clampi(roundi(db_to_linear(AudioServer.get_bus_volume_db(bus)) * 100), 0, 100)

func apply_volume(bus_name: String, percent: int):
	var bus = AudioServer.get_bus_index(bus_name)
	AudioServer.set_bus_mute(bus, percent == 0)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(percent / 100.0, 0.0001)))

func load_settings():
	var config = ConfigFile.new()
	config.load(settings_path)
	music_percent = clampi(int(config.get_value("audio", "music", bus_percent("music"))), 0, 100)
	effects_percent = clampi(int(config.get_value("audio", "sfx", bus_percent("sfx"))), 0, 100)
	apply_volume("music", music_percent)
	apply_volume("sfx", effects_percent)
	music_slider.set_value_no_signal(music_percent)
	effects_slider.set_value_no_signal(effects_percent)
	refresh_settings_art()

func refresh_settings_art():
	art.music_percent = music_percent
	art.effects_percent = effects_percent
	art.queue_redraw()

func change_volume(bus_name: String, value: float):
	var percent = clampi(roundi(value), 0, 100)
	if bus_name == "music":
		music_percent = percent
	else:
		effects_percent = percent
	apply_volume(bus_name, percent)
	refresh_settings_art()
	var config = ConfigFile.new()
	config.set_value("audio", "music", music_percent)
	config.set_value("audio", "sfx", effects_percent)
	var result = config.save(settings_path)
	if result != OK:
		push_warning("Could not save audio settings: " + error_string(result))

func start_game(path: String, button: Button) -> void:
	if SceneRouter.is_busy():
		return
	selected_stage = button
	desert_button.disabled = true
	canyon_button.disabled = true
	crypt_button.disabled = true
	level_back_button.disabled = true
	selected_stage.text = "LOADING..."
	SceneRouter.start_stage(path)


func reset_stage_buttons() -> void:
	desert_button.disabled = false
	canyon_button.disabled = false
	crypt_button.disabled = false
	level_back_button.disabled = false
	desert_button.text = "SUN COURT"
	canyon_button.text = "EMBER CANYON"
	crypt_button.text = "ROYAL CRYPT"


func on_stage_load_failed(_path: String, _error: Error) -> void:
	reset_stage_buttons()
	if is_instance_valid(selected_stage):
		selected_stage.text = "TRY AGAIN"
		selected_stage.grab_focus()


func quit_game():
	get_tree().quit()
