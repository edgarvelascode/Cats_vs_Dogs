class_name TouchControls
extends Control
## On-screen thumb stick and buttons. The stick appears wherever the left
## thumb lands. Shown on touchscreens only.

const STICK_RADIUS := 92.0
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

var fighter: Fighter

var _stick_finger := -1
var _stick_center := Vector2.ZERO
var _stick := Vector2.ZERO
var _fingers := {} ## finger -> button it is holding
var _pressed := {}
var _was_up := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = DisplayServer.is_touchscreen_available()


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
		_stick = ((at - _stick_center) / STICK_RADIUS).limit_length(1.0)
		queue_redraw()


func _notification(what: int) -> void:
	# A finger lifted while the game is paused or hidden is never reported.
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_fingers.clear()
		_finger_up(_stick_finger)


func _finger_down(finger: int, at: Vector2) -> void:
	for button in BUTTONS:
		if at.distance_to(_place(button)) <= BUTTONS[button][2] + 14.0:
			_fingers[finger] = button
			_pressed[button] = true
			return
	if at.x < size.x * 0.45 and at.y > size.y * 0.25 and _stick_finger == -1:
		_stick_finger = finger
		_stick_center = at
		_stick = Vector2.ZERO


func _finger_up(finger: int) -> void:
	_fingers.erase(finger)
	if finger == _stick_finger:
		_stick_finger = -1
		_stick = Vector2.ZERO


func _place(button: String) -> Vector2:
	return size - BUTTONS[button][3]


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	var center := _stick_center if _stick_finger != -1 else Vector2(170, size.y - 160)
	draw_circle(center, STICK_RADIUS, Color(1, 1, 1, 0.28))
	draw_arc(center, STICK_RADIUS, 0, TAU, 48, Color(1, 1, 1, 0.8), 5.0, true)
	draw_circle(center + _stick * STICK_RADIUS * 0.6, 42.0, Color(Style.INK, 0.75))

	for button in BUTTONS:
		if button == "big_move" and not fighter.has_big_move():
			continue
		var held: bool = button in _fingers.values()
		var at := _place(button)
		var radius: float = BUTTONS[button][2] * (0.92 if held else 1.0)
		var color: Color = BUTTONS[button][1]
		if button == "special":
			_draw_special(at, radius, color)
		else:
			var empty: bool = button == "toss" and fighter.tosses_left == 0
			draw_circle(at, radius, Color(color.darkened(0.55) if empty else color, 0.78))
		draw_arc(at, radius, 0, TAU, 48, Color.WHITE, 5.0, true)
		_draw_words(at, BUTTONS[button][0], 26)
		if button == "toss":
			for i in fighter.tosses_left:
				draw_circle(at + Vector2((i - 1) * 18.0, 27.0), 6.0, Color.WHITE)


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


func _draw_words(at: Vector2, words: String, font_size: int) -> void:
	var font := get_theme_default_font()
	var width := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, at + Vector2(-width / 2.0, font_size * 0.35), words,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)
