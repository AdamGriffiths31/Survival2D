extends "res://test/helpers/arena_fixture.gd"
## Real arena, controlled time and stationary targets for deterministic weapon tests.

const RAT := preload("res://scences/game_object/basic_enemy/basic_enemy.tscn")


func load_combat_arena(path := SUN_COURT) -> Node:
	var scene := await load_scene(path)
	scene.get_node("EnemyManager").stop_spawning()
	scene.get_node("ArenaTimeManager").timer.stop()
	# The default automatic sword must not contaminate other weapon assertions.
	weapon_controller(scene, "SwordAbilityController").get_node("Timer").stop()
	return scene


func weapon_controller(scene: Node, controller_name: String) -> Node:
	return scene.get_node("%Player").abilities.get_node(controller_name)


func apply_weapon_upgrade(scene: Node, id: String) -> void:
	scene.get_node("UpgradeManager").apply_upgrade(load("res://resources/upgrades/%s.tres" % id))


func spawn_target(scene: Node, point: Vector2, health := 100.0, enemy_scene: PackedScene = RAT) -> EnemyBody:
	var enemy := enemy_scene.instantiate() as EnemyBody
	enemy.get_node("HealthComponent").max_health = health
	var entities := scene.get_node("Entites") as Node2D
	enemy.position = entities.to_local(point)
	entities.add_child(enemy)
	# Stop pursuit, not the hitbox, death or slow-effect components.
	enemy.set_physics_process(false)
	return enemy


func spawn_test_wall(scene: Node, point: Vector2, size: Vector2) -> StaticBody2D:
	var wall := StaticBody2D.new()
	wall.collision_layer = 1
	wall.collision_mask = 0
	var collision := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	collision.shape = rect
	wall.add_child(collision)
	scene.add_child(wall)
	wall.global_position = point
	return wall
