extends "res://scences/main/arena_navigation.gd"
class_name SunCourtNavigation
## Navigation-only adapter: no door spawning or additional collision bodies.

func configure(tilemap: TileMap, landmarks: Node2D, bounds: Rect2) -> void:
	floor_bounds = bounds
	add_tile_colliders(tilemap)
	if is_instance_valid(landmarks):
		for landmark in landmarks.get_children():
			for body in landmark.get_children():
				if not body is StaticBody2D or (body.collision_layer & 1) == 0:
					continue
				for shape_node in body.get_children():
					if shape_node is CollisionShape2D and not shape_node.disabled and shape_node.shape is RectangleShape2D:
						var half: Vector2 = shape_node.shape.size * 0.5
						var corner: Vector2 = shape_node.to_global(-half)
						obstacles.append(Rect2(corner, shape_node.to_global(half) - corner).abs())
					elif shape_node is CollisionPolygon2D and not shape_node.disabled:
						var points := PackedVector2Array()
						for point in shape_node.polygon:
							points.append(shape_node.to_global(point))
						polygon_obstacles.append(points)
	# Sun Court is much larger and its landmarks are well separated.
	initialize_navigation(CELL, CELL)


func add_tile_colliders(tilemap: TileMap) -> void:
	# The desert tiles use full-cell rectangular collision. Merge adjacent tiles
	# into rectangles to keep queries cheap, including stepped perimeter sections.
	var rows := {}
	for cell in tilemap.get_used_cells(0):
		var data := tilemap.get_cell_tile_data(0, cell)
		if data != null and data.get_collision_polygons_count(0) > 0:
			if not rows.has(cell.y):
				rows[cell.y] = []
			rows[cell.y].append(cell.x)
	var ys := rows.keys()
	ys.sort()
	var merged: Array[Rect2i] = []
	var previous := {}
	var previous_y := -99999
	for y in ys:
		var xs: Array = rows[y]
		xs.sort()
		var runs: Array[Vector2i] = []
		var left: int = xs[0]
		var right := left
		for i in range(1, xs.size()):
			var x: int = xs[i]
			if x == right + 1:
				right = x
			else:
				runs.append(Vector2i(left, right))
				left = x
				right = x
		runs.append(Vector2i(left, right))
		var active := {}
		for run in runs:
			var index: int
			if y == previous_y + 1 and previous.has(run):
				index = previous[run]
				merged[index].size.y += 1
			else:
				index = merged.size()
				merged.append(Rect2i(run.x, y, run.y - run.x + 1, 1))
			active[run] = index
		previous = active
		previous_y = y
	var half := Vector2(tilemap.tile_set.tile_size) * 0.5
	for rect in merged:
		var start := tilemap.to_global(tilemap.map_to_local(rect.position) - half)
		var finish := tilemap.to_global(tilemap.map_to_local(rect.end - Vector2i.ONE) + half)
		obstacles.append(Rect2(start, finish - start).abs())
