class_name BackupScreen
extends CanvasLayer
## Shows the code that brings all progress back on another phone, and takes one.

signal back_wanted

const SURE := "Sure? Replace it"

var _column: VBoxContainer
var _note: Label
var _field: LineEdit
var _go: Button


func _ready() -> void:
	add_child(Style.backdrop(preload("res://art/start.jpg"), Color(0.7, 0.68, 0.8)))
	Style.stand_in_ring(self)
	# Everything is near the top, because a phone's keyboard covers the rest.
	_column = VBoxContainer.new()
	_column.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_column.offset_top = 14
	_column.add_theme_constant_override("separation", 16)
	add_child(_column)
	Style.corners(self, go_back)
	_show_code()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()


func go_back() -> void:
	if _field:
		_show_code()
	else:
		back_wanted.emit()


func _clear(title: String) -> void:
	for child in _column.get_children():
		_column.remove_child(child)
		child.queue_free()
	_field = null
	_column.add_child(Style.label(title, 52, Style.SUN, 20))


func _add_note(text: String) -> void:
	var paper := PanelContainer.new()
	paper.add_theme_stylebox_override("panel", Style.box(Style.PAPER, 18, 4))
	paper.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_note = Style.label(text, 25)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size.x = 940
	paper.add_child(_note)
	_column.add_child(paper)


func _add_row(buttons: Array[Button]) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	_column.add_child(row)
	for button in buttons:
		row.add_child(button)
	buttons[0].grab_focus.call_deferred()


func _show_code() -> void:
	_clear("Backup code")
	var type := Style.button("I have a code", Style.SUN, 28)
	type.pressed.connect(_show_field)
	var code := Backup.code()
	if code == "":
		_add_note("Your pets, outfits, wins and record are only on this phone. With a backup code, you can bring them back on another one.")
		var make := Style.button("Make a backup", Style.HEAVY, 34)
		make.disabled = not Progress.exists()
		make.modulate.a = 0.5 if make.disabled else 1.0
		if make.disabled:
			_note.text = "There is nothing to back up yet. Win a fight first! If you have a code from another phone, you can type it in."
		make.pressed.connect(func() -> void:
			make.disabled = true
			make.text = "Saving..."
			Backup.start(self, func(problem: String) -> void:
				_show_code()
				if problem:
					_note.text = problem))
		_add_row([make, type])
		return
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Style.box(Style.PAPER, 26, 6))
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var shown := Style.label(Backup.in_groups(code), 68, Style.HEAVY)
	card.add_child(shown)
	_column.add_child(card)
	_add_note("Write it down, or take a screenshot. The backup keeps itself up to date.\nKeep the code to yourself. Whoever types it in takes your progress over.")
	var copy := Style.button("Copy it", Style.HEAVY, 34)
	copy.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(Backup.in_groups(code))
		copy.text = "Copied!")
	_add_row([copy, type])
	Backup.keep_up(self, func(problem: String) -> void:
		if Backup.code() == "":
			_show_code()
			_note.text = "Another phone has taken this backup over. Make a new one for this phone."
		elif problem:
			_note.text = problem)


func _show_field() -> void:
	_clear("Type in your backup code")
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	_column.add_child(row)
	_field = LineEdit.new()
	_field.custom_minimum_size = Vector2(560, 84)
	_field.max_length = 20
	_field.placeholder_text = "ABCD-EFGH-JKMN"
	_field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	Style.dress_field(_field)
	row.add_child(_field)
	_go = Style.button("Bring it back", Style.HEAVY, 32)
	_go.pressed.connect(_finish)
	row.add_child(_go)
	_add_note("This replaces the progress on this phone with the one from the backup.")
	_field.text_changed.connect(func(_text: String) -> void: _check())
	_field.text_submitted.connect(func(_text: String) -> void: _finish())
	_check()
	_field.grab_focus.call_deferred()


func _check() -> void:
	_go.text = "Bring it back"
	_go.disabled = Backup.tidy(_field.text).length() < Backup.LENGTH
	_go.modulate.a = 0.5 if _go.disabled else 1.0


func _finish() -> void:
	if _go.disabled:
		return
	if _go.text != SURE and Progress.exists():
		_go.text = SURE
		_go.grab_focus()
		return
	_go.disabled = true
	_go.text = "Fetching..."
	Backup.take(self, Backup.tidy(_field.text), func(problem: String) -> void:
		if problem:
			_check()
			_note.text = problem
			return
		_show_code()
		_note.text = "Everything is back! This phone keeps the backup up to date from now on.")
