class_name ShowLine
extends Node
## A line to the server that carries a fight of a Friends cup to the sidelines.
## It calls again until it is hung up. See online_server/src/tape.js for what
## travels over it, and ShowSender and ShowWatcher for the two ends.

const SIGN_OF_LIFE := 20.0
const PATIENCE := 8.0

## The room of the fight.
var room := ""
## The server closed the room: the fight is over, or its player has left.
var is_closed := false
## The line to the server, or that of a player, is broken right now.
var is_waiting := false

var _socket: WebSocketPeer
var _silence := 0.0
var _alive_in := SIGN_OF_LIFE
var _retry_in := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_call()


func hang_up() -> void:
	is_closed = true
	if _socket:
		_socket.poll()
		_socket.close()
		_socket.poll()
	queue_free()


## The path on the server, with whatever it needs to know.
func _path() -> String:
	return ""


func _read(_said: Dictionary) -> void:
	pass


func _take(_message: PackedByteArray) -> void:
	pass


func _call() -> void:
	_silence = 0.0
	_socket = WebSocketPeer.new()
	_socket.inbound_buffer_size = 1 << 20 # All of a long fight may come at once.
	_socket.max_queued_packets = 4096
	var version := str(ProjectSettings.get_setting("application/config/version"))
	_socket.connect_to_url("%s/%s&v=%s&who=%s" % [OnlineLink.server(), _path(), version, Rivals.my_id()])


func _is_open() -> bool:
	return _socket and _socket.get_ready_state() == WebSocketPeer.STATE_OPEN


func _process(delta: float) -> void:
	if is_closed:
		return
	if _retry_in > 0.0:
		_retry_in -= delta
		if _retry_in <= 0.0:
			_call()
		return
	_silence += delta
	_alive_in -= delta
	if _alive_in < 0.0 and _is_open():
		_alive_in = SIGN_OF_LIFE
		_socket.send_text(OnlineLink.ALIVE)
	_socket.poll()
	while not is_closed and _socket.get_available_packet_count() > 0:
		_silence = 0.0
		var packet := _socket.get_packet()
		if not _socket.was_string_packet():
			_take(packet)
			continue
		var said: Variant = JSON.parse_string(packet.get_string_from_utf8())
		if said is not Dictionary:
			continue
		match said.get("s", ""):
			"left", "timeout", "banned", "taken":
				is_closed = true
			"away":
				is_waiting = true
			"back", "watching", "show":
				is_waiting = false
		_read(said)
	if is_closed:
		return
	var state := _socket.get_ready_state()
	var is_dead := state == WebSocketPeer.STATE_CLOSED or state == WebSocketPeer.STATE_CONNECTING and _silence > PATIENCE or _silence > SIGN_OF_LIFE * 1.8
	if is_dead:
		is_waiting = true
		_retry_in = 1.5
