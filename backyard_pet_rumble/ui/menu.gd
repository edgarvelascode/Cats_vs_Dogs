class_name Menu
extends CanvasLayer
## Title screen: pick two pets, a difficulty and one or two players.

## `right` is null when the rival should be a surprise.
signal solo_chosen(left: PetData, right: PetData, level: ComputerPlayer.Level)
signal duel_chosen(left: PetData, right: PetData)
## Starts or continues this pet's tournament.
signal climb_chosen(pet: PetData, difficulty: int)

signal practice_chosen(pet: PetData, rival: PetData)
signal friends_chosen

const LEVEL_NAMES := ["Easy", "Normal", "Hard"]
const SURPRISE := -1
const CARD := Vector2(110, 110)

## Remembered between visits to the menu. The first is player 1's pet.
static var chosen := [0, SURPRISE]
static var chosen_level := 1
static var chosen_place := Location.RIVALS_HOME

var pets: Array[PetData] = []
## These join the others one by one as tournaments are won.
var hidden: Array[PetData] = []
var boss: PetData

## Which of the two the next tap on a pet will change.
var _side := 0
var _slots: Array[Button] = []
var _cards: Array[Button] = []
var _levels: Array[Button] = []
var _about: Label
var _climb: Button
var _place: Button
## Everyone on the cards: `pets`, then `hidden`.
var _fighters: Array[PetData] = []
## Each pet's saved tournament, in the order of `_fighters`.
var _ladders: Array[Ladder] = []


func _ready() -> void:
	_fighters = pets + hidden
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
	column.add_theme_constant_override("separation", 10)
	center.add_child(column)
	column.add_child(Style.label("Backyard Pet Rumble", 54, Style.SUN, 20))

	var picker := HBoxContainer.new()
	picker.alignment = BoxContainer.ALIGNMENT_CENTER
	picker.add_theme_constant_override("separation", 16)
	column.add_child(picker)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	for i in _fighters.size():
		var slot := card(CARD, 18)
		_fill(slot, _fighters[i], _fighters[i].name)
		if Ladder.wins_missing(_fighters[i].name):
			(slot.get_node("Picture") as TextureRect).modulate = Color(0.12, 0.08, 0.16)
			(slot.get_node("Title") as Label).text = "Locked"
		slot.pressed.connect(_choose_pet.bind(i))
		grid.add_child(slot)
		_cards.append(slot)
		var ladder := Ladder.new(_fighters[i], pets, boss)
		ladder.load_progress()
		_ladders.append(ladder)
		if ladder.collar:
			var color := LadderScreen.GOLD if ladder.collar == Ladder.Collar.GOLD else LadderScreen.SILVER
			var badge := LadderScreen.make_collar(color, 17.0)
			badge.position = Vector2(CARD.x - 24, 14)
			slot.add_child(badge)
	var surprise := card(CARD, 18)
	_fill(surprise, null, "Surprise")
	(surprise.get_node("Question") as Label).add_theme_font_size_override("font_size", 60)
	surprise.pressed.connect(_choose_surprise)
	mark(surprise, false, Style.PAPER)
	grid.add_child(surprise)
	_place = card(CARD, 17)
	_place.pressed.connect(_choose_place)
	mark(_place, false, Style.PAPER)
	grid.add_child(_place)
	for side in 2:
		var slot := card(Vector2(214, 350), 23)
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
	var extras := HBoxContainer.new()
	extras.alignment = BoxContainer.ALIGNMENT_CENTER
	extras.add_theme_constant_override("separation", 12)
	column.add_child(extras)
	for i in LEVEL_NAMES.size():
		var level := Style.button(LEVEL_NAMES[i], Style.PAPER, 24)
		level.pressed.connect(_choose_level.bind(i))
		extras.add_child(level)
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
	var friends := Style.button("Friends cup", Style.SUN, 30)
	friends.pressed.connect(friends_chosen.emit)
	actions.add_child(friends)
	var gap := Control.new()
	gap.custom_minimum_size.x = 30
	extras.add_child(gap)
	var practice := Style.button("Practice", Style.PAPER, 24)
	practice.pressed.connect(func() -> void: practice_chosen.emit(_pet_on(0), _pet_on(1)))
	extras.add_child(practice)
	var settings := Style.button("Settings", Style.PAPER, 24)
	settings.pressed.connect(func() -> void:
		var page := SettingsPanel.new()
		page.closed.connect(settings.grab_focus)
		add_child(page))
	extras.add_child(settings)

	fill_place(_place, chosen_place)
	_choose_side(0)
	_choose_level(chosen_level)
	_climb.grab_focus()


func _pet_on(side: int) -> PetData:
	if chosen[side] == SURPRISE:
		return null
	return _fighters[chosen[side]]


## A button with room for a picture and a name under it.
static func card(size: Vector2, font_size: int) -> Button:
	var result := Style.button("", Style.PAPER)
	result.custom_minimum_size = size
	var picture := TextureRect.new()
	picture.name = "Picture"
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	picture.offset_bottom = -font_size * 1.6
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.add_child(picture)
	var title := Style.label("", font_size)
	title.name = "Title"
	title.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	title.offset_top = -font_size * 1.6
	title.offset_bottom = -6
	result.add_child(title)
	var question := Style.label("?", 170, Style.SUN, 24)
	question.name = "Question"
	question.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	question.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	question.visible = false
	result.add_child(question)
	return result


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


func _choose_surprise() -> void:
	chosen[_side] = SURPRISE if _side == 1 else randi() % pets.size()
	_refresh()


func _choose_place() -> void:
	var picker := PlacePicker.new()
	picker.picked.connect(func(place: int) -> void:
		chosen_place = place
		fill_place(_place, place)
		_place.grab_focus())
	add_child(picker)


## The chosen place, or where this rival lives.
static func place_against(rival: PetData) -> int:
	return Location.home(rival) if chosen_place == Location.RIVALS_HOME else chosen_place


## Shows a place on a card.
static func fill_place(on: Button, place: int) -> void:
	var picture: TextureRect = on.get_node("Picture")
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.texture = null if place == Location.RIVALS_HOME else Location.thumbnail(place)
	(on.get_node("Question") as Label).add_theme_font_size_override("font_size", 60)
	(on.get_node("Question") as Label).visible = place == Location.RIVALS_HOME
	(on.get_node("Title") as Label).text = "Rival's home" if place == Location.RIVALS_HOME else Location.NAMES[place]


func _choose_pet(index: int) -> void:
	var missing := Ladder.wins_missing(_fighters[index].name)
	if missing:
		_about.text = "Someone is hiding here.\nWin %s with any pet to let them out." % (
			"a tournament" if missing == 1 else "%d tournaments" % missing)
		return
	chosen[_side] = index
	_refresh()


func _refresh() -> void:
	for side in 2:
		var pet := _pet_on(side)
		var who: String = ["You", "Rival"][side]
		_fill(_slots[side], pet, "%s: %s" % [who, pet.name if pet else "surprise!"])
		mark(_slots[side], side == _side, pet.color.lightened(0.45) if pet else Style.PAPER)
	for i in _cards.size():
		mark(_cards[i], i == chosen[_side], _fighters[i].color.lightened(0.45))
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
		mark(_levels[i], i == index, Style.PAPER)


static func mark(button: Button, picked: bool, fill: Color) -> void:
	var style := Style.box(Style.SUN if picked else fill, 18, 8 if picked else 4)
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", style)
