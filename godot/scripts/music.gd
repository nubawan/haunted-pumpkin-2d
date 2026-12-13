extends Node
## Autoload "Music": looping background track and the shoot sound, across scenes.

var bgm := AudioStreamPlayer.new()
var sfx := AudioStreamPlayer.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var track: AudioStreamMP3 = load("res://assets/bgm.mp3")
	track.loop = true
	bgm.stream = track
	bgm.volume_db = -8.0
	add_child(bgm)
	sfx.stream = load("res://assets/shoot.mp3")
	sfx.volume_db = -14.0
	sfx.max_polyphony = 4
	add_child(sfx)
	apply_mute()
	bgm.play()


func apply_mute() -> void:
	AudioServer.set_bus_mute(0, Save.muted)


func toggle_mute() -> void:
	Save.muted = not Save.muted
	Save.save_data()
	apply_mute()


func shoot() -> void:
	sfx.pitch_scale = randf_range(0.9, 1.15)
	sfx.play()
