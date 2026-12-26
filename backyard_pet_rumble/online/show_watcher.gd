class_name ShowWatcher
extends ShowLine
## Watches a fight between other people in the cup. Only the buttons of both
## sides come in, and this device works out the same fight from them.

## It is known now who fights whom.
signal began

## What a game in the cup said about the fight: "pets" and "looks" and "frames"
## of the left and the right one, "people" (their numbers in the cup, -1 for the
## computer), "home" (whose place it is), "seed", "delay" and "yard" (whether
## there are surprises). Empty before that.
var show := {}
## The next frame to play.
var frame := 0

var _inputs: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array()]


func _path() -> String:
	return "watch/%s?from=%d" % [room, mini(_inputs[0].size(), _inputs[1].size()) if show else 0]


## How many frames are there to be played.
func waiting() -> int:
	return mini(_inputs[0].size(), _inputs[1].size()) - frame


func take() -> Array[FightInput]:
	var result: Array[FightInput] = [FightInput.unpack(_inputs[0][frame]), FightInput.unpack(_inputs[1][frame])]
	frame += 1
	return result


func _read(said: Dictionary) -> void:
	if said.get("t") != "show" or show or not _makes_sense(said):
		return
	show = said
	# What is pressed counts a little later, so nothing happens at first.
	for i in clampi(int(show.delay), 0, 20):
		_inputs[0].append(1)
		_inputs[1].append(1)
	began.emit()


## Other people's games said this.
func _makes_sense(said: Dictionary) -> bool:
	for word: String in ["pets", "looks", "frames", "people"]:
		if said.get(word) is not Array or said[word].size() != 2:
			return false
	for side in 2:
		if said.people[side] is not float:
			return false
		for word: String in ["looks", "frames"]:
			var pair: Variant = said[word][side]
			if pair is not Array or pair.size() != 2 or pair[0] is not float or pair[1] is not float:
				return false
	# Tag team fights have a second pet on each side.
	if said.has("partners"):
		for word: String in ["partners", "partner_looks", "partner_people"]:
			if said.get(word) is not Array or said[word].size() != 2:
				return false
		for side in 2:
			var pair: Variant = said.partner_looks[side]
			if said.partner_people[side] is not float or pair is not Array or pair.size() != 2 or pair[0] is not float or pair[1] is not float:
				return false
	return ["seed", "delay", "home"].all(func(word: String) -> bool: return said.get(word) is float)


func _take(message: PackedByteArray) -> void:
	if message.size() < 8 or message[0] > 1 or message[1] != 0 or show.is_empty():
		return
	var known := _inputs[message[0]]
	var from := message.decode_u32(2)
	for i in (message.size() - 6) / 2:
		if from + i == known.size():
			known.append(message.decode_u16(6 + i * 2))
	_inputs[message[0]] = known
