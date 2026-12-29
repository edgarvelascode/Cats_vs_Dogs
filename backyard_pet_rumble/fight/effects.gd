class_name Effects
extends Node2D
## Short-lived bursts, rings, dust, sparks, flames and words drawn over the pets.

const FONT: Font = preload("res://art/lilita_one.woff2")


## The shape and colour of each element's little pieces.
const PIECES := {
	PetData.Element.STEEL: ["shard", Color("dfe8f4")],
	PetData.Element.WIND: ["gust", Color("8fe8d8")],
	PetData.Element.STONE: ["rock", Color("b3a292")],
	PetData.Element.SOUND: ["wave", Color("ffc93c")],
	PetData.Element.SUNLIGHT: ["ray", Color("ffd23e")],
	PetData.Element.JUNGLE: ["leaf", Color("6cc04a")],
	PetData.Element.SHADOW: ["puff", Color("5b3f8a")],
	PetData.Element.SAND: ["puff", Color("eac274")],
	PetData.Element.WATER: ["drop", Color("58b8f0")],
	PetData.Element.POISON: ["puff", Color("a8dc4a")],
	PetData.Element.RAINBOW: ["ray", Color.WHITE],
	PetData.Element.AMBER: ["shard", Color("ffab2e")],
	PetData.Element.ICE: ["shard", Color("c4ecff")],
	PetData.Element.SUGAR: ["rock", Color("ff9ac0")],
	PetData.Element.COAL: ["rock", Color("4a4258")],
	PetData.Element.SPARKS: ["ray", Color("ffd23e")],
	PetData.Element.BONES: ["shard", Color("fbf3dc")],
	PetData.Element.SPIRIT: ["puff", Color("b9d2ff")],
	PetData.Element.BOG: ["drop", Color("a9d86a")],
	PetData.Element.JUICE: ["drop", Color("ff6a3c")],
	PetData.Element.BUTTONS: ["rock", Color("e8433f")],
}
const SHAPES := {
	"shard": [Vector2(-0.5, 0.9), Vector2(-0.6, 0), Vector2(0, -1.7), Vector2(0.6, 0), Vector2(0.5, 0.9)],
	"rock": [Vector2(-1, 0.1), Vector2(-0.4, -0.9), Vector2(0.7, -0.8), Vector2(1, 0.3), Vector2(0.1, 0.9)],
	"leaf": [Vector2(-1.4, 0), Vector2(-0.4, -0.7), Vector2(0.6, -0.6), Vector2(1.5, 0), Vector2(0.6, 0.6), Vector2(-0.4, 0.7)],
	"drop": [Vector2(0, -1.5), Vector2(0.4, -0.6), Vector2(0.75, 0), Vector2(0.78, 0.45), Vector2(0.45, 0.85), Vector2(0, 1.0), Vector2(-0.45, 0.85), Vector2(-0.78, 0.45), Vector2(-0.75, 0), Vector2(-0.4, -0.6)],
}


class Effect:
	var kind := ""
	var at := Vector2.ZERO
	var words := ""
	var color := Color.WHITE
	var size := 1.0
	var age := 0.0
	var life := 0.3
	var turn := 0.0
	var speed := Vector2.ZERO


var _effects: Array[Effect] = []


static func color_of(element: PetData.Element) -> Color:
	match element:
		PetData.Element.LIGHTNING:
			return Color("38b6ea")
		PetData.Element.FIRE:
			return Color("ff5a24")
		PetData.Element.GOLD, PetData.Element.SPARKS:
			return Color("f5a21c")
		PetData.Element.RAINBOW:
			return Color("ef6fc0")
	return PIECES[element][1] if element in PIECES else Style.HEAVY


func _init() -> void:
	z_index = 2 # Above paws, which rise in front of faces.


## A few sparks, flames, rocks or leaves, depending on the pet's element.
func add_element(element: PetData.Element, at: Vector2, size: float, count := 1) -> void:
	for i in count:
		var spread := Vector2.from_angle(randf() * TAU) * 26.0 * size * minf(1.0, count - 1.0)
		match element:
			PetData.Element.LIGHTNING:
				add("bolt", at + spread * 0.5, Color("6fe4ff"), size * randf_range(0.7, 1.2), 0.2)
			PetData.Element.FIRE:
				for tongue in 2:
					add("flame", at + spread + Vector2(randf_range(-20.0, 20.0), randf_range(-8.0, 8.0)) * size,
						Color("ff4a1c"), size * randf_range(0.4, 1.0), randf_range(0.25, 0.45))
			PetData.Element.GOLD:
				for tongue in 2:
					add("flame", at + spread + Vector2(randf_range(-20.0, 20.0), randf_range(-8.0, 8.0)) * size,
						Color("ff9a1c"), size * randf_range(0.4, 1.0), randf_range(0.3, 0.5))
				add("ray", at + spread * 0.8, Color("ffe27a"), size * randf_range(0.5, 0.9), randf_range(0.4, 0.7))
				_effects[-1].speed = spread.normalized() * randf_range(40.0, 160.0) + Vector2(0, -90)
			_ when element in PIECES:
				var piece: Array = PIECES[element]
				var color: Color = piece[1]
				if element == PetData.Element.RAINBOW:
					color = Color.from_hsv(randf(), 0.55, 1.0)
				elif element in [PetData.Element.SUGAR, PetData.Element.SPARKS, PetData.Element.BUTTONS]:
					color = Color.from_hsv(randf(), 0.6, 1.0)
				add(piece[0], at + spread * 0.6, color, size * randf_range(0.6, 1.1), randf_range(0.3, 0.5))
				_effects[-1].speed = spread.normalized() * randf_range(60.0, 200.0) + Vector2(0, -70)


## A piece of the rainbow behind something flying at this many pixels a second.
func add_rainbow(at: Vector2, speed: float) -> void:
	add("rainbow", at, Color.WHITE, speed * 0.05, 0.42)


func add(kind: String, at: Vector2, color: Color, size := 1.0, life := 0.3, words := "") -> void:
	if kind == "words":
		# Never on top of other words.
		for other in _effects:
			if other.kind == "words" and other.age < 0.7 and absf(other.at.x - at.x) < 170.0 and absf(other.at.y - at.y) < 38.0:
				at.y = other.at.y - 40.0
	var effect := Effect.new()
	effect.kind = kind
	effect.at = at
	effect.color = color
	effect.size = size
	effect.life = life
	effect.words = Style.say(words)
	effect.turn = randf() * TAU
	_effects.append(effect)


func _process(delta: float) -> void:
	for effect in _effects:
		effect.age += delta
		effect.at += effect.speed * delta
		if effect.kind in SHAPES:
			effect.speed.y += 500.0 * delta
			effect.turn += delta * 5.0
	_effects = _effects.filter(func(effect: Effect) -> bool: return effect.age < effect.life)
	queue_redraw()


func _draw() -> void:
	for effect in _effects:
		var t := effect.age / effect.life
		var fade := 1.0 - t * t
		match effect.kind:
			"star":
				# See-through, the dark edge would turn it brown.
				var solid := 1.0 - smoothstep(0.7, 1.0, t)
				var radius := effect.size * (28.0 + 32.0 * sqrt(t))
				draw_colored_polygon(_star(effect.at, radius * 1.18, effect.turn), Color(Style.INK, solid))
				draw_colored_polygon(_star(effect.at, radius, effect.turn), Color(effect.color, solid))
				draw_colored_polygon(_star(effect.at, radius * 0.5, effect.turn), Color(1, 1, 1, solid))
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
			"bolt":
				var points := _bolt(effect)
				draw_polyline(points, Color(effect.color, fade * 0.35), 15.0 * effect.size, true)
				draw_polyline(points, Color(effect.color, fade), 7.0 * effect.size, true)
				draw_polyline(points, Color(1, 1, 1, fade), 3.0 * effect.size, true)
			"flame":
				var place := effect.at + Vector2(sin(effect.turn + t * 5.0) * 6.0, -58.0 * t * effect.size)
				var radius := effect.size * 20.0 * (1.0 - t * 0.75)
				draw_circle(place, radius * 2.2, Color(effect.color, fade * 0.1))
				draw_colored_polygon(_flame(place, radius, effect.turn + t * 6.0), Color(effect.color, fade))
				draw_colored_polygon(_flame(place, radius * 0.68, effect.turn + t * 6.0), Color(1.0, 0.62, 0.12, fade))
				draw_colored_polygon(_flame(place, radius * 0.36, effect.turn + t * 6.0), Color(1.0, 0.95, 0.6, fade))
			"shard", "rock", "leaf", "drop":
				var piece: PackedVector2Array = Transform2D(effect.turn, Vector2.ONE * 11.0 * effect.size, 0.0, effect.at) \
					* PackedVector2Array(SHAPES[effect.kind])
				draw_colored_polygon(piece, Color(effect.color, fade))
				piece.append(piece[0])
				draw_polyline(piece, Color(Style.INK, fade), 3.0, true)
			"rainbow":
				for i in 6:
					var stripe := effect.at + Vector2(0, (i - 2.5) * 6.0 * (1.0 - t * 0.6))
					draw_line(stripe - Vector2(effect.size, 0), stripe, Color(Color.from_hsv(i / 7.0, 0.5, 1.0), fade * 0.85), 6.5 * (1.0 - t * 0.6))
			"puff":
				for i in 3:
					var puff := effect.at + Vector2.from_angle(effect.turn + i * 2.1) * 9.0 * effect.size
					draw_circle(puff, effect.size * (8.0 + 9.0 * t), Color(effect.color, fade * 0.55))
			"gust":
				draw_arc(effect.at, effect.size * (16.0 + 14.0 * t), effect.turn + t * 7.0, effect.turn + t * 7.0 + 3.6, 16,
					Color(effect.color, fade), 5.0 * effect.size * (1.0 - t) + 1.0, true)
			"wave":
				for i in 2:
					draw_arc(effect.at, effect.size * (10.0 + i * 11.0 + 14.0 * t), effect.speed.angle() - 0.8,
						effect.speed.angle() + 0.8, 10, Color(effect.color, fade), 5.0 * effect.size, true)
			"ray":
				var radius := effect.size * 15.0 * (1.0 - t * 0.6)
				draw_circle(effect.at, radius * 1.7, Color(effect.color, fade * 0.25))
				draw_colored_polygon(_star(effect.at, radius, effect.turn), Color(effect.color, fade))
				draw_colored_polygon(_star(effect.at, radius * 0.5, effect.turn), Color(1, 1, 1, fade))
			"ring":
				draw_arc(effect.at, effect.size * (30.0 + 160.0 * t), 0, TAU, 48,
					Color(effect.color, fade), 14.0 * (1.0 - t) + 2.0, true)
			"dust":
				# Big puffs roll outwards, small ones hang behind.
				for i in 6:
					var way := -1.0 if i < 3 else 1.0
					var far: float = [1.0, 0.62, 0.3][i % 3]
					var at := Vector2(way * far * 62.0 * (0.45 + sqrt(t)), -far * 6.0 - (1.4 - far) * 26.0 * t)
					draw_circle(effect.at + at * effect.size, 15.0 * (0.4 + far * 0.7) * effect.size * (1.0 - t * 0.6), Color(effect.color, fade * 0.75))
			"words":
				var width := FONT.get_string_size(effect.words, HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x
				var place := effect.at + Vector2(-width / 2.0, -46.0 * t)
				draw_string_outline(FONT, place, effect.words, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, 14, Color(Style.INK, fade))
				draw_string(FONT, place, effect.words, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color(effect.color, fade))


## A jagged line that changes shape a few times before it goes out.
func _bolt(effect: Effect) -> PackedVector2Array:
	var points := PackedVector2Array()
	var way := Vector2.from_angle(effect.turn)
	for i in 7:
		var jolt := sin(effect.turn * 97.0 + i * 41.0 + floorf(effect.age * 24.0) * 13.0)
		points.append(effect.at + (way * i * 11.0 + way.orthogonal() * jolt * 11.0 * signf(i)) * effect.size)
	return points


## A tongue of fire that curls as it rises.
func _flame(at: Vector2, radius: float, sway: float) -> PackedVector2Array:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in 9:
		var t := i / 8.0
		var middle := at + Vector2(sin(sway + t * 3.4) * radius * 0.9 * t, radius * (0.8 - 4.6 * t))
		var half := radius * 0.85 * sqrt(sin(PI * minf(1.0, 0.12 + t * 0.5))) * (1.0 - t) * (0.55 + 1.6 * minf(t, 0.35))
		left.append(middle - Vector2(half, 0))
		if i < 8: # Both sides meet at the tip.
			right.append(middle + Vector2(half, 0))
	right.reverse()
	return left + right


func _star(at: Vector2, radius: float, turn: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 16:
		var reach := radius if i % 2 == 0 else radius * 0.52
		points.append(at + Vector2.from_angle(turn + TAU * i / 16.0) * reach)
	return points
