class_name Lockstep
extends RefCounted
## Keeps the same fight going on two devices. Both run every frame of it
## themselves, and only the buttons travel. What a player presses counts a few
## frames later, which gives it time to reach the other side.

## How many frames go into one message.
const BATCH := 2
## Every so often the two sides compare notes.
const CHECK_FRAMES := 60

## Which pet is played on this device, 0 or 1.
var side := 0
## Frames between a press and its effect.
var delay := 4
## The next frame to play.
var frame := 0
## The two fights have drifted apart, so there is no point in going on.
var is_broken := false
## Messages to send to the other side.
var outbox: Array[PackedByteArray] = []

var _pending := FightInput.new()
var _mine := {} ## Frame -> packed input.
var _theirs := {}
var _unsent := PackedInt32Array()
var _unsent_from := 0
var _my_checks := {} ## Frame -> digest.
var _their_checks := {}


func _init(my_side: int, frames_of_delay: int) -> void:
	side = my_side
	delay = maxi(frames_of_delay, BATCH)
	for i in delay:
		_mine[i] = 1
		_theirs[i] = 1
	_unsent_from = delay


## Call every frame, also while waiting, so no press gets lost.
func hear(input: FightInput) -> void:
	_pending.merge(input)


## Whether both sides are known for the next frame.
func is_ready() -> bool:
	return frame in _theirs


## The input of the left and the right pet for the next frame.
func take() -> Array[FightInput]:
	var packed := _pending.pack()
	_pending = FightInput.new()
	_mine[frame + delay] = packed
	_unsent.append(packed)
	if _unsent.size() >= BATCH:
		_send()
	var result: Array[FightInput] = [FightInput.unpack(_mine[frame]), FightInput.unpack(_theirs[frame])]
	if side == 1:
		result.reverse()
	_mine.erase(frame)
	_theirs.erase(frame)
	frame += 1
	return result


## Call after playing a frame, with a number that sums up the fight.
func compare(fight: Fight) -> void:
	if frame % CHECK_FRAMES:
		return
	var digest := fight.digest()
	_my_checks[frame] = digest
	var message := PackedByteArray()
	message.resize(9)
	message[0] = 1
	message.encode_u32(1, frame)
	message.encode_u32(5, digest)
	outbox.append(message)
	_match_checks(frame)


## A message from the other side. Nonsense is ignored.
func receive(message: PackedByteArray) -> void:
	if message.size() < 7:
		return
	var from := message.decode_u32(1)
	if message[0] == 0:
		for i in (message.size() - 5) / 2:
			# Nobody can be further ahead than this.
			if from + i >= frame and from + i < frame + 600:
				_theirs[from + i] = message.decode_u16(5 + i * 2)
	elif message[0] == 1 and message.size() == 9:
		_their_checks[from] = message.decode_u32(5)
		_match_checks(from)


func _send() -> void:
	var message := PackedByteArray()
	message.resize(5 + _unsent.size() * 2)
	message[0] = 0
	message.encode_u32(1, _unsent_from)
	for i in _unsent.size():
		message.encode_u16(5 + i * 2, _unsent[i])
	outbox.append(message)
	_unsent_from += _unsent.size()
	_unsent.clear()


func _match_checks(at: int) -> void:
	if at in _my_checks and at in _their_checks:
		is_broken = is_broken or _my_checks[at] != _their_checks[at]
		_my_checks.erase(at)
		_their_checks.erase(at)
