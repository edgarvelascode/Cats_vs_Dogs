class_name UndeadShow
extends OwnShow
## The finishers of the undead pets.

const EARTH := Color("5a3a2a")
const MUD := Color("8a5a34")
const SLIME := Color("a9d86a")
const WATER := Color("7cc4a0")


# ---- Rattles ----

## He knows every hole in this yard.
func dig_site(ground: Vector2, fall: float) -> void:
	## When and in which hole the rival comes up.
	const POPS: Array[Vector2] = [Vector2(0.3, 1), Vector2(0.72, -1), Vector2(1.12, 1), Vector2(1.55, 0)]
	const STAY := 0.27
	for i in 3:
		_oval(ground + Vector2((i - 1) * 128.0, 4), 54.0 * ease(minf(1.0, fall * 1.3), 0.4), EARTH, MUD)
	if fall < 1.0:
		_squash(1.0, 1.0 - 0.95 * maxf(0.0, fall - 0.6) / 0.4)
		suffering.act_out(Fighter.State.STUNNED)
		return
	_bump("in", ground, 0.4)
	loser.modulate.a = 0.0
	acting.act_out(Fighter.State.READY)
	for i in POPS.size():
		var due := POPS[i].x
		if _since < due:
			break
		var is_last := i == POPS.size() - 1
		var hole := ground + Vector2(POPS[i].y * 128.0, 0)
		var up := ease(_part(due, 0.1), 0.4) * (1.0 - _part(due + STAY, 0.07))
		loser.modulate.a = 1.0 if up > 0.03 else 0.0
		loser.scale = Vector2(signf(loser.scale.x), 1.0) * _tall
		_squash(0.8, 0.72 * maxf(up, 0.03))
		loser.position = hole
		suffering.act_out(Fighter.State.READY if _since < due + STAY - 0.05 else Fighter.State.STUNNED)
		if _once("dirt %d" % i):
			for j in 6:
				_add_effect("rock", hole + Vector2(randf_range(-40.0, 40.0), -10.0), MUD, randf_range(0.6, 1.0), 0.45)
		# Too late, too late, and got it.
		var swing := _part(due + 0.1, 0.17)
		var gone := _part(due + STAY + 0.05, 0.12)
		if swing > 0.0 and gone < 1.0:
			var head := hole + Vector2(-way * 60.0, -140.0)
			var mallet := _put("bone_mallet", head + Vector2(-way * 30.0, -90.0 * (1.0 - swing * swing)), 0.95, way * lerpf(-1.1, 0.35, swing * swing))
			mallet.scale.x *= way
			mallet.modulate.a = 1.0 - gone
		if swing >= 1.0:
			_bump("bonk %d" % i, hole + Vector2(0, -120.0), 0.5)
			if is_last:
				_land(hole)
	if _since > POPS[-1].x + STAY + 0.3:
		# White flag.
		var tired := _part(POPS[-1].x + STAY + 0.3, 0.4)
		loser.scale = Vector2(signf(loser.scale.x), 1.0) * _tall
		loser.modulate.a = 1.0
		_squash(0.8, 0.34 * tired + 0.03)
		loser.position = ground
		suffering.act_out(Fighter.State.DIZZY)


## Every bone has a note in it.
func bone_solo(ground: Vector2, fall: float) -> void:
	const TUNE: Array[int] = [0, 2, 4, 2, 5, 3, 1, 4, 0, 5, 2]
	const BEAT := 0.21
	const BARS := 6
	const NOTES: Array[float] = [0.7, 0.8, 0.9, 1.05, 1.2, 1.4]
	var number := mini(int(_since / BEAT), TUNE.size() - 1)
	var t := fmod(_since, BEAT) / BEAT if _since < BEAT * TUNE.size() else 1.0
	var out := ease(minf(1.0, fall * 1.3), 0.4)
	for i in BARS:
		var hit := (1.0 - t) * float(i == TUNE[number] and _since > 0.0 and t < 1.0)
		var at := ground + Vector2((i - 2.5) * 54.0 * way, 10.0 + 9.0 * hit)
		var half := (74.0 - i * 7.0) * 0.5 * out
		var white := Color("fbf3dc").lerp(Style.SUN, hit)
		var turn := 0.35
		var arm := Vector2(sin(turn), -cos(turn)) * half
		for side: float in [-1.0, 1.0]:
			_dot(at + arm * side + Vector2(6, 0), 10.0, white)
			_dot(at + arm * side - Vector2(6, 0), 10.0, white)
		_line(PackedVector2Array([at - arm, at + arm]), white, 13.0)
	if fall < 1.0:
		loser.position.y -= sin(fall * PI) * 90.0
		return
	_land(ground)
	suffering.act_out(Fighter.State.STUNNED)
	if _since < BEAT * TUNE.size():
		_keep_striking(MoveData.Motion.SWAT, BEAT * 2.0)
		if _once("note %d" % number):
			var bar := ground + Vector2((TUNE[number] - 2.5) * 54.0 * way, 0)
			Sound.play(preload("res://sounds/bell.wav"), NOTES[TUNE[number]] * 1.3, -9.0)
			_add_effect("dust", bar, Color("f0d9a0"), 0.5, 0.25)
			_say("♪", bar + Vector2(0, -210.0), Color.from_hsv(TUNE[number] / 6.0, 0.4, 1.0), 0.6)
		var next := TUNE[mini(number + 1, TUNE.size() - 1)]
		var x := lerpf(TUNE[number], next, t)
		_hold_loser(ground + Vector2((x - 2.5) * 54.0 * way, -62.0 - sin(t * PI) * 92.0), way * (number + t) * PI, 0.8)
		return
	# And a bow.
	suffering.act_out(Fighter.State.KNOCKED_OUT)
	loser.position = ground + Vector2((TUNE[-1] - 2.5) * 54.0 * way, -8.0)


## His head gets carried away.
func chew_toy(ground: Vector2, fall: float) -> void:
	const SPIT := 1.35
	const BACK := 1.75
	var head: Node2D = winner.get_node("Parts/Head")
	head.visible = fall <= 0.0 or _since > BACK + 0.25
	if fall <= 0.0 or _since > BACK + 0.25:
		loser.position = _spat_out(ground)
		return
	var mouth := ground + Vector2(-way * 20.0, -104.0)
	var from := _home + Vector2(way * 10.0, -150.0)
	var home := _part(BACK, 0.25)
	var come := ease(fall, 1.6) * (1.0 - home)
	var size := lerpf(0.35, 1.25, come)
	var shake := sin(_since * 24.0) * (1.0 - _part(SPIT - 0.2, 0.15)) * float(_since > 0.12)
	var at := from.lerp(mouth, come) + Vector2(shake * 46.0, -26.0 * absf(shake))
	var turn := shake * 0.3
	var open := 1.0 - fall * fall if _since == 0.0 else 0.18 + _part(SPIT, 0.08) * 0.9 * (1.0 - home)
	for i in 2:
		var jaw := _put(["skull_jaw", "skull_top"][i], at + Vector2(0, [38.0, -46.0][i] * open * size).rotated(turn), size, turn + [0.34, -0.3][i] * open * way)
		jaw.scale.x *= way
	if fall < 1.0:
		return
	_land(ground)
	acting.act_out(Fighter.State.GUARD)
	if _since < SPIT:
		suffering.act_out(Fighter.State.STUNNED)
		_hold_loser(at + Vector2(way * 74.0, 6.0), PI / 2.0 * way + turn * 2.0, 0.9)
		if randf() < 0.5:
			_splash(at + Vector2(way * 60.0, 30.0), Color("bfe8f5"), 1, 40.0)
		if _since > 0.3 and int(_since * 24.0 / PI) % 2 == 0:
			_bump("shake %d" % int(_since * 24.0 / PI), at, 0.2)
		return
	if _once("spit"):
		_bump("ptooey", at, 0.5)
		_splash(at + Vector2(way * 70.0, 0), Color("bfe8f5"), 12, 40.0)
	loser.position = _spat_out(ground)


func _spat_out(ground: Vector2) -> Vector2:
	if _since == 0.0:
		return ground
	loser.z_index = 0
	var t := _part(1.35, 0.4)
	suffering.act_out(Fighter.State.KNOCKED_OUT if t < 1.0 else Fighter.State.DIZZY)
	if t >= 1.0:
		_bump("splat", ground + Vector2(way * 130.0, 0), 0.5)
		loser.modulate = Color(0.82, 0.95, 1.12)
		loser.scale.y *= 0.72 + 0.03 * sin(_clock * 20.0)
		if randf() < 0.15:
			_add_effect("drop", ground + Vector2(way * 130.0 + randf_range(-50.0, 50.0), -90.0), Color("bfe8f5"), 0.8, 0.4)
	return ground + Vector2(way * 130.0 * t, -sin(t * PI) * 130.0)


# ---- Nine ----

## She's in there somewhere.
func stop_hitting_yourself(ground: Vector2, fall: float) -> void:
	const BEAT := 0.34
	const HITS := 5
	const OUT := BEAT * HITS + 0.1
	if fall < 1.0:
		acting.act_out(Fighter.State.DASH, MoveData.Motion.BITE, 0.0, way * 2.0)
		winner.position = _home.lerp(ground, fall * fall)
		winner.modulate.a = 1.0 - 0.8 * fall
		return
	_bump("in", ground, 0.3)
	if _since < OUT:
		winner.modulate.a = 0.0
		var glow := 0.5 + 0.5 * sin(_clock * 9.0)
		loser.modulate = Color(0.7, 0.86, 1.5).lerp(Color.WHITE, 0.3 * glow)
		loser.position.y -= 14.0 + 6.0 * sin(_clock * 5.0)
		var number := int(_since / BEAT)
		var t := fmod(_since, BEAT) / BEAT
		if number < HITS and t < 0.45:
			suffering.act_out(Fighter.State.WINDUP, MoveData.Motion.SWAT)
			suffering.move.windup = 100
			suffering.frames = int(100.0 * (1.0 - t / 0.45))
		else:
			# Its own fist, in its own face.
			suffering.act_out(Fighter.State.STUNNED)
			loser.rotation = way * 0.4 * (1.0 - t) * (1.0 if number % 2 == 0 else -1.0)
			_bump("slap %d" % number, ground + Vector2(-way * 20.0, -20.0), 0.45)
			if _once("star %d" % number):
				_add_effect("star", ground + Vector2(-way * 26.0, -140.0), Style.SUN, 1.0, 0.25)
		return
	_land(ground)
	suffering.act_out(Fighter.State.KNOCKED_OUT)
	# Out she comes, and back to where she was.
	var t := _part(OUT, 0.55)
	winner.position = ground.lerp(_home, ease(t, 0.6)) - Vector2(0, sin(t * PI) * 190.0)
	winner.modulate.a = 0.2 + 0.8 * t


## All of them, for once in agreement.
func the_other_eight(ground: Vector2, fall: float) -> void:
	const LIFT := 0.35
	var up := ease(_part(0.0, LIFT), 0.5)
	var walked := maxf(0.0, _since - LIFT)
	# To the edge of the yard, where they stop for a word.
	var march := way * minf(78.0 * walked * (1.0 + 0.7 * walked), maxf(0.0, (_in_view(ground.x + way * 600.0, 190.0) - ground.x) * way))
	for i in 8:
		var is_bearer := i < 4
		# Four underneath, and four behind, looking sad about it.
		var place := Vector2(way * (i - 1.5) * 62.0, -34.0) if is_bearer else Vector2(way * (-190.0 - (i - 4) * 74.0), -40.0 - 46.0 * ((i - 4) % 2))
		var bob := Vector2(0, absf(sin(walked * 8.0 + i * 0.7)) * -11.0)
		var late := clampf(fall * 1.5 - i * 0.06, 0.0, 1.0)
		var from := _home + Vector2(-way * 420.0, -260.0 - 50.0 * (i % 3))
		var ghost := _put("res://pets/nine/life_%d.png" % (i + 1), from.lerp(ground + place + Vector2(march, 0), ease(late, 0.5)) + bob, 0.44, 0.06 * sin(_clock * 6.0 + i), not is_bearer)
		ghost.scale.x *= way
		ghost.modulate.a = 0.92
	if fall < 1.0:
		return
	_land(ground)
	suffering.act_out(Fighter.State.STUNNED if _since < LIFT else Fighter.State.KNOCKED_OUT)
	loser.is_frozen = _since > LIFT + 0.4
	# Feet first.
	loser.position = ground + Vector2(march + way * 34.0 * up, -64.0 * up + absf(sin(walked * 8.0)) * -9.0)
	if _since > LIFT and _once("dirge"):
		Sound.play(preload("res://sounds/bell.wav"), 0.5, -6.0)
	if _since > LIFT + 0.8 and _once("dirge 2"):
		Sound.play(preload("res://sounds/bell.wav"), 0.5, -6.0)


## There was one frame left.
func hang_in_there(ground: Vector2, fall: float) -> void:
	const IN := 0.45
	const SLIP := 1.3
	var nail := ground + Vector2(0, -352.0)
	var drop := SKY * (1.0 - fall * fall)
	var swing := 0.22 * exp(-_since * 2.4) * cos(_since * 9.0) if _since > 0.0 else 0.0
	var slipped := _part(SLIP, 0.12)
	swing += way * slipped * (0.42 + 0.16 * exp(-(_since - SLIP) * 5.0) * cos((_since - SLIP) * 20.0))
	var hang := func(down: Vector2) -> Vector2: return nail + down.rotated(swing) - Vector2(0, drop)
	if fall <= 0.0:
		return
	_put("portrait_back", hang.call(Vector2(0, 146.0)), 1.0, swing, true)
	_put("portrait", hang.call(Vector2(0, 146.0)), 1.0, swing)
	if fall < 1.0:
		return
	_land(ground)
	_dot(nail, 6.0, Color("c4cee2"))
	var t := _part(0.0, IN)
	var inside: Vector2 = hang.call(Vector2(4.0 * sin(_clock * 3.0), 148.0 + 14.0 * slipped))
	suffering.act_out(Fighter.State.STUNNED if t < 1.0 else (Fighter.State.GUARD if fmod(_since, 0.7) > 0.4 else Fighter.State.READY))
	_hold_loser((ground + Vector2(0, -MIDDLE)).lerp(inside, ease(t, 1.8)), t * TAU * way + swing, lerpf(1.0, 0.72, t))
	if t < 1.0:
		_add_effect("gust", loser.position, Color("cfe0ff"), 2.2, 0.3)
		return
	_bump("inside", inside, 0.3)
	if _since > SLIP:
		_bump("slip", inside, 0.4)


# ---- Bubbles ----

## Three good pumps.
func unclogged(ground: Vector2, fall: float) -> void:
	const PUMPS := 3
	const BEAT := 0.34
	const POP := BEAT * PUMPS + 0.4
	var high := 1.0
	if _since > 0.0 and _since < BEAT * PUMPS:
		var t := fmod(_since, BEAT) / BEAT
		high = 1.0 - 0.5 * sin(t * PI)
		_bump("pump %d" % int(_since / BEAT), ground, 0.3)
	elif _since >= BEAT * PUMPS and _since < POP:
		# Pulls, and pulls.
		high = 1.0 + 0.95 * ease(_part(BEAT * PUMPS, 0.4), 2.0)
	var top := -178.0 * high
	if _since < POP:
		_put("plunger", ground + Vector2(sin(_clock * 50.0) * 4.0 * float(high > 1.2), top - 88.0 - SKY * (1.0 - fall * fall)), 0.86)
		if fall < 1.0:
			return
		_land(ground)
		suffering.act_out(Fighter.State.STUNNED)
		_squash(1.0 / sqrt(high), high)
		return
	var gone := _since - POP
	if _once("pop"):
		_bump("pop", ground + Vector2(0, -200.0), 0.9)
		_splash(ground + Vector2(0, -190.0), WATER, 16, 60.0)
	_put("plunger", ground + Vector2(way * 90.0 * gone, -430.0 - 900.0 * gone), 0.86, way * gone * 3.0)
	# Snaps back, and folds up like an accordion.
	var t := minf(gone / 0.5, 1.0)
	suffering.act_out(Fighter.State.STUNNED if t < 1.0 else Fighter.State.DIZZY)
	loser.position = ground - Vector2(0, sin(t * PI) * 210.0)
	loser.rotation = way * t * TAU
	if t >= 1.0:
		_bump("down", ground, 0.6)
		_squash(1.25, 0.5 + 0.26 * exp(-(gone - 0.5) * 2.4) * cos((gone - 0.5) * 20.0))


## You could walk away from it. If it weren't for the slime.
func escargot(ground: Vector2, fall: float) -> void:
	const REACH := 1.45
	const OVER := 0.8
	var crept := _part(0.0, REACH + OVER)
	# Pulls itself together, and stretches.
	var pulse := sin(_since * 8.0)
	var start := -way * 330.0
	var goal := way * 210.0
	var x := lerpf(start, goal, crept) + pulse * 7.0 - way * 260.0 * (1.0 - fall)
	var snail := _put("big_snail", ground + Vector2(x, -128.0 + 4.0), 1.0)
	snail.scale *= Vector2(way * (1.0 + 0.07 * pulse), 1.0 - 0.05 * pulse)
	if fall <= 0.0:
		return
	var trail_from := ground + Vector2(start - way * 200.0, 6.0)
	var trail_to := ground + Vector2(x, 6.0)
	_floor_drawings.append(func() -> void:
		_floor.draw_line(trail_from, trail_to, Color(SLIME, 0.8), 17.0, true)
		_floor.draw_line(trail_from - Vector2(0, 4), trail_to - Vector2(0, 4), Color(1, 1, 1, 0.45), 4.0, true))
	_oval(ground + Vector2(0, 6), 88.0 * ease(minf(1.0, fall), 0.4), SLIME, Color("6f9f56"), 0.2)
	if fall < 1.0:
		return
	_bump("stuck", ground, 0.4)
	if _since < REACH:
		# Runs for its life, on the spot.
		suffering.act_out(Fighter.State.DASH, MoveData.Motion.BITE, 0.0, way * 3.0)
		suffering.facing = way
		loser.position.x += way * (18.0 + 6.0 * sin(_clock * 20.0))
		loser.rotation = way * 0.1
		if randf() < 0.3:
			_add_effect("drop", ground + Vector2(randf_range(-60.0, 60.0), -190.0), Color("8fd4f5"), 0.7, 0.4)
		return
	_land(ground)
	suffering.act_out(Fighter.State.STUNNED)
	loser.modulate = Color(0.82, 1.08, 0.7) * (1.7 if suffering.pet.color.get_luminance() < 0.45 else 1.0)
	loser.modulate.a = 1.0
	var flat := _part(REACH, 0.5)
	# Comes unstuck again, one end at a time.
	var up := _part(REACH + OVER + 0.1, 0.5)
	_squash(1.0 + 0.6 * flat - 0.4 * up, 1.0 - 0.86 * flat + 0.36 * up + 0.02 * sin(_clock * 18.0))
	if up >= 1.0:
		_dazed = ground + Vector2(0, -125.0)


## Goes off every day at the same time.
func old_faithful(ground: Vector2, fall: float) -> void:
	const RUMBLE := 0.55
	var shaking := _part(0.1, RUMBLE - 0.1) * float(_since < RUMBLE)
	var jitter := Vector2(sin(_clock * 60.0) * 7.0 * shaking, 0)
	var high := 0.0
	if _since > RUMBLE:
		var out := _since - RUMBLE
		high = (195.0 + 34.0 * sin(out * 8.0)) * ease(minf(1.0, out / 0.18), 0.4)
	if fall > 0.0:
		_put("toilet_bowl", ground + jitter + Vector2(0, -96.0 - SKY * (1.0 - fall * fall)), 1.1, 0.0, true)
	if fall < 1.0:
		loser.position.y -= 84.0 * fall
		return
	_bump("sat", ground, 0.6)
	suffering.act_out(Fighter.State.READY if _since < 0.2 else Fighter.State.STUNNED)
	if high <= 0.0:
		loser.position = ground + jitter + Vector2(0, -92.0)
		_squash(0.86, 0.8)
		if randf() < 0.5 * shaking:
			_splash(ground + Vector2(0, -60.0), WATER, 1, 70.0)
		return
	_land(ground)
	var top := ground + Vector2(sin(_clock * 6.0) * 10.0, -100.0 - high)
	_hold_loser(top + Vector2(0, -46.0), _since * 8.0 * way, 0.84)
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in 13:
		var t := i / 12.0
		var middle := (ground + Vector2(0, -98.0)).lerp(top, t)
		var half := lerpf(40.0, 54.0, t * t) + 6.0 * sin(t * 14.0 - _clock * 26.0)
		left.append(middle - Vector2(half, 0))
		right.append(middle + Vector2(half, 0))
	right.reverse()
	var column := left + right
	_drawings.append(func() -> void:
		var rim := column.duplicate()
		rim.append(rim[0])
		draw_colored_polygon(column, WATER)
		draw_polyline(rim, Style.INK, 6.0, true)
		for side: float in [-16.0, 14.0]:
			draw_line(ground + Vector2(side, -108.0), top + Vector2(side * 1.4, 14.0), Color(1, 1, 1, 0.6), 6.0, true))
	if randf() < 0.8:
		_splash(top, WATER, 2, 60.0)


# ---- Count Nibbles ----

## Use fresh.
func garlic_press(ground: Vector2, fall: float) -> void:
	const SQUEEZES: Array[float] = [0.0, 0.5, 1.0]
	const HIGHS: Array[float] = [0.56, 0.34, 0.16]
	const OPEN := 1.5
	var high := 1.0
	var gap := 1.0
	for i in SQUEEZES.size():
		if _since > SQUEEZES[i] and fall >= 1.0:
			high = lerpf(high, HIGHS[i], _part(SQUEEZES[i], 0.1))
			gap = high + 0.2 * _part(SQUEEZES[i] + 0.14, 0.16)
			if _since > SQUEEZES[i] + 0.1:
				_bump("squeeze %d" % i, ground, 0.5)
	gap += 3.4 * ease(_part(OPEN, 0.4), 2.0)
	var out := _part(OPEN, 0.3)
	_put("press_bottom", ground + Vector2(0, -30.0), 1.1, 0.0, true)
	var lid := ground + Vector2(0, -74.0 - 190.0 * gap - SKY * (1.0 - fall * fall))
	if fall >= 1.0 and _since < OPEN:
		# The hinge.
		_line(PackedVector2Array([ground + Vector2(way * 122.0, 28.0), ground + Vector2(way * 146.0, -70.0), lid + Vector2(way * 118.0, -34.0)]), Color("c4cee2"), 13.0)
	_put("press_top", lid, 1.1, way * 0.02 * sin(_clock * 40.0) * float(_since < OPEN)).scale.x *= -way
	if fall < 1.0:
		loser.position.y -= 34.0 * fall
		return
	_land(ground)
	acting.act_out(Fighter.State.GUARD if _since < OPEN else Fighter.State.WON)
	suffering.act_out(Fighter.State.STUNNED)
	loser.position = ground + Vector2(0, -34.0)
	var spring := 0.5 * ease(_part(OPEN + 0.1, 0.4), 0.4)
	_squash(1.0 + 0.75 * (1.0 - high) - 0.6 * spring, high + spring + 0.05 * sin(_clock * 16.0) * out)
	# What comes out of the holes smells terrible.
	if _since < OPEN:
		for i in 5:
			var long := 46.0 * _part(0.05, 1.1) + 4.0 * sin(_clock * 9.0 + i)
			var from := ground + Vector2((i - 2) * 30.0, 2.0)
			_line(PackedVector2Array([from, from + Vector2(5.0 * sin(i * 2.0), long * 0.6), from + Vector2(-4.0 * sin(i * 2.0), long)]), Color("f4ecd0"), 7.0)
	if randf() < 0.2:
		_add_effect("puff", ground + Vector2(randf_range(-110.0, 110.0), randf_range(-120.0, 0.0)), SLIME, 1.2, 0.7)


## One size fits nobody.
func does_not_fit(ground: Vector2, fall: float) -> void:
	const SLAMS: Array[float] = [0.0, 0.45]
	const JUMP := 0.85
	const SIT := 1.2
	var open := 1.0 - fall * fall
	for slam in SLAMS:
		if _since > slam and slam + 0.45 > _since:
			var t := (_since - slam) / 0.45
			open = 0.16 + 0.55 * sin(t * PI)
	if _since > 0.9:
		open = 0.2 - 0.2 * _part(SIT, 0.06)
	if _since > SIT + 0.4:
		# Somebody would like a word.
		open += 0.06 * maxf(0.0, sin(_clock * 24.0)) * maxf(0.0, sin(_clock * 4.0))
	var bed := ground + Vector2(0, -44.0)
	if fall <= 0.0:
		return
	_put("coffin_bed", bed, 1.12)
	var lid := _put("coffin_lid", bed + Vector2(-way * 20.0 * open, -46.0 - 150.0 * open - 420.0 * (1.0 - fall)), 1.12, -way * open * 0.5)
	lid.z_index = 1
	suffering.act_out(Fighter.State.KNOCKED_OUT)
	loser.position = ground + Vector2(way * 20.0, -58.0)
	loser.z_index = 0
	_squash(0.9, 0.86)
	if _since > SIT:
		# It really doesn't fit. The head stays outside.
		var side := _roomy_side(ground, 270.0)
		suffering.act_out(Fighter.State.STUNNED)
		loser.scale = Vector2(signf(loser.scale.x), 1.0) * _tall
		_squash(0.8, 0.94 + 0.05 * sin(_clock * 7.0))
		loser.rotation = side * (PI / 2.0 + 0.09 * sin(_clock * 13.0))
		loser.position = ground + Vector2(side * 52.0, -66.0)
		_dazed = ground + Vector2(side * 186.0, -150.0)
	if fall < 1.0:
		return
	for i in SLAMS.size():
		if _since > SLAMS[i]:
			_bump("slam %d" % i, ground, 0.5)
	if _since < JUMP:
		return
	# Then the Count sits on it, the way one does with a suitcase.
	var t := _part(JUMP, SIT - JUMP)
	var top := bed + Vector2(0, -62.0 - 150.0 * open * 0.4)
	winner.position = _home.lerp(top, t) - Vector2(0, sin(t * PI) * 190.0)
	winner.z_index = 2
	if t < 1.0:
		acting.act_out(Fighter.State.HOP)
	else:
		_land(ground)


## They sleep all day. You get used to the smell.
func hang_out(ground: Vector2, fall: float) -> void:
	const DOGS: Array[String] = ["pug", "beagle", "chihuahua"]
	const UP := 0.75
	var perch := ground + Vector2(0, -392.0)
	var t := ease(_part(0.05, UP), 0.7)
	var sway := sin(_clock * 2.0) * 0.09 * _part(UP, 0.4)
	_put("branch", perch + Vector2(0, -260.0 * (1.0 - ease(fall, 0.4))), 1.45, 0.0, true)
	if fall <= 0.0:
		return
	var body := (ground + Vector2(0, -MIDDLE)).lerp(perch + Vector2(0, 118.0), t)
	for i in 3:
		var side := i - 1.0
		var flying := _since < UP + 0.15
		var grip := body + Vector2(side * 84.0, -90.0)
		var from := _home + Vector2(-way * 380.0, -340.0 + 70.0 * i)
		var at := from.lerp(grip, ease(minf(1.0, fall * 1.2), 0.6)) if _since == 0.0 else grip
		# One on either side, and one that won't let go.
		var roost := perch + Vector2(side * 122.0 if i != 1 else way * 190.0, 66.0)
		at = at.lerp(roost, _part(UP + 0.1, 0.35)) + Vector2(0, sin(_clock * 9.0 + i) * 7.0 * float(flying))
		var bat := _put("res://pets/nibbles/%s_bat.png" % DOGS[i], at, 0.95, PI * _part(UP + 0.2, 0.25) + (sway if not flying else 0.0))
		bat.hframes = 2
		bat.frame = int(_clock * 11.0 + i) % 2 if _since < UP + 0.45 else 1
	if fall < 1.0:
		return
	_land(ground)
	var turned := ease(_part(UP - 0.3, 0.35), 0.6)
	suffering.act_out(Fighter.State.STUNNED if _since < UP + 0.5 else Fighter.State.DIZZY)
	_hold_loser(body, PI * turned + sway, 0.9)
	if _since > UP + 0.6 and _once("z%d" % int(_since * 1.6)):
		_say("z", body + Vector2(way * randf_range(110.0, 180.0), -60.0), Color("cfe0ff"), 0.9)


# ---- Patches ----

## A very good likeness.
func mini_you(ground: Vector2, fall: float) -> void:
	const SHAKE := 0.6
	const SPIN := 1.15
	const SLAM := 1.6
	var small := _doll()
	var hand := _home + Vector2(way * 74.0, -112.0)
	small.visible = true
	var turn := 0.0
	var move_by := Vector2.ZERO
	var size := Vector2.ONE
	var dangled := 0.0
	acting.act_out(Fighter.State.GUARD)
	if _since > 0.0 and _since < SHAKE:
		move_by.x = sin(_since * 34.0) * 1.0
		turn = sin(_since * 34.0) * 0.35
	elif _since < SPIN and _since > 0.0:
		var t := _part(SHAKE, SPIN - SHAKE)
		move_by.y = -1.3 * sin(t * PI)
		turn = ease(t, -2.0) * TAU * 2.0 * way
	elif _since > 0.0 and _since < SLAM:
		# As long as it will go.
		var t := _part(SPIN, 0.3)
		size = Vector2(1.0 - 0.35 * t, 1.0 + 0.6 * t)
		move_by.y = -1.2 * _part(SLAM - 0.14, 0.05)
	elif _since > 0.0:
		# Down on the table once, and then up by one foot.
		var down := _part(SLAM, 0.09)
		dangled = ease(_part(SLAM + 0.45, 0.35), 0.4)
		move_by.y = -1.2 * (1.0 - down)
		size = Vector2.ONE.lerp(Vector2(1.5, 0.26 + 0.03 * sin(_clock * 15.0)), down * (1.0 - dangled))
		turn = way * dangled * (PI + 0.3 * sin(_since * 4.0))
	small.position = hand.lerp(_home + Vector2(way * 84.0, 0), _part(SLAM, 0.09) * (1.0 - dangled)) + move_by * 26.0 + Vector2(0, 40.0 * (1.0 - _part(SLAM, 0.09)) - 26.0 * dangled)
	small.rotation = turn
	small.scale = Vector2(-way, 1.0) * _tall * 0.36 * size * ease(minf(1.0, fall * 1.5), 0.4)
	if _since < 0.12 and fall > 0.5:
		# It only hurts a little.
		_put("needle", small.position + Vector2(-way * lerpf(90.0, 34.0, _part(-0.2, 0.3) if _since > 0.0 else (fall - 0.5) * 2.0), -44.0), 0.44, way * 0.4).scale.x *= way
	if fall < 1.0:
		return
	_bump("poke", ground + Vector2(0, -90.0), 0.4)
	suffering.act_out(Fighter.State.STUNNED)
	if _since < SLAM:
		loser.scale *= size
		if absf(turn) > 0.0 and _since > SHAKE:
			_hold_loser(ground + Vector2(0, -MIDDLE) + move_by * 150.0, turn)
		else:
			loser.position += move_by * Vector2(90.0, 150.0)
			loser.rotation = turn
	else:
		loser.scale *= size
		if dangled > 0.0:
			_hold_loser(ground + Vector2(0, -MIDDLE - 90.0 * dangled), turn)
		else:
			loser.position += move_by * Vector2(0, 150.0)
		if _since > SLAM + 0.09:
			_land(ground)
	# A thread that nobody else can see.
	if _since < SLAM and int(_clock * 12.0) % 2 == 0:
		_add_effect("ray", small.position.lerp(ground, randf()) + Vector2(0, -80.0), Color("9cf04a"), 0.5, 0.3)


func _doll() -> Node2D:
	if "doll" not in _things:
		var holder := Sprite2D.new()
		var rig: PetRig = suffering.pet.rig.instantiate()
		holder.add_child(rig)
		add_child(holder)
		_things["doll"] = holder
		_doll_rig = rig
	var pose := Fighter.new(suffering.pet)
	pose.facing = 1
	pose.act_out(Fighter.State.READY)
	_doll_rig.show_fighter(pose, 0.0, 0.0, 0.016)
	return _things["doll"]


var _doll_rig: PetRig


## She only wanted to help with that.
func loose_thread(ground: Vector2, fall: float) -> void:
	const GONE := 1.35
	var thread := suffering.pet.color.lightened(0.15)
	var hand := _home + Vector2(way * (54.0 + 26.0 * sin(_since * 22.0) * float(_since < GONE)), -118.0 + 16.0 * cos(_since * 22.0) * float(_since < GONE))
	var t := _part(0.0, GONE)
	var left := 1.0 - t
	if fall < 1.0:
		var end := hand.lerp(ground + Vector2(-way * 40.0, -30.0), ease(fall, 0.5))
		if fall > 0.0:
			_line(PackedVector2Array([hand, end]), thread, 4.0)
		return
	_bump("hooked", ground + Vector2(0, -40.0), 0.3)
	acting.act_out(Fighter.State.GUARD if fmod(_since, 0.28) < 0.14 and _since < GONE else (Fighter.State.READY if _since < GONE else Fighter.State.WON))
	# Goes from the feet up, turning as it runs out.
	var turn := _since * 17.0
	suffering.act_out(Fighter.State.STUNNED)
	var heap := ease(t, 0.7)
	_put("thread_heap", ground + Vector2(0, 10.0 - 92.0 * heap), 0.3 + 0.62 * heap).modulate = suffering.pet.color.lightened(0.15)
	var top := ground + Vector2(0, -80.0 * heap)
	if left > 0.0:
		loser.position = top
		_squash((0.62 + 0.38 * absf(cos(turn))) * (1.0 if t < 0.8 else left * 5.0), maxf(0.02, left))
		var hip := top + Vector2(cos(turn) * 44.0, -6.0)
		_line(PackedVector2Array([hand, hand.lerp(hip, 0.5) + Vector2(0, 10.0 * sin(_clock * 40.0)), hip]), thread, 4.0)
		return
	loser.modulate.a = 0.0
	_land(ground)
	# It's still in there.
	if _since > GONE + 0.3 and fmod(_since, 1.0) < 0.88:
		for side: float in [-1.0, 1.0]:
			var at := ground + Vector2(side * 26.0, -92.0)
			_dot(at, 14.0, Color.WHITE)
			_dot(at + Vector2(-way * 4.0, 2.0), 3.0, Style.INK)
	if _since > GONE + 0.3 and fmod(_since, 0.5) < 0.05:
		_add_effect("dust", ground, thread, 0.6, 0.3)


## The instructions were for a lamp.
func wrong_way_up(ground: Vector2, fall: float) -> void:
	const DONE := 1.05
	if fall < 1.0:
		return
	_land(ground)
	if _since < DONE:
		acting.act_out(Fighter.State.READY)
		winner.position = ground + Vector2(sin(_since * 21.0) * 50.0 - way * 20.0, 0)
		loser.position.x += sin(_since * 30.0) * 22.0
		loser.rotation = sin(_since * 26.0) * 0.5
		suffering.act_out(Fighter.State.STUNNED)
		# Nobody needs to see this.
		for i in 3:
			_add_effect("puff", ground + Vector2(randf_range(-130.0, 130.0), randf_range(-210.0, 10.0)), [Color("fff6e3"), Color("e6dccb"), Color("f3ead8")].pick_random(), randf_range(2.4, 3.6), 0.3)
		var turn := _since * 13.0
		_put("needle", ground + Vector2(cos(turn) * 130.0, -110.0 + sin(turn) * 100.0), 0.55, turn)
		for i in 3:
			if _since > 0.25 + i * 0.28:
				_bump("sew %d" % i, ground, 0.25)
		return
	if _once("ta-da"):
		for i in 12:
			_add_effect("ray", ground + Vector2.from_angle(i * TAU / 12.0) * 120.0 + Vector2(0, -100.0), Style.SUN, 1.1, 0.5)
	winner.position = ground.lerp(_home, ease(_part(DONE, 0.3), 0.5))
	# Everything is back on. The head is on upside down.
	var step := sin(_since * 9.0)
	suffering.act_out(Fighter.State.DIZZY)
	loser.rotation = 0.07 * step
	loser.position = ground + Vector2(step * 14.0, -6.0 * absf(step))
	var head := loser.get_node_or_null("Parts/Head") as Node2D
	if head == null:
		return
	head.transform = Transform2D(PI + 0.12 * sin(_since * 4.5), head.scale, 0.0, head.position + Vector2(0, -122.0))
	for side: float in [-1.0, 0.0, 1.0]:
		var at := ground + Vector2(step * 14.0 + side * 20.0, -70.0)
		_line(PackedVector2Array([at - Vector2(0, 9), at + Vector2(0, 9)]), Color("ff5a4a"), 3.0)
