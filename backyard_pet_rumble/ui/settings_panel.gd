class_name SettingsPanel
extends CenterContainer
## Volumes and the like. Sits on top of the menu or the pause screen.

signal closed
signal backup_wanted

const DELETE := "Delete my online data"
const SURE := "Sure? Delete it"

## Offers to throw away all tournament progress. Not in the middle of a fight.
var can_reset := false

const TABS: Array[String] = ["Sound and language", "Fights", "Your game"]

var _tab := 0
var _column: VBoxContainer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	draw.connect(func() -> void: draw_rect(Rect2(Vector2.ZERO, size), Color(Style.INK, 0.6)))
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
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 12)
	_column.add_child(tabs)
	for i in TABS.size():
		var tab := Style.button(TABS[i], Style.SUN if i == _tab else Style.PAPER, 28)
		tab.custom_minimum_size.x = 250
		tab.pressed.connect(func() -> void:
			_tab = i
			_show_settings())
		tabs.add_child(tab)
		if i == _tab:
			tab.grab_focus.call_deferred()
	# Every tab is as tall as the others, so that nothing jumps.
	var page := VBoxContainer.new()
	page.custom_minimum_size = Vector2(860, 330)
	page.alignment = BoxContainer.ALIGNMENT_CENTER
	page.add_theme_constant_override("separation", 14)
	_column.add_child(page)
	[_fill_sound, _fill_fights, _fill_game][_tab].call(page)
	var done := Style.button("Done", Style.HEAVY)
	done.custom_minimum_size.x = 220
	done.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	done.pressed.connect(_close)
	_column.add_child(done)


func _fill_sound(page: Control) -> void:
	_add_volume(page, "Music", "music_volume")
	_add_volume(page, "Sounds", "sound_volume")
	_add_switch(page, "Vibration", "vibration")
	if VoiceChat.is_possible() and OnlineLink.is_possible():
		var voice := Style.button("On" if Sound.voice else "Off", Style.SUN, 28)
		voice.custom_minimum_size.x = 342
		voice.pressed.connect(func() -> void:
			VoiceRules.set_voice(not Sound.voice, self, func() -> void:
				voice.text = "On" if Sound.voice else "Off"
				voice.grab_focus()))
		_add_row("Voice with friends", page).add_child(voice)
	var language := Style.button("Language: English", Style.SUN, 28)
	language.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	language.pressed.connect(func() -> void:
		Sound.language = Sound.LANGUAGES[(Sound.LANGUAGES.find(Sound.language) + 1) % Sound.LANGUAGES.size()]
		Sound.apply()
		_show_settings())
	page.add_child(language)


func _fill_fights(page: Control) -> void:
	_add_switch(page, "Pet introductions", "introductions")
	_add_switch(page, "Screen shake", "shake")
	_add_switch(page, "Yard surprises", "surprises")
	_add_switch(page, "Emotes online", "emotes")
	var layout := Style.button("Phone buttons", Style.SUN, 28)
	layout.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	layout.pressed.connect(func() -> void:
		var editor := TouchEditor.new()
		editor.closed.connect(layout.grab_focus)
		add_sibling(editor))
	page.add_child(layout)


func _fill_game(page: Control) -> void:
	var is_online := can_reset and OnlineLink.is_possible()
	if is_online:
		_add_wide(page, "Backup code", Style.SUN).pressed.connect(func() -> void:
			Sound.save()
			backup_wanted.emit())
		_add_wide(page, "Privacy", Style.SUN).pressed.connect(_show_privacy)
	_add_wide(page, "Credits", Style.SUN).pressed.connect(_show_credits)
	if can_reset:
		var reset := _add_wide(page, "Start from scratch", Style.PAPER)
		reset.pressed.connect(_ask_to_reset.bind(reset))


func _add_wide(page: Control, text: String, color: Color) -> Button:
	var button := Style.button(text, color, 28)
	button.custom_minimum_size.x = 380
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	page.add_child(button)
	return button


## The first press asks, the second one does it.
func _ask_to_reset(button: Button) -> void:
	if button.text == "Start from scratch":
		button.text = "Lose all wins?"
		return
	Ladder.forget_everything()
	Backup.forget() # Or it would lose everything, too.
	button.text = "All wins are gone"
	button.disabled = true


func _add_volume(page: Control, title: String, setting: String) -> void:
	var row := _add_row(title, page)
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


func _add_switch(page: Control, title: String, setting: String) -> void:
	var row := _add_row(title, page)
	var button := Style.button("On" if Sound.get(setting) else "Off", Style.SUN, 28)
	# As wide as the volumes, so that everything lines up.
	button.custom_minimum_size.x = 342
	button.pressed.connect(func() -> void:
		Sound.set(setting, not Sound.get(setting))
		button.text = "On" if Sound.get(setting) else "Off"
		if setting == "vibration":
			Sound.rumble(0.6))
	row.add_child(button)


func _add_row(title: String, page: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	var label := Style.label(title, 30)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.custom_minimum_size.x = 340
	row.add_child(label)
	page.add_child(row)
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
	var back := Style.button("Back", Style.PAPER)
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
	var back := Style.button("Back", Style.PAPER)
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
