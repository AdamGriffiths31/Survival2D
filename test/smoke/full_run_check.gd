extends SceneTree
## Seeded smoke runs use ordinary game time, spawning, physics and keyboard input.
## A natural defeat is valid; a victory must satisfy the real clearance gates.

const MENU := "res://scences/ui/start_menu.tscn"
const STAGES := {
	"sun": ["res://scences/main/main.tscn", 300.0, "desert_button"],
	"canyon": ["res://scences/main/ember_canyon_main.tscn", 450.0, "canyon_button"],
	"crypt": ["res://scences/main/royal_crypt_main.tscn", 600.0, "crypt_button"],
}
const RUN_SEED := 1001
const MOVE_ACTIONS := ["move_left", "move_right", "move_up", "move_down"]

var arena := ""
var last_direction := Vector2.RIGHT
var spawned := 0
var peak_enemies := 0
var chosen: Array[String] = []
var player_died := false
var observed_screen := 0


func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--arena="):
			arena = argument.get_slice("=", 1)
	call_deferred("run")


func fail(reason: String) -> void:
	steer(Vector2.ZERO)
	printerr("FULL_RUN_FAILED ", arena, ": ", reason)
	quit(1)


func wait_for_scene(path: String) -> bool:
	# Threaded stage loading uses real time even under a fixed FPS.
	var deadline := Time.get_ticks_msec() + 10000
	while Time.get_ticks_msec() < deadline:
		if is_instance_valid(current_scene) and current_scene.scene_file_path == path:
			for _i in 3:
				await process_frame
			return true
		await process_frame
	return false


func tap_key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	root.push_input(event)
	await process_frame
	event.pressed = false
	root.push_input(event)
	await process_frame


func steer(direction: Vector2) -> void:
	for action in MOVE_ACTIONS:
		Input.action_release(action)
	if direction.x > 0.05:
		Input.action_press("move_right", direction.x)
	if direction.x < -0.05:
		Input.action_press("move_left", -direction.x)
	if direction.y > 0.05:
		Input.action_press("move_down", direction.y)
	if direction.y < -0.05:
		Input.action_press("move_up", -direction.y)


func score_upgrade(title: String) -> int:
	var name := title.to_lower()
	if "lightning staff" in name: return 110
	if "lightning" in name or "chain" in name: return 95
	if "axe" in name and not "damage" in name: return 91
	if "overcharge" in name or "static field" in name: return 88
	if "speed" in name or "movement" in name: return 80
	if "sword" in name or "crescent" in name or "duelist" in name: return 78
	if "ballista" in name: return 55
	return 64


func choose_upgrade(manager: Node) -> void:
	var screen = manager.active_screen
	if not is_instance_valid(screen) or screen.closing:
		return
	var cards = screen.card_container.get_children()
	if cards.is_empty() or cards[0].disabled:
		return
	var best := 0
	for index in range(1, cards.size()):
		if score_upgrade(cards[index].name_label.text) > score_upgrade(cards[best].name_label.text):
			best = index
	if screen.get_instance_id() != observed_screen:
		observed_screen = screen.get_instance_id()
		# Record the real selection signal after the card animation, not a
		# guessed success immediately after input.
		screen.upgrade_selected.connect(record_upgrade, CONNECT_ONE_SHOT)
	await tap_key(KEY_1 if best == 0 else KEY_2)


func record_upgrade(upgrade: AbilityUpgrade) -> void:
	chosen.append(upgrade.name)


func choose_direction(player: CharacterBody2D, main: Node) -> Vector2:
	# Look ahead in candidate directions, favour space around pursuing
	# enemies, follow collectible XP, and avoid the actual arena geometry.
	var origin := player.global_position
	var threats: Array[Vector2] = []
	var nearest_enemy := origin
	var nearest := INF
	for enemy in get_nodes_in_group("enemy"):
		if not enemy.is_alive():
			continue
		var distance: float = origin.distance_to(enemy.global_position)
		if distance < nearest:
			nearest = distance
			nearest_enemy = enemy.global_position
		if distance < 260.0:
			threats.append(enemy.global_position + enemy.velocity * 0.35)
	var xp_point := origin
	var xp_distance := INF
	for entity in main.get_node("Entites").get_children():
		if entity.scene_file_path.ends_with("/experience_vial.tscn") and not entity.collecting:
			var distance: float = origin.distance_to(entity.global_position)
			if distance < xp_distance:
				xp_distance = distance
				xp_point = entity.global_position
	var space := player.get_world_2d().direct_space_state
	var footprint := CircleShape2D.new()
	footprint.radius = 9.0
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = footprint
	query.collision_mask = 1
	var best := last_direction
	var best_score := -INF
	for index in 16:
		var direction := Vector2.RIGHT.rotated(index * TAU / 16.0)
		var destination := origin + direction * clampf(player.velocity_component.max_speed * 0.52, 45.0, 78.0)
		var ray := PhysicsRayQueryParameters2D.create(origin, destination, 1)
		if not space.intersect_ray(ray).is_empty():
			continue
		query.transform = Transform2D(0, destination)
		if not space.intersect_shape(query, 1).is_empty():
			continue
		var closest := 240.0
		var risk := 0.0
		for threat in threats:
			var distance := destination.distance_to(threat)
			closest = minf(closest, distance)
			risk += maxf(0.0, 50.0 - distance) * 1.5
		var score := minf(closest, 100.0) * 1.4 - risk * 2.0
		if xp_distance < 230.0:
			score += (xp_distance - destination.distance_to(xp_point)) * 1.15
		elif nearest < 400.0:
			score -= absf(destination.distance_to(nearest_enemy) - 90.0) * 0.7
		else:
			score -= destination.length() * 0.08
		score += direction.dot(last_direction) * 9.0
		if score > best_score:
			best_score = score
			best = direction
	return best


func deploy(player: CharacterBody2D, controller_name: String, shortcut: Key) -> void:
	var controller := player.get_node_or_null("Abilities/" + controller_name)
	if controller == null or not controller.can_open() or paused:
		return
	for index in 8:
		var point := player.global_position + Vector2.RIGHT.rotated(index * TAU / 8.0) * 48.0
		if not controller.can_place(point):
			continue
		if not controller.aiming:
			await tap_key(shortcut)
		if not is_instance_valid(controller) or paused:
			return
		# Direct user click in viewport coordinates; no gameplay method is called.
		var event := InputEventMouseButton.new()
		event.position = root.canvas_transform * point
		event.global_position = event.position
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = true
		root.push_input(event, true)
		await process_frame
		event.pressed = false
		root.push_input(event, true)
		await process_frame
		return


func count_spawn(node: Node) -> void:
	if node.is_in_group("enemy"):
		spawned += 1


func run() -> void:
	if not STAGES.has(arena):
		fail("expected --arena=sun|canyon|crypt")
		return
	seed(RUN_SEED)
	var stage: Array = STAGES[arena]
	if change_scene_to_file(MENU) != OK or not await wait_for_scene(MENU):
		fail("could not load menu")
		return
	current_scene.start_button.pressed.emit()
	current_scene.get(stage[2]).pressed.emit()
	if not await wait_for_scene(stage[0]):
		fail("could not load arena")
		return
	var main := current_scene
	var manager := main.get_node("UpgradeManager")
	var enemies := main.get_node("EnemyManager")
	var xp := main.get_node("ExperienceManager")
	var timer := main.get_node("ArenaTimeManager")
	var player := get_first_node_in_group("player") as CharacterBody2D
	var duration: float = stage[1]
	if player == null or not is_equal_approx(timer.timer.wait_time, duration):
		fail("incorrect stage initialization")
		return
	player.health_component.died.connect(func(): player_died = true)
	spawned = get_nodes_in_group("enemy").size()
	main.get_node("Entites").child_entered_tree.connect(count_spawn)
	var wall_start := Time.get_ticks_msec()
	var frame_budget := int((duration + 240.0) * 60.0)
	for frame in frame_budget:
		if main.run_finished:
			break
		var elapsed: float = timer.get_time_elapsed()
		if elapsed > duration + 180.0 or Time.get_ticks_msec() - wall_start > 90000:
			break
		if paused:
			steer(Vector2.ZERO)
			if manager.active_screen != null and frame % 6 == 0:
				await choose_upgrade(manager)
		elif is_instance_valid(player):
			if frame % 9 == 0:
				last_direction = choose_direction(player, main)
				steer(last_direction)
			if frame % 120 == 0:
				await deploy(player, "BallistaController", KEY_Q)
				if is_instance_valid(player) and not main.run_finished:
					await deploy(player, "ObeliskController", KEY_E)
		peak_enemies = maxi(peak_enemies, get_nodes_in_group("enemy").size())
		await process_frame
	steer(Vector2.ZERO)
	var result := main.get_node_or_null("EndScreen")
	var elapsed: float = timer.get_time_elapsed()
	var applied_ranks := 0
	for entry in manager.current_upgrades.values():
		applied_ranks += int(entry.quantity)
	var summary := {
		"arena": arena,
		"seed": RUN_SEED,
		"outcome": ("defeat" if result.defeat else "victory") if result != null else "timeout",
		"seconds": elapsed,
		"spawned": spawned,
		"peak_enemies": peak_enemies,
		"xp": xp.total_experience,
		"level": xp.current_level,
		"chosen": chosen,
		"applied_ranks": applied_ranks,
		"clearance": main.clearance_active,
		"boss_arrived": main.boss_arrived,
		"final_spawned": enemies.final_horde_spawned,
		"wall_seconds": (Time.get_ticks_msec() - wall_start) / 1000.0,
	}
	print("FULL_RUN_SUMMARY ", JSON.stringify(summary))
	if not main.run_finished or result == null:
		fail("no natural terminal outcome before the timeout")
		return
	if elapsed < 30.0 or spawned < 5 or peak_enemies < 3 or xp.current_level < 1 or chosen.is_empty() or applied_ranks != chosen.size():
		fail("run did not exercise meaningful enemy/XP/upgrade progression")
		return
	if not paused or not enemies.spawning_stopped or not enemies.timer.is_stopped() or not manager.run_ended:
		fail("terminal state did not stop normal gameplay")
		return
	if result.defeat:
		if not player_died:
			fail("defeat did not follow real player death")
			return
	elif player_died or not is_instance_valid(player) or player.health_component.current_health <= 0.0 \
			or elapsed < duration or not timer.spawning_finished or not main.clearance_active or enemies.has_living_enemies():
		fail("premature victory or a living-enemy/death gate was bypassed")
		return
	elif arena == "canyon" and (not enemies.final_horde_complete() or enemies.final_horde_spawned != 200):
		fail("Canyon victory did not clear its complete final horde")
		return
	elif arena != "canyon" and not main.boss_arrived:
		fail("victory did not clear the arena boss")
		return
	if result.run_level != xp.current_level or result.total_xp != int(xp.total_experience) or result.elapsed_seconds != int(elapsed):
		fail("result summary disagrees with completed run")
		return
	print("FULL_RUN_OK ", arena)
	quit(0)
