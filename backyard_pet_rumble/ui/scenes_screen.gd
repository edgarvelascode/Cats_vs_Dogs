class_name ScenesScreen
extends CanvasLayer
## Everything the player has seen of the story, to watch again: how each
## tournament opens, and every pet's scenes and finishers.

signal back_wanted
signal cup_chosen(cup: Ladder.Cup)
signal part_chosen(pet: PetData, part: Scenes.Part, number: int)

const TILE := Vector2(98, 108)
const LOCKED := Color("d8d0dc")

## The page is still open at the same pet after a scene.
static var _open_at := ""

## Without the ones that are still a secret.
var pets: Array[PetData] = []

var _tiles: Array[Button] = []
var _side: VBoxContainer
var _card: PanelContainer
## The pet itself, in the corner of the card.
var _model: PetModel
var _hint: Label


func _ready() -> void:
	add_child(Style.backdrop(preload("res://art/start.jpg"), Color(0.62, 0.58, 0.74)))
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var page := Control.new()
	page.custom_minimum_size = Vector2(1280, 720)
	center.add_child(page)
	var seen := Scenes.count(pets)
	var title := Style.label("Scenes", 60, Style.SUN, 22)
	title.position = Vector2(0, 8)
	title.size = Vector2(1280, 76)
	page.add_child(title)
	var tally := Style.label(tr("Seen: %d of %d") % [seen.x, seen.y], 26, Style.PAPER, 12)
	tally.position = Vector2(930, 28)
	tally.size = Vector2(310, 40)
	tally.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	page.add_child(tally)
	page.add_child(Style.back_button(go_back))

	var column := VBoxContainer.new()
	column.position = Vector2(40, 104)
	column.add_theme_constant_override("separation", 14)
	page.add_child(column)
	var cups := HBoxContainer.new()
	cups.add_theme_constant_override("separation", 10)
	column.add_child(cups)
	var is_full := Season.has_visitors()
	for i in Ladder.NAMES.size() if is_full else 2:
		var cup := Style.button("Holiday cup" if i == Ladder.Cup.HOLIDAY else Ladder.NAMES[i], [Color("ffb84a"), Color("ffe07a"), Color("ff9a9a")][i], 21 if is_full else 26)
		cup.custom_minimum_size = Vector2(170 if is_full else 259, 66)
		cup.pressed.connect(cup_chosen.emit.bind(i))
		cups.add_child(cup)
	var grid := GridContainer.new()
	grid.columns = 6 if is_full else 5
	grid.add_theme_constant_override("h_separation", 9)
	grid.add_theme_constant_override("v_separation", 9)
	column.add_child(grid)
	for pet in pets:
		var tile := Style.card(TILE if not is_full else Vector2(80, 98), 20)
		(tile.get_node("Picture") as TextureRect).texture = pet.portrait
		(tile.get_node("Title") as Label).text = pet.short_name()
		Style.fit(tile.get_node("Title"), tile.custom_minimum_size.x - 10.0, Style.name_size(tile.custom_minimum_size.x - 10.0))
		tile.pressed.connect(_open.bind(pet))
		grid.add_child(tile)
		_tiles.append(tile)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Style.box(Style.PAPER, 26, 6))
	card.position = Vector2(600, 104)
	card.size = Vector2(640, 540)
	page.add_child(card)
	_card = card
	_side = VBoxContainer.new()
	_side.add_theme_constant_override("separation", 10)
	card.add_child(_side)
	_hint = Style.label("", 24, Style.PAPER, 12)
	_hint.position = Vector2(0, 664)
	_hint.size = Vector2(1280, 40)
	page.add_child(_hint)

	var first := pets[0]
	for pet in pets:
		if pet.name == _open_at:
			first = pet
	_open(first)
	_tiles[pets.find(first)].grab_focus.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()


func go_back() -> void:
	back_wanted.emit()


func _open(pet: PetData) -> void:
	_open_at = pet.name
	_hint.text = "Tap a gray one to see how to open it."
	for i in pets.size():
		Style.mark(_tiles[i], pets[i] == pet, pets[i].color.lightened(0.45))
	for child in _side.get_children():
		_side.remove_child(child)
		child.queue_free()
	_side.add_child(Style.label(tr("%s, the %s") % [pet.name, tr(pet.species).to_lower()], 38, Style.HEAVY))
	var story := _add_grid("Story", 2)
	for part in Scenes.parts_of(pet):
		_add_scene(story, pet, part, 0, Scenes.TITLES[part])
	var finishers := _add_grid("Finishers", 2)
	for i in pet.finishers.size():
		_add_scene(finishers, pet, Scenes.Part.FINISHER, i, pet.finishers[i].title)
	if _model:
		_model.queue_free()
	_model = PetModel.new(pet, Wardrobe.look_of(pet.name), -1)
	_model.position = Vector2(1080, 628)
	_model.scale = Vector2.ONE * 0.62
	_card.add_sibling(_model)


func _add_grid(heading: String, columns: int) -> GridContainer:
	var line := Style.label(heading, 26)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_side.add_child(line)
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_side.add_child(grid)
	return grid


## A finisher that was never seen keeps its name to itself.
func _add_scene(to: GridContainer, pet: PetData, part: Scenes.Part, number: int, title: String) -> void:
	var is_seen := Scenes.is_seen(pet, part, number)
	var is_finisher := part == Scenes.Part.FINISHER
	var button := Style.button(title if is_seen or not is_finisher else "???",
		(Color("ff9a8a") if is_finisher else Color("a8e0c8")) if is_seen else LOCKED, 25)
	button.custom_minimum_size = Vector2(286, 58)
	if is_finisher:
		button.text = "%s: %s" % [tr(TouchControls.BUTTONS[Fight.FINISHER_BUTTONS[number]][0]), tr(button.text)]
	to.add_child(button)
	if is_seen:
		button.pressed.connect(part_chosen.emit.bind(pet, part, number))
		return
	button.modulate = Color(1, 1, 1, 0.6)
	button.pressed.connect(func() -> void:
		_hint.text = tr(Scenes.HINTS[part]) % pet.name)
