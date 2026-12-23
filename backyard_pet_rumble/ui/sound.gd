extends Node
## Autoload. Plays music and sounds, and remembers the player's settings.

const FILE := "user://settings.cfg"
const STEPS := 5
const MUSIC := {
	"start": "res://music/start.ogg",
	"menu": "res://music/menu.ogg",
	"ladder": "res://music/ladder.ogg",
	"fight_1": "res://music/fight_1.ogg",
	"fight_2": "res://music/fight_2.ogg",
	"fight_3": "res://music/fight_3.ogg",
	"boss": "res://music/boss.ogg",
	"phoenix": "res://music/phoenix.ogg",
	"victory": "res://music/victory.ogg",
}

## Volumes go from 0 (off) to STEPS.
var music_volume := 3
var sound_volume := 5
var shake := true
var introductions := true

var _playing := ""
var _music: AudioStreamPlayer
var _fade: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in ["Music", "Sounds"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	# Not every platform repeats a track by itself.
	_music.finished.connect(func() -> void:
		if _playing != "victory":
			_music.play())
	add_child(_music)
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new()) # Loud moments shouldn't crackle.
	var saved := ConfigFile.new()
	if saved.load(FILE) == OK:
		music_volume = clampi(saved.get_value("settings", "music", music_volume), 0, STEPS)
		sound_volume = clampi(saved.get_value("settings", "sounds", sound_volume), 0, STEPS)
		shake = saved.get_value("settings", "shake", shake)
		introductions = saved.get_value("settings", "introductions", introductions)
	apply()


## Call after changing any of the settings.
func apply() -> void:
	_set_volume("Music", music_volume)
	_set_volume("Sounds", sound_volume)


func save() -> void:
	var saved := ConfigFile.new()
	saved.set_value("settings", "music", music_volume)
	saved.set_value("settings", "sounds", sound_volume)
	saved.set_value("settings", "shake", shake)
	saved.set_value("settings", "introductions", introductions)
	saved.save(FILE)


func _set_volume(bus: String, volume: int) -> void:
	var index := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(index, volume == 0)
	AudioServer.set_bus_volume_db(index, linear_to_db(pow(volume / float(STEPS), 1.6)))


## Fades over to a piece of music. Asking for the one that is on does nothing.
func play_music(which: String) -> void:
	if which == _playing:
		return
	_playing = which
	if _fade:
		_fade.kill()
	_fade = create_tween()
	if _music.playing:
		_fade.tween_property(_music, "volume_db", -40.0, 0.4)
	_fade.tween_callback(func() -> void:
		var track: AudioStreamOggVorbis = load(MUSIC[which])
		track.loop = which != "victory"
		_music.stream = track
		_music.volume_db = 0.0
		_music.play())


## Turns the music down for a moment, under a voice or a finisher.
func duck(seconds: float) -> void:
	if _fade and _fade.is_running():
		return
	_fade = create_tween()
	_fade.tween_property(_music, "volume_db", -9.0, 0.15)
	_fade.tween_interval(seconds)
	_fade.tween_property(_music, "volume_db", 0.0, 0.5)


func play(stream: AudioStream, pitch := 1.0, volume := 0.0) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.pitch_scale = pitch
	player.volume_db = volume
	player.bus = "Sounds"
	player.finished.connect(player.queue_free)
	add_child(player)
	player.play()
