class_name Menu
extends CanvasLayer
## Title screen: pick two pets, a difficulty and one or two players.

## `right` is null when the rival should be a surprise.
signal solo_chosen(left: PetData, right: PetData, level: ComputerPlayer.Level)
signal duel_chosen(left: PetData, right: PetData)
## Starts or continues this pet's tournament.
signal climb_chosen(pet: PetData, difficulty: int)

const LEVEL_NAMES := ["Easy", "Normal", "Hard"]
const SURPRISE := -1

## Remembered between visits to the menu. The first is player 1's pet.
static var chosen := [0, SURPRISE]
static var chosen_level := 1

var pets: Array[PetData] = []
var boss: PetData

## Which of the two the next tap on a pet will change.
var _side := 0
var _slots: Array[Button] = []
var _cards: Array[Button] = []
var _levels: Array[Button] = []
var _about: Label
var _climb: Button
## Each pet's saved tournament, in the order of `pets`.
var _ladders: Array[Ladder] = []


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
	column.add_theme_constant_override("separation", 12)
	center.add_child(column)
	column.add_child(Style.label("Backyard Pet Rumble", 62, Style.SUN, 20))

	var picker := HBoxContainer.new()
	picker.alignment = BoxContainer.ALIGNMENT_CENTER
	picker.add_theme_constant_override("separation", 20)
	column.add_child(picker)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	for i in pets.size():
		var card := _card(Vector2(136, 114), 20)
		_fill(card, pets[i], pets[i].name)
		card.pressed.connect(_choose_pet.bind(i))
		grid.add_child(card)
		_cards.append(card)
		var ladder := Ladder.new(pets[i], pets, boss)
		ladder.load_progress()
		_ladders.append(ladder)
		if ladder.collar:
			var color := LadderScreen.GOLD if ladder.collar == Ladder.Collar.GOLD else LadderScreen.SILVER
			var badge := LadderScreen.make_collar(color, 17.0)
			badge.position = Vector2(110, 14)
			card.add_child(badge)
	for side in 2:
		var slot := _card(Vector2(250, 362), 26)
		slot.pressed.connect(_choose_side.bind(side))
		_slots.append(slot)
	picker.add_child(_slots[0])
	picker.add_child(grid)
	picker.add_child(_slots[1])

	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", Style.box(Style.PAPER, 14, 4))
	strip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_about = Style.label("", 19)
	strip.add_child(_about)
	column.add_child(strip)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 12)
	column.add_child(actions)
	for i in LEVEL_NAMES.size():
		var level := Style.button(LEVEL_NAMES[i], Style.PAPER, 24)
		level.pressed.connect(_choose_level.bind(i))
		actions.add_child(level)
		_levels.append(level)
	_climb = Style.button("", Style.HEAVY, 30)
	_climb.pressed.connect(func() -> void: climb_chosen.emit(_pet_on(0), chosen_level))
	actions.add_child(_climb)
	var solo := Style.button("Single fight", Style.GUARD, 30)
	solo.pressed.connect(func() -> void:
		solo_chosen.emit(_pet_on(0), _pet_on(1), chosen_level as ComputerPlayer.Level))
	actions.add_child(solo)
	var duel := Style.button("2 players", Style.SPECIAL, 30)
	duel.tooltip_text = "Two players on one keyboard, or with gamepads"
	duel.pressed.connect(func() -> void: duel_chosen.emit(_pet_on(0), _pet_on(1)))
	actions.add_child(duel)

	_choose_side(0)
	_choose_level(chosen_level)
	_climb.grab_focus()


func _pet_on(side: int) -> PetData:
	return null if chosen[side] == SURPRISE else pets[chosen[side]]


## A button with room for a picture and a name under it.
func _card(size: Vector2, font_size: int) -> Button:
	var card := Style.button("", Style.PAPER)
	card.custom_minimum_size = size
	var picture := TextureRect.new()
	picture.name = "Picture"
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	picture.offset_bottom = -font_size * 1.6
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(picture)
	var title := Style.label("", font_size)
	title.name = "Title"
	title.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	title.offset_top = -font_size * 1.6
	title.offset_bottom = -6
	card.add_child(title)
	var question := Style.label("?", 170, Style.SUN, 24)
	question.name = "Question"
	question.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	question.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	question.visible = false
	card.add_child(question)
	return card


func _fill(card: Button, pet: PetData, title: String) -> void:
	(card.get_node("Picture") as TextureRect).texture = pet.portrait if pet else null
	(card.get_node("Title") as Label).text = title
	(card.get_node("Question") as Label).visible = pet == null


func _choose_side(side: int) -> void:
	# Tapping the rival's side again goes back to a surprise.
	if side == 1 and _side == 1:
		chosen[1] = SURPRISE
	_side = side
	_refresh()


func _choose_pet(index: int) -> void:
	chosen[_side] = index
	_refresh()


func _refresh() -> void:
	for side in 2:
		var pet := _pet_on(side)
		var who: String = ["You", "Rival"][side]
		_fill(_slots[side], pet, "%s: %s" % [who, pet.name if pet else "surprise!"])
		_mark(_slots[side], side == _side, pet.color.lightened(0.45) if pet else Style.PAPER)
	for i in _cards.size():
		_mark(_cards[i], i == chosen[_side], pets[i].color.lightened(0.45))
	var climbed := _ladders[chosen[0]].step
	_climb.text = "Tournament" if climbed in [0, Ladder.FIGHTS] else "Tournament: fight %d" % (climbed + 1)
	var shown := _pet_on(_side)
	_about.text = "Tap a pet to pick your rival,\nor leave it as a surprise."
	if shown:
		_about.text = "%s\nSpecials: %s, %s.  Big Move: %s." % [
			shown.about, shown.special_1.title, shown.special_2.title, shown.big_move.title]


func _choose_level(index: int) -> void:
	chosen_level = index
	for i in _levels.size():
		_mark(_levels[i], i == index, Style.PAPER)


func _mark(button: Button, picked: bool, fill: Color) -> void:
	var style := Style.box(Style.SUN if picked else fill, 18, 8 if picked else 4)
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", style)
