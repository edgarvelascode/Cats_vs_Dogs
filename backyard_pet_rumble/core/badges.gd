class_name Badges
extends RefCounted
## Achievements. Most of them follow from what the game saves anyway. The rest
## are counted here. Earning them opens hats, see Wardrobe.

const FILE := "user://badges.cfg"
## Name, what it takes, how much of that and what is counted.
const LIST: Array[Array] = [
	["First win", "Win a fight", 1, "wins"],
	["Regular", "Win 25 fights", 25, "wins"],
	["Backyard legend", "Win 100 fights", 100, "wins"],
	["Best friends", "Win 10 fights with one pet", 10, "best"],
	["Try everyone", "Win with 10 different pets", 10, "pets"],
	["Not a scratch", "Win a round without losing any life", 1, "flawless"],
	["Hands down", "Win a fight without ever guarding", 1, "open"],
	["Show-off", "Do 10 finishers", 10, "finishers"],
	["Top of the fence", "Win the Backyard Cup", 1, "backyard"],
	["Grand champion", "Win the Grand Rumble", 1, "grand"],
	["Shiny", "Earn a gold collar", 1, "gold"],
	["Collector", "Earn 5 collars", 5, "collars"],
	["Last one standing", "Beat all 5 in one Boss Rush", 5, "rush"],
	["Day by day", "Win 7 daily challenges", 7, "daily"],
	["Good neighbor", "Win an online fight", 1, "online"],
	["Dynamic duo", "Win a tag team fight", 1, "tag"],
]


## How far along one of them is, up to what it takes.
static func progress(index: int) -> int:
	return mini(LIST[index][2], _so_far(LIST[index][3]))


static func is_earned(index: int) -> bool:
	return progress(index) >= LIST[index][2]


static func earned() -> int:
	return range(LIST.size()).filter(is_earned).size()


## How many there were when the player last looked at them.
static func seen() -> int:
	return _saved().get_value("done", "seen", 0)


static func look() -> void:
	count("seen", earned() - seen())


static func count(what: String, amount := 1) -> void:
	var saved := _saved()
	saved.set_value("done", what, saved.get_value("done", what, 0) + amount)
	saved.save(FILE)


## Call when a fight that counts is over. `side` is the one played here.
static func fought(fight: Fight, side: int, online := false) -> void:
	if fight.flawless[side]:
		count("flawless", fight.flawless[side])
	if fight.finished_by == side:
		count("finishers")
	if fight.wins[side] <= fight.wins[1 - side]:
		return
	if not fight.has_guarded[side]:
		count("open")
	if online:
		count("online")


static func _so_far(what: String) -> int:
	match what:
		"wins":
			return Wardrobe.all_wins()
		"best":
			return Wardrobe.wins_by_pet().max() if not Wardrobe.wins_by_pet().is_empty() else 0
		"pets":
			return Wardrobe.wins_by_pet().size()
		"backyard":
			return Ladder.wins(Ladder.FILES[Ladder.Cup.BACKYARD])
		"grand":
			return Ladder.wins(Ladder.FILES[Ladder.Cup.GRAND])
		"gold", "collars":
			var total := 0
			for file: String in Ladder.FILES:
				var saved := ConfigFile.new()
				saved.load(file)
				for id in saved.get_sections():
					var metal: int = saved.get_value(id, "collar", Ladder.Collar.NONE)
					if metal == Ladder.Collar.GOLD or what == "collars" and metal != Ladder.Collar.NONE:
						total += 1
			return total
		"rush":
			return Rush.record()
		"daily":
			return Daily.wins()
	return _saved().get_value("done", what, 0)


static func _saved() -> ConfigFile:
	var saved := ConfigFile.new()
	saved.load(FILE)
	return saved
