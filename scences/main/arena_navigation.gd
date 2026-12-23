extends Node2D
class_name ArenaNavigation
## Collision-aware pathfinding shared by every arena, independent of spawn rules.

const CELL := 16
const NORMAL_CELL := 8
const SMALL_CLEARANCE := 7.0
const NORMAL_CLEARANCE := 12.0
const BOSS_CLEARANCE := 20.0 # Circular boss body radius 17, plus clearance.

var floor_bounds: Rect2
var obstacles: Array[Rect2] = []
var polygon_obstacles: Array[PackedVector2Array] = []
var small_grid := AStarGrid2D.new()
var normal_grid := AStarGrid2D.new()
var boss_grid := AStarGrid2D.new()
var padded_rect_cache := {}
var padded_poly_cache := {}

func initialize_navigation(cell_size := NORMAL_CELL, boss_cell_size := NORMAL_CELL) -> void:
	padded_rect_cache.clear()
	padded_poly_cache.clear()
	add_to_group("arena_navigation")
	build_grid(small_grid, SMALL_CLEARANCE, cell_size)
	build_grid(normal_grid, NORMAL_CLEARANCE, cell_size)
	build_grid(boss_grid, BOSS_CLEARANCE, boss_cell_size)


func padded_rectangles(margin: float) -> Array[Rect2]:
	if not padded_rect_cache.has(margin):
		var result: Array[Rect2] = []
		for obstacle in obstacles:
			result.append(obstacle.grow(margin))
		padded_rect_cache[margin] = result
	return padded_rect_cache[margin]


func padded_polygons(margin: float) -> Array:
	if not padded_poly_cache.has(margin):
		var result := []
		for polygon in polygon_obstacles:
			var expanded: Array[PackedVector2Array] = [polygon]
			if margin > 0:
				expanded = Geometry2D.offset_polygon(polygon, margin, Geometry2D.JOIN_ROUND)
			for shape in expanded:
				if shape.is_empty():
					continue
				var bounds := Rect2(shape[0], Vector2.ZERO)
				for point in shape:
					bounds = bounds.expand(point)
				result.append({"bounds": bounds, "points": shape})
		padded_poly_cache[margin] = result
	return padded_poly_cache[margin]


func build_grid(grid: AStarGrid2D, margin: float, cell_size := CELL) -> void:
	var first_cell := Vector2i((floor_bounds.position / cell_size).floor()) - Vector2i.ONE
	var last_cell := Vector2i((floor_bounds.end / cell_size).ceil()) + Vector2i.ONE
	grid.region = Rect2i(first_cell, last_cell - first_cell + Vector2i.ONE)
	grid.cell_size = Vector2(cell_size, cell_size)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var walkable := floor_bounds.grow(-margin)
	var padded_obstacles := padded_rectangles(margin)
	var polygons := padded_polygons(margin)
	for y in range(grid.region.position.y, grid.region.end.y):
		for x in range(grid.region.position.x, grid.region.end.x):
			var id := Vector2i(x, y)
			var point := Vector2(id) * cell_size
			var blocked := not walkable.has_point(point)
			if not blocked:
				for obstacle in padded_obstacles:
					if obstacle.has_point(point):
						blocked = true
						break
			if not blocked:
				for polygon in polygons:
					if polygon.bounds.has_point(point) and Geometry2D.is_point_in_polygon(point, polygon.points):
						blocked = true
						break
			grid.set_point_solid(id, blocked)

func nearest_open(grid: AStarGrid2D, point: Vector2) -> Vector2i:
	var center := Vector2i((point / grid.cell_size).round())
	if grid.is_in_boundsv(center) and not grid.is_point_solid(center):
		return center
	var best := center
	var best_distance := INF
	var search_cells := ceili(64.0 / grid.cell_size.x)
	for y in range(-search_cells, search_cells + 1):
		for x in range(-search_cells, search_cells + 1):
			var cell := center + Vector2i(x, y)
			if not grid.is_in_boundsv(cell) or grid.is_point_solid(cell):
				continue
			var distance := point.distance_squared_to(Vector2(cell) * grid.cell_size)
			if distance < best_distance:
				best = cell
				best_distance = distance
	return best

func segment_clear(start: Vector2, finish: Vector2, margin: float) -> bool:
	var segment_bounds := Rect2(start, finish - start).abs()
	for r in padded_rectangles(margin):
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
	for polygon in padded_polygons(margin):
		if not polygon.bounds.intersects(segment_bounds, true):
			continue
		var points: PackedVector2Array = polygon.points
		if Geometry2D.is_point_in_polygon(start, points) or Geometry2D.is_point_in_polygon(finish, points):
			return false
		for i in points.size():
			if Geometry2D.segment_intersects_segment(start, finish, points[i], points[(i + 1) % points.size()]) != null:
				return false
	return true

func chase_waypoint(start: Vector2, finish: Vector2, large: bool, small := false) -> Vector2:
	var margin := BOSS_CLEARANCE if large else (SMALL_CLEARANCE if small else NORMAL_CLEARANCE)
	if segment_clear(start, finish, margin):
		return finish
	var grid := boss_grid if large else (small_grid if small else normal_grid)
	var from := nearest_open(grid, start)
	var to := nearest_open(grid, finish)
	if not grid.is_in_boundsv(from) or not grid.is_in_boundsv(to):
		return finish
	var path := grid.get_point_path(from, to, true)
	if path.is_empty():
		return finish
	# Pick the furthest visible waypoint in the first part of the route.
	var chosen := path[0]
	var lookahead := ceili(112.0 / grid.cell_size.x) + 1
	for i in range(1, mini(path.size(), lookahead)):
		if not segment_clear(start, path[i], margin):
			break
		chosen = path[i]
	if chosen.distance_squared_to(start) < 36.0 and path.size() > 1:
		chosen = path[1]
	return chosen
