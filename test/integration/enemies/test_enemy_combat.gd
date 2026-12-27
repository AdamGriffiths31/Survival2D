extends "res://test/helpers/weapon_fixture.gd"

const WIZARD := preload("res://scences/game_object/wizard_enemy/wizard_enemy.tscn")
const BRUTE := preload("res://scences/game_object/brute_enemy/brute_enemy.tscn")
const WRAITH := preload("res://scences/game_object/wraith_enemy/wraith_enemy.tscn")
const VIAL_PATH := "res://scences/game_object/experience_vial/experience_vial.tscn"


func _spawn_native(scene: Node, enemy_scene: PackedScene, point: Vector2) -> EnemyBody:
	var enemy := enemy_scene.instantiate() as EnemyBody
	var entities := scene.get_node("Entites") as Node2D
	enemy.position = entities.to_local(point)
	entities.add_child(enemy)
	enemy.set_physics_process(false)
	return enemy


func _vials(scene: Node) -> Array[Node2D]:
	var result: Array[Node2D] = []
	for child in scene.get_node("Entites").get_children():
		if child.scene_file_path == VIAL_PATH:
			result.append(child)
	return result


func test_native_enemy_health_contact_speed_and_drop_chance() -> void:
	var scene := await load_combat_arena()
	var player := scene.get_node("%Player")
	# Preserve actual PackedScene defaults instead of overriding HP in a fixture.
	for row in [[RAT, 10.0, 1, 40, 0.4], [WIZARD, 20.0, 1, 60, 0.6],
			[BRUTE, 60.0, 2, 25, 0.75], [WRAITH, 15.0, 1, 105, 0.75]]:
		var before: float = player.health_component.current_health
		var enemy := _spawn_native(scene, row[0], player.global_position + Vector2(7, 0))
		assert_eq(enemy.health_component.max_health, row[1])
		assert_eq(enemy.health_component.current_health, row[1])
		assert_eq(enemy.contact_damage, row[2])
		assert_eq(enemy.velocity_component.max_speed, row[3])
		assert_almost_eq(enemy.get_node("VialDropComponent").drop_percent, row[4], 0.001)
		assert_true(await wait_for_condition(func(): return player.health_component.current_health < before),
			"Native enemy body's overlap must trigger contact damage")
		assert_eq(player.health_component.current_health, before - float(row[2]))
		assert_true(player.damage_interval_timer.time_left > 0.0)
		enemy.queue_free()
		await wait_physics_frames(2)
		player.damage_interval_timer.stop()


func test_crowd_shares_cooldown_and_applies_only_strongest_contact_hit() -> void:
	var scene := await load_combat_arena()
	var player := scene.get_node("%Player")
	var rat := _spawn_native(scene, RAT, Vector2(7, 0))
	assert_true(await wait_for_condition(func(): return player.health_component.current_health == 9.0))
	assert_almost_eq(player.damage_interval_timer.wait_time, 0.5, 0.001)
	var brute := _spawn_native(scene, BRUTE, Vector2(-7, 0))
	var wizard := _spawn_native(scene, WIZARD, Vector2(0, 7))
	await wait_physics_frames(10)
	assert_eq(player.touching_enemies.size(), 3, "All three actual collision bodies overlap the player")
	assert_eq(player.health_component.current_health, 9.0, "New enemies do not bypass a shared cooldown")
	assert_true(await wait_for_condition(func(): return player.health_component.current_health < 9.0))
	assert_eq(player.health_component.current_health, 7.0, "Rat, wizard and brute produce 2 damage, not their sum")
	brute.global_position = Vector2(-90, 0)
	await wait_physics_frames(2)
	assert_false(player.touching_enemies.has(brute))
	assert_true(await wait_for_condition(func(): return player.health_component.current_health < 7.0))
	assert_eq(player.health_component.current_health, 6.0, "With brute gone, strongest contact is 1")
	rat.global_position = Vector2(90, 0)
	wizard.global_position = Vector2(0, 90)
	await wait_physics_frames(2)
	assert_eq(player.touching_enemies.size(), 0)
	await wait_physics_frames(35)
	assert_eq(player.health_component.current_health, 6.0, "No lingering damage after every enemy exits")


func test_deterministic_drop_endpoints_and_no_duplicate_death_or_vial() -> void:
	var scene := await load_combat_arena()
	var no_drop := _spawn_native(scene, RAT, Vector2(140, 0))
	no_drop.get_node("VialDropComponent").drop_percent = 0.0
	var death_count := [0]
	no_drop.health_component.died.connect(func(): death_count[0] += 1)
	var no_id := no_drop.get_instance_id()
	seed(3081)
	no_drop.health_component.damage(10.0)
	no_drop.health_component.damage(10.0)
	assert_true(await wait_for_condition(func(): return not is_instance_id_valid(no_id)))
	assert_eq(death_count[0], 1)
	assert_eq(_vials(scene).size(), 0, "0% does not spawn a pickup")

	var guaranteed := _spawn_native(scene, BRUTE, Vector2(-140, 0))
	guaranteed.get_node("VialDropComponent").drop_percent = 1.0
	var guaranteed_count := [0]
	guaranteed.health_component.died.connect(func(): guaranteed_count[0] += 1)
	var guaranteed_id := guaranteed.get_instance_id()
	var point := guaranteed.global_position
	guaranteed.hurtbox_component.apply_hit(60.0)
	guaranteed.hurtbox_component.apply_hit(60.0)
	assert_true(await wait_for_condition(func(): return not is_instance_id_valid(guaranteed_id)))
	assert_eq(guaranteed_count[0], 1)
	var vials := _vials(scene)
	assert_eq(vials.size(), 1, "100% guarantees precisely one vial even with repeated lethal hits")
	if not vials.is_empty():
		assert_eq(vials[0].global_position, point, "Vial drops at defeated enemy position")
	assert_eq(scene.get_node("ExperienceManager").total_experience, 0.0, "Dropping a distant vial is not collecting it")
