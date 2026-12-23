extends AudioStreamPlayer

const CRYPT_TRACK = preload("res://assets/audio/royal_crypt_ambience.wav")
var normal_track: AudioStream
var normal_volume := 0.0
var crypt_track: AudioStreamWAV = CRYPT_TRACK
var crypt_active := false

func _ready():
	normal_track = stream
	normal_volume = volume_db
	crypt_track.loop_mode = AudioStreamWAV.LOOP_FORWARD
	crypt_track.loop_begin = 0
	crypt_track.loop_end = roundi(crypt_track.get_length() * crypt_track.mix_rate)
	finished.connect(on_finished)
	$Timer.timeout.connect(on_timer_timeout)

func set_crypt_theme(enabled: bool) -> void:
	if crypt_active == enabled:
		return
	crypt_active = enabled
	$Timer.stop()
	stop()
	stream = crypt_track if enabled else normal_track
	volume_db = -29.0 if enabled else normal_volume
	play()


func on_finished():
	$Timer.start()

func on_timer_timeout():
	play()
