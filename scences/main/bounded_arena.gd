extends "res://scences/main/arena_navigation.gd"
class_name BoundedArena
## Bounded arena terrain, entry points and spawn warnings.

signal door_arrival(index: int, enemy: Node2D)

var spawn_pacing
var entrance_points: Array[Vector2] = []
var entrance_angles: Array[float] = []
var warning_overlay: Node2D
var warning_doors: Array[int] = []
var warning_left := 0.0
var wave_doors: Array[int] = []
var last_spawn_door := -1
var regular_cursor := 0


func initialize_layout() -> void:
	for obstacle in obstacles:
		add_solid(obstacle)
	for wall in [Rect2(floor_bounds.position - Vector2(20,32),Vector2(floor_bounds.size.x+40,32)), Rect2(floor_bounds.position.x-20,floor_bounds.end.y,floor_bounds.size.x+40,32), Rect2(floor_bounds.position-Vector2(32,0),Vector2(32,floor_bounds.size.y)), Rect2(floor_bounds.end.x,floor_bounds.position.y,32,floor_bounds.size.y)]:
		add_solid(wall)
	initialize_navigation()
	warning_overlay = Node2D.new()
	warning_overlay.z_index = 1
	add_child(warning_overlay)
	warning_overlay.draw.connect(draw_warnings)
	set_process(false)


func add_solid(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = rect.size
	shape.shape = rectangle
	body.position = rect.get_center()
	body.add_child(shape)
	add_child(body)

func active_doors(elapsed: float, horde: bool = false) -> Array[int]:
	var count: int = spawn_pacing.door_count(elapsed, horde)
	var entrance_count := entrance_points.size()
	var first := int(elapsed / 12.0) % entrance_count
	var order: Array[int] = [first, (first+2)%entrance_count, (first+1)%entrance_count, (first+3)%entrance_count]
	return order.slice(0, count)

func warn_horde(elapsed: float) -> void:
	warn_entrances(active_doors(elapsed, true))


func warn_final_horde() -> void:
	var all_doors: Array[int] = []
	for index in entrance_points.size():
		all_doors.append(index)
	warn_entrances(all_doors)


func warn_entrances(doors: Array[int]) -> void:
	wave_doors = doors
	warning_doors = wave_doors.duplicate()
	warning_left = 1.25
	set_process(true)
	warning_overlay.queue_redraw()

func clear_warning() -> void:
	warning_left = 0.0
	warning_doors.clear()
	wave_doors.clear()
	warning_overlay.queue_redraw()
	set_process(false)

func _process(delta: float) -> void:
	warning_left = maxf(0.0, warning_left - delta)
	warning_overlay.queue_redraw()
	if warning_left <= 0.0:
		set_process(false)

func door_candidates(index: int) -> Array[Vector2]:
	var tangent := Vector2.RIGHT.rotated(entrance_angles[index])
	var center: Vector2 = entrance_points[index]
	return [center, center + tangent * 27, center - tangent * 27]

func pick_spawn(player: Node2D, enemies: Array[Node], elapsed: float, wave: bool, member: int):
	var cohort := wave_doors if wave else active_doors(elapsed)
	if cohort.is_empty():
		return null
	var offset := member if wave else regular_cursor
	var order: Array[int] = []
	for i in cohort.size():
		order.append(cohort[(offset+i) % cohort.size()])
	# Regular arrivals can use another entrance if a player camps one.
	# Hordes only use the highlighted doors, preserving the visual warning.
	if not wave:
		for i in entrance_points.size():
			if not order.has(i):
				order.append(i)
	for index in order:
		for point in door_candidates(index):
			if player.global_position.distance_squared_to(point) < 90.0 * 90.0:
				continue
			var occupied := false
			for enemy in enemies:
				if enemy.global_position.distance_squared_to(point) < 26.0 * 26.0:
					occupied = true
					break
			if not occupied:
				last_spawn_door = index
				if not wave:
					regular_cursor += 1
				return point
	return null

func pick_boss_spawn(player: Node2D):
	var space := player.get_world_2d().direct_space_state
	var footprint := CircleShape2D.new()
	footprint.radius = 24
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = footprint
	query.collision_mask = 1 | 2 | 8
	# The larger guardian enters through the north doorway; no radial fallback.
	var north: Vector2 = entrance_points[0]
	for offset in [Vector2(0,16), Vector2(-24,16), Vector2(24,16), Vector2(0,44), Vector2(-30,44), Vector2(30,44)]:
		var p: Vector2 = north + offset
		query.transform = Transform2D(0, p + Vector2.UP * 13)
		if space.intersect_shape(query, 1).is_empty():
			last_spawn_door = 0
			return p
	return null

func record_arrival(enemy: Node2D) -> void:
	door_arrival.emit(last_spawn_door, enemy)

func draw_warnings() -> void:
	if warning_left <= 0.0:
		return
	var pulse := 0.45 + 0.35 * sin(warning_left * 18.0)
	for index in warning_doors:
		var center: Vector2 = entrance_points[index]
		warning_overlay.draw_set_transform(center, entrance_angles[index])
		warning_overlay.draw_rect(Rect2(-43,-20,86,38),Color(0.95,0.25,0.1,0.13+pulse*0.2))
		warning_overlay.draw_rect(Rect2(-43,-20,86,38),Color(1.0,0.58,0.27,pulse),false,3)
		for side in [-1,1]:
			warning_overlay.draw_rect(Rect2(side*34-4,-14,8,8),Color("ffe2a1"))
	warning_overlay.draw_set_transform(Vector2.ZERO)
