class_name Ladder
extends RefCounted
## One pet's climb through the tournament: eight fights, from five warm-ups to
## the set rival, the reigning Top Dog and Bandit the raccoon. Progress is saved
## after every fight, separately for each pet.

enum Collar { NONE, SILVER, GOLD }

const FIGHTS := 8
const TITLES: Array[String] = [
	"Fight 1", "Fight 2", "Fight 3", "Fight 4", "Fight 5", "The rival", "Top Dog", "The boss",
]
## Computer level of each fight: 0 is Easy, 1 is Normal and 2 is Hard.
const LEVELS: Array[float] = [0.0, 0.15, 0.3, 0.45, 0.6, 0.75, 0.9, 1.0]
## Added to all eight when the player picks Normal or Hard in the menu.
const HARDER := 0.4
## Bandit's twin, who takes over as the boss when Bandit does the climbing.
const TWIN := "Rascal"
## The pet waiting in fight 6.
const RIVALS := {
	"Biscuit": "Marmalade", "Marmalade": "Biscuit",
	"Monty": "Peanut", "Peanut": "Monty",
	"Boulder": "Axel", "Axel": "Boulder",
	"Echo": "Pocket", "Pocket": "Echo",
	"Iggy": "Velvet", "Velvet": "Iggy",
	"Matilda": "Petunia", "Petunia": "Matilda",
}

## Tournaments to win, with any pets, before these can be played. Rivals never
## include the legends, so meeting one stays a surprise.
const WINS_NEEDED := { "Bandit": 1, "Twinkle": 1, "Cinder": 2, "Tiny": 3 }
const LEGENDS: Array[String] = ["Twinkle", "Cinder", "Tiny"]
## Where the file keeps what belongs to no single pet.
const EVERYONE := "Everyone"

var pet: PetData
var rivals: Array[PetData] = []
## How many rivals are beaten, which is also the index of the next one.
var step := 0
var losses := 0
## Best result over all of this pet's climbs.
var collar := Collar.NONE
## A ComputerPlayer.Level chosen in the menu.
var difficulty := 0
var file := "user://tournament.cfg"

var _pets: Array[PetData]
var _boss: PetData
## Who Bandit robbed, and which of the two specials went missing.
var _robbed := 0
var _robbed_second := false


func _init(climber: PetData, pets: Array[PetData], boss: PetData) -> void:
	pet = climber
	_pets = pets
	_boss = boss
	start_over()


func start_over() -> void:
	step = 0
	losses = 0
	rivals.clear()
	var others := _pets.filter(func(other: PetData) -> bool:
		return other != pet and other.name != RIVALS.get(pet.name, ""))
	others.shuffle()
	for i in 6:
		rivals.append(others[i])
	# Bandit and the legends have no old rival, so a seventh pet waits there.
	rivals.insert(5, _find(RIVALS[pet.name]) if pet.name in RIVALS else others[6])
	_robbed = randi_range(0, 6)
	_robbed_second = randf() < 0.5
	rivals.append(_bandit())


func is_finished() -> bool:
	return step >= FIGHTS


func rival() -> PetData:
	return rivals[step]


func level() -> float:
	return LEVELS[step] + HARDER * difficulty


## Call this after each match. A loss costs nothing but the gold collar.
func record(won: bool) -> void:
	if won:
		step += 1
	else:
		losses += 1
	if is_finished():
		_count_win()
		collar = maxi(collar, Collar.SILVER if losses else Collar.GOLD) as Collar
	save_progress()


func _count_win() -> void:
	var total := wins(file) + 1
	var saved := ConfigFile.new()
	saved.load(file)
	saved.set_value(EVERYONE, "wins", total)
	saved.save(file)


func save_progress() -> void:
	var saved := ConfigFile.new()
	saved.load(file) # Fails the first time, when there is nothing to keep.
	var names := rivals.slice(0, 7).map(func(other: PetData) -> String: return other.name)
	saved.set_value(pet.name, "rivals", names)
	saved.set_value(pet.name, "step", step)
	saved.set_value(pet.name, "losses", losses)
	saved.set_value(pet.name, "collar", collar)
	saved.set_value(pet.name, "robbed", _robbed)
	saved.set_value(pet.name, "robbed_second", _robbed_second)
	saved.save(file)


func load_progress() -> void:
	var saved := ConfigFile.new()
	if saved.load(file) != OK or not saved.has_section(pet.name):
		return
	collar = saved.get_value(pet.name, "collar", Collar.NONE)
	var known: Array[PetData] = []
	for id: String in saved.get_value(pet.name, "rivals", []):
		var other := _find(id)
		if other:
			known.append(other)
	if known.size() != 7:
		return # Saved by a version with other pets. Start a new climb.
	step = clampi(saved.get_value(pet.name, "step", 0), 0, FIGHTS)
	losses = saved.get_value(pet.name, "losses", 0)
	_robbed = clampi(saved.get_value(pet.name, "robbed", 0), 0, 6)
	_robbed_second = saved.get_value(pet.name, "robbed_second", false)
	rivals = known
	rivals.append(_bandit())


## Finished climbs, over all pets.
static func wins(from := "user://tournament.cfg") -> int:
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


## How many more climbs it takes before this pet can be played.
static func wins_missing(id: String, from := "user://tournament.cfg") -> int:
	return maxi(0, WINS_NEEDED.get(id, 0) - wins(from))


func _find(id: String) -> PetData:
	for other in _pets:
		if other.name == id:
			return other
	return null


## The boss, with a special stolen from one of the seven pets before.
func _bandit() -> PetData:
	var result := steal(_boss, rivals[_robbed], _robbed_second)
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
	result.about = "Stole %s from %s!" % [loot.title, robbed.name]
	return result
