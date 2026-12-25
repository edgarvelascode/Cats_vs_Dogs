class_name LeaderboardScreen
extends CanvasLayer
## Who has won the most rounds online, all over the world.

signal back_wanted

const MEDALS: Array[Color] = [Color("ffd04a"), Color("d4dbe6"), Color("e0a070")]
const ROW := Vector2(780, 52)

var _card: VBoxContainer
var _mine: Label


func _ready() -> void:
	add_child(Style.backdrop(preload("res://art/start.jpg"), Color(0.62, 0.58, 0.74)))
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	center.add_child(column)
	column.add_child(Style.label("Leaderboard", 60, Style.SUN, 22))
	column.add_child(Style.label("Most rounds won online", 26, Style.PAPER, 12))
	var paper := PanelContainer.new()
	paper.add_theme_stylebox_override("panel", Style.box(Style.PAPER, 24, 6))
	paper.custom_minimum_size = Vector2(860, 390)
	column.add_child(paper)
	_card = VBoxContainer.new()
	_card.alignment = BoxContainer.ALIGNMENT_CENTER
	paper.add_child(_card)
	_mine = Style.label("", 28, Style.SUN, 12)
	_mine.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	column.add_child(_mine)
	var back := Style.button("Back", Style.PAPER, 28)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(go_back)
	column.add_child(back)
	back.grab_focus.call_deferred()
	load_board()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()


func go_back() -> void:
	back_wanted.emit()


func load_board() -> void:
	_say("Calling the server")
	Server.ask(self, "board", { "me": Rivals.my_id() }, show_board)


## Takes the server's answer. See online_server/src/board.js.
func show_board(said: Dictionary) -> void:
	var top: Variant = said.get("top")
	if top is not Array:
		_say("Can't reach the server. Are you online?")
		var again := Style.button("Try again", Style.SUN, 28)
		again.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		again.pressed.connect(load_board)
		_card.add_child(again)
		return
	var me: Variant = said.get("me")
	if me is Dictionary:
		_mine.text = tr("You are number %d, with %s.") % [int(me.get("place", 0)), rounds(int(me.get("rounds", 0)))]
	else:
		_mine.text = tr("Win a round online to get on the board.")
	if top.is_empty():
		_say("Nobody yet. Go and find a rival!")
		return
	_clear()
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# Up and down scroll, for keys and gamepads.
	scroll.focus_mode = Control.FOCUS_ALL
	_card.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	for i: int in top.size():
		if top[i] is Dictionary:
			list.add_child(_make_row(i, top[i]))


static func rounds(count: int) -> String:
	return Style.say("1 round" if count == 1 else "%d rounds").replace("%d", str(count))


func _make_row(index: int, player: Dictionary) -> Control:
	var result := PanelContainer.new()
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.custom_minimum_size = ROW
	var is_me: bool = player.get("isMe") == true
	var paper := Style.box(MEDALS[index] if index < 3 else Color("f3e4c4"), 14, 5 if is_me else 0)
	paper.border_color = Style.HEAVY
	paper.content_margin_top = 4
	paper.content_margin_bottom = 4
	result.add_theme_stylebox_override("panel", paper)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	result.add_child(row)
	var place := Style.label(str(index + 1), 30, Style.HEAVY)
	place.custom_minimum_size.x = 54
	row.add_child(place)
	var who := Style.label(Rivals.shown(str(player.get("name", ""))), 30)
	who.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	who.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(who)
	row.add_child(Style.label(rounds(int(player.get("rounds", 0))), 26, Style.SPECIAL))
	return result


func _clear() -> void:
	for child in _card.get_children():
		_card.remove_child(child)
		child.queue_free()


func _say(text: String) -> void:
	_clear()
	_card.add_child(Style.label(text, 30))
