extends "res://scences/main/bounded_arena.gd"
class_name RoyalCryptArena
## Compact, enclosed arena. Doorway geometry, collision and route guidance share one layout.

const FLOOR := Rect2(-400, -250, 800, 500)
const BOUNDS := Rect2(-428, -290, 856, 580)
const PLAYER_START := Vector2(0, 115)
const DOORS := [Vector2(0, -224), Vector2(365, 0), Vector2(0, 227), Vector2(-365, 0)]
const DOOR_ANGLES := [0.0, PI / 2.0, PI, -PI / 2.0]
const PILLARS := [Vector2(-145, -91), Vector2(145, -91), Vector2(-145, 91), Vector2(145, 91)]
const PLINTH := Rect2(-56, -52, 112, 104)
const TORCHES := [Vector2(-255, -212), Vector2(255, -212), Vector2(-255, 212), Vector2(255, 212)]
const CryptPacing = preload("res://scripts/royal_crypt_pacing.gd")
const Atmosphere = preload("res://scences/main/crypt_atmosphere.gd")

var atmosphere: Node2D


func _ready() -> void:
	floor_bounds = FLOOR
	spawn_pacing = CryptPacing
	entrance_points.assign(DOORS)
	entrance_angles.assign(DOOR_ANGLES)
	for p in PILLARS:
		obstacles.append(Rect2(p - Vector2(20, 20), Vector2(40, 40)))
	obstacles.append(PLINTH)
	initialize_layout()
	atmosphere = Atmosphere.new()
	atmosphere.name = "Atmosphere"
	atmosphere.torch_positions.assign(TORCHES)
	add_child(atmosphere)
