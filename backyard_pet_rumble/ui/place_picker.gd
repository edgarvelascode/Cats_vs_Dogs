class_name PlacePicker
extends CanvasLayer
## Every stage on one page. Tapping one picks it.

signal picked(place: int)

const COLUMNS := 6


func _init() -> void:
	layer = 5


func _ready() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.1, 0.06, 0.16, 0.8)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	center.add_child(column)
	column.add_child(Style.label("Where do you want to fight?", 44, Style.SUN, 16))
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	column.add_child(grid)
	for place in range(Location.RIVALS_HOME, Location.NAMES.size()):
		if Location.is_secret(place):
			continue
		var card := Menu.card(Vector2(190, 136), 20)
		Menu.fill_place(card, place)
		card.pressed.connect(_pick.bind(place))
		if place == Menu.chosen_place:
			Menu.mark(card, true, Style.PAPER)
			card.grab_focus.call_deferred()
		grid.add_child(card)


func _pick(place: int) -> void:
	picked.emit(place)
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_pick(Menu.chosen_place)
