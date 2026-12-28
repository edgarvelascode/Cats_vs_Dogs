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
## How far up the stick makes a hop, also on the way to a side. It has to come
## back down to the second one before the next hop.
const HOP_ZONE := 0.5
const HOP_REST := 0.3
## How much is left of a button in front of a pet.
const FADED := 0.3
## Name, colour and radius. TouchLayout knows where they go.
const BUTTONS := {
	"toss": ["Toss", Style.TOSS, 56.0],
	"quick": ["Quick", Style.QUICK, 62.0],
	"heavy": ["Heavy", Style.HEAVY, 62.0],
	"special": ["Special", Style.SPECIAL, 60.0],
	"guard": ["Guard", Style.GUARD, 52.0],
	"big_move": ["BIG", Style.BIG, 52.0],
	"swap": ["Swap", Color("2fae9c"), 48.0],
}
## What to tell somebody who asks how to do something.
const HOW := {
	"left": "Stick", "right": "", "hop": "Stick up", "guard": "Guard", "toss": "Toss",
	"quick": "Quick", "heavy": "Heavy", "special": "Special", "big_move": "BIG", "swap": "Swap",
}

var fighter: Fighter
## Whether there is a partner to swap with.
var has_partner := false
## WHOLE, or 0 for the left half of the screen and 1 for the right half.
var half := WHOLE
## Who these are for, when that needs saying.
var player := ""
## Only to look at and to drag around. See TouchEditor.
var is_sample := false
## Set when this person plays on something else.
var is_off := false:
	set(value):
		is_off = value
		visible = visible and not is_off

## Where the pets are on the screen. Whatever covers one of them fades.
var pets_at: Array[Rect2] = []
var _shown := {} ## What it is -> how much of it shows, up to 1.

var _stick_finger := -1
var _stick_center := Vector2.ZERO
var _stick := Vector2.ZERO
var _fingers := {} ## finger -> button it is holding
var _pressed := {}
var _is_up := false
## A hop since the last frame, and which way it goes. A flick can be over before
## the next frame.
var _has_hopped := false
var _hop_way := 0.0
var _area: Rect2:
	get:
		return Rect2(Vector2.ZERO, size) if half == WHOLE else Rect2(size.x / 2.0 * half, 0, size.x / 2.0, size.y)
## The part of it that has room for buttons.
var _room: Rect2:
	get:
		# The buttons at home are some way from the edge already.
		var cut := maxf(0.0, SafeArea.side(self) - 20.0)
		return _area.grow_individual(-cut if half != 1 else 0.0, 0.0, -cut if half != 0 else 0.0, 0.0)
var _scale: float:
	get:
		# Half a screen has no room for larger ones.
		return TouchLayout.size if half == WHOLE else HALF_SCALE * minf(TouchLayout.size, 1.0)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	TouchLayout.ensure_loaded()
	visible = is_sample or DisplayServer.is_touchscreen_available() and not is_off


## Adds what the thumbs are doing to `input`. Call once a frame.
func add_to(input: FightInput) -> void:
	if absf(_stick.x) > DEAD_ZONE:
		input.move = signf(_stick.x)
	if _has_hopped:
		_has_hopped = false
		input.hop = true
		if input.move == 0.0:
			input.move = _hop_way
	if "guard" in _fingers.values():
		input.guard = true
	for button in _pressed:
		if button != "guard":
			input.set(button, true)
	_pressed.clear()


func _input(event: InputEvent) -> void:
	if is_off or is_sample:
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
		_push_stick(at)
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
		if button == "swap" and not has_partner:
			continue
		if at.distance_to(_place(button)) <= (BUTTONS[button][2] + 14.0) * _scale:
			_fingers[finger] = button
			_pressed[button] = true
			return
	var across := (at.x - _area.position.x) / _area.size.x
	if TouchLayout.is_left_handed:
		across = 1.0 - across
	if across < (0.45 if half == WHOLE else 0.38) and at.y > size.y * 0.25 and _stick_finger == -1:
		_stick_finger = finger
		_stick_center = at
		_stick = Vector2.ZERO


## The stick comes along when the thumb goes too far, so any change of direction
## counts at once.
func _push_stick(at: Vector2) -> void:
	var reach := STICK_RADIUS * _scale
	_stick = (at - _stick_center) / reach
	if _stick.length() > 1.0:
		_stick = _stick.normalized()
		_stick_center = at - _stick * reach
	if _is_up:
		_is_up = _stick.y < -HOP_REST
	elif _stick.y < -HOP_ZONE:
		_is_up = true
		_has_hopped = true
		_hop_way = signf(_stick.x) if absf(_stick.x) > DEAD_ZONE else 0.0


func _finger_up(finger: int) -> void:
	_fingers.erase(finger)
	if finger == _stick_finger:
		_stick_finger = -1
		_stick = Vector2.ZERO
		_is_up = false


func _place(button: String) -> Vector2:
	return spot(button)


## The middle of a button, or of the stick while nobody touches it.
func spot(what: String) -> Vector2:
	# Nobody can drag anything on half a screen, so everything is at home there.
	var from: Vector2 = TouchLayout.spots[what] if half == WHOLE else TouchLayout.HOME[what] * HALF_SCALE
	if (what == "stick") == TouchLayout.is_left_handed:
		return _room.end - from
	return Vector2(_room.position.x + from.x, _room.end.y - from.y)


func what_is_at(at: Vector2) -> String:
	for button in BUTTONS:
		if at.distance_to(spot(button)) <= (BUTTONS[button][2] + 14.0) * _scale:
			return button
	return "stick" if at.distance_to(spot("stick")) <= STICK_RADIUS * _scale else ""


func move_to(what: String, at: Vector2) -> void:
	var edge := 50.0
	at = at.clamp(Vector2(_room.position.x + edge, 200.0), _room.end - Vector2(edge, edge))
	var is_right := (what == "stick") == TouchLayout.is_left_handed
	TouchLayout.spots[what] = Vector2(_room.end.x - at.x if is_right else at.x - _room.position.x, size.y - at.y)


func _process(delta: float) -> void:
	for what: String in BUTTONS.keys() + ["stick"]:
		var radius: float = STICK_RADIUS if what == "stick" else BUTTONS[what][2]
		var at := _stick_center if what == "stick" and _stick_finger != -1 else spot(what)
		var covers := pets_at.any(func(pet: Rect2) -> bool:
			return at.distance_to(at.clamp(pet.position, pet.end)) < radius * _scale)
		_shown[what] = move_toward(_shown.get(what, 1.0), FADED if covers else 1.0, delta * 5.0)
	self_modulate.a = TouchLayout.fade / 0.8 if TouchLayout.fade < 0.8 else 1.0
	if visible:
		queue_redraw()


func _draw() -> void:
	var solid := lerpf(0.78, 1.0, clampf((TouchLayout.fade - 0.8) / 0.2, 0.0, 1.0))
	var center := _stick_center if _stick_finger != -1 else spot("stick")
	var reach := STICK_RADIUS * _scale
	if half == 1:
		draw_line(_area.position + Vector2(0, _area.size.y * 0.62), Vector2(_area.position.x, _area.end.y), Color(1, 1, 1, 0.45), 4.0)
	if player:
		_draw_words(Vector2(spot("stick").x, _area.end.y - 34 * _scale), player, 26, 8)
	var stick_shown: float = _shown.get("stick", 1.0)
	draw_circle(center, reach, Color(1, 1, 1, 0.28 * stick_shown))
	draw_arc(center, reach, 0, TAU, 48, Color(1, 1, 1, 0.8 * stick_shown), 5.0, true)
	draw_circle(center + _stick * reach * 0.6, 42.0 * _scale, Color(Style.INK, 0.75 * stick_shown))

	for button in BUTTONS:
		if button == "big_move" and fighter and not fighter.has_big_move():
			continue
		if button == "swap" and not has_partner and not is_sample:
			continue
		var held: bool = button in _fingers.values()
		var at := _place(button)
		var radius: float = BUTTONS[button][2] * _scale * (0.92 if held else 1.0)
		var color: Color = BUTTONS[button][1]
		var shown: float = _shown.get(button, 1.0)
		if button == "special":
			_draw_special(at, radius, color, shown)
			if fighter:
				# The one that the stick would pick right now.
				var pick := fighter.pet.special_2 if _stick.x * fighter.facing > DEAD_ZONE else fighter.pet.special_1
				draw_set_transform(at + Vector2(0, 30) * _scale, 0.0, Vector2.ONE * 1.3 * _scale)
				MoveIcon.draw(self, pick, Vector2.ZERO, float(fighter.facing), Color(1, 1, 1, shown))
				draw_set_transform(Vector2.ZERO)
		else:
			var empty: bool = button == "toss" and fighter and fighter.tosses_left == 0
			draw_circle(at, radius, Color(color.darkened(0.55) if empty else color, solid * shown))
		draw_arc(at, radius, 0, TAU, 48, Color(1, 1, 1, shown), 5.0, true)
		_draw_words(at, BUTTONS[button][0], roundi(26 * _scale), 0, shown)
		if button == "toss":
			for i in fighter.tosses_left if fighter else Fighter.MAX_TOSSES:
				draw_circle(at + Vector2((i - 1) * 18.0, 27.0) * _scale, 6.0 * _scale, Color(1, 1, 1, shown))


## The Special button fills up like a clock. It shows whichever special the
## stick would pick right now.
func _draw_special(at: Vector2, radius: float, color: Color, shown: float) -> void:
	if fighter == null:
		draw_circle(at, radius, Color(color, 0.95 * shown))
		return
	var toward := _stick.x * fighter.facing > DEAD_ZONE
	var share := fighter.recharge_share(fighter.pet.special_2 if toward else fighter.pet.special_1)
	if share >= 1.0:
		draw_circle(at, radius, Color(color, 0.78 * shown))
		return
	draw_circle(at, radius, Color(color.darkened(0.55), 0.8 * shown))
	var points := PackedVector2Array([at])
	for i in 33:
		points.append(at + Vector2.UP.rotated(TAU * share * i / 32.0) * radius)
	if share > 0.02:
		draw_colored_polygon(points, Color(color, 0.78 * shown))


func _draw_words(at: Vector2, words: String, font_size: int, outline := 0, shown := 1.0) -> void:
	words = tr(words)
	var font := get_theme_default_font()
	var width := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	if outline:
		draw_string_outline(font, at + Vector2(-width / 2.0, font_size * 0.35), words,
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline, Style.INK)
	draw_string(font, at + Vector2(-width / 2.0, font_size * 0.35), words,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(1, 1, 1, shown))
