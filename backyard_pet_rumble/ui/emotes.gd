class_name Emotes
extends Control
## A few set phrases for online fights, and the bubbles they show up in. There
## is no way to type anything else.

signal chosen(index: int)

const LINES: Array[String] = ["Hi!", "Nice one!", "Ouch!", "Ha ha!", "So close!", "Good fight!"]
## Seconds between two of them, and how long each one shows.
const PAUSE := 1.5
const STAYS := 2.4

var _opener: Button
var _row: HBoxContainer
var _bubbles: Array[Control] = [null, null]
var _wait := 0.0
var _marked := 0
var _is_stick_out := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_opener = Style.button("Hi!", Style.SUN, 22)
	_opener.focus_mode = Control.FOCUS_NONE
	_opener.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_opener.offset_left = 42
	_opener.offset_right = 118
	_opener.offset_top = 112
	add_child(_opener)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 8)
	add_child(_row)
	for i in LINES.size():
		var line := Style.button(LINES[i] if Controls.is_touching else "%d  %s" % [i + 1, tr(LINES[i])], Style.PAPER, 22)
		line.focus_mode = Control.FOCUS_NONE
		_row.add_child(line)
	_row.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_row.offset_top = 172
	_row.visible = false


func _process(delta: float) -> void:
	_wait = maxf(0.0, _wait - delta)
	_opener.modulate.a = 0.5 if _wait > 0.0 else 1.0


## Buttons only follow the first finger, so touches are looked up here.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventKey and event.pressed and not event.is_echo():
		var index := (event as InputEventKey).physical_keycode - KEY_1
		if index >= 0 and index < LINES.size():
			_choose(index)
	elif event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_RIGHT_STICK:
		if _row.visible:
			_choose(_marked)
		else:
			_open(true)
	elif event is InputEventJoypadMotion and event.axis == JOY_AXIS_RIGHT_X and _row.visible:
		var is_out := absf(event.axis_value) > 0.6
		if is_out and not _is_stick_out:
			_mark(posmod(_marked + int(signf(event.axis_value)), LINES.size()))
		_is_stick_out = is_out
	elif event is InputEventScreenTouch and event.pressed or event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
		var at: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if _opener.get_rect().has_point(at):
			_open(not _row.visible)
			get_viewport().set_input_as_handled()
		elif _row.visible and _row.get_rect().has_point(at):
			for i in LINES.size():
				if (_row.get_child(i) as Control).get_rect().has_point(at - _row.position):
					_choose(i)
			get_viewport().set_input_as_handled()


func _open(on: bool) -> void:
	_row.visible = on
	_mark(0 if on and not Controls.is_touching else -1)


func _mark(index: int) -> void:
	_marked = maxi(index, 0)
	for i in LINES.size():
		Style.mark(_row.get_child(i), i == index, Style.PAPER)


func _choose(index: int) -> void:
	_open(false)
	if _wait > 0.0:
		return
	_wait = PAUSE
	chosen.emit(index)


## Shows a phrase next to the name of the pet on this side.
func say(side: int, index: int) -> void:
	if index < 0 or index >= LINES.size():
		return
	if is_instance_valid(_bubbles[side]):
		_bubbles[side].queue_free()
	var bubble := PanelContainer.new()
	bubble.add_theme_stylebox_override("panel", Style.box(Style.PAPER, 24, 5))
	bubble.add_child(Style.label(LINES[index], 34))
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bubble)
	_bubbles[side] = bubble
	bubble.reset_size()
	bubble.position = Vector2(54.0 if side == 0 else size.x - 54.0 - bubble.size.x, 186)
	bubble.pivot_offset = Vector2(0.0 if side == 0 else bubble.size.x, 0)
	bubble.scale = Vector2.ZERO
	var show := bubble.create_tween()
	show.tween_property(bubble, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	show.tween_interval(STAYS)
	show.tween_property(bubble, "scale", Vector2.ZERO, 0.15)
	show.tween_callback(bubble.queue_free)
	Sound.play(preload("res://sounds/bell.wav"), 1.8, -14.0)
