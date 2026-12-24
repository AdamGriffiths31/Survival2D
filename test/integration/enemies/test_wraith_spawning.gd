extends "res://test/helpers/spawning_fixture.gd"
## Rare Wraith arrivals, death-driven repeat intervals and ordinary cutoff.

const WRAITH := preload("res://scences/game_object/wraith_enemy/wraith_enemy.tscn")


func _wraiths(manager: Node) -> Array:
	return manager.living_enemies().filter(func(enemy): return enemy.scene_file_path == WRAITH.resource_path)


func _simulate_elapsed_without_scheduled_waves(scene: Node, elapsed: float) -> void:
	_seek(scene, elapsed)
	var manager := scene.get_node("EnemyManager")
	# The earlier scheduled waves were exercised in separate cases; advance
	# their index to the matching milestone so this tests just Wraith scheduling.
	while manager.wave_index < manager.pacing.WAVE_TIMES.size() and manager.pacing.WAVE_TIMES[manager.wave_index] <= elapsed:
		manager.wave_index += 1
	manager._process(0.0)


func _check_wraith_schedule(path: String, first_range: Vector2, repeat_range: Vector2) -> void:
	var scene := await _controlled_arena(path)
	var manager := scene.get_node("EnemyManager")
	var time := scene.get_node("ArenaTimeManager")
	var player := scene.get_node("%Player") as Node2D
	var first: float = manager.wraith_spawn_at
	assert_true(first >= first_range.x and first <= first_range.y)
	_simulate_elapsed_without_scheduled_waves(scene, first - 0.1)
	assert_eq(_wraiths(manager).size(), 0)
	_simulate_elapsed_without_scheduled_waves(scene, first + 0.01)
	if _wraiths(manager).is_empty():
		# The production spawner retries in one second when all valid spawn
		# locations are blocked. Preserve that actual schedule.
		_simulate_elapsed_without_scheduled_waves(scene, manager.wraith_spawn_at + 0.01)
	assert_eq(_wraiths(manager).size(), 1)
	if _wraiths(manager).size() != 1:
		return
	var wraith := _wraiths(manager)[0] as EnemyBody
	wraith.set_physics_process(false)
	assert_eq(wraith.velocity_component.max_speed, 105)
	assert_eq(manager.wraith_spawn_at, INF)
	var first_id := wraith.get_instance_id()
	_simulate_elapsed_without_scheduled_waves(scene, first + 5.0)
	assert_eq(_wraiths(manager).size(), 1)
	assert_eq(_wraiths(manager)[0].get_instance_id(), first_id)
	var death_time: float = time.get_time_elapsed()
	wraith.health_component.damage(wraith.health_component.current_health)
	await wait_idle_frames(3)
	assert_eq(_wraiths(manager).size(), 0)
	var next: float = manager.wraith_spawn_at
	assert_true(next - death_time >= repeat_range.x and next - death_time <= repeat_range.y)
	_simulate_elapsed_without_scheduled_waves(scene, next - 0.1)
	assert_eq(_wraiths(manager).size(), 0)
	_simulate_elapsed_without_scheduled_waves(scene, next + 0.01)
	if _wraiths(manager).is_empty():
		_simulate_elapsed_without_scheduled_waves(scene, manager.wraith_spawn_at + 0.01)
	assert_eq(_wraiths(manager).size(), 1)
	if _wraiths(manager).size() != 1:
		return
	var second := _wraiths(manager)[0] as EnemyBody
	assert_ne(second.get_instance_id(), first_id)
	second.health_component.damage(second.health_component.current_health)
	await wait_idle_frames(3)
	assert_eq(_wraiths(manager).size(), 0)
	# The repeat is due well before cutoff, but the ordinary spawn gate must
	# reject calls at the full duration even while the manager is not stopped.
	var duration: float = time.timer.wait_time
	assert_true(manager.wraith_spawn_at < duration)
	assert_false(manager.spawn_or_recycle(player, duration, false, Vector2.RIGHT, manager.living_enemies()))
	manager.try_spawn_wraith(player, duration)
	assert_eq(_wraiths(manager).size(), 0)
	manager.stop_spawning()
	manager.try_spawn_wraith(player, duration - 0.1)
	manager.on_timer_timeout()
	assert_eq(_wraiths(manager).size(), 0)
	assert_eq(manager.living_enemies().size(), 0)
	assert_true(manager.timer.is_stopped())


func test_sun_wraith_schedule_uses_live_spawn_death_and_cutoff() -> void:
	await _check_wraith_schedule(SUN_COURT, Vector2(45, 60), Vector2(18, 30))


func test_canyon_wraith_schedule_uses_live_spawn_death_and_cutoff() -> void:
	await _check_wraith_schedule(EMBER_CANYON, Vector2(90, 120), Vector2(30, 45))


func test_crypt_wraith_schedule_uses_live_spawn_death_and_cutoff() -> void:
	await _check_wraith_schedule(ROYAL_CRYPT, Vector2(120, 150), Vector2(42, 60))
