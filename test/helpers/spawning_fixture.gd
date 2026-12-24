extends "res://test/helpers/arena_fixture.gd"
## Real EnemyManager, real enemies and real arena entrances.
## Seek the gameplay timer between milestones; only autonomous processing and pursuit
## are disabled so no unrelated combat or timer callback disturbs a controlled step.

const RAT := preload("res://scences/game_object/basic_enemy/basic_enemy.tscn")


func _controlled_arena(path: String) -> Node:
	seed(421)
	var scene := await load_scene(path)
	var manager := scene.get_node("EnemyManager")
	manager.set_process(false)
	manager.timer.stop()
	var time := scene.get_node("ArenaTimeManager")
	time.set_process(false)
	time.timer.paused = true
	scene.set_process(false)
	var player := scene.get_node("%Player")
	player.set_physics_process(false)
	player.abilities.get_node("SwordAbilityController").get_node("Timer").stop()
	manager.pressure_rng.seed = 1042
	manager.wraith_rng.seed = 6342
	_clear_enemies()
	return scene


func _seek(scene: Node, elapsed: float) -> void:
	var time := scene.get_node("ArenaTimeManager")
	var duration: float = time.timer.wait_time
	if time.spawning_finished:
		time.overtime_elapsed = elapsed - duration
	else:
		# Timer.start changes wait_time; restore full arena duration so production
		# get_time_elapsed and spawn-speed scaling keep the correct time base.
		time.timer.start(duration - elapsed)
		time.timer.wait_time = duration
		time.timer.paused = true


func _clear_enemies() -> void:
	for enemy in get_tree().get_nodes_in_group("enemy"):
		enemy.free()


func _enemy_fixture(scene: Node, packed: PackedScene, point: Vector2) -> EnemyBody:
	var layer := scene.get_node("Entites") as Node2D
	var enemy := packed.instantiate() as EnemyBody
	enemy.position = layer.to_local(point)
	layer.add_child(enemy)
	enemy.set_physics_process(false)
	return enemy
