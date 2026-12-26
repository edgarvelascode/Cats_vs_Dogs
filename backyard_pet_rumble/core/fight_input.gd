class_name FightInput
extends RefCounted
## What one player, or the computer, is pressing during one frame.

const PRESSES: Array[String] = ["hop", "quick", "heavy", "toss", "special", "big_move", "swap"]

var move := 0.0 ## -1 is left, 1 is right.
var guard := false ## True for as long as Guard is held.
var hop := false ## These are true only on the frame they are pressed.
var quick := false
var heavy := false
var toss := false
var special := false
var big_move := false
var swap := false ## Tag team only.


## Everything above in one small number, to send to another player.
func pack() -> int:
	var result := int(signf(move)) + 1
	if guard:
		result |= 4
	for i in PRESSES.size():
		if get(PRESSES[i]):
			result |= 8 << i
	return result


static func unpack(packed: int) -> FightInput:
	var result := FightInput.new()
	result.move = clampf((packed & 3) - 1, -1.0, 1.0)
	result.guard = packed & 4 != 0
	for i in PRESSES.size():
		result.set(PRESSES[i], packed & (8 << i) != 0)
	return result


## Takes over what is held now, and keeps the presses from before.
func merge(newer: FightInput) -> void:
	move = newer.move
	guard = newer.guard
	for press in PRESSES:
		if newer.get(press):
			set(press, true)
