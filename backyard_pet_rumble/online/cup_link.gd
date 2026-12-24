class_name CupLink
extends Node
## The line to an online Friends cup. The server knows who plays whom, and sends
## the whole cup after every change. See online_server/src/cup.js.

## Something about the cup is different now. Look at `cup`.
signal changed
## It's over, with the reason in plain words.
signal lost(reason: String)

## The open cup, in case the phone closes the game in the meantime.
const FILE := "user://cup.cfg"
## The server keeps a cup this long after somebody was last there.
const CUP_SECONDS := 3600.0
const SIGN_OF_LIFE := 20.0
const PATIENCE := 12.0
const NAP := 3.0
const REASONS := {
	"no_room": "There is no cup with that code.",
	"full": "That cup is already full.",
	"started": "That cup has already started.",
	"version": "You two have different versions of the game. Get the newest one.",
	"left": "You have left this cup.",
	"closed": "The host has closed the cup.",
	"timeout": "Nobody was there anymore, so the cup was closed.",
	"banned": "You can't play online for now, because other players reported you.",
}

var code := ""
var is_host := false
## Shows the server that it is the same player who comes back.
var me := ""
var pet := ""
var look := Vector2i.ZERO
## What the server said last: "phase", "level", "you", "people", "entrants",
## "rounds" and "rooms". Empty before that.
var cup := {}
var trouble := ""

var _socket: WebSocketPeer
var _silence := 0.0
var _alive_in := SIGN_OF_LIFE
var _retry_in := 0.0
var _is_done := false
var _last_frame := 0.0
var _is_introduced := false
## Results that the server may not have heard yet, as [round, at, side].
var _results: Array[Array] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## The cup this player is still in, as "code", "me", "host" and "pet".
static func open_cup_of_mine() -> Dictionary:
	var saved := ConfigFile.new()
	if saved.load(FILE) != OK or saved.get_value("cup", "until", 0.0) < Time.get_unix_time_from_system():
		return {}
	var result := {}
	for key in ["code", "me", "host", "pet"]:
		result[key] = saved.get_value("cup", key, "")
	return result


func open() -> void:
	is_host = true
	me = Crypto.new().generate_random_bytes(16).hex_encode()
	code = "%05d" % randi_range(0, 99999)
	_call()


func join(which: String) -> void:
	me = Crypto.new().generate_random_bytes(16).hex_encode()
	code = which
	_call()


func come_back() -> void:
	var mine := open_cup_of_mine()
	code = mine.code
	me = mine.me
	is_host = mine.host
	_call()


## Before the cup starts, everybody can still change pets.
func introduce() -> void:
	_tell({ "t": "me", "name": Rivals.my_name(), "id": Rivals.my_id(), "pet": pet, "look": [look.x, look.y] })


func set_level(level: int) -> void:
	_tell({ "t": "level", "level": level })


## `bots` are names of pets that the computer may play.
func start(bots: Array, size: int) -> void:
	_tell({ "t": "start", "bots": bots, "size": size })


func start_again() -> void:
	_tell({ "t": "again" })


## Tells who won. The server gets to hear it again after a broken connection.
func report(round_index: int, at: int, side: int) -> void:
	_results.append([round_index, at, side])
	_tell_result(_results[-1])


func leave() -> void:
	_tell({ "t": "bye" })
	hang_up()


func hang_up() -> void:
	_is_done = true
	DirAccess.remove_absolute(FILE)
	if _socket:
		_socket.poll()
		_socket.close()
		_socket.poll()
	queue_free()


## The next fight of this player: "round", "at", "side" (0 or 1), "room" (empty
## against the computer) and "rival", the other entrant. Empty while there is
## nothing to do but wait.
func my_fight() -> Dictionary:
	if cup.get("phase") != "on":
		return {}
	var rounds: Array = cup.rounds
	for i in rounds.size() - 1:
		for at in rounds[i + 1].size():
			var pair: Array = rounds[i].slice(at * 2, at * 2 + 2)
			if int(rounds[i + 1][at]) != -1 or -1 in pair.map(func(one: float) -> int: return int(one)):
				continue
			for side in 2:
				if int(cup.entrants[int(pair[side])].person) == int(cup.you):
					return {
						"round": i, "at": at, "side": side,
						"room": cup.rooms.get("%d-%d" % [i, at], ""),
						"rival": cup.entrants[int(pair[1 - side])],
					}
	return {}


## Whether this player can still win the cup.
func is_in() -> bool:
	if cup.get("phase") != "on":
		return false
	var rounds: Array = cup.rounds
	for i in rounds.size() - 1:
		for at in rounds[i].size():
			var entrant := int(rounds[i][at])
			if entrant >= 0 and int(cup.entrants[entrant].person) == int(cup.you) and int(rounds[i + 1][at / 2]) not in [-1, entrant]:
				return false
	return true


func _call() -> void:
	_silence = 0.0
	_is_introduced = false
	_socket = WebSocketPeer.new()
	var version := str(ProjectSettings.get_setting("application/config/version"))
	var address := "%s/cup/%s?v=%s&me=%s&who=%s%s" % [OnlineLink.server(), code, version, me, Rivals.my_id(), "&host=1" if is_host else ""]
	if _socket.connect_to_url(address) != OK:
		_give_up("Can't reach the server.")


func _process(delta: float) -> void:
	if _is_done:
		return
	var now := Time.get_unix_time_from_system()
	var was_away := _last_frame > 0.0 and now - _last_frame > NAP
	_last_frame = now
	if was_away and cup:
		_retry_in = 0.05 # The line may be dead by now, and nobody would say so.
	if _retry_in > 0.0:
		_retry_in -= delta
		if _retry_in <= 0.0:
			_call()
		return
	if _socket == null:
		return
	_silence += delta
	_alive_in -= delta
	if _alive_in < 0.0 and _socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_alive_in = SIGN_OF_LIFE
		_socket.send_text(OnlineLink.ALIVE)
	_socket.poll()
	var socket := _socket
	while socket == _socket and not _is_done and socket.get_available_packet_count() > 0:
		_silence = 0.0
		_read(socket.get_packet().get_string_from_utf8())
	if _is_done or socket != _socket or _retry_in > 0.0:
		return
	match _socket.get_ready_state():
		WebSocketPeer.STATE_CLOSED:
			var reason := _socket.get_close_reason()
			if reason in REASONS or reason == "taken":
				_turned_away(reason)
			elif cup:
				trouble = "Getting back to the server..."
				changed.emit()
				_retry_in = 2.0
			else:
				_give_up("Can't reach the server. Are you online?")
		WebSocketPeer.STATE_CONNECTING when _silence > PATIENCE:
			if cup:
				_retry_in = 2.0
			else:
				_give_up("Can't reach the server. Are you online?")
		WebSocketPeer.STATE_OPEN when _silence > SIGN_OF_LIFE * 1.8:
			_retry_in = 0.05


func _read(text: String) -> void:
	var said: Variant = JSON.parse_string(text)
	if said is not Dictionary:
		return
	var what := str(said.get("s", ""))
	if what in REASONS or what == "taken":
		_turned_away(what)
	elif what == "cup" and _makes_sense(said):
		trouble = ""
		cup = said
		if cup.get("phase") == "lobby":
			_results.clear()
		_remember()
		if not _is_introduced:
			_is_introduced = true
			introduce()
			_results.map(_tell_result)
		changed.emit()


## The server passes on what other people's games have said.
func _makes_sense(said: Dictionary) -> bool:
	if said.get("people") is not Array or said.get("entrants") is not Array or said.get("rounds") is not Array or said.get("rooms") is not Dictionary:
		return false
	return int(said.get("you", -1)) in range(said.people.size())


func _turned_away(reason: String) -> void:
	if reason == "taken" and cup.is_empty():
		open()
	else:
		_give_up(REASONS.get(reason, "The connection was lost."))


func _tell_result(result: Array) -> void:
	_tell({ "t": "won", "round": result[0], "at": result[1], "side": result[2] })


func _tell(message: Dictionary) -> void:
	if _socket and _socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_socket.send_text(JSON.stringify(message))


func _remember() -> void:
	var saved := ConfigFile.new()
	for pair: Array in [["code", code], ["me", me], ["host", is_host], ["pet", pet], ["until", Time.get_unix_time_from_system() + CUP_SECONDS]]:
		saved.set_value("cup", pair[0], pair[1])
	saved.save(FILE)


func _give_up(reason: String) -> void:
	if _is_done:
		return
	_is_done = true
	DirAccess.remove_absolute(FILE)
	lost.emit(reason)
