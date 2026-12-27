extends "res://test/helpers/weapon_fixture.gd"


func test_live_rat_has_no_idle_death_or_hit_audio_nodes() -> void:
	var scene := await load_combat_arena()
	var rat := spawn_target(scene, scene.get_node("%Player").global_position + Vector2(70, 0))
	assert_null(rat.get_node_or_null("DeathComponent"))
	assert_null(rat.get_node_or_null("HitRandomAudioPlayerComponent"))
	assert_not_null(get_node_or_null("/root/SfxPool"))


func test_rat_death_spawns_a_burst_that_frees_itself() -> void:
	var scene := await load_combat_arena()
	var rat := spawn_target(scene, scene.get_node("%Player").global_position + Vector2(70, 0), 10.0)
	var rat_id := rat.get_instance_id()
	rat.hurtbox_component.apply_hit(10.0)
	assert_true(await wait_for_condition(func(): return not is_instance_id_valid(rat_id)))
	var burst := _death_burst(scene)
	assert_not_null(burst, "Death should spawn a burst on the entities layer")
	var burst_id := burst.get_instance_id()
	assert_true(await wait_for_condition(func(): return not is_instance_id_valid(burst_id), 2.0))
	assert_null(_death_burst(scene), "The death burst should leave the entities layer")


func _death_burst(scene: Node) -> Node:
	for child in scene.get_node("Entites").get_children():
		if child.get_script() != null and str(child.get_script().resource_path).ends_with("death_component.gd"):
			return child
	return null
