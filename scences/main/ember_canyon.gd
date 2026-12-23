extends "res://scences/main/bounded_arena.gd"
class_name EmberCanyonArena
## Winding outdoor arena. The map artwork and collision use the selected concept's coordinate system.
const FLOOR := Rect2(-512, -288, 1024, 576)
const BOUNDS := FLOOR
const PLAYER_START := Vector2(8, -72)
const SCALE_FACTOR := 1.6
const Pacing = preload("res://scripts/ember_canyon_pacing.gd")
const MAP = preload("res://scences/main/ember_canyon.png")
# Orthogonal cliff silhouettes, drawn in the 640 x 360 concept coordinate system.
const CLIFFS = [
	[Vector2(0,0),Vector2(246,0),Vector2(246,17),Vector2(214,17),Vector2(214,31),Vector2(180,31),Vector2(180,54),Vector2(149,54),Vector2(149,74),Vector2(115,74),Vector2(115,52),Vector2(67,52),Vector2(67,36),Vector2(0,36)],
	[Vector2(389,0),Vector2(640,0),Vector2(640,72),Vector2(611,72),Vector2(611,56),Vector2(574,56),Vector2(574,42),Vector2(531,42),Vector2(531,27),Vector2(468,27),Vector2(468,17),Vector2(389,17)],
	[Vector2(0,105),Vector2(23,105),Vector2(23,133),Vector2(47,133),Vector2(47,151),Vector2(63,151),Vector2(63,183),Vector2(33,183),Vector2(33,218),Vector2(0,218)],
	[Vector2(640,103),Vector2(615,103),Vector2(615,129),Vector2(590,129),Vector2(590,169),Vector2(613,169),Vector2(613,205),Vector2(640,205)],
	[Vector2(0,290),Vector2(80,290),Vector2(80,315),Vector2(132,315),Vector2(132,330),Vector2(225,330),Vector2(225,360),Vector2(0,360)],
	[Vector2(415,342),Vector2(496,342),Vector2(496,320),Vector2(544,320),Vector2(544,291),Vector2(584,291),Vector2(584,267),Vector2(640,267),Vector2(640,360),Vector2(415,360)],
	[Vector2(174,99),Vector2(244,99),Vector2(244,112),Vector2(301,112),Vector2(301,134),Vector2(290,134),Vector2(290,160),Vector2(244,160),Vector2(244,180),Vector2(185,180),Vector2(185,162),Vector2(155,162),Vector2(155,124),Vector2(174,124)],
	[Vector2(367,192),Vector2(423,192),Vector2(423,172),Vector2(464,172),Vector2(464,187),Vector2(490,187),Vector2(490,230),Vector2(473,230),Vector2(473,251),Vector2(407,251),Vector2(407,269),Vector2(352,269),Vector2(352,245),Vector2(332,245),Vector2(332,215),Vector2(367,215)],
]
const PILLARS = [Vector2(410,60), Vector2(250,230), Vector2(100,290), Vector2(530,180)]
const DOORS = [Vector2(320,15), Vector2(625,232), Vector2(320,344), Vector2(15,248)]
const DOOR_ANGLES = [0.0, PI / 2.0, PI, -PI / 2.0]


func _ready() -> void:
	floor_bounds = FLOOR
	spawn_pacing = Pacing
	for point in DOORS:
		entrance_points.append(map_point(point))
	entrance_angles.assign(DOOR_ANGLES)
	for polygon in CLIFFS:
		obstacles.append_array(cliff_rectangles(polygon))
	for point in PILLARS:
		# Match the complete visible pillar footprint to prevent characters standing inside it.
		obstacles.append(Rect2(map_point(point + Vector2(-14, -26)), Vector2(28, 41) * SCALE_FACTOR))
	initialize_layout()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	queue_redraw()


func map_point(point: Vector2) -> Vector2:
	return FLOOR.position + point * SCALE_FACTOR


func cliff_rectangles(polygon: Array) -> Array[Rect2]:
	# Exact horizontal slices of each orthogonal silhouette, rather than a coarse bounding box.
	var levels: Array[float] = []
	for point: Vector2 in polygon:
		if not levels.has(point.y):
			levels.append(point.y)
	levels.sort()
	var result: Array[Rect2] = []
	for i in range(1, levels.size()):
		var top := levels[i - 1]
		var bottom := levels[i]
		var middle := (top + bottom) / 2.0
		var crossings: Array[float] = []
		for j in polygon.size():
			var a: Vector2 = polygon[j]
			var b: Vector2 = polygon[(j + 1) % polygon.size()]
			if minf(a.y, b.y) < middle and maxf(a.y, b.y) > middle:
				crossings.append(a.x)
		crossings.sort()
		for j in range(0, crossings.size(), 2):
			var start := Vector2(crossings[j], top)
			var size := Vector2(crossings[j + 1] - start.x, bottom - top)
			result.append(Rect2(map_point(start), size * SCALE_FACTOR))
	return result


func _draw() -> void:
	draw_texture_rect(MAP, FLOOR, false)
