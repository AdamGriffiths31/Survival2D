extends "res://test/helpers/spawning_fixture.gd"
## Canyon's finite finale: retry blocked doors and keep the live crowd bounded.


func test_canyon_full_finale_retries_blocked_doors_and_respects_live_cap() -> void:
	var scene := await _controlled_arena(EMBER_CANYON)
	var manager := scene.get_node("EnemyManager")
	var time := scene.get_node("ArenaTimeManager")
	var arena: BoundedArena = manager.bounded_arena
	var player := scene.get_node("%Player") as Node2D
	var announced: Array[int] = []
	manager.horde_started.connect(func(count: int): announced.append(count))
	# Every valid candidate has a real stationary blocker.
	for door in arena.entrance_points.size():
		for point in arena.door_candidates(door):
			_enemy_fixture(scene, RAT, point)
	time.timer.stop()
	time.on_timeout()
	assert_true(manager.spawning_stopped)
	assert_true(manager.final_horde_active)
	assert_eq(announced, [200])
	assert_eq(manager.final_horde_remaining, 200)
	assert_eq(arena.wave_doors.size(), 4)
	_seek(scene, manager.final_horde_next - 0.05)
	manager._process(0.0)
	assert_eq(manager.final_horde_spawned, 0)
	_seek(scene, manager.final_horde_next + 0.01)
	manager._process(0.0)
	assert_eq(manager.final_horde_spawned, 0, "Blocked doors do not consume finale quota")
	assert_eq(manager.final_horde_remaining, 200)
	_clear_enemies()
	var arrivals := []
	arena.door_arrival.connect(func(index: int, enemy: Node2D):
		arrivals.append([index, enemy.global_position])
		# Keep each real arrival alive away from the entrance to model a crowd
		# accumulating without leaving stationary enemies in every doorway.
		enemy.set_physics_process(false)
		enemy.global_position = Vector2(0, -128)
	)
	# Deliver 140 actual enemies, retaining them in the live population.
	for _i in 35:
		_seek(scene, manager.final_horde_next + 0.01)
		manager._process(0.0)
	assert_eq(arrivals.size(), 140)
	assert_eq(manager.living_enemies().size(), 140)
	assert_eq(manager.final_horde_remaining, 60)
	_seek(scene, manager.final_horde_next + 0.01)
	manager._process(0.0)
	assert_eq(arrivals.size(), 140, "Full live cap suspends delivery")
	assert_eq(manager.final_horde_remaining, 60)
	for i in 3:
		manager.living_enemies()[0].free()
	_seek(scene, manager.final_horde_next + 0.01)
	manager._process(0.0)
	assert_eq(arrivals.size(), 143, "Partial capacity admits only three of four")
	assert_eq(manager.living_enemies().size(), 140)
	assert_eq(manager.final_horde_remaining, 57)
	for i in 100:
		manager.living_enemies()[0].free()
	for _i in 15:
		_seek(scene, manager.final_horde_next + 0.01)
		manager._process(0.0)
	assert_eq(arrivals.size(), 200)
	assert_eq(manager.final_horde_spawned, 200)
	assert_eq(manager.final_horde_remaining, 0)
	assert_true(manager.final_horde_complete())
	assert_false(manager.final_horde_active)
	assert_eq(manager.living_enemies().size(), 97)
	var doors := {}
	var valid_candidates := true
	for arrival in arrivals:
		var index: int = arrival[0]
		doors[index] = true
		valid_candidates = valid_candidates and arena.door_candidates(index).has(arrival[1])
	assert_eq(doors.size(), 4, "All entrances deliver enemies across the real 200-member finale")
	assert_true(valid_candidates)
	manager.start_final_horde()
	_seek(scene, manager.final_horde_next + 1.0)
	manager._process(0.0)
	manager.on_timer_timeout()
	assert_eq(arrivals.size(), 200, "Finale cannot restart or exceed its finite quota")
	assert_eq(announced, [200])
	assert_false(manager.spawn_or_recycle(player, 450.0, false, Vector2.RIGHT, manager.living_enemies()))
