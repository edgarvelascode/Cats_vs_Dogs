class_name NameScreen
extends CanvasLayer
## Picks the username. It stays for a while, so the button asks twice.

signal picked
signal back_wanted

const SURE := "Sure? Keep it"

var _field: LineEdit
var _go: Button
var _note: Label
var _about := ""


func _ready() -> void:
	add_child(Style.backdrop(preload("res://art/start.jpg"), Color(0.7, 0.68, 0.8)))
	Style.stand_in_ring(self)
	# Everything is near the top, because a phone's keyboard covers the rest.
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.offset_top = 24
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	var back := Style.corners(self, go_back)
	if Rivals.my_name() == "":
		back.text = "Later"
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
	Style.dress_field(_field)
	_field.text_changed.connect(func(_text: String) -> void: _check())
	_field.editable = Rivals.days_to_keep() == 0
	_field.text_submitted.connect(func(_text: String) -> void: _finish())
	row.add_child(_field)
	_go = Style.button("That's me!", Style.HEAVY, 34)
	_go.pressed.connect(_finish)
	row.add_child(_go)
	_go.visible = _field.editable
	_about = tr("Everybody you fight online can see it, so better not use your full name.\nYou can change it once every %d days.") % Rivals.KEEP_DAYS
	var days := Rivals.days_to_keep()
	if days:
		_about = tr("You can change it again tomorrow." if days == 1 else "You can change it again in %d days.").replace("%d", str(days))
	var paper := PanelContainer.new()
	paper.add_theme_stylebox_override("panel", Style.box(Style.PAPER, 18, 4))
	paper.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_note = Style.label("", 25)
	paper.add_child(_note)
	column.add_child(paper)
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
	var is_ugly := Words.is_ugly(_field.text)
	_note.text = "Please pick a friendlier name." if is_ugly else _about
	_go.disabled = is_ugly or Rivals.clean(_field.text) == ""
	_go.modulate.a = 0.5 if _go.disabled else 1.0


func _finish() -> void:
	if _go.disabled or Words.is_ugly(Rivals.clean(_field.text)) or not _field.editable:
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
