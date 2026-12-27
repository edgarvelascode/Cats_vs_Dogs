class_name OnlineLink
extends Node
## The line to another player. A small server (see online_server/) introduces
## the two and passes messages on. What goes over it is the name the player made
## up, a random id, the chosen pet and the buttons.

## A room is open, and somebody else can type in this code.
signal room_opened(code: String)
## The server is looking for a rival.
signal searching
## The room is there, but the friend who opened it is out of the game.
signal friend_away
## Both sides are ready. `pets` are the names of the left and the right pet.
signal match_ready(pets: Array[String], seed_value: int, delay: int)
signal message_came(message: PackedByteArray)
## The other player wants to go again.
signal rematch_asked
## The connection was gone for a moment, on either side, and is back.
signal line_back
signal emote_came(index: int)
## It's over, with the reason in plain words.
signal lost(reason: String)

const SERVER_SETTING := "online/server"
const PINGS := 6
## Seconds between two checks of the connection during a fight.
const BEAT := 2.0
## Up to how many milliseconds, there and back, it counts as good and as fair.
const GOOD_LAG := 130.0
const FAIR_LAG := 260.0
## Seconds without a word from the server or the other player.
const PATIENCE := 12.0
## How long the server keeps a place free for a player whose connection broke.
const HOLD := 25.0
## Seconds between two signs of life while waiting for a rival.
const SIGN_OF_LIFE := 20.0
## The server keeps a room this long after its host was last there.
const ROOM_SECONDS := 3600.0
## The open room, in case the phone closes the game in the meantime.
const ROOM_FILE := "user://room.cfg"
## A gap this long between two frames means that the player was in another app.
const NAP := 3.0
## A sign of life, which the server sends right back.
const ALIVE := "\"alive\""
const REASONS := {
	"no_room": "There is no room with that code.",
	"full": "That room is already full.",
	"version": "You two have different versions of the game. Get the newest one.",
	"left": "The other player left.",
	"away": "You were away for too long, so this fight is over.",
	"timeout": "Nobody came, so the room was closed.",
	"banned": "You can't play online for now, because other players reported you.",
}

## Which pet is played on this device, 0 or 1.
var side := 0
## Name of the pet the player chose.
var pet := ""
var look := Vector2i.ZERO
## The looks of the left and the right pet, once both are known.
var looks: Array[Vector2i] = [Vector2i.ZERO, Vector2i.ZERO]
## Their frames, for the name and the life bar.
var frames: Array[Vector2i] = [Vector2i.ZERO, Vector2i.ZERO]
## What the other player goes by, and what tells them from others of that name.
var their_name := ""
var their_id := ""
## A fight in an online Friends cup. Its players wait for each other for as
## long as it takes.
var is_cup := false
## Whether the yard joins in. Only when both players like that.
var surprises := false
## Milliseconds to the other player and back, or to the server while waiting.
## -1 before anybody knows.
var lag := -1.0
## Lets the two talk, if the server says that they may. Only friends do.
var voice: VoiceChat
## What is wrong with the connection right now, in plain words, or nothing.
var trouble := ""

var _socket: WebSocketPeer
var _code := ""
var _path := ""
var _cup_code := ""
var _is_matched := false
var _tries := 0
var _retry_in := 0.0
var _silence := 0.0
var _is_done := false
var _their_pet := ""
## Tag team: the partner picked on this device, then the other player's, and the
## two in the order of the sides. The list stays empty unless both picked one.
var partner := ""
var partner_look := Vector2i.ZERO
var partners: Array = []
var partner_looks: Array[Vector2i] = [Vector2i.ZERO, Vector2i.ZERO]
var _their_partner := ""
var _their_partner_look := Vector2i.ZERO
var _pings: Array[float] = []
var _ping_sent := 0.0
var _wants_again := [false, false]
var _is_playing := false
## Matches on this line so far, and the rounds that were played in this one.
var _matches := 0
var _rounds: Array[Dictionary] = []
var _their_look := Vector2i.ZERO
var _their_frames := Vector2i.ZERO
var _they_like_surprises := false
## Opens this player's place in the room again.
var _key := ""
## Seconds since the connection broke, or -1.
var _away_for := -1.0
var _alive_in := SIGN_OF_LIFE
var _alive_at := 0
var _beat_in := BEAT
## Shows the server that it is the same player who comes back to a room.
var _me := ""
var _last_frame := 0.0
## Whether the server has put this player on a list before.
var _has_waited := false


static func server() -> String:
	# Tests can bring their own.
	for word in OS.get_cmdline_user_args():
		if word.begins_with("server="):
			return word.trim_prefix("server=")
	if OS.has_feature("web"):
		return _server_of_page()
	return ProjectSettings.get_setting(SERVER_SETTING, "")


## In a browser, only the page that the server itself sends (/play) can go
## online. It says so with "petRumbleOnline". Other pages may not call servers.
static func _server_of_page() -> String:
	var address: Variant = JavaScriptBridge.eval("window.petRumbleOnline ? location.origin.replace(/^http/, 'ws') : ''", true)
	return address if address is String else ""


## The address of a page for people on the same server.
static func page(what: String) -> String:
	return "%s/%s" % [server().replace("wss://", "https://").replace("ws://", "http://"), what]


static func is_possible() -> bool:
	return server() != ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func open_room() -> void:
	_code = "%05d" % randi_range(0, 99999)
	_me = Crypto.new().generate_random_bytes(16).hex_encode()
	_call("host/" + _code)


## The room that this player still has open, as "code", "me" and "pet".
static func open_room_of_mine() -> Dictionary:
	var saved := ConfigFile.new()
	if saved.load(ROOM_FILE) != OK or saved.get_value("room", "until", 0.0) < Time.get_unix_time_from_system():
		return {}
	return { "code": saved.get_value("room", "code", ""), "me": saved.get_value("room", "me", ""), "pet": saved.get_value("room", "pet", "") }


## Goes back to it, with the same code.
func return_to_room() -> void:
	var room := open_room_of_mine()
	_code = room.code
	_me = room.me
	_call("host/" + _code)


func join_room(code: String) -> void:
	_code = code
	_me = Crypto.new().generate_random_bytes(16).hex_encode()
	_call("join/" + code)


## Goes to the room that was set aside for a fight in a cup.
func enter_room(code: String, is_host: bool, me: String, cup_code: String) -> void:
	is_cup = true
	_cup_code = cup_code
	_code = code
	_me = me
	_call(("host/" if is_host else "join/") + code)


func find_rival() -> void:
	_call("find")


func send(message: PackedByteArray) -> void:
	if _socket and _socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_socket.send(message)


## Tells the server whether this player wants to talk. The answer goes to `voice`.
func tell_voice(is_wanted: bool) -> void:
	_tell({ "t": "voice", "on": is_wanted })


func send_emote(index: int) -> void:
	_tell({ "t": "emote", "n": index })


## Call while the other side is silent. A line can be dead without a sound.
func check_line() -> void:
	if _key and _is_playing and trouble == "" and _silence > 4.0:
		_socket.close(-1)
		_come_back()


## Starts another match as soon as both sides have asked. Set `pet` and `look`
## first to come back as somebody else.
func ask_again() -> void:
	_wants_again[side] = true
	_tell_again()
	_go_again()


## Tells the server who has won a round, for the leaderboard. It counts once the
## other side says the same.
func tell_round(round_number: int, winner: int) -> void:
	_rounds.append({ "t": "round", "match": _matches, "round": round_number, "winner": winner, "name": Rivals.my_name() })
	_tell(_rounds[-1])


## Lets everybody else in the cup watch. See ShowWatcher.show.
func tell_sidelines(show: Dictionary) -> void:
	_tell(show)


func is_rival_ready() -> bool:
	return _wants_again[1 - side]


func _tell_again() -> void:
	_tell({ "t": "again", "pet": pet, "look": [look.x, look.y], "mate": partner, "mate_look": [partner_look.x, partner_look.y] })


func hang_up() -> void:
	_is_done = true
	_forget_room()
	if _socket:
		_socket.close()
		_socket.poll()
	queue_free()


func _call(path: String) -> void:
	_path = path
	_silence = 0.0
	_socket = WebSocketPeer.new()
	var version := str(ProjectSettings.get_setting("application/config/version"))
	var address := "%s/%s?v=%s&by=%s&back=1" % [server(), path, version, "touch" if Controls.is_touching else "keys"]
	address += "&who=%s&proof=%s" % [Rivals.my_id(), Rivals.my_proof()]
	if path == "find" and Rivals.blocked():
		address += "&no=" + ",".join(Rivals.blocked().slice(-40))
	if _me and (_code.is_valid_int() or is_cup):
		address += "&me=" + _me
	if is_cup:
		address += "&cup=" + _cup_code
	if _away_for >= 0.0:
		address += "&side=%d&key=%s" % [side, _key]
	if _socket.connect_to_url(address) != OK:
		_give_up("Can't reach the server.")


func _process(delta: float) -> void:
	if _is_done:
		return
	var now := Time.get_unix_time_from_system()
	var was_away := _last_frame > 0.0 and now - _last_frame > NAP
	_last_frame = now
	if was_away and _is_waiting():
		# The line may be dead by now, and nobody would say so.
		_wait_again(0.0)
	if _away_for >= 0.0:
		_away_for += delta
		if _away_for > HOLD:
			_give_up("The connection was lost.")
			return
	if _retry_in > 0.0:
		_retry_in -= delta
		if _retry_in <= 0.0:
			_call(_path)
		return
	if _socket == null:
		return
	_silence += delta
	_alive_in -= delta
	if _alive_in < 0.0 and not _is_matched:
		_alive_in = SIGN_OF_LIFE
		if _socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
			_alive_at = Time.get_ticks_msec()
			_socket.send_text(ALIVE)
	_beat_in -= delta
	if _is_playing and _beat_in < 0.0:
		_beat_in = BEAT
		_tell({ "t": "beat", "at": Time.get_ticks_msec() })
	_socket.poll()
	var socket := _socket
	while socket == _socket and not _is_done and socket.get_available_packet_count() > 0:
		_silence = 0.0
		var packet := socket.get_packet()
		if socket.was_string_packet():
			_read(packet.get_string_from_utf8())
		else:
			message_came.emit(packet)
	if _is_done or socket != _socket or _retry_in > 0.0:
		return
	match _socket.get_ready_state():
		WebSocketPeer.STATE_CLOSED:
			if _is_waiting() and _socket.get_close_reason() == "":
				_wait_again(2.0)
			elif _is_playing and _key and _socket.get_close_code() != 1000:
				_come_back()
			else:
				# The last words can get lost, but the reason for hanging up doesn't.
				_turned_away(_socket.get_close_reason())
		WebSocketPeer.STATE_CONNECTING when _away_for >= 0.0 and _silence > 4.0:
			_come_back()
		WebSocketPeer.STATE_CONNECTING when _is_waiting() and _silence > PATIENCE:
			_wait_again(2.0)
		WebSocketPeer.STATE_OPEN when _is_waiting() and _silence > SIGN_OF_LIFE * 1.8:
			_wait_again(0.0)
		WebSocketPeer.STATE_CONNECTING when _silence > PATIENCE:
			_give_up("Can't reach the server. Are you online?")
		WebSocketPeer.STATE_OPEN when _is_matched and not _is_playing and _silence > PATIENCE:
			_give_up("The other player doesn't answer.")


## 0 for none, 1 for slow, 2 for fair and 3 for good. -1 before anybody knows.
func quality() -> int:
	if trouble or _is_playing and _silence > BEAT * 2.0:
		return 0
	if lag < 0.0:
		return -1
	return 3 if lag < GOOD_LAG else 2 if lag < FAIR_LAG else 1


func _notice_lag(sent_at: int) -> void:
	var now := float(Time.get_ticks_msec() - sent_at)
	lag = now if lag < 0.0 else lerpf(lag, now, 0.4)


func _read(text: String) -> void:
	if text == ALIVE:
		_notice_lag(_alive_at)
		return
	var said: Variant = JSON.parse_string(text)
	if said is not Dictionary:
		return
	match said.get("s", ""):
		"waiting":
			_has_waited = true
			trouble = ""
			_alive_in = 0.3
			if _path == "find":
				searching.emit()
			elif _code.is_valid_int():
				_remember_room()
				room_opened.emit(_code)
		"knocking":
			_has_waited = true
			trouble = ""
			# Most friends answer right away.
			get_tree().create_timer(1.5).timeout.connect(func() -> void:
				if not _is_matched and not _is_done:
					friend_away.emit())
		"knock":
			_socket.send_text("\"here\"")
		"room":
			_code = str(said.get("code", ""))
			_socket.close()
			_call(("host/" if said.get("host") else "join/") + _code)
		"go":
			_is_matched = true
			_forget_room()
			side = 0 if said.get("side") == 0 else 1
			_key = str(said.get("key", ""))
			if said.get("voice") == true and VoiceChat.is_possible():
				voice = VoiceChat.new()
				voice.link = self
				voice.is_near = said.get("near") == true
				add_child(voice)
			_tell({ "t": "hello", "pet": pet, "look": [look.x, look.y], "mate": partner, "mate_look": [partner_look.x, partner_look.y], "frames": [Wardrobe.frames().x, Wardrobe.frames().y], "yard": Sound.surprises, "name": Rivals.my_name(), "id": Rivals.my_id() })
		"away":
			trouble = "Your rival's connection broke. Waiting..."
			if not _is_playing:
				_give_up("The connection was lost.")
		"back":
			_away_for = -1.0
			trouble = ""
			line_back.emit()
			for played in _rounds: # Some may have got lost.
				_tell(played)
			if _wants_again[side]:
				_tell_again()
		"voice" when voice:
			voice.hear_from_server(said)
		"taken", "no_room", "full", "version", "left", "timeout", "banned":
			_turned_away(said.s)
	match said.get("t", ""):
		"hello":
			_meet(said)
			their_name = Rivals.shown(str(said.get("name", "")))
			their_id = str(said.get("id", ""))
			if not their_id.is_valid_hex_number() or their_id.length() != 16:
				their_id = ""
			if Rivals.is_blocked(their_id) and not is_cup:
				_give_up("You have blocked this player.")
				return
			if voice:
				voice.begin()
			_they_like_surprises = said.get("yard") == true
			if side == 0:
				_ping()
		"beat":
			_tell({ "t": "echo", "at": said.get("at", 0) })
		"echo":
			_notice_lag(int(said.get("at", 0)))
		"ping":
			_tell({ "t": "pong" })
		"pong" when side == 0 and _pings.size() < PINGS:
			_pings.append(Time.get_ticks_msec() - _ping_sent)
			if _pings.size() < PINGS:
				_ping()
			else:
				_propose()
		"start" when side == 1 and not _is_playing:
			_start(int(said.get("seed", 0)), clampi(int(said.get("delay", 4)), 2, 20))
		"emote":
			emote_came.emit(int(said.get("n", -1)))
		"again":
			_meet(said)
			_wants_again[1 - side] = true
			rematch_asked.emit()
			_go_again()


## Takes down who the other player has picked.
func _meet(said: Dictionary) -> void:
	_their_pet = str(said.get("pet", _their_pet))
	_their_partner = str(said.get("mate", ""))
	var theirs: Variant = said.get("mate_look")
	_their_partner_look = Wardrobe.checked(Vector2i(int(theirs[0]), int(theirs[1]))) if theirs is Array and theirs.size() == 2 else Vector2i.ZERO
	var worn: Variant = said.get("look")
	if worn is Array and worn.size() == 2:
		_their_look = Wardrobe.checked(Vector2i(int(worn[0]), int(worn[1])))
	# Older versions of the game don't send any.
	var framed: Variant = said.get("frames")
	if framed is Array and framed.size() == 2:
		_their_frames = Wardrobe.checked_frames(Vector2i(int(framed[0]), int(framed[1])))


## The server hung up, for one of its reasons or for none at all.
func _turned_away(reason: String) -> void:
	if _away_for >= 0.0:
		_give_up(REASONS.away if reason == "no_room" else "The connection was lost.")
	elif reason == "taken" and not is_cup:
		open_room()
	elif reason == "no_room" and is_cup:
		_socket = null
		_retry_in = 1.5
	elif reason == "no_room" and _code.begins_with("m") and _tries < 12:
		# The other one was sent to the same room and will be there soon.
		_tries += 1
		_retry_in = 0.4
	else:
		_give_up(REASONS.get(reason,
			"The connection was lost." if _is_matched else "Can't reach the server. Are you online?"))


## Whether the server has this player on its list, and nobody to fight yet.
func _is_waiting() -> bool:
	return _has_waited and not _is_matched and (is_cup or not _path.contains("/m"))


## Calls again and takes the same place. A room keeps its code.
func _wait_again(pause: float) -> void:
	trouble = "Getting back to the server..."
	_socket = null
	if pause > 0.0:
		_retry_in = pause
	else:
		_retry_in = 0.0
		_call(_path)


func _remember_room() -> void:
	var saved := ConfigFile.new()
	saved.set_value("room", "code", _code)
	saved.set_value("room", "me", _me)
	saved.set_value("room", "pet", pet)
	saved.set_value("room", "until", Time.get_unix_time_from_system() + ROOM_SECONDS)
	saved.save(ROOM_FILE)


func _forget_room() -> void:
	if is_cup:
		return # Not one of those.
	DirAccess.remove_absolute(ROOM_FILE)


## Knocks at the same room again, quickly at first.
func _come_back() -> void:
	trouble = "Connection lost. Getting it back..."
	_retry_in = 0.2 if _away_for < 0.0 else 1.0
	_away_for = maxf(_away_for, 0.0)
	_path = "back/" + _code


func _ping() -> void:
	_ping_sent = Time.get_ticks_msec()
	_tell({ "t": "ping" })


## The host settles how long buttons need to travel, a little on the safe side.
func _propose() -> void:
	_pings.sort()
	var there_and_back := _pings[_pings.size() - 2]
	lag = there_and_back
	var delay := clampi(ceili(there_and_back / 2.0 / 16.7) + 2, 3, 14)
	var seed_value := randi() % 1000000
	_tell({ "t": "start", "seed": seed_value, "delay": delay })
	_start(seed_value, delay)


func _start(seed_value: int, delay: int) -> void:
	_is_playing = true
	_matches += 1
	_rounds.clear()
	_beat_in = 0.2
	_wants_again = [false, false]
	var names: Array[String] = [pet, _their_pet]
	looks = [look, _their_look]
	partners = [partner, _their_partner] if partner and _their_partner else []
	partner_looks = [partner_look, _their_partner_look]
	frames = [Wardrobe.frames(), _their_frames]
	surprises = Sound.surprises and _they_like_surprises
	if side == 1:
		names.reverse()
		looks.reverse()
		partners.reverse()
		partner_looks.reverse()
		frames.reverse()
	match_ready.emit(names, seed_value, delay)


func _go_again() -> void:
	if _wants_again != [true, true]:
		return
	_is_playing = false
	_wants_again = [false, false]
	_pings.clear()
	if side == 0:
		_ping()


func _tell(message: Dictionary) -> void:
	if _socket and _socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_socket.send_text(JSON.stringify(message))


func _give_up(reason: String) -> void:
	if _is_done:
		return
	_is_done = true
	_forget_room()
	lost.emit(reason)
