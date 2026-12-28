class_name MoveIcon
extends RefCounted
## A tiny picture of what a special does: what it throws, or how it moves.

const HALF := 10.0


## `way` is 1 for a pet that faces right.
static func draw(on: Control, move: MoveData, at: Vector2, way: float, color: Color) -> void:
	if move.texture:
		var shrink := 25.0 / maxf(move.texture.get_width(), move.texture.get_height())
		var size := move.texture.get_size() * shrink
		on.draw_texture_rect(move.texture, Rect2(at - size / 2.0, size), false, color)
		return
	match move.kind:
		MoveData.Kind.TUCK:
			_line(on, at, way, color, [Vector2(-0.8, 0), Vector2(0.8, 0)])
			_line(on, at, way, color, [Vector2(0, -0.8), Vector2(0, 0.8)])
			return
		MoveData.Kind.COPY:
			# Two that look the same.
			for side: float in [-0.35, 0.35]:
				on.draw_arc(at + Vector2(side, side * 0.6) * HALF, HALF * 0.55, 0, TAU, 20, color, 3.0, true)
			return
	if move.is_cloud:
		for puff: Vector3 in [Vector3(-0.55, 0.25, 0.5), Vector3(0.55, 0.25, 0.5), Vector3(0, -0.25, 0.65)]:
			on.draw_circle(at + Vector2(puff.x, puff.y) * HALF, HALF * puff.z, color)
		return
	match move.motion:
		MoveData.Motion.ROAR:
			for i in 3:
				var middle := 0.0 if way > 0.0 else PI
				on.draw_arc(at - Vector2(HALF * 0.9 * way, 0), HALF * (0.6 + i * 0.6), middle - 0.8, middle + 0.8, 10, color, 3.0, true)
		MoveData.Motion.ROLL:
			# Round and round.
			on.draw_arc(at, HALF * 0.75, -PI * 0.4, PI * 1.25, 20, color, 3.5, true)
			_line(on, at, 1.0, color, [Vector2(-0.15, -1.15), Vector2(0.3, -0.7), Vector2(-0.15, -0.25)])
		MoveData.Motion.TAIL:
			# A tail that curls up at the end.
			_line(on, at, way, color, [Vector2(-1, 0.7), Vector2(-0.3, 0.85), Vector2(0.35, 0.6), Vector2(0.7, 0.05), Vector2(0.55, -0.5), Vector2(0.05, -0.75), Vector2(-0.3, -0.45)])
			on.draw_circle(at + Vector2(-0.3 * way, -0.45) * HALF, 3.6, color)
		MoveData.Motion.POUNCE, MoveData.Motion.SWIPE, MoveData.Motion.FLURRY:
			# Claws.
			for i in 3:
				_line(on, at, way, color, [Vector2(-0.2 + i * 0.5, -0.8), Vector2(-0.8 + i * 0.5, 0.8)])
		MoveData.Motion.FLOP:
			_line(on, at, way, color, [Vector2(-0.8, -0.8), Vector2(0, -0.1), Vector2(0.8, -0.8)])
			_line(on, at, way, color, [Vector2(-0.9, 0.7), Vector2(0.9, 0.7)])
		MoveData.Motion.KICK:
			_line(on, at, way, color, [Vector2(-0.8, 0.8), Vector2(0.7, -0.7)])
			_line(on, at, way, color, [Vector2(-0.2, -0.8), Vector2(0.8, -0.8), Vector2(0.8, 0.2)])
		_:
			# Full speed ahead.
			for i in 2:
				_line(on, at, way, color, [Vector2(-0.8 + i * 0.8, -0.75), Vector2(i * 0.8, 0), Vector2(-0.8 + i * 0.8, 0.75)])


static func _line(on: Control, at: Vector2, way: float, color: Color, points: Array) -> void:
	var path := PackedVector2Array()
	for point: Vector2 in points:
		path.append(at + Vector2(point.x * way, point.y) * HALF)
	on.draw_polyline(path, color, 3.5, true)
