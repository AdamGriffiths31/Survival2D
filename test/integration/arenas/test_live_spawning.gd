extends "res://test/helpers/spawning_fixture.gd"
## Ordinary spawning, weighted enemy mixes, scheduled waves and live crowd limits.

const WIZARD := preload("res://scences/game_object/wizard_enemy/wizard_enemy.tscn")
const BRUTE := preload("res://scences/game_object/brute_enemy/brute_enemy.tscn")
const MUMMY := preload("res://scences/game_object/mummy_enemy/mummy_enemy.tscn")
const MIX_SCENES := [RAT, WIZARD, BRUTE, MUMMY]


func _assert_weight_table(manager: Node, weights: Array, label: String) -> void:
	var actual := {}
	for entry: Dictionary in manager.enemy_table.items:
		actual[entry.item.resource_path] = entry.weight
	for idx in MIX_SCENES.size():
		assert_eq(actual.get(MIX_SCENES[idx].resource_path, 0), weights[idx], label)
	assert_eq(manager.enemy_table.weight_sum, 100, label)


func _sample_mix(manager: Node, elapsed: float, weights: Array, speeds: Array, horde := false, samples := 48) -> void:
	var seen := {}
	var all_speeds_correct := true
	var all_types_allowed := true
	# Each draw sees an empty population. This tests actual weighted selection,
	# while a separate case supplies live enemies to exercise the type caps.
	for _i in samples:
		var enemies: Array[Node] = []
		manager.spawn_enemy_at(Vector2(80, 80), elapsed, enemies, horde)
		var enemy := enemies[0] as EnemyBody
		var index := -1
		for i in MIX_SCENES.size():
			if enemy.scene_file_path == MIX_SCENES[i].resource_path:
				index = i
				break
		all_types_allowed = all_types_allowed and index >= 0 and weights[index] > 0
		if index >= 0:
			all_speeds_correct = all_speeds_correct and enemy.velocity_component.max_speed == speeds[index]
			seen[index] = true
		enemy.free()
	var label := "%s at %.1fs" % [manager.get_parent().scene_file_path, elapsed]
	_assert_weight_table(manager, weights, label)
	assert_true(all_types_allowed, "Every actual draw belongs to the eligible enemy mix: " + label)
	assert_true(all_speeds_correct, "Every sampled enemy receives the expected spawn-time speed: " + label)
	for i in weights.size():
		if weights[i] > 0:
			assert_true(seen.has(i), "Seeded draws include each eligible type: " + label)


func test_sun_court_live_mixes_and_spawn_time_speed_ramp() -> void:
	var scene := await _controlled_arena(SUN_COURT)
	var manager := scene.get_node("EnemyManager")
	_sample_mix(manager, 0.0, [100, 0, 0, 0], [40, 60, 25, 42], false, 4)
	_sample_mix(manager, 20.0, [80, 20, 0, 0], [40, 60, 25, 42])
	_sample_mix(manager, 165.0, [45, 35, 20, 0], [53, 73, 40, 42])
	_sample_mix(manager, 299.0, [40, 40, 20, 0], [65, 85, 55, 42])


func test_canyon_live_mixes_speed_ramp_and_wave_wizard_escorts() -> void:
	var scene := await _controlled_arena(EMBER_CANYON)
	var manager := scene.get_node("EnemyManager")
	_sample_mix(manager, 0.0, [100, 0, 0, 0], [40, 60, 25, 42], false, 4)
	_sample_mix(manager, 30.0, [85, 15, 0, 0], [40, 60, 25, 42])
	_sample_mix(manager, 240.0, [65, 25, 10, 0], [53, 73, 40, 42])
	_sample_mix(manager, 240.0, [60, 30, 10, 0], [53, 73, 40, 42], true)
	_sample_mix(manager, 449.0, [55, 30, 15, 0], [65, 85, 55, 42])


func test_crypt_live_mixes_include_mummies_and_keep_their_own_speed() -> void:
	var scene := await _controlled_arena(ROYAL_CRYPT)
	var manager := scene.get_node("EnemyManager")
	_sample_mix(manager, 0.0, [100, 0, 0, 0], [40, 60, 25, 42], false, 4)
	_sample_mix(manager, 30.0, [85, 15, 0, 0], [40, 60, 25, 42])
	_sample_mix(manager, 119.0, [75, 20, 5, 0], [44, 64, 30, 42], false, 64)
	_sample_mix(manager, 315.0, [48, 30, 10, 12], [53, 73, 40, 42])
	_sample_mix(manager, 599.0, [24, 40, 20, 16], [65, 85, 55, 42])


func test_live_crypt_enemies_close_their_type_quotas() -> void:
	var scene := await _controlled_arena(ROYAL_CRYPT)
	var manager := scene.get_node("EnemyManager")
	for pair in [[WIZARD, 12], [BRUTE, 4], [MUMMY, 4]]:
		for _i in pair[1]:
			_enemy_fixture(scene, pair[0], Vector2(80, 80))
	var enemies: Array[Node] = manager.living_enemies()
	assert_eq(manager.count_tough_enemies(), Vector2i(12, 4))
	manager.spawn_enemy_at(Vector2(100, 100), 120.0, enemies, false)
	_assert_weight_table(manager, [100, 0, 0, 0], "All three living-type caps are reached")
	assert_eq(enemies[-1].scene_file_path, RAT.resource_path)


func _assert_offscreen(manager: Node, enemy: EnemyBody, player: Node2D) -> void:
	var viewport := manager.get_viewport()
	var actual_screen_position := viewport.canvas_transform * enemy.global_position
	assert_false(viewport.get_visible_rect().grow(6.0).has_point(actual_screen_position))
	assert_true(enemy.global_position.distance_to(player.global_position) >= 155.0)


func test_sun_court_offscreen_spawn_and_at_cap_recycling_preserve_identity() -> void:
	var scene := await _controlled_arena(SUN_COURT)
	var manager := scene.get_node("EnemyManager")
	var player := scene.get_node("%Player") as Node2D
	var spawned: bool = manager.spawn_or_recycle(player, 0.0, false, Vector2.RIGHT, manager.living_enemies())
	assert_true(spawned, "Ordinary Sun Court radial spawn")
	if not spawned:
		return
	var enemy := manager.living_enemies()[0] as EnemyBody
	_assert_offscreen(manager, enemy, player)
	assert_eq(enemy.velocity_component.max_speed, 40)
	enemy.set_physics_process(false)
	enemy.health_component.damage(3.0)
	enemy.global_position = Vector2(-650, 0)
	var original := enemy.global_position
	var original_id := enemy.get_instance_id()
	enemy.velocity_component.velocity = Vector2(50, 20)
	enemy.velocity = Vector2(50, 20)
	enemy.velocity_component.route_refresh = 1.0
	# Real live population fills the cap, but all except the far damaged rat
	# are on-screen and therefore ineligible for recycling.
	for _i in 89:
		_enemy_fixture(scene, RAT, Vector2(20, 80))
	assert_eq(manager.living_enemies().size(), 90)
	assert_true(manager.spawn_or_recycle(player, 60.0, true, Vector2.RIGHT, manager.living_enemies()))
	assert_eq(manager.living_enemies().size(), 90, "At cap, no extra enemy is created")
	assert_eq(manager.recycled_count, 1)
	assert_eq(enemy.get_instance_id(), original_id)
	assert_ne(enemy.global_position, original)
	_assert_offscreen(manager, enemy, player)
	assert_eq(enemy.scene_file_path, RAT.resource_path)
	assert_eq(enemy.health_component.current_health, 7.0)
	assert_eq(enemy.velocity_component.max_speed, 40, "Recycling retains speed assigned at original spawn")
	assert_eq(enemy.velocity, Vector2.ZERO)
	assert_eq(enemy.velocity_component.velocity, Vector2.ZERO)
	assert_eq(enemy.velocity_component.route_refresh, 0.0)
	enemy.global_position = Vector2(0, 80)
	assert_false(manager.spawn_or_recycle(player, 60.0, true, Vector2.RIGHT, manager.living_enemies()))
	assert_eq(manager.living_enemies().size(), 90)


func _record_arrivals(arena: BoundedArena, output: Array) -> void:
	arena.door_arrival.connect(func(index: int, enemy: Node2D):
		output.append([index, enemy.global_position])
		enemy.set_physics_process(false)
	)


func _check_bounded_regular(scene: Node, times: Array, counts: Array) -> void:
	var manager := scene.get_node("EnemyManager")
	var arena: BoundedArena = manager.bounded_arena
	var arrivals := []
	_record_arrivals(arena, arrivals)
	for idx in times.size():
		var elapsed: float = times[idx]
		_seek(scene, elapsed)
		var before := arrivals.size()
		var regular_doors: Array[int] = arena.active_doors(elapsed)
		assert_eq(regular_doors.size(), counts[idx])
		manager.on_timer_timeout()
		manager.timer.stop()
		assert_eq(arrivals.size(), before + 1, "Real regular timer callback emits one door arrival")
		if arrivals.size() == before + 1:
			var door: int = arrivals[-1][0]
			assert_true(regular_doors.has(door), "Regular unblocked arrival uses an active door")
			assert_true(arena.door_candidates(door).has(arrivals[-1][1]), "Actual enemy position is a candidate")
		_clear_enemies()


func _check_bounded_waves(scene: Node, expected_sizes: Array, expected_doors: Array) -> void:
	var manager := scene.get_node("EnemyManager")
	var arena: BoundedArena = manager.bounded_arena
	var arrivals := []
	_record_arrivals(arena, arrivals)
	var announced: Array[int] = []
	manager.horde_started.connect(func(count: int): announced.append(count))
	for idx in expected_sizes.size():
		var elapsed: float = 30.0 + idx * 60.0
		_seek(scene, elapsed + 0.01)
		var before := arrivals.size()
		manager._process(0.0)
		assert_eq(announced[-1], expected_sizes[idx])
		assert_eq(manager.wave_pending, expected_sizes[idx])
		assert_eq(arena.wave_doors.size(), expected_doors[idx])
		assert_eq(arrivals.size(), before, "Warning delay precedes actual horde arrivals")
		var cohort: Array[int] = arena.wave_doors.duplicate()
		_seek(scene, elapsed + 0.5)
		manager._process(0.0)
		assert_eq(arrivals.size(), before, "No arrival before the 0.8s horde delay")
		var steps := 0
		while manager.wave_pending > 0 and steps < 10:
			_seek(scene, manager.wave_spawn_at + 0.01)
			var group_before := arrivals.size()
			manager._process(0.0)
			assert_true(arrivals.size() - group_before <= 4, "Group is metered to no more than four")
			_clear_enemies()
			steps += 1
		assert_eq(manager.wave_pending, 0)
		assert_eq(arrivals.size() - before, expected_sizes[idx], "All unblocked scheduled members actually arrive")
		var used := {}
		for arrival in arrivals.slice(before):
			var door: int = arrival[0]
			used[door] = true
			assert_true(cohort.has(door) and arena.door_candidates(door).has(arrival[1]))
		assert_eq(used.size(), expected_doors[idx], "The wave uses its complete announced door cohort")
	assert_eq(announced, expected_sizes)


func test_canyon_live_regular_spawn_and_escalating_door_waves() -> void:
	var scene := await _controlled_arena(EMBER_CANYON)
	_check_bounded_regular(scene, [0.1, 30.1, 150.1, 330.1], [1, 2, 3, 4])
	_check_bounded_waves(scene, [16, 18, 20, 22, 24, 26, 30], [2, 2, 3, 3, 3, 4, 4])


func test_crypt_live_regular_spawn_and_escalating_door_waves() -> void:
	var scene := await _controlled_arena(ROYAL_CRYPT)
	_check_bounded_regular(scene, [0.1, 30.1, 180.1, 420.1], [1, 2, 3, 4])
	_check_bounded_waves(scene, [10, 12, 12, 14, 14, 16, 16, 18, 18, 20], [2, 2, 3, 3, 3, 3, 4, 4, 4, 4])


func test_sun_court_actual_scheduled_hordes_leave_rear_lane_open() -> void:
	var scene := await _controlled_arena(SUN_COURT)
	var manager := scene.get_node("EnemyManager")
	var player := scene.get_node("%Player") as Node2D
	var announced: Array[int] = []
	manager.horde_started.connect(func(count: int): announced.append(count))
	var expected_sizes := [12, 12, 14, 16, 18]
	for idx in expected_sizes.size():
		var before: int = manager.horde_arrivals
		_seek(scene, 30.0 + 60.0 * idx + 0.01)
		# The first outdoor wave group arrives at its scheduled time, unlike
		# the delayed bounded door warnings.
		manager._process(0.0)
		var groups := 0
		while true:
			var living: Array[Node] = manager.living_enemies()
			assert_true(living.size() > 0 and living.size() <= 4, "A real outdoor group of at most four arrives")
			for enemy: EnemyBody in living:
				_assert_offscreen(manager, enemy, player)
				var direction := (enemy.global_position - player.global_position).normalized()
				assert_true(direction.dot(manager.wave_heading) >= -0.25, "Outdoor wave preserves the rear escape lane")
			_clear_enemies()
			groups += 1
			if manager.wave_pending <= 0 or groups >= 5:
				break
			_seek(scene, manager.wave_spawn_at + 0.01)
			manager._process(0.0)
		assert_eq(manager.horde_arrivals - before, expected_sizes[idx])
	assert_eq(announced, expected_sizes)


func _check_bounded_regular_cap_and_camped_door(path: String, cap: int) -> void:
	var scene := await _controlled_arena(path)
	var manager := scene.get_node("EnemyManager")
	var arena: BoundedArena = manager.bounded_arena
	var player := scene.get_node("%Player") as Node2D
	var arrivals := []
	_record_arrivals(arena, arrivals)
	_seek(scene, 0.1)
	var primary: int = arena.active_doors(0.1)[0]
	player.global_position = arena.entrance_points[primary]
	manager.on_timer_timeout()
	manager.timer.stop()
	assert_eq(arrivals.size(), 1, "Regular spawn finds another door when the selected one is camped")
	if arrivals.size() != 1:
		return
	assert_ne(arrivals[0][0], primary)
	assert_true(player.global_position.distance_to(arrivals[0][1]) >= 90.0)
	_clear_enemies()
	for _i in cap:
		_enemy_fixture(scene, RAT, Vector2(80, 80))
	assert_eq(manager.living_enemies().size(), cap)
	assert_false(manager.spawn_or_recycle(player, 0.1, false, Vector2.RIGHT, manager.living_enemies()))
	assert_eq(arrivals.size(), 1, "Bounded population cap admits no additional enemies")
	assert_eq(manager.recycled_count, 0, "Bounded crowds are never recycled")
	manager.living_enemies()[0].free()
	assert_true(manager.spawn_or_recycle(player, 0.1, false, Vector2.RIGHT, manager.living_enemies()))
	assert_eq(arrivals.size(), 2, "When a place frees up, a regular enemy arrives")
	assert_eq(manager.living_enemies().size(), cap)


func test_canyon_regular_live_cap_and_camped_door_fallback() -> void:
	await _check_bounded_regular_cap_and_camped_door(EMBER_CANYON, 20)


func test_crypt_regular_live_cap_and_camped_door_fallback() -> void:
	await _check_bounded_regular_cap_and_camped_door(ROYAL_CRYPT, 16)
