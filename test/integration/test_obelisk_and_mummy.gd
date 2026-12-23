extends "res://test/helpers/arena_fixture.gd"

const RatScene := preload("res://scences/game_object/basic_enemy/basic_enemy.tscn")
const MummyScene := preload("res://scences/game_object/mummy_enemy/mummy_enemy.tscn")


func test_obelisk_places_and_slows_a_nearby_rat() -> void:
	var scene := await load_scene(SUN_COURT)
	scene.get_node("EnemyManager").stop_spawning()
	scene.get_node("UpgradeManager").apply_upgrade(load("res://resources/upgrades/obelisk.tres"))
	await wait_idle_frames(2)
	var player := scene.get_node("%Player")
	var controller: Node = player.abilities.get_node_or_null("ObeliskController")
	assert_not_null(controller, "Choosing the Obelisk should add its controller")
	var point: Vector2 = player.global_position + Vector2(48, 0)
	assert_true(controller.can_place(point), "A clear point beside the player should accept the Obelisk")
	controller.place(point)
	assert_not_null(controller.deployed)
	assert_almost_eq(controller.deployed.global_position.x, point.x, 0.1)
	var rat := RatScene.instantiate()
	scene.get_node("Entites").add_child(rat)
	rat.global_position = point + Vector2(8, 0)
	await wait_physics_frames(12)
	assert_almost_eq(rat.velocity_component.speed_scale, 0.4, 0.001)
	assert_eq(rat.health_component.current_health, 10.0)


func test_mummy_collapses_reforms_once_and_then_dies() -> void:
	var scene := await load_scene(ROYAL_CRYPT)
	scene.get_node("EnemyManager").stop_spawning()
	var mummy := MummyScene.instantiate()
	scene.get_node("Entites").add_child(mummy)
	mummy.global_position = scene.get_node("%Player").global_position + Vector2(36, 0)
	await wait_idle_frames(2)
	assert_eq(mummy.health_component.current_health, 24.0)
	mummy.health_component.damage(24.0)
	await wait_idle_frames(3)
	assert_true(mummy.reforming)
	assert_eq(mummy.health_component.current_health, 6.0)
	assert_eq(mummy.contact_damage, 0)
	assert_true(mummy.is_alive())
	mummy.reform_left = 0.0
	mummy.finish_reform()
	assert_false(mummy.reforming)
	assert_eq(mummy.health_component.current_health, 12.0)
	assert_eq(mummy.contact_damage, 1)
	mummy.health_component.damage(12.0)
	await wait_idle_frames(3)
	assert_false(is_instance_valid(mummy))
