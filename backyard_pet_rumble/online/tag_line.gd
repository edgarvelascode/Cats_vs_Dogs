class_name TagLine
extends ShowLine
## The line to the other players of a tag team fight in a cup, up to four of
## them. Every one has a seat: 0 and 1 are the pets that start on the left and
## on the right, 2 and 3 their partners. All devices run the whole fight, and
## only the buttons travel, by way of the server. See online_server/src/tag.js.

## Everybody is here, or has been waited for long enough. See `go`.
signal began

const BATCH := 2
const MOST := 400
const CHECK_FRAMES := 60

## Shows the server that it is the same player who comes back.
var me := ""
var seat := 0
## The seats that people sit in. The computer has the others.
var people: Array[int] = []
## What the server said to start with: "seed", "delay" and "yard". Empty before.
var go := {}
## Seat -> the first frame from which the computer plays it, its player gone.
var gone := {}
## The fights have drifted apart, so there is no point in going on.
var is_broken := false

var _inputs: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
var _pending := FightInput.new()
## How many of my own frames the server has been sent.
var _sent := 0
var _my_checks := {} ## Frame -> digest.
var _their_checks := {} ## Frame -> digests.


func _path() -> String:
	var seats := ",".join(people.map(func(one: int) -> String: return str(one)))
	return "tag/%s?me=%s&seat=%d&people=%s&from=%d" % [room, me, seat, seats, _known()]


## How many frames of everybody else are here already.
func _known() -> int:
	var result := 1 << 30
	for one in people:
		if one != seat and not one in gone:
			result = mini(result, _inputs[one].size())
	return 0 if go.is_empty() or result == 1 << 30 else result


func hang_up() -> void:
	if _is_open():
		_socket.send_text(JSON.stringify({ "t": "bye" }))
	super()


## Call every frame, also while waiting, so no press gets lost.
func hear(input: FightInput) -> void:
	_pending.merge(input)


## Whether everybody who has to be heard is known for this frame.
func is_ready(frame: int) -> bool:
	return not go.is_empty() and people.all(func(one: int) -> bool:
		return _inputs[one].size() > frame or one in gone and frame >= gone[one])


## What each seat pressed for this frame, or nothing where the computer plays.
## Call once for every frame that is played.
func take(frame: int) -> Array:
	_inputs[seat].append(_pending.pack())
	_pending = FightInput.new()
	if _inputs[seat].size() - _sent >= BATCH:
		_send()
	var result := [null, null, null, null]
	for one in people:
		if not (one in gone and frame >= gone[one]):
			result[one] = FightInput.unpack(_inputs[one][frame])
	return result


## Call after playing a frame, with how many have been played.
func compare(frame: int, fight: Fight) -> void:
	if frame % CHECK_FRAMES:
		return
	_my_checks[frame] = fight.digest()
	if _is_open():
		_socket.send_text(JSON.stringify({ "t": "check", "frame": frame, "digest": _my_checks[frame] }))
	_match_checks(frame)


func _match_checks(frame: int) -> void:
	if frame not in _my_checks:
		return
	for digest: int in _their_checks.get(frame, []):
		is_broken = is_broken or digest != _my_checks[frame]
	_their_checks.erase(frame)


func _send() -> void:
	if not _is_open() or go.is_empty():
		return
	while _sent < _inputs[seat].size():
		var count := mini(MOST, _inputs[seat].size() - _sent)
		_socket.send(ShowSender.pack(seat, _sent, _inputs[seat].slice(_sent, _sent + count)))
		_sent += count


func _read(said: Dictionary) -> void:
	match said.get("s", ""):
		"tag":
			if go.is_empty():
				_socket.send_text(JSON.stringify({ "t": "ready", "yard": Sound.surprises }))
			else:
				# Back after a broken connection: say again what didn't arrive.
				_sent = clampi(int(said.get("have", 0)), int(go.delay), _inputs[seat].size())
				_send()
		"go":
			if said.get("people") is not Array or said.get("gone") is not Dictionary:
				return
			var is_first := go.is_empty()
			if is_first:
				go = { "seed": int(said.get("seed", 0)), "delay": clampi(int(said.get("delay", 4)), 2, 20), "yard": said.get("yard") == true }
				people.assign(said.people.map(func(one: Variant) -> int: return clampi(int(one), 0, 3)))
				# What is pressed counts a little later, so nothing happens at first.
				for one in 4:
					for i in go.delay:
						_inputs[one].append(1)
				_sent = go.delay
			for one: String in said.gone:
				gone[clampi(int(one), 0, 3)] = int(said.gone[one])
			if is_first:
				began.emit()
		"gone":
			gone[clampi(int(said.get("seat", 0)), 0, 3)] = int(said.get("at", 0))
		"check":
			var frame := int(said.get("frame", 0))
			if not frame in _their_checks:
				_their_checks[frame] = []
			_their_checks[frame].append(int(said.get("digest", 0)))
			_match_checks(frame)


func _take(message: PackedByteArray) -> void:
	if message.size() < 8 or message[0] > 3 or message[0] == seat or message[1] != 0 or go.is_empty():
		return
	var known := _inputs[message[0]]
	var from := message.decode_u32(2)
	for i in (message.size() - 6) / 2:
		if from + i == known.size():
			known.append(message.decode_u16(6 + i * 2))
	_inputs[message[0]] = known
