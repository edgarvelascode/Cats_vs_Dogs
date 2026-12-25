class_name ShowSender
extends ShowLine
## Shows this player's fight against the computer to everybody else in the cup.
## The fight itself never waits for this.

## Frames in one message, and after a broken connection.
const BATCH := 4
const MOST := 400

## Shows the server that it is the same player who comes back.
var me := ""
## Who fights whom. See ShowWatcher.show.
var show := {}

var _inputs: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array()]
## How many frames the server has been sent. -1 until it says what it has.
var _sent := -1


func _path() -> String:
	return "show/%s?me=%s" % [room, me]


## Takes what both pets did in the next frame, and gives back exactly what the
## others get to see.
func add(inputs: Array[FightInput]) -> Array[FightInput]:
	var result: Array[FightInput] = []
	for side in 2:
		var packed := inputs[side].pack()
		_inputs[side].append(packed)
		result.append(FightInput.unpack(packed))
	if _inputs[0].size() - _sent >= BATCH:
		send_rest()
	return result


func send_rest() -> void:
	if _sent < 0 or not _is_open():
		return
	while _sent < _inputs[0].size():
		var count := mini(MOST, _inputs[0].size() - _sent)
		for side in 2:
			_socket.send(pack(side, _sent, _inputs[side].slice(_sent, _sent + count)))
		_sent += count


static func pack(side: int, from: int, packed: PackedInt32Array) -> PackedByteArray:
	var message := PackedByteArray()
	message.resize(6 + packed.size() * 2)
	message[0] = side
	message.encode_u32(2, from)
	for i in packed.size():
		message.encode_u16(6 + i * 2, packed[i])
	return message


func _call() -> void:
	_sent = -1
	super()


func _read(said: Dictionary) -> void:
	if said.get("s") != "show":
		return
	_socket.send_text(JSON.stringify(show))
	_sent = clampi(int(said.get("have", 0)), 0, _inputs[0].size())
	send_rest()
