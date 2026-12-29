class_name OwnShow
extends FinisherShow
## Tools for finishers that only one pet has. Each act is a function that gets
## called every frame with the spot where the rival stands, and how far along
## the opening is: `fall` goes from 0 to 1 until the move lands. From then on,
## `_since` counts the seconds.
## Props that an act doesn't `_put` somewhere are hidden for that frame.

const FONT: Font = preload("res://art/lilita_one.woff2")
const SKY := 760.0

## File name, and a number where there are several -> sprite.
var _things := {}
var _tall := 1.0
var _home := Vector2.ZERO
## What to draw this frame, in order: over everything, and on the ground behind
## both pets.
var _drawings: Array[Callable] = []
var _floor_drawings: Array[Callable] = []
var _floor: Node2D


func start(which: FinisherData, winning: PetRig, losing: PetRig, champion: PetData, victim: PetData, facing: int) -> void:
	super(which, winning, losing, champion, victim, facing)
	_tall = absf(winning.scale.y)
	_floor = Node2D.new()
	_floor.draw.connect(func() -> void:
		for drawing in _floor_drawings:
			drawing.call())
	_put_behind(_floor)


func _play_own(ground: Vector2, fall: float, share: float) -> void:
	for thing: Sprite2D in _things.values():
		thing.visible = false
	_drawings.clear()
	_floor_drawings.clear()
	_floor.queue_redraw()
	_home = winner.position
	winner.modulate.a = 1.0
	winner.rotation = 0.0
	winner.scale = Vector2(signf(winner.scale.x), 1.0) * _tall
	loser.scale = Vector2(signf(loser.scale.x), 1.0) * _tall
	loser.is_frozen = false
	loser.modulate = Color.WHITE
	if share >= STRIKE:
		call(move.act, ground, fall)


func _draw() -> void:
	for drawing in _drawings:
		drawing.call()
	_draw_dazed()


## How much of a stretch of time after the landing has passed, from 0 to 1.
func _part(from: float, length: float) -> float:
	return clampf((_since - from) / length, 0.0, 1.0)


## Shows a prop. Its middle goes to `at`. `behind` puts it behind both pets.
func _put(id: String, at: Vector2, size := 1.0, turn := 0.0, behind := false, number := 0) -> Sprite2D:
	var key := "%s %d" % [id, number]
	if key not in _things:
		var made := Sprite2D.new()
		made.texture = load(id if id.begins_with("res://") else "res://art/finishers/%s.png" % id)
		made.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if behind:
			_put_behind(made)
		else:
			add_child(made)
			# Drawn lines go over the props.
			made.show_behind_parent = true
		_things[key] = made
	var thing: Sprite2D = _things[key]
	thing.visible = true
	thing.position = at
	thing.rotation = turn
	thing.scale = Vector2.ONE * size * (0.5 if thing.texture.get_width() > LARGE else 1.0)
	return thing


## Behind both pets, and gone when the show is.
func _put_behind(thing: Node2D) -> void:
	var yard := loser.get_parent()
	yard.add_child(thing)
	yard.move_child(thing, mini(winner.get_index(), loser.get_index()))
	tree_exiting.connect(thing.queue_free)


## The main hit. The rival cries out.
func _land(at: Vector2) -> void:
	_bump("landed", at, 1.0)


## The winner strikes once every `beat` seconds, and hits halfway through.
func _keep_striking(motion: MoveData.Motion, beat: float) -> void:
	var t := fmod(_since, beat) / beat
	if t < 0.5:
		acting.act_out(Fighter.State.WINDUP, motion)
		acting.move.windup = 100
		acting.frames = int(100.0 * (1.0 - t / 0.5))
	else:
		acting.act_out(Fighter.State.RECOVER, motion)
		acting.move.recovery = 100
		acting.frames = int(100.0 * (1.0 - (t - 0.5) / 0.5))


## Flattens or stretches the loser where it stands.
func _squash(wide: float, high: float) -> void:
	loser.scale *= Vector2(wide, high)


func _splash(at: Vector2, color: Color, count := 8, spread := 60.0) -> void:
	for i in count:
		_add_effect("drop", at + Vector2(randf_range(-spread, spread), randf_range(-spread, 0.0)), color, randf_range(0.7, 1.3), 0.5)
		if effects:
			effects._effects[-1].speed = Vector2(randf_range(-160.0, 160.0), randf_range(-320.0, -80.0))


func _say(words: String, at: Vector2, color: Color, life := 0.6) -> void:
	if effects:
		effects.add("words", at, color, 1.0, life, words)


## True once, the first time it is asked.
func _once(id: String) -> bool:
	if id in _seen:
		return false
	_seen[id] = true
	return true


func _line(points: PackedVector2Array, color: Color, width: float) -> void:
	_drawings.append(func() -> void:
		draw_polyline(points, Style.INK, width + 7.0, true)
		draw_polyline(points, color, width, true))


func _dot(at: Vector2, radius: float, color: Color) -> void:
	_drawings.append(func() -> void:
		draw_circle(at, radius + 3.5, Style.INK)
		draw_circle(at, radius, color))


## Flat on the ground, behind both pets.
func _oval(at: Vector2, radius: float, color: Color, rim := Style.INK, flat := 0.24) -> void:
	_floor_drawings.append(func() -> void:
		_floor.draw_set_transform(at, 0.0, Vector2(1.0, flat))
		_floor.draw_circle(Vector2.ZERO, radius + 9.0, rim)
		_floor.draw_circle(Vector2.ZERO, radius, color)
		_floor.draw_set_transform(Vector2.ZERO))


## Black with soot, with nothing but two eyes that blink.
func _soot(head: Vector2) -> void:
	loser.modulate = Color(0.13, 0.11, 0.13)
	suffering.act_out(Fighter.State.READY)
	if randf() < 0.2:
		_add_effect("puff", head + Vector2(randf_range(-40.0, 40.0), -10.0), Color(0.45, 0.42, 0.46), randf_range(0.9, 1.6), 0.8)
	if fmod(_since, 1.1) > 0.95:
		return
	for side: float in [-1.0, 1.0]:
		var at := head + Vector2(side * 24.0, 62.0)
		_drawings.append(func() -> void:
			draw_circle(at, 15.0, Color.WHITE)
			draw_circle(at + Vector2(-way * 4.0, 2.0), 6.0, Style.INK))
