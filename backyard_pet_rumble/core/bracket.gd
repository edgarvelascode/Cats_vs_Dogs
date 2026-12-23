class_name Bracket
extends RefCounted
## A knockout cup for 4 or 8 pets, each played by a person or the computer.

class Entrant:
	var pet: PetData
	## Empty for the computer.
	var player := ""
	var is_person: bool:
		get:
			return player != ""

	func _init(which: PetData, who := "") -> void:
		pet = which
		player = who

	func title() -> String:
		return "%s (%s)" % [pet.name, player] if player else pet.name


## Who is in each round. The first list has everyone, the last only the winner.
var rounds: Array[Array] = []
## Strength of the computer, as in ComputerPlayer.
var level := 1.0


func _init(entrants: Array[Entrant]) -> void:
	assert(entrants.size() in [4, 8])
	rounds = [entrants.duplicate(), []]


## The two who play next, or nothing when the cup is won.
func next_pair() -> Array[Entrant]:
	var result: Array[Entrant] = []
	if not champion():
		var at := rounds[-1].size() * 2
		result.assign(rounds[-2].slice(at, at + 2))
	return result


func champion() -> Entrant:
	return rounds[-1][0] if rounds[-2].size() == 2 and rounds[-1].size() == 1 else null


func is_final() -> bool:
	return rounds[-2].size() == 2


## The final is at night, whatever the size of the cup.
func place() -> int:
	match rounds[-2].size():
		2:
			return Location.NIGHT
		4:
			return Location.GARAGE if rounds[0].size() == 8 else Location.PORCH
	return Location.PORCH if rounds[-1].size() >= 2 else Location.YARD


## `winner` is 0 or 1, as in next_pair().
func record(winner: int) -> void:
	rounds[-1].append(next_pair()[winner])
	if rounds[-1].size() * 2 == rounds[-2].size() and rounds[-1].size() > 1:
		rounds.append([])


## Everyone who is out.
func beaten() -> Array[Entrant]:
	var result: Array[Entrant] = []
	for i in rounds.size() - 1:
		for at in rounds[i + 1].size():
			for entrant: Entrant in rounds[i].slice(at * 2, at * 2 + 2):
				if entrant != rounds[i + 1][at]:
					result.append(entrant)
	return result


## Plays a match between two computer pets behind the scenes.
func settle_next(seed_value := 0) -> void:
	var pair := next_pair()
	var fight := Fight.new(pair[0].pet, pair[1].pet)
	var players: Array[ComputerPlayer] = []
	for side in 2:
		players.append(ComputerPlayer.new(fight, side, 1.0, seed_value + side if seed_value else 0))
	fight.start_round()
	for frame in 60000:
		if fight.phase == Fight.Phase.MATCH_OVER:
			break
		fight.step(players[0].read(), players[1].read())
	record(1 if fight.wins[1] > fight.wins[0] else 0)
