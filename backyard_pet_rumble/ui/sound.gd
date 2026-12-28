extends Node
## Autoload. Plays music and sounds, and remembers the player's settings.

const FILE := "user://settings.cfg"
const STEPS := 5
## Settings that are on or off. All of them start on.
const SWITCHES: Array[String] = ["shake", "introductions", "vibration", "surprises", "emotes"]
const LANGUAGES: Array[String] = ["en", "es"]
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
var vibration := true
## The yard joins in during fights.
var surprises := true
var emotes := true
## Whether friends hear this player in online fights, and whether the player
## has agreed to the rules for that. Unlike the others, it starts off.
var voice := false
var voice_rules := false
var language := "en"

var _playing := ""
var _last_cries: Array[AudioStream] = []
## The cries that can still be heard. Two at once are plenty.
var _crying: Array[AudioStreamPlayer] = []
var _last_cry_of := {} ## [pet name, is hurt] -> the take used last.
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
	var limiter := AudioEffectHardLimiter.new() # Loud moments shouldn't crackle.
	limiter.ceiling_db = -1.0
	AudioServer.add_bus_effect(0, limiter)
	# Until the player picks a language, the game speaks the phone's.
	language = OS.get_locale_language() if OS.get_locale_language() in LANGUAGES else "en"
	var saved := ConfigFile.new()
	if saved.load(FILE) == OK:
		var chosen: String = saved.get_value("settings", "language", language)
		language = chosen if chosen in LANGUAGES else "en"
		music_volume = clampi(saved.get_value("settings", "music", music_volume), 0, STEPS)
		sound_volume = clampi(saved.get_value("settings", "sounds", sound_volume), 0, STEPS)
		for switch in SWITCHES:
			set(switch, saved.get_value("settings", switch, true))
		voice_rules = saved.get_value("settings", "voice_rules", false)
		voice = voice_rules and saved.get_value("settings", "voice", false)
	apply()


## Call after changing any of the settings.
func apply() -> void:
	_set_volume("Music", music_volume)
	_set_volume("Sounds", sound_volume)
	TranslationServer.set_locale(language)


func save() -> void:
	var saved := ConfigFile.new()
	saved.set_value("settings", "music", music_volume)
	saved.set_value("settings", "sounds", sound_volume)
	saved.set_value("settings", "language", language)
	for switch in SWITCHES:
		saved.set_value("settings", switch, get(switch))
	saved.set_value("settings", "voice", voice)
	saved.set_value("settings", "voice_rules", voice_rules)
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


## A pet's cry. `strength` goes from 0, a short, high yelp, to 1, the full
## thing, low and long. The same take never comes twice in a row.
func cry(pet: PetData, is_hurt: bool, strength: float, volume := 0.0) -> void:
	var takes: Array[AudioStream] = [pet.hurt_sound if is_hurt else pet.attack_sound]
	takes.append_array(pet.more_hurt_sounds if is_hurt else pet.more_attack_sounds)
	var others := takes.filter(func(take: AudioStream) -> bool: return take not in _last_cries)
	var take: AudioStream = others.pick_random() if others else takes[0]
	_last_cries.erase(_last_cry_of.get([pet.name, is_hurt]))
	_last_cry_of[[pet.name, is_hurt]] = take
	_last_cries.append(take)
	var pitch := lerpf(1.2, 0.88, strength) * randf_range(0.95, 1.05)
	if pet.plain_voice:
		pitch = lerpf(1.05, 0.97, strength) * randf_range(0.98, 1.02)
	var player := play(take, pitch, volume + lerpf(-7.0, 1.0, strength))
	_crying = _crying.filter(func(older: Variant) -> bool: return is_instance_valid(older) and older.playing)
	if _crying.size() >= 2:
		var oldest: AudioStreamPlayer = _crying.pop_front()
		oldest.create_tween().tween_property(oldest, "volume_db", -50.0, 0.08)
	_crying.append(player)
	if strength < 0.35:
		# Cut short.
		player.create_tween().tween_property(player, "volume_db", -50.0, 0.12).set_delay(0.13 + strength * 0.5)
	elif strength > 0.9 and not pet.plain_voice:
		# Sinks at the end.
		player.create_tween().tween_property(player, "pitch_scale", pitch * 0.72, 0.9).set_delay(0.15)


## Shakes the phone, and the gamepads. `strength` goes from 0 to 1.
func rumble(strength: float) -> void:
	if not vibration:
		return
	Input.vibrate_handheld(roundi(lerpf(18.0, 90.0, strength)), lerpf(0.3, 1.0, strength))
	for pad in Input.get_connected_joypads():
		Input.start_joy_vibration(pad, strength * 0.7, strength, lerpf(0.06, 0.25, strength))


func play(stream: AudioStream, pitch := 1.0, volume := 0.0) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.pitch_scale = pitch
	player.volume_db = volume
	player.bus = "Sounds"
	player.finished.connect(player.queue_free)
	add_child(player)
	player.play()
	return player
