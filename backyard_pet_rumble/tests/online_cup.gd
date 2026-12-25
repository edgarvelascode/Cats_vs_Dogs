extends Node
## Tests for the online Friends cup. They are not in run_tests.gd because the
## lines to the server need the whole project to be loaded.
##     godot --headless res://tests/online_cup.tscn

var _checks := 0
var _failures := 0


func _ready() -> void:
	_test_online_cup()
	_test_sidelines()
	print("%d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures else 0)


func _check(what: String, is_good: bool) -> void:
	_checks += 1
	if not is_good:
		_failures += 1
		print("FAILED: ", what)


## The server names one fight at a time, and everybody else looks on.
func _test_online_cup() -> void:
	var link := CupLink.new()
	link.cup = {
		"phase": "on", "you": 1.0, "now": "0-1",
		"people": [{ "name": "A" }, { "name": "B" }, { "name": "C", "hasLeft": true }],
		"entrants": [{ "person": 0.0, "pet": "Biscuit" }, { "person": -1.0, "pet": "Echo" }, { "person": -1.0, "pet": "Iggy" }, { "person": 1.0, "pet": "Monty" }],
		"rounds": [[0.0, 1.0, 2.0, 3.0], [0.0, -1.0], [-1.0]],
		"rooms": { "0-0": "mone", "0-1": "mtwo" },
	}
	var mine := link.my_fight()
	_check("It's my turn", mine.round == 0 and mine.at == 1 and mine.side == 1 and mine.room == "mtwo")
	_check("The rival is the computer", mine.rival.pet == "Iggy" and not mine.is_shared)
	_check("The others look on", link.onlookers(mine.entrants).map(func(one: Dictionary) -> String: return one.pet) == ["Biscuit", "Echo"])
	link.cup.you = 0.0
	_check("Somebody else's turn", link.my_fight().is_empty() and link.fight_now().side == -1 and link.is_in())
	link.cup.entrants[1].person = 2.0
	_check("Who has left doesn't look on", link.onlookers(mine.entrants).size() == 1)
	link.cup.you = 2.0
	_check("Out of the cup", not link.is_in())
	link.cup.now = "1-0"
	_check("Not both are known", link.fight_now().is_empty())
	for nonsense: String in ["", "7-0", "x-y", "0-9", "-1-0", "+-1"]:
		link.cup.now = nonsense
		_check("No fight at '%s'" % nonsense, link.fight_now().is_empty())
	link.free()


## Whoever watches sees exactly the fight that took place, also from the middle.
func _test_sidelines() -> void:
	var sender := ShowSender.new()
	var watcher := ShowWatcher.new()
	var show := { "t": "show", "pets": ["Biscuit", "Monty"], "looks": [[0, 0], [0, 0]], "frames": [[0, 0], [0, 0]], "people": [0, -1], "seed": 5, "delay": 0, "yard": true, "home": 1 }
	watcher._read({ "t": "show", "pets": ["Biscuit"] })
	_check("Nonsense isn't a fight", watcher.show.is_empty())
	watcher._read(JSON.parse_string(JSON.stringify(show)))
	_check("The fight is known", watcher.show.get("home") == 1.0)
	var fights: Array[Fight] = []
	for i in 2:
		var fight := Fight.new(preload("res://pets/biscuit/biscuit.tres"), preload("res://pets/monty/monty.tres"))
		fight.has_surprises = true
		fight.surprise_seed = 5
		fight.start_round()
		fights.append(fight)
	var players := [ComputerPlayer.new(fights[0], 0, 2, 3), ComputerPlayer.new(fights[0], 1, 2, 4)]
	var frames := 0
	while fights[0].phase != Fight.Phase.MATCH_OVER and frames < 60 * 300:
		var pressed: Array[FightInput] = [players[0].read(), players[1].read()]
		var inputs: Array[FightInput] = sender.add(pressed)
		fights[0].step(inputs[0], inputs[1])
		frames += 1
	for start in range(0, frames, 7):
		for side in 2:
			# Some of it comes twice.
			watcher._take(ShowSender.pack(side, maxi(0, start - 3), sender._inputs[side].slice(maxi(0, start - 3), start + 7)))
	_check("All of it arrives", watcher.waiting() == frames)
	while watcher.waiting() > 0:
		var inputs: Array[FightInput] = watcher.take()
		fights[1].step(inputs[0], inputs[1])
	_check("Both see the same fight", fights[1].phase == Fight.Phase.MATCH_OVER and fights[0].digest() == fights[1].digest())
	watcher._take(ShowSender.pack(0, frames + 5, PackedInt32Array([1, 1])))
	_check("Nothing is skipped", watcher._inputs[0].size() == frames)
	sender.free()
	watcher.free()
