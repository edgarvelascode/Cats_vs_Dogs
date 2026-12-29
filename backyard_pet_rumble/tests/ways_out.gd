extends "res://tests/ways_in.gd"
## The other way round: Back after every choice, the end of every fight and the
## end of every cup. No screen may leave a player without a way out.
##     godot --headless res://tests/ways_out.tscn


func _ready() -> void:
	_open_game()
	for is_tag: bool in [false, true]:
		var how := " as a tag team" if is_tag else ""
		await _take_back("Single fight" + how, is_tag, ["Single fight", "Normal"], 4 if is_tag else 2)
		await _take_back("2 players" + how, is_tag, ["2 players"], 4 if is_tag else 2)
		await _take_back("Backyard Cup" + how, is_tag, ["Tournament", "Backyard Cup", "Easy"], 2 if is_tag else 1)
	await _end_fights()
	for cup: int in Ladder.NAMES.size():
		await _win_cup(cup)
	_finish()


## Selects every pet, and takes all of them back one by one.
func _take_back(what: String, is_tag: bool, buttons: Array, picks: int) -> void:
	await _go(what, is_tag, buttons, PetSelect)
	var screen := _main._screen as PetSelect
	for i in picks:
		await _press("Select")
	for i in range(picks - 1, -1, -1):
		screen.go_back()
		await _wait()
		_check("%s: Back leaves %d of %d pets" % [what, i, picks], _main._screen == screen and screen._is_selected.count(true) == i)
	screen.go_back()
	await _wait()
	_check("%s: Back leaves the page" % what, _main._screen != screen)


## Every button on the card at the end, after a win and after a loss.
func _end_fights() -> void:
	for winner in 2:
		for words: String in ["Rematch", "Menu"]:
			var what := "%s after a %s" % [words, ["win", "loss"][winner]]
			await _go(what, false, ["Single fight", "Normal"] + PICK_TWO, FightScreen)
			var before: Node = _main._screen
			await _end_fight(winner)
			await _press(words)
			_check(what, _main._screen != before and _main._screen is FightScreen == (words == "Rematch"))


func _end_fight(winner: int) -> void:
	var fight: Fight = (_main._screen as FightScreen).fight
	fight.last_winner = winner
	fight.wins[winner] = fight.rounds_to_win
	fight.phase = Fight.Phase.ROUND_OVER
	# A key skips the winner's dance, but not right away.
	fight._phase_frames = Fight.ROUND_OVER_FRAMES
	fight.hurry()
	_check("The end can't be skipped too early", fight._phase_frames > 1)
	fight._phase_frames -= Fight.HURRY_FRAMES + 1
	fight.hurry()
	for i in 8:
		await get_tree().physics_frame
	await _wait()


func _win_cup(cup: int) -> void:
	for losses in 2:
		for words: String in ["Climb again", "Menu"]:
			var ladder := Ladder.new(_main.PETS[0], _main.PETS, _main.BANDIT, cup, _main.HIDDEN + _main.VISITORS + _main.UNDEAD)
			ladder.step = ladder.fights()
			ladder.losses = losses
			_main._show_ladder(ladder, true)
			await _wait()
			for i in 8: # The story comes first.
				if _main._screen is LadderScreen:
					break
				for button: Button in _main._screen.find_children("*", "Button", true, false):
					if button.is_visible_in_tree() and not button.disabled:
						button.pressed.emit()
						break
				await _wait()
			var screen: Node = _main._screen
			_check("%s is won and shows the champion" % Ladder.NAMES[cup], screen is LadderScreen and (screen as LadderScreen)._rig != null)
			await _press(words)
			_check("%s: \"%s\" leaves the champion" % [Ladder.NAMES[cup], words], _main._screen != screen)


func _press(words: String) -> void:
	var button := _find(words)
	_check("There is a button \"%s\"" % words, button != null)
	if button:
		button.pressed.emit()
	await _wait()
