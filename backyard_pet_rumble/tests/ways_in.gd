extends Node
## Presses the same buttons as a player, from the main screen into every kind of
## fight, with and without tag team. A script error on the way leaves the player
## on the wrong screen, and that is what this looks for.
##     godot --headless res://tests/ways_in.tscn

const PICK_TWO: Array[String] = ["Select", "Select", "Pick a map", "Fight here!"]
const PICK_FOUR: Array[String] = ["Select", "Select", "Select", "Select", "Pick a map", "Fight here!"]

var _main: Node
var _checks := 0
var _failures := 0
var _listener := Listener.new()


func _ready() -> void:
	_open_game()
	for is_tag: bool in [false, true]:
		var how := " as a tag team" if is_tag else ""
		var picks := PICK_FOUR if is_tag else PICK_TWO
		var alone := picks.slice(0, 2 if is_tag else 1)
		await _go("A single fight" + how, is_tag, ["Single fight", "Normal"] + picks, FightScreen)
		await _go("Two players" + how, is_tag, ["2 players"] + picks, FightScreen)
		await _go("Training" + how, is_tag, ["Extras", "Training"] + picks, FightScreen)
		await _go("The Backyard Cup" + how, is_tag, ["Tournament", "Backyard Cup", "Easy"] + alone + ["Go climb!"], StoryScreen)
		await _go("The Grand Rumble" + how, is_tag, ["Tournament", "Grand Rumble", "Easy"] + alone + ["Go climb!"], StoryScreen)
		_main.show_start()
		_main._pick_pets(PetSelect.Mode.RUSH)
		await _go("Boss Rush" + how, is_tag, alone + ["Bring them on!"], FightScreen, false)
		_main._pick_pets(PetSelect.Mode.ONLINE)
		await _go("Online" + how, is_tag, alone + ["Go online!"], NameScreen, false)
	await _go("Achievements", false, ["Extras", "Achievements"], BadgesScreen)
	await _go("The wardrobe", false, ["Extras", "Wardrobe", "Biscuit"], DressScreen)
	await _go("Scenes", false, ["Extras", "Scenes"], ScenesScreen)
	await _go("The leaderboard and back", false, ["Leaderboard", "Back"], StartScreen)
	await _go("The daily challenge", false, ["Daily"], DailyScreen)
	_finish()


## Any script error counts, even where the right screen came up.
class Listener extends Logger:
	var errors: Array[String] = []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor: bool, type: int, _traces: Array[ScriptBacktrace]) -> void:
		if type == ERROR_TYPE_SCRIPT:
			errors.append("%s:%d %s" % [file, line, rationale if rationale else code])


func _finish() -> void:
	OS.remove_logger(_listener)
	for error in _listener.errors:
		_check(error, false)
	print("%d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures else 0)


func _open_game() -> void:
	OS.add_logger(_listener)
	Practice.remember("was_offered")
	_main = load("res://main.gd").new()
	add_child(_main)
	StartScreen._has_started = true
	Sound.introductions = false


func _go(what: String, is_tag: bool, buttons: Array, goal: Variant, from_start := true) -> void:
	_forget_climbs()
	PetSelect.is_tag = is_tag
	PetSelect.chosen = [0, PetSelect.SURPRISE, 1 if is_tag else PetSelect.SURPRISE, PetSelect.SURPRISE]
	if from_start:
		_main.show_start()
	else:
		(_main._screen as PetSelect)._need_partner()
		(_main._screen as PetSelect).refresh()
	await _wait()
	for words: String in buttons:
		var button := _find(words)
		if button == null:
			_check("%s: there is a button \"%s\"" % [what, words], false)
			return
		button.pressed.emit()
		await _wait()
	_check("%s can be reached" % what, is_instance_of(_main._screen, goal))


func _wait() -> void:
	for i in 4:
		await get_tree().process_frame


func _find(words: String) -> Button:
	for button: Button in _main.find_children("*", "Button", true, false):
		var title := button.get_node_or_null("Title") as Label
		var is_it := button.text == words or title and title.text == words
		for label: Label in button.find_children("*", "Label", true, false):
			is_it = is_it or label.text == words
		if is_it and not button.disabled and button.is_visible_in_tree() and not button.is_queued_for_deletion():
			return button
	return null


## Every climb starts from the bottom.
func _forget_climbs() -> void:
	for file: String in Ladder.FILES:
		DirAccess.remove_absolute(file)
	for title in Ladder.NAMES:
		Ladder.remember("cup_story", title)


func _check(what: String, is_good: bool) -> void:
	_checks += 1
	if not is_good:
		_failures += 1
		print("FAILED: %s (on %s)" % [what, (_main._screen.get_script() as Script).resource_path])
