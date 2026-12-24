extends "res://test/helpers/weapon_fixture.gd"

const MummyScene := preload("res://scences/game_object/mummy_enemy/mummy_enemy.tscn")
const VIAL_PATH := "res://scences/game_object/experience_vial/experience_vial.tscn"


func _mummy(scene: Node) -> EnemyBody:
	var mummy := MummyScene.instantiate() as EnemyBody
	var entities := scene.get_node("Entites") as Node2D
	mummy.position = entities.to_local(scene.get_node("%Player").global_position + Vector2(80, 0))
	entities.add_child(mummy)
	# Keep the real physics process running so its reform timer is tested.
	mummy.velocity_component.max_speed = 0
	return mummy


func _vial_count(scene: Node) -> int:
	return scene.get_node("Entites").get_children().filter(func(child): return child.scene_file_path == VIAL_PATH).size()


func test_mummy_collapses_reforms_once_and_then_dies() -> void:
	var scene := await load_combat_arena(ROYAL_CRYPT)
	var mummy := _mummy(scene)
	var deaths := [0]
	mummy.health_component.died.connect(func(): deaths[0] += 1)
	assert_eq(mummy.health_component.current_health, 24.0)
	assert_eq(mummy.contact_damage, 1)
	assert_almost_eq(mummy.get_node("VialDropComponent").drop_percent, 0.7, 0.001)
	mummy.get_node("VialDropComponent").drop_percent = 1.0
	mummy.hurtbox_component.apply_hit(24.0)
	assert_true(mummy.is_alive(), "A pending first lethal blow must not remove a living enemy")
	assert_true(await wait_for_condition(func(): return mummy.reforming))
	assert_eq(mummy.health_component.current_health, 6.0)
	assert_eq(mummy.contact_damage, 0)
	assert_true(mummy.is_alive())
	assert_eq(deaths[0], 0)
	assert_eq(_vial_count(scene), 0, "The first lethal hit does not drop XP")
	assert_almost_eq(mummy.reform_left, 2.5, 0.06)
	await wait_physics_frames(60)
	assert_true(mummy.reforming, "The pile still waits after one second")
	assert_almost_eq(mummy.reform_left, 1.5, 0.08)
	await wait_physics_frames(75)
	assert_true(mummy.reforming, "The pile remains vulnerable shortly before 2.5 seconds")
	assert_almost_eq(mummy.reform_left, 0.25, 0.12)
	assert_true(await wait_for_condition(func(): return not mummy.reforming, 0.4))
	assert_eq(mummy.health_component.current_health, 12.0)
	assert_eq(mummy.contact_damage, 1)
	assert_eq(deaths[0], 0)
	var id := mummy.get_instance_id()
	mummy.hurtbox_component.apply_hit(12.0)
	assert_true(await wait_for_condition(func(): return not is_instance_id_valid(id)))
	assert_eq(deaths[0], 1)
	assert_eq(_vial_count(scene), 1)


func test_vulnerable_pile_can_be_killed_before_the_reform_timer_expires() -> void:
	var scene := await load_combat_arena(ROYAL_CRYPT)
	var mummy := _mummy(scene)
	var deaths := [0]
	mummy.health_component.died.connect(func(): deaths[0] += 1)
	mummy.get_node("VialDropComponent").drop_percent = 1.0
	mummy.hurtbox_component.apply_hit(24.0)
	assert_true(await wait_for_condition(func(): return mummy.reforming))
	mummy.hurtbox_component.apply_hit(5.0)
	assert_eq(mummy.health_component.current_health, 1.0)
	assert_true(mummy.is_alive())
	assert_eq(deaths[0], 0)
	assert_eq(_vial_count(scene), 0)
	var id := mummy.get_instance_id()
	mummy.hurtbox_component.apply_hit(1.0)
	mummy.hurtbox_component.apply_hit(1.0)
	assert_true(await wait_for_condition(func(): return not is_instance_id_valid(id)))
	assert_eq(deaths[0], 1)
	assert_eq(_vial_count(scene), 1, "Killing the pile issues exactly one guaranteed drop")
