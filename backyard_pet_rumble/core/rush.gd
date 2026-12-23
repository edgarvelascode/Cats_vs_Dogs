class_name Rush
extends RefCounted
## Boss Rush: five tough rivals in a row, one round each, on one life bar.

const FILE := "user://rush.cfg"
const FIGHTS := 5
## Share of a full life bar that comes back after each win.
const REST := 0.25
## Tough ones, for as long as there are not enough bosses.
const TOUGH: Array[String] = ["Marmalade", "Boulder", "Matilda", "Velvet", "Monty", "Petunia"]

var pet: PetData
var rivals: Array[PetData] = []
var step := 0
## Share of the life bar that is left.
var life := 1.0


## `bosses` are the hidden pets that the player has unlocked, weakest first.
func _init(who: PetData, pets: Array[PetData], bosses: Array[PetData]) -> void:
	pet = who
	var last := bosses.filter(func(other: PetData) -> bool: return other != pet)
	last = last.slice(maxi(0, last.size() - FIGHTS))
	var tough := pets.filter(func(other: PetData) -> bool: return other != pet and other.name in TOUGH)
	tough.shuffle()
	rivals.assign(tough.slice(0, FIGHTS - last.size()) + last)


## Whoever wins a Backyard Cup may try.
static func is_open() -> bool:
	return Ladder.wins() > 0


func rival() -> PetData:
	return rivals[step]


func is_final() -> bool:
	return step == FIGHTS - 1


func is_finished() -> bool:
	return step >= FIGHTS


func level() -> float:
	return lerpf(0.9, 1.8, step / float(FIGHTS - 1))


## Call this after each fight, with the share of life that was left.
func win(life_left: float) -> void:
	step += 1
	life = minf(1.0, life_left + REST)
	if step > record(pet.name):
		var saved := ConfigFile.new()
		saved.load(FILE)
		saved.set_value("best", pet.name, step)
		saved.save(FILE)


## Most bosses beaten in one go, with one pet or with any.
static func record(id := "") -> int:
	var saved := ConfigFile.new()
	if saved.load(FILE) != OK or not saved.has_section("best"):
		return 0
	if id:
		return saved.get_value("best", id, 0)
	var best := 0
	for key in saved.get_section_keys("best"):
		best = maxi(best, saved.get_value("best", key))
	return best
