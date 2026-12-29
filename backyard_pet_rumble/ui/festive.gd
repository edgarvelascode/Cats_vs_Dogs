class_name Festive
extends Control
## Holiday decorations, hung over a screen that knows nothing about them. They
## look like somebody stuck them on, because they all come off again on January 7.
## Add one on top of a screen: `Festive.hang_over(screen)`. It only shows up
## during the season, with snow until Christmas and confetti after that.

## What hangs behind a title, what goes on top of everything, or just what falls
## from the sky.
enum Amount { BACK, FRONT, SKY }

const FLAKES := 70
const PENNANTS: Array[Color] = [Color("ffc93c"), Color("ff6f9f"), Color("5fb8f0"), Color("b48cf0"), Color("7fdc9a")]
const TAPE := Color("fff2b8", 0.92)
## Where the two shapes made of lights hang, from the middle of the screen, and
## how large they are.
const TREE_AT := Vector2(356, 392)
const TREE_SIZE := Vector2(74, 178)

var amount := Amount.FRONT

var _clock := 0.0
## For each flake: where it is, how large it is and how it sways.
var _flakes: Array[Vector4] = []
var _is_party := false


## Decorates a screen. Out of season, nothing happens.
static func hang_over(screen: Node, how_much := Amount.FRONT) -> void:
	if not Season.is_on():
		return
	var layer := Festive.new()
	layer.amount = how_much
	screen.add_child(layer)


## Snow or tinsel for the top edge of a button. `salt` makes them differ.
static func trim_for(salt: int) -> Control:
	var trim := Control.new()
	trim.name = "Trim"
	trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var is_party := Season.look() == Season.Look.NEW_YEAR
	trim.draw.connect(func() -> void:
		var width := trim.size.x
		if width < 40.0:
			return
		# Over the edge and not over the words.
		trim.draw_set_transform(Vector2(0, -7))
		if is_party:
			_draw_tinsel(trim, width, salt)
			return
		var height := clampf(trim.size.y * 0.09, 7.0, 12.0)
		var snow := Frames.snow_shape(Vector2(4, 1), width - 8.0, height, salt)
		trim.draw_colored_polygon(snow, Color("fdfeff"))
		snow.append(snow[0])
		trim.draw_polyline(snow, Style.INK, 3.0, true))
	return trim


## A golden string with little stars and beads.
static func _draw_tinsel(on: Control, width: float, salt: int) -> void:
	var waves := maxi(2, roundi(width / 60.0))
	var line := PackedVector2Array()
	for i in waves * 8 + 1:
		var t := i / 8.0
		line.append(Vector2(6.0 + t * (width - 12.0) / waves, 1.0 + absf(sin(t * PI)) * 10.0))
	on.draw_polyline(line, Style.INK, 8.0, true)
	on.draw_polyline(line, Color("ffd23e"), 4.0, true)
	for i in waves + 1:
		var at := Vector2(6.0 + i * (width - 12.0) / waves, 1.0)
		on.draw_circle(at, 7.0, Style.INK, true, -1.0, true)
		on.draw_circle(at, 4.6, PENNANTS[(i + salt) % PENNANTS.size()], true, -1.0, true)


func _ready() -> void:
	name = "Festive"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_is_party = Season.look() == Season.Look.NEW_YEAR
	for i in FLAKES:
		_flakes.append(Vector4(randf(), randf(), randf_range(2.0, 6.5), randf() * TAU))


func _process(delta: float) -> void:
	_clock += delta
	for i in _flakes.size():
		_flakes[i].y += delta * (0.03 + _flakes[i].z * 0.016) * (1.5 if _is_party else 1.0)
		if _flakes[i].y > 1.03:
			_flakes[i].y = -0.03
			_flakes[i].x = randf()
	queue_redraw()


func _draw() -> void:
	if amount == Amount.BACK:
		if _is_party:
			_draw_rockets()
			_draw_bunting()
		else:
			_draw_wire()
		return
	if amount == Amount.FRONT:
		for side: int in [-1, 1]:
			_draw_tree(side)
		_draw_banner()
	_draw_sky()


func _draw_sky() -> void:
	for flake in _flakes:
		var at := Vector2(flake.x * size.x + sin(_clock * 0.9 + flake.w) * 22.0, flake.y * size.y)
		if _is_party:
			var turn := _clock * 2.4 + flake.w
			draw_set_transform(at, turn, Vector2(1.0, 0.35 + 0.65 * absf(sin(turn * 1.7))))
			draw_rect(Rect2(-flake.z, -flake.z * 0.7, flake.z * 2.0, flake.z * 1.4), PENNANTS[int(flake.w * 10.0) % PENNANTS.size()])
			draw_set_transform(Vector2.ZERO)
		else:
			draw_circle(at, flake.z + 1.5, Color(Style.SPECIAL, 0.22), true, -1.0, true)
			draw_circle(at, flake.z, Color(1, 1, 1, 0.95), true, -1.0, true)


## A string of lights along the top, stuck to the screen with tape.
func _draw_wire() -> void:
	var spans := 6
	var span := size.x / spans
	for i in spans:
		var from := Vector2(i * span, 9)
		var wire := PackedVector2Array()
		for j in 13:
			wire.append(from + Vector2(span * j / 12.0, sin(PI * j / 12.0) * 26.0))
		draw_polyline(wire, Style.INK, 6.0, true)
		draw_polyline(wire, Frames.LEAF, 3.0, true)
		for j in 5:
			var t := (j + 0.8) / 5.6
			var number := i * 5 + j
			Frames.bulb(self, from + Vector2(span * t, sin(PI * t) * 26.0 + 9.0), Frames.BULBS[number % Frames.BULBS.size()], 7.0, _is_lit(number))
	for i in range(1, spans):
		_draw_tape(Vector2(i * span, 9), 0.3 if i % 2 else -0.25)


func _draw_bunting() -> void:
	var spans := 5
	var span := size.x / spans
	for i in spans:
		var from := Vector2(i * span, 6)
		var line := PackedVector2Array()
		for j in 13:
			line.append(from + Vector2(span * j / 12.0, sin(PI * j / 12.0) * 22.0))
		for j in 6:
			var t := (j + 0.5) / 6.0
			var at := from + Vector2(span * t, sin(PI * t) * 22.0)
			var flag := PackedVector2Array([at + Vector2(-15, 0), at + Vector2(15, 0), at + Vector2(sin(_clock * 2.0 + j) * 2.0, 32)])
			draw_colored_polygon(flag, PENNANTS[(i * 6 + j) % PENNANTS.size()])
			flag.append(flag[0])
			draw_polyline(flag, Style.INK, 3.5, true)
		draw_polyline(line, Style.INK, 5.0, true)
	for i in range(1, spans):
		_draw_tape(Vector2(i * span, 7), 0.3 if i % 2 else -0.25)


func _draw_tape(at: Vector2, turn: float) -> void:
	draw_set_transform(at, turn)
	draw_rect(Rect2(-25, -10, 50, 20), Color(Style.INK, 0.35))
	draw_rect(Rect2(-23, -8, 46, 16), TAPE)
	draw_set_transform(Vector2.ZERO)


## The outline of a tree, made of lights. After Christmas, a big star burst.
func _draw_tree(side: int) -> void:
	var middle := Vector2(size.x / 2.0 + side * TREE_AT.x, size.y / 2.0 - 360.0 + TREE_AT.y)
	var line := PackedVector2Array()
	if _is_party:
		middle.y -= TREE_SIZE.y / 2.0
		for i in 16:
			line.append(middle + Vector2.from_angle(TAU * i / 16.0 - PI / 2.0) * (76.0 if i % 2 == 0 else 38.0))
	else:
		for corner: Vector2 in [Vector2(0, -1), Vector2(0.5, -0.66), Vector2(0.24, -0.66), Vector2(0.78, -0.34), Vector2(0.4, -0.34), Vector2(1, 0), Vector2(0.18, 0), Vector2(0.18, 0.14)]:
			line.append(middle + corner * TREE_SIZE)
		for i in range(line.size() - 1, 0, -1):
			line.append(Vector2(2.0 * middle.x - line[i].x, line[i].y))
	line.append(line[0])
	var wire := Color("ffc93c") if _is_party else Frames.LEAF.lightened(0.15)
	draw_polyline(line, Style.INK, 9.0, true)
	draw_polyline(line, wire, 5.0, true)
	var number := 0
	for i in line.size() - 1:
		var length := line[i].distance_to(line[i + 1])
		for j in maxi(1, roundi(length / 27.0)):
			var color := Frames.BULBS[number % Frames.BULBS.size()]
			Frames.bulb(self, line[i].lerp(line[i + 1], float(j) / maxi(1, roundi(length / 27.0))), color, 5.5, _is_lit(number))
			number += 1
	if _is_party:
		return
	var top := middle - Vector2(0, TREE_SIZE.y + 4.0)
	draw_colored_polygon(_star(top, 27.0), Style.INK)
	draw_colored_polygon(_star(top, 19.0), Color("ffd23e") if fmod(_clock, 1.2) < 0.8 else Color("fff0a8"))
	# The plug, for anybody who still thinks that it belongs there.
	_draw_tape(middle + Vector2(side * 4.0, 25), 0.2 * side)


func _is_lit(number: int) -> bool:
	return (number + int(_clock * 2.2)) % 3 != 0


func _draw_banner() -> void:
	var words := Style.say("Happy Mew Year!" if _is_party else "Happy Howlidays!")
	var width := Effects.FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 52.0
	var half := Vector2(width / 2.0, 23)
	draw_set_transform(Vector2(size.x / 2.0, size.y / 2.0 - 360.0 + 219.0), -0.035 + sin(_clock * 1.3) * 0.006)
	draw_rect(Rect2(-half - Vector2.ONE * 5.0, half * 2.0 + Vector2.ONE * 10.0), Style.INK)
	draw_rect(Rect2(-half, half * 2.0), Color("3f3a8c") if _is_party else Frames.RED)
	for x: float in [-half.x + 5.0, half.x - 9.0]:
		draw_rect(Rect2(x, -half.y, 4, half.y * 2.0), Color("ffd23e"))
	draw_string(Effects.FONT, Vector2(-half.x + 26.0, 11), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Frames.CREAM)
	for side: int in [-1, 1]:
		var at := Vector2(side * half.x, -half.y + 4.0)
		draw_set_transform(Vector2(size.x / 2.0, size.y / 2.0 - 360.0 + 219.0) + at, 0.7 * side)
		draw_rect(Rect2(-20, -8, 40, 16), TAPE)
	draw_set_transform(Vector2.ZERO)


## Fireworks behind the party, one after the other.
func _draw_rockets() -> void:
	for i in 3:
		var age := fposmod(_clock * 0.55 + i / 3.0, 1.0)
		var turn := floorf(_clock * 0.55 + i / 3.0) * 3.0 + i
		var at := Vector2(fposmod(turn * 0.381, 1.0) * size.x, size.y * (0.1 + fposmod(turn * 0.618, 1.0) * 0.42))
		var color := PENNANTS[int(turn) % PENNANTS.size()]
		for j in 14:
			var way := Vector2.from_angle(TAU * j / 14.0)
			var reach := 120.0 * sqrt(age)
			var drop := Vector2(0, 46.0 * age * age)
			draw_line(at + way * reach * 0.72 + drop, at + way * reach + drop, Color(color, 1.0 - age), 6.0, true)


func _star(at: Vector2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 10:
		points.append(at + Vector2.from_angle(TAU * i / 10.0 - PI / 2.0) * (radius if i % 2 == 0 else radius * 0.48))
	return points
