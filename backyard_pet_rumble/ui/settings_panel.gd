class_name SettingsPanel
extends CenterContainer
## Volumes and the like. Sits on top of the menu or the pause screen.

signal closed
signal backup_wanted

const DELETE := "Delete my online data"
const SURE := "Sure? Delete it"

## Offers to throw away all tournament progress. Not in the middle of a fight.
var can_reset := false

var _column: VBoxContainer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Style.box(Style.PAPER, 28, 7))
	add_child(card)
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 14)
	card.add_child(_column)
	_show_settings()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	Sound.save()
	closed.emit()
	queue_free()


func _clear() -> void:
	for child in _column.get_children():
		_column.remove_child(child)
		child.queue_free()


func _show_settings() -> void:
	_clear()
	_column.add_child(Style.label("Settings", 50))
	_add_volume("Music", "music_volume")
	_add_volume("Sounds", "sound_volume")
	# Two switches to a row, or the page would not fit.
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 34)
	grid.add_theme_constant_override("v_separation", 10)
	_column.add_child(grid)
	_add_switch(grid, "Pet introductions", "introductions")
	_add_switch(grid, "Screen shake", "shake")
	_add_switch(grid, "Yard surprises", "surprises")
	_add_switch(grid, "Vibration", "vibration")
	_add_switch(grid, "Emotes online", "emotes")
	if VoiceChat.is_possible() and OnlineLink.is_possible():
		var row := _add_row("Voice with friends", grid)
		var voice := Style.button("On" if Sound.voice else "Off", Style.SUN, 28)
		voice.custom_minimum_size.x = 120
		voice.pressed.connect(func() -> void:
			VoiceRules.set_voice(not Sound.voice, self, func() -> void:
				voice.text = "On" if Sound.voice else "Off"
				voice.grab_focus()))
		row.add_child(voice)
	var layout := Style.button("Phone buttons", Style.SUN, 28)
	layout.pressed.connect(func() -> void:
		var page := TouchEditor.new()
		page.closed.connect(layout.grab_focus)
		add_sibling(page))
	grid.add_child(layout)
	var language := Style.button("Language: English", Style.SUN, 28)
	language.pressed.connect(func() -> void:
		Sound.language = Sound.LANGUAGES[(Sound.LANGUAGES.find(Sound.language) + 1) % Sound.LANGUAGES.size()]
		Sound.apply()
		_show_settings())
	grid.add_child(language)
	if can_reset and OnlineLink.is_possible():
		var backup := Style.button("Backup code", Style.SUN, 28)
		backup.pressed.connect(func() -> void:
			Sound.save()
			backup_wanted.emit())
		grid.add_child(backup)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	_column.add_child(row)
	var done := Style.button("Done", Style.HEAVY)
	done.pressed.connect(_close)
	row.add_child(done)
	var credits := Style.button("Credits", Style.SUN)
	credits.pressed.connect(_show_credits)
	row.add_child(credits)
	if can_reset and OnlineLink.is_possible():
		var privacy := Style.button("Privacy", Style.SUN)
		privacy.pressed.connect(_show_privacy)
		row.add_child(privacy)
	if can_reset:
		var reset := Style.button("Start from scratch", Style.PAPER)
		reset.pressed.connect(_ask_to_reset.bind(reset))
		row.add_child(reset)
	done.grab_focus()


## The first press asks, the second one does it.
func _ask_to_reset(button: Button) -> void:
	if button.text == "Start from scratch":
		button.text = "Lose all wins?"
		return
	Ladder.forget_everything()
	Backup.forget() # Or it would lose everything, too.
	button.text = "All wins are gone"
	button.disabled = true


func _add_volume(title: String, setting: String) -> void:
	var row := _add_row(title)
	var less := Style.button("-", Style.SUN, 30)
	var pips := Control.new()
	pips.custom_minimum_size = Vector2(170, 50)
	pips.draw.connect(func() -> void:
		for i in Sound.STEPS:
			var at := Vector2(20 + i * 32, 25)
			pips.draw_circle(at, 13, Style.INK, true, -1.0, true)
			pips.draw_circle(at, 9, Style.SUN if i < Sound.get(setting) else Style.PAPER, true, -1.0, true))
	var more := Style.button("+", Style.SUN, 30)
	for pair: Array in [[less, -1], [more, 1]]:
		(pair[0] as Button).custom_minimum_size.x = 74
		(pair[0] as Button).pressed.connect(func() -> void:
			Sound.set(setting, clampi(Sound.get(setting) + pair[1], 0, Sound.STEPS))
			Sound.apply()
			pips.queue_redraw()
			if setting == "sound_volume":
				Sound.play(preload("res://sounds/smack.wav")))
	for part: Control in [less, pips, more]:
		row.add_child(part)


func _add_switch(grid: Control, title: String, setting: String) -> void:
	var row := _add_row(title, grid)
	var button := Style.button("On" if Sound.get(setting) else "Off", Style.SUN, 28)
	button.custom_minimum_size.x = 120
	button.pressed.connect(func() -> void:
		Sound.set(setting, not Sound.get(setting))
		button.text = "On" if Sound.get(setting) else "Off"
		if setting == "vibration":
			Sound.rumble(0.6))
	row.add_child(button)


func _add_row(title: String, into: Control = null) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var label := Style.label(title, 30)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.custom_minimum_size.x = 270
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	(into if into else _column).add_child(row)
	return row


func _show_credits() -> void:
	_clear()
	_column.add_child(Style.label("Credits", 44))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(860, 430)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_column.add_child(scroll)
	var text := Style.label(Credits.text(), 24)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(text)
	var back := Style.button("Back", Style.HEAVY)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(_show_settings)
	_column.add_child(back)
	back.grab_focus()


## What the game keeps about the player online, and the way to delete it. Google
## Play asks for both.
func _show_privacy() -> void:
	_clear()
	_column.add_child(Style.label("Privacy", 44))
	var text := Style.label("No ads and no trackers. Online, the server stores your username, a random number for you, the rounds you have won, reports, and your backup if you made one.", 26)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = 860
	_column.add_child(text)
	var policy := Style.button("Read the privacy policy", Style.SUN, 28)
	policy.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	policy.pressed.connect(func() -> void: OS.shell_open(OnlineLink.page("privacy")))
	_column.add_child(policy)
	var note := Style.label("Deleting takes your name and wins off the leaderboard and deletes your backup. Your pets and outfits on this device stay.", 26)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = 860
	_column.add_child(note)
	var delete := Style.button(DELETE, Style.PAPER, 28)
	delete.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_column.add_child(delete)
	var back := Style.button("Back", Style.HEAVY)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(_show_settings)
	_column.add_child(back)
	delete.pressed.connect(func() -> void:
		if delete.text != SURE:
			delete.text = SURE
			return
		delete.disabled = true
		delete.text = "Deleting..."
		Backup.delete_everything(self, func(problem: String) -> void:
			if not is_instance_valid(delete):
				return
			delete.disabled = false
			delete.text = DELETE
			delete.visible = problem != ""
			note.text = problem if problem else "Your online data is gone. You can pick a new username the next time you play online."))
	back.grab_focus()
