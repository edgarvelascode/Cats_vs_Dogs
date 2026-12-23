class_name TouchControls
extends Control
## On-screen thumb stick and buttons. The stick appears wherever the left
## thumb lands. Shown on touchscreens only. Two people on one phone each have a
## set on their own half of the screen.

const STICK_RADIUS := 92.0
## Half a screen has less room.
const HALF_SCALE := 0.8
## Which half of the screen to stay on. WHOLE is for one person.
const WHOLE := -1
const DEAD_ZONE := 0.28
const HOP_ZONE := 0.62
## Name, colour, radius and distance from the bottom right corner.
const BUTTONS := {
	"toss": ["Toss", Style.TOSS, 56.0, Vector2(424, 88)],
	"quick": ["Quick", Style.QUICK, 62.0, Vector2(286, 92)],
	"heavy": ["Heavy", Style.HEAVY, 62.0, Vector2(142, 92)],
	"special": ["Special", Style.SPECIAL, 60.0, Vector2(212, 216)],
	"guard": ["Guard", Style.GUARD, 52.0, Vector2(78, 224)],
	"big_move": ["BIG", Style.BIG, 52.0, Vector2(344, 220)],
}
## What to tell somebody who asks how to do something.
const HOW := {
	"left": "Stick", "right": "", "hop": "Stick up", "guard": "Guard", "toss": "Toss",
	"quick": "Quick", "heavy": "Heavy", "special": "Special", "big_move": "BIG",
}

var fighter: Fighter
## WHOLE, or 0 for the left half of the screen and 1 for the right half.
var half := WHOLE
## Who these are for, when that needs saying.
var player := ""
## Set when this person plays on something else.
var is_off := false:
	set(value):
		is_off = value
		visible = visible and not is_off

var _stick_finger := -1
var _stick_center := Vector2.ZERO
var _stick := Vector2.ZERO
var _fingers := {} ## finger -> button it is holding
var _pressed := {}
var _was_up := false
var _area: Rect2:
	get:
		return Rect2(Vector2.ZERO, size) if half == WHOLE else Rect2(size.x / 2.0 * half, 0, size.x / 2.0, size.y)
var _scale: float:
	get:
		return 1.0 if half == WHOLE else HALF_SCALE


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = DisplayServer.is_touchscreen_available() and not is_off


## Adds what the thumbs are doing to `input`. Call once a frame.
func add_to(input: FightInput) -> void:
	if absf(_stick.x) > DEAD_ZONE:
		input.move = signf(_stick.x)
	var up := _stick.y < -HOP_ZONE
	if up and not _was_up:
		input.hop = true
	_was_up = up
	if "guard" in _fingers.values():
		input.guard = true
	for button in _pressed:
		if button != "guard":
			input.set(button, true)
	_pressed.clear()


func _input(event: InputEvent) -> void:
	if is_off:
		return
	if event is InputEventScreenTouch:
		visible = true
		# With the "expand" stretch mode the canvas and the screen can differ.
		var at: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if event.pressed:
			_finger_down(event.index, at)
		else:
			_finger_up(event.index)
		queue_redraw()
	elif event is InputEventScreenDrag and event.index == _stick_finger:
		var at: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		_stick = ((at - _stick_center) / (STICK_RADIUS * _scale)).limit_length(1.0)
		queue_redraw()


func _notification(what: int) -> void:
	# A finger lifted while the game is paused or hidden is never reported.
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_fingers.clear()
		_finger_up(_stick_finger)


func _finger_down(finger: int, at: Vector2) -> void:
	if not _area.has_point(at):
		return
	for button in BUTTONS:
		if at.distance_to(_place(button)) <= (BUTTONS[button][2] + 14.0) * _scale:
			_fingers[finger] = button
			_pressed[button] = true
			return
	if at.x < _area.position.x + _area.size.x * (0.45 if half == WHOLE else 0.38) and at.y > size.y * 0.25 and _stick_finger == -1:
		_stick_finger = finger
		_stick_center = at
		_stick = Vector2.ZERO


func _finger_up(finger: int) -> void:
	_fingers.erase(finger)
	if finger == _stick_finger:
		_stick_finger = -1
		_stick = Vector2.ZERO


func _place(button: String) -> Vector2:
	return _area.end - BUTTONS[button][3] * _scale


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	var center := _stick_center if _stick_finger != -1 else Vector2(_area.position.x, _area.end.y) + Vector2(170, -160) * _scale
	var reach := STICK_RADIUS * _scale
	if half == 1:
		draw_line(_area.position + Vector2(0, _area.size.y * 0.62), Vector2(_area.position.x, _area.end.y), Color(1, 1, 1, 0.45), 4.0)
	if player:
		_draw_words(Vector2(_area.position.x + 170 * _scale, _area.end.y - 34 * _scale), player, 26, 8)
	draw_circle(center, reach, Color(1, 1, 1, 0.28))
	draw_arc(center, reach, 0, TAU, 48, Color(1, 1, 1, 0.8), 5.0, true)
	draw_circle(center + _stick * reach * 0.6, 42.0 * _scale, Color(Style.INK, 0.75))

	for button in BUTTONS:
		if button == "big_move" and not fighter.has_big_move():
			continue
		var held: bool = button in _fingers.values()
		var at := _place(button)
		var radius: float = BUTTONS[button][2] * _scale * (0.92 if held else 1.0)
		var color: Color = BUTTONS[button][1]
		if button == "special":
			_draw_special(at, radius, color)
		else:
			var empty: bool = button == "toss" and fighter.tosses_left == 0
			draw_circle(at, radius, Color(color.darkened(0.55) if empty else color, 0.78))
		draw_arc(at, radius, 0, TAU, 48, Color.WHITE, 5.0, true)
		_draw_words(at, BUTTONS[button][0], roundi(26 * _scale))
		if button == "toss":
			for i in fighter.tosses_left:
				draw_circle(at + Vector2((i - 1) * 18.0, 27.0) * _scale, 6.0 * _scale, Color.WHITE)


## The Special button fills up like a clock. It shows whichever special the
## stick would pick right now.
func _draw_special(at: Vector2, radius: float, color: Color) -> void:
	var toward := _stick.x * fighter.facing > DEAD_ZONE
	var share := fighter.recharge_share(fighter.pet.special_2 if toward else fighter.pet.special_1)
	if share >= 1.0:
		draw_circle(at, radius, Color(color, 0.78))
		return
	draw_circle(at, radius, Color(color.darkened(0.55), 0.8))
	var points := PackedVector2Array([at])
	for i in 33:
		points.append(at + Vector2.UP.rotated(TAU * share * i / 32.0) * radius)
	if share > 0.02:
		draw_colored_polygon(points, Color(color, 0.78))


func _draw_words(at: Vector2, words: String, font_size: int, outline := 0) -> void:
	var font := get_theme_default_font()
	var width := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	if outline:
		draw_string_outline(font, at + Vector2(-width / 2.0, font_size * 0.35), words,
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline, Style.INK)
	draw_string(font, at + Vector2(-width / 2.0, font_size * 0.35), words,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)
