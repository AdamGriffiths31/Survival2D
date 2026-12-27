extends Resource
class_name EnemyData
## One enemy type: scene, spawn-speed goal, and bestiary portrait.

enum SpawnKind { WEIGHTED, WRAITH, MUMMY, BOSS }

@export var id: String
@export var scene: PackedScene
@export var display_name: String
@export var portrait: Texture2D
@export var portrait_color: Color = Color.WHITE
@export_multiline var description: String
@export var bestiary_order: int = 0
## End-of-run speed. Zero keeps the scene's own max_speed for the whole run.
@export var speed_goal: int = 0
@export var spawn_kind: SpawnKind = SpawnKind.WEIGHTED
## Living-count cap slot used by arena pacing: "wizard", "brute", or empty.
@export var tough_slot: String = ""
@export var recycle_exempt: bool = false
@export var crypt_boss: bool = false
