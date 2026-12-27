extends Node
## Own scene changes without retaining an entire stage in the title screen.

signal transition_failed(path: String, error: Error)

const TouchMode = preload("res://scripts/touch_mode.gd")
const MENU := "res://scences/ui/start_menu.tscn"
const SUN_COURT := "res://scences/main/main.tscn"
const EMBER_CANYON := "res://scences/main/ember_canyon_main.tscn"
const ROYAL_CRYPT := "res://scences/main/royal_crypt_main.tscn"

var loading_path := ""
var switching := false
var source_id := 0
var current_resource: PackedScene


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if TouchMode.enabled():
		get_tree().root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	set_process(false)


func is_busy() -> bool:
	return switching or not loading_path.is_empty()


func start_stage(path: String) -> void:
	request_scene(path, true)


func restart_stage() -> void:
	var scene := get_tree().current_scene
	if scene != null:
		request_scene(scene.scene_file_path)


func return_to_menu() -> void:
	request_scene(MENU)


func request_scene(path: String, background := false) -> void:
	if is_busy():
		return
	if path.is_empty() or not ResourceLoader.exists(path, "PackedScene"):
		fail(path, ERR_FILE_NOT_FOUND)
		return
	if current_resource != null and current_resource.resource_path == path:
		change_to(path, current_resource)
		return
	if background and not ResourceLoader.has_cached(path):
		var error := ResourceLoader.load_threaded_request(path, "PackedScene")
		if error != OK:
			fail(path, error)
			return
		loading_path = path
		var source := get_tree().current_scene
		source_id = source.get_instance_id() if source != null else 0
		set_process(true)
		return
	change_to(path, ResourceLoader.load(path, "PackedScene") as PackedScene)


func _process(_delta: float) -> void:
	if switching:
		if get_tree().current_scene != null:
			switching = false
			set_process(false)
		return
	var path := loading_path
	var status := ResourceLoader.load_threaded_get_status(path)
	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return
	loading_path = ""
	set_process(false)
	var scene: PackedScene
	if status == ResourceLoader.THREAD_LOAD_LOADED or status == ResourceLoader.THREAD_LOAD_FAILED:
		scene = ResourceLoader.load_threaded_get(path) as PackedScene
	# A direct editor/test scene change must not be overwritten by a stale request.
	var source := get_tree().current_scene
	if source == null or source.get_instance_id() != source_id:
		return
	change_to(path, scene)


func change_to(path: String, scene: PackedScene) -> void:
	if scene == null:
		fail(path, ERR_CANT_OPEN)
		return
	var tree := get_tree()
	var pool := get_node_or_null("/root/SfxPool")
	if pool != null:
		pool.stop_all()
	var error := tree.change_scene_to_packed(scene)
	if error != OK:
		fail(path, error)
		return
	# The active run retains only its own packed resource for fast restarts.
	current_resource = scene if path != MENU else null
	tree.paused = false
	switching = true
	set_process(true)


func fail(path: String, error: Error) -> void:
	push_warning("Could not load scene %s: %s" % [path, error_string(error)])
	transition_failed.emit(path, error)
