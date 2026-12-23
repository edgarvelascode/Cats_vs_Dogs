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
## Only playable after enough tournament wins. See Ladder.WINS_NEEDED.
const HIDDEN: Array[PetData] = [
	BANDIT,
	preload("res://pets/twinkle/twinkle.tres"),
	preload("res://pets/cinder/cinder.tres"),
	preload("res://pets/tiny/tiny.tres"),
]

var _screen: Node


func _ready() -> void:
	show_menu()


## On a phone, the back button works like Escape, and a fight waits while the
## player is in another app.
func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			if _screen is Menu:
				get_tree().quit()
			elif _screen is FightScreen:
				(_screen as FightScreen).pause()
			else:
				show_menu.call_deferred()
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			if _screen is FightScreen:
				(_screen as FightScreen).pause()


func show_menu() -> void:
	var menu := Menu.new()
	menu.pets = PETS
	menu.hidden = HIDDEN
	menu.solo_chosen.connect(func(left: PetData, right: PetData, level: ComputerPlayer.Level) -> void:
		_start(left, right if right else _surprise(left), level))
	menu.duel_chosen.connect(func(left: PetData, right: PetData) -> void:
		_start(left, right if right else _surprise(left), -1))
	menu.practice_chosen.connect(_practise)
	menu.friends_chosen.connect(_show_bracket)
	menu.climb_chosen.connect(_climb)
	menu.boss = BANDIT
	_show(menu)
	Sound.play_music("menu")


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
	if just_won and ladder.is_finished():
		screen.newcomers.assign(HIDDEN.filter(func(pet: PetData) -> bool:
			return Ladder.WINS_NEEDED[pet.name] == Ladder.wins()))
	screen.menu_wanted.connect(show_menu)
	screen.fight_wanted.connect(_start_ladder_fight.bind(ladder))
	screen.new_climb_wanted.connect(func() -> void:
		ladder.start_over()
		ladder.save_progress()
		_show_ladder(ladder))
	_show(screen)
	Sound.play_music("victory" if ladder.is_finished() else "ladder")


func _start_ladder_fight(ladder: Ladder, is_rematch := false) -> void:
	var screen := FightScreen.new()
	screen.left = _dressed(ladder.pet, ladder.rival())
	screen.right = ladder.rival()
	screen.place = Location.home(ladder.rival())
	screen.has_introductions = not is_rematch
	if ladder.step == Ladder.FIGHTS - 1:
		screen.music = "boss"
	# The crowd grows as the final comes closer.
	if ladder.step >= 5:
		screen.watchers = ladder.rivals.slice(0, ladder.step)
	screen.computer_level = ladder.level()
	screen.ladder_fight = ladder.step + 1
	screen.match_won.connect(func(winner: int) -> void: ladder.record(winner == 0))
	screen.menu_wanted.connect(show_menu)
	screen.rematch_wanted.connect(_start_ladder_fight.bind(ladder, true))
	screen.climb_wanted.connect(_show_ladder.bind(ladder, true))
	_show(screen)


func _playable() -> Array[PetData]:
	return PETS + HIDDEN.filter(func(pet: PetData) -> bool: return Ladder.wins_missing(pet.name) == 0)


## Any pet but this one.
func _surprise(pet: PetData) -> PetData:
	return _playable().filter(func(other: PetData) -> bool: return other != pet).pick_random()


## `level` is -1 when a second person plays the pet on the right.
func _start(left: PetData, right: PetData, level: int, is_rematch := false) -> void:
	var screen := FightScreen.new()
	screen.left = _dressed(left, right)
	screen.right = _dressed(right, left)
	screen.place = Menu.place_against(screen.right)
	screen.has_introductions = not is_rematch
	screen.computer_level = level
	screen.menu_wanted.connect(show_menu)
	screen.rematch_wanted.connect(_start.bind(left, right, level, true))
	_show(screen)


## Bandit takes a special from whoever is on the other side.
func _dressed(pet: PetData, rival: PetData) -> PetData:
	if pet != BANDIT or rival.name in [BANDIT.name, Ladder.TWIN]:
		return pet
	return Ladder.steal(pet, rival, randf() < 0.5)


func _practise(pet: PetData, rival: PetData) -> void:
	var screen := FightScreen.new()
	screen.left = pet
	screen.right = rival if rival else _surprise(pet)
	screen.computer_level = 0.0
	screen.is_practice = true
	screen.place = Menu.place_against(screen.right)
	screen.menu_wanted.connect(show_menu)
	_show(screen)


func _show_bracket(bracket: Bracket = null) -> void:
	var screen := BracketScreen.new()
	screen.pets = _playable()
	screen.bracket = bracket
	screen.menu_wanted.connect(show_menu)
	screen.fight_wanted.connect(_start_bracket_fight)
	_show(screen)
	Sound.play_music("victory" if bracket and bracket.champion() else "ladder")


func _start_bracket_fight(bracket: Bracket) -> void:
	var pair := bracket.next_pair()
	# A person who meets the computer always plays on the left.
	var is_swapped := pair[1].is_person and not pair[0].is_person
	if is_swapped:
		pair.reverse()
	var screen := FightScreen.new()
	screen.left = _dressed(pair[0].pet, pair[1].pet)
	screen.right = _dressed(pair[1].pet, pair[0].pet)
	screen.computer_level = -1.0 if pair[1].is_person else bracket.level
	screen.place = bracket.place()
	screen.next_button = "Go on"
	if bracket.is_final():
		screen.music = "boss"
	screen.watchers.assign(bracket.beaten().map(func(entrant: Bracket.Entrant) -> PetData: return entrant.pet))
	screen.match_won.connect(func(winner: int) -> void:
		bracket.record(1 - winner if is_swapped else winner))
	screen.climb_wanted.connect(_show_bracket.bind(bracket))
	screen.menu_wanted.connect(show_menu)
	_show(screen)


func _show(screen: Node) -> void:
	get_tree().paused = false
	if _screen:
		_screen.queue_free()
	_screen = screen
	add_child(screen)
