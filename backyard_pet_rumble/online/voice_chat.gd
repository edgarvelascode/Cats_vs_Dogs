class_name VoiceChat
extends Node
## Lets two friends talk during an online fight. OnlineLink makes one when the
## server says that these two may. Nobody is heard until both have voice on.
## The sound goes through LiveKit, not through the game's own server, which only
## hands out the passes (online_server/src/voice.js). Nothing is recorded.
##
## The LiveKit addon isn't part of this repository, see tools/get_voice_addon.py.
## Without it the game runs just the same, but has no voice. That is why its
## classes are only ever looked up by name here.

enum State { OFF, WAITING, CONNECTING, TALKING, BROKEN }

const BUS := "Voice"
const PERMISSION := "android.permission.RECORD_AUDIO"
## Ten milliseconds, the only portions that the echo canceller takes.
const PORTIONS := 100
## How loud somebody has to be to count as talking, in decibels.
const TALKING := -42.0
## Seconds that the sign stays lit after the last word.
const LINGER := 0.35
const TRIES := 3
## Seconds that a room gets to close.
const GOODBYE := 8.0
## A browser opens the microphone a moment later than it is told to, and can't
## be stopped in between.
const BROWSER_SECONDS := 3.0

var link: OnlineLink
## Both seem to be at the same place, so voice starts out off.
var is_near := false
## What this player wants, and what the friend does.
var is_wanted := false
var is_friend_in := false
var is_muted := false
var is_barred := false
var state := State.OFF

var _room: RefCounted
var _source: RefCounted
var _track: RefCounted
var _stream: RefCounted
var _player: AudioStreamPlayer
var _cleaner: RefCounted ## Takes the game's own sounds and the friend out of the microphone.
var _played: AudioEffectCapture
var _friend_spoke := 0.0
var _i_spoke := 0.0
var _tries := 0
var _is_mic_mine := false

static var _mic_since := 0
static var _mic_users := 0


## Whether this version of the game has voice at all. The iPhone app doesn't
## yet, because its sound would come out of the earpiece.
static func is_possible() -> bool:
	return ClassDB.class_exists("LiveKitRoom") and not OS.has_feature("ios")


## Asks the phone or the browser for the microphone, if it hasn't been allowed
## yet. Better before a fight than in the middle of one.
static func ask_permission() -> void:
	if OS.has_feature("android"):
		OS.request_permission(PERMISSION)
	elif OS.has_feature("web"):
		JavaScriptBridge.eval("navigator.mediaDevices?.getUserMedia({ audio: true }).then((sound) => sound.getTracks().forEach((track) => track.stop())).catch(() => {})", true)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _exit_tree() -> void:
	_close()


## Call once it is known who the friend is.
func begin() -> void:
	is_barred = Rivals.is_blocked(link.their_id)
	if Sound.voice and Sound.voice_rules and not is_near and not is_barred:
		want(true)


## Turns voice on or off. Off is off for both: nothing goes out or comes in.
func want(on: bool) -> void:
	is_wanted = on and not is_barred
	_tries = 0
	if is_wanted:
		state = State.WAITING
		ask_permission()
	else:
		_close()
		state = State.OFF
	link.tell_voice(is_wanted)


## Call when this player has blocked the other one.
func bar() -> void:
	is_barred = true
	want(false)


func mute(on: bool) -> void:
	is_muted = on
	if not on and state == State.TALKING and _track == null:
		# There was no microphone before. Maybe it is allowed by now.
		ask_permission()
		_start_sending()
	elif _track:
		_track.call("mute" if on else "unmute")


func is_friend_talking() -> bool:
	return state == State.TALKING and _friend_spoke > 0.0


func am_i_talking() -> bool:
	return state == State.TALKING and not is_muted and _i_spoke > 0.0


## What is going on, in plain words.
func in_words() -> String:
	match state:
		State.OFF:
			return "You seem to be in the same place, so voice is off." if is_near else "Voice is off."
		State.WAITING:
			return "Waiting for your friend to turn voice on."
		State.CONNECTING:
			return "Connecting voice..."
		State.BROKEN:
			return "Voice isn't working right now. The fight goes on without it."
	return "Your microphone is muted." if is_muted else "You can talk to each other."


## The server says who wants to talk, and hands out a pass if both do.
func hear_from_server(said: Dictionary) -> void:
	var on: Variant = said.get("on")
	if on is not Array or on.size() != 2:
		return
	is_friend_in = on[1 - link.side] == true
	if not is_wanted:
		return
	if on[link.side] != true:
		link.tell_voice(true) # It got lost.
	elif not is_friend_in:
		_close()
		state = State.WAITING
	elif _room == null and said.get("url") is String and said.get("pass") is String:
		_open(said.url, said["pass"])


func _open(url: String, token: String) -> void:
	state = State.CONNECTING
	_room = ClassDB.instantiate("LiveKitRoom")
	# The addon crashes when a room is closed while it is still telling its news,
	# so all of it is taken up a moment later. News from an earlier room is old.
	var number := _room.get_instance_id()
	_room.connect("connected", func() -> void: _start_talking.call_deferred(number))
	_room.connect("track_subscribed", func(track: RefCounted, _publication: Variant, _person: Variant) -> void:
		_start_listening.call_deferred(number, track))
	_room.connect("connection_failed", func(_why: Variant) -> void: _fail.call_deferred(number))
	_room.connect("disconnected", func() -> void: _fail.call_deferred(number))
	_room.call("connect_to_room", url, token, {})


static func _constant(where: String, what: String) -> int:
	return ClassDB.class_get_integer_constant(where, what)


func _is_this_room(number: int) -> bool:
	return _room != null and _room.get_instance_id() == number


func _fail(number: int) -> void:
	if not _is_this_room(number):
		return
	_close()
	_tries += 1
	state = State.BROKEN
	if _tries >= TRIES or not is_wanted:
		return
	# A new pass, in case the old one was the trouble.
	await get_tree().create_timer(2.0 * _tries).timeout
	if is_wanted and state == State.BROKEN:
		state = State.WAITING
		link.tell_voice(true)


func _start_talking(number: int) -> void:
	# The addon sometimes says it twice.
	if not _is_this_room(number) or state != State.CONNECTING:
		return
	state = State.TALKING
	_start_sending()


func _start_sending() -> void:
	if not _open_microphone():
		# The friend can still be heard.
		is_muted = true
		return
	var rate := roundi(AudioServer.get_input_mix_rate())
	_source = ClassDB.class_call_static("LiveKitAudioSource", "create", rate, 1, 0)
	_track = ClassDB.class_call_static("LiveKitLocalAudioTrack", "create", "voice", _source)
	_room.call("get_local_participant").call("publish_track", _track, { "source": _constant("LiveKitTrack", "SOURCE_MICROPHONE") })
	if is_muted:
		_track.call("mute")
	# Browsers clean the sound up by themselves.
	if ClassDB.class_exists("LiveKitAudioProcessingModule"):
		_cleaner = ClassDB.class_call_static("LiveKitAudioProcessingModule", "create", {
			"echo_cancellation": true, "noise_suppression": true, "high_pass_filter": true, "auto_gain_control": true,
		})
	if _cleaner:
		_cleaner.call("set_stream_delay_ms", clampi(roundi(AudioServer.get_output_latency() * 1000.0) + 20, 20, 400))
		_played = AudioEffectCapture.new()
		AudioServer.add_bus_effect(0, _played)


func _start_listening(number: int, track: RefCounted) -> void:
	if not _is_this_room(number) or track.call("get_kind") != _constant("LiveKitTrack", "KIND_AUDIO"):
		return
	if _stream:
		_stream.call("close")
	_stream = ClassDB.class_call_static("LiveKitAudioStream", "from_track", track)
	if _player == null:
		if AudioServer.get_bus_index(BUS) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, BUS)
		var sound := AudioStreamGenerator.new()
		sound.mix_rate = 48000.0
		sound.buffer_length = 0.2
		_player = AudioStreamPlayer.new()
		_player.stream = sound
		_player.bus = BUS
		_player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		add_child(_player)
	_player.play()


func _open_microphone() -> bool:
	if OS.has_feature("android") and PERMISSION not in OS.get_granted_permissions():
		return false
	if _mic_users == 0 and AudioServer.set_input_device_active(true) != OK:
		return false
	_mic_users += 1
	_mic_since = Time.get_ticks_msec()
	_is_mic_mine = true
	return true


func _close_microphone() -> void:
	if not _is_mic_mine:
		return
	_is_mic_mine = false
	_mic_users -= 1
	var early := BROWSER_SECONDS - (Time.get_ticks_msec() - _mic_since) / 1000.0
	if OS.has_feature("web") and early > 0.0:
		(Engine.get_main_loop() as SceneTree).create_timer(early, true, false, true).timeout.connect(_stop_microphone)
	else:
		_stop_microphone()


static func _stop_microphone() -> void:
	if _mic_users == 0:
		AudioServer.set_input_device_active(false)


func _close() -> void:
	_close_microphone()
	if _played:
		for i in range(AudioServer.get_bus_effect_count(0) - 1, -1, -1):
			if AudioServer.get_bus_effect(0, i) == _played:
				AudioServer.remove_bus_effect(0, i)
		_played = null
	if _stream:
		_stream.call("close")
		_stream = null
	if _player:
		_player.queue_free()
		_player = null
	_cleaner = null
	_track = null
	_source = null
	if _room:
		var room := _room
		_room = null
		room.set("auto_poll", false) # No more news from this one.
		room.call("disconnect_from_room")
		# Letting go of it right away could hold up the game while it says goodbye.
		(Engine.get_main_loop() as SceneTree).create_timer(GOODBYE, true, false, true).timeout.connect(func() -> void: room.get_instance_id())


func _process(delta: float) -> void:
	_friend_spoke = maxf(0.0, _friend_spoke - delta)
	_i_spoke = maxf(0.0, _i_spoke - delta)
	if _stream and _player and _player.playing:
		_stream.call("poll", _player.get_stream_playback())
		if AudioServer.get_bus_peak_volume_left_db(AudioServer.get_bus_index(BUS), 0) > TALKING:
			_friend_spoke = LINGER
	if _source:
		_send_microphone()


func _send_microphone() -> void:
	if _played:
		var out_rate := roundi(AudioServer.get_mix_rate())
		var portion := out_rate / PORTIONS
		var ready := _played.get_frames_available() / portion * portion
		if ready > 0:
			_cleaner.call("process_reverse_stream", _as_floats(_played.get_buffer(ready)), out_rate, 2)
	var rate: int = _source.call("get_sample_rate")
	var frames := rate / PORTIONS
	# After a hiccup, what is old isn't worth sending.
	var behind := AudioServer.get_input_frames_available()
	if behind > rate / 4:
		AudioServer.get_input_frames(behind - frames)
	while AudioServer.get_input_frames_available() >= frames:
		var heard := AudioServer.get_input_frames(frames)
		if heard.size() < frames:
			break
		var sound := PackedFloat32Array()
		sound.resize(frames)
		for i in frames:
			sound[i] = (heard[i].x + heard[i].y) * 0.5
		if _cleaner:
			sound = _cleaner.call("process_stream", sound, rate, 1)
		if is_muted or sound.size() < frames:
			continue
		if loudness(sound) > TALKING:
			_i_spoke = LINGER
		_source.call("capture_frame", sound, rate, 1, frames)


static func _as_floats(frames: PackedVector2Array) -> PackedFloat32Array:
	return frames.to_byte_array().to_float32_array()


## In decibels, where 0 is as loud as it gets.
static func loudness(sound: PackedFloat32Array) -> float:
	var sum := 0.0
	for i in range(0, sound.size(), 4):
		sum += sound[i] * sound[i]
	return linear_to_db(sqrt(sum * 4.0 / maxi(sound.size(), 1)))


func _notification(what: int) -> void:
	# Nobody should be overheard while the game is in the background.
	if what == NOTIFICATION_APPLICATION_PAUSED and _is_mic_mine:
		AudioServer.set_input_device_active(false)
	elif what == NOTIFICATION_APPLICATION_RESUMED and _is_mic_mine:
		AudioServer.set_input_device_active(true)
