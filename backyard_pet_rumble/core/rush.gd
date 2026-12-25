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
	var saved := ConfigFile.new()
	saved.load(FILE)
	if step > record(pet.name):
		saved.set_value("best", pet.name, step)
	_keep(saved)
	saved.save(FILE)


## Call this after a lost fight. There is nothing to go back to.
func lose() -> void:
	var saved := ConfigFile.new()
	saved.load(FILE)
	_forget(saved)
	saved.save(FILE)


## The rest of a rush can wait for another day.
func _keep(saved: ConfigFile) -> void:
	if is_finished():
		_forget(saved)
		return
	saved.set_value("run", "pet", pet.name)
	saved.set_value("run", "rivals", rivals.map(func(other: PetData) -> String: return other.name))
	saved.set_value("run", "step", step)
	saved.set_value("run", "life", life)


static func _forget(saved: ConfigFile) -> void:
	if saved.has_section("run"):
		saved.erase_section("run")


## The rush that the player left in the middle, or nothing.
static func open_run(pets: Array[PetData]) -> Rush:
	var saved := ConfigFile.new()
	if saved.load(FILE) != OK or not saved.has_section("run"):
		return null
	var known := {}
	for other in pets:
		known[other.name] = other
	var who: String = saved.get_value("run", "pet", "")
	var names: Array = saved.get_value("run", "rivals", [])
	if names.size() != FIGHTS or not (names + [who]).all(func(id: Variant) -> bool: return id in known):
		return null
	var result := Rush.new(known[who], [], [])
	result.rivals.assign(names.map(func(id: String) -> PetData: return known[id]))
	result.step = clampi(saved.get_value("run", "step", 0), 0, FIGHTS - 1)
	result.life = clampf(saved.get_value("run", "life", 1.0), 0.05, 1.0)
	return result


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
