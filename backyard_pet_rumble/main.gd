extends Node
## Swaps between the menu and the fight.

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
	_show(menu)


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
