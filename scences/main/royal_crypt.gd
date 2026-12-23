extends Node2D
class_name RoyalCryptArena
## Compact, enclosed arena. Doorway geometry, collision and route guidance share one layout.

signal door_arrival(index: int, enemy: Node2D)

const FLOOR := Rect2(-400, -250, 800, 500)
const BOUNDS := Rect2(-428, -290, 856, 580)
const PLAYER_START := Vector2(0, 115)
const DOORS := [Vector2(0, -224), Vector2(365, 0), Vector2(0, 227), Vector2(-365, 0)]
const DOOR_ANGLES := [0.0, PI / 2.0, PI, -PI / 2.0]
const PILLARS := [Vector2(-145, -91), Vector2(145, -91), Vector2(-145, 91), Vector2(145, 91)]
const PLINTH := Rect2(-56, -52, 112, 104)
const CELL := 16
const TORCHES := [Vector2(-255, -212), Vector2(255, -212), Vector2(-255, 212), Vector2(255, 212)]
const CryptPacing = preload("res://scripts/royal_crypt_pacing.gd")
const Atmosphere = preload("res://scences/main/crypt_atmosphere.gd")

var obstacles: Array[Rect2] = []
var normal_grid := AStarGrid2D.new()
var boss_grid := AStarGrid2D.new()
var warning_overlay: Node2D
var atmosphere: Node2D
var warning_doors: Array[int] = []
var warning_left := 0.0
var wave_doors: Array[int] = []
var last_spawn_door := -1
var regular_cursor := 0

func _ready() -> void:
	add_to_group("arena_navigation")
	for p in PILLARS:
		obstacles.append(Rect2(p - Vector2(20, 20), Vector2(40, 40)))
	obstacles.append(PLINTH)
	for obstacle in obstacles:
		add_solid(obstacle)
	for wall in [Rect2(FLOOR.position-Vector2(20,32),Vector2(FLOOR.size.x+40,32)), Rect2(FLOOR.position.x-20,FLOOR.end.y,FLOOR.size.x+40,32), Rect2(FLOOR.position-Vector2(32,0),Vector2(32,FLOOR.size.y)), Rect2(FLOOR.end.x,FLOOR.position.y,32,FLOOR.size.y)]:
		add_solid(wall)
	build_grid(normal_grid, 20.0)
	build_grid(boss_grid, 32.0)
	atmosphere = Atmosphere.new()
	atmosphere.name = "Atmosphere"
	atmosphere.torch_positions.assign(TORCHES)
	add_child(atmosphere)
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

func build_grid(grid: AStarGrid2D, margin: float) -> void:
	var first_cell := Vector2i((FLOOR.position / CELL).floor()) - Vector2i.ONE
	var last_cell := Vector2i((FLOOR.end / CELL).ceil()) + Vector2i.ONE
	grid.region = Rect2i(first_cell, last_cell - first_cell + Vector2i.ONE)
	grid.cell_size = Vector2(CELL, CELL)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var walkable := FLOOR.grow(-margin)
	for y in range(grid.region.position.y, grid.region.end.y):
		for x in range(grid.region.position.x, grid.region.end.x):
			var id := Vector2i(x, y)
			var point := Vector2(id) * CELL
			var blocked := not walkable.has_point(point)
			for obstacle in obstacles:
				if obstacle.grow(margin).has_point(point):
					blocked = true
					break
			grid.set_point_solid(id, blocked)

func nearest_open(grid: AStarGrid2D, point: Vector2) -> Vector2i:
	var center := Vector2i((point / CELL).round())
	if grid.is_in_boundsv(center) and not grid.is_point_solid(center):
		return center
	var best := center
	var best_distance := INF
	for y in range(-4, 5):
		for x in range(-4, 5):
			var cell := center + Vector2i(x, y)
			if not grid.is_in_boundsv(cell) or grid.is_point_solid(cell):
				continue
			var distance := point.distance_squared_to(Vector2(cell) * CELL)
			if distance < best_distance:
				best = cell
				best_distance = distance
	return best

func segment_clear(start: Vector2, finish: Vector2, margin: float) -> bool:
	var segment_bounds := Rect2(start, finish - start).abs()
	for obstacle in obstacles:
		var r := obstacle.grow(margin)
		if not r.intersects(segment_bounds, true):
			continue
		if r.has_point(start) or r.has_point(finish):
			return false
		var a := r.position
		var c := r.end
		var b := Vector2(c.x, a.y)
		var d := Vector2(a.x, c.y)
		if Geometry2D.segment_intersects_segment(start, finish, a, b) != null \
				or Geometry2D.segment_intersects_segment(start, finish, b, c) != null \
				or Geometry2D.segment_intersects_segment(start, finish, c, d) != null \
				or Geometry2D.segment_intersects_segment(start, finish, d, a) != null:
			return false
	return true

func chase_waypoint(start: Vector2, finish: Vector2, large: bool) -> Vector2:
	var margin := 32.0 if large else 20.0
	if segment_clear(start, finish, margin):
		return finish
	var grid := boss_grid if large else normal_grid
	var from := nearest_open(grid, start)
	var to := nearest_open(grid, finish)
	if not grid.is_in_boundsv(from) or not grid.is_in_boundsv(to):
		return finish
	var path := grid.get_point_path(from, to, true)
	if path.is_empty():
		return finish
	# Pick the furthest visible waypoint in the first part of the route.
	var chosen := path[0]
	for i in range(1, mini(path.size(), 8)):
		if not segment_clear(start, path[i], margin):
			break
		chosen = path[i]
	if chosen.distance_squared_to(start) < 36.0 and path.size() > 1:
		chosen = path[1]
	return chosen

func active_doors(elapsed: float, horde: bool = false) -> Array[int]:
	var count := CryptPacing.door_count(elapsed, horde)
	var first := int(elapsed / 12.0) % 4
	var order: Array[int] = [first, (first+2)%4, (first+1)%4, (first+3)%4]
	return order.slice(0, count)

func warn_horde(elapsed: float) -> void:
	wave_doors = active_doors(elapsed, true)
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
	var tangent := Vector2.RIGHT.rotated(DOOR_ANGLES[index])
	var center: Vector2 = DOORS[index]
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
		for i in 4:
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
	var north: Vector2 = DOORS[0]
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
		var center: Vector2 = DOORS[index]
		warning_overlay.draw_set_transform(center, DOOR_ANGLES[index])
		warning_overlay.draw_rect(Rect2(-43,-20,86,38),Color(0.95,0.25,0.1,0.13+pulse*0.2))
		warning_overlay.draw_rect(Rect2(-43,-20,86,38),Color(1.0,0.58,0.27,pulse),false,3)
		for side in [-1,1]:
			warning_overlay.draw_rect(Rect2(side*34-4,-14,8,8),Color("ffe2a1"))
	warning_overlay.draw_set_transform(Vector2.ZERO)
