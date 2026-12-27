extends Node
## One of two friends who talk, to try out voice chat for real. Start the online
## server with a LiveKit server (see online_server/src/voice.js), then this twice:
##     godot res://tests/online_voice.tscn -- server=ws://127.0.0.1:8787 room=12345 host
##     godot res://tests/online_voice.tscn -- server=ws://127.0.0.1:8787 room=12345
## Each needs a microphone that hears something. "m" and 16 of 0-9 and a-f instead of
## the code is a room for strangers, who shouldn't get voice. "quiet" is for the
## one without a sound to say, and "quiet_friend" for the other one.

var _said := {}
var _checks := 0
var _failures := 0


func _check(what: String, is_good: bool) -> void:
	_checks += 1
	if not is_good:
		_failures += 1
		print("FAILED: ", what)


func _ready() -> void:
	var words := {}
	for word in OS.get_cmdline_user_args():
		words[word.get_slice("=", 0)] = word.get_slice("=", 1)
	var is_host := "host" in words
	Sound.voice = false # Doesn't get saved.
	Sound.voice_rules = true
	var link := OnlineLink.new()
	link.pet = "Biscuit"
	add_child(link)
	link._code = words.room
	link._me = Crypto.new().generate_random_bytes(16).hex_encode()
	link.lost.connect(func(why: String) -> void: print("LOST ", why))
	link.match_ready.connect(func(_pets: Array[String], _seed: int, _delay: int) -> void: _said.ready = true)
	if not is_host:
		await _wait(1.5)
	if words.room.is_valid_int():
		link._call(("host/" if is_host else "join/") + words.room)
	else:
		link._code = words.room
		link._me = ""
		link._call(("host/" if is_host else "join/") + words.room)
	await _until(func() -> bool: return _said.has("ready"), 40.0)
	_check("The match is on", _said.has("ready"))
	if not words.room.is_valid_int():
		_check("Strangers can't talk", link.voice == null)
		_done()
		return
	_check("Friends can talk", link.voice != null)
	if link.voice == null:
		_done()
		return
	print("near: ", link.voice.is_near)
	_check("Voice starts off", link.voice.state == VoiceChat.State.OFF)
	if is_host:
		link.voice.want(true)
		await _wait(2.0)
		_check("Nobody talks before both want to", link.voice.state == VoiceChat.State.WAITING and link.voice._room == null)
	else:
		await _until(func() -> bool: return link.voice.is_friend_in, 5.0)
		_check("The friend wants to talk", link.voice.is_friend_in and link.voice.state == VoiceChat.State.OFF)
		await _wait(3.0)
		link.voice.want(true)
	var asked := Time.get_ticks_msec()
	await _until(func() -> bool: return link.voice.state == VoiceChat.State.TALKING, 25.0)
	print("Connecting took %d ms" % (Time.get_ticks_msec() - asked))
	_check("Connected", link.voice.state == VoiceChat.State.TALKING)
	var heard := await _until(link.voice.is_friend_talking, 8.0)
	_check("The friend is heard", heard or "quiet_friend" in words)
	_check("I am heard", "quiet" in words or await _until(link.voice.am_i_talking, 4.0))
	await _wait(3.0)
	if is_host:
		link.voice.mute(true)
		await _wait(5.0)
		link.voice.mute(false)
		await _wait(4.0)
		var before := Time.get_ticks_msec()
		link.voice.want(false)
		print("Hanging up took %d ms" % (Time.get_ticks_msec() - before))
		await _wait(2.0)
		_check("Off is off", link.voice._room == null and not AudioServer.get_input_frames_available() > 4800)
	else:
		await _wait(2.0)
		_check("Muted is quiet", not await _until(link.voice.is_friend_talking, 1.5))
		_check("Heard again", "quiet_friend" in words or await _until(link.voice.is_friend_talking, 6.0))
		await _until(func() -> bool: return link.voice.state != VoiceChat.State.TALKING, 9.0)
		_check("Off for both", link.voice.state == VoiceChat.State.WAITING and link.voice._room == null)
		await _wait(2.0)
	_done()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _until(what: Callable, seconds: float) -> bool:
	var until := Time.get_ticks_msec() + seconds * 1000.0
	while not what.call():
		if Time.get_ticks_msec() > until:
			return false
		await get_tree().process_frame
	return true


func _done() -> void:
	print("%d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures else 0)
