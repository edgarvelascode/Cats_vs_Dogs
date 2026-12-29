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
## Only around from December 1 to January 6, and won in the holiday cup. See Season.
const VISITORS: Array[PetData] = [
	preload("res://pets/crumbs/crumbs.tres"),
	preload("res://pets/sniffles/sniffles.tres"),
	preload("res://pets/flurry/flurry.tres"),
	preload("res://pets/nip/nip.tres"),
	preload("res://pets/fizz/fizz.tres"),
]
## Never announced. They sit in an unseen row under Midas on the character screen,
## and join whoever picks them there. See Crypt.
const UNDEAD: Array[PetData] = [
	preload("res://pets/rattles/rattles.tres"),
	preload("res://pets/nine/nine.tres"),
	preload("res://pets/bubbles/bubbles.tres"),
	preload("res://pets/nibbles/nibbles.tres"),
	preload("res://pets/patches/patches.tres"),
]

## How long everybody gets to look at the bracket of an online cup between two
## fights.
const BRACKET_SECONDS := 3.5

var _screen: Node
## Only while playing against somebody on another device.
var _link: OnlineLink
## Only while in an online Friends cup.
var _cup: CupLink
## Only while somebody else in that cup fights, or while the sidelines see this
## player fight the computer.
var _watcher: ShowWatcher
var _sender: ShowSender
var _tag: TagLine
const MATES_FILE := "user://partners.cfg"
## Shows on top of a fight, while the player changes pets for a rematch.
var _picker: PetSelect
## The room from a friend's link, until the player is in it.
var _invited_to := ""


func _ready() -> void:
	for word in OS.get_cmdline_user_args():
		if word.begins_with("date="): # Say date=2026-12-31, to try out a day.
			Season.pretend = Time.get_datetime_dict_from_datetime_string(word.trim_prefix("date="), false)
	if _follow_invite():
		return
	if CupLink.open_cup_of_mine() and OnlineLink.is_possible():
		_enter_online_cup()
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
	if _cup or _screen is FightScreen and ((_screen as FightScreen).lockstep or (_screen as FightScreen).tag_line):
		return false # In the middle of something with somebody else.
	_hang_up()
	if code.begins_with("c"):
		_enter_online_cup(code.trim_prefix("c"))
		return true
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
			if _screen is FightScreen and not (_screen as FightScreen).watched:
				(_screen as FightScreen).pause()


func show_start(opens_cups := false, opens_extras := false) -> void:
	_invited_to = ""
	_hang_up()
	_hang_up_tag()
	_look_away()
	if _cup:
		_cup.leave()
		_cup = null
	Backup.keep_up(self)
	var screen := StartScreen.new()
	screen.pets = _playable()
	screen.opens_cups = opens_cups
	screen.opens_extras = opens_extras
	screen.tournament_chosen.connect(_enter_cup)
	screen.cup_story_chosen.connect(func(cup: Ladder.Cup) -> void: _show_cup_story(cup, show_start.bind(true)))
	screen.single_chosen.connect(_pick_level.bind(PetSelect.Mode.SINGLE))
	screen.duel_chosen.connect(_pick_pets.bind(PetSelect.Mode.DUEL))
	screen.training_chosen.connect(_pick_pets.bind(PetSelect.Mode.TRAINING))
	screen.friends_chosen.connect(_welcome.bind(_choose_cup))
	screen.online_chosen.connect(_pick_pets.bind(PetSelect.Mode.ONLINE))
	screen.rush_chosen.connect(_enter_rush)
	screen.daily_chosen.connect(_show_daily)
	screen.scenes_chosen.connect(_show_scenes)
	screen.wardrobe_chosen.connect(_show_closet)
	screen.badges_chosen.connect(_show_badges)
	screen.name_wanted.connect(func() -> void: _ask_name(show_start, show_start))
	screen.backup_wanted.connect(_show_backup)
	screen.leaderboard_wanted.connect(_show_leaderboard.bind(show_start))
	screen.first_lesson_wanted.connect(_teach)
	_show(screen)
	Sound.play_music("start")


func _show_scenes() -> void:
	var screen := ScenesScreen.new()
	# Nobody hears of the ones that are still a secret.
	screen.pets.assign((PETS + HIDDEN + (VISITORS if Season.has_visitors() else []) + UNDEAD).filter(func(pet: PetData) -> bool: return not Ladder.is_secret(pet.name)))
	screen.back_wanted.connect(show_start.bind(false, true))
	screen.cup_chosen.connect(func(cup: Ladder.Cup) -> void: _show_cup_story(cup, _show_scenes))
	screen.part_chosen.connect(_replay)
	_show(screen)
	Sound.play_music("menu")


## Shows a part of a pet's story once more. None of it counts.
func _replay(pet: PetData, part: Scenes.Part, number: int) -> void:
	var known: Array[PetData] = _playable().filter(func(other: PetData) -> bool: return other != pet)
	var partner: PetData = known.pick_random()
	for other in known:
		if part == Scenes.Part.INTRO and Ladder.RIVALS.get(pet.name) == other.name:
			partner = other
	var champion := Ladder.champion(Ladder.FILES[Ladder.Cup.GRAND if pet.name == Ladder.GRAND_PRIZE else Ladder.Cup.HOLIDAY if Season.is_visitor(pet.name) else Ladder.Cup.BACKYARD])
	var screen: Node
	var music: String = Location.MUSIC[Location.home(pet)]
	match part:
		Scenes.Part.INTRO:
			var talk := IntroductionScene.new()
			talk.pets = [pet, partner]
			screen = talk
		Scenes.Part.REVEAL, Scenes.Part.JOIN:
			var visit := UnlockScreen.new()
			visit.newcomer = pet
			visit.winner = PETS[0]
			for other in known:
				if other.name == champion:
					visit.winner = other
			visit.is_reveal = part == Scenes.Part.REVEAL
			visit.last_button = "The end"
			screen = visit
		Scenes.Part.FINISHER:
			var finale := FinisherScene.new()
			finale.pet = pet
			finale.victim = PETS.filter(func(other: PetData) -> bool: return other != pet).pick_random()
			finale.look = Wardrobe.look_of(pet.name)
			finale.which = number
			screen = finale
		_:
			var story := StoryScreen.new()
			story.pet = pet
			story.look = Wardrobe.look_of(pet.name)
			story.title = [tr("%s's story"), tr("%s, one fight to go"), tr("%s, the champion")][part - Scenes.Part.START] % pet.name
			story.lines = Scenes.pages(tr(pet.ending)) if part == Scenes.Part.ENDING else pet.get(Scenes.MARKS[part])
			story.last_button = "The end"
			screen = story
			music = "victory" if part == Scenes.Part.ENDING else "ladder"
	screen.connect("finished", _show_scenes)
	_show(screen)
	Sound.play_music(music)


func _show_backup() -> void:
	var screen := BackupScreen.new()
	screen.back_wanted.connect(show_start)
	_show(screen)


## The first lessons, and then an easy fight.
func _teach() -> void:
	var screen := FightScreen.new()
	screen.left = PETS[0]
	screen.right = PETS[1]
	screen.place = Location.YARD
	screen.computer_level = 0.0
	screen.is_practice = true
	screen.is_first_time = true
	screen.menu_wanted.connect(show_start)
	screen.first_fight_wanted.connect(_start.bind(PETS[0], PETS[1], 0, Location.home(PETS[0])))
	_show(screen)


## The first time, a cup opens with its story.
func _enter_cup(cup: Ladder.Cup) -> void:
	var climb := Ladder.open_climb(cup, _playable())
	if climb:
		var go_on := func() -> void:
			if climb.difficulty >= 0:
				PetSelect.chosen_level = climb.difficulty
			_climb(climb.pet, cup, PetSelect.chosen_level)
		_offer_to_go_on(Ladder.NAMES[cup], [climb.pet] as Array[PetData], tr("%s is waiting before fight %d of %d.") % [climb.pet.name, climb.step + 1, climb.fights],
			"Another pet", go_on, _pick_level.bind(PetSelect.Mode.TOURNAMENT, cup), show_start.bind(true))
		return
	var pick := _pick_level.bind(PetSelect.Mode.TOURNAMENT, cup)
	if Ladder.has_been("cup_story", Ladder.NAMES[cup]):
		pick.call()
		return
	_show_cup_story(cup, func() -> void:
		Ladder.remember("cup_story", Ladder.NAMES[cup])
		pick.call())


## Asks whether to go on with something that was left in the middle.
func _offer_to_go_on(title: String, pets: Array[PetData], about: String, other: String, go_on: Callable, start_new: Callable, back: Callable) -> void:
	var screen := ContinueScreen.new()
	screen.title = title
	screen.pets = pets
	screen.about = about
	screen.other = other
	screen.go_on_wanted.connect(go_on)
	screen.new_one_wanted.connect(start_new)
	screen.back_wanted.connect(back)
	_show(screen)
	Sound.play_music("ladder")


func _enter_rush() -> void:
	var rush := Rush.open_run(_playable())
	if rush == null:
		_pick_pets(PetSelect.Mode.RUSH)
		return
	_offer_to_go_on("Boss Rush", [rush.pet] as Array[PetData], tr("%s is waiting before fight %d of %d.") % [rush.pet.name, rush.step + 1, Rush.FIGHTS],
		"New rush", _start_rush.bind(rush), _pick_pets.bind(PetSelect.Mode.RUSH), show_start.bind(true))


## The Friends cup on this device.
func _enter_bracket() -> void:
	var bracket := Bracket.open_cup(_playable())
	if bracket == null:
		_show_bracket()
		return
	var next := bracket.next_pair()
	_offer_to_go_on("Friends cup", [next[0].pet, next[1].pet] as Array[PetData], tr("Next: %s against %s") % [next[0].title(), next[1].title()],
		"New cup", _show_bracket.bind(bracket), _show_bracket, _choose_cup if OnlineLink.is_possible() else show_start as Callable)


func _show_cup_story(cup: Ladder.Cup, then: Callable) -> void:
	var screen := CupStory.new()
	screen.cup = cup
	screen.pets = PETS
	screen.finished.connect(then)
	_show(screen)
	Sound.play_music("ladder")


## How tough, then who, then where.
func _pick_level(mode: PetSelect.Mode, cup := Ladder.Cup.BACKYARD) -> void:
	var screen := DifficultySelect.new()
	screen.back_wanted.connect(show_start.bind(mode == PetSelect.Mode.TOURNAMENT))
	screen.picked.connect(_pick_pets.bind(mode, cup))
	_show(screen)
	Sound.play_music("menu")


func _show_leaderboard(back: Callable) -> void:
	var screen := LeaderboardScreen.new()
	screen.back_wanted.connect(back)
	_show(screen)


## `is_settled` when the player comes back from the maps.
func _pick_pets(mode: PetSelect.Mode, cup := Ladder.Cup.BACKYARD, is_settled := false) -> void:
	# Somebody may still be waiting, when the player left right after winning.
	if _newcomers():
		_welcome(_pick_pets.bind(mode, cup))
		return
	var screen := PetSelect.new()
	screen.mode = mode
	screen.cup = cup
	screen.pets = PETS
	screen.hidden = HIDDEN + VISITORS + UNDEAD
	screen.boss = BANDIT
	if _invited_to:
		screen.go_text = "Join your friend!"
	screen.is_settled = is_settled
	screen.back_wanted.connect(_pick_level.bind(mode, cup) if mode in [PetSelect.Mode.TOURNAMENT, PetSelect.Mode.SINGLE]
		else show_start.bind(false, true) if mode == PetSelect.Mode.TRAINING else show_start as Callable)
	screen.dress_wanted.connect(_dress_up.bind(mode, cup))
	screen.lesson_wanted.connect(_teach)
	screen.picked.connect(func(left: PetData, right: PetData, level: int) -> void:
		# Not with an "if" on one line, which would forget that these are pets.
		var mates: Array[PetData] = []
		if PetSelect.is_tag:
			mates = screen.partners()
		var mate: PetData = mates[0] if mates else null
		if mode == PetSelect.Mode.TOURNAMENT:
			_remember_mate("%d/%s" % [cup, left.name], mate)
			_climb(left, cup, level)
		elif mode == PetSelect.Mode.ONLINE:
			_go_online(left)
		elif mode == PetSelect.Mode.RUSH:
			_remember_mate("rush", mate)
			_start_rush(Rush.new(left, PETS, _playable().filter(func(pet: PetData) -> bool: return pet in HIDDEN)))
		else:
			_pick_place(mode, left, right, level, mates))
	_show(screen)
	Sound.play_music("menu")


func _dress_up(pet: PetData, mode: PetSelect.Mode, cup: Ladder.Cup) -> void:
	var screen := DressScreen.new()
	screen.pet = pet
	screen.back_wanted.connect(_pick_pets.bind(mode, cup))
	_show(screen)


func _show_badges() -> void:
	var screen := BadgesScreen.new()
	screen.back_wanted.connect(show_start.bind(false, true))
	_show(screen)
	Sound.play_music("menu")


## Everyone's wardrobe in one place, from the Extras page.
func _show_closet() -> void:
	var screen := ClosetScreen.new()
	screen.pets = _playable()
	screen.back_wanted.connect(show_start.bind(false, true))
	screen.pet_chosen.connect(func(pet: PetData) -> void:
		var wardrobe := DressScreen.new()
		wardrobe.pet = pet
		wardrobe.back_wanted.connect(_show_closet)
		_show(wardrobe))
	_show(screen)
	Sound.play_music("menu")


## Counts wins by the pet on `side` towards new outfits. `then` runs first, and
## may count something else. The holidays also count fights that were lost.
func _reward(screen: FightScreen, side := 0, then := Callable()) -> void:
	screen.frames[side] = Wardrobe.frames()
	screen.match_won.connect(func(winner: int) -> void:
		var id := screen.left.name if side == 0 else screen.right.name
		var before := Wardrobe.open_names(id)
		Season.played()
		Badges.fought(screen.fight, side, screen.link != null)
		if winner == side:
			if then:
				then.call()
			Wardrobe.count_win(id)
		screen.goal = Wardrobe.next_prize(id)
		screen.prizes = Wardrobe.open_names(id).filter(func(what: String) -> bool: return what not in before))


## Who was picked as a partner for a tournament or a rush that may go on later.
func _remember_mate(key: String, mate: PetData) -> void:
	var saved := ConfigFile.new()
	saved.load(MATES_FILE)
	saved.set_value("partners", key, mate.name if mate else "")
	saved.save(MATES_FILE)


func _mate_of(key: String) -> PetData:
	var saved := ConfigFile.new()
	saved.load(MATES_FILE)
	var found := _named([saved.get_value("partners", key, "")])
	return found[0] if found else null


## A partner for a pet that the computer plays. The same `number` finds the same
## one again, for a rematch.
func _computer_mate(rival: PetData, number: int) -> PetData:
	var others := PETS.filter(func(pet: PetData) -> bool: return pet != rival)
	return others[absi(hash(rival.name) + number * 7) % others.size()]


## Makes a fight a tag team fight. With `is_duel` a second person plays the
## pets on the right, or else the computer does.
func _team_up(screen: FightScreen, left_mate: PetData, right_mate: PetData, is_duel := false) -> void:
	screen.partners = [_dressed(left_mate, screen.right), _dressed(right_mate, screen.left)]
	screen.partner_looks = [Wardrobe.look_of(left_mate.name), Wardrobe.look_of(right_mate.name) if is_duel else Vector2i.ZERO]
	screen.computer_run = [false, not is_duel, false, not is_duel]


func _pick_place(mode: PetSelect.Mode, left: PetData, right: PetData, level: int, mates: Array[PetData] = []) -> void:
	var screen := PlaceSelect.new()
	screen.rival = right
	screen.back_wanted.connect(_pick_pets.bind(mode, Ladder.Cup.BACKYARD, true))
	screen.picked.connect(func(place: int) -> void:
		var rival := right if right else _surprise(left)
		if place == Location.RIVALS_HOME:
			place = Location.home(rival)
		var both: Array[PetData] = []
		if mates:
			both = [mates[0], mates[1] if mates[1] else _surprise(rival)]
		if mode == PetSelect.Mode.TRAINING:
			_practise(left, rival, place, both)
		else:
			_start(left, rival, -1 if mode == PetSelect.Mode.DUEL else level, place, false, both))
	_show(screen)


## Pets that were unlocked but haven't come out of hiding yet.
func _newcomers() -> Array[PetData]:
	return (HIDDEN + VISITORS).filter(func(pet: PetData) -> bool:
		if Season.is_visitor(pet.name) and not (Season.is_on() and Ladder.has_been("beaten", pet.name)):
			return false
		return Ladder.wins_missing(pet.name) == 0 and not Ladder.has_been("met", pet.name))


## Visits the newcomers at home, one after the other, and then goes on. `visitor`
## is the pet that has just won, if there is one.
func _welcome(then: Callable, visitor: PetData = null) -> void:
	var waiting := _newcomers()
	if waiting.is_empty():
		then.call()
		return
	var pet := waiting[-1] # Bandit, who is no surprise, comes last.
	var cup := Ladder.Cup.GRAND if pet.name == Ladder.GRAND_PRIZE else Ladder.Cup.HOLIDAY if Season.is_visitor(pet.name) else Ladder.Cup.BACKYARD
	var champion := Ladder.champion(Ladder.FILES[cup])
	var screen := UnlockScreen.new()
	screen.newcomer = pet
	screen.winner = PETS[0]
	for other in PETS + HIDDEN + VISITORS + UNDEAD:
		if other.name == champion and other != pet:
			screen.winner = other
	if visitor and visitor != pet:
		screen.winner = visitor
	screen.finished.connect(func() -> void:
		Ladder.remember("met", pet.name)
		_welcome(then, visitor))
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
	_set_online_mate(PetSelect.chosen[2])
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
	screen.leaderboard_wanted.connect(func() -> void:
		_hang_up()
		_show_leaderboard(_go_online.bind(pet)))
	screen.warm_up_wanted.connect(_warm_up.bind(pet))
	_show(screen)


## Tag team online takes a partner from both players.
func _set_online_mate(index: int) -> void:
	var everyone := PETS + HIDDEN + VISITORS + UNDEAD
	var mate: PetData = everyone[index] if PetSelect.is_tag and index >= 0 and index < everyone.size() else null
	_link.partner = mate.name if mate else ""
	_link.partner_look = Wardrobe.look_of(mate.name) if mate else Vector2i.ZERO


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
	if _link and _link.partner:
		var mate := _named([_link.partner])
		if mate:
			_team_up(screen, mate[0], _surprise(rival))
	screen.menu_wanted.connect(show_start)
	screen.rematch_wanted.connect(_warm_up.bind(pet))
	_reward(screen)
	_show(screen)


## Both devices get here with the same names, seed and delay, and have to come
## up with exactly the same fight.
func _start_online(names: Array[String], seed_value: int, delay: int) -> void:
	var pair := _named(names)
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
	screen.frames = _link.frames.duplicate()
	var mates := _named(_link.partners)
	if mates.size() == 2:
		screen.partners = [_dressed(mates[0], pair[1], seed_value % 2), _dressed(mates[1], pair[0], seed_value % 2)]
		screen.partner_looks = _link.partner_looks
	if _screen is FightScreen and (_screen as FightScreen).lockstep == null:
		Sound.play(preload("res://sounds/bell.wav"), 1.2)
		screen.note = tr("Rival found: %s!") % _link.their_name
	if _link.partner and mates.size() != 2:
		screen.note = "Tag team starts when you both turn it on."
	screen.players = [Rivals.my_name(), _link.their_name]
	if _link.side == 1:
		screen.players.reverse()
	var id := _link.their_id
	var who := _link.their_name
	screen.is_cup_fight = _link.is_cup
	screen.settled.connect(func(has_won: bool) -> void:
		Rivals.count(id, who, has_won)
		if id:
			screen.standing = tr("You against %s: %s") % [who, Rivals.in_words(Rivals.against(id))])
	_reward(screen, _link.side)
	screen.menu_wanted.connect(show_start)
	if _link.is_cup:
		var fight := _cup.my_fight()
		_add_onlookers(screen, fight)
		if _link.side == 0 and fight:
			_link.tell_sidelines(_show_of(names, _link.looks, _link.frames, fight, seed_value, delay, _link.surprises, seed_value / 2 % 2))
		var side := _link.side
		screen.settled.connect(func(has_won: bool) -> void:
			if _cup and fight:
				_cup.report(fight.round, fight.at, side if has_won else 1 - side))
		screen.climb_wanted.connect(_show_online_cup)
	screen.rematch_wanted.connect(_link.ask_again)
	screen.other_pet_wanted.connect(_change_pet.bind(screen))
	_show(screen)
	screen.create_tween().tween_property(screen, "note", "", 0.0).set_delay(6.0)


## Picks another pet for a rematch, on top of the fight that has just ended.
func _change_pet(screen: FightScreen) -> void:
	screen.show_result(false)
	var picker := _pick_on_top(screen, _link.pet, "Rematch!", func(pet: PetData) -> void:
		_link.pet = pet.name
		_link.look = Wardrobe.look_of(pet.name)
		if not _link.is_cup:
			_set_online_mate(PetSelect.chosen[2])
		screen.show_result(true)
		screen.ask_for_rematch())
	picker.back_wanted.connect(screen.show_result.bind(true))
	# The rival may leave, or be quicker.
	_link.lost.connect(picker.leave)
	_link.rematch_asked.connect(picker.show_rival_ready)
	if _link.is_rival_ready():
		picker.show_rival_ready()


## The page with all pets, on top of a screen that stays where it is.
func _pick_on_top(screen: Node, current: String, go_text: String, then: Callable) -> PetSelect:
	var picker := PetSelect.new()
	_picker = picker
	picker.mode = PetSelect.Mode.ONLINE
	picker.go_text = go_text
	picker.pets = PETS
	picker.hidden = HIDDEN + VISITORS + UNDEAD
	picker.boss = BANDIT
	picker.layer = 5
	var everyone := PETS + HIDDEN + VISITORS + UNDEAD
	for i in everyone.size():
		if everyone[i].name == current:
			PetSelect.chosen[0] = i
	picker.back_wanted.connect(picker.queue_free)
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
		picker.queue_free()
		then.call(pet))
	screen.add_child(picker)
	return picker


## A Friends cup takes place on one device or on many.
func _choose_cup() -> void:
	if not OnlineLink.is_possible():
		_enter_bracket()
		return
	var screen := OnlineScreen.new()
	screen.is_for_cup = true
	screen.back_wanted.connect(show_start)
	screen.one_device_wanted.connect(_enter_bracket)
	screen.cup_wanted.connect(func(code: String) -> void: _enter_online_cup(code, true))
	_show(screen)


## Joins the cup with this code, or opens one. Without either, goes back to
## the cup that this player is still in.
func _enter_online_cup(code := "", is_new := false) -> void:
	if Rivals.my_name() == "":
		_ask_name(_enter_online_cup.bind(code, is_new), show_start)
		return
	_cup = CupLink.new()
	add_child(_cup)
	var mine := CupLink.open_cup_of_mine()
	var pet: PetData = _playable()[0]
	for other in _playable():
		if other.name == mine.get("pet") or not mine and PetSelect.chosen[0] >= 0 and other == (PETS + HIDDEN + VISITORS + UNDEAD)[PetSelect.chosen[0]]:
			pet = other
	_cup.pet = pet.name
	_cup.look = Wardrobe.look_of(pet.name)
	if code:
		_cup.join(code)
	elif is_new:
		_cup.open()
	else:
		_cup.come_back()
	_show_online_cup()
	Sound.play_music("ladder")


func _show_online_cup() -> void:
	_hang_up()
	var screen := CupScreen.new()
	screen.link = _cup
	screen.pets = _playable()
	screen.all_pets = PETS + HIDDEN + VISITORS + UNDEAD
	screen.leave_wanted.connect(show_start)
	screen.my_fight_wanted.connect(_start_cup_fight)
	screen.pet_wanted.connect(func() -> void:
		_pick_on_top(screen, _cup.pet, "Take this one", func(pet: PetData) -> void:
			_cup.pet = pet.name
			_cup.look = Wardrobe.look_of(pet.name)
			_cup.introduce()))
	screen.watch_wanted.connect(_watch)
	_hang_up_tag()
	if not _cup.changed.is_connected(_check_cup_call):
		_cup.changed.connect(_check_cup_call)
		_cup.changed.connect(_look_on)
	_show(screen)
	_look_on()
	# Time to see who has got how far.
	await get_tree().create_timer(BRACKET_SECONDS).timeout
	if is_instance_valid(screen):
		screen.set_meta("seen", true)
		_look_on()


## The rival may have given up while this player was waiting for them.
func _check_cup_call() -> void:
	var screen := _screen as CupScreen
	if screen and screen.is_calling and _link and _link.get_meta("room", "") != _cup.my_fight().get("room", ""):
		_hang_up()
		screen.is_calling = false
		screen.refresh()
	elif screen and screen.is_calling and _tag and (_tag.is_closed or _tag.room != _cup.my_fight().get("room", "")):
		_hang_up_tag()
		screen.is_calling = false
		screen.refresh()


## Goes to the sidelines while others in the cup fight.
func _look_on() -> void:
	if _cup == null:
		return
	var fight := _cup.fight_now()
	var screen := _screen as FightScreen
	if screen and screen.watched:
		screen.is_outdated = fight.get("room") != screen.watched.room
		return
	if _screen is not CupScreen:
		return
	if fight.is_empty() or fight.side >= 0 or not fight.room:
		_look_away()
	elif _watcher == null or _watcher.room != fight.room:
		_look_away()
		_watcher = ShowWatcher.new()
		_watcher.room = fight.room
		_watcher.set_meta("fight", fight)
		_watcher.began.connect(_look_on)
		add_child(_watcher)
	elif _watcher.is_closed and _watcher.frame > 0:
		pass # Seen, or as much of it as there was.
	elif _watcher.has_meta("skipped"):
		if not (_screen as CupScreen).has_looked_away:
			(_screen as CupScreen).has_looked_away = true
			(_screen as CupScreen).refresh()
	elif _watcher.show and _screen.has_meta("seen"):
		_watch()


func _look_away() -> void:
	if _watcher:
		_watcher.hang_up()
		_watcher = null
	if _sender:
		_sender.hang_up()
		_sender = null


## Somebody else's fight, from the sidelines.
func _watch() -> void:
	if _watcher == null or _watcher.show.is_empty():
		return
	_watcher.remove_meta("skipped")
	_watcher.frame = 0
	var show := _watcher.show
	var pair := _named(show.pets)
	if pair.size() < 2:
		return
	var seed_value := int(show.seed)
	var screen := FightScreen.new()
	screen.left = _dressed(pair[0], pair[1], seed_value % 2)
	screen.right = _dressed(pair[1], pair[0], seed_value % 2)
	screen.place = Location.home(pair[clampi(int(show.home), 0, 1)])
	screen.watched = _watcher
	screen.lockstep_seed = seed_value
	screen.is_cup_fight = true
	screen.players.clear()
	for side in 2:
		screen.looks[side] = Wardrobe.checked(Vector2i(int(show.looks[side][0]), int(show.looks[side][1])))
		screen.frames[side] = Wardrobe.checked_frames(Vector2i(int(show.frames[side][0]), int(show.frames[side][1])))
		var person := int(show.people[side])
		var is_person: bool = person >= 0 and person < _cup.cup.people.size()
		screen.players.append(Rivals.shown(_cup.cup.people[person].name) if is_person else tr("Computer"))
	if show.has("partners"):
		var partners := _named(show.partners)
		if partners.size() < 2:
			return
		screen.partners = [_dressed(partners[0], pair[1], seed_value % 2), _dressed(partners[1], pair[0], seed_value % 2)]
		for i in 4:
			var person := int(show.people[i] if i < 2 else show.partner_people[i - 2])
			var is_known: bool = person >= 0 and person < _cup.cup.people.size()
			screen.member_names.append(Rivals.shown(_cup.cup.people[person].name) if is_known else tr("Computer"))
		for side in 2:
			screen.partner_looks[side] = Wardrobe.checked(Vector2i(int(show.partner_looks[side][0]), int(show.partner_looks[side][1])))
	_add_onlookers(screen, _watcher.get_meta("fight"))
	screen.climb_wanted.connect(_show_online_cup)
	screen.menu_wanted.connect(show_start)
	_show(screen)
	_look_on()
	screen.note = "You're watching"


## What the sidelines need to know to see the same fight. `home` is the side
## whose place it is, and `yard` says whether there are surprises.
func _show_of(names: Array[String], looks: Array[Vector2i], frames: Array[Vector2i], fight: Dictionary, seed_value: int, delay: int, yard: bool, home: int) -> Dictionary:
	var people := [int(_cup.cup.you), int(fight.rival.person)]
	if fight.is_shared and fight.side == 1:
		people.reverse()
	var pairs := func(both: Array[Vector2i]) -> Array: return both.map(func(one: Vector2i) -> Array: return [one.x, one.y])
	return {
		"t": "show", "pets": names, "looks": pairs.call(looks), "frames": pairs.call(frames), "people": people,
		"seed": seed_value, "delay": delay, "yard": yard, "home": home,
	}


## Everybody else's pets see the fight, too.
func _add_onlookers(screen: FightScreen, fight: Dictionary) -> void:
	if fight.is_empty():
		return
	for one in _cup.onlookers(fight.entrants):
		var pet := _named([str(one.pet)])
		if pet.is_empty():
			continue
		var person := int(one.person)
		screen.watchers.append(pet[0])
		screen.watcher_looks.append(Wardrobe.checked(Vector2i(int(one.look[0]), int(one.look[1]))))
		screen.watcher_names.append(Rivals.shown(_cup.cup.people[person].name) if person >= 0 else "")


func _named(names: Array) -> Array[PetData]:
	var result: Array[PetData] = []
	for id: Variant in names:
		for pet in PETS + HIDDEN + VISITORS + UNDEAD:
			if pet.name == str(id):
				result.append(pet)
	return result


func _start_cup_fight(fight: Dictionary) -> void:
	if fight.team:
		if fight.is_shared:
			_call_tag_team(fight)
		else:
			_start_own_tag_team(fight)
		return
	if fight.is_shared:
		_call_cup_rival(fight)
		return
	var pet := _named([_cup.pet])[0]
	var known := _named([str(fight.rival.pet)])
	var rival := known[0] if known else PETS[0]
	var seed_value := randi() % 1000000
	var screen := FightScreen.new()
	screen.left = _dressed(pet, rival, seed_value % 2)
	screen.right = _dressed(rival, pet, seed_value % 2)
	screen.lockstep_seed = seed_value
	screen.frames = [Wardrobe.frames(), Vector2i.ZERO]
	_look_away()
	_sender = ShowSender.new()
	_sender.room = fight.room
	_sender.me = _cup.me
	_sender.show = _show_of([pet.name, rival.name], [_cup.look, Vector2i.ZERO], screen.frames, fight, seed_value, 0, Sound.surprises, 1)
	add_child(_sender)
	screen.sender = _sender
	_add_onlookers(screen, fight)
	screen.looks = [_cup.look, Vector2i.ZERO]
	screen.place = Location.home(rival)
	screen.computer_level = float(_cup.cup.level)
	screen.is_cup_fight = true
	screen.next_button = "Back to the cup"
	screen.match_won.connect(func(winner: int) -> void:
		_cup.report(fight.round, fight.at, fight.side if winner == 0 else 1 - fight.side))
	_reward(screen)
	screen.climb_wanted.connect(_show_online_cup)
	screen.menu_wanted.connect(show_start)
	_show(screen)


## Both players go to the room that the server has set aside for them.
func _call_cup_rival(fight: Dictionary) -> void:
	_hang_up()
	_link = OnlineLink.new()
	_link.pet = _cup.pet
	_link.look = _cup.look
	_link.set_meta("room", fight.room)
	add_child(_link)
	_link.match_ready.connect(_start_online)
	var link := _link
	_link.lost.connect(func(_reason: String) -> void:
		# Try again, unless the fight had begun or the cup has gone on without it.
		await get_tree().create_timer(2.0).timeout
		if is_instance_valid(link) and link == _link and _screen is CupScreen and _cup and _cup.my_fight().get("room") == fight.room:
			_call_cup_rival(fight))
	_link.enter_room(fight.room, fight.side == 0, _cup.me, _cup.code)


func _hang_up_tag() -> void:
	if _tag:
		_tag.hang_up()
		_tag = null


## A tag team fight with other people in it: everybody meets on one line.
func _call_tag_team(fight: Dictionary) -> void:
	_look_away()
	_hang_up_tag()
	_tag = TagLine.new()
	_tag.room = fight.room
	_tag.me = _cup.me
	_tag.seat = fight.seat
	for seat in 4:
		var entry: Dictionary = _cup.cup.entrants[fight.entrants[seat % 2]]
		var person := int((entry if seat < 2 else entry.partner).person)
		if person >= 0 and not _cup.cup.people[person].get("hasLeft", false):
			_tag.people.append(seat)
	_tag.began.connect(_start_tag_team.bind(fight))
	add_child(_tag)


## The four of a tag team fight, in the order of the seats.
func _tag_screen(fight: Dictionary, seed_value: int, order: Array[int]) -> FightScreen:
	var entries: Array[Dictionary] = []
	for seat in order:
		var entry: Dictionary = _cup.cup.entrants[fight.entrants[seat % 2]]
		entries.append(entry if seat < 2 else entry.partner)
	var fighters: Array[PetData] = []
	for entry in entries:
		var known := _named([str(entry.pet)])
		fighters.append(known[0] if known else PETS[0])
	var screen := FightScreen.new()
	screen.left = _dressed(fighters[0], fighters[1], seed_value % 2)
	screen.right = _dressed(fighters[1], fighters[0], seed_value % 2)
	screen.partners = [_dressed(fighters[2], fighters[1], seed_value % 2), _dressed(fighters[3], fighters[0], seed_value % 2)]
	for i in 4:
		var person := int(entries[i].person)
		var look := Wardrobe.checked(Vector2i(int(entries[i].look[0]), int(entries[i].look[1])))
		if i < 2:
			screen.looks[i] = look
		else:
			screen.partner_looks[i - 2] = look
		screen.member_names.append(Rivals.shown(_cup.cup.people[person].name) if person >= 0 else tr("Computer"))
	screen.players = screen.member_names.slice(0, 2)
	screen.lockstep_seed = seed_value
	screen.computer_level = float(_cup.cup.level)
	screen.is_cup_fight = true
	screen.next_button = "Back to the cup"
	screen.place = Location.home(fighters[1])
	_add_onlookers(screen, fight)
	screen.climb_wanted.connect(_show_online_cup)
	screen.menu_wanted.connect(show_start)
	return screen


## What the sidelines need to know about the same fight.
func _tag_show(screen: FightScreen, fight: Dictionary, order: Array[int], delay: int, yard: bool) -> Dictionary:
	var people: Array[int] = []
	for seat in order:
		var entry: Dictionary = _cup.cup.entrants[fight.entrants[seat % 2]]
		people.append(int((entry if seat < 2 else entry.partner).person))
	var pairs := func(both: Array[Vector2i]) -> Array: return both.map(func(one: Vector2i) -> Array: return [one.x, one.y])
	var frames: Array[Vector2i] = [Vector2i.ZERO, Vector2i.ZERO]
	return {
		"t": "show", "pets": [screen.left.name, screen.right.name], "looks": pairs.call(screen.looks), "frames": pairs.call(frames),
		"people": people.slice(0, 2), "partners": [screen.partners[0].name, screen.partners[1].name],
		"partner_looks": pairs.call(screen.partner_looks), "partner_people": people.slice(2, 4),
		"seed": screen.lockstep_seed, "delay": delay, "yard": yard, "home": 1,
	}


func _start_tag_team(fight: Dictionary) -> void:
	if _tag == null or _cup == null or _cup.my_fight().get("room") != fight.room:
		return
	var order: Array[int] = [0, 1, 2, 3]
	var screen := _tag_screen(fight, _tag.go.seed, order)
	screen.tag_line = _tag
	# The first of the players shows the fight to everybody else.
	var here := _tag.people.filter(func(seat: int) -> bool: return seat not in _tag.gone)
	if here and here.min() == _tag.seat:
		_sender = ShowSender.new()
		_sender.room = fight.room
		_sender.me = _cup.me
		_sender.show = _tag_show(screen, fight, order, 0, _tag.go.yard)
		add_child(_sender)
		screen.sender = _sender
	var side: int = fight.side
	screen.match_won.connect(func(winner: int) -> void:
		if winner == side:
			Badges.count("tag")
		_cup.report(fight.round, fight.at, winner))
	_show(screen)


## Nobody else is in this one, so it needs no line. This player's team is on the
## left, with their own pet first or waiting.
func _start_own_tag_team(fight: Dictionary) -> void:
	var side: int = fight.side
	var order: Array[int] = [side, 1 - side, side + 2, 3 - side]
	var seed_value := randi() % 1000000
	var screen := _tag_screen(fight, seed_value, order)
	for seat in order:
		screen.computer_run.append(seat != fight.seat)
	_look_away()
	_sender = ShowSender.new()
	_sender.room = fight.room
	_sender.me = _cup.me
	_sender.show = _tag_show(screen, fight, order, 0, Sound.surprises)
	add_child(_sender)
	screen.sender = _sender
	screen.match_won.connect(func(winner: int) -> void:
		if winner == 0:
			Badges.count("tag")
		_cup.report(fight.round, fight.at, side if winner == 0 else 1 - side))
	_show(screen)


func _hang_up() -> void:
	if _link:
		_link.hang_up()
		_link = null


## Goes on with this pet's climb, or starts one.
func _climb(pet: PetData, cup: Ladder.Cup, difficulty: int) -> void:
	var ladder := Ladder.new(pet, PETS, BANDIT, cup, HIDDEN + VISITORS + UNDEAD)
	ladder.load_progress()
	ladder.difficulty = difficulty
	if ladder.step == 0 and _tell_story(ladder, "story_start", tr("%s's story"), "Climb!", _show_ladder.bind(ladder)):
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
	if (ladder.is_finished() or ladder.cup == Ladder.Cup.HOLIDAY) and _newcomers():
		_welcome(_show_ladder.bind(ladder, just_won), ladder.pet)
		return
	if ladder.is_final() and _tell_story(ladder, "story_middle", tr("%s, one fight to go"), "To the last one!", _show_ladder.bind(ladder, just_won)):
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
	var mate := _mate_of("%d/%s" % [ladder.cup, ladder.pet.name])
	if mate:
		_team_up(screen, mate, _computer_mate(ladder.rival(), ladder.step))
	screen.match_won.connect(func(winner: int) -> void:
		if winner != 0:
			ladder.record(false))
	_reward(screen, 0, ladder.record.bind(true))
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
	return PETS + (HIDDEN + VISITORS + UNDEAD).filter(func(pet: PetData) -> bool: return Ladder.has_joined(pet.name))


## Any pet but this one.
func _surprise(pet: PetData) -> PetData:
	return _playable().filter(func(other: PetData) -> bool: return other != pet).pick_random()


## `level` is -1 when a second person plays the pet on the right.
func _start(left: PetData, right: PetData, level: int, place: int, is_rematch := false, mates: Array[PetData] = []) -> void:
	var screen := FightScreen.new()
	screen.left = _dressed(left, right)
	screen.right = _dressed(right, left)
	screen.place = place
	screen.has_introductions = not is_rematch
	screen.computer_level = level
	screen.looks = [Wardrobe.look_of(left.name), Wardrobe.look_of(right.name) if level < 0 else Vector2i.ZERO]
	if level >= 0:
		_reward(screen)
	else:
		screen.frames = [Wardrobe.frames(), Wardrobe.frames()]
		screen.match_won.connect(func(_winner: int) -> void: Season.played())
	if mates:
		_team_up(screen, mates[0], mates[1], level < 0)
	screen.menu_wanted.connect(show_start)
	screen.rematch_wanted.connect(_start.bind(left, right, level, place, true, mates))
	screen.other_pet_wanted.connect(_pick_pets.bind(PetSelect.Mode.DUEL if level < 0 else PetSelect.Mode.SINGLE))
	screen.can_change_pets = true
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
	if screen.right != rival:
		screen.right.life = Ladder.BOSS_LIFE
	screen.looks = [Wardrobe.look_of(rush.pet.name), Vector2i.ZERO]
	screen.place = Location.home(rival)
	screen.has_introductions = false
	screen.computer_level = rush.level()
	screen.rounds_to_win = 1
	screen.life_left = rush.life
	var mate := _mate_of("rush")
	if mate:
		_team_up(screen, mate, _computer_mate(rival, rush.step))
	screen.music = "boss"
	screen.opening = tr("%d of %d: %s") % [rush.step + 1, Rush.FIGHTS, rival.name]
	screen.next_button = "Finish" if rush.is_final() else "Next one!"
	screen.end_titles = [
		tr("%s beat them all!") % rush.pet.name if rush.is_final() else tr("%s is out! %d to go") % [rival.name, Rush.FIGHTS - rush.step - 1],
		tr("%s ends the rush. You beat %d.") % [rival.name, rush.step],
	]
	_reward(screen, 0, func() -> void: rush.win(screen.fight.side_share(0)))
	screen.match_won.connect(func(winner: int) -> void:
		if winner != 0:
			rush.lose())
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
	screen.daily = Daily.for_today(PETS, VISITORS)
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
	if PetSelect.is_tag:
		var mate := _computer_mate(daily.pet, daily.rival.name.length())
		if mate == daily.rival:
			mate = _computer_mate(daily.pet, daily.rival.name.length() + 1)
		_team_up(screen, mate, _computer_mate(daily.rival, daily.pet.name.length()))
	screen.has_introductions = false
	screen.opening = daily.title if daily.note else Twist.TITLES[daily.twist]
	screen.next_button = "Go on"
	screen.end_titles = ["Challenge won!", tr("%s wins this one.") % daily.rival.name]
	_reward(screen, 0, Daily.win)
	screen.climb_wanted.connect(_show_daily)
	screen.rematch_wanted.connect(_start_daily.bind(daily))
	screen.menu_wanted.connect(show_start)
	_show(screen)


func _practise(pet: PetData, rival: PetData, place: int, mates: Array[PetData] = []) -> void:
	var screen := FightScreen.new()
	screen.left = pet
	screen.right = rival
	screen.looks = [Wardrobe.look_of(pet.name), Vector2i.ZERO]
	screen.computer_level = 0.0
	screen.is_practice = true
	screen.place = place
	if mates:
		_team_up(screen, mates[0], mates[1])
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
	var is_swapped := pair[1].has_person() and not pair[0].has_person()
	if is_swapped:
		pair.reverse()
	var screen := FightScreen.new()
	screen.left = _dressed(pair[0].pet, pair[1].pet)
	screen.right = _dressed(pair[1].pet, pair[0].pet)
	screen.computer_level = -1.0 if pair[1].has_person() else bracket.level
	if pair[0].partner:
		screen.partners = [_dressed(pair[0].partner, pair[1].pet), _dressed(pair[1].partner, pair[0].pet)]
		var computer := tr("Computer")
		for who: String in [pair[0].player, pair[1].player, pair[0].partner_player, pair[1].partner_player]:
			screen.computer_run.append(who == "")
			screen.member_names.append(who if who else computer)
		screen.players = screen.member_names.slice(0, 2)
	elif pair[1].has_person():
		screen.players = [pair[0].player, pair[1].player]
	screen.place = bracket.place()
	screen.next_button = "Go on"
	if bracket.is_final():
		screen.music = "boss"
	for entrant in bracket.beaten():
		screen.watchers.append(entrant.pet)
		if entrant.partner:
			screen.watchers.append(entrant.partner)
	screen.match_won.connect(func(winner: int) -> void:
		if pair[0].partner and pair[winner].has_person():
			Badges.count("tag")
		bracket.record(1 - winner if is_swapped else winner)
		bracket.save())
	screen.climb_wanted.connect(_show_bracket.bind(bracket))
	screen.menu_wanted.connect(show_start)
	_show(screen)


func _show(screen: Node) -> void:
	get_tree().paused = false
	if _screen:
		_screen.queue_free()
	_screen = screen
	add_child(screen)
