class_name Bracket
extends RefCounted
## A knockout cup for 4 or 8 pets, each played by a person or the computer.
## With teams of two it is for 2 or 4 teams.

## The cup that is going on, so that the game can be closed in the middle of it.
const FILE := "user://friends_cup.cfg"

class Entrant:
	var pet: PetData
	## Empty for the computer.
	var player := ""
	## The team's second pet and who plays it, when there are teams.
	var partner: PetData
	var partner_player := ""

	func _init(which: PetData, who := "") -> void:
		pet = which
		player = who

	func join(which: PetData, who := "") -> Entrant:
		partner = which
		partner_player = who
		return self

	## Whether anybody has to play this one.
	func has_person() -> bool:
		return player != "" or partner_player != ""

	func title() -> String:
		var names := "%s & %s" % [pet.name, partner.name] if partner else pet.name
		var people := " & ".join([player, partner_player].filter(func(who: String) -> bool: return who != ""))
		return "%s (%s)" % [names, people] if people else names


## Who is in each round. The first list has everyone, the last only the winner.
var rounds: Array[Array] = []
## Strength of the computer, as in ComputerPlayer.
var level := 1.0
## Which side has won each match so far.
var _winners: Array[int] = []


func _init(entrants: Array[Entrant]) -> void:
	assert(entrants.size() in ([2, 4] if entrants[0].partner else [4, 8]))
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


## At the second pet's home. The final is in the night yard, which is nobody's.
func place() -> int:
	return Location.NIGHT if is_final() else Location.home(next_pair()[1].pet)


## `winner` is 0 or 1, as in next_pair().
func record(winner: int) -> void:
	_winners.append(winner)
	rounds[-1].append(next_pair()[winner])
	if rounds[-1].size() * 2 == rounds[-2].size() and rounds[-1].size() > 1:
		rounds.append([])


## Call this at the start and after each match.
func save(file := FILE) -> void:
	if champion():
		DirAccess.remove_absolute(file)
		return
	var saved := ConfigFile.new()
	saved.set_value("cup", "pets", rounds[0].map(func(entrant: Entrant) -> String: return entrant.pet.name))
	saved.set_value("cup", "players", rounds[0].map(func(entrant: Entrant) -> String: return entrant.player))
	if rounds[0][0].partner:
		saved.set_value("cup", "partners", rounds[0].map(func(entrant: Entrant) -> String: return entrant.partner.name))
		saved.set_value("cup", "partner_players", rounds[0].map(func(entrant: Entrant) -> String: return entrant.partner_player))
	saved.set_value("cup", "winners", _winners)
	saved.set_value("cup", "level", level)
	saved.save(file)


## The cup that was left in the middle, or nothing.
static func open_cup(pets: Array[PetData], file := FILE) -> Bracket:
	var saved := ConfigFile.new()
	if saved.load(file) != OK:
		return null
	var names: Array = saved.get_value("cup", "pets", [])
	var players: Array = saved.get_value("cup", "players", [])
	var partners: Array = saved.get_value("cup", "partners", [])
	var partner_players: Array = saved.get_value("cup", "partner_players", [])
	var entrants: Array[Entrant] = []
	for i in names.size():
		for other in pets:
			if other.name == names[i] and i < players.size():
				entrants.append(Entrant.new(other, players[i]))
	if entrants.size() != names.size():
		return null
	for i in partners.size():
		for other in pets:
			if i < entrants.size() and i < partner_players.size() and other.name == partners[i]:
				entrants[i].join(other, partner_players[i])
	var joined := entrants.filter(func(entrant: Entrant) -> bool: return entrant.partner != null).size()
	if partners:
		if joined != entrants.size() or entrants.size() not in [2, 4]:
			return null
	elif entrants.size() not in [4, 8]:
		return null
	var result := Bracket.new(entrants)
	result.level = saved.get_value("cup", "level", 1.0)
	for winner: int in saved.get_value("cup", "winners", []):
		if not result.champion():
			result.record(clampi(winner, 0, 1))
	return null if result.champion() else result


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
	if pair[0].partner:
		fight.add_partners(pair[0].partner, pair[1].partner)
	var players: Array[ComputerPlayer] = []
	for side in 2:
		players.append(ComputerPlayer.new(fight, side, 1.0, seed_value + side if seed_value else 0))
	fight.start_round()
	for frame in 60000:
		if fight.phase == Fight.Phase.MATCH_OVER:
			break
		fight.step(players[0].read(), players[1].read())
	record(1 if fight.wins[1] > fight.wins[0] else 0)
