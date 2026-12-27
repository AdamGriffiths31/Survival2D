extends Node
## Shared positional one-shots. Live enemies no longer carry idle audio players.

const POOL_SIZE := 24
const HIT_STREAMS: Array[AudioStream] = [
	preload("res://assets/audio/footstep_carpet_000.ogg"),
	preload("res://assets/audio/footstep_carpet_001.ogg"),
	preload("res://assets/audio/footstep_carpet_002.ogg"),
	preload("res://assets/audio/footstep_carpet_003.ogg"),
	preload("res://assets/audio/footstep_carpet_004.ogg"),
]

var players: Array[AudioStreamPlayer2D] = []
var next_player := 0


func _ready() -> void:
	for _i in POOL_SIZE:
		var player := AudioStreamPlayer2D.new()
		player.bus = &"sfx"
		player.max_distance = 300.0
		add_child(player)
		players.append(player)


func play_hit(at: Vector2) -> void:
	play_random(HIT_STREAMS, at, -16.0, 300.0)


func play_death(at: Vector2) -> void:
	play_random(HIT_STREAMS, at, -18.0, 300.0)


func play_random(streams: Array[AudioStream], at: Vector2, volume_db: float, max_distance: float) -> void:
	if streams.is_empty() or players.is_empty():
		return
	var player := _claim()
	player.global_position = at
	player.volume_db = volume_db
	player.max_distance = max_distance
	player.pitch_scale = randf_range(0.9, 1.1)
	player.stream = streams.pick_random()
	player.play()


func stop_all() -> void:
	for player in players:
		player.stop()
		player.stream = null
	next_player = 0


func playing_count() -> int:
	var count := 0
	for player in players:
		if player.playing:
			count += 1
	return count


func _claim() -> AudioStreamPlayer2D:
	for player in players:
		if not player.playing:
			return player
	var player := players[next_player]
	next_player = (next_player + 1) % players.size()
	return player
