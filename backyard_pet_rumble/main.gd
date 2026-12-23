extends Node
## Swaps between the menu, the tournament ladder and the fight.

const PETS: Array[PetData] = [
	preload("res://pets/biscuit/biscuit.tres"),
	preload("res://pets/marmalade/marmalade.tres"),
	preload("res://pets/monty/monty.tres"),
	preload("res://pets/peanut/peanut.tres"),
	preload("res://pets/boulder/boulder.tres"),
	preload("res://pets/echo/echo.tres"),
	preload("res://pets/iggy/iggy.tres"),
	preload("res://pets/pocket/pocket.tres"),
	preload("res://pets/velvet/velvet.tres"),
	preload("res://pets/matilda/matilda.tres"),
	preload("res://pets/axel/axel.tres"),
	preload("res://pets/petunia/petunia.tres"),
]
const BANDIT: PetData = preload("res://pets/bandit/bandit.tres")

var _screen: Node


func _ready() -> void:
	show_menu()


func show_menu() -> void:
	var menu := Menu.new()
	menu.pets = PETS
	menu.solo_chosen.connect(func(left: PetData, right: PetData, level: ComputerPlayer.Level) -> void:
		_start(left, right if right else _surprise(left), level))
	menu.duel_chosen.connect(func(left: PetData, right: PetData) -> void:
		_start(left, right if right else _surprise(left), -1))
	menu.climb_chosen.connect(_climb)
	menu.boss = BANDIT
	_show(menu)


## Goes on with this pet's climb, or starts one.
func _climb(pet: PetData, difficulty: int) -> void:
	var ladder := Ladder.new(pet, PETS, BANDIT)
	ladder.load_progress()
	ladder.difficulty = difficulty
	_show_ladder(ladder)


func _show_ladder(ladder: Ladder, just_won := false) -> void:
	var screen := LadderScreen.new()
	screen.ladder = ladder
	screen.just_won = just_won
	screen.menu_wanted.connect(show_menu)
	screen.fight_wanted.connect(_start_ladder_fight.bind(ladder))
	screen.new_climb_wanted.connect(func() -> void:
		ladder.start_over()
		ladder.save_progress()
		_show_ladder(ladder))
	_show(screen)


func _start_ladder_fight(ladder: Ladder) -> void:
	var screen := FightScreen.new()
	screen.left = ladder.pet
	screen.right = ladder.rival()
	screen.computer_level = ladder.level()
	screen.ladder_fight = ladder.step + 1
	screen.match_won.connect(func(winner: int) -> void: ladder.record(winner == 0))
	screen.menu_wanted.connect(show_menu)
	screen.rematch_wanted.connect(_start_ladder_fight.bind(ladder))
	screen.climb_wanted.connect(_show_ladder.bind(ladder, true))
	_show(screen)


## Any pet but this one.
func _surprise(pet: PetData) -> PetData:
	return PETS.filter(func(other: PetData) -> bool: return other != pet).pick_random()


## `level` is -1 when a second person plays the pet on the right.
func _start(left: PetData, right: PetData, level: int) -> void:
	var screen := FightScreen.new()
	screen.left = left
	screen.right = right
	screen.computer_level = level
	screen.menu_wanted.connect(show_menu)
	screen.rematch_wanted.connect(_start.bind(left, right, level))
	_show(screen)


func _show(screen: Node) -> void:
	get_tree().paused = false
	if _screen:
		_screen.queue_free()
	_screen = screen
	add_child(screen)
