extends Node
## Swaps between the start screen, picking pets and a map, tournaments and
## fights.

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
## Only playable after winning tournaments. See Ladder.wins_missing.
const HIDDEN: Array[PetData] = [
	BANDIT,
	preload("res://pets/twinkle/twinkle.tres"),
	preload("res://pets/cinder/cinder.tres"),
	preload("res://pets/tiny/tiny.tres"),
	preload("res://pets/midas/midas.tres"),
]

var _screen: Node
## Only while playing against somebody on another device.
var _link: OnlineLink
## Shows on top of a fight, while the player changes pets for a rematch.
var _picker: PetSelect
## The room from a friend's link, until the player is in it.
var _invited_to := ""


func _ready() -> void:
	if _follow_invite():
		return
	# The phone may have closed the game while the player sent a room's code.
	var room := OnlineLink.open_room_of_mine()
	if room and OnlineLink.is_possible():
		for pet in _playable():
			if pet.name == room.pet:
				_go_online(pet)
				Sound.play_music("menu")
				return
	show_start()


## Goes to the room from the link that was tapped, if there is a new one.
func _follow_invite() -> bool:
	var code := Invite.take()
	for word in OS.get_cmdline_user_args() if _screen == null else PackedStringArray():
		if word.begins_with("invite="):
			code = Invite.code_in(word)
	if code == "" or not OnlineLink.is_possible() or OnlineLink.open_room_of_mine().get("code") == code:
		return false
	if _screen is FightScreen and (_screen as FightScreen).lockstep:
		return false # In the middle of something with somebody else.
	_hang_up()
	_invited_to = code
	_pick_pets(PetSelect.Mode.ONLINE)
	return true


## On a phone, the back button works like Escape, and a fight waits while the
## player is in another app.
func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			if _screen is StartScreen:
				if not (_screen as StartScreen).go_back():
					get_tree().quit()
			elif is_instance_valid(_picker):
				_picker.go_back()
			elif _screen is FightScreen:
				(_screen as FightScreen).pause()
			elif _screen.has_method("go_back"):
				_screen.call_deferred("go_back")
			else:
				show_start.call_deferred()
		NOTIFICATION_APPLICATION_RESUMED:
			if _screen:
				_follow_invite.call_deferred()
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			if _screen is FightScreen:
				(_screen as FightScreen).pause()


func show_start(opens_cups := false) -> void:
	_invited_to = ""
	_hang_up()
	var screen := StartScreen.new()
	screen.pets = _playable()
	screen.opens_cups = opens_cups
	screen.tournament_chosen.connect(_enter_cup)
	screen.cup_story_chosen.connect(func(cup: Ladder.Cup) -> void: _show_cup_story(cup, show_start.bind(true)))
	screen.single_chosen.connect(_pick_pets.bind(PetSelect.Mode.SINGLE))
	screen.duel_chosen.connect(_pick_pets.bind(PetSelect.Mode.DUEL))
	screen.training_chosen.connect(_pick_pets.bind(PetSelect.Mode.TRAINING))
	screen.friends_chosen.connect(_welcome.bind(_show_bracket))
	screen.online_chosen.connect(_pick_pets.bind(PetSelect.Mode.ONLINE))
	screen.rush_chosen.connect(_pick_pets.bind(PetSelect.Mode.RUSH))
	screen.daily_chosen.connect(_show_daily)
	screen.name_wanted.connect(func() -> void: _ask_name(show_start, show_start))
	_show(screen)
	Sound.play_music("start")


## The first time, a cup opens with its story.
func _enter_cup(cup: Ladder.Cup) -> void:
	var pick := _pick_pets.bind(PetSelect.Mode.TOURNAMENT, cup)
	if Ladder.has_been("cup_story", Ladder.NAMES[cup]):
		pick.call()
		return
	_show_cup_story(cup, func() -> void:
		Ladder.remember("cup_story", Ladder.NAMES[cup])
		pick.call())


func _show_cup_story(cup: Ladder.Cup, then: Callable) -> void:
	var screen := CupStory.new()
	screen.cup = cup
	screen.pets = PETS
	screen.finished.connect(then)
	_show(screen)
	Sound.play_music("ladder")


func _pick_pets(mode: PetSelect.Mode, cup := Ladder.Cup.BACKYARD) -> void:
	# Somebody may still be waiting, when the player left right after winning.
	if _newcomers():
		_welcome(_pick_pets.bind(mode, cup))
		return
	var screen := PetSelect.new()
	screen.mode = mode
	screen.cup = cup
	screen.pets = PETS
	screen.hidden = HIDDEN
	screen.boss = BANDIT
	if _invited_to:
		screen.go_text = "Join your friend!"
	screen.back_wanted.connect(show_start)
	screen.dress_wanted.connect(_dress_up.bind(mode, cup))
	screen.picked.connect(func(left: PetData, right: PetData, level: int) -> void:
		if mode == PetSelect.Mode.TOURNAMENT:
			_climb(left, cup, level)
		elif mode == PetSelect.Mode.ONLINE:
			_go_online(left)
		elif mode == PetSelect.Mode.RUSH:
			_start_rush(Rush.new(left, PETS, _playable().filter(func(pet: PetData) -> bool: return pet in HIDDEN)))
		else:
			_pick_place(mode, left, right, level))
	_show(screen)
	Sound.play_music("menu")


func _dress_up(pet: PetData, mode: PetSelect.Mode, cup: Ladder.Cup) -> void:
	var screen := DressScreen.new()
	screen.pet = pet
	screen.back_wanted.connect(_pick_pets.bind(mode, cup))
	_show(screen)


## Counts wins by the pet on `side` towards new outfits. `then` runs first, and
## may count something else.
func _reward(screen: FightScreen, side := 0, then := Callable()) -> void:
	screen.match_won.connect(func(winner: int) -> void:
		if winner != side:
			return
		var id := screen.left.name if side == 0 else screen.right.name
		var before := Wardrobe.open_names(id)
		if then:
			then.call()
		Wardrobe.count_win(id)
		screen.prizes = Wardrobe.open_names(id).filter(func(what: String) -> bool: return what not in before))


func _pick_place(mode: PetSelect.Mode, left: PetData, right: PetData, level: int) -> void:
	var screen := PlaceSelect.new()
	screen.rival = right
	screen.back_wanted.connect(_pick_pets.bind(mode))
	screen.picked.connect(func(place: int) -> void:
		var rival := right if right else _surprise(left)
		if place == Location.RIVALS_HOME:
			place = Location.home(rival)
		if mode == PetSelect.Mode.TRAINING:
			_practise(left, rival, place)
		else:
			_start(left, rival, -1 if mode == PetSelect.Mode.DUEL else level, place))
	_show(screen)


## Pets that were unlocked but haven't come out of hiding yet.
func _newcomers() -> Array[PetData]:
	return HIDDEN.filter(func(pet: PetData) -> bool:
		return Ladder.wins_missing(pet.name) == 0 and not Ladder.has_been("met", pet.name))


## Visits the newcomers at home, one after the other, and then goes on.
func _welcome(then: Callable) -> void:
	var waiting := _newcomers()
	if waiting.is_empty():
		then.call()
		return
	var pet := waiting[-1] # Bandit, who is no surprise, comes last.
	var cup := Ladder.Cup.GRAND if pet.name == Ladder.GRAND_PRIZE else Ladder.Cup.BACKYARD
	var champion := Ladder.champion(Ladder.FILES[cup])
	var screen := UnlockScreen.new()
	screen.newcomer = pet
	screen.winner = PETS[0]
	for other in PETS + HIDDEN:
		if other.name == champion and other != pet:
			screen.winner = other
	screen.finished.connect(func() -> void:
		Ladder.remember("met", pet.name)
		_welcome(then))
	_show(screen)
	Sound.play_music(Location.MUSIC[Location.home(pet)])


func _ask_name(then: Callable, back: Callable) -> void:
	var screen := NameScreen.new()
	screen.picked.connect(then)
	screen.back_wanted.connect(back)
	_show(screen)


## Looks for somebody on another device to fight with this pet.
func _go_online(pet: PetData) -> void:
	if Rivals.my_name() == "":
		_ask_name(_go_online.bind(pet), _pick_pets.bind(PetSelect.Mode.ONLINE))
		return
	_hang_up()
	_link = OnlineLink.new()
	_link.pet = pet.name
	_link.look = Wardrobe.look_of(pet.name)
	add_child(_link)
	_link.match_ready.connect(_start_online)
	_link.lost.connect(func(_reason: String) -> void:
		if _screen is FightScreen and (_screen as FightScreen).lockstep == null:
			(_screen as FightScreen).note = "The connection was lost. Go back to the menu to look again.")
	var screen := OnlineScreen.new()
	screen.link = _link
	screen.pet = pet
	screen.invited_to = _invited_to
	_invited_to = ""
	screen.name_wanted.connect(func() -> void: _ask_name(_go_online.bind(pet), _go_online.bind(pet)))
	screen.back_wanted.connect(func() -> void:
		_hang_up()
		_pick_pets(PetSelect.Mode.ONLINE))
	screen.warm_up_wanted.connect(_warm_up.bind(pet))
	_show(screen)


## A fight against the computer until a rival turns up. _start_online() then
## takes over from it.
func _warm_up(pet: PetData) -> void:
	var rival := _surprise(pet)
	var screen := FightScreen.new()
	screen.left = _dressed(pet, rival)
	screen.right = _dressed(rival, pet)
	screen.looks = [Wardrobe.look_of(pet.name), Vector2i.ZERO]
	screen.place = Location.home(rival)
	screen.has_introductions = false
	screen.computer_level = PetSelect.chosen_level
	screen.note = "Still looking for a rival..."
	screen.menu_wanted.connect(show_start)
	screen.rematch_wanted.connect(_warm_up.bind(pet))
	_reward(screen)
	_show(screen)


## Both devices get here with the same names, seed and delay, and have to come
## up with exactly the same fight.
func _start_online(names: Array[String], seed_value: int, delay: int) -> void:
	var pair: Array[PetData] = []
	for id in names:
		for pet in PETS + HIDDEN:
			if pet.name == id:
				pair.append(pet)
	if pair.size() < 2:
		_link.lost.emit(OnlineLink.REASONS.version)
		return
	var screen := FightScreen.new()
	screen.left = _dressed(pair[0], pair[1], seed_value % 2)
	screen.right = _dressed(pair[1], pair[0], seed_value % 2)
	screen.place = Location.home(pair[seed_value / 2 % 2])
	screen.link = _link
	screen.lockstep = Lockstep.new(_link.side, delay)
	screen.lockstep_seed = seed_value
	screen.looks = _link.looks
	if _screen is FightScreen and (_screen as FightScreen).lockstep == null:
		Sound.play(preload("res://sounds/bell.wav"), 1.2)
		screen.note = "Rival found: %s!" % _link.their_name
	screen.players = [Rivals.my_name(), _link.their_name]
	if _link.side == 1:
		screen.players.reverse()
	var id := _link.their_id
	var who := _link.their_name
	screen.settled.connect(func(has_won: bool) -> void:
		Rivals.count(id, who, has_won)
		if id:
			screen.standing = "You against %s: %s" % [who, Rivals.in_words(Rivals.against(id))])
	_reward(screen, _link.side)
	screen.menu_wanted.connect(show_start)
	screen.rematch_wanted.connect(_link.ask_again)
	screen.other_pet_wanted.connect(_change_pet.bind(screen))
	_show(screen)
	screen.create_tween().tween_property(screen, "note", "", 0.0).set_delay(6.0)


## Picks another pet for a rematch, on top of the fight that has just ended.
func _change_pet(screen: FightScreen) -> void:
	screen.show_result(false)
	var picker := PetSelect.new()
	_picker = picker
	picker.mode = PetSelect.Mode.ONLINE
	picker.go_text = "Rematch!"
	picker.pets = PETS
	picker.hidden = HIDDEN
	picker.boss = BANDIT
	picker.layer = 5
	for i in PETS.size() + HIDDEN.size():
		if (PETS + HIDDEN)[i].name == _link.pet:
			PetSelect.chosen[0] = i
	var close := func() -> void:
		picker.queue_free()
		screen.show_result(true)
	picker.back_wanted.connect(close)
	picker.dress_wanted.connect(func(pet: PetData) -> void:
		var dressing := DressScreen.new()
		dressing.pet = pet
		dressing.name = "Dressing"
		dressing.layer = 6
		dressing.back_wanted.connect(func() -> void:
			dressing.queue_free()
			picker.refresh())
		picker.add_child(dressing))
	picker.picked.connect(func(pet: PetData, _right: PetData, _level: int) -> void:
		_link.pet = pet.name
		_link.look = Wardrobe.look_of(pet.name)
		close.call()
		screen.ask_for_rematch())
	screen.add_child(picker)
	# The rival may leave, or be quicker.
	_link.lost.connect(picker.leave)
	_link.rematch_asked.connect(picker.show_rival_ready)
	if _link.is_rival_ready():
		picker.show_rival_ready()


func _hang_up() -> void:
	if _link:
		_link.hang_up()
		_link = null


## Goes on with this pet's climb, or starts one.
func _climb(pet: PetData, cup: Ladder.Cup, difficulty: int) -> void:
	var ladder := Ladder.new(pet, PETS, BANDIT, cup, HIDDEN)
	ladder.load_progress()
	ladder.difficulty = difficulty
	if ladder.step == 0 and _tell_story(ladder, "story_start", "%s's story", "Climb!", _show_ladder.bind(ladder)):
		return
	_show_ladder(ladder)


## Shows a part of the pet's story, unless the player has seen it before.
func _tell_story(ladder: Ladder, part: String, title: String, last_button: String, then: Callable) -> bool:
	if Ladder.has_been(part, ladder.pet.name):
		return false
	var screen := StoryScreen.new()
	screen.pet = ladder.pet
	screen.look = Wardrobe.look_of(ladder.pet.name)
	screen.title = title % ladder.pet.name
	screen.lines = ladder.pet.get(part)
	screen.last_button = last_button
	screen.finished.connect(func() -> void:
		Ladder.remember(part, ladder.pet.name)
		then.call())
	_show(screen)
	Sound.play_music("ladder")
	return true


func _show_ladder(ladder: Ladder, just_won := false) -> void:
	if ladder.is_finished() and _newcomers():
		_welcome(_show_ladder.bind(ladder))
		return
	if ladder.is_final() and _tell_story(ladder, "story_middle", "%s, one fight to go", "To the last one!", _show_ladder.bind(ladder, just_won)):
		return
	var screen := LadderScreen.new()
	screen.ladder = ladder
	screen.just_won = just_won
	screen.menu_wanted.connect(show_start)
	screen.fight_wanted.connect(_start_ladder_fight.bind(ladder))
	screen.new_climb_wanted.connect(func() -> void:
		ladder.start_over()
		ladder.save_progress()
		_show_ladder(ladder))
	_show(screen)
	Sound.play_music("victory" if ladder.is_finished() else "ladder")


func _start_ladder_fight(ladder: Ladder, is_rematch := false) -> void:
	if Ladder.is_secret(ladder.rival().name):
		_reveal(ladder)
		return
	var screen := FightScreen.new()
	screen.left = _dressed(ladder.pet, ladder.rival())
	screen.right = ladder.rival()
	screen.looks = [Wardrobe.look_of(ladder.pet.name), Vector2i.ZERO]
	screen.place = Location.home(ladder.rival())
	screen.has_introductions = not is_rematch
	if ladder.rival().name in [BANDIT.name, Ladder.TWIN] or ladder.is_final() and ladder.rival().name != Ladder.GRAND_PRIZE:
		screen.music = "boss"
	# The crowd grows as the final comes closer.
	if ladder.fights() - ladder.step <= 3:
		screen.watchers = ladder.rivals.slice(maxi(0, ladder.step - 5), ladder.step)
	screen.computer_level = ladder.level()
	screen.ladder_fight = ladder.step + 1
	screen.is_ladder_final = ladder.is_final()
	screen.match_won.connect(func(winner: int) -> void: ladder.record(winner == 0))
	_reward(screen)
	screen.menu_wanted.connect(show_start)
	screen.rematch_wanted.connect(_start_ladder_fight.bind(ladder, true))
	screen.climb_wanted.connect(_show_ladder.bind(ladder, true))
	_show(screen)


## The hidden rival at the end steps out of the dark, and then they fight.
func _reveal(ladder: Ladder) -> void:
	var pet := ladder.rival()
	var screen := UnlockScreen.new()
	screen.newcomer = pet
	screen.winner = ladder.pet
	screen.is_reveal = true
	screen.finished.connect(func() -> void:
		Ladder.remember("revealed", pet.name)
		_start_ladder_fight(ladder, true))
	_show(screen)
	Sound.play_music(Location.MUSIC[Location.home(pet)])


func _playable() -> Array[PetData]:
	return PETS + HIDDEN.filter(func(pet: PetData) -> bool: return Ladder.has_joined(pet.name))


## Any pet but this one.
func _surprise(pet: PetData) -> PetData:
	return _playable().filter(func(other: PetData) -> bool: return other != pet).pick_random()


## `level` is -1 when a second person plays the pet on the right.
func _start(left: PetData, right: PetData, level: int, place: int, is_rematch := false) -> void:
	var screen := FightScreen.new()
	screen.left = _dressed(left, right)
	screen.right = _dressed(right, left)
	screen.place = place
	screen.has_introductions = not is_rematch
	screen.computer_level = level
	screen.looks = [Wardrobe.look_of(left.name), Wardrobe.look_of(right.name) if level < 0 else Vector2i.ZERO]
	if level >= 0:
		_reward(screen)
	screen.menu_wanted.connect(show_start)
	screen.rematch_wanted.connect(_start.bind(left, right, level, place, true))
	_show(screen)


## Bandit takes a special from whoever is on the other side: the first one, the
## second one or, with -1, any.
func _dressed(pet: PetData, rival: PetData, which := -1) -> PetData:
	if pet != BANDIT or rival.name in [BANDIT.name, Ladder.TWIN]:
		return pet
	return Ladder.steal(pet, rival, randf() < 0.5 if which < 0 else which == 1)


func _start_rush(rush: Rush) -> void:
	var rival := rush.rival()
	var screen := FightScreen.new()
	screen.left = _dressed(rush.pet, rival)
	screen.right = _dressed(rival, rush.pet)
	screen.looks = [Wardrobe.look_of(rush.pet.name), Vector2i.ZERO]
	screen.place = Location.home(rival)
	screen.has_introductions = false
	screen.computer_level = rush.level()
	screen.rounds_to_win = 1
	screen.life_left = rush.life
	screen.music = "boss"
	screen.opening = "%d of %d: %s" % [rush.step + 1, Rush.FIGHTS, rival.name]
	screen.next_button = "Finish" if rush.is_final() else "Next one!"
	screen.end_titles = [
		"%s beat them all!" % rush.pet.name if rush.is_final() else "%s is out! %d to go" % [rival.name, Rush.FIGHTS - rush.step - 1],
		"%s ends the rush. You beat %d." % [rival.name, rush.step],
	]
	_reward(screen, 0, func() -> void: rush.win(screen.fight.pets[0].life / screen.left.life))
	screen.climb_wanted.connect(func() -> void:
		if rush.is_finished():
			_pick_pets(PetSelect.Mode.RUSH)
		else:
			_start_rush(rush))
	screen.rematch_wanted.connect(func() -> void: _start_rush(Rush.new(rush.pet, PETS, _playable().filter(func(pet: PetData) -> bool: return pet in HIDDEN))))
	screen.menu_wanted.connect(show_start)
	_show(screen)


func _show_daily() -> void:
	var screen := DailyScreen.new()
	screen.daily = Daily.new(PETS, Daily.today())
	screen.back_wanted.connect(show_start)
	screen.fight_wanted.connect(_start_daily.bind(screen.daily))
	_show(screen)
	Sound.play_music("menu")


func _start_daily(daily: Daily) -> void:
	var screen := FightScreen.new()
	screen.left = daily.pet
	screen.right = daily.rival
	screen.looks = [Wardrobe.look_of(daily.pet.name), Vector2i.ZERO]
	screen.place = daily.place
	screen.twist = daily.twist
	screen.computer_level = daily.level
	screen.has_introductions = false
	screen.opening = Twist.TITLES[daily.twist]
	screen.next_button = "Go on"
	screen.end_titles = ["Challenge won!", "%s wins this one." % daily.rival.name]
	_reward(screen, 0, Daily.win)
	screen.climb_wanted.connect(_show_daily)
	screen.rematch_wanted.connect(_start_daily.bind(daily))
	screen.menu_wanted.connect(show_start)
	_show(screen)


func _practise(pet: PetData, rival: PetData, place: int) -> void:
	var screen := FightScreen.new()
	screen.left = pet
	screen.right = rival
	screen.looks = [Wardrobe.look_of(pet.name), Vector2i.ZERO]
	screen.computer_level = 0.0
	screen.is_practice = true
	screen.place = place
	screen.menu_wanted.connect(show_start)
	_show(screen)


func _show_bracket(bracket: Bracket = null) -> void:
	var screen := BracketScreen.new()
	screen.pets = _playable()
	screen.bracket = bracket
	screen.menu_wanted.connect(show_start)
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
	if pair[1].is_person:
		screen.players = [pair[0].player, pair[1].player]
	screen.place = bracket.place()
	screen.next_button = "Go on"
	if bracket.is_final():
		screen.music = "boss"
	screen.watchers.assign(bracket.beaten().map(func(entrant: Bracket.Entrant) -> PetData: return entrant.pet))
	screen.match_won.connect(func(winner: int) -> void:
		bracket.record(1 - winner if is_swapped else winner))
	screen.climb_wanted.connect(_show_bracket.bind(bracket))
	screen.menu_wanted.connect(show_start)
	_show(screen)


func _show(screen: Node) -> void:
	get_tree().paused = false
	if _screen:
		_screen.queue_free()
	_screen = screen
	add_child(screen)
