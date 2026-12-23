class_name BracketScreen
extends CanvasLayer
## The friends cup: first who plays whom, then the bracket between fights.

signal fight_wanted(bracket: Bracket)
signal menu_wanted

## Remembered between visits, so a second cup is set up in no time.
static var size := 4
static var picks: Array[int] = [0, 1, 2, 3, 4, 5, 6, 7]
static var people: Array[bool] = [true, true, false, false, false, false, false, false]
static var _is_ready_made := false

var pets: Array[PetData] = []
## Empty while the cup is being set up.
var bracket: Bracket

var _scene: Control


func _ready() -> void:
	var backdrop := TextureRect.new()
	backdrop.texture = Location.texture(Location.NIGHT if bracket and bracket.is_final() else Location.PORCH)
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.modulate = Color(0.8, 0.8, 0.9)
	add_child(backdrop)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_scene = Control.new()
	_scene.custom_minimum_size = Vector2(1280, 720)
	center.add_child(_scene)
	for i in picks.size():
		picks[i] = mini(picks[i], pets.size() - 1)
	if not _is_ready_made:
		_is_ready_made = true
		people[1] = not _shares_one_screen()
	if bracket:
		_show_bracket()
	else:
		_show_setup()


## On a phone without gamepads, only one person can play at a time.
func _shares_one_screen() -> bool:
	return DisplayServer.is_touchscreen_available() and Input.get_connected_joypads().is_empty()


func _clear() -> void:
	for child in _scene.get_children():
		_scene.remove_child(child)
		child.queue_free()


func _show_setup(focus := "") -> void:
	_clear()
	_add_label("Friends cup", 58, Style.SUN, Rect2(0, 10, 1280, 70))
	var help := "Tap a pet to change it. Tap the name to swap a person for the computer."
	if _shares_one_screen() and people.slice(0, size).count(true) > 1:
		help = "Two people on one phone need gamepads. Tap a name to swap a person for the computer."
	_add_label(help, 22, Style.PAPER, Rect2(0, 80, 1280, 30))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 12)
	var number := 0
	for i in size:
		var column := VBoxContainer.new()
		grid.add_child(column)
		var card := Style.button("", pets[picks[i]].color.lightened(0.45))
		card.name = "Pet%d" % i
		card.custom_minimum_size = Vector2(220, 150 if size == 8 else 270)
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
		var who := Style.button("Player %d" % number if people[i] else "Computer", Style.HEAVY if people[i] else Style.PAPER, 22)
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
	var count := Style.button("%d pets" % size, Style.SUN, 26)
	count.pressed.connect(func() -> void:
		size = 12 - size
		_show_setup())
	var level := Style.button("Computer: %s" % PetSelect.LEVEL_NAMES[PetSelect.chosen_level], Style.PAPER, 26)
	level.pressed.connect(func() -> void:
		PetSelect.chosen_level = (PetSelect.chosen_level + 1) % 3
		level.text = "Computer: %s" % PetSelect.LEVEL_NAMES[PetSelect.chosen_level])
	var menu := Style.button("Menu", Style.PAPER, 26)
	menu.pressed.connect(menu_wanted.emit)
	_add_buttons([start, count, level, menu])
	if focus == "":
		start.grab_focus()


## Goes to the next pet that nobody else has.
func _change_pet(index: int) -> void:
	var others := range(size).filter(func(i: int) -> bool: return i != index).map(func(i: int) -> int: return picks[i])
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
	for i in size:
		# Picks can clash after the cup grew from four pets to eight.
		while picks[i] in taken:
			picks[i] = (picks[i] + 1) % pets.size()
		taken.append(picks[i])
		if people[i]:
			number += 1
		entrants.append(Bracket.Entrant.new(pets[picks[i]], "Player %d" % number if people[i] else ""))
	bracket = Bracket.new(entrants)
	bracket.level = PetSelect.chosen_level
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
	_add_label("%s wins the cup!" % winner.title() if winner else "Friends cup", 54, Style.SUN, Rect2(0, 10, 1280, 70))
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
	_add_label("Next: %s against %s" % [next[0].title(), next[1].title()], 26, Style.PAPER, Rect2(0, 578, 1280, 40))
	var go := Style.button("Fight!", Style.HEAVY, 34)
	go.pressed.connect(fight_wanted.emit.bind(bracket))
	if not next[0].is_person and not next[1].is_person:
		go.text = "See who wins"
		go.pressed.disconnect(fight_wanted.emit.bind(bracket))
		go.pressed.connect(func() -> void:
			bracket.settle_next()
			_clear()
			_show_bracket())
	_add_buttons([go, menu])
	go.grab_focus()


## The middle of an entrant's picture. Rounds go from left to right.
func _spot(round_index: int, at: int) -> Vector2:
	var columns := 4 if bracket.rounds[0].size() == 8 else 3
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
	var face := _face(entrant.pet)
	face.custom_minimum_size = Vector2(tall * 0.8, tall * 0.6)
	row.add_child(face)
	row.add_child(Style.label(entrant.pet.name + ("\n" + entrant.player if entrant.player else ""), 15 if tall < 60 else 22))
	_scene.add_child(card)
	card.size = Vector2(190, tall)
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


func _add_buttons(buttons: Array[Button]) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	row.position = Vector2(0, 630)
	row.size = Vector2(1280, 76)
	_scene.add_child(row)
	for button in buttons:
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(button)
