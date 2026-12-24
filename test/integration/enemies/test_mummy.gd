extends "res://test/helpers/arena_fixture.gd"

const MummyScene := preload("res://scences/game_object/mummy_enemy/mummy_enemy.tscn")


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
