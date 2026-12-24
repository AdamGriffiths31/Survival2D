extends "res://test/helpers/weapon_fixture.gd"
## Exercise the actual timer, EnemyManager and result transitions. Enemy attacks
## are stopped in these fixtures so only the run-completion gates determine outcomes.

const MUMMY := preload("res://scences/game_object/mummy_enemy/mummy_enemy.tscn")
const COLOSSUS_PATH := "res://scences/game_object/colossus_enemy/colossus_enemy.tscn"
const PHARAOH_PATH := "res://scences/game_object/pharaoh_enemy/pharaoh_enemy.tscn"


func _load_quiet_run(path: String) -> Node:
	var scene := await load_scene(path)
	var enemies := scene.get_node("EnemyManager")
	# Keep the ordinary spawner armed until the real arena cutoff, but
	# prevent uncontrolled arrivals in these deterministic end-state tests.
	enemies.timer.start(100.0)
	enemies.wave_index = enemies.pacing.WAVE_TIMES.size()
	enemies.wraith_spawn_at = INF
	weapon_controller(scene, "SwordAbilityController").get_node("Timer").stop()
	return scene


func _expire_run(scene: Node) -> void:
	var time := scene.get_node("ArenaTimeManager")
	var enemies := scene.get_node("EnemyManager")
	assert_false(scene.clearance_active)
	assert_false(enemies.spawning_stopped)
	assert_false(enemies.timer.is_stopped())
	var duration: float = time.timer.wait_time
	enemies.wave_pending = 7
	enemies.wave_spawn_at = INF
	# Schedule actual timeout in a few frames while retaining the arena's
	# configured duration for clearance logic and result time.
	time.timer.start(0.06)
	time.timer.wait_time = duration
	assert_lt(time.timer.time_left, 0.1)
	assert_true(await wait_for_condition(func(): return scene.clearance_active, 1.0),
		"Timer expiry must enter clearance")
	assert_true(time.spawning_finished)
	assert_true(time.timer.is_stopped())
	assert_true(enemies.spawning_stopped)
	assert_true(enemies.timer.is_stopped())
	assert_eq(enemies.wave_pending, 0, "Cutoff must discard pending ordinary waves")
	assert_false(scene.run_finished, "A run must not win merely because the timer expired")


func _await_boss(scene: Node, path: String) -> EnemyBody:
	assert_true(await wait_for_condition(func(): return scene.boss_arrived, 2.0),
		"Clearance must spawn the arena boss")
	assert_true(scene.get_node("EnemyManager").boss_spawned)
	var boss: EnemyBody = scene.boss
	assert_not_null(boss)
	if not is_instance_valid(boss):
		return null
	assert_eq(boss.scene_file_path, path)
	assert_true(boss.is_alive())
	boss.set_physics_process(false)
	return boss


func _await_result(scene: Node, defeat: bool) -> CanvasLayer:
	assert_true(await wait_for_condition(func(): return scene.run_finished, 1.0))
	var result := scene.get_node_or_null("EndScreen") as CanvasLayer
	assert_not_null(result)
	if not is_instance_valid(result):
		return null
	assert_eq(result.defeat, defeat)
	assert_eq(result.get_node("%RestartButton").text, "Try again" if defeat else "Play again")
	assert_true(get_tree().paused)
	assert_true(scene.get_node("EnemyManager").spawning_stopped)
	assert_true(scene.get_node("UpgradeManager").run_ended)
	return result


func _restart_and_assert_fresh(scene: Node, result: CanvasLayer, duration: float) -> Node:
	var path := scene.scene_file_path
	var old_id := scene.get_instance_id()
	result.get_node("%RestartButton").pressed.emit()
	assert_true(await wait_for_condition(func():
		var active := get_tree().current_scene
		return is_instance_valid(active) and active.scene_file_path == path and active.get_instance_id() != old_id and not SceneRouter.is_busy(),
		5.0), "Restart button must load a fresh instance of the same arena")
	var fresh := get_tree().current_scene
	assert_not_null(fresh)
	if not is_instance_valid(fresh) or fresh.get_instance_id() == old_id:
		return null
	assert_false(is_instance_id_valid(old_id))
	assert_false(get_tree().paused)
	assert_false(fresh.run_finished)
	assert_false(fresh.clearance_active)
	assert_false(fresh.boss_arrived)
	assert_null(fresh.get_node_or_null("EndScreen"))
	assert_eq(fresh.get_node("%Player").health_component.current_health, 10.0)
	var timer := fresh.get_node("ArenaTimeManager")
	assert_almost_eq(timer.timer.wait_time, duration, 0.001)
	assert_false(timer.timer.is_stopped())
	assert_between(timer.timer.time_left, duration - 0.5, duration)
	assert_false(timer.spawning_finished)
	assert_eq(timer.overtime_elapsed, 0.0)
	var enemies := fresh.get_node("EnemyManager")
	assert_false(enemies.spawning_stopped)
	assert_false(enemies.timer.is_stopped())
	assert_false(enemies.final_horde_started)
	assert_eq(enemies.final_horde_spawned, 0)
	assert_eq(enemies.living_enemies().size(), 0)
	var xp := fresh.get_node("ExperienceManager")
	assert_eq(xp.current_level, 0)
	assert_eq(xp.current_experience, 0)
	assert_eq(xp.total_experience, 0.0)
	assert_eq(xp.target_experience, 1)
	var upgrades := fresh.get_node("UpgradeManager")
	assert_eq(upgrades.current_upgrades.size(), 0)
	assert_eq(upgrades.pending_levels, 0)
	assert_false(upgrades.run_ended)
	return fresh


func _earn_one_upgrade(scene: Node) -> void:
	var xp := scene.get_node("ExperienceManager")
	xp.increment_experience(2.0)
	var screen := await wait_for_upgrade(scene)
	assert_not_null(screen)
	if not is_instance_valid(screen):
		return
	var cards := screen.get_node("%CardContainer").get_children()
	cards[0].select_card()
	var manager := scene.get_node("UpgradeManager")
	assert_true(await wait_for_condition(func(): return manager.active_screen == null and not get_tree().paused))
	assert_eq(xp.current_level, 1)
	assert_eq(xp.total_experience, 2.0)
	assert_eq(manager.current_upgrades.size(), 1)
	weapon_controller(scene, "SwordAbilityController").get_node("Timer").stop()


func test_sun_court_cutoff_requires_real_colossus_defeat_and_restart_is_fresh() -> void:
	var scene := await _load_quiet_run(SUN_COURT)
	await _earn_one_upgrade(scene)
	var ordinary := spawn_target(scene, Vector2(100, 40), 20.0)
	await _expire_run(scene)
	var boss := await _await_boss(scene, COLOSSUS_PATH)
	if not is_instance_valid(boss):
		return
	ordinary.health_component.damage(ordinary.health_component.current_health)
	await wait_idle_frames(3)
	assert_false(scene.run_finished, "A living Colossus prevents victory even without ordinary enemies")
	assert_true(boss.is_alive())
	boss.health_component.damage(boss.health_component.current_health)
	var result := await _await_result(scene, false)
	if not is_instance_valid(result):
		return
	assert_gte(result.elapsed_seconds, 300)
	assert_eq(result.run_level, 1)
	assert_eq(result.total_xp, 2)
	await _restart_and_assert_fresh(scene, result, 300.0)


func test_royal_crypt_cutoff_requires_revenant_and_all_enemies_including_mummy_pile() -> void:
	var scene := await _load_quiet_run(ROYAL_CRYPT)
	var ordinary := spawn_target(scene, Vector2(85, 150), 10.0)
	var mummy := spawn_target(scene, Vector2(-90, 150), 40.0, MUMMY)
	await _expire_run(scene)
	var boss := await _await_boss(scene, PHARAOH_PATH)
	if not is_instance_valid(boss):
		return
	boss.health_component.damage(boss.health_component.current_health)
	await wait_idle_frames(3)
	assert_false(scene.run_finished, "Remaining ordinary enemies must keep clearance active")
	ordinary.health_component.damage(ordinary.health_component.current_health)
	mummy.health_component.damage(mummy.health_component.current_health)
	assert_eq(mummy.health_component.current_health, 0.0)
	assert_true(mummy.is_alive(), "Pending first collapse is still living before the deferred callback")
	assert_true(scene.get_node("EnemyManager").has_living_enemies())
	await wait_idle_frames(3)
	assert_true(mummy.reforming)
	assert_eq(mummy.health_component.current_health, 6.0)
	assert_false(scene.run_finished, "A vulnerable mummy pile must prevent victory")
	assert_true(scene.get_node("EnemyManager").has_living_enemies())
	mummy.health_component.damage(mummy.health_component.current_health)
	var result := await _await_result(scene, false)
	if is_instance_valid(result):
		assert_gte(result.elapsed_seconds, 600)


func test_canyon_requires_final_horde_delivery_and_last_enemy_defeat() -> void:
	var scene := await _load_quiet_run(EMBER_CANYON)
	var enemies := scene.get_node("EnemyManager")
	assert_eq(enemies.final_horde_size, 200)
	# Delivery of all 200 is covered by the dedicated spawning suite. Two
	# real arrivals keep completion-gate coverage fast and deterministic.
	enemies.final_horde_size = 2
	var ordinary := spawn_target(scene, Vector2(80, -72), 10.0)
	await _expire_run(scene)
	assert_true(enemies.final_horde_started)
	assert_eq(enemies.final_horde_remaining, 2)
	assert_false(scene.boss_arrived)
	assert_false(enemies.boss_spawned)
	ordinary.health_component.damage(ordinary.health_component.current_health)
	await wait_idle_frames(3)
	assert_false(enemies.has_living_enemies())
	assert_false(scene.run_finished, "An empty arena must wait for the pending final horde")
	assert_false(enemies.final_horde_complete())
	assert_true(await wait_for_condition(func(): return enemies.final_horde_complete(), 3.0))
	assert_eq(enemies.final_horde_spawned, 2)
	assert_false(enemies.final_horde_active)
	var final_enemies: Array[Node] = enemies.living_enemies()
	assert_eq(final_enemies.size(), 2)
	assert_false(scene.run_finished, "A delivered but undefeated horde must prevent victory")
	if final_enemies.size() != 2:
		return
	for enemy in final_enemies:
		enemy.set_physics_process(false)
	final_enemies[0].health_component.damage(final_enemies[0].health_component.current_health)
	await wait_idle_frames(3)
	assert_false(scene.run_finished, "The final surviving enemy must prevent victory")
	final_enemies[1].health_component.damage(final_enemies[1].health_component.current_health)
	var result := await _await_result(scene, false)
	if is_instance_valid(result):
		assert_gte(result.elapsed_seconds, 450)


func test_canyon_player_death_cancels_active_final_horde_and_restart_is_fresh() -> void:
	var scene := await _load_quiet_run(EMBER_CANYON)
	await _earn_one_upgrade(scene)
	var enemies := scene.get_node("EnemyManager")
	await _expire_run(scene)
	assert_true(enemies.final_horde_active)
	assert_eq(enemies.final_horde_remaining, 200)
	var player := scene.get_node("%Player")
	player.health_component.damage(player.health_component.current_health)
	var result := await _await_result(scene, true)
	assert_false(enemies.final_horde_active)
	assert_false(enemies.final_horde_complete())
	assert_true(enemies.timer.is_stopped())
	if not is_instance_valid(result):
		return
	assert_eq(result.run_level, 1)
	assert_eq(result.total_xp, 2)
	await _restart_and_assert_fresh(scene, result, 450.0)


func test_simultaneous_lethal_hits_prioritize_defeat_over_victory() -> void:
	var scene := await _load_quiet_run(SUN_COURT)
	await _expire_run(scene)
	var boss := await _await_boss(scene, COLOSSUS_PATH)
	if not is_instance_valid(boss):
		return
	var player := scene.get_node("%Player")
	boss.health_component.damage(boss.health_component.current_health)
	player.health_component.damage(player.health_component.current_health)
	await _await_result(scene, true)
