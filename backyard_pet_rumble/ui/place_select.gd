class_name PlaceSelect
extends CanvasLayer
## Where to fight. The chosen place fills the screen behind the cards.

## A place in Location, already settled when it was a random one.
signal picked(place: int)
signal back_wanted

## Any place, different each time.
const RANDOM := -2
const COLUMNS := 8
const CARD := Vector2(142, 98)

## Remembered between visits.
static var chosen := Location.RIVALS_HOME

## The pet on the right, or nothing when that is a surprise.
var rival: PetData

var _cards := {} ## Place -> its card.
var _view: TextureRect
var _title: Label


func _ready() -> void:
	_view = Style.backdrop(null)
	add_child(_view)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var page := VBoxContainer.new()
	page.custom_minimum_size.y = 700
	page.add_theme_constant_override("separation", 10)
	center.add_child(page)
	page.add_child(Style.label("Pick a map", 52, Style.SUN, 20))
	_title = Style.label("", 40, Style.PAPER, 16)
	_title.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	page.add_child(_title)

	var panel := PanelContainer.new()
	var paper := Style.box(Color(Style.INK, 0.55), 22, 0)
	paper.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", paper)
	page.add_child(panel)
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 9)
	grid.add_theme_constant_override("v_separation", 9)
	panel.add_child(grid)
	var places := [Location.RIVALS_HOME, RANDOM]
	places.append_array(open_places())
	if chosen not in places:
		chosen = Location.RIVALS_HOME
	for place: int in places:
		var card := Style.card(CARD, 20)
		_fill(card, place)
		card.pressed.connect(_choose.bind(place))
		grid.add_child(card)
		_cards[place] = card

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 30)
	page.add_child(row)
	var back := Style.button("Back", Style.PAPER, 26)
	back.pressed.connect(go_back)
	row.add_child(back)
	var go := Style.button("Fight here!", Style.HEAVY, 36)
	go.pressed.connect(_go)
	row.add_child(go)
	_choose(chosen)
	go.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()


func go_back() -> void:
	back_wanted.emit()


## Every place except the homes of legends still in hiding.
static func open_places() -> Array:
	return range(Location.NAMES.size()).filter(func(place: int) -> bool: return not Location.is_secret(place))


func _choose(place: int) -> void:
	chosen = place
	for other: int in _cards:
		Style.mark(_cards[other], other == place, Style.PAPER)
	_title.text = _name_of(place)
	var shown := place
	if place == Location.RIVALS_HOME and rival:
		shown = Location.home(rival)
		_title.text = tr("%s's home: %s") % [rival.name, tr(Location.NAMES[shown])]
	elif place == Location.RIVALS_HOME:
		_title.text = "Wherever your surprise rival lives"
	elif place == RANDOM:
		_title.text = "Anywhere. You'll see!"
	# A place that isn't known yet stays in the dark.
	_view.texture = Location.texture(shown if shown >= 0 else Location.NIGHT)
	_view.modulate = Color.WHITE if shown >= 0 else Color(0.45, 0.4, 0.6)


func _go() -> void:
	picked.emit(open_places().pick_random() if chosen == RANDOM else chosen)


func _name_of(place: int) -> String:
	match place:
		Location.RIVALS_HOME:
			return "Rival's home"
		RANDOM:
			return "Random"
	return Location.NAMES[place]


func _fill(on: Button, place: int) -> void:
	var picture: TextureRect = on.get_node("Picture")
	var question: Label = on.get_node("Question")
	(on.get_node("Title") as Label).text = _name_of(place)
	if place == Location.RIVALS_HOME and rival:
		picture.texture = rival.portrait
		return
	if place < 0:
		question.visible = true
		question.add_theme_font_size_override("font_size", 50)
		return
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.texture = Location.thumbnail(place)
