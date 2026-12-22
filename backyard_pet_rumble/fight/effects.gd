class_name Effects
extends Node2D
## Short-lived bursts, rings, dust and words drawn over the pets.

const FONT: Font = preload("res://art/lilita_one.woff2")


class Effect:
	var kind := ""
	var at := Vector2.ZERO
	var words := ""
	var color := Color.WHITE
	var size := 1.0
	var age := 0.0
	var life := 0.3
	var turn := 0.0


var _effects: Array[Effect] = []


func add(kind: String, at: Vector2, color: Color, size := 1.0, life := 0.3, words := "") -> void:
	var effect := Effect.new()
	effect.kind = kind
	effect.at = at
	effect.color = color
	effect.size = size
	effect.life = life
	effect.words = words
	effect.turn = randf() * TAU
	_effects.append(effect)


func _process(delta: float) -> void:
	for effect in _effects:
		effect.age += delta
	_effects = _effects.filter(func(effect: Effect) -> bool: return effect.age < effect.life)
	queue_redraw()


func _draw() -> void:
	for effect in _effects:
		var t := effect.age / effect.life
		var fade := 1.0 - t * t
		match effect.kind:
			"star":
				var radius := effect.size * (28.0 + 32.0 * sqrt(t))
				draw_colored_polygon(_star(effect.at, radius * 1.18, effect.turn), Color(Style.INK, fade))
				draw_colored_polygon(_star(effect.at, radius, effect.turn), Color(effect.color, fade))
				draw_colored_polygon(_star(effect.at, radius * 0.5, effect.turn), Color(1, 1, 1, fade))
			"slash":
				# Three claw marks sweeping down. A negative size faces left.
				var way := signf(effect.size)
				for i in 3:
					var radius := absf(effect.size) * (62.0 + i * 17.0)
					var points := PackedVector2Array()
					for j in 9:
						var turn := -1.5 + 0.9 * t + 1.9 * j / 8.0
						points.append(effect.at + Vector2((cos(turn) * radius - 40.0) * way, sin(turn) * radius))
					draw_polyline(points, Color(effect.color, fade * 0.9), 9.0 * (1.0 - t) + 1.0, true)
			"ring":
				draw_arc(effect.at, effect.size * (30.0 + 160.0 * t), 0, TAU, 48,
					Color(effect.color, fade), 14.0 * (1.0 - t) + 2.0, true)
			"dust":
				for i in 5:
					var side := (i - 2) * 26.0 * effect.size * (0.5 + t)
					draw_circle(effect.at + Vector2(side, -10.0 * t - absf(i - 2) * 2.0),
						11.0 * effect.size * (1.0 - t * 0.6), Color(effect.color, fade * 0.7))
			"words":
				var width := FONT.get_string_size(effect.words, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
				var place := effect.at + Vector2(-width / 2.0, -46.0 * t)
				draw_string_outline(FONT, place, effect.words, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, 12, Color(Style.INK, fade))
				draw_string(FONT, place, effect.words, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(effect.color, fade))


func _star(at: Vector2, radius: float, turn: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 16:
		var reach := radius if i % 2 == 0 else radius * 0.52
		points.append(at + Vector2.from_angle(turn + TAU * i / 16.0) * reach)
	return points
