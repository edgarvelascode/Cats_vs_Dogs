class_name NameScreen
extends CanvasLayer
## Picks the username. It stays for a while, so the button asks twice.

signal picked
signal back_wanted

const SURE := "Sure? Keep it"

var _field: LineEdit
var _go: Button


func _ready() -> void:
	add_child(Style.backdrop(preload("res://art/start.jpg"), Color(0.7, 0.68, 0.8)))
	# Everything is near the top, because a phone's keyboard covers the rest.
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.offset_top = 24
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	column.add_child(Style.label("Pick your username" if Rivals.my_name() == "" else "Your username", 52, Style.SUN, 20))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	column.add_child(row)
	_field = LineEdit.new()
	_field.custom_minimum_size = Vector2(430, 84)
	_field.max_length = Rivals.LONGEST_NAME
	_field.placeholder_text = "Username"
	_field.text = Rivals.my_name()
	_field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_field.add_theme_font_size_override("font_size", 44)
	_field.add_theme_color_override("font_color", Style.INK)
	_field.add_theme_color_override("font_placeholder_color", Color(Style.INK, 0.4))
	_field.add_theme_color_override("caret_color", Style.HEAVY)
	_field.add_theme_color_override("font_uneditable_color", Style.INK)
	for state in ["normal", "focus", "read_only"]:
		_field.add_theme_stylebox_override(state, Style.box(Style.PAPER))
	_field.text_changed.connect(func(_text: String) -> void: _check())
	_field.editable = Rivals.days_to_keep() == 0
	_field.text_submitted.connect(func(_text: String) -> void: _finish())
	row.add_child(_field)
	_go = Style.button("That's me!", Style.HEAVY, 34)
	_go.pressed.connect(_finish)
	row.add_child(_go)
	_go.visible = _field.editable
	var back := Style.button("Back" if Rivals.my_name() else "Later", Style.PAPER, 28)
	back.pressed.connect(back_wanted.emit)
	row.add_child(back)
	var note := "Everybody you fight online can see it, so better not use your full name.\nYou can change it once every %d days." % Rivals.KEEP_DAYS
	var days := Rivals.days_to_keep()
	if days:
		note = "You can change it again in %d %s." % [days, "day" if days == 1 else "days"]
	column.add_child(Style.label(note, 24, Style.PAPER, 12))
	_check()
	if _field.editable:
		_field.grab_focus.call_deferred()
	else:
		back.grab_focus.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()


func go_back() -> void:
	back_wanted.emit()


func _check() -> void:
	_go.text = "That's me!"
	_go.disabled = Rivals.clean(_field.text) == ""
	_go.modulate.a = 0.5 if _go.disabled else 1.0


func _finish() -> void:
	if _go.disabled or not _field.editable:
		return
	if Rivals.clean(_field.text) == Rivals.my_name():
		back_wanted.emit()
	elif _go.text != SURE:
		_field.text = Rivals.clean(_field.text)
		_go.text = SURE
		_go.grab_focus()
	else:
		Rivals.call_me(_field.text)
		picked.emit()
