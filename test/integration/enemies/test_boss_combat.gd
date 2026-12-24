extends "res://test/helpers/weapon_fixture.gd"

const Colossus = preload("res://scences/game_object/colossus_enemy/colossus_enemy.gd")
const Pharaoh = preload("res://scences/game_object/pharaoh_enemy/pharaoh_enemy.gd")


func _load_boss_at_cutoff(path: String, duration: float) -> Node:
	var scene := await load_scene(path)
	var time_manager = scene.get_node("ArenaTimeManager")
	var enemy_manager = scene.get_node("EnemyManager")
	weapon_controller(scene, "SwordAbilityController").get_node("Timer").stop()
	assert_eq(time_manager.timer.wait_time, duration)
	assert_false(time_manager.spawning_finished)
	assert_false(scene.clearance_active)
	assert_false(enemy_manager.boss_spawned)
	assert_null(enemy_manager.spawn_boss(), "Bosses cannot appear before the ordinary spawn cutoff")
	# Shorten only the fixture clock. Let the real Timer expire and drive the
	# production signal, clearance transition and boss spawn.
	time_manager.timer.start(0.05)
	assert_true(await wait_for_condition(func(): return is_instance_valid(scene.boss), 2.0))
	assert_true(time_manager.spawning_finished)
	assert_true(scene.clearance_active)
	assert_true(enemy_manager.spawning_stopped)
	assert_true(enemy_manager.boss_spawned)
	return scene


func _player(scene: Node) -> CharacterBody2D:
	return scene.get_node("%Player")


func _hp(scene: Node) -> float:
	return _player(scene).health_component.current_health


func _position_combatants(scene: Node, boss_position: Vector2, player_position: Vector2) -> void:
	# Use open corridors in the live arena; eliminate inherited chase momentum.
	var player = _player(scene)
	var boss = scene.boss
	player.global_position = player_position
	player.velocity_component.velocity = Vector2.ZERO
	player.velocity = Vector2.ZERO
	boss.global_position = boss_position
	boss.velocity_component.velocity = Vector2.ZERO
	boss.velocity_component.invalidate_route()
	boss.velocity = Vector2.ZERO


func test_colossus_spawns_once_after_sun_court_timer_expires() -> void:
	var scene := await _load_boss_at_cutoff(SUN_COURT, 300.0)
	var boss = scene.boss
	assert_is(boss, Colossus)
	assert_eq(boss.health_component.max_health, 420.0)
	assert_eq(boss.health_component.current_health, 420.0)
	assert_eq(boss.contact_damage, 3)
	assert_eq(boss.velocity_component.max_speed, 34)
	assert_gt(boss.global_position.distance_to(_player(scene).global_position), 122.0,
		"The initial spawn is safely beyond the slam trigger range")
	assert_null(scene.get_node("EnemyManager").spawn_boss(), "Only one boss can spawn per run")


func test_pharaoh_spawns_once_at_the_north_crypt_entrance_after_cutoff() -> void:
	var scene := await _load_boss_at_cutoff(ROYAL_CRYPT, 600.0)
	var boss = scene.boss
	var crypt := scene.get_node("RoyalCryptArena") as RoyalCryptArena
	assert_is(boss, Pharaoh)
	assert_eq(boss.health_component.max_health, 520.0)
	assert_eq(boss.health_component.current_health, 520.0)
	assert_eq(boss.contact_damage, 2)
	assert_eq(boss.velocity_component.max_speed, 38)
	assert_eq(crypt.last_spawn_door, 0, "The Pharaoh enters through the north door")
	assert_lt(boss.global_position.distance_to(crypt.entrance_points[0]), 60.0)
	assert_null(scene.get_node("EnemyManager").spawn_boss())


func test_colossus_telegraphs_moves_slams_once_and_recovers() -> void:
	var scene := await _load_boss_at_cutoff(SUN_COURT, 300.0)
	var boss = scene.boss
	_position_combatants(scene, Vector2(115, 0), Vector2.ZERO)
	assert_true(await wait_for_condition(func(): return boss.state == Colossus.State.WINDUP, 0.5))
	assert_eq(_hp(scene), 10.0)
	var windup_start: Vector2 = boss.global_position
	await wait_physics_frames(35)
	assert_eq(boss.state, Colossus.State.WINDUP)
	assert_eq(_hp(scene), 10.0, "The telegraph itself never causes slam damage")
	assert_gt(boss.global_position.distance_to(windup_start), 5.0, "The boss keeps moving during windup")
	assert_lt(boss.global_position.distance_to(_player(scene).global_position), windup_start.length())
	assert_lt(boss.velocity.length(), 34.0, "Windup movement is slower than pursuit")
	assert_true(await wait_for_condition(func(): return boss.state == Colossus.State.RECOVERY, 1.1))
	var impact: Vector2 = boss.wave_origin
	assert_eq(_hp(scene), 10.0, "The wave must travel to the player")
	assert_eq(boss.wave_radius, 0.0)
	assert_true(await wait_for_condition(func(): return boss.wave_hit, 0.55))
	assert_eq(_hp(scene), 8.0)
	assert_true(_player(scene).damage_interval_timer.time_left > 0.0)
	var recovery_start: Vector2 = boss.global_position
	await wait_physics_frames(40)
	assert_eq(boss.state, Colossus.State.RECOVERY)
	assert_eq(_hp(scene), 8.0, "One expanding wave deals damage only once")
	assert_eq(boss.wave_origin, impact, "Slam origin remains fixed while the boss moves")
	assert_almost_eq(boss.wave_radius, 104.0, 0.01)
	assert_gt(boss.global_position.distance_to(recovery_start), 4.0, "The boss moves during recovery")
	assert_lt(boss.velocity.length(), 22.1, "Recovery is slower than windup")
	assert_true(await wait_for_condition(func(): return boss.state == Colossus.State.CHASE, 1.5))
	assert_false(_player(scene).damage_interval_timer.time_left > 0.0)
	assert_true(await wait_for_condition(func(): return boss.state == Colossus.State.WINDUP, 0.5))


func test_colossus_slam_can_be_outrun_or_dodged_behind_the_wave() -> void:
	var scene := await _load_boss_at_cutoff(SUN_COURT, 300.0)
	var boss = scene.boss
	_position_combatants(scene, Vector2(115, 0), Vector2.ZERO)
	assert_true(await wait_for_condition(func(): return boss.state == Colossus.State.WINDUP, 0.5))
	_player(scene).global_position = Vector2(-180, 0)
	assert_true(await wait_for_condition(func(): return boss.state == Colossus.State.RECOVERY, 1.5))
	assert_gt(boss.wave_origin.distance_to(_player(scene).global_position), 104.0)
	assert_true(await wait_for_condition(func(): return boss.wave_radius > 82.0, 0.5))
	assert_eq(_hp(scene), 10.0, "A player outside the wave is safe")
	# Enter the already-passed interior, on the side opposite the moving boss.
	_player(scene).global_position = boss.wave_origin + Vector2(45, 0)
	await wait_physics_frames(12)
	assert_almost_eq(boss.wave_radius, 104.0, 0.01)
	assert_false(boss.wave_hit)
	assert_eq(_hp(scene), 10.0, "Crossing behind a passed expanding front is safe")


func test_colossus_slam_respects_the_players_shared_damage_cooldown() -> void:
	var scene := await _load_boss_at_cutoff(SUN_COURT, 300.0)
	var boss = scene.boss
	_position_combatants(scene, Vector2(115, 0), Vector2.ZERO)
	assert_true(await wait_for_condition(func(): return boss.state == Colossus.State.RECOVERY, 1.8))
	assert_true(_player(scene).take_damage(1))
	assert_eq(_hp(scene), 9.0)
	assert_true(await wait_for_condition(func(): return boss.wave_hit, 0.55))
	assert_eq(_hp(scene), 9.0, "The slam cannot bypass a running player damage cooldown")
	await wait_physics_frames(35)
	assert_false(_player(scene).damage_interval_timer.time_left > 0.0)
	assert_eq(_hp(scene), 9.0, "The same wave cannot hit a second time after cooldown expires")


func test_pharaoh_fixed_sigils_telegraph_move_hit_once_and_recover() -> void:
	var scene := await _load_boss_at_cutoff(ROYAL_CRYPT, 600.0)
	var boss = scene.boss
	_position_combatants(scene, Vector2(-210, 170), Vector2(0, 170))
	assert_true(await wait_for_condition(func(): return boss.state == Pharaoh.State.WINDUP, 1.0))
	assert_eq(boss.attack, Pharaoh.Attack.SIGILS)
	assert_eq(boss.cast_count, 1)
	assert_eq(boss.sigils.size(), 3)
	assert_eq(boss.sigils[0], _player(scene).global_position)
	assert_almost_eq(boss.sigils[0].distance_to(boss.sigils[1]), 58.0, 0.01)
	assert_almost_eq(boss.sigils[0].distance_to(boss.sigils[2]), 58.0, 0.01)
	assert_true(boss.is_dangerous_at(boss.sigils[0] + boss.attack_axis * 29.0))
	assert_false(boss.is_dangerous_at(boss.sigils[0] + boss.attack_axis * 30.0))
	var sigils: Array = boss.sigils.duplicate()
	var windup_start: Vector2 = boss.global_position
	await wait_physics_frames(35)
	assert_eq(boss.state, Pharaoh.State.WINDUP)
	assert_eq(_hp(scene), 10.0)
	assert_eq(boss.sigils, sigils, "Fixed floor marks cannot follow the moving boss")
	assert_gt(boss.global_position.distance_to(windup_start), 5.0)
	assert_lt(boss.velocity.length(), 38.0, "Windup movement is slower than pursuit")
	assert_true(await wait_for_condition(func(): return boss.state == Pharaoh.State.RECOVERY, 0.9))
	assert_true(await wait_for_condition(func(): return boss.cast_hit, 0.5))
	assert_eq(_hp(scene), 8.0)
	assert_true(_player(scene).damage_interval_timer.time_left > 0.0)
	var recovery_start: Vector2 = boss.global_position
	await wait_physics_frames(40)
	assert_eq(boss.state, Pharaoh.State.RECOVERY)
	assert_eq(_hp(scene), 8.0, "A lingering sigil only causes one hit")
	assert_eq(boss.sigils, sigils)
	assert_gt(boss.global_position.distance_to(recovery_start), 8.0, "The boss keeps moving during recovery")
	assert_lt(boss.velocity.length(), 38.0, "Recovery movement remains below full pursuit speed")
	assert_true(await wait_for_condition(func(): return boss.state == Pharaoh.State.CHASE, 1.5))
	assert_false(_player(scene).damage_interval_timer.time_left > 0.0)


func test_pharaoh_alternates_sigils_and_royal_cross_with_real_dodges_and_hits() -> void:
	var scene := await _load_boss_at_cutoff(ROYAL_CRYPT, 600.0)
	var boss = scene.boss
	_position_combatants(scene, Vector2(-210, 170), Vector2(0, 170))
	assert_true(await wait_for_condition(func(): return boss.state == Pharaoh.State.WINDUP, 1.0))
	assert_eq(boss.attack, Pharaoh.Attack.SIGILS)
	_player(scene).global_position = Vector2(50, 170)
	assert_false(boss.is_dangerous_at(_player(scene).global_position), "Moving away from marked sigils dodges them")
	assert_true(await wait_for_condition(func(): return boss.state == Pharaoh.State.RECOVERY, 1.4))
	await wait_physics_frames(30)
	assert_false(boss.cast_hit)
	assert_eq(_hp(scene), 10.0)
	assert_true(await wait_for_condition(func(): return boss.state == Pharaoh.State.CHASE, 1.5))
	assert_true(await wait_for_condition(func(): return boss.state == Pharaoh.State.WINDUP, 1.0))
	assert_eq(boss.attack, Pharaoh.Attack.CROSS, "The second cast alternates to the royal cross")
	assert_eq(boss.cast_count, 2)
	var anchor: Vector2 = boss.attack_origin
	var axis: Vector2 = boss.attack_axis
	assert_true(boss.is_dangerous_at(anchor + axis * 163.0))
	assert_false(boss.is_dangerous_at(anchor + axis * 165.0))
	assert_true(boss.is_dangerous_at(anchor + axis * 75.0 + axis.orthogonal() * 13.0))
	assert_false(boss.is_dangerous_at(anchor + axis * 75.0 + axis.orthogonal() * 14.0))
	assert_true(boss.is_dangerous_at(anchor + axis.orthogonal() * 100.0), "The second cross arm is dangerous")
	var safe_point := anchor + axis * 80.0 + axis.orthogonal() * 40.0
	_player(scene).global_position = safe_point
	assert_false(boss.is_dangerous_at(safe_point))
	var windup_start: Vector2 = boss.global_position
	assert_true(await wait_for_condition(func(): return boss.state == Pharaoh.State.RECOVERY, 1.4))
	assert_gt(boss.global_position.distance_to(windup_start), 10.0)
	assert_eq(boss.attack_origin, anchor)
	assert_eq(boss.attack_axis, axis, "Cross orientation stays anchored during windup")
	await wait_physics_frames(8)
	assert_eq(_hp(scene), 10.0, "A player between the cross arms remains safe")
	assert_false(boss.cast_hit)
	# Enter one active strip while its hit window is still open.
	_player(scene).global_position = anchor + axis * 90.0
	assert_true(boss.is_dangerous_at(_player(scene).global_position))
	assert_true(await wait_for_condition(func(): return boss.cast_hit, 0.2))
	assert_eq(_hp(scene), 8.0, "The active strip causes a real two-heart hit")
	await wait_physics_frames(35)
	assert_eq(_hp(scene), 8.0, "The active cast never causes duplicate damage")


func test_colossus_hurtbox_damage_and_lethal_death_are_emitted_once() -> void:
	var scene := await _load_boss_at_cutoff(SUN_COURT, 300.0)
	var boss = scene.boss
	var boss_id: int = boss.get_instance_id()
	var deaths: Array[int] = []
	boss.health_component.died.connect(func(): deaths.append(1))
	boss.hurtbox_component.apply_hit(419.0)
	assert_eq(boss.health_component.current_health, 1.0)
	assert_true(boss.is_alive())
	boss.hurtbox_component.apply_hit(1.0)
	boss.hurtbox_component.apply_hit(1.0)
	assert_false(boss.is_alive())
	assert_true(await wait_for_condition(func(): return not is_instance_id_valid(boss_id), 0.5))
	assert_eq(deaths.size(), 1)


func test_pharaoh_hurtbox_damage_and_lethal_death_are_emitted_once() -> void:
	var scene := await _load_boss_at_cutoff(ROYAL_CRYPT, 600.0)
	var boss = scene.boss
	var boss_id: int = boss.get_instance_id()
	var deaths: Array[int] = []
	boss.health_component.died.connect(func(): deaths.append(1))
	boss.hurtbox_component.apply_hit(519.0)
	assert_eq(boss.health_component.current_health, 1.0)
	assert_true(boss.is_alive())
	boss.hurtbox_component.apply_hit(1.0)
	boss.hurtbox_component.apply_hit(1.0)
	assert_false(boss.is_alive())
	assert_true(await wait_for_condition(func(): return not is_instance_id_valid(boss_id), 0.5))
	assert_eq(deaths.size(), 1)

func test_pharaoh_attacks_respect_shared_cooldown_and_cross_hit_window() -> void:
	var scene := await _load_boss_at_cutoff(ROYAL_CRYPT, 600.0)
	var boss = scene.boss
	_position_combatants(scene, Vector2(-210, 170), Vector2(0, 170))
	assert_true(await wait_for_condition(func(): return boss.state == Pharaoh.State.RECOVERY, 2.2))
	assert_eq(boss.attack, Pharaoh.Attack.SIGILS)
	assert_true(_player(scene).take_damage(1))
	assert_true(await wait_for_condition(func(): return boss.cast_hit, 0.2))
	assert_eq(_hp(scene), 9.0, "Sigils cannot bypass the player's active damage cooldown")
	await wait_physics_frames(35)
	assert_false(_player(scene).damage_interval_timer.time_left > 0.0)
	assert_eq(_hp(scene), 9.0)
	_player(scene).global_position = Vector2(50, 170)
	assert_true(await wait_for_condition(func(): return boss.state == Pharaoh.State.CHASE, 1.5))
	assert_true(await wait_for_condition(func(): return boss.state == Pharaoh.State.WINDUP, 1.0))
	assert_eq(boss.attack, Pharaoh.Attack.CROSS)
	var anchor: Vector2 = boss.attack_origin
	var axis: Vector2 = boss.attack_axis
	_player(scene).global_position = anchor + axis * 100.0 + axis.orthogonal() * 40.0
	assert_true(await wait_for_condition(func(): return boss.state == Pharaoh.State.RECOVERY, 1.4))
	assert_true(await wait_for_condition(func(): return boss.phase_time > 0.36, 0.5))
	assert_false(boss.cast_hit)
	assert_eq(_hp(scene), 9.0, "Dodging between the arms for the entire hit window avoids damage")
	_player(scene).global_position = anchor + axis * 120.0
	assert_true(boss.is_dangerous_at(_player(scene).global_position))
	await wait_physics_frames(12)
	assert_false(boss.cast_hit, "Entering an expired strip cannot trigger a late attack")
	assert_eq(_hp(scene), 9.0)
