class_name Ladder
extends RefCounted
## One pet's climb through a tournament. There are two: the Backyard Cup, with
## six fights, and the Grand Rumble, with twelve and a legend at the end. Around
## Christmas there is a third, against the holiday visitors. Progress is
## saved after every fight, separately for each pet and each tournament.

enum Cup { BACKYARD, GRAND, HOLIDAY }
enum Collar { NONE, SILVER, GOLD }

const NAMES: Array[String] = ["Backyard Cup", "Grand Rumble", "'Tis the Season to Be Brawly"]
const FIGHTS: Array[int] = [6, 12, 5]
const FILES: Array[String] = ["user://tournament.cfg", "user://grand_rumble.cfg", "user://holiday_cup.cfg"]
## Added to the level of every fight when the player picks Normal or Hard. The
## first fight is always the easiest, and the last is one level up from there.
const HARDER := 0.4
## Bandit is much tougher as the boss than in the hands of a player.
const BOSS_LIFE := 140.0
## Bandit's twin, who takes over as the boss when Bandit does the climbing.
const TWIN := "Rascal"
## The pet waiting just before the finish.
const RIVALS := {
	"Biscuit": "Marmalade", "Marmalade": "Biscuit",
	"Monty": "Peanut", "Peanut": "Monty",
	"Boulder": "Axel", "Axel": "Boulder",
	"Echo": "Pocket", "Pocket": "Echo",
	"Iggy": "Velvet", "Velvet": "Iggy",
	"Matilda": "Petunia", "Petunia": "Matilda",
}

## Backyard Cups to win, with any pets, before these can be played.
const WINS_NEEDED := { "Bandit": 1, "Twinkle": 1, "Cinder": 2, "Tiny": 3 }
## Waits at the end of the Grand Rumble, and joins whoever wins it.
const GRAND_PRIZE := "Midas"
## They have no set rival. Meeting each other is special enough.
const LEGENDS: Array[String] = ["Twinkle", "Cinder", "Tiny", GRAND_PRIZE]
## Where the file keeps what belongs to no single pet.
const EVERYONE := "Everyone"

var pet: PetData
var cup := Cup.BACKYARD
var rivals: Array[PetData] = []
## How many rivals are beaten, which is also the index of the next one.
var step := 0
var losses := 0
## Best result over all of this pet's climbs.
var collar := Collar.NONE
## A ComputerPlayer.Level chosen in the menu.
var difficulty := 0
var file := ""

var _pets: Array[PetData]
var _boss: PetData
var _legends: Array[PetData]
## Who Bandit robbed, and which of the two specials went missing.
var _robbed := 0
var _robbed_second := false


## `legends` are the hidden pets and the holiday visitors. Without them, nobody is waiting at the end.
func _init(climber: PetData, pets: Array[PetData], boss: PetData, which := Cup.BACKYARD, legends: Array[PetData] = []) -> void:
	pet = climber
	cup = which
	file = FILES[cup]
	_pets = pets
	_boss = boss
	_legends = legends.filter(func(other: PetData) -> bool: return other != boss)
	start_over()


func start_over() -> void:
	step = 0
	losses = 0
	_robbed_second = randf() < 0.5
	if cup == Cup.HOLIDAY:
		rivals.clear()
		for id in Season.order():
			if id != pet.name:
				rivals.append(_find(id))
		_robbed = randi() % 3
		if rivals.size() < fights():
			# A visitor doesn't fight itself. Bandit is after the presents anyway.
			rivals.insert(3, _bandit())
		return
	var old_rival := _find(RIVALS.get(pet.name, ""))
	rivals = _pets.filter(func(other: PetData) -> bool: return other != pet and other != old_rival)
	rivals.shuffle()
	if cup == Cup.BACKYARD:
		# Three warm-ups, the rival, the reigning Top Dog and Bandit. Without
		# an old rival, one more pet waits there. While somebody is still in
		# hiding, that one waits at the end, and Bandit replaces the Top Dog.
		var challenger := _challenger()
		rivals.resize(4 if old_rival else 5)
		if old_rival:
			rivals.insert(3, old_rival)
		if challenger:
			rivals.resize(4)
		_robbed = randi() % rivals.size()
		rivals.append(_bandit())
		if challenger:
			rivals.append(challenger)
		return
	# Everybody from the yard. Pets that are still in hiding never show up here,
	# apart from the one that this tournament is about.
	if old_rival:
		rivals.append(old_rival)
	rivals.resize(fights() - 1)
	_robbed = randi() % rivals.size()
	# Nobody is left above Midas, so there Bandit wants the collar back.
	rivals.append(_bandit() if pet.name == GRAND_PRIZE else _find(GRAND_PRIZE))


func fights() -> int:
	return FIGHTS[cup]


func is_finished() -> bool:
	return step >= fights()


func is_final() -> bool:
	return step == fights() - 1


func rival() -> PetData:
	return rivals[step]


func level() -> float:
	return step / float(fights() - 1) + HARDER * difficulty


## Who the next rival is to the climbing pet.
func note() -> String:
	if rival().name == GRAND_PRIZE:
		return tr("Nobody has ever beaten this one")
	if rival().name in [_boss.name, TWIN]:
		return tr("The boss of the backyard")
	if Season.is_visitor(rival().name):
		return tr("Only here for the holidays")
	if rival().name == RIVALS.get(pet.name):
		return tr("%s's old rival") % pet.name
	if rival().name in LEGENDS and wins_missing(rival().name):
		return tr("Straight out of hiding")
	if cup == Cup.BACKYARD and step == 4:
		return tr("The reigning Top Dog")
	return tr("The %s") % tr(rival().species).to_lower()


## Call this after each match. A loss costs nothing but the gold collar.
func record(won: bool) -> void:
	if won:
		if cup == Cup.HOLIDAY:
			remember_once("beaten", rival().name)
			Season.add("climbs")
		step += 1
	else:
		losses += 1
	if is_finished():
		_count_win()
		collar = maxi(collar, Collar.SILVER if losses else Collar.GOLD) as Collar
	save_progress()


func _count_win() -> void:
	if cup == Cup.HOLIDAY:
		Season.add("cups")
	var total := wins(file) + 1
	var saved := ConfigFile.new()
	saved.load(file)
	saved.set_value(EVERYONE, "wins", total)
	saved.set_value(EVERYONE, "champion", pet.name)
	saved.save(file)


func save_progress() -> void:
	var saved := ConfigFile.new()
	saved.load(file) # Fails the first time, when there is nothing to keep.
	var names := rivals.map(func(other: PetData) -> String: return other.name)
	saved.set_value(pet.name, "rivals", names)
	saved.set_value(pet.name, "step", step)
	saved.set_value(pet.name, "losses", losses)
	saved.set_value(pet.name, "year", Season.year())
	saved.set_value(pet.name, "collar", collar)
	saved.set_value(pet.name, "robbed", _robbed)
	saved.set_value(pet.name, "robbed_second", _robbed_second)
	saved.set_value(pet.name, "difficulty", difficulty)
	saved.set_value(EVERYONE, "last", pet.name)
	saved.save(file)


## The climb that the player left in the middle, as "pet", "step", "fights" and
## "difficulty" (-1 if nobody knows). `pets` are the ones that can be played.
## With several, it's the one played last. Empty without any.
static func open_climb(which: Cup, pets: Array[PetData], from := "") -> Dictionary:
	var saved := ConfigFile.new()
	if saved.load(from if from else FILES[which]) != OK:
		return {}
	var result := {}
	for other in pets:
		var at: int = saved.get_value(other.name, "step", 0)
		if at < 1 or at >= FIGHTS[which] or saved.get_value(other.name, "rivals", []).size() != FIGHTS[which]:
			continue
		if which == Cup.HOLIDAY and saved.get_value(other.name, "year", 0) != Season.year():
			continue
		var is_last: bool = saved.get_value(EVERYONE, "last", "") == other.name
		if is_last or result.is_empty() or at > result.step:
			result = { "pet": other, "step": at, "fights": FIGHTS[which], "difficulty": saved.get_value(other.name, "difficulty", -1) }
		if is_last:
			break
	return result


func load_progress() -> void:
	var saved := ConfigFile.new()
	if saved.load(file) != OK or not saved.has_section(pet.name):
		return
	collar = saved.get_value(pet.name, "collar", Collar.NONE)
	if cup == Cup.HOLIDAY and saved.get_value(pet.name, "year", 0) != Season.year():
		return # Every season is a new climb.
	var names: Array = saved.get_value(pet.name, "rivals", [])
	var known: Array[PetData] = []
	for id: String in names:
		var other := _boss if id in [_boss.name, TWIN] else _find(id)
		if other:
			known.append(other)
	if known.size() != fights():
		return # Saved by a version with other pets or fights. Start a new climb.
	step = clampi(saved.get_value(pet.name, "step", 0), 0, fights())
	# Another pet may have met the one at the end in the meantime.
	var challenger := _challenger()
	if cup == Cup.BACKYARD and challenger and not is_finished():
		if known[-1] == _boss and step < fights() - 1:
			known[-2] = _boss
		known[-1] = challenger
	var boss_at := known.find(_boss)
	losses = saved.get_value(pet.name, "losses", 0)
	rivals = known
	if boss_at > 0:
		_robbed = clampi(saved.get_value(pet.name, "robbed", 0), 0, boss_at - 1)
		_robbed_second = saved.get_value(pet.name, "robbed_second", false)
		rivals[boss_at] = _bandit()


## Finished climbs in one tournament, over all pets.
static func wins(from := FILES[Cup.BACKYARD]) -> int:
	var saved := ConfigFile.new()
	if saved.load(from) != OK:
		return 0
	if saved.has_section_key(EVERYONE, "wins"):
		return saved.get_value(EVERYONE, "wins")
	# Saved before wins were counted. Every collar stands for at least one.
	var collars := 0
	for id in saved.get_sections():
		if saved.get_value(id, "collar", Collar.NONE) != Collar.NONE:
			collars += 1
	return collars


## How many more climbs it takes before this pet can be played. Midas asks for
## a Grand Rumble, the others for Backyard Cups.
static func wins_missing(id: String, files := FILES) -> int:
	if id == GRAND_PRIZE:
		return maxi(0, 1 - wins(files[Cup.GRAND]))
	return maxi(0, WINS_NEEDED.get(id, 0) - wins(files[Cup.BACKYARD]))


## Name of the last pet to finish a climb, or nothing.
static func champion(from: String) -> String:
	var saved := ConfigFile.new()
	saved.load(from)
	return saved.get_value(EVERYONE, "champion", "")


## The best collar this pet has won in one tournament.
static func collar_of(id: String, which: Cup) -> Collar:
	var saved := ConfigFile.new()
	saved.load(FILES[which])
	return saved.get_value(id, "collar", Collar.NONE)


## Whether this pet has won a tournament.
static func has_collar(id: String, files := FILES) -> bool:
	return files.any(func(from: String) -> bool:
		var saved := ConfigFile.new()
		saved.load(from)
		return saved.get_value(id, "collar", Collar.NONE) != Collar.NONE)


## Which hidden pets the player has seen: "revealed" before the fight with it,
## "met" when it joined.
static func has_been(what: String, id: String, from := FILES[Cup.BACKYARD]) -> bool:
	var saved := ConfigFile.new()
	saved.load(from)
	return id in saved.get_value(EVERYONE, what, [])


static func remember(what: String, id: String, from := FILES[Cup.BACKYARD]) -> void:
	var saved := ConfigFile.new()
	saved.load(from)
	saved.set_value(EVERYONE, what, saved.get_value(EVERYONE, what, []) + [id])
	saved.save(from)


## For things that happen again and again.
static func remember_once(what: String, id: String, from := FILES[Cup.BACKYARD]) -> void:
	if not has_been(what, id, from):
		remember(what, id, from)


## Whether nothing about this pet may be shown yet.
static func is_secret(id: String) -> bool:
	if Crypt.is_undead(id):
		return not Crypt.is_found(id)
	return id in LEGENDS and wins_missing(id) > 0 and not has_been("revealed", id)


## Whether this pet may turn up anywhere outside its tournament. A hidden pet has
## to be won, and then has to join in its own scene. The holiday visitors go home
## when the season is over.
static func has_joined(id: String, files := FILES) -> bool:
	if Season.is_visitor(id):
		return Season.has_visitors() and has_been("met", id, files[Cup.BACKYARD])
	if Crypt.is_undead(id):
		return has_been("met", id, files[Cup.BACKYARD])
	return id != GRAND_PRIZE and id not in WINS_NEEDED or wins_missing(id, files) == 0 and has_been("met", id, files[Cup.BACKYARD])


## Every climb, collar, outfit and unlocked pet is gone after this.
static func forget_everything() -> void:
	for saved: String in FILES + [Rush.FILE, Bracket.FILE, Daily.FILE, Wardrobe.FILE, Season.FILE, Badges.FILE]:
		DirAccess.remove_absolute(saved)


## The next pet to come out of hiding, at the end of a Backyard Cup.
func _challenger() -> PetData:
	var won := wins(file)
	for other in _legends:
		if other != pet and WINS_NEEDED.get(other.name, 0) == won + 1:
			return other
	return null


func _find(id: String) -> PetData:
	for other: PetData in _pets + _legends:
		if other.name == id:
			return other
	return null


## The boss, with a special stolen from one of the pets before.
func _bandit() -> PetData:
	var result := steal(_boss, rivals[_robbed], _robbed_second)
	result.life = BOSS_LIFE
	if pet.name == _boss.name:
		result.name = TWIN
		result.nickname = "The Other Twin"
		result.win_line = "Mum always liked me best."
		result.rival_line = "Hello, twin. That collar is mine. I licked it."
	return result


## Bandit with a special taken from another pet.
static func steal(boss: PetData, robbed: PetData, second: bool) -> PetData:
	var choices := [robbed.special_1, robbed.special_2].filter(func(move: MoveData) -> bool:
		# These two only work with their owner's specialty.
		return move.kind != MoveData.Kind.COPY and not move.uses_stash)
	var loot: MoveData = choices[-1 if second else 0]
	var result: PetData = boss.duplicate()
	result.special_1 = loot
	result.about = Style.say("Stole %s from %s!") % [Style.say(loot.title), robbed.name]
	result.robbed = robbed.name
	return result
