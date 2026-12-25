class_name CryptRow
extends HBoxContainer
## The unseen row under the cards. Its cards are there and work, but nothing of
## them shows, apart from the picture on the side. The way in is right underneath
## one pet, and from there it goes on to the left and right. See Crypt.

var _cells: Array[Button] = []
var _door: Button
var _way_in: Button


## `above` is the card that leads down here, or null while nobody has it, and
## `at` is its column out of `columns`.
func fill(cards: Array[Button], above: Button, at: int, columns: int) -> void:
	_cells = cards
	_door = above
	modulate.a = 0.0
	mouse_filter = Control.MOUSE_FILTER_PASS
	add_theme_constant_override("separation", 9)
	var first := clampi(at - cards.size() / 2, 0, columns - cards.size())
	for i in first:
		var gap := Control.new()
		gap.custom_minimum_size = cards[0].custom_minimum_size
		gap.mouse_filter = Control.MOUSE_FILTER_PASS
		add_child(gap)
	for cell in cards:
		cell.visible = true
		add_child(cell)
		# Moving onto one is enough, because there is nothing else to see.
		cell.focus_entered.connect(func() -> void:
			_open(true)
			cell.pressed.emit())
	_open(false)
	if _door == null:
		return
	_way_in = cards[at - first]
	_way_in.mouse_filter = Control.MOUSE_FILTER_PASS
	_way_in.pressed.connect(_open.bind(true))
	_door.focus_entered.connect(func() -> void: _way_in.focus_mode = Control.FOCUS_ALL)


## Call when a card up there is picked.
func close() -> void:
	_open(false)


func _open(is_open: bool) -> void:
	for cell in _cells:
		cell.mouse_filter = Control.MOUSE_FILTER_PASS if is_open or cell == _way_in else Control.MOUSE_FILTER_IGNORE
		cell.focus_mode = Control.FOCUS_ALL if is_open else Control.FOCUS_NONE
	if _door == null or _way_in == null:
		return
	if _door.has_focus():
		_way_in.focus_mode = Control.FOCUS_ALL
	_door.focus_neighbor_bottom = _door.get_path_to(_way_in)
	for cell in _cells:
		cell.focus_neighbor_top = cell.get_path_to(_door)
