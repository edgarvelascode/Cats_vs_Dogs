extends SceneTree
## Checks the fight rules without opening a window. Run from this folder:
##   godot --headless -s tests/run_tests.gd
## Add "-- balance" to also play 600 computer matches at each level.

var _failures := 0
var _checks := 0
var _biscuit: PetData = load("res://pets/biscuit/biscuit.tres")
var _marmalade: PetData = load("res://pets/marmalade/marmalade.tres")


func _init() -> void:
	# Any day without a holiday. The tests for the holidays pick their own.
	Season.pretend = { "year": 2026, "month": 6, "day": 15 }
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
	_test_hard_shell()
	_test_copycat()
	_test_stash()
	_test_double_toss()
	_test_second_hop()
	_test_dropped_tail()
	_test_regrow_and_stink()
	_test_slow_and_lock()
	_test_ground_traps()
	_test_boomerang_hits_twice()
	_test_every_pet_can_finish_a_match()
	_test_ladder()
	_test_ladder_is_remembered()
	_test_left_in_the_middle()
	_test_grand_rumble()
	_test_challengers()
	_test_out_of_breath()
	_test_heavy_breath()
	_test_diagonal_hops()
	_test_safe_area()
	_test_thumb_hops()
	_test_lockstep()
	_test_reborn()
	_test_charms_take_turns()
	_test_finishers()
	_test_finishers_vary()
	_test_scenes()
	_test_practice_goes_on()
	_test_bandit_climbs()
	_test_unlocking()
	_test_legends_climb()
	_test_mirror_hide()
	_test_hot_head()
	_test_big_bones()
	_test_bracket()
	_test_every_pet_has_words()
	_test_homes()
	_test_every_pet_moves()
	_test_twists()
	_test_surprises()
	_test_combos()
	_test_rush()
	_test_daily()
	_test_wardrobe()
	_test_badges()
	_test_tag_team()
	_test_season()
	_test_holiday_cup()
	_test_visitors_fight()
	_test_undead_fight()
	_test_crypt()
	_test_holiday_challenges()
	_test_season_rewards()
	_test_rivals()
	_test_names_and_blocks()
	_test_progress_moves()
	_test_spanish()
	_test_whole_matches_end()
	_test_habits_lose()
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
		is_equal_approx(fight.pets[1].life, _biscuit.life - _marmalade.quick.damage * 0.95 * 0.2))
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
		is_equal_approx(fight.pets[1].life, _biscuit.life - _marmalade.quick.damage * 0.95 * 1.3))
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


func _pet(id: String) -> PetData:
	return load("res://pets/%s/%s.tres" % [id, id])


func _test_hard_shell() -> void:
	var boulder := _pet("boulder")
	var fight := _fight(_marmalade, boulder, 5.0)
	fight.step(_press("quick"), _press("guard"))
	_run(fight, 12, "", "guard")
	_check("Boulder's Guard lets nothing through", fight.pets[1].life == boulder.life)
	fight = _fight(_marmalade, boulder, 5.0)
	fight.step(_press("heavy"), _press("guard"))
	_run(fight, 24, "", "guard")
	_check("A Heavy only half breaks it", is_equal_approx(fight.pets[1].life,
		boulder.life - _marmalade.heavy.damage * boulder.damage_taken * 0.5))
	fight = _fight(_marmalade, boulder, 60.0)
	fight.pets[1].life = 50.0
	fight.step(_press(), _press("special"))
	_run(fight, 12)
	_check("Tucking in heals", fight.pets[1].life > 50.0 and fight.pets[1].tucked_frames > 0)


func _test_copycat() -> void:
	var fight := _fight(_pet("echo"), _biscuit, 60.0)
	fight.step(_press("special", 1.0), _press())
	_check("Nothing to copy at first", fight.pets[0].state == Fighter.State.READY)
	_run(fight, Fighter.EARLY_PRESS_FRAMES + 2) # Let that press be forgotten.
	fight.step(_press(), _press("special"))
	_run(fight, 10)
	fight.step(_press("special", 1.0), _press())
	_check("Copycat repeats the last special",
		fight.pets[0].move != null and fight.pets[0].move.title == _biscuit.special_1.title)
	_check("A copy is weaker",
		is_equal_approx(fight.pets[0].move.damage, _biscuit.special_1.damage * Fighter.COPY_STRENGTH))


func _test_stash() -> void:
	var fight := _fight(_pet("peanut"), _biscuit, 90.0)
	_run(fight, Fighter.STASH_FRAMES * 2 + 5)
	_check("Seeds are stored up to three", fight.pets[0].stash == Fighter.MAX_STASH)
	fight.step(_press("special"), _press())
	_run(fight, 12)
	_check("Seed Spit throws them all",
		fight.tosses.size() == Fighter.MAX_STASH and fight.pets[0].stash == 0)


func _test_double_toss() -> void:
	var peanut := _fight(_pet("peanut"), _biscuit, 60.0).pets[0]
	var other := _fight(_marmalade, _biscuit, 60.0).pets[0]
	for fighter: Fighter in [peanut, other]:
		fighter.tosses_left = 0
		for i in Fighter.TOSS_RELOAD_FRAMES:
			fighter._reload_tosses()
	_check("Two seeds a throw come back more slowly", peanut.tosses_left == 0 and other.tosses_left == 1)


func _test_second_hop() -> void:
	for id in ["pocket", "biscuit"]:
		var fight := _fight(_pet(id), _marmalade, 60.0)
		var frames := 1
		fight.step(_press("hop"), _press())
		_run(fight, 16)
		fight.step(_press("hop"), _press())
		while fight.pets[0].state == Fighter.State.HOP and frames < 90:
			fight.step(_press(), _press())
			frames += 1
		if id == "pocket":
			_check("Pocket hops again in mid-air", frames > 24)
		else:
			_check("Other pets cannot", frames < 16)


func _test_dropped_tail() -> void:
	var iggy := _pet("iggy")
	var fight := _fight(_marmalade, iggy, 5.0)
	var full := _marmalade.heavy.damage * iggy.damage_taken
	fight.pets[1].take_hit(fight.pets[0], _marmalade.heavy, 1)
	_check("The first Heavy does half", is_equal_approx(fight.pets[1].life, iggy.life - full / 2.0))
	fight.pets[1].take_hit(fight.pets[0], _marmalade.heavy, 1)
	_check("The second does it all", is_equal_approx(fight.pets[1].life, iggy.life - full * 1.5))


func _test_regrow_and_stink() -> void:
	var axel := _pet("axel")
	var petunia := _pet("petunia")
	var fight := _fight(axel, petunia, 80.0)
	fight.pets[0].life = 50.0
	_run(fight, 60)
	_check("No healing before two seconds", fight.pets[0].life == 50.0)
	_run(fight, 120)
	_check("Healing after that", fight.pets[0].life > 50.5)
	fight.pets[0].take_hit(fight.pets[1], petunia.special_2, 1)
	var after_hit := fight.pets[0].life
	_run(fight, 110)
	_check("Stink keeps hurting", fight.pets[0].life < after_hit - 1.5)


func _test_slow_and_lock() -> void:
	var velvet := _pet("velvet")
	var fight := _fight(velvet, _biscuit, 90.0)
	fight.pets[1].take_hit(fight.pets[0], velvet.special_1, 1)
	_run(fight, 40)
	var from := fight.pets[1].x
	for i in 30:
		fight.step(_press(), _press("", 1.0))
	_check("Webs slow a pet down", fight.pets[1].x - from < _biscuit.speed * Fighter.PACE / 2.0 * 0.6)
	var pocket := _pet("pocket")
	fight = _fight(pocket, _biscuit, 5.0)
	fight.pets[1].take_hit(fight.pets[0], pocket.special_2, 1)
	_check("Snatch locks specials", not fight.pets[1].can_use(_biscuit.special_1, fight.pets[0]))


func _test_ground_traps() -> void:
	var velvet := _pet("velvet")
	var fight := _fight(velvet, _biscuit, 60.0)
	fight.step(_press("special", 1.0), _press())
	_run(fight, 40)
	_check("A silk trap waits on the ground", fight.traps.size() == 1)
	for i in 90:
		fight.step(_press(), _press("", -1.0))
	_check("It goes off when stepped on", fight.traps.is_empty() and fight.pets[1].life < _biscuit.life)
	fight = _fight(_pet("pocket"), _biscuit, 100.0)
	fight.step(_press("toss"), _press())
	_run(fight, 90)
	_check("A banana lands and stays", fight.traps.size() == 1)


func _test_boomerang_hits_twice() -> void:
	var fight := _fight(_pet("matilda"), _biscuit, 25.0)
	fight.step(_press("toss"), _press())
	_run(fight, 34)
	var after_first := fight.pets[1].life
	_run(fight, 70)
	_check("A boomerang hits on the way out", after_first < _biscuit.life)
	_check("And on the way home", fight.pets[1].life < after_first)
	_check("Then it is caught", fight.tosses.is_empty())


func _test_every_pet_can_finish_a_match() -> void:
	for id in ["rattles", "nine", "bubbles", "nibbles", "patches", "crumbs", "sniffles", "flurry", "fizz", "nip", "monty", "peanut", "boulder", "echo", "iggy", "pocket", "velvet", "matilda", "axel", "petunia"]:
		_check("%s can finish a match" % id, _play(ComputerPlayer.Level.NORMAL, 5, -1, _pet(id)).winner >= 0)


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


func _all_pets() -> Array[PetData]:
	var pets: Array[PetData] = []
	for id in Ladder.RIVALS:
		pets.append(_pet(id.to_lower()))
	return pets


func _test_ladder() -> void:
	var pets := _all_pets()
	var bandit := _pet("bandit")
	for pet in pets:
		var ladder := Ladder.new(pet, pets, bandit)
		var met: Array[String] = []
		var last_level := -1.0
		var harder := true
		while not ladder.is_finished():
			if ladder.step == 3:
				_check("%s meets the set rival in fight 4" % pet.name, ladder.rival().name == Ladder.RIVALS[pet.name])
			harder = harder and ladder.level() > last_level
			last_level = ladder.level()
			met.append(ladder.rival().name)
			ladder.record(true)
		_check("%s's climb has 6 fights and ends with Bandit" % pet.name, met.size() == 6 and met[-1] == "Bandit")
		var different := {}
		for id in met:
			different[id] = true
		_check("%s meets 6 different rivals" % pet.name, different.size() == 6 and pet.name not in different)
		_check("Each fight is harder than the last", harder)
		_check("No loss earns a gold collar", ladder.collar == Ladder.Collar.GOLD)

	var ladder := Ladder.new(_biscuit, pets, bandit)
	var first := ladder.rival()
	ladder.record(false)
	_check("A loss keeps the same rival", ladder.step == 0 and ladder.rival() == first)
	for i in 5:
		ladder.record(true)
	var thief := ladder.rival()
	var beaten := ladder.rivals.slice(0, 5)
	_check("Bandit steals a special from a beaten pet", beaten.any(func(pet: PetData) -> bool:
		return thief.special_1 in [pet.special_1, pet.special_2]))
	_check("Stealing leaves the original Bandit alone", bandit.special_1 != thief.special_1)
	ladder.record(true)
	_check("A loss on the way earns a plain collar", ladder.collar == Ladder.Collar.SILVER)
	ladder.start_over()
	_check("A new climb keeps the collar", ladder.step == 0 and ladder.collar == Ladder.Collar.SILVER)


func _test_left_in_the_middle() -> void:
	var pets := _all_pets()
	var file := "user://test_climb.cfg"
	DirAccess.remove_absolute(file)
	var cup := Ladder.Cup.BACKYARD
	_check("No climb yet", Ladder.open_climb(cup, pets, file).is_empty())
	for pair: Array in [[_marmalade, 3], [_biscuit, 2]]:
		var ladder := Ladder.new(pair[0], pets, _pet("bandit"))
		ladder.file = file
		ladder.difficulty = pair[1] - 1
		for i: int in pair[1]:
			ladder.record(true)
	var climb := Ladder.open_climb(cup, pets, file)
	_check("The last climb goes on", climb.pet == _biscuit and climb.step == 2 and climb.difficulty == 1)
	var old := ConfigFile.new()
	old.load(file)
	old.erase_section_key(Ladder.EVERYONE, "last")
	old.erase_section_key("Marmalade", "difficulty")
	old.save(file)
	climb = Ladder.open_climb(cup, pets, file)
	_check("In an old file, the furthest one does", climb.pet == _marmalade and climb.difficulty == -1)
	DirAccess.remove_absolute(file)

	var before := FileAccess.get_file_as_string(Rush.FILE)
	var rush := Rush.new(_biscuit, pets, [])
	rush.win(0.3)
	var run := Rush.open_run(pets)
	_check("A rush goes on", run != null and run.pet == _biscuit and run.step == 1 and is_equal_approx(run.life, 0.55) and run.rivals == rush.rivals)
	run.lose()
	_check("A lost rush is over", Rush.open_run(pets) == null and Rush.record("Biscuit") >= 1)
	for i in 4:
		rush.win(1.0)
	_check("So is a finished one", rush.is_finished() and Rush.open_run(pets) == null)
	if before:
		FileAccess.open(Rush.FILE, FileAccess.WRITE).store_string(before)
	else:
		DirAccess.remove_absolute(Rush.FILE)

	for size: int in [4, 8]:
		var entrants: Array[Bracket.Entrant] = []
		for pet in pets.slice(0, size):
			entrants.append(Bracket.Entrant.new(pet, "Player 1" if entrants.is_empty() else ""))
		var bracket := Bracket.new(entrants)
		bracket.level = 2.0
		for i in size - 1:
			bracket.save(file)
			var again := Bracket.open_cup(pets, file)
			var names := func(which: Bracket) -> Array: return which.rounds.map(func(one: Array) -> Array: return one.map(func(entrant: Bracket.Entrant) -> String: return entrant.title()))
			_check("A cup of %d goes on after %d matches" % [size, i], again != null and names.call(again) == names.call(bracket) and again.level == 2.0)
			bracket.record((i + 1) % 2)
		bracket.save(file)
		_check("A finished cup is over", Bracket.open_cup(pets, file) == null)


func _test_ladder_is_remembered() -> void:
	var file := "user://test_tournament.cfg"
	var pets := _all_pets()
	var ladder := Ladder.new(_marmalade, pets, _pet("bandit"))
	ladder.file = file
	for i in 5:
		ladder.record(true)
	ladder.record(false)
	var again := Ladder.new(_marmalade, pets, _pet("bandit"))
	again.file = file
	again.load_progress()
	_check("The climb goes on where it stopped", again.step == 5 and again.losses == 1)
	_check("The same rivals wait", again.rivals.slice(0, 5) == ladder.rivals.slice(0, 5))
	_check("Bandit keeps the stolen special", again.rival().special_1 == ladder.rival().special_1)
	var other := Ladder.new(_biscuit, pets, _pet("bandit"))
	other.file = file
	other.load_progress()
	_check("Every pet has a climb of its own", other.step == 0)

	# A climb from when the tournament had eight fights.
	var old := ConfigFile.new()
	old.set_value("Echo", "rivals", ["Biscuit", "Monty", "Iggy", "Axel", "Velvet", "Pocket", "Boulder"])
	old.set_value("Echo", "step", 7)
	old.set_value("Echo", "collar", Ladder.Collar.GOLD)
	old.save(file)
	var moved := Ladder.new(_pet("echo"), pets, _pet("bandit"))
	moved.file = file
	moved.load_progress()
	_check("An old climb starts over but keeps its collar", moved.step == 0 and moved.fights() == 6 and moved.collar == Ladder.Collar.GOLD)
	DirAccess.remove_absolute(file)


func _test_grand_rumble() -> void:
	var file := "user://test_grand.cfg"
	DirAccess.remove_absolute(file)
	var hidden := ([_pet("bandit")] as Array[PetData]) + _legends()
	for pet in _all_pets() + hidden:
		var ladder := Ladder.new(pet, _all_pets(), _pet("bandit"), Ladder.Cup.GRAND, hidden)
		var met := {}
		for rival in ladder.rivals:
			met[rival.name] = true
		_check("%s meets 12 others in the Grand Rumble" % pet.name, ladder.rivals.size() == 12 and met.size() == 12 and pet.name not in met)
		var secrets := ladder.rivals.slice(0, 11).filter(func(other: PetData) -> bool: return other not in _all_pets())
		_check("%s meets nobody who is in hiding on the way" % pet.name, secrets.is_empty())
		_check("%s finds the best one last" % pet.name, ladder.rivals[-1].name == ("Bandit" if pet.name == "Midas" else "Midas"))
	var ladder := Ladder.new(_biscuit, _all_pets(), _pet("bandit"), Ladder.Cup.GRAND, hidden)
	ladder.file = file
	var last_level := -1.0
	var harder := true
	for i in 11:
		harder = harder and ladder.level() > last_level
		last_level = ladder.level()
		ladder.record(true)
	_check("Each fight of the Grand Rumble is harder", harder and ladder.is_final() and is_equal_approx(ladder.level(), 1.0))
	var again := Ladder.new(_biscuit, _all_pets(), _pet("bandit"), Ladder.Cup.GRAND, hidden)
	again.file = file
	again.load_progress()
	var names := func(pet: PetData) -> String: return pet.name
	_check("The Grand Rumble goes on where it stopped", again.step == 11 and again.rivals.map(names) == ladder.rivals.map(names))
	var files: Array[String] = ["user://nothing.cfg", file]
	_check("Midas hides until the very end", Ladder.wins_missing("Midas", files) == 1)
	again.record(true)
	_check("The champion is remembered", Ladder.champion(file) == "Biscuit")
	_check("Nobody has met Midas yet", not Ladder.has_been("met", "Midas", file))
	Ladder.remember("met", "Midas", file)
	_check("Midas joins once", Ladder.has_been("met", "Midas", file) and not Ladder.has_been("met", "Tiny", file) and not Ladder.has_been("revealed", "Midas", file))
	for pet in hidden:
		_check("%s has something to say when it joins" % pet.name, pet.join_lines.size() >= 4)
		_check("%s only hides if it is a legend" % pet.name, (pet.reveal_lines.size() >= 4) == (pet.name != "Bandit"))
	_check("Winning the Grand Rumble unlocks Midas", Ladder.wins_missing("Midas", files) == 0)
	_check("And nobody else", Ladder.wins_missing("Twinkle", files) == 1 and Ladder.wins_missing("Bandit", files) == 1)
	files = [file, "user://nothing.cfg"]
	_check("Backyard Cups don't unlock Midas", Ladder.wins_missing("Midas", files) == 1)
	DirAccess.remove_absolute(file)


## Each Backyard Cup ends with the next pet that is still in hiding.
func _test_challengers() -> void:
	var file := "user://test_challengers.cfg"
	DirAccess.remove_absolute(file)
	var hidden := ([_pet("bandit")] as Array[PetData]) + _legends()
	var climb := func(pet: PetData) -> Ladder:
		var ladder := Ladder.new(pet, _all_pets(), _pet("bandit"), Ladder.Cup.BACKYARD, hidden)
		ladder.file = file
		ladder.start_over()
		ladder.load_progress()
		return ladder
	var waiting: Ladder = climb.call(_marmalade)
	waiting.record(true)
	for id: String in ["Twinkle", "Cinder", "Tiny", "Bandit"]:
		var ladder: Ladder = climb.call(_biscuit)
		ladder.start_over()
		_check("%s waits at the end of the cup" % id, ladder.rivals.size() == 6 and ladder.rivals[5].name == id)
		_check("Bandit is fought in every cup", ladder.rivals.filter(func(pet: PetData) -> bool: return pet.name == "Bandit").size() == 1)
		for i in 6:
			ladder.record(true)
	var again: Ladder = climb.call(_marmalade)
	_check("A climb that was waiting keeps its place", again.step == 1 and again.rivals.size() == 6)
	DirAccess.remove_absolute(file)
	waiting = climb.call(_marmalade)
	waiting.record(true)
	var first: Ladder = climb.call(_biscuit)
	for i in 6:
		first.record(true)
	again = climb.call(_marmalade)
	_check("A waiting climb ends with whoever is still hidden", again.rivals[5].name == "Cinder" and again.rivals[4].name == "Bandit")
	DirAccess.remove_absolute(file)


func _test_out_of_breath() -> void:
	var fight := _fight(_biscuit, _marmalade, 60.0)
	var me := fight.pets[0]
	var starts: Array[int] = []
	var was_ready := true
	for i in 400:
		fight.step(_press("quick"), _press())
		if me.state == Fighter.State.WINDUP and was_ready:
			starts.append(i)
		was_ready = me.state != Fighter.State.WINDUP
		if starts.size() == 6:
			break
	var usual := starts[1] - starts[0]
	_check("Three Quicks follow each other at once", starts[2] - starts[1] == usual and starts[3] - starts[2] == usual)
	_check("The fourth leaves a pet out of breath", starts[4] - starts[3] == usual + Fighter.BREATH_FRAMES)
	_check("Then it starts over", starts[5] - starts[4] == usual)
	fight = _fight(_biscuit, _marmalade, 60.0)
	me = fight.pets[0]
	var longest := 0
	for i in 500:
		fight.step(_press("quick") if i % 70 == 0 else _press(), _press())
		if me.state == Fighter.State.RECOVER:
			longest = maxi(longest, me.frames)
	_check("Quicks with a pause in between are free", longest <= _biscuit.quick.recovery)


## Two devices, with messages that take their time, must see the same fight.
func _test_heavy_breath() -> void:
	var fight := _fight(_biscuit, _marmalade, 60.0)
	var me := fight.pets[0]
	var starts: Array[int] = []
	var was_ready := true
	for i in 600:
		fight.step(_press("heavy"), _press())
		if me.state == Fighter.State.WINDUP and was_ready:
			starts.append(i)
		was_ready = me.state != Fighter.State.WINDUP
		if starts.size() == 5:
			break
	var usual := starts[1] - starts[0]
	_check("Two Heavies follow each other at once", starts[2] - starts[1] == usual)
	_check("The third leaves a pet out of breath", starts[3] - starts[2] == usual + Fighter.BREATH_FRAMES)
	_check("Then Heavies start over", starts[4] - starts[3] == usual)
	fight = _fight(_biscuit, _marmalade, 60.0)
	me = fight.pets[0]
	var longest := 0
	for i in 600:
		fight.step(_press("heavy") if i % 90 == 0 else _press(), _press())
		if me.state == Fighter.State.RECOVER:
			longest = maxi(longest, me.frames)
	_check("Heavies with a pause in between are free", longest <= _biscuit.heavy.recovery)


## Thumbs rarely push up and to the side on the same frame.
func _test_diagonal_hops() -> void:
	# From and until when each is held, and how far that should go.
	var land := func(push: Vector2i, hop_at: int) -> float:
		var fight := _fight(_biscuit, _marmalade, 100.0)
		var me := fight.pets[0]
		var from := 0.0
		for i in 60:
			var is_pushing := i >= push.x and i < push.y
			if i == hop_at:
				from = me.x
			fight.step(_press("hop" if i == hop_at else "", 1.0 if is_pushing else 0.0), _press())
			if i > hop_at and me.state != Fighter.State.HOP:
				break
		return me.x - from
	var usual: float = land.call(Vector2i(0, 60), 0)
	for late in range(1, Fighter.LATE_AIM_FRAMES):
		_check("A push %d frames after the hop counts" % late, absf(land.call(Vector2i(late, 60), 0) - usual) < 2.0)
	_check("A flick is a whole hop", absf(land.call(Vector2i(0, 2), 0) - usual) < 1.0)
	_check("Letting go just before still counts", absf(land.call(Vector2i(6, 8), 10) - usual) < 1.0)
	_check("Letting go long before is a hop on the spot", absf(land.call(Vector2i(0, 5), 30)) < 1.0)
	_check("Without a push, it goes straight up", land.call(Vector2i(0, 0), 0) == 0.0)


func _test_safe_area() -> void:
	# An iPhone with a cutout on the left, one that is turned around, and one without.
	_check("Room for the cutout", absf(SafeArea.units(Vector2i(2622, 1206), Rect2i(186, 0, 2250, 1143), 1565.0) - 111.0) < 0.5)
	_check("The same when turned around", SafeArea.units(Vector2i(2000, 900), Rect2i(0, 0, 1900, 900), 1600.0) == 80.0)
	_check("No cutout, no room", SafeArea.units(Vector2i(1334, 750), Rect2i(0, 0, 1334, 750), 1280.0) == 0.0)
	var touch := TouchControls.new()
	touch.size = Vector2(1560, 720)
	for lefty: bool in [false, true]:
		TouchLayout.is_left_handed = lefty
		SafeArea.pretend = 0.0
		var usual := touch.spot("guard")
		SafeArea.pretend = 110.0
		_check("Buttons move in from the cutout", absf(touch.spot("guard").x - usual.x) == 90.0)
		touch.move_to("guard", Vector2(700, 400))
		_check("A dragged button stays where it is dropped", touch.spot("guard").is_equal_approx(Vector2(700, 400)))
		TouchLayout.reset()
	SafeArea.pretend = -1.0
	touch.free()


func _test_thumb_hops() -> void:
	var touch := TouchControls.new()
	touch.size = Vector2(1280, 720)
	var read := func() -> Vector2:
		var input := FightInput.new()
		touch.add_to(input)
		return Vector2(input.move, float(input.hop))
	var from := Vector2(200, 560)
	for degrees in [35, 45, 60]:
		touch._finger_down(0, from)
		touch._push_stick(from + Vector2.RIGHT.rotated(deg_to_rad(-degrees)) * 90.0)
		_check("Up and to the side at %d degrees hops that way" % degrees, read.call() == Vector2(1, 1))
		_check("Only once", read.call() == Vector2(1, 0))
		touch._finger_up(0)
	touch._finger_down(0, from)
	touch._push_stick(from + Vector2(300, 0))
	_check("Walking is no hop", read.call() == Vector2(1, 0))
	touch._push_stick(from + Vector2(290, -60))
	_check("A hop from far out needs no long way up", read.call() == Vector2(1, 1))
	touch._finger_up(0)
	touch._finger_down(0, from)
	touch._push_stick(from + Vector2(-70, -70))
	touch._finger_up(0)
	_check("A flick between two frames counts", read.call() == Vector2(-1, 1))
	touch._finger_down(0, from)
	touch._push_stick(from + Vector2(5, -90))
	_check("Straight up is straight up", read.call() == Vector2(0, 1))
	touch._push_stick(from + Vector2(80, -5))
	_check("Coming down is no hop", read.call() == Vector2(1, 0))
	touch.free()


func _test_lockstep() -> void:
	for pair: Array in [["biscuit", "midas"], ["echo", "monty"], ["twinkle", "peanut"], ["tiny", "bandit"]]:
		var fights: Array[Fight] = []
		var steps: Array[Lockstep] = []
		var players: Array[ComputerPlayer] = []
		var lines := [[], []] ## Messages under way to each side, with their arrival time.
		for side in 2:
			var fight := Fight.new(_pet(pair[0]), _pet(pair[1]))
			fight.has_surprises = true
			fight.surprise_seed = 77
			fight.start_round()
			fights.append(fight)
			steps.append(Lockstep.new(side, 5))
			players.append(ComputerPlayer.new(fight, side, 2.0, 11 + side))
		var random := RandomNumberGenerator.new()
		random.seed = 5
		var arrival := [0, 0]
		var send := func(side: int, now: int) -> void:
			for message in steps[side].outbox:
				arrival[side] = maxi(arrival[side], now + random.randi_range(1, 9))
				if now % 1000 < 910:
					lines[1 - side].append([arrival[side], message])
			steps[side].outbox.clear()
		for now in 60 * 60 * 4:
			# The connection breaks now and then, and whatever was under way is lost.
			if now % 1000 == 910:
				lines[0].clear()
				lines[1].clear()
			for side in 2:
				if now % 1000 == 0 and now > 0:
					steps[side].catch_up()
					send.call(side, now)
				while lines[side] and lines[side][0][0] <= now:
					steps[side].receive(lines[side].pop_front()[1])
					send.call(side, now)
				if fights[side].phase == Fight.Phase.MATCH_OVER or (side == 1 and now < 40):
					continue
				steps[side].hear(players[side].read())
				if not steps[side].is_ready():
					continue
				var inputs := steps[side].take()
				fights[side].step(inputs[0], inputs[1])
				steps[side].compare(fights[side])
				send.call(side, now)
		_check("%s and %s fight the same fight on two devices" % pair, fights[0].phase == Fight.Phase.MATCH_OVER
			and fights[0].digest() == fights[1].digest() and fights[0].wins == fights[1].wins
			and not steps[0].is_broken and not steps[1].is_broken)
	var input := FightInput.new()
	input.move = -1.0
	input.special = true
	input.guard = true
	var copy := FightInput.unpack(input.pack())
	_check("Buttons survive the trip", copy.move == -1.0 and copy.special and copy.guard and not copy.hop and not copy.big_move)
	var step := Lockstep.new(0, 3)
	step.receive(PackedByteArray([0, 1]))
	step.receive(PackedByteArray([9, 0, 0, 0, 0, 1, 2, 3, 4]))
	_check("Nonsense is ignored", not step.is_broken and step.is_ready())
	var fight := _fight(_biscuit, _marmalade, 5.0)
	step.frame = 60
	step.compare(fight)
	var lie := step.outbox[-1].duplicate()
	lie[5] = lie[5] ^ 1
	step.receive(lie)
	_check("Fights that drift apart are noticed", step.is_broken)


func _test_reborn() -> void:
	var midas := _pet("midas")
	var fight := _fight(_biscuit, midas, 5.0)
	var foe := fight.pets[1]
	foe.life = 1.0
	fight.connect_hit(fight.pets[0], foe, _biscuit.heavy)
	fight.step(_press(), _press())
	_check("Midas comes back from a knockout", fight.phase == Fight.Phase.FIGHTING and foe.life > midas.life * 0.25)
	var life := foe.life
	fight.connect_hit(fight.pets[0], foe, _biscuit.heavy)
	fight.freeze = 0
	fight.step(_press(), _press())
	_check("Nothing hurts Midas right after", foe.life == life)
	for i in 120:
		fight.step(_press(), _press())
	_check("The other pet is blown away", fight.pets[0].gap_to(foe) > 20.0)
	foe.start_round(120.0, -1)
	foe.life = 1.0
	fight.connect_hit(fight.pets[0], foe, _biscuit.heavy)
	fight.freeze = 0
	fight.step(_press(), _press())
	_check("It only works once a match", foe.life <= 0.0)


func _test_charms_take_turns() -> void:
	var charms := _pet("twinkle").toss
	var seen := {}
	for i in 6:
		seen[charms.picture(i)] = true
	_check("Twinkle throws three different charms", seen.size() == 3)
	_check("Other tosses always look the same", _biscuit.toss.picture(0) == _biscuit.toss.picture(5))


## Ends the round with the right pet knocked out.
func _knock_out(fight: Fight) -> void:
	fight.phase = Fight.Phase.FIGHTING
	fight.pets[1].life = 0.0
	fight.step(_press(), _press())


func _test_finishers() -> void:
	var fight := _fight(_biscuit, _marmalade, 5.0)
	_knock_out(fight)
	_check("The first round ends without a finisher", fight.phase == Fight.Phase.ROUND_OVER)
	fight = _fight(_biscuit, _marmalade, 5.0)
	fight.wins[0] = 1
	_knock_out(fight)
	_check("The deciding round leaves the loser dizzy", fight.phase == Fight.Phase.DIZZY and fight.pets[1].state == Fighter.State.DIZZY)
	for i in Fight.DIZZY_DEAF:
		fight.step(_press(), _press())
	fight.step(_press("quick"), _press())
	_check("An attack starts the finisher", fight.phase == Fight.Phase.FINISHER)
	for i in Fight.FINISHER_FRAMES + Fight.ROUND_OVER_FRAMES + 2:
		fight.step(_press(), _press())
	_check("Then the match is over", fight.phase == Fight.Phase.MATCH_OVER and fight.wins[0] == 2)
	fight = _fight(_biscuit, _marmalade, 5.0)
	fight.wins[0] = 1
	_knock_out(fight)
	for i in Fight.DIZZY_FRAMES + Fight.ROUND_OVER_FRAMES + 2:
		fight.step(_press(), _press())
	_check("Waiting too long still wins the match", fight.phase == Fight.Phase.MATCH_OVER and fight.wins[0] == 2)


func _test_practice_goes_on() -> void:
	var fight := _fight(_biscuit, _marmalade, 5.0)
	fight.is_practice = true
	var clock := fight.frames_left
	fight.pets[1].life = 0.0
	for i in 60:
		fight.step(_press(), _press())
	_check("Nobody loses in practice", fight.phase == Fight.Phase.FIGHTING and fight.pets[1].life > 0.0)
	_check("The clock stands still in practice", fight.frames_left == clock)


func _test_bandit_climbs() -> void:
	var bandit := _pet("bandit")
	var ladder := Ladder.new(bandit, _all_pets(), bandit)
	var met := ladder.rivals.map(func(pet: PetData) -> String: return pet.name)
	_check("Bandit's climb has six rivals", met.size() == 6 and "Bandit" not in met)
	_check("And ends with a twin", met[-1] == Ladder.TWIN)


func _legends() -> Array[PetData]:
	var pets: Array[PetData] = []
	for id in Ladder.LEGENDS:
		pets.append(_pet(id.to_lower()))
	return pets


func _visitors() -> Array[PetData]:
	var pets: Array[PetData] = []
	for id in Season.PETS:
		pets.append(_pet(id.to_lower().trim_prefix("saint ")))
	return pets


func _test_unlocking() -> void:
	var file := "user://test_unlock.cfg"
	DirAccess.remove_absolute(file)
	var ladder := Ladder.new(_biscuit, _all_pets(), _pet("bandit"))
	ladder.file = file
	var files: Array[String] = [file, "user://nothing.cfg"]
	for i in 5:
		ladder.record(true)
	_check("Nobody comes out during a climb", Ladder.wins(file) == 0 and Ladder.wins_missing("Bandit", files) == 1)
	ladder.record(true)
	_check("The first win unlocks Bandit and Twinkle", Ladder.wins_missing("Bandit", files) == 0 and Ladder.wins_missing("Twinkle", files) == 0)
	_check("Cinder and Tiny keep hiding", Ladder.wins_missing("Cinder", files) == 1 and Ladder.wins_missing("Tiny", files) == 2)
	ladder.start_over()
	ladder.save_progress()
	_check("A new climb keeps them unlocked", Ladder.wins(file) == 1)
	for i in 6:
		ladder.record(true)
	_check("The same pet can win again to unlock Cinder", Ladder.wins_missing("Cinder", files) == 0 and Ladder.wins_missing("Tiny", files) == 1)
	var other := Ladder.new(_marmalade, _all_pets(), _pet("bandit"))
	other.file = file
	for i in 6:
		other.record(true)
	_check("The third win unlocks Tiny", Ladder.wins_missing("Tiny", files) == 0)
	_check("A pet that was won stays away until its scene", not Ladder.has_joined("Twinkle", files))
	Ladder.remember("met", "Twinkle", file)
	_check("After the scene it has joined", Ladder.has_joined("Twinkle", files) and not Ladder.has_joined("Tiny", files))
	_check("Everyone else has always been there", Ladder.has_joined("Biscuit", files))
	_check("Everyone else is there from the start", Ladder.wins_missing("Biscuit", files) == 0)
	DirAccess.remove_absolute(file)

	# Saved by a version that didn't count wins yet.
	var old := ConfigFile.new()
	old.set_value("Biscuit", "collar", Ladder.Collar.SILVER)
	old.set_value("Monty", "collar", Ladder.Collar.GOLD)
	old.set_value("Echo", "collar", Ladder.Collar.NONE)
	old.save(file)
	_check("Old collars count as wins", Ladder.wins(file) == 2)
	other = Ladder.new(_marmalade, _all_pets(), _pet("bandit"))
	other.file = file
	for i in 6:
		other.record(true)
	_check("And the next win adds one", Ladder.wins(file) == 3)
	DirAccess.remove_absolute(file)


func _test_legends_climb() -> void:
	for pet in _legends():
		var ladder := Ladder.new(pet, _all_pets(), _pet("bandit"))
		var met := ladder.rivals.map(func(rival: PetData) -> String: return rival.name)
		_check("%s's climb has six rivals" % pet.name, met.size() == 6 and met[-1] == "Bandit")
		_check("%s meets no other legend" % pet.name, not met.any(func(id: String) -> bool: return id in Ladder.LEGENDS))


func _test_mirror_hide() -> void:
	var fight := _fight(_biscuit, _pet("twinkle"), 60.0)
	fight.step(_press("toss"), _press())
	var life := fight.pets[0].life
	for i in 160:
		fight.step(_press(), _press("guard"))
	_check("A guarding Twinkle is not hurt by a toss", fight.pets[1].life == fight.pets[1].pet.life)
	_check("The toss flies back", fight.pets[0].life < life)
	fight = _fight(_biscuit, _pet("twinkle"), 60.0)
	fight.step(_press("toss"), _press())
	for i in 160:
		fight.step(_press(), _press())
	_check("Without Guard it hurts", fight.pets[1].life < fight.pets[1].pet.life)


func _test_hot_head() -> void:
	var cinder := _pet("cinder")
	var hurt: Array[float] = []
	for share: float in [1.0, 0.3]:
		var fight := _fight(cinder, _biscuit, 5.0)
		fight.pets[0].life = cinder.life * share
		fight.step(_press("quick"), _press())
		for i in 30:
			fight.step(_press(), _press())
		hurt.append(_biscuit.life - fight.pets[1].life)
	_check("Cinder hits a quarter harder when nearly beaten", hurt[0] > 0.0 and is_equal_approx(hurt[1], hurt[0] * 1.25))


func _test_big_bones() -> void:
	for id: String in ["tiny", "marmalade"]:
		var fight := _fight(_biscuit, _pet(id), 40.0)
		fight.step(_press("toss"), _press())
		var was_stunned := false
		for i in 120:
			fight.step(_press(), _press())
			was_stunned = was_stunned or fight.pets[1].state == Fighter.State.STUNNED
		_check("A toss hurts %s" % id, fight.pets[1].life < fight.pets[1].pet.life)
		_check("A toss %s %s" % ["stuns" if id != "tiny" else "doesn't stun", id], was_stunned == (id != "tiny"))


func _test_bracket() -> void:
	for size: int in [4, 8]:
		var entrants: Array[Bracket.Entrant] = []
		for pet in _all_pets().slice(0, size):
			entrants.append(Bracket.Entrant.new(pet, "Player 1" if entrants.is_empty() else ""))
		var bracket := Bracket.new(entrants)
		var matches := 0
		while not bracket.champion():
			_check("Two pets meet in match %d of %d" % [matches + 1, size], bracket.next_pair().size() == 2)
			_check("Those still in are not out", not bracket.beaten().any(func(out: Bracket.Entrant) -> bool: return out in bracket.next_pair()))
			bracket.record(matches % 2)
			matches += 1
		_check("A cup of %d takes %d matches" % [size, size - 1], matches == size - 1)
		_check("All but one are out", bracket.beaten().size() == size - 1 and bracket.champion() not in bracket.beaten())
	var pair: Array[Bracket.Entrant] = []
	for pet in _all_pets().slice(0, 4):
		pair.append(Bracket.Entrant.new(pet))
	var played := Bracket.new(pair)
	for i in 3:
		played.settle_next(i + 1)
	_check("The computer can play a whole cup", played.champion() != null)


func _test_finishers_vary() -> void:
	var buttons := { "quick": 0, "heavy": 1, "special": 2, "toss": 2, "big_move": 2 }
	for button: String in buttons:
		var fight := _fight(_biscuit, _marmalade, 5.0)
		fight.wins[0] = 1
		_knock_out(fight)
		fight.step(_press(button), _press())
		_check("Hammering on after the knockout doesn't choose", fight.phase == Fight.Phase.DIZZY)
		for i in Fight.DIZZY_DEAF:
			fight.step(_press(), _press())
		fight.step(_press(button), _press())
		_check("%s does finisher %d" % [button, buttons[button] + 1], fight.phase == Fight.Phase.FINISHER and fight.finisher == buttons[button])
	for pet in _all_pets() + _legends() + _visitors() + _undead():
		_check("%s has one for each button" % pet.name, pet.finishers.size() == Fight.FINISHER_BUTTONS.size())
	var seen := {}
	for i in 30:
		var fight := _fight(_biscuit, _marmalade, 5.0)
		var computer := ComputerPlayer.new(fight, 0, 1.0, i + 1)
		fight.wins[0] = 1
		_knock_out(fight)
		while fight.phase == Fight.Phase.DIZZY:
			fight.step(computer.read(), _press())
		seen[fight.finisher] = true
	_check("The computer does all three", seen.size() == 3)


func _test_scenes() -> void:
	_check("A long text comes in pages of two sentences", Scenes.pages("One. Two! Three? Four... Five.") == ["One. Two!", "Three? Four...", "Five."])
	for pet in _all_pets() + _legends() + _visitors() + _undead():
		_check("No word of the ending is lost", " ".join(Scenes.pages(pet.ending)) == pet.ending)
		_check("Only hidden pets have a first meeting", (Scenes.Part.REVEAL in Scenes.parts_of(pet)) == (pet.name in Ladder.LEGENDS))


func _test_every_pet_has_words() -> void:
	var pets := _all_pets()
	pets.append(_pet("bandit"))
	pets.append_array(_legends() + _visitors() + _undead())
	var acts := {}
	var dances := {}
	var shows := FileAccess.get_file_as_string("res://fight/visitor_show.gd") + FileAccess.get_file_as_string("res://fight/undead_show.gd")
	for pet in pets:
		_check("%s has something to say" % pet.name, pet.nickname and pet.intro_lines.size() >= 3 and pet.rival_line and pet.win_line and pet.ending
			and pet.story_start.size() >= 2 and pet.story_middle.size() >= 2)
		_check("%s has three finishers" % pet.name, pet.finishers.size() == 3)
		var kinds := {}
		for move in pet.finishers:
			kinds[move.act if move.kind == FinisherData.Kind.OWN else move.kind] = true
			if move.kind == FinisherData.Kind.OWN:
				# A show runs in a scene, which this test can't open. The names are enough.
				_check("%s can be played" % move.title, shows.contains("func %s(ground: Vector2, fall: float)" % move.act))
				_check("Nobody else does %s" % move.title, move.act not in acts)
				acts[move.act] = true
			_check("%s has what it takes" % move.title, move.title and (move.prop or move.kind in [
				FinisherData.Kind.OWN, FinisherData.Kind.LAUNCH, FinisherData.Kind.FETCH, FinisherData.Kind.COOK, FinisherData.Kind.YOYO]))
		_check("%s never does the same thing twice" % pet.name, kinds.size() == 3)
	for pet in _visitors() + _undead():
		_check("%s has a dance of its own" % pet.name, pet.dance != PetData.Dance.HOP and pet.dance not in dances)
		dances[pet.dance] = true
		for move in pet.finishers:
			_check("%s has finishers nobody else has" % pet.name, move.kind == FinisherData.Kind.OWN)


func _test_homes() -> void:
	var pets := _all_pets()
	pets.append(_pet("bandit"))
	pets.append_array(_legends() + _visitors() + _undead())
	for i in pets.size():
		var place := Location.home(pets[i])
		_check("%s has a home of its own" % pets[i].name, Location.FILES[place] == pets[i].name.to_lower().trim_prefix("saint ").trim_prefix("count "))
		var ladder := Ladder.new(pets[i], _all_pets(), _pet("bandit"))
		var seen := {}
		for rival in ladder.rivals:
			seen[Location.home(rival)] = true
		_check("%s climbs through six different places" % pets[i].name, seen.size() == ladder.fights())
	for list: Array in [Location.NAMES, Location.FILES, Location.MUSIC, Location.LEDGES]:
		_check("Every place is complete", list.size() == Location.NIGHT + 1)
	for place in Location.NAMES.size():
		_check("%s has pictures" % Location.NAMES[place], Location.texture(place).get_width() == 2800 and Location.thumbnail(place) != null)
		_check("%s seats everybody" % Location.NAMES[place], Location.seats(place, 7).size() == 7)


## Nobody is left out: each pet blinks, carries itself in its own way and has
## cries for every occasion.
func _test_every_pet_moves() -> void:
	for id in DirAccess.get_directories_at("res://pets"):
		var pet: PetData = load("res://pets/%s/%s.tres" % [id, id])
		var rig: PetRig = pet.rig.instantiate()
		_check("%s can blink" % pet.name, rig.head_blink != null)
		_check("%s has a manner" % pet.name, rig is SnakeRig or rig.manner != Manner.Kind.PLAIN)
		_check("%s has three cries of each kind" % pet.name, pet.more_attack_sounds.size() == 2 and pet.more_hurt_sounds.size() == 2)
		rig.free()


func _test_twists() -> void:
	var quick := _biscuit.quick
	for kind: Twist.Kind in Twist.Kind.values():
		var fight := Fight.new(_biscuit, _marmalade)
		fight.twist = kind
		fight.start_round()
		var target := fight.pets[1]
		target.take_hit(fight.pets[0], quick, 1)
		var hurt := target.pet.life - target.life
		var normal := quick.damage * target.pet.damage_taken
		var expected := { Twist.Kind.GIANTS: 0.6, Twist.Kind.GLASS: 2.4 }
		_check("%s changes damage as promised" % Twist.TITLES[kind], is_equal_approx(hurt, normal * expected.get(kind, 1.0)))
		var left := ComputerPlayer.new(fight, 0, 1.0, 3)
		var right := ComputerPlayer.new(fight, 1, 1.0, 4)
		for i in 60 * 60 * 5:
			if fight.phase != Fight.Phase.MATCH_OVER:
				fight.step(left.read(), right.read())
		_check("%s lets a match end" % Twist.TITLES[kind], fight.phase == Fight.Phase.MATCH_OVER)
	for list: Array in [Twist.TITLES, Twist.NOTES]:
		_check("Every twist has words", list.size() == Twist.Kind.size())


func _test_surprises() -> void:
	var idle := FightInput.new()
	var guard := FightInput.new()
	guard.guard = true
	var drop := func(fight: Fight, kind: Surprise.Kind, x: float) -> void:
		fight.has_surprises = true
		fight.surprise = Surprise.new()
		fight.surprise.kind = kind
		fight.surprise.x = x
	var fight := _fight(_biscuit, _marmalade, 60.0)
	fight.pets[0].life = 3.0
	drop.call(fight, Surprise.Kind.DROP, fight.pets[0].x)
	for i in Surprise.DROP_WARNING:
		fight.step(idle, idle)
	_check("Nothing falls without a warning", fight.pets[0].life == 3.0)
	for i in Surprise.DROP_FALL + 5:
		fight.step(idle, idle)
	_check("A falling thing hurts but never knocks out", fight.pets[0].life == 1.0 and fight.pets[1].life == _marmalade.life)
	_check("It stuns whoever it hits", fight.pets[0].state == Fighter.State.STUNNED)

	fight = _fight(_biscuit, _marmalade, 60.0)
	fight.pets[0].life = 50.0
	drop.call(fight, Surprise.Kind.TREAT, fight.pets[0].x)
	for i in Surprise.TREAT_FALL + 5:
		fight.step(idle, idle)
	_check("A treat heals", fight.pets[0].life == 50.0 + Surprise.TREAT_HEAL and fight.surprise == null)

	fight = _fight(_biscuit, _marmalade, 40.0)
	drop.call(fight, Surprise.Kind.GUST, 0.0)
	var before := [fight.pets[0].x, fight.pets[1].x]
	for i in Surprise.GUST_WARNING + 40:
		fight.step(idle, guard)
	_check("Wind pushes, and guarding holds on", fight.pets[0].x > before[0] + 5.0 and absf(fight.pets[1].x - before[1]) < 0.5)


## Presses the buttons of one combo, one after the other.
func _try_combo(pet: PetData, which: int, gap: float, in_air: int) -> bool:
	var fight := _fight(pet, _marmalade if pet != _marmalade else _biscuit, gap)
	fight.is_practice = true
	var me := fight.pets[0]
	var foe := fight.pets[1]
	me.meter = Fighter.FULL_METER
	foe.last_special = foe.pet.special_1
	var combo := Combos.new(pet, which)
	var clock := [0]
	fight.happened.connect(func(what: String, who: Fighter, move: MoveData) -> void:
		if who == foe and move and what in ["hit", "tail_dropped", "guard_broken"]:
			combo.hit(move, me.state == Fighter.State.HOP, clock[0]))
	var pressed := 0
	var up := -1
	while clock[0] < 420 and not combo.is_done():
		clock[0] += 1
		var input := FightInput.new()
		var step: String = combo.steps[pressed] if pressed < combo.steps.size() else ""
		if me.gap_to(foe) > 1.5 and (pressed > 0 or step != "toss"):
			input.move = me.facing
		if step == "special":
			input.move = 0.0 if Combos.special_of(pet) == pet.special_1 else float(me.facing)
		if step == "hop_quick":
			input.move = me.facing
			if up < 0 and me.can_act():
				input.hop = true
				up = 0
			elif up >= 0:
				up += 1
				if up == in_air:
					input.quick = true
					pressed += 1
		elif step and me.can_act() and combo.done >= pressed:
			input.set(step, true)
			pressed += 1
		fight.step(input, FightInput.new())
	return combo.is_done()


func _test_combos() -> void:
	var pets := _all_pets()
	pets.append(_pet("bandit"))
	pets.append_array(_legends() + _visitors() + _undead())
	for pet in pets:
		for which in Combos.LIST.size():
			var works := false
			for gap: float in [3.0, 14.0, 30.0]:
				for in_air: int in [6, 12, 18, 24]:
					works = works or _try_combo(pet, which, gap, in_air)
			_check("%s can do combo %d" % [pet.name, which + 1], works)
	var combo := Combos.new(_biscuit, 1)
	combo.hit(_biscuit.quick, false, 10)
	combo.hit(_biscuit.quick, false, 40)
	_check("Two hits in time count", combo.done == 2 and not combo.is_late(90))
	combo.hit(_biscuit.heavy, false, 40 + Combos.WINDOW + 1)
	_check("A late hit doesn't", combo.done == 0)


func _test_rush() -> void:
	var bosses := _legends()
	bosses.insert(0, _pet("bandit"))
	for pet in _all_pets() + bosses:
		for unlocked in bosses.size() + 1:
			var open := bosses.slice(0, unlocked)
			var rush := Rush.new(pet, _all_pets(), open)
			var names := rush.rivals.map(func(other: PetData) -> String: return other.name)
			var strangers := bosses.slice(unlocked).filter(func(other: PetData) -> bool: return other.name in names)
			var unique := {}
			for id: String in names:
				unique[id] = true
			if unique.size() != Rush.FIGHTS or pet.name in names or strangers:
				_check("%s gets a fair Boss Rush with %d bosses" % [pet.name, unlocked], false)
	_checks += 1
	var fight := Fight.new(_biscuit, _marmalade)
	fight.rounds_to_win = 1
	fight.start_round()
	_knock_out(fight)
	for i in 60 * 20:
		fight.step(FightInput.new(), FightInput.new())
	_check("One round is enough in a Boss Rush", fight.phase == Fight.Phase.MATCH_OVER and fight.round_number == 1)


func _test_daily() -> void:
	var pets := _all_pets()
	var twists := {}
	var before := Twist.Kind.NONE
	for day in range(20000, 20100):
		var daily := Daily.new(pets, day)
		var again := Daily.new(pets, day)
		if daily.pet == daily.rival or daily.twist == before or daily.twist == Twist.Kind.NONE or daily.pet != again.pet or daily.rival != again.rival or daily.level != again.level:
			_check("Day %d has a proper challenge" % day, false)
		before = daily.twist
		twists[daily.twist] = true
	_check("Every twist comes round", twists.size() == Twist.Kind.size() - 1)
	var usual_day := Season.pretend
	for month: int in [1, 6, 12]:
		Season.pretend = { "year": 2026, "month": month, "day": 28 }
		var now := Daily.for_today(pets, _visitors())
		_check("There is a daily challenge in month %d, with visitors only in December" % month, now != null and now.pet != null and Season.is_visitor(now.rival.name) == (month == 12))
	Season.pretend = usual_day
	DirAccess.remove_absolute(Daily.FILE)
	Daily.win(100)
	Daily.win(100)
	_check("One win a day counts", Daily.streak(100) == 1 and Daily.wins() == 1 and Daily.is_done(100))
	Daily.win(101)
	_check("The next day makes two in a row", Daily.streak(101) == 2 and Daily.streak(102) == 2)
	_check("A missed day ends the streak", Daily.streak(103) == 0)
	Daily.win(103)
	_check("It starts again at one", Daily.streak(103) == 1 and Daily.wins() == 3)
	DirAccess.remove_absolute(Daily.FILE)


func _test_wardrobe() -> void:
	DirAccess.remove_absolute(Wardrobe.FILE)
	var pets := _all_pets()
	pets.append(_pet("bandit"))
	pets.append_array(_legends() + _visitors() + _undead())
	for pet in pets:
		_check("%s knows where a hat goes" % pet.name, pet.name in Wardrobe.FITS)
		var rig := pet.rig.instantiate()
		_check("%s knows where a collar goes" % pet.name, Wardrobe.NECKS.get(pet.name) == -(rig.get_node("Parts/Head") as Sprite2D).offset)
		rig.free()
	for suit in range(1, Wardrobe.SUITS.size()):
		_check("%s has a picture" % Wardrobe.SUITS[suit][0], load("res://art/suits/%s.png" % Wardrobe.SUITS[suit][1]) != null)
	for item in range(1, Wardrobe.ITEMS.size()):
		_check("%s has a picture" % Wardrobe.ITEMS[item][0], load("res://art/wear/%s.png" % Wardrobe.ITEMS[item][1]) != null)
	Ladder.forget_everything()
	_check("Nothing is open at first", Wardrobe.open_names("Biscuit").is_empty())
	for i in 3:
		Wardrobe.count_win("Biscuit")
	_check("Three wins open a color and a cap", Wardrobe.open_names("Biscuit") == (["Berry for Biscuit", "Cap", "Achievement: First win"] as Array[String]))
	_check("Colors belong to one pet, hats to everybody", Wardrobe.open_names("Echo") == (["Cap", "Achievement: First win"] as Array[String]))
	_check("No collar without a cup", PetCollar.best("Biscuit", Ladder.Cup.GRAND) == 0)
	var saved := ConfigFile.new()
	saved.set_value("Biscuit", "collar", Ladder.Collar.SILVER)
	saved.save(Ladder.FILES[Ladder.Cup.GRAND])
	var silver := PetCollar.best("Biscuit", Ladder.Cup.GRAND)
	_check("A cup opens a collar, for the pet that won it", silver == 3 and "Rumble collar in silver" in Wardrobe.open_names("Biscuit") and PetCollar.best("Echo", Ladder.Cup.GRAND) == 0)
	var decked := Vector2i(1, Wardrobe.neat(2, silver))
	_check("A hat and a collar fit in one number", Wardrobe.item_of(decked) == 2 and Wardrobe.collar_of(decked) == 3 and Wardrobe.checked(decked) == decked)
	_check("A new hat leaves the collar on", Wardrobe.with_item(decked, 0) == Vector2i(1, 300) and Wardrobe.with_collar(decked, 0) == Vector2i(1, 2))
	_check("Unknown collars are left out", Wardrobe.checked(Vector2i(0, PetCollar.COUNT * 100)) == Vector2i.ZERO)
	Wardrobe.wear("Biscuit", decked)
	_check("A collar is remembered", Wardrobe.look_of("Biscuit") == decked)
	saved.set_value("Biscuit", "collar", Ladder.Collar.GOLD)
	saved.save(Ladder.FILES[Ladder.Cup.GRAND])
	_check("Silver turns into gold", Wardrobe.look_of("Biscuit") == Vector2i(1, 402) and "Rumble collar in gold" in Wardrobe.open_names("Biscuit"))
	DirAccess.remove_absolute(Ladder.FILES[Ladder.Cup.GRAND])
	_check("A lost collar comes off", Wardrobe.look_of("Biscuit") == Vector2i(1, 2))
	Wardrobe.wear("Biscuit", Vector2i(1, 1))
	_check("A look is remembered", Wardrobe.look_of("Biscuit") == Vector2i(1, 1) and Wardrobe.look_of("Echo") == Vector2i.ZERO)
	_check("Unknown looks are left out", Wardrobe.checked(Vector2i(99, -4)) == Vector2i.ZERO and Wardrobe.checked("hat") == Vector2i.ZERO)
	DirAccess.remove_absolute(Wardrobe.FILE)


## Both sides play at `level`, unless the left one has a level of its own.
func _play(level: ComputerPlayer.Level, seed_value: int, left_level := -1, left_pet := _biscuit) -> Dictionary:
	var fight := Fight.new(left_pet, _marmalade)
	var left := ComputerPlayer.new(fight, 0, level if left_level < 0 else left_level, seed_value)
	var right := ComputerPlayer.new(fight, 1, level, seed_value + 100000)
	fight.start_round()
	var frames := 0
	while fight.phase != Fight.Phase.MATCH_OVER and frames < 60000:
		fight.step(left.read(), right.read())
		frames += 1
	return { "winner": fight.wins.find(2), "rounds": fight.round_number, "frames": frames }


func _on(month: int, day: int, year := 2026) -> void:
	Season.pretend = { "year": year, "month": month, "day": day }


func _test_badges() -> void:
	Ladder.forget_everything()
	_check("No achievements to begin with", Badges.earned() == 0)
	Wardrobe.count_win("Biscuit")
	_check("One win is the first achievement", Badges.earned() == 1 and "Achievement: First win" in Wardrobe.open_names("Biscuit"))
	_check("A hat takes three of them", not Wardrobe.is_item_open(_item("headphones")))
	var fight := Fight.new(_biscuit, _marmalade)
	fight.wins = [2, 0]
	fight.flawless = [1, 0]
	fight.finished_by = 0
	Badges.fought(fight, 0)
	_check("A clean win counts twice more", Badges.earned() == 3 and Wardrobe.is_item_open(_item("headphones")))
	fight.wins = [0, 2]
	fight.has_guarded = [false, false]
	var before := Badges.earned()
	Badges.fought(fight, 0, true)
	_check("A lost fight wins nothing online", Badges.earned() == before)
	Ladder.forget_everything()
	_check("Throwing everything away takes them too", Badges.earned() == 0)


func _tag_fight() -> Fight:
	var fight := Fight.new(_biscuit, _marmalade)
	fight.add_partners(_pet("boulder"), _pet("nibbles"))
	fight.start_round()
	_run(fight, Fight.INTRO_FRAMES)
	return fight


func _test_tag_team() -> void:
	var fight := _tag_fight()
	var first := fight.pets[0]
	var partner := fight.bench[0]
	_check("A tag team match is one long round", fight.rounds_to_win == 1 and fight.seconds_left() >= Fight.TAG_SECONDS - 1)
	first.life -= 20.0
	fight.step(_press("swap"), FightInput.new())
	_check("Swap brings the partner in", fight.pets[0] == partner and fight.bench[0] == first and partner.x == first.x)
	fight.step(_press("swap"), FightInput.new())
	_check("Not straight back again", fight.pets[0] == partner)
	var hurt := first.life
	_run(fight, Fight.SWAP_REST + 30)
	_check("A waiting partner catches its breath", first.life > hurt and first.life <= first.pet.life)
	fight.step(_press("swap"), FightInput.new())
	_check("And comes back", fight.pets[0] == first)
	first.life = 0.0
	_run(fight, 5)
	_check("One pet down doesn't end it", fight.phase == Fight.Phase.FIGHTING)
	_run(fight, Fight.DOWN_FRAMES + 5)
	_check("The partner takes over", fight.pets[0] == partner and not partner.is_out())
	partner.life = 0.0
	_run(fight, 3)
	_check("Both down is the end", fight.phase == Fight.Phase.DIZZY and fight.last_winner == 1)
	_run(fight, Fight.DIZZY_FRAMES + 5)
	_check("And wins the match", fight.wins == ([0, 1] as Array[int]))

	fight = _tag_fight()
	fight.pets[0].life -= 5.0
	fight.bench[1].life -= 30.0
	fight.frames_left = 2
	_run(fight, 5)
	_check("On time, both pets count", fight.last_winner == 0)

	# Two teams of computers play a match through, swapping as they like.
	fight = Fight.new(_biscuit, _marmalade)
	fight.add_partners(_pet("boulder"), _pet("nibbles"))
	var players: Array[ComputerPlayer] = []
	for side in 2:
		players.append(ComputerPlayer.new(fight, side, 2.0, 11 + side))
	var swaps := [0]
	fight.swapped.connect(func(_side: int) -> void: swaps[0] += 1)
	fight.start_round()
	for frame in 40000:
		if fight.phase == Fight.Phase.MATCH_OVER:
			break
		fight.step(players[0].read(), players[1].read())
	_check("Computers finish a tag team match and swap along the way", fight.phase == Fight.Phase.MATCH_OVER and swaps[0] > 0)

	var pets: Array[PetData] = [_biscuit, _marmalade, _pet("boulder"), _pet("nibbles")]
	var teams: Array[Bracket.Entrant] = [
		Bracket.Entrant.new(pets[0], "Player 1").join(pets[2], ""),
		Bracket.Entrant.new(pets[1], "").join(pets[3], ""),
	]
	var cup := Bracket.new(teams)
	var file := "user://test_tag_cup.cfg"
	cup.save(file)
	var again := Bracket.open_cup(pets, file)
	_check("A cup of teams is remembered", again != null and again.next_pair()[0].title() == "Biscuit & %s (Player 1)" % pets[2].name)
	cup.settle_next(5)
	_check("Two teams play one match for it", cup.champion() != null)
	DirAccess.remove_absolute(file)


func _item(file: String) -> int:
	return range(Wardrobe.ITEMS.size()).filter(func(i: int) -> bool: return Wardrobe.ITEMS[i][1] == file)[0]


func _test_season() -> void:
	for when: Array in [[11, 30, Season.Look.NONE], [12, 1, Season.Look.CHRISTMAS], [12, 25, Season.Look.CHRISTMAS], [12, 26, Season.Look.NEW_YEAR], [12, 31, Season.Look.NEW_YEAR]]:
		_on(when[0], when[1])
		_check("The look is right on %d/%d" % [when[0], when[1]], Season.look() == when[2] and Season.is_on() == (when[2] != Season.Look.NONE))
	_on(1, 6, 2027)
	_check("January belongs to the season before", Season.look() == Season.Look.NEW_YEAR and Season.year() == 2026)
	_on(1, 7, 2027)
	_check("On January 7 it's over", not Season.is_on())
	DirAccess.remove_absolute(Season.FILE)
	Season.played()
	_check("Out of season, nothing counts", Season.count("fights", 2026) == 0 and Season.count("fights", 2027) == 0)
	_on(12, 24)
	Season.played()
	_on(12, 27)
	Season.played()
	_check("Fights count, and parties after Christmas", Season.count("fights") == 2 and Season.count("parties") == 1)
	_on(12, 24, 2027)
	_check("A new season starts from nothing", Season.count("fights") == 0 and Season.count("fights", 2026) == 2)

	Ladder.remember("met", "Crumbs")
	_check("A visitor stays for the season", Ladder.has_joined("Crumbs") and not Ladder.has_joined("Fizz"))
	_check("And its home is open", Location.NIP in PlaceSelect.open_places())
	_on(1, 7, 2028)
	_check("Then it goes home", not Ladder.has_joined("Crumbs") and Location.NIP not in PlaceSelect.open_places())
	DirAccess.remove_absolute(Ladder.FILES[Ladder.Cup.BACKYARD])
	DirAccess.remove_absolute(Season.FILE)
	_on(6, 15)


func _test_holiday_cup() -> void:
	var file := "user://test_holiday.cfg"
	DirAccess.remove_absolute(file)
	var hidden := ([_pet("bandit")] as Array[PetData]) + _legends() + _visitors()
	var names := func(pet: PetData) -> String: return pet.name
	for pet in _all_pets() + hidden:
		for day: int in [24, 26]:
			_on(12, day)
			var ladder := Ladder.new(pet, _all_pets(), _pet("bandit"), Ladder.Cup.HOLIDAY, hidden)
			var met := ladder.rivals.map(names)
			var last := "Saint Nip" if day == 24 else "Fizz"
			var expected: Array = Season.order().filter(func(id: String) -> bool: return id != pet.name)
			if Season.is_visitor(pet.name):
				expected.insert(3, "Bandit")
			_check("%s fights every visitor" % pet.name, met == expected and met.size() == 5 and (met[-1] == last or pet.name == last))
	_on(12, 24)
	var ladder := Ladder.new(_biscuit, _all_pets(), _pet("bandit"), Ladder.Cup.HOLIDAY, hidden)
	ladder.file = file
	for i in 3:
		ladder.record(true)
	_check("Beaten visitors are remembered", Ladder.has_been("beaten", "Crumbs") and Ladder.has_been("beaten", "Flurry") and not Ladder.has_been("beaten", "Saint Nip"))
	var again := Ladder.new(_biscuit, _all_pets(), _pet("bandit"), Ladder.Cup.HOLIDAY, hidden)
	again.file = file
	again.load_progress()
	_check("The holiday climb goes on", again.step == 3 and again.rivals.map(names) == ladder.rivals.map(names))
	again.record(true)
	again.record(true)
	_check("Five wins make a champion", again.is_finished() and Season.count("cups") == 1 and Season.count("climbs") == 5 and Ladder.wins(file) == 1)
	_on(12, 24, 2027)
	again = Ladder.new(_biscuit, _all_pets(), _pet("bandit"), Ladder.Cup.HOLIDAY, hidden)
	again.file = file
	again.load_progress()
	_check("Next year there is a new climb, and the collar stays", again.step == 0 and again.collar == Ladder.Collar.GOLD)
	_check("The holiday cup unlocks nobody else", Ladder.wins_missing("Bandit") == 1)
	for old: String in [file, Season.FILE, Ladder.FILES[Ladder.Cup.BACKYARD]]:
		DirAccess.remove_absolute(old)
	_on(6, 15)


func _test_visitors_fight() -> void:
	# Sniffles blows tosses out of the air.
	var fight := _fight(_pet("sniffles"), _biscuit, 60.0)
	fight.throw(fight.pets[1], _biscuit.toss)
	for i in 8:
		fight.step(_press(), _press())
	fight.tosses[0].x = fight.pets[0].x + 40.0
	fight.clear_air(fight.pets[0], Fighter.SNEEZE_REACH)
	_check("A big sneeze clears the air", fight.tosses.is_empty())
	fight.throw(fight.pets[0], _biscuit.toss)
	fight.clear_air(fight.pets[0], Fighter.SNEEZE_REACH)
	_check("But not of its own things", fight.tosses.size() == 1)

	# Flurry's Heavy leaves ice.
	fight = _fight(_pet("flurry"), _biscuit, 60.0)
	fight.step(_press("heavy"), _press())
	_run(fight, 40)
	_check("A Heavy leaves black ice", fight.traps.size() == 1)
	fight.pets[1].x = fight.traps[0].x
	fight.pets[0].x = 20.0
	var life := fight.pets[1].life
	_run(fight, 3)
	_check("Rivals slip on it", fight.pets[1].life < life and fight.traps.is_empty())

	var crumbs := _pet("crumbs")
	fight = _fight(crumbs, _biscuit, 5.0)
	fight.pets[0].life = 50.0
	fight.pets[1].take_hit(fight.pets[0], crumbs.quick, 1)
	_check("A Quick is no snack", fight.pets[0].life == 50.0)
	fight.pets[1].take_hit(fight.pets[0], crumbs.special_2, 1)
	_check("A special is", is_equal_approx(fight.pets[0].life, 50.0 + crumbs.special_2.damage * _biscuit.damage_taken * Fighter.SWEET_SHARE))

	var nip := _pet("nip")
	var hurt: Array[float] = []
	fight = _fight(nip, _biscuit, 5.0)
	for i in 3:
		fight.pets[1].start_round(100.0, -1)
		fight.pets[0].state = Fighter.State.READY
		fight.pets[0].recharge = { nip.special_1: 0, nip.special_2: 0 }
		fight.step(_press("special"), _press())
		life = fight.pets[1].life
		fight.pets[1].take_hit(fight.pets[0], nip.special_1, 1)
		hurt.append(life - fight.pets[1].life)
	_check("Every third special hits half as hard again", is_equal_approx(hurt[0], hurt[1]) and is_equal_approx(hurt[2], hurt[0] * Fighter.NAUGHTY_BONUS))

	var fizz := _pet("fizz")
	fight = _fight(fizz, _biscuit, 100.0)
	_run(fight, Fighter.FUSE_FRAMES + 1)
	_check("Fizz counts down", fight.pets[0].is_lit())
	fight.pets[1].take_hit(fight.pets[0], fizz.quick, 1)
	_check("Then a hit goes boom", is_equal_approx(_biscuit.life - fight.pets[1].life, fizz.quick.damage * _biscuit.damage_taken * Fighter.FUSE_BONUS) and not fight.pets[0].is_lit())


func _undead() -> Array[PetData]:
	var pets: Array[PetData] = []
	for id in Crypt.PETS:
		pets.append(_pet(id.to_lower().trim_prefix("count ")))
	return pets


func _test_undead_fight() -> void:
	# Rattles falls apart, and nothing can hit the pieces.
	var fight := _fight(_pet("rattles"), _biscuit, 5.0)
	var pet := fight.pets[0]
	var foe := fight.pets[1]
	_check("A Quick doesn't knock Rattles to pieces", pet.take_hit(foe, _biscuit.quick, -1) == "hit")
	_check("A Heavy does", pet.take_hit(foe, _biscuit.heavy, -1) == "scattered" and pet.pieces_frames > 0)
	var life := pet.life
	_check("Nothing hits the pieces", pet.take_hit(foe, _biscuit.big_move, -1) == "" and pet.life == life)
	_run(fight, Fighter.PIECES_FRAMES + 5)
	_check("Then they find each other", pet.can_act() and pet.pieces_frames == 0)
	_check("It takes a while before it works again", pet.take_hit(foe, _biscuit.heavy, -1) == "hit")

	# Nine dashes through whoever stands there, and through what they throw.
	fight = _fight(_pet("nine"), _biscuit, 4.0)
	pet = fight.pets[0]
	foe = fight.pets[1]
	pet.state = Fighter.State.DASH
	pet.frames = Fighter.DASH_FRAMES
	pet.speed = Fighter.DASH_SPEED
	fight.throw(foe, _biscuit.toss)
	life = pet.life
	var at := foe.x
	for i in Fighter.DASH_FRAMES + 2:
		fight.step(_press("", 1.0), _press())
	_check("Nine comes out on the other side", pet.x > foe.x and pet.x > at)
	_check("And nothing has hit her", pet.life == life)

	# Bubbles goes on for a while without any life.
	fight = _fight(_pet("bubbles"), _biscuit, 60.0)
	pet = fight.pets[0]
	foe = fight.pets[1]
	pet.life = 1.0
	_check("Bubbles doesn't notice a knockout", pet.take_hit(foe, _biscuit.heavy, -1) == "undead" and pet.is_undead())
	_run(fight, 60)
	_check("The round goes on", fight.phase == Fight.Phase.FIGHTING)
	_run(fight, Fighter.LAST_BREATH_FRAMES)
	_check("But not for long", fight.phase == Fight.Phase.ROUND_OVER and fight.wins == ([0, 1] as Array[int]))
	fight = _fight(_pet("bubbles"), _biscuit, 60.0)
	fight.pets[0].life = 1.0
	fight.pets[0].take_hit(fight.pets[1], _biscuit.heavy, -1)
	fight.pets[1].life = 0.0
	fight.step(_press(), _press())
	_check("Winning in time undoes it", fight.wins == ([1, 0] as Array[int]))

	# Count Nibbles drinks life and Big Move.
	var count := _pet("nibbles")
	fight = _fight(count, _biscuit, 5.0)
	fight.pets[0].life = 50.0
	fight.pets[1].meter = 30.0
	fight.pets[1].take_hit(fight.pets[0], count.special_2, 1)
	var damage := count.special_2.damage * _biscuit.damage_taken
	_check("Count Nibbles drinks life", is_equal_approx(fight.pets[0].life, 50.0 + damage * Fighter.DRINK_SHARE))
	_check("And some of the Big Move", is_equal_approx(fight.pets[1].meter, 30.0 - Fighter.DRINK_METER + damage))

	# Patches has another Heavy every round.
	fight = _fight(_pet("patches"), _biscuit, 5.0)
	var heavies := {}
	for i in 4:
		heavies[fight.pets[0].heavy.title] = true
		fight.pets[0].start_round(40.0, 1)
	_check("Patches borrows four different Heavies", heavies.size() == 4 and fight.pets[0].heavy == fight.pets[0].pet.heavy)


func _test_crypt() -> void:
	DirAccess.remove_absolute(Ladder.FILES[Ladder.Cup.BACKYARD])
	_check("Nobody hears of the undead", Ladder.is_secret("Rattles") and not Ladder.has_joined("Count Nibbles") and Location.is_secret(Location.NIBBLES))
	Crypt.find("Count Nibbles")
	Crypt.find("Biscuit")
	_check("Picking one is enough", Ladder.has_joined("Count Nibbles") and not Ladder.is_secret("Count Nibbles") and not Location.is_secret(Location.NIBBLES))
	_check("The others stay hidden", not Ladder.has_joined("Rattles") and Location.is_secret(Location.NINE) and not Ladder.has_been("met", "Biscuit"))
	DirAccess.remove_absolute(Ladder.FILES[Ladder.Cup.BACKYARD])


func _test_holiday_challenges() -> void:
	var everyone := _all_pets() + _visitors()
	_on(12, 24)
	for day in range(Daily.today() - 23, Daily.today() + 14):
		var daily := Daily.new(_all_pets(), day, _visitors())
		var date := Time.get_date_dict_from_unix_time(day * 86400)
		_check("A visitor is there on %d/%d" % [date.month, date.day], Season.is_visitor(daily.rival.name) or Season.is_visitor(daily.pet.name))
		_check("Two different pets on %d/%d" % [date.month, date.day], daily.pet != daily.rival and daily.pet in everyone and daily.place == Location.home(daily.rival))
	var eve := Daily.new(_all_pets(), Daily.today(), _visitors())
	_check("Christmas Eve has its own challenge", eve.title == "The Night Before Brawlmas" and eve.pet.name == "Sniffles" and eve.rival.name == "Saint Nip" and eve.note != "")
	for day: Array in Daily.SPECIAL_DAYS.values():
		for id: String in [day[2], day[3]]:
			_check("%s is a pet" % id, everyone.any(func(pet: PetData) -> bool: return pet.name == id))
	_on(6, 15)


func _test_season_rewards() -> void:
	DirAccess.remove_absolute(Season.FILE)
	DirAccess.remove_absolute(Wardrobe.FILE)
	var hat := range(Wardrobe.ITEMS.size()).filter(func(i: int) -> bool: return Wardrobe.ITEMS[i][1] == "santa_26")[0] as int
	_check("Nobody sees the hat in summer", not Wardrobe.is_on_offer(Wardrobe.ITEMS[hat]))
	_on(12, 24)
	_check("In December it's on offer", Wardrobe.is_on_offer(Wardrobe.ITEMS[hat]) and not Wardrobe.is_item_open(hat))
	Season.played()
	_check("One fight earns it", Wardrobe.is_item_open(hat))
	for i in 3:
		Season.add("climbs")
		Season.add("challenges")
	Season.add("cups")
	_on(6, 15, 2028)
	_check("It stays for good", Wardrobe.is_item_open(hat) and Wardrobe.is_on_offer(Wardrobe.ITEMS[hat]))
	for what: Array in [Wardrobe.SUITS[1], Wardrobe.SUITS[2], Wardrobe.NAME_FRAMES[1], Wardrobe.BAR_FRAMES[1]]:
		_check("%s stays for good" % what[0], Wardrobe.is_open(what))
	var look := Vector2i(Wardrobe.outfit(3, 2), hat)
	var belted := Wardrobe.with_belt(look, 3)
	_check("A belt goes along with them", Wardrobe.belt_of(belted) == 3 and Wardrobe.suit_of(belted) == 2 and Wardrobe.color_of(belted) == 3 and Wardrobe.checked(belted) == belted and belted.x < 1000)
	_check("A suit and a color fit in one number", Wardrobe.color_of(look) == 3 and Wardrobe.suit_of(look) == 2 and look.x < 100 and Wardrobe.checked(look) == look)
	_check("Unknown suits are left out", Wardrobe.checked(Vector2i(95, 0)) == Vector2i.ZERO)
	Wardrobe.hang(Vector2i(1, 1))
	Wardrobe.wear("Biscuit", look)
	_check("Frames are remembered", Wardrobe.frames() == Vector2i(1, 1) and Wardrobe.look_of("Biscuit") == look and Wardrobe.checked_frames(Vector2i(7, 1)) == Vector2i(0, 1))
	DirAccess.remove_absolute(Season.FILE)
	DirAccess.remove_absolute(Wardrobe.FILE)
	_on(6, 15)


func _test_rivals() -> void:
	var file := "user://test_online.cfg"
	DirAccess.remove_absolute(file)
	_check("Names are tidied", Rivals.clean("  Mr.  <b>Paw</b>\n😀 the Great ") == "Mr. bPawb th" and Rivals.clean("José") == "José" and Rivals.clean("***") == "")
	Rivals.call_me("Sam", file)
	_check("A new username has to be kept", Rivals.days_to_keep(file) == Rivals.KEEP_DAYS and Rivals.days_to_keep("user://nobody.cfg") == 0)
	var old := ConfigFile.new()
	old.load(file)
	old.set_value("me", "named_at", Time.get_unix_time_from_system() - 29.5 * 86400)
	old.save(file)
	_check("For a month", Rivals.days_to_keep(file) == 1)
	old.set_value("me", "named_at", Time.get_unix_time_from_system() - 31.0 * 86400)
	old.save(file)
	_check("And no longer", Rivals.days_to_keep(file) == 0)
	var id := Rivals.my_id(file)
	_check("The id stays the same", id.length() == 16 and Rivals.my_id(file) == id and Rivals.my_name(file) == "Sam")
	Rivals.count("a1", "Kim", true, file)
	Rivals.count("a1", "Kimmy", false, file)
	Rivals.count("a1", "Kimmy", true, file)
	Rivals.count("b2", "Kimmy", false, file)
	_check("Rivals are told apart by id", Rivals.against("a1", file) == Vector2i(2, 1) and Rivals.against("b2", file) == Vector2i(0, 1))
	_check("The total adds up", Rivals.total(file) == Vector2i(2, 2) and Rivals.everybody(file).size() == 2)
	_check("The newest name counts", Rivals.everybody(file).all(func(rival: Dictionary) -> bool: return rival.name == "Kimmy"))
	_check("A record reads well", Rivals.in_words(Vector2i(1, 2)) == "1 win, 2 losses")
	DirAccess.remove_absolute(file)
	_check("Invite links hold a code", Invite.code_in("https://some.where/i/01234") == "01234" and Invite.code_in("petrumble://join/54321") == "54321" and Invite.code_in("https://some.where/i/04321?x=1") == "04321")
	_check("Other links don't", Invite.code_in("https://some.where/i/123456") == "" and Invite.code_in("https://some.where/") == "")


func _test_names_and_blocks() -> void:
	for name: String in ["Edgar", "Luna 22", "Cassie", "Niger", "Peacock", "El Gato", "Analise", "Pikachu"]:
		_check("%s is a fine name" % name, not Words.is_ugly(name))
	for name: String in ["sh1t", "F.u.c.k", "PENDEJO", "xXfuckXx", "h i t l e r"]:
		_check("%s is not a fine name" % name, Words.is_ugly(name))
	var file := "user://test_blocks.cfg"
	DirAccess.remove_absolute(file)
	var id := "0123456789abcdef"
	_check("Nobody is blocked at first", not Rivals.is_blocked(id, file))
	Rivals.block(id, "Bad Bob", true, file)
	_check("A blocked rival stays blocked", Rivals.is_blocked(id, file) and Rivals.blocked(file) == PackedStringArray([id]))
	Rivals.block(id, "Bad Bob", false, file)
	_check("A block can be lifted", not Rivals.is_blocked(id, file) and Rivals.blocked(file).is_empty())
	Rivals.call_me("Sam", file)
	var old_id := Rivals.my_id(file)
	var old_record := Rivals.total(file)
	Rivals.forget_name(file)
	_check("Deleting online data takes the name and the id", Rivals.my_name(file) == "" and Rivals.my_id(file) != old_id)
	_check("The record on this device stays", Rivals.total(file) == old_record)
	DirAccess.remove_absolute(file)
	_check("A room link has its code", Invite.code_in("https://example.com/i/12345") == "12345")
	_check("A cup link has its code", Invite.code_in("https://example.com/i/c12345") == "c12345")


## Everything one phone has collected arrives on the other one.
func _test_progress_moves() -> void:
	var folders := ["user://test_old/", "user://test_new/"]
	for folder: String in folders:
		DirAccess.make_dir_absolute(folder)
		for part in Progress.PARTS:
			DirAccess.remove_absolute(folder + part)
	_check("A new phone has nothing to save", not Progress.exists(folders[0]))
	for part in Progress.PARTS:
		var config := ConfigFile.new()
		config.set_value("things", "count", 7)
		config.set_value("things", "list", ["a", Vector2i(1, 2)])
		config.save(folders[0] + part)
	_check("A phone with wins has something to save", Progress.exists(folders[0]))
	# It travels as text.
	var sent: Variant = JSON.parse_string(JSON.stringify(Progress.collect(folders[0])))
	Progress.restore(sent, folders[1])
	for part in Progress.PARTS:
		var config := ConfigFile.new()
		config.load(folders[1] + part)
		_check("%s arrives whole" % part, part == "online.cfg" or config.get_value("things", "count", 0) == 7 and config.get_value("things", "list", []) == ["a", Vector2i(1, 2)])
	for folder: String in folders:
		for part in Progress.PARTS:
			DirAccess.remove_absolute(folder + part)
		DirAccess.remove_absolute(folder)


## Every text in the game has a translation, with the same gaps to fill in.
func _test_spanish() -> void:
	var spanish: Translation = load("res://locale/es.po")
	var texts: Array[String] = []
	for id in _files_in("res://pets", ".tres"):
		var pet := load(id) as PetData
		if pet == null:
			continue
		texts.append_array([pet.species, pet.about, pet.nickname, pet.rival_line, pet.win_line, pet.ending])
		for finisher in pet.finishers:
			texts.append(finisher.title)
		texts.append_array(Scenes.TITLES + Scenes.HINTS)
		for move: MoveData in [pet.quick, pet.heavy, pet.toss, pet.special_1, pet.special_2, pet.big_move]:
			texts.append(move.title)
		if pet.leftover:
			texts.append(pet.leftover.title)
		for lines: Array[String] in [pet.intro_lines, pet.reveal_lines, pet.join_lines, pet.story_start, pet.story_middle]:
			texts.append_array(lines)
	var literal := RegEx.create_from_string('(?<![&^r])"((?:[^"\\\\]|\\\\.)*)"')
	# Sentences, and whatever goes through one of these.
	var shown := RegEx.create_from_string('(tr|say|label|button)\\($')
	var gaps := RegEx.create_from_string("%[sd]")
	var sentence := RegEx.create_from_string("^[A-Z%].*[a-z] .*[.!?]$")
	for folder in ["core", "fight", "online", "ui"]:
		for file in _files_in("res://" + folder, ".gd"):
			if file.ends_with("credits.gd") or file.ends_with("words.gd"):
				continue
			for line in FileAccess.get_file_as_string(file).split("\n"):
				if line.strip_edges().begins_with("#"):
					continue
				for found in literal.search_all(line):
					var text := found.get_string(1).c_unescape()
					if text != "II" and gaps.sub(text, "", true).to_lower() != gaps.sub(text, "", true).to_upper() and (shown.search(line.left(found.get_start())) or sentence.search(text)):
						texts.append(text)
	for list: Array[Array] in [Wardrobe.ITEMS, Wardrobe.SUITS, Wardrobe.NAME_FRAMES, Wardrobe.BAR_FRAMES]:
		for what in list:
			texts.append(what[0])
	texts.append_array(Location.NAMES + Ladder.NAMES)
	for day: Array in Daily.SPECIAL_DAYS.values():
		texts.append_array([day[0], day[1]])
	texts.append_array(["Daily challenge", "Holiday challenge", "Holiday cup", "BOOM!", "Achievement: %s", "Done!", "Prizes:", "Done: %d of %d", "Collars", "Collars, suits and frames", "Color and belt", "Belt", "Tap again for the next one.", "No belt", "Bronze belt", "Silver belt", "Gold belt", "Swap", "Team %d", "%d teams", "Tag team: on", "Tag team: off", "Change team", "Each column is a team. Tap Change team to move.", "Waiting for the other players...", "%s in gold", "%s in silver"] + PetCollar.TITLES + PetCollar.GOALS)
	texts.append_array(Wardrobe.SEASON_GOALS.values() + Wardrobe.SEASON_COUNTS.values())
	_check("There are texts to translate", texts.size() > 700)
	for text in texts:
		if text.is_empty():
			continue
		var other := String(spanish.get_message(text))
		_check("There is Spanish for: %s" % text, other != "")
		_check("The gaps are the same in: %s" % other, gaps.search_all(text).map(func(gap: RegExMatch) -> String: return gap.get_string()) == gaps.search_all(other).map(func(gap: RegExMatch) -> String: return gap.get_string()))


func _files_in(folder: String, ending: String) -> Array[String]:
	var result: Array[String] = []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(ending):
			result.append(folder.path_join(file))
	for inner in DirAccess.get_directories_at(folder):
		result.append_array(_files_in(folder.path_join(inner), ending))
	return result


## Doing the same thing over and over must not beat the computer.
func _test_habits_lose() -> void:
	const PAIRS := [["biscuit", "velvet"], ["boulder", "nip"], ["marmalade", "axel"], ["tiny", "echo"], ["peanut", "bandit"],
		["cinder", "iggy"], ["nine", "midas"], ["patches", "matilda"], ["velvet", "crumbs"], ["fizz", "biscuit"]]
	for habit: String in ["quick, heavy", "quick, quick, heavy", "hop, heavy", "hop, quick", "throw and back away", "special, heavy"]:
		for level: int in [ComputerPlayer.Level.NORMAL, ComputerPlayer.Level.HARD]:
			var won := 0
			for i in PAIRS.size():
				won += int(_beats_computer(habit, _pet(PAIRS[i][0]), _pet(PAIRS[i][1]), level, i + 1))
			_check("%s doesn't beat level %d (%d of 10)" % [habit, level, won], won <= (8 if level == ComputerPlayer.Level.NORMAL else 5))


## One match of somebody with a habit, at the loose pace of a person.
func _beats_computer(habit: String, pet: PetData, rival: PetData, level: float, seed_value: int) -> bool:
	var fight := Fight.new(pet, rival)
	var computer := ComputerPlayer.new(fight, 1, level, seed_value)
	var luck := RandomNumberGenerator.new()
	luck.seed = seed_value
	var wait := 0
	var has_hopped := false
	fight.start_round()
	for frame in 40000:
		if fight.phase == Fight.Phase.MATCH_OVER:
			break
		var input := FightInput.new()
		var me := fight.pets[0]
		var gap := me.gap_to(fight.pets[1])
		wait -= 1
		if fight.phase == Fight.Phase.DIZZY:
			input.quick = frame % 40 == 0
			input.move = me.facing
		elif habit.begins_with("quick"):
			if gap > pet.quick.reach - 1.0:
				input.move = me.facing
			elif wait < 0 and me.can_act():
				input.heavy = me.quicks >= habit.count("quick")
				input.quick = not input.heavy
				wait = luck.randi_range(6, 19)
		elif habit.begins_with("special"):
			if gap > pet.quick.reach - 1.0:
				input.move = me.facing
			elif wait < 0 and me.can_act():
				input.special = me.move == me.heavy
				input.heavy = not input.special
				wait = luck.randi_range(6, 19)
		elif habit.begins_with("hop"):
			input.move = me.facing if gap > 4.0 else 0
			if me.state == Fighter.State.HOP:
				has_hopped = true
				input.quick = habit.ends_with("quick") and me.climb() < 0.3 and gap < pet.quick.reach
			elif me.can_act() and has_hopped and habit.ends_with("heavy") and gap <= me.heavy.reach:
				input.heavy = true
				has_hopped = false
			else:
				input.hop = me.can_act() and gap < 40.0
		else:
			input.move = -me.facing if gap < 60.0 else 0
			input.toss = frame % 6 == 0
			input.quick = gap < 12.0 and frame % 6 == 3
		fight.step(input, computer.read())
	return fight.wins[0] > fight.wins[1]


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
