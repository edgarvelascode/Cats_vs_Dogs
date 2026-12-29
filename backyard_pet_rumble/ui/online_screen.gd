class_name OnlineScreen
extends CanvasLayer
## Finds somebody to fight on another device: a friend with a code, or
## whoever is looking right now.

signal back_wanted
## The player wants to fight the computer until somebody comes.
signal warm_up_wanted
signal name_wanted
signal leaderboard_wanted
## Only with `is_for_cup`.
signal one_device_wanted
signal cup_wanted(code: String)

const DIGITS := 5
const ROOM_NOTE := "You can leave the game in the meantime. The room stays open for an hour."
const SURE := "Really close it?"
const CHOICES: Array[Array] = [
	["Find a rival", "Fight whoever is looking right now", Color("ffb84a"), "fight"],
	["Make a room", "Get a code and send it to a friend", Color("8fdc9a"), "friends"],
	["Join a room", "Type in the code a friend sent you", Color("8ab8ff"), "duel"],
]

const CUP_CHOICES: Array[Array] = [
	["On this device", "Everybody shares one screen", Color("ffb84a"), "duel"],
	["Open an online cup", "Up to eight friends, each on their own phone or PC", Color("8fdc9a"), "friends"],
	["Join a cup", "Type in the code a friend sent you", Color("8ab8ff"), "online"],
]

## Asks how to play a Friends cup. Then there is no `link` and no `pet`.
var is_for_cup := false
var link: OnlineLink
var pet: PetData
## The code from a friend's link.
var invited_to := ""

var _column: VBoxContainer
var _code := ""
var _shown_code: Label
var _go: Button
## Shows trouble with the line while a room is open.
var _note: Label
var _close: Button
## The way back, on the first page.
var _corner: Node
## How good the connection to the server is.
var _line: Label


func _ready() -> void:
	add_child(Style.backdrop(preload("res://art/start.jpg"), Color(0.7, 0.68, 0.8)))
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 20)
	center.add_child(_column)
	if is_for_cup:
		_show_choices()
		return
	link.room_opened.connect(_show_room)
	link.searching.connect(func() -> void:
		_show_wait("Looking for a rival", "This can take a while when nobody else is online.")
		var warm_up := Style.button("Fight the computer while you wait", Style.HEAVY, 30)
		warm_up.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		warm_up.pressed.connect(warm_up_wanted.emit)
		_column.add_child(warm_up)
		_column.move_child(warm_up, -2)
		warm_up.grab_focus.call_deferred())
	link.friend_away.connect(func() -> void:
		_show_wait("Your friend is on the way", "The fight starts as soon as your friend is back in the game."))
	link.lost.connect(_show_problem)
	if invited_to:
		_show_wait("Knocking on the door", "")
		link.join_room(invited_to)
	elif OnlineLink.open_room_of_mine():
		_show_wait("Going back to your room", "")
		link.return_to_room()
	else:
		_show_choices()


func _process(_delta: float) -> void:
	if is_instance_valid(_note):
		_note.text = link.trouble if link.trouble else ROOM_NOTE
	if is_instance_valid(_line):
		_line.text = ConnectionSign.in_words(link)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()
	elif _shown_code and event is InputEventKey and event.pressed:
		var digit := (event as InputEventKey).unicode - 48
		if digit >= 0 and digit <= 9:
			_type(str(digit))
		elif (event as InputEventKey).keycode == KEY_BACKSPACE:
			_type("")


func go_back() -> void:
	if _close and _close.text != SURE:
		# The phone's back button is easily pressed on the way to another app.
		_close.text = SURE
		return
	back_wanted.emit()


func _clear(title: String) -> void:
	for child in _column.get_children():
		_column.remove_child(child)
		child.queue_free()
	if is_instance_valid(_corner):
		_corner.queue_free()
	_shown_code = null
	_note = null
	_line = null
	_close = null
	_column.add_child(Style.label(title, 60, Style.SUN, 22))


func _show_choices() -> void:
	_clear("Friends cup" if is_for_cup else "Online")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	_column.add_child(row)
	var actions: Array[Callable] = [one_device_wanted.emit, cup_wanted.emit.bind(""), _show_keypad]
	if link:
		actions = [link.find_rival, link.open_room, _show_keypad]
	var hint := Style.label("", 26, Style.PAPER, 12)
	for i in CHOICES.size():
		var choice := CUP_CHOICES[i] if is_for_cup else CHOICES[i]
		var tile := Style.card(Vector2(320, 300), 32)
		Style.mark(tile, false, choice[2])
		(tile.get_node("Title") as Label).text = choice[0]
		(tile.get_node("Picture") as TextureRect).texture = load("res://art/modes/%s.png" % choice[3])
		tile.focus_entered.connect(func() -> void: hint.text = choice[1])
		tile.mouse_entered.connect(tile.grab_focus)
		tile.pressed.connect(func() -> void:
			if i < 2 and link:
				_show_wait("Calling the server", "")
			actions[i].call())
		row.add_child(tile)
		if i == 0:
			tile.grab_focus.call_deferred()
	_column.add_child(hint)
	_corner = Style.corners(self, go_back).get_parent().get_parent()
	if is_for_cup:
		return
	_add_buttons([
		["%s: %s" % [Rivals.my_name(), Rivals.in_words(Rivals.total())], Style.SUN, _show_record],
		["Leaderboard", Style.SUN, leaderboard_wanted.emit],
		["Username", Style.PAPER, name_wanted.emit],
	])


func _add_buttons(which: Array[Array]) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	_column.add_child(row)
	for one in which:
		var button := Style.button(one[0], one[1], 28)
		button.pressed.connect(one[2])
		row.add_child(button)


## Everybody this player has fought, and how that went.
func _show_record() -> void:
	_clear("Your record")
	var rivals := Rivals.everybody()
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Style.box(Style.PAPER, 24, 6))
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_column.add_child(card)
	var inside := VBoxContainer.new()
	inside.add_theme_constant_override("separation", 10)
	card.add_child(inside)
	inside.add_child(Style.label(tr("In all: %s") % Rivals.in_words(Rivals.total()), 38, Style.HEAVY))
	if rivals.is_empty():
		inside.add_child(Style.label("Nobody yet. Go and find a rival!", 28))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(860, minf(rivals.size() * 66.0, 330.0))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inside.add_child(scroll)
	var list := GridContainer.new()
	list.columns = 3
	list.add_theme_constant_override("h_separation", 24)
	list.add_theme_constant_override("v_separation", 8)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for rival in rivals:
		var who := Style.label(Rivals.shown(rival.name), 30, Style.GUARD if Rivals.is_blocked(rival.id) else Style.SPECIAL)
		who.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		who.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(who)
		list.add_child(Style.label(Rivals.in_words(Vector2i(rival.wins, rival.losses)), 28))
		var more := Style.button("Blocked" if Rivals.is_blocked(rival.id) else "Block or report", Style.PAPER, 22)
		more.pressed.connect(func() -> void:
			var page := RivalCard.new()
			page.id = rival.id
			page.who = Rivals.shown(rival.name)
			page.closed.connect(_show_record)
			add_child(page))
		list.add_child(more)
	var back := Style.button("Back", Style.PAPER, 28)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(_show_choices)
	_column.add_child(back)
	back.grab_focus.call_deferred()


func _show_wait(title: String, note: String) -> void:
	_clear(tr(title) + "...")
	_add_pet()
	_column.add_child(Style.label(note, 26, Style.PAPER, 12))
	_line = Style.label("", 26, Style.SUN, 12)
	_column.add_child(_line)
	_add_back("Cancel")


func _show_room(code: String) -> void:
	_clear("Waiting for your friend")
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Style.box(Style.PAPER, 26, 6))
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.add_child(Style.label("  ".join(code.split("")), 120, Style.HEAVY))
	_column.add_child(card)
	_column.add_child(Style.label("Send the link, or let your friend pick Online, then Join a room, and type this in.", 26, Style.PAPER, 12))
	_note = Style.label(ROOM_NOTE, 26, Style.SUN, 12)
	_column.add_child(_note)
	_line = Style.label("", 26, Style.PAPER, 12)
	_column.add_child(_line)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	_column.add_child(row)
	var copy := Style.button("Invite a friend", Style.HEAVY, 32)
	copy.pressed.connect(func() -> void:
		if not Invite.share(code, OnlineLink.server()):
			copy.text = "Copied! Now paste it")
	row.add_child(copy)
	copy.grab_focus.call_deferred()
	_add_voice(row)
	_close = Style.button("Close the room", Style.PAPER, 28)
	_close.pressed.connect(go_back)
	row.add_child(_close)


func _show_keypad() -> void:
	_clear("Type in the code")
	_code = ""
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Style.box(Style.PAPER, 22, 5))
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_shown_code = Style.label("", 64, Style.HEAVY)
	_shown_code.custom_minimum_size.x = 400
	card.add_child(_shown_code)
	_column.add_child(card)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_column.add_child(grid)
	for digit in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]:
		var key := Style.button(digit, Style.SUN, 44)
		key.custom_minimum_size = Vector2(110, 90)
		key.pressed.connect(_type.bind(digit))
		grid.add_child(key)
		if digit == "1":
			key.grab_focus.call_deferred()
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	_column.add_child(row)
	var back := Style.button("Back", Style.PAPER, 28)
	back.pressed.connect(_show_choices)
	row.add_child(back)
	var undo := Style.button("Delete", Style.PAPER, 28)
	undo.pressed.connect(_type.bind(""))
	row.add_child(undo)
	if not is_for_cup:
		_add_voice(row)
	_go = Style.button("Join!", Style.HEAVY, 34)
	_go.pressed.connect(func() -> void:
		var code := _code
		if is_for_cup:
			cup_wanted.emit(code)
			return
		_show_wait("Knocking on the door", "")
		link.join_room(code))
	row.add_child(_go)
	_type("")


## The switch for talking to a friend, with the rules before the first time.
func _add_voice(row: Control) -> void:
	if not VoiceChat.is_possible():
		return
	var button := Style.button("Voice: on" if Sound.voice else "Voice: off", Style.SUN, 28)
	button.pressed.connect(func() -> void:
		VoiceRules.set_voice(not Sound.voice, self, func() -> void:
			if is_instance_valid(button):
				button.text = "Voice: on" if Sound.voice else "Voice: off"
				button.grab_focus()))
	row.add_child(button)


## Adds a digit, or takes one away.
func _type(digit: String) -> void:
	if digit == "":
		_code = _code.left(-1)
	elif _code.length() < DIGITS:
		_code += digit
	_shown_code.text = "  ".join(_code.rpad(DIGITS, "-").split(""))
	_go.disabled = _code.length() < DIGITS
	_go.modulate.a = 0.5 if _go.disabled else 1.0


func _show_problem(reason: String) -> void:
	_clear("Oh no")
	_add_pet()
	_column.add_child(Style.label(reason, 30, Style.PAPER, 12))
	_add_back("Back")


func _add_pet() -> void:
	var stage := Control.new()
	stage.custom_minimum_size = Vector2(300, 260)
	stage.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var model := PetModel.new(pet, Wardrobe.look_of(pet.name), 1)
	model.position = Vector2(150, 256)
	model.scale = Vector2.ONE * 1.05
	stage.add_child(model)
	_column.add_child(stage)


func _add_back(text: String) -> void:
	var back := Style.button(text, Style.PAPER, 28)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(go_back)
	_column.add_child(back)
	if text != "Back" or _column.get_child_count() == 4:
		back.grab_focus.call_deferred()
