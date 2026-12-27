class_name RivalCard
extends CenterContainer
## What to do about somebody met online: block, or report. Sits on top of the
## screen it was opened from.

signal closed
signal blocked

var id := ""
var who := ""

var _column: VBoxContainer
var _note: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Style.box(Style.PAPER, 28, 7))
	add_child(card)
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 12)
	card.add_child(_column)
	var title := Style.label(who, 48, Style.SPECIAL)
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_column.add_child(title)
	_note = Style.label("", 24)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size.x = 620
	_column.add_child(_note)
	var block := Style.button("", Style.HEAVY, 28)
	block.pressed.connect(func() -> void:
		Rivals.block(id, who, not Rivals.is_blocked(id))
		if Rivals.is_blocked(id):
			blocked.emit()
		_show_block(block))
	_column.add_child(block)
	_show_block(block)
	for reason: Array in [["Report an ugly name", "name"], ["Report unfair play", "unfair"], ["Report what they said", "voice"]]:
		var report := Style.button(reason[0], Style.SUN, 28)
		report.pressed.connect(_report.bind(report, reason[1]))
		_column.add_child(report)
	var back := Style.button("Back", Style.PAPER, 28)
	back.pressed.connect(_close)
	_column.add_child(back)
	back.grab_focus.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	closed.emit()
	queue_free()


func _show_block(button: Button) -> void:
	var is_blocked := Rivals.is_blocked(id)
	button.text = "Unblock" if is_blocked else "Block"
	_note.text = "You two won't meet online anymore." if is_blocked else "A blocked player can't fight you online. They won't be told."


## Whoever reports somebody wants to be rid of them, too.
func _report(button: Button, why: String) -> void:
	button.disabled = true
	button.text = "Sending..."
	Server.ask(self, "report", { "by": Rivals.my_id(), "about": id, "name": who, "why": why }, func(said: Dictionary) -> void:
		if said.has("error"):
			button.disabled = false
			button.text = "That didn't work. Try again?"
			return
		button.text = "Thank you! We'll look at it."
		Rivals.block(id, who)
		blocked.emit()
		_show_block(_column.get_child(2)))
