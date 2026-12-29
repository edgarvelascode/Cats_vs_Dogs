class_name PlaceSelect
extends CanvasLayer
## Where to fight. The chosen place fills the screen behind the cards.

## A place in Location, already settled when it was a random one.
signal picked(place: int)
signal back_wanted

## Any place, different each time.
const RANDOM := -2
const COLUMNS := 7
## Three rows always leave room for the buttons below.
const ROWS := 3
const CARD := Vector2(142, 98)
const GAP := 9

## Remembered between visits.
static var chosen := Location.RIVALS_HOME

## The pet on the right, or nothing when that is a surprise.
var rival: PetData

var _cards := {} ## Place -> its card.
## Pages of cards, side by side. They can be dragged, too.
var _scroll: ScrollContainer
var _page := 0
var _pages := 1
var _dots: Control
var _turns: Array[Button] = [] ## To the page before, and to the next.
var _turning: Tween
var _view: TextureRect
var _title: Label


func _ready() -> void:
	_view = Style.backdrop(null)
	add_child(_view)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var page := VBoxContainer.new()
	page.custom_minimum_size.y = 690
	page.add_theme_constant_override("separation", 10)
	center.add_child(page)
	page.add_child(Style.label("Pick a map", 52, Style.SUN, 20))
	_title = Style.label("", 32)
	_title.add_theme_stylebox_override("normal", Style.box(Style.PAPER, 18, 5))
	_title.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
	_title.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	page.add_child(_title)

	var panel := PanelContainer.new()
	var paper := Style.box(Color(Style.INK, 0.55), 22, 0)
	paper.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", paper)
	var shelf := HBoxContainer.new()
	shelf.alignment = BoxContainer.ALIGNMENT_CENTER
	shelf.add_theme_constant_override("separation", 8)
	page.add_child(shelf)
	_turns = [Style.button("<", Style.PAPER, 36), Style.button(">", Style.PAPER, 36)]
	for i in 2:
		_turns[i].size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_turns[i].pressed.connect(func() -> void: _turn_to(_page + i * 2 - 1))
	shelf.add_child(_turns[0])
	shelf.add_child(panel)
	shelf.add_child(_turns[1])
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = _page_size()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.scroll_ended.connect(func() -> void: _turn_to(roundi(_scroll.scroll_horizontal / (_page_size().x + GAP))))
	panel.add_child(_scroll)
	var grids := HBoxContainer.new()
	grids.add_theme_constant_override("separation", GAP)
	_scroll.add_child(grids)
	var places := [Location.RIVALS_HOME, RANDOM]
	places.append_array(open_places())
	if chosen not in places:
		chosen = Location.RIVALS_HOME
	_pages = ceili(places.size() / float(COLUMNS * ROWS))
	for i in _pages:
		var grid := GridContainer.new()
		grid.columns = COLUMNS
		grid.custom_minimum_size = _page_size()
		grid.add_theme_constant_override("h_separation", GAP)
		grid.add_theme_constant_override("v_separation", GAP)
		grids.add_child(grid)
	for i in places.size():
		var place: int = places[i]
		var card := Style.card(CARD, 20)
		Style.untrim(card)
		card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		_fill(card, place)
		card.pressed.connect(_choose.bind(place))
		var its_page := i / (COLUMNS * ROWS)
		card.focus_entered.connect(_turn_to.bind(its_page))
		grids.get_child(its_page).add_child(card)
		_cards[place] = card
	_dots = Control.new()
	_dots.custom_minimum_size.y = 14
	_dots.draw.connect(_draw_dots)
	_dots.visible = _pages > 1
	page.add_child(_dots)
	for turn in _turns:
		turn.visible = _pages > 1

	# Leaves room for the button below.
	var gap := Control.new()
	gap.custom_minimum_size.y = 62
	page.add_child(gap)
	var go := Style.button("Fight here!", Style.HEAVY, 36)
	go.pressed.connect(_go)
	Style.corners(self, go_back, [go])
	_choose(chosen)
	go.grab_focus()
	_turn_to(places.find(chosen) / (COLUMNS * ROWS), true)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()


func go_back() -> void:
	back_wanted.emit()


## Every place except the homes of legends still in hiding.
static func open_places() -> Array:
	return range(Location.NAMES.size()).filter(func(place: int) -> bool: return not Location.is_secret(place))


static func _page_size() -> Vector2:
	return CARD * Vector2(COLUMNS, ROWS) + Vector2(COLUMNS - 1, ROWS - 1) * GAP


func _turn_to(page: int, at_once := false) -> void:
	_page = clampi(page, 0, _pages - 1)
	for i in 2:
		# Fades but stays, so that nothing moves and the focus isn't lost.
		_turns[i].modulate.a = 0.35 if _page == [0, _pages - 1][i] else 1.0
	_dots.queue_redraw()
	if _turning:
		_turning.kill()
	var goal := roundi(_page * (_page_size().x + GAP))
	if at_once:
		_scroll.set_deferred("scroll_horizontal", goal)
		return
	_turning = create_tween()
	_turning.tween_property(_scroll, "scroll_horizontal", goal, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _draw_dots() -> void:
	for i in _pages:
		var at := Vector2(_dots.size.x / 2.0 + (i - (_pages - 1) / 2.0) * 26.0, 7)
		_dots.draw_circle(at, 9.0, Style.INK)
		_dots.draw_circle(at, 6.0, Style.SUN if i == _page else Color(Style.PAPER, 0.6))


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
	Style.fit(on.get_node("Title"), CARD.x - 12.0, 21)
	if place == Location.RIVALS_HOME and rival:
		picture.texture = rival.portrait
		return
	if place < 0:
		question.visible = true
		question.add_theme_font_size_override("font_size", 50)
		return
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.texture = Location.thumbnail(place)
