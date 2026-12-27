extends RefCounted
## Loads every EnemyData resource so spawn, speed, and the bestiary share one list.

const FOLDER := "res://resources/enemies"

static var _loaded := false
static var _all: Array[EnemyData] = []
static var _by_id: Dictionary = {}
static var _by_scene: Dictionary = {}


static func _static_init() -> void:
	_ensure()


static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	for file_name in _tres_files(FOLDER):
		var data := load(FOLDER.path_join(file_name)) as EnemyData
		if data != null and not data.id.is_empty():
			_all.append(data)
			_by_id[data.id] = data
			if data.scene != null:
				_by_scene[data.scene.resource_path] = data
	_all.sort_custom(func(a: EnemyData, b: EnemyData) -> bool: return a.bestiary_order < b.bestiary_order)


static func _tres_files(folder: String) -> PackedStringArray:
	# Exported packs store resources as .tres.remap; list_directory returns the editor names.
	var files: PackedStringArray = []
	for entry in ResourceLoader.list_directory(folder):
		var file_name := String(entry)
		if file_name.ends_with("/"):
			continue
		if file_name.ends_with(".remap"):
			file_name = file_name.trim_suffix(".remap")
		if file_name.ends_with(".tres"):
			files.append(file_name)
	files.sort()
	return files


static func all() -> Array[EnemyData]:
	_ensure()
	return _all


static func by_id(id: String) -> EnemyData:
	_ensure()
	return _by_id.get(id)


static func for_scene_path(path: String) -> EnemyData:
	_ensure()
	return _by_scene.get(path)


static func for_enemy(enemy: Node) -> EnemyData:
	if enemy == null:
		return null
	if "enemy_id" in enemy and not String(enemy.enemy_id).is_empty():
		return by_id(enemy.enemy_id)
	return for_scene_path(enemy.scene_file_path)


static func scene_for(id: String) -> PackedScene:
	var data := by_id(id)
	return data.scene if data != null else null


static func boss(crypt: bool) -> EnemyData:
	_ensure()
	for data in _all:
		if data.spawn_kind == EnemyData.SpawnKind.BOSS and data.crypt_boss == crypt:
			return data
	return null
