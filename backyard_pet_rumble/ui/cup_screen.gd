class_name CupScreen
extends BracketScreen
## An online Friends cup: who is here, and then the bracket between fights.
## Everybody sees the same one, on their own device.

## This player's fight can begin. See CupLink.my_fight().
signal my_fight_wanted(fight: Dictionary)
## Somebody else's fight can be seen. See CupLink.fight_now().
signal watch_wanted
signal pet_wanted
signal leave_wanted

const MOST := 8
## Seconds to look at the bracket before the next fight starts by itself.
const LOOK_SECONDS := 8.0
const SURE := "Really leave?"

var link: CupLink
var all_pets: Array[PetData] = []
## Set once the player waits for the rival's game to answer.
var is_calling := false
## The player came back here in the middle of a fight, and may watch it again.
var has_looked_away := false

var _countdown := -1.0
var _go: Button
var _leave: Button
var _invite: Button


func _ready() -> void:
	_build(Location.PORCH)
	link.changed.connect(refresh)
	link.lost.connect(_show_problem)
	refresh()


func _process(delta: float) -> void:
	if _countdown < 0.0 or is_calling or not is_instance_valid(_go):
		return
	_countdown -= delta
	_go.text = tr("Fight! (%d)") % ceili(maxf(_countdown, 0.0))
	if _countdown < 0.0:
		_begin()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()


## Asks first. Leaving means losing.
func go_back() -> void:
	if is_instance_valid(_leave) and _leave.text != SURE and link.cup:
		_leave.text = SURE
	else:
		leave_wanted.emit()


func refresh() -> void:
	_clear()
	_go = null
	match link.cup.get("phase", ""):
		"lobby":
			_countdown = -1.0
			is_calling = false
			_show_lobby()
		"on", "done":
			_show_fights()
		_:
			_add_label("Calling the server...", 48, Style.SUN, Rect2(0, 300, 1280, 70))
			_add_buttons([_make_leave("Cancel")])


func _make_leave(text: String) -> Button:
	_leave = Style.button(text, Style.PAPER, 26)
	_leave.pressed.connect(go_back)
	return _leave


func _show_lobby() -> void:
	_add_label("Friends cup", 52, Style.SUN, Rect2(0, 6, 1280, 66))
	var code := PanelContainer.new()
	code.add_theme_stylebox_override("panel", Style.box(Style.PAPER, 22, 5))
	code.add_child(Style.label("  ".join(link.code.split("")), 60, Style.HEAVY))
	code.position = Vector2(56, 82)
	_scene.add_child(code)
	_invite = Style.button("Invite friends", Style.HEAVY, 32)
	_invite.position = Vector2(470, 94)
	_invite.pressed.connect(func() -> void:
		if not Invite.share("c" + link.code, OnlineLink.server()):
			_invite.text = "Copied! Now paste it")
	_scene.add_child(_invite)
	var note := "You can leave the game to send the code. The cup stays open for an hour." if link.is_host else "The cup starts when the host says so."
	if team_count:
		note = "Each column is a team. Tap Change team to move."
	var about := Style.label(link.trouble if link.trouble else note, 24, Style.PAPER, 12)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	about.position = Vector2(850, 90)
	about.size = Vector2(390, 90)
	_scene.add_child(about)
	var grid := GridContainer.new()
	var people: Array = link.cup.people
	var team_count := int(link.cup.get("teams", 0))
	grid.columns = team_count if team_count else 4
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 12)
	grid.position = Vector2(56, 196)
	_scene.add_child(grid)
	# With teams, each column is one: who is in it, or the computer.
	var places: Array[int] = []
	if team_count:
		for slot in team_count * 2:
			var in_team := range(people.size()).filter(func(i: int) -> bool: return int(people[i].get("team", 0)) == slot % team_count)
			places.append(in_team[slot / team_count] if slot / team_count < in_team.size() else -1)
	else:
		places.assign(range(MOST))
	for i in places:
		var is_there := i >= 0 and i < people.size()
		var pet := _find(people[i].get("pet", "")) if is_there else null
		var card := Style.card(Vector2(278, 180), 26)
		card.focus_mode = Control.FOCUS_NONE
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var is_me := i == int(link.cup.you)
		Style.mark(card, is_me, pet.color.lightened(0.45) if pet else Color(Style.PAPER, 0.35))
		(card.get_node("Picture") as TextureRect).texture = pet.portrait if pet else null
		var title := card.get_node("Title") as Label
		title.text = ("%s (%s)" % [Rivals.shown(people[i].name), tr("you") if is_me else pet.name if pet else ""]) if is_there else "Computer" if team_count else "Free place"
		card.modulate.a = 1.0 if is_there and people[i].here else 0.55
		grid.add_child(card)
	var buttons: Array[Button] = []
	# What has to do with teams has a row of its own.
	var about_teams: Array[Button] = []
	if link.is_host:
		var start := Style.button("Start the cup", Style.HEAVY, 34)
		start.disabled = people.size() < 2
		start.modulate.a = 0.5 if start.disabled else 1.0
		start.pressed.connect(func() -> void:
			var taken := people.map(func(person: Dictionary) -> String: return person.pet)
			var bots := pets.filter(func(pet: PetData) -> bool: return pet.name not in taken).map(func(pet: PetData) -> String: return pet.name)
			bots.shuffle()
			link.start(bots.slice(0, 7), size))
		var tag := Style.button("Tag team: on" if team_count else "Tag team: off", Style.SPECIAL if team_count else Style.PAPER, 26)
		tag.pressed.connect(func() -> void: link.set_teams(0 if team_count else 4 if people.size() > 4 else 2))
		about_teams.append(tag)
		buttons.append(start)
		if team_count and people.size() <= 4:
			var sides := Style.button(tr("%d teams") % team_count, Style.SUN, 26)
			sides.pressed.connect(func() -> void: link.set_teams(6 - team_count))
			about_teams.append(sides)
		elif not team_count and people.size() <= 4:
			var count := Style.button(tr("%d pets") % size, Style.SUN, 26)
			count.pressed.connect(func() -> void:
				size = 12 - size
				refresh())
			buttons.append(count)
		var level := int(link.cup.level)
		var strength := Style.button(tr("Computer: %s") % tr(PetSelect.LEVEL_NAMES[level]), Style.PAPER, 26)
		strength.pressed.connect(func() -> void: link.set_level((level + 1) % 3))
		buttons.append(strength)
	if team_count:
		var move := Style.button("Change team", Style.SUN, 26)
		move.pressed.connect(link.change_team)
		about_teams.append(move)
	var change := Style.button("Change pet", Style.SUN, 26)
	change.pressed.connect(pet_wanted.emit)
	buttons.append(change)
	buttons.append(_make_leave("Close the cup" if link.is_host else "Leave"))
	_add_buttons(buttons)
	if about_teams:
		_add_buttons(about_teams, 570.0)
	buttons[0].grab_focus()


func _show_fights() -> void:
	# Only the first round is needed to know where everything goes.
	var entrants: Array[Bracket.Entrant] = []
	for one: Dictionary in link.cup.entrants:
		var entrant := Bracket.Entrant.new(_pet_of(one), _player_of(one))
		if one.get("partner") is Dictionary:
			entrant.join(_pet_of(one.partner), _player_of(one.partner))
		entrants.append(entrant)
	bracket = Bracket.new(entrants)
	var lines := Control.new()
	lines.set_anchors_preset(Control.PRESET_FULL_RECT)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.draw.connect(_draw_lines.bind(lines))
	_scene.add_child(lines)
	var rounds: Array = link.cup.rounds
	var mine := link.my_fight()
	var next := link.fight_now()
	for i in rounds.size():
		for at in rounds[i].size():
			var index := int(rounds[i][at])
			if index < 0:
				continue
			var after := int(rounds[i + 1][at / 2]) if i + 1 < rounds.size() else -1
			var is_next: bool = next and next.round == i and next.at == at / 2
			_add_entrant(entrants[index], _spot(i, at), is_next, after >= 0)
	var is_done: bool = link.cup.phase == "done"
	var winner := entrants[int(rounds[-1][0])] if is_done else null
	_add_label(tr("%s wins the cup!") % winner.title() if winner else "Friends cup", 54, Style.SUN, Rect2(0, 10, 1280, 70))
	var note := "Waiting for the next fight..."
	var buttons: Array[Button] = []
	if is_done:
		note = "" if link.is_host else "The host can start another cup."
		if link.is_host:
			var again := Style.button("Another cup", Style.HEAVY, 34)
			again.pressed.connect(link.start_again)
			buttons.append(again)
	elif mine:
		var rival := entrants[int(rounds[mine.round][mine.at * 2 + 1 - mine.side])]
		note = tr("Your next fight: %s") % rival.title()
		if is_calling:
			note = tr("Waiting for %s to get ready...") % rival.title()
		else:
			if _countdown < 0.0:
				_countdown = LOOK_SECONDS
			_go = Style.button("Fight!", Style.HEAVY, 34)
			_go.pressed.connect(_begin)
			buttons.append(_go)
	elif next:
		var two: Array[int] = next.entrants
		note = tr("%s against %s. Everybody watches!") % [entrants[two[0]].title(), entrants[two[1]].title()]
		if has_looked_away:
			var look := Style.button("Watch the fight", Style.HEAVY, 34)
			look.pressed.connect(watch_wanted.emit)
			buttons.append(look)
	if link.trouble:
		note = link.trouble
	_add_label(note, 28, Style.PAPER, Rect2(0, 578, 1280, 40))
	buttons.append(_make_leave("Leave"))
	_add_buttons(buttons)
	buttons[0].grab_focus()


func _begin() -> void:
	_countdown = -1.0
	var mine := link.my_fight()
	if mine and not is_calling:
		is_calling = mine.is_shared
		refresh()
		my_fight_wanted.emit(mine)


func _show_problem(reason: String) -> void:
	_clear()
	_go = null
	_leave = null
	_add_label("Oh no", 60, Style.SUN, Rect2(0, 220, 1280, 80))
	_add_label(reason, 30, Style.PAPER, Rect2(0, 320, 1280, 50))
	var back := Style.button("Back", Style.HEAVY, 32)
	back.pressed.connect(leave_wanted.emit)
	_add_buttons([back])
	back.grab_focus()


func _pet_of(one: Dictionary) -> PetData:
	var pet := _find(str(one.pet))
	return pet if pet else all_pets[0]


func _player_of(one: Dictionary) -> String:
	var person := int(one.person)
	return Rivals.shown(link.cup.people[person].name) if person >= 0 else ""


func _find(id: String) -> PetData:
	for pet in all_pets:
		if pet.name == id:
			return pet
	return null
