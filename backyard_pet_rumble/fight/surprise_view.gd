class_name SurpriseView
extends Node2D
## Draws what the yard is up to. See Surprise.

const TREAT: Texture2D = preload("res://art/surprises/donut.png")
## What falls down where nobody lives. Elsewhere it is the owner's own toss.
const THINGS := { Location.YARD: "pot", Location.PORCH: "boot", Location.GARAGE: "tire", Location.NIGHT: "pumpkin" }
const HIGH := 560.0

var fight: Fight
var place := Location.YARD
## The pet that lives here, or null.
var owner_pet: PetData

var _thing: Texture2D
var _clock := 0.0
var _wind := 0.0


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_thing = owner_pet.toss.texture if owner_pet else load("res://art/surprises/%s.png" % THINGS.get(place, "pot"))


func _process(delta: float) -> void:
	_clock += delta
	var now := fight.surprise
	var blows := now != null and now.kind == Surprise.Kind.GUST
	_wind = move_toward(_wind, (1.0 if now.is_blowing() else 0.35) if blows else 0.0, delta * 3.0)
	queue_redraw()


func _draw() -> void:
	var now := fight.surprise
	if _wind > 0.0 and now:
		_draw_wind(now.direction)
	if now == null or now.kind == Surprise.Kind.GUST:
		return
	var ground := FightScreen.to_screen(now.x, 0.0)
	var fallen := now.fallen()
	if now.kind == Surprise.Kind.DROP:
		# The shadow grows and blinks: get out of there.
		var warned := clampf(now.age / float(Surprise.DROP_WARNING), 0.0, 1.0)
		var reach := Surprise.DROP_REACH * PetRig.STEP
		draw_set_transform(ground, 0.0, Vector2(1.0, 0.14))
		draw_circle(Vector2.ZERO, reach * (0.35 + 0.65 * warned), Color(0.1, 0.0, 0.05, 0.42))
		if now.age / 6 % 2 == 0:
			draw_arc(Vector2.ZERO, reach, 0, TAU, 48, Color(1.0, 0.4, 0.3, 0.9), 7.0)
		if fallen > 0.0:
			draw_set_transform(ground - Vector2(0, 50.0 + HIGH * (1.0 - fallen * fallen)), _clock * 3.0, Vector2.ONE * 0.62)
			draw_texture(_thing, -_thing.get_size() / 2.0)
	else:
		var left := Surprise.TREAT_FALL + Surprise.TREAT_STAYS - now.age
		if left < 70 and left / 6 % 2:
			return
		draw_set_transform(ground, 0.0, Vector2(1.0, 0.14))
		draw_circle(Vector2.ZERO, 46.0 * (0.4 + 0.6 * fallen), Color(0.1, 0.0, 0.05, 0.3))
		var swing := sin(_clock * 3.0) * (1.0 - fallen)
		var bob := sin(_clock * 5.0) * 5.0 if fallen >= 1.0 else 0.0
		var at := ground - Vector2(swing * -40.0, 46.0 + bob + HIGH * (1.0 - fallen))
		draw_set_transform(at, swing * 0.4)
		if fallen < 1.0:
			# A napkin for a parachute.
			var top := Vector2(0, -92)
			for x: float in [-52, 0, 52]:
				draw_line(Vector2(0, -20), top + Vector2(x, 0), Style.INK, 3.0, true)
			var cloth := PackedVector2Array()
			for i in 13:
				cloth.append(top + Vector2(-60, 6).rotated(PI * i / 12.0) * Vector2(1.0, 0.8))
			draw_colored_polygon(cloth, Style.PAPER)
			draw_polyline(cloth + PackedVector2Array([cloth[0]]), Style.INK, 5.0, true)
		draw_set_transform(at, swing * 0.4, Vector2.ONE * 0.36)
		draw_texture(TREAT, -TREAT.get_size() / 2.0)
	draw_set_transform(Vector2.ZERO)


func _draw_wind(way: int) -> void:
	var wide := float(Style.YARD_RIGHT - Style.YARD_LEFT)
	for i in 34:
		var pace := 900.0 + i % 5 * 160.0
		var x := fposmod(i * 311.0 + _clock * pace * way, wide) + Style.YARD_LEFT
		var y := 150.0 + i * 67 % 440
		var points := PackedVector2Array()
		for k in 9:
			points.append(Vector2(x + k * 17.0 * way, y + sin(k * 0.7 + _clock * 5.0 + i) * 7.0))
		draw_polyline(points, Color(1, 1, 1, 0.55 * _wind), 4.0, true)
		if i % 3 == 0:
			draw_set_transform(Vector2(x, y + 24.0), _clock * 7.0 + i, Vector2(1.0, 0.5))
			draw_circle(Vector2.ZERO, 9.0, Color("8fbf4a", _wind) if i % 2 else Color("e8a040", _wind))
			draw_set_transform(Vector2.ZERO)
