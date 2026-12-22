extends Node
## Swaps between the menu and the fight.

const BISCUIT: PetData = preload("res://pets/biscuit/biscuit.tres")
const MARMALADE: PetData = preload("res://pets/marmalade/marmalade.tres")

var _screen: Node


func _ready() -> void:
	show_menu()


func show_menu() -> void:
	var menu := Menu.new()
	menu.pets = [BISCUIT, MARMALADE]
	menu.solo_chosen.connect(_start_solo)
	menu.duel_chosen.connect(func() -> void: _start(BISCUIT, MARMALADE, -1))
	_show(menu)


func _start_solo(pet: PetData, level: ComputerPlayer.Level) -> void:
	_start(pet, MARMALADE if pet == BISCUIT else BISCUIT, level)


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
