class_name Frames
extends RefCounted
## Draws the frames around a username and around a life bar. The numbers are the
## ones in Wardrobe.NAME_FRAMES and Wardrobe.BAR_FRAMES. 0 is none.

const RED := Color("e23338")
const CREAM := Color("fffdf6")
const LEAF := Color("2f8f5b")
const GOLD := Color("ffc93c")
const BULBS: Array[Color] = [Color("ff5a5a"), Color("ffd23e"), Color("5fd07a"), Color("58b8f0"), Color("ff8ad0")]


## `area` is what goes inside.
static func draw_name(on: CanvasItem, area: Rect2, kind: int) -> void:
	match kind:
		1:
			on.draw_rect(area.grow(11), Style.INK)
			_candy(on, area, 8.0)
			on.draw_rect(area, Color("7a2436"))
			_holly(on, area.position + Vector2(-2, -1), 0.8)
			_year(on, area.end + Vector2(-2, 1), "'26")


static func draw_bar(on: CanvasItem, area: Rect2, kind: int, is_left: bool) -> void:
	match kind:
		1:
			on.draw_rect(area.grow(12), Style.INK)
			_candy(on, area.grow(3), 6.0)
			on.draw_rect(area.grow(3), Style.INK)
			on.draw_rect(area, Color("5d5366"))
			_snow(on, area.position + Vector2(-13, -10), area.size.x + 26)
			var inner := area.end.x if is_left else area.position.x
			_holly(on, Vector2(inner, area.position.y - 2), 1.15)


## The lights on a life bar's lower edge and the year. Drawn last, so nothing
## covers them.
static func draw_bar_lights(on: CanvasItem, area: Rect2, kind: int, clock: float, is_left: bool) -> void:
	if kind != 1:
		return
	_year(on, Vector2(area.position.x - 4 if is_left else area.end.x + 4, area.position.y - 4), "'26")
	for i in 11:
		var at := Vector2(area.position.x + area.size.x * (i + 1.0) / 12.0, area.end.y + 8)
		bulb(on, at, BULBS[i % BULBS.size()], 5.5, fmod(clock * 1.6 + i * 0.5, 1.0) < 0.6)


static func bulb(on: CanvasItem, at: Vector2, color: Color, size: float, is_lit: bool) -> void:
	if is_lit:
		on.draw_circle(at, size * 2.3, Color(color, 0.28))
	on.draw_circle(at, size + 2.5, Style.INK, true, -1.0, true)
	on.draw_circle(at, size, color if is_lit else color.darkened(0.45), true, -1.0, true)
	if is_lit:
		on.draw_circle(at - Vector2.ONE * size * 0.3, size * 0.32, Color(1, 1, 1, 0.9), true, -1.0, true)


## Red and white stripes all the way round `area`, `width` pixels thick.
static func _candy(on: CanvasItem, area: Rect2, width: float) -> void:
	var outside := area.grow(width)
	on.draw_rect(outside, RED)
	for is_across: bool in [true, false]:
		var length := outside.size.x if is_across else outside.size.y
		var step := 22.0
		for i in int(length / step):
			var from := (i + 0.35) * length / int(length / step)
			for far: bool in [false, true]:
				var points := PackedVector2Array()
				for corner: Vector2 in [Vector2(0, 0), Vector2(step * 0.45, 0), Vector2(step * 0.45 - width * 0.7, width), Vector2(-width * 0.7, width)]:
					var at := corner + Vector2(from, 0)
					if not is_across:
						at = Vector2(at.y, at.x)
					points.append(at + (Vector2(0, outside.size.y - width) if is_across else Vector2(outside.size.x - width, 0)) * float(far) + outside.position)
				on.draw_colored_polygon(points, CREAM)


static func _holly(on: CanvasItem, at: Vector2, size: float) -> void:
	for turn: float in [-0.5, PI + 0.5]:
		var leaf := PackedVector2Array()
		for i in 17:
			var t := i / 8.0
			var x := t if t <= 1.0 else 2.0 - t
			var half := sin(x * PI) * 8.0 * (1.0 if i % 2 == 0 else 0.62)
			leaf.append((Vector2(x * 25.0 + 2.0, half if t <= 1.0 else -half) * size).rotated(turn) + at)
		on.draw_colored_polygon(leaf, LEAF)
		on.draw_polyline(leaf, Style.INK, 2.5 * size, true)
	for berry: Vector2 in [Vector2(-4, 2), Vector2(4, 2), Vector2(0, -5)]:
		on.draw_circle(at + berry * size, 5.6 * size, Style.INK, true, -1.0, true)
		on.draw_circle(at + berry * size, 3.8 * size, RED, true, -1.0, true)


## A golden tag, so everybody can see which year it was.
static func _year(on: CanvasItem, at: Vector2, words: String) -> void:
	on.draw_circle(at, 15, Style.INK, true, -1.0, true)
	on.draw_circle(at, 12, GOLD, true, -1.0, true)
	var width := Effects.FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	on.draw_string(Effects.FONT, at + Vector2(-width / 2.0, 5), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Style.INK)


## A little snow that has settled on an edge `width` pixels long.
static func _snow(on: CanvasItem, at: Vector2, width: float) -> void:
	on.draw_colored_polygon(snow_shape(at, width, 9.0, 3), CREAM)


## Snow lying on an edge: flat below, with drips, and lumpy above.
static func snow_shape(at: Vector2, width: float, height: float, salt: int) -> PackedVector2Array:
	var top := PackedVector2Array()
	var under := PackedVector2Array()
	var steps := maxi(8, int(width / 9.0))
	for i in steps + 1:
		var t := i / float(steps)
		var round_off := sqrt(clampf(minf(t, 1.0 - t) * width / height / 1.4, 0.04, 1.0))
		var x := at.x + t * width
		top.append(Vector2(x, at.y - height * round_off * (0.72 + 0.28 * sin(i * 0.9 + salt))))
		under.append(Vector2(x, at.y + height * round_off * maxf(0.12, 0.8 * sin(i * 1.25 + salt * 1.7))))
	under.reverse()
	return top + under
