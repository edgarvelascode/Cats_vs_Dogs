class_name Menu
extends CanvasLayer
## Title screen: pick a pet, a difficulty and one or two players.

signal solo_chosen(pet: PetData, level: ComputerPlayer.Level)
signal duel_chosen

const LEVEL_NAMES := ["Easy", "Normal", "Hard"]

## Remembered between visits to the menu.
static var chosen_pet := 0
static var chosen_level := 1

var pets: Array[PetData] = []

var _cards: Array[Button] = []
var _levels: Array[Button] = []
var _about: Label


func _ready() -> void:
	var backdrop := TextureRect.new()
	backdrop.texture = preload("res://art/yard.jpg")
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	center.add_child(column)

	column.add_child(Style.label("Backyard Pet Rumble", 84, Style.SUN, 22))

	var cards := HBoxContainer.new()
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	cards.add_theme_constant_override("separation", 28)
	column.add_child(cards)
	for i in pets.size():
		var card := _pet_card(pets[i])
		card.pressed.connect(_choose_pet.bind(i))
		cards.add_child(card)
		_cards.append(card)

	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", Style.box(Style.PAPER, 14, 4))
	strip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_about = Style.label("", 22)
	strip.add_child(_about)
	column.add_child(strip)

	var levels := HBoxContainer.new()
	levels.alignment = BoxContainer.ALIGNMENT_CENTER
	levels.add_theme_constant_override("separation", 12)
	column.add_child(levels)
	for i in LEVEL_NAMES.size():
		var level := Style.button(LEVEL_NAMES[i], Style.PAPER, 24)
		level.pressed.connect(_choose_level.bind(i))
		levels.add_child(level)
		_levels.append(level)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 20)
	column.add_child(actions)
	var solo := Style.button("Fight the computer", Style.HEAVY, 38)
	solo.pressed.connect(func() -> void:
		solo_chosen.emit(pets[chosen_pet], chosen_level as ComputerPlayer.Level))
	actions.add_child(solo)
	var duel := Style.button("2 players", Style.SPECIAL, 38)
	duel.tooltip_text = "Two players on one keyboard, or with gamepads"
	duel.pressed.connect(func() -> void: duel_chosen.emit())
	actions.add_child(duel)

	_choose_pet(chosen_pet)
	_choose_level(chosen_level)
	solo.grab_focus()


func _pet_card(pet: PetData) -> Button:
	var card := Style.button("", pet.color.lightened(0.45))
	card.custom_minimum_size = Vector2(300, 250)
	var picture := TextureRect.new()
	picture.texture = pet.portrait
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture.offset_bottom = -58
	picture.offset_top = 8
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(picture)
	var title := Style.label("%s the %s" % [pet.name, pet.species.to_lower()], 26)
	title.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	title.offset_top = -52
	title.offset_bottom = -12
	card.add_child(title)
	return card


func _choose_pet(index: int) -> void:
	chosen_pet = index
	_about.text = pets[index].about
	for i in _cards.size():
		_mark(_cards[i], i == index, pets[i].color.lightened(0.45))


func _choose_level(index: int) -> void:
	chosen_level = index
	for i in _levels.size():
		_mark(_levels[i], i == index, Style.PAPER)


func _mark(button: Button, chosen: bool, fill: Color) -> void:
	var style := Style.box(Style.SUN if chosen else fill, 18, 8 if chosen else 4)
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", style)
