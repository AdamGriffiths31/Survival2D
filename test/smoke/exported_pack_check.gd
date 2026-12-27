extends SceneTree
## Loads catalogues and one arena spawn from an exported resource pack.

const SUN_COURT := "res://scences/main/main.tscn"


func _initialize() -> void:
	call_deferred("run")


func fail(reason: String) -> void:
	printerr("EXPORT_PACK_FAILED ", reason)
	quit(1)


func run() -> void:
	var enemies = load("res://scripts/enemy_catalog.gd")
	var upgrades = load("res://scripts/upgrade_catalog.gd")
	if enemies == null or upgrades == null:
		fail("catalog scripts missing from the pack")
		return

	var enemy_count: int = enemies.all().size()
	var starting_count: int = upgrades.STARTING.size()
	var path_count: int = upgrades.paths().size()
	print("EXPORT_PACK_COUNTS enemies=%d starting=%d paths=%d" % [enemy_count, starting_count, path_count])
	if enemy_count != 7:
		fail("expected 7 enemies, found %d" % enemy_count)
		return
	if starting_count != 7:
		fail("expected 7 starting upgrades, found %d" % starting_count)
		return
	if path_count != 6:
		fail("expected 6 upgrade guide paths, found %d" % path_count)
		return

	var packed := load(SUN_COURT) as PackedScene
	if packed == null:
		fail("Sun Court scene missing from the pack")
		return
	var scene := packed.instantiate()
	root.add_child(scene)
	current_scene = scene
	var manager := scene.get_node_or_null("EnemyManager")
	if manager == null:
		fail("Sun Court EnemyManager missing")
		return
	manager.stop_spawning()
	await process_frame
	await process_frame
	var spawned: Array[Node] = []
	manager.spawn_enemy_at(Vector2(80, 80), 0.0, spawned, false)
	await process_frame
	var living: Array = manager.living_enemies()
	if living.is_empty():
		fail("arena spawn produced no enemy")
		return
	var enemy_id := String(living[0].enemy_id)
	if enemy_id.is_empty():
		fail("spawned enemy has no catalog id")
		return
	print("EXPORT_PACK_SPAWN id=%s count=%d" % [enemy_id, living.size()])
	print("EXPORT_PACK_OK enemies=%d starting=%d paths=%d spawned=%d" % [enemy_count, starting_count, path_count, living.size()])
	quit(0)
