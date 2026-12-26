class_name BracketScreen
extends CanvasLayer
## The friends cup: first who plays whom, then the bracket between fights.

signal fight_wanted(bracket: Bracket)
signal menu_wanted

## Remembered between visits, so a second cup is set up in no time.
static var size := 4
static var picks: Array[int] = [0, 1, 2, 3, 4, 5, 6, 7]
static var people: Array[bool] = [true, true, false, false, false, false, false, false]
## Tag team: teams of two, and how many of them.
static var teams := false
static var team_count := 4

var pets: Array[PetData] = []
## Empty while the cup is being set up.
var bracket: Bracket

var _scene: Control


func _ready() -> void:
	_build(Location.NIGHT if bracket and bracket.is_final() else Location.PORCH)
	for i in picks.size():
		picks[i] = mini(picks[i], pets.size() - 1)
	if bracket:
		_show_bracket()
	else:
		_show_setup()


func _build(place: int) -> void:
	add_child(Style.backdrop(Location.texture(place), Color(0.8, 0.8, 0.9)))
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_scene = Control.new()
	_scene.custom_minimum_size = Vector2(1280, 720)
	center.add_child(_scene)


## On a phone without gamepads, both sets of buttons are on the screen.
func _shares_one_screen() -> bool:
	return DisplayServer.is_touchscreen_available() and Input.get_connected_joypads().is_empty()


func _clear() -> void:
	for child in _scene.get_children():
		_scene.remove_child(child)
		child.queue_free()


## How many pets are in the cup that is being set up.
func _places() -> int:
	return team_count * 2 if teams else size


func _show_setup(focus := "") -> void:
	_clear()
	_add_label("Friends cup", 58, Style.SUN, Rect2(0, 10, 1280, 70))
	var help := "Tap a pet to change it. Tap the name to swap a person for the computer."
	if _shares_one_screen() and people.slice(0, _places()).count(true) > 1:
		help = "Tap a name to swap a person for the computer. When two people meet, each gets half of the screen."
	if teams:
		help = "Tag team: swap partners during the fight. Teammates share the controls, so hand them over."
	_add_label(help, 22, Style.PAPER, Rect2(0, 80, 1280, 30))
	var grid := GridContainer.new()
	grid.columns = team_count if teams else 4
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 12)
	var number := 0
	var team_columns: Array[VBoxContainer] = []
	for t in team_count if teams else 0:
		var team := VBoxContainer.new()
		grid.add_child(team)
		team.add_child(Style.label(tr("Team %d") % (t + 1), 24, Style.SUN, 10))
		team_columns.append(team)
	for i in _places():
		var column := VBoxContainer.new()
		if teams:
			team_columns[i / 2].add_child(column)
		else:
			grid.add_child(column)
		var card := Style.button("", pets[picks[i]].color.lightened(0.45))
		card.name = "Pet%d" % i
		card.custom_minimum_size = Vector2(220, 130 if teams else 150 if size == 8 else 270)
		card.pressed.connect(_change_pet.bind(i))
		var face := _face(pets[picks[i]])
		face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
		face.offset_bottom = -34
		card.add_child(face)
		var title := Style.label(pets[picks[i]].name, 24)
		title.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		title.offset_top = -40
		title.offset_bottom = -6
		card.add_child(title)
		column.add_child(card)
		if people[i]:
			number += 1
		var who := Style.button(tr("Player %d") % number if people[i] else "Computer", Style.HEAVY if people[i] else Style.PAPER, 22)
		who.name = "Who%d" % i
		who.pressed.connect(_change_player.bind(i))
		column.add_child(who)
		for button: Button in [card, who]:
			if button.name == focus:
				button.grab_focus.call_deferred()
	var middle := CenterContainer.new()
	middle.position = Vector2(0, 116)
	middle.size = Vector2(1280, 460)
	middle.add_child(grid)
	_scene.add_child(middle)

	var start := Style.button("Start the cup", Style.HEAVY, 34)
	start.pressed.connect(_start)
	var count := Style.button(tr("%d teams") % team_count if teams else tr("%d pets") % size, Style.SUN, 26)
	count.name = "Count"
	count.pressed.connect(func() -> void:
		if teams:
			team_count = 6 - team_count
		else:
			size = 12 - size
		_show_setup("Count"))
	var tag := Style.button("Tag team: on" if teams else "Tag team: off", Style.SPECIAL if teams else Style.PAPER, 26)
	tag.name = "Tag"
	tag.pressed.connect(func() -> void:
		teams = not teams
		_show_setup("Tag"))
	var level := Style.button(tr("Computer: %s") % tr(PetSelect.LEVEL_NAMES[PetSelect.chosen_level]), Style.PAPER, 26)
	level.pressed.connect(func() -> void:
		PetSelect.chosen_level = (PetSelect.chosen_level + 1) % 3
		level.text = tr("Computer: %s") % tr(PetSelect.LEVEL_NAMES[PetSelect.chosen_level]))
	var menu := Style.button("Menu", Style.PAPER, 26)
	menu.pressed.connect(menu_wanted.emit)
	_add_buttons([start, count, tag, level, menu])
	for button: Button in [count, tag]:
		if button.name == focus:
			button.grab_focus.call_deferred()
	if focus == "":
		start.grab_focus()


## Goes to the next pet that nobody else has.
func _change_pet(index: int) -> void:
	var others := range(_places()).filter(func(i: int) -> bool: return i != index).map(func(i: int) -> int: return picks[i])
	while true:
		picks[index] = (picks[index] + 1) % pets.size()
		if picks[index] not in others:
			break
	_show_setup("Pet%d" % index)


func _change_player(index: int) -> void:
	people[index] = not people[index]
	_show_setup("Who%d" % index)


func _start() -> void:
	var entrants: Array[Bracket.Entrant] = []
	var taken: Array[int] = []
	var number := 0
	for i in _places():
		# Picks can clash after the cup grew from four pets to eight.
		while picks[i] in taken:
			picks[i] = (picks[i] + 1) % pets.size()
		taken.append(picks[i])
		if people[i]:
			number += 1
		var who := tr("Player %d") % number if people[i] else ""
		if teams and i % 2 == 1:
			entrants[-1].join(pets[picks[i]], who)
		else:
			entrants.append(Bracket.Entrant.new(pets[picks[i]], who))
	bracket = Bracket.new(entrants)
	bracket.level = PetSelect.chosen_level
	bracket.save()
	_clear()
	_show_bracket()


func _show_bracket() -> void:
	# Drawn first, so the lines are behind the faces.
	var lines := Control.new()
	lines.set_anchors_preset(Control.PRESET_FULL_RECT)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.draw.connect(_draw_lines.bind(lines))
	_scene.add_child(lines)
	var winner := bracket.champion()
	_add_label(tr("%s wins the cup!") % winner.title() if winner else "Friends cup", 54, Style.SUN, Rect2(0, 10, 1280, 70))
	var next := bracket.next_pair()
	var out := bracket.beaten()
	for i in bracket.rounds.size():
		for at in bracket.rounds[i].size():
			var entrant: Bracket.Entrant = bracket.rounds[i][at]
			var is_last: bool = i == bracket.rounds.size() - 1 or (i == bracket.rounds.size() - 2 and at / 2 >= bracket.rounds[-1].size())
			_add_entrant(entrant, _spot(i, at), entrant in next and is_last, entrant in out or not is_last)

	var menu := Style.button("Menu", Style.PAPER, 26)
	menu.pressed.connect(menu_wanted.emit)
	if winner:
		var again := Style.button("Another cup", Style.HEAVY, 34)
		again.pressed.connect(func() -> void:
			bracket = null
			_show_setup())
		_add_buttons([again, menu])
		again.grab_focus()
		return
	_add_label(tr("Next: %s against %s") % [next[0].title(), next[1].title()], 26, Style.PAPER, Rect2(0, 578, 1280, 40))
	var go := Style.button("Fight!", Style.HEAVY, 34)
	go.pressed.connect(fight_wanted.emit.bind(bracket))
	if not next[0].has_person() and not next[1].has_person():
		go.text = "See who wins"
		go.pressed.disconnect(fight_wanted.emit.bind(bracket))
		go.pressed.connect(func() -> void:
			bracket.settle_next()
			bracket.save()
			_clear()
			_show_bracket())
	_add_buttons([go, menu])
	go.grab_focus()


## The middle of an entrant's picture. Rounds go from left to right.
func _spot(round_index: int, at: int) -> Vector2:
	var columns: int = { 8: 4, 4: 3, 2: 2 }[bracket.rounds[0].size()]
	var rows := bracket.rounds[0].size() >> round_index
	return Vector2(
		640.0 + (round_index - (columns - 1) / 2.0) * (960.0 / (columns - 1)),
		96.0 + 470.0 * (at + 0.5) / rows)


func _draw_lines(on: Control) -> void:
	var round_index := 0
	while bracket.rounds[0].size() >> (round_index + 1) >= 1:
		for at in bracket.rounds[0].size() >> round_index:
			var from := _spot(round_index, at)
			var to := _spot(round_index + 1, at / 2)
			var bend := (from.x + to.x) / 2.0
			var path := PackedVector2Array([from, Vector2(bend, from.y), Vector2(bend, to.y), to])
			on.draw_polyline(path, Style.INK, 13.0, true)
			on.draw_polyline(path, Style.PAPER, 6.0, true)
		round_index += 1
	on.draw_circle(_spot(round_index, 0), 52.0, Style.INK, true, -1.0, true)
	on.draw_circle(_spot(round_index, 0), 45.0, LadderScreen.GOLD, true, -1.0, true)
	on.draw_string(on.get_theme_default_font(), _spot(round_index, 0) + Vector2(-60, 22), "?", HORIZONTAL_ALIGNMENT_CENTER, 120, 64, Style.INK)


func _add_entrant(entrant: Bracket.Entrant, at: Vector2, is_next: bool, is_done: bool) -> void:
	var card := PanelContainer.new()
	var tall := 56.0 if bracket.rounds[0].size() == 8 else 92.0
	card.add_theme_stylebox_override("panel", Style.box(Style.SUN if is_next else entrant.pet.color.lightened(0.5), 14, 4))
	card.modulate = Color(0.62, 0.62, 0.68) if is_done else Color.WHITE
	var row := HBoxContainer.new()
	card.add_child(row)
	var both: Array[PetData] = [entrant.pet]
	if entrant.partner:
		both.append(entrant.partner)
	for pet in both:
		var face := _face(pet)
		face.custom_minimum_size = Vector2(tall * (0.5 if entrant.partner else 0.8), tall * 0.6)
		row.add_child(face)
	var words := entrant.pet.name + ("\n" + entrant.player if entrant.player else "")
	if entrant.partner:
		words = "%s\n%s" % [entrant.pet.name, entrant.partner.name]
	row.add_child(Style.label(words, 19 if tall < 60 or entrant.partner else 24))
	_scene.add_child(card)
	card.size = Vector2(230 if entrant.partner else 190, tall)
	card.position = at - card.size / 2.0


func _face(pet: PetData) -> TextureRect:
	var face := TextureRect.new()
	face.texture = pet.portrait
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return face


func _add_label(text: String, font_size: int, color: Color, area: Rect2) -> void:
	var label := Style.label(text, font_size, color, 14)
	label.position = area.position
	label.size = area.size
	_scene.add_child(label)


func _add_buttons(buttons: Array[Button], top := 630.0) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	row.position = Vector2(0, top)
	row.size = Vector2(1280, 76 if top > 600.0 else 56)
	_scene.add_child(row)
	for button in buttons:
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(button)
