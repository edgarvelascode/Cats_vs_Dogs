class_name TouchEditor
extends Control
## Drag the on-screen buttons around, and make them bigger or fainter.

signal closed

var _touch: TouchControls
var _dragged := ""
var _grip := Vector2.ZERO
var _hand: Button
var _bars: Array[Control] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(Style.backdrop(preload("res://art/yard.jpg"), Color(0.75, 0.75, 0.82)))
	_touch = TouchControls.new()
	_touch.is_sample = true
	add_child(_touch)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	column.add_child(Style.label("Phone buttons", 44, Style.SUN, 16))
	column.add_child(Style.label("Drag a button to where your thumb wants it.", 24, Style.PAPER, 10))
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.add_theme_stylebox_override("panel", Style.box(Style.PAPER, 22, 5))
	column.add_child(card)
	var rows := VBoxContainer.new()
	card.add_child(rows)
	_add_bar(rows, "Size", "size", TouchLayout.SIZES)
	_add_bar(rows, "Clearness", "fade", TouchLayout.FADES)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 12)
	rows.add_child(buttons)
	var done := Style.button("Done", Style.HEAVY, 28)
	done.pressed.connect(_close)
	buttons.add_child(done)
	_hand = Style.button("", Style.SUN, 24)
	_hand.pressed.connect(func() -> void:
		TouchLayout.is_left_handed = not TouchLayout.is_left_handed
		_refresh())
	buttons.add_child(_hand)
	var reset := Style.button("Reset", Style.PAPER, 24)
	reset.pressed.connect(func() -> void:
		TouchLayout.reset()
		_refresh())
	buttons.add_child(reset)
	column.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.offset_top = 14
	_refresh()
	done.grab_focus()


func _refresh() -> void:
	_hand.text = "Left-handed" if TouchLayout.is_left_handed else "Right-handed"
	for bar in _bars:
		bar.queue_redraw()


func _close() -> void:
	TouchLayout.save()
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()


## Works with a mouse as well: a finger on the glass arrives as one.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragged = _touch.what_is_at(event.position) if event.pressed else ""
		if _dragged:
			_grip = _touch.spot(_dragged) - event.position
	elif event is InputEventMouseMotion and _dragged:
		_touch.move_to(_dragged, event.position + _grip)


## A row of ten pips with a button at each end.
func _add_bar(rows: Control, title: String, setting: String, ends: Vector2) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	rows.add_child(row)
	var label := Style.label(title, 24)
	label.custom_minimum_size.x = 130
	row.add_child(label)
	var get_value := func() -> float: return TouchLayout.size if setting == "size" else TouchLayout.fade
	var pips := Control.new()
	pips.custom_minimum_size = Vector2(196, 40)
	pips.draw.connect(func() -> void:
		var full := inverse_lerp(ends.x, ends.y, get_value.call()) * 8.0
		for i in 8:
			pips.draw_circle(Vector2(14 + i * 24, 20), 10, Style.INK, true, -1.0, true)
			pips.draw_circle(Vector2(14 + i * 24, 20), 7, Style.SUN if i < full - 0.1 or i == 0 else Style.PAPER, true, -1.0, true))
	_bars.append(pips)
	for way in [-1, 1]:
		var button := Style.button("-" if way < 0 else "+", Style.SUN, 24)
		button.custom_minimum_size.x = 64
		button.pressed.connect(func() -> void:
			var value := clampf(get_value.call() + way * (ends.y - ends.x) / 8.0, ends.x, ends.y)
			if setting == "size":
				TouchLayout.size = value
			else:
				TouchLayout.fade = value
			_refresh())
		row.add_child(button)
		if way < 0:
			row.add_child(pips)
