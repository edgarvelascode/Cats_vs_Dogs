class_name Combos
extends RefCounted
## The combo challenges in Training. Every pet can do all of them.

const LIST: Array[Array] = [
	["toss", "quick"],
	["quick", "quick", "heavy"],
	["hop_quick", "quick"],
	["quick", "quick", "special"],
	["hop_quick", "quick", "heavy"],
	["hop_quick", "toss", "toss"],
	["hop_quick", "quick", "special"],
	["hop_quick", "quick", "quick", "big_move"],
]
## Frames that may pass between two hits.
const WINDOW := 60
## The special that hits is the second one, apart from these pets'.
const FIRST_SPECIAL: Array[String] = ["Echo", "Velvet"]

## How many hits of the combo have landed.
var done := 0
var steps: Array = []

var _pet: PetData
var _last_hit := 0


func _init(pet: PetData, which: int) -> void:
	_pet = pet
	steps = LIST[which]


static func special_of(pet: PetData) -> MoveData:
	return pet.special_1 if pet.name in FIRST_SPECIAL else pet.special_2


## Call for every hit that lands. `frame` counts up while the fight goes on.
func hit(move: MoveData, in_the_air: bool, frame: int) -> void:
	if done > 0 and frame - _last_hit > WINDOW:
		done = 0
	if done < steps.size() and _is(steps[done], move, in_the_air):
		done += 1
	elif done > 0 and _is(steps[done - 1], move, in_the_air) and move not in [_pet.quick, _pet.toss]:
		pass # Some moves land more than once.
	else:
		done = 1 if _is(steps[0], move, in_the_air) else 0
	_last_hit = frame


func is_late(frame: int) -> bool:
	return done > 0 and not is_done() and frame - _last_hit > WINDOW


func is_done() -> bool:
	return done >= steps.size()


func _is(step: String, move: MoveData, in_the_air: bool) -> bool:
	match step:
		"hop_quick":
			return move == _pet.quick and in_the_air
		"quick":
			return move == _pet.quick and not in_the_air
		"special":
			return move == special_of(_pet)
	return move == _pet.get(step)
