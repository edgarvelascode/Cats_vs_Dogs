extends SceneTree
## Checks the fight rules without opening a window. Run from this folder:
##   godot --headless -s tests/run_tests.gd
## Add "-- balance" to also play 600 computer matches at each level.

var _failures := 0
var _checks := 0
var _biscuit: PetData = load("res://pets/biscuit/biscuit.tres")
var _marmalade: PetData = load("res://pets/marmalade/marmalade.tres")


func _init() -> void:
	_test_quick_beats_heavy()
	_test_heavy_breaks_guard()
	_test_guard_softens_quick()
	_test_stubborn()
	_test_stalk()
	_test_toss_can_be_hopped()
	_test_early_press_counts()
	_test_tosses()
	_test_dash()
	_test_hop_attack()
	_test_a_long_hop_passes_a_pet()
	_test_levels_get_harder()
	_test_special_direction_and_recharge()
	_test_big_move_needs_meter()
	_test_pets_stay_apart_and_in_yard()
	_test_time_out()
	_test_whole_matches_end()
	print("%d checks, %d failed" % [_checks, _failures])
	if "balance" in OS.get_cmdline_user_args():
		_balance()
	quit(1 if _failures else 0)


func _check(what: String, passed: bool) -> void:
	_checks += 1
	if not passed:
		_failures += 1
		printerr("FAILED: ", what)


## A fight that is past the intro, with the pets `gap` steps apart.
func _fight(left: PetData, right: PetData, gap: float) -> Fight:
	var fight := Fight.new(left, right)
	fight.start_round()
	fight.phase = Fight.Phase.FIGHTING
	fight.pets[0].x = 40.0
	fight.pets[1].x = 40.0 + Fighter.BODY + gap
	for pet in fight.pets:
		pet.recharge = { pet.pet.special_1: 0, pet.pet.special_2: 0 }
	return fight


func _press(button := "", move := 0.0) -> FightInput:
	var input := FightInput.new()
	input.move = move
	if button:
		input.set(button, true)
	return input


func _run(fight: Fight, frames: int, left_hold := "", right_hold := "") -> void:
	for i in frames:
		fight.step(_press(left_hold), _press(right_hold))


func _test_quick_beats_heavy() -> void:
	var fight := _fight(_biscuit, _marmalade, 5.0)
	fight.step(_press("quick"), _press("heavy"))
	_run(fight, 40)
	_check("Quick lands first", fight.pets[1].life < _marmalade.life)
	_check("Quick stops the Heavy", fight.pets[0].life == _biscuit.life)


func _test_heavy_breaks_guard() -> void:
	var fight := _fight(_biscuit, _marmalade, 5.0)
	fight.step(_press("heavy"), _press("guard"))
	_run(fight, 24, "", "guard")
	_check("Heavy goes through Guard at full damage",
		is_equal_approx(fight.pets[1].life, _marmalade.life - _biscuit.heavy.damage * 1.05))
	_check("A broken Guard leaves the pet stunned", fight.pets[1].state == Fighter.State.STUNNED)


func _test_guard_softens_quick() -> void:
	var fight := _fight(_marmalade, _biscuit, 5.0)
	fight.step(_press("quick"), _press("guard"))
	_run(fight, 12, "", "guard")
	_check("Guard lets a fifth of a Quick through",
		is_equal_approx(fight.pets[1].life, _biscuit.life - 6.0 * 0.95 * 0.2))
	_check("Guard holds", fight.pets[1].state == Fighter.State.GUARD)


func _test_stubborn() -> void:
	var fight := _fight(_biscuit, _marmalade, 5.0)
	fight.step(_press("heavy"), _press("quick"))
	_run(fight, 40)
	_check("Biscuit is hurt by the Quick", fight.pets[0].life < _biscuit.life)
	_check("Biscuit's Heavy lands anyway", fight.pets[1].life < _marmalade.life)


func _test_stalk() -> void:
	var fight := _fight(_marmalade, _biscuit, 5.0)
	fight.pets[0].frames_since_hit = Fighter.STALK_FRAMES
	fight.step(_press("quick"), _press())
	_run(fight, 12)
	_check("A stalking hit does 30% more",
		is_equal_approx(fight.pets[1].life, _biscuit.life - 6.0 * 0.95 * 1.3))
	_check("Stalk is used up", not fight.pets[0].is_stalking())


func _test_toss_can_be_hopped() -> void:
	var fight := _fight(_biscuit, _marmalade, 30.0)
	fight.step(_press("special"), _press())
	_run(fight, 70)
	_check("A toss hits a pet that stands still", fight.pets[1].life < _marmalade.life)
	fight = _fight(_biscuit, _marmalade, 30.0)
	fight.step(_press("special"), _press())
	_run(fight, 41)
	fight.step(_press(), _press("hop"))
	_run(fight, 60)
	_check("Hopping clears a toss", fight.pets[1].life == _marmalade.life)


func _test_tosses() -> void:
	var fight := _fight(_marmalade, _biscuit, 80.0)
	for i in 4:
		fight.step(_press("toss"), _press("", 1.0))
		for j in 18:
			fight.step(_press(), _press("", 1.0))
		if i == 2:
			_check("Three tosses, then empty", fight.pets[0].tosses_left == 0)
	_check("A fourth press does nothing", fight.pets[0].state == Fighter.State.READY)
	_run(fight, Fighter.TOSS_RELOAD_FRAMES)
	_check("Tosses reload", fight.pets[0].tosses_left >= 1)
	fight = _fight(_marmalade, _biscuit, 50.0)
	fight.step(_press("toss"), _press("toss"))
	_run(fight, 60)
	_check("Tosses that meet cancel out",
		fight.pets[0].life == _marmalade.life and fight.pets[1].life == _biscuit.life)


func _test_dash() -> void:
	var fight := _fight(_biscuit, _marmalade, 60.0)
	for push in [1.0, 1.0, 0.0, 0.0, 1.0]:
		fight.step(_press("", push), _press())
	_check("Two quick pushes dash", fight.pets[0].state == Fighter.State.DASH)
	_run(fight, 5)
	fight.step(_press("quick"), _press())
	_check("A dash turns into an attack", fight.pets[0].state == Fighter.State.WINDUP)


func _test_hop_attack() -> void:
	var fight := _fight(_biscuit, _marmalade, 5.0)
	fight.step(_press("hop"), _press())
	_run(fight, 16)
	fight.step(_press("quick"), _press())
	_run(fight, 12)
	_check("A Quick lands from a hop", fight.pets[1].life < _marmalade.life)


func _test_early_press_counts() -> void:
	var fight := _fight(_biscuit, _marmalade, 60.0)
	fight.step(_press("quick"), _press())
	_run(fight, 14)
	fight.step(_press("heavy"), _press())
	_run(fight, 7)
	_check("A press just before recovery ends still comes out",
		fight.pets[0].state == Fighter.State.WINDUP and fight.pets[0].move == _biscuit.heavy)


func _test_special_direction_and_recharge() -> void:
	var fight := _fight(_biscuit, _marmalade, 60.0)
	fight.step(_press("special", 1.0), _press("special"))
	_check("Toward plus Special is the second special", fight.pets[0].move == _biscuit.special_2)
	_check("Special alone is the first special", fight.pets[1].move == _marmalade.special_1)
	_run(fight, 90)
	fight.step(_press("special", 1.0), _press())
	_check("A special cannot be used while recharging", fight.pets[0].state == Fighter.State.READY)


func _test_big_move_needs_meter() -> void:
	var fight := _fight(_biscuit, _marmalade, 10.0)
	fight.step(_press("big_move"), _press())
	_check("No Big Move without a full meter", fight.pets[0].state == Fighter.State.READY)
	_run(fight, 10)
	fight.pets[0].meter = Fighter.FULL_METER
	fight.step(_press("big_move"), _press())
	_check("A full meter unlocks it", fight.pets[0].move == _biscuit.big_move)
	_check("It empties the meter", fight.pets[0].meter == 0.0)


func _test_pets_stay_apart_and_in_yard() -> void:
	var fight := _fight(_biscuit, _marmalade, 10.0)
	for i in 400:
		fight.step(_press("", 1.0), _press("", 1.0))
	var left := fight.pets[0]
	var right := fight.pets[1]
	_check("Pets stay in the yard", right.x <= Fighter.YARD + Fighter.BODY / 2.0)
	_check("Pets do not overlap", right.x - left.x >= Fighter.BODY - 0.01)


func _test_time_out() -> void:
	var fight := _fight(_biscuit, _marmalade, 40.0)
	fight.pets[1].life -= 10.0
	fight.frames_left = 3
	_run(fight, 5)
	_check("The pet with more life left wins on time", fight.wins == ([1, 0] as Array[int]))


func _test_levels_get_harder() -> void:
	for level: ComputerPlayer.Level in [ComputerPlayer.Level.NORMAL, ComputerPlayer.Level.HARD]:
		var wins := 0
		for i in 20:
			wins += 1 if _play(level - 1, i + 1, level).winner == 0 else 0
		_check("%s beats the level below" % ComputerPlayer.Level.keys()[level], wins >= 15)


func _test_a_long_hop_passes_a_pet() -> void:
	var fight := _fight(_biscuit, _marmalade, 5.0)
	var start := fight.pets[0].x
	fight.step(_press("hop", 1.0), _press())
	for i in Fighter.HOP_FRAMES:
		fight.step(_press("", 1.0), _press())
	_check("A forward hop travels two pet lengths", fight.pets[0].x - start >= Fighter.BODY * 2.0)


## Both sides play at `level`, unless the left one has a level of its own.
func _play(level: ComputerPlayer.Level, seed_value: int, left_level := -1) -> Dictionary:
	var fight := Fight.new(_biscuit, _marmalade)
	var left := ComputerPlayer.new(fight, 0, (level if left_level < 0 else left_level) as ComputerPlayer.Level, seed_value)
	var right := ComputerPlayer.new(fight, 1, level, seed_value + 100000)
	fight.start_round()
	var frames := 0
	while fight.phase != Fight.Phase.MATCH_OVER and frames < 60000:
		fight.step(left.read(), right.read())
		frames += 1
	return { "winner": fight.wins.find(2), "rounds": fight.round_number, "frames": frames }


func _test_whole_matches_end() -> void:
	for i in 12:
		_check("Match %d has a winner" % i, _play(ComputerPlayer.Level.NORMAL, i + 1).winner >= 0)


func _balance() -> void:
	for level in ComputerPlayer.Level.values():
		var wins := 0
		var seconds := 0.0
		var rounds := 0
		for i in 600:
			var result := _play(level, i + 1)
			wins += 1 if result.winner == 0 else 0
			rounds += result.rounds
			seconds += (result.frames - result.rounds * 270) / 60.0
		print("%s: Biscuit wins %.1f%%, average round %.1f seconds" % [
			ComputerPlayer.Level.keys()[level], wins / 6.0, seconds / rounds])
