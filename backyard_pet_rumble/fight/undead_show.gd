class_name UndeadShow
extends FinisherShow
## The finishers of the undead pets.

const EARTH := Color("5a3a2a")
const MUD := Color("8a5a34")
const SLIME := Color("a9d86a")
const WATER := Color("7cc4a0")
const SPIT := Color("bfe8f5")
## Where the bone mallet is held, from its middle.
const MALLET_END := Vector2(-80, 48)

var _doll_rig: PetRig


## A tool that the winner holds by its end. At a turn of 0 it points up and ahead.
func _wield(id: String, end: Vector2, size: float, turn: float) -> void:
	var tool := _put(id, winner.paw_place() - (end * Vector2(way, 1.0) * size).rotated(way * turn), size, way * turn)
	tool.scale.x *= way


# ---- Rattles ----

## He knows every hole in this yard.
func dig_site(ground: Vector2) -> void:
	## When and in which hole the rival looks out, and from where he swings.
	const POPS: Array[Vector3] = [Vector3(1.24, 1, -88), Vector3(1.68, -1, -362), Vector3(2.12, 0, -205)]
	const BLOW := 0.3
	const APART := 142.0
	_go(ground - Vector2(way * 205.0, 0), 0.1, 0.4)
	for i in 3:
		_oval(ground + Vector2((i - 1) * APART, 4), 70.0 * ease(_at(0.45 + 0.1 * i, 0.2), 0.4), EARTH, MUD)
		_cue(0.45 + 0.1 * i, "scrape", 1.2 + 0.2 * i, -10.0)
	if _time < HIT:
		var into := _at(0.8, 0.2)
		loser.position.y += 240.0 * into * into
		if into > 0.0:
			_bury_below(ground.y + 6.0)
	else:
		_bump("in", ground, 0.3)
		loser.modulate.a = 0.0
	# The mallet is in his paw all along.
	var turn := -0.6
	var from := ground - Vector2(way * 205.0, 0)
	for i in POPS.size():
		var due := POPS[i].x
		var hole := ground + Vector2(way * POPS[i].y * APART, 0)
		var stand := ground + Vector2(way * POPS[i].z, 0)
		if _time < due - 0.16:
			break
		if _time < due + BLOW + 0.12:
			winner.position = from.lerp(stand, smoothstep(due - 0.16, due + 0.08, _time))
		else:
			winner.position = stand
		from = stand
		var blow := _at(due + BLOW - 0.1, 0.1)
		turn = lerpf(-0.6, -1.0, _at(due - 0.1, 0.2)) if blow <= 0.0 else lerpf(-1.0, 0.95, blow * blow)
		turn = lerpf(turn, -0.6, _at(due + BLOW + 0.12, 0.12))
		var is_last := i == POPS.size() - 1
		if _time < due + BLOW + 0.12:
			_winner_does(Fighter.State.READY, PetRig.Face.ROAR if blow > 0.0 else PetRig.Face.CALM)
		if _time < due:
			continue
		if _once("dirt %d" % i):
			_hear("pop", 1.1 + 0.15 * i, -8.0)
			for j in 6:
				var side := 1.0 if j % 2 == 0 else -1.0
				_throw_effect("rock", hole + Vector2(side * randf_range(66.0, 84.0), -6.0), MUD, Vector2(side * randf_range(60.0, 220.0), randf_range(-260.0, -80.0)), randf_range(0.6, 1.0), 0.45)
		# Too late, too late, and got it.
		var up := ease(_at(due, 0.1), 0.4) * (1.0 - _at(due + BLOW - (0.02 if is_last else 0.1), 0.05))
		if up > 0.02:
			loser.modulate.a = 1.0
			loser.scale = Vector2(signf(loser.scale.x), 1.0) * _tall
			_sit_in(hole.x, ground.y + 4.0, up * 1.25, 1.0)
			_show_tail(loser, false)
			_bury_below(ground.y + 2.0)
			_rival_does(Fighter.State.READY, PetRig.Face.SCARED if i == 0 or (is_last and blow > 0.3) else PetRig.Face.CALM)
			if i == 1 and up > 0.7:
				# Missed me.
				_dot(loser.mouth_place() + Vector2(0, 9.0 + 5.0 * sin(_clock * 30.0)), 10.0, Color("ff7a9a"))
				_cue(due + 0.08, "squeak", 0.8, -4.0)
		if blow >= 1.0:
			if is_last:
				_land(hole)
			else:
				_bump("bonk %d" % i, hole + Vector2(0, -10.0), 0.3)
	if _time < 2.75:
		winner.grip = winner.position + Vector2(way * 58.0, -104.0 + 34.0 * maxf(0.0, turn))
		_wield("bone_mallet", MALLET_END, 1.15, turn)
	var tired := _at(2.75, 0.4)
	if tired > 0.0:
		# Had enough. And a bump to prove it.
		loser.modulate.a = 1.0
		loser.scale = Vector2(signf(loser.scale.x), 1.0) * _tall
		_sit_in(ground.x, ground.y + 4.0, tired * 1.25, 1.0)
		_show_tail(loser, false)
		_bury_below(ground.y + 2.0)
		_rival_does(Fighter.State.DIZZY, PetRig.Face.HURT)
		_dot(loser.head_place() + Vector2(6.0, -58.0), 15.0 * tired, Color("ff8a8a"))
		_dazed = loser.head_place() + Vector2(0, -76.0)


## Every bone has a note in it.
func bone_solo(ground: Vector2) -> void:
	const TUNE: Array[int] = [0, 2, 4, 2, 5, 3, 1, 4]
	const BEAT := 0.21
	const BARS := 6
	const NOTES: Array[float] = [0.7, 0.8, 0.9, 1.05, 1.2, 1.4]
	const OUCH := HIT + BEAT * 8
	const AGAIN := 3.2
	const LAST := 5
	const ITSELF := 4.1
	_cheers_at = 3.55
	var played := mini(int(_since / BEAT), TUNE.size() - 1)
	var bar := TUNE[played] if _time < OUCH else LAST if _time < ITSELF else LAST - 1
	var knock := fmod(_since, BEAT) / BEAT if _time < OUCH else _at(OUCH, 0.3) if _time < AGAIN else _at(AGAIN, 0.3) if _time < ITSELF else _at(ITSELF, 0.3)
	var out := ease(_at(0.45, 0.3), 0.4)
	var place := func(which: float) -> Vector2: return ground + Vector2((which - 2.5) * 56.0 * way, 0)
	for i in BARS:
		var hit := (1.0 - knock) * float(i == bar and _time >= HIT)
		var at: Vector2 = place.call(float(i)) + Vector2(0, 10.0 + 9.0 * hit)
		var half := (78.0 - i * 7.0) * 0.5 * out
		var white := Color("fbf3dc").lerp(Style.SUN if _time < OUCH or _time >= AGAIN else Color("8fc7a0"), hit)
		var arm := Vector2(sin(0.35), -cos(0.35)) * half
		if half < 1.0:
			continue
		for side: float in [-1.0, 1.0]:
			_dot(at + arm * side + Vector2(6, 0), 10.0, white)
			_dot(at + arm * side - Vector2(6, 0), 10.0, white)
		_line(PackedVector2Array([at - arm, at + arm]), white, 13.0)
	# He stands behind the row, and keeps time.
	var next := TUNE[mini(played + 1, TUNE.size() - 1)] if _time < OUCH - BEAT else LAST
	var where: Vector2 = place.call(lerpf(TUNE[played], next, knock)) if _time < OUCH else place.call(float(LAST))
	if _time < HIT:
		where = place.call(0.0)
		winner.position = _home.lerp(where + Vector2(-way * 150.0, -34.0), smoothstep(0.2, 0.75, _time))
	else:
		winner.position = where + Vector2(-way * 150.0, -34.0)
	if _time < _cheers_at:
		var blow := pow(knock, 7.0) if _time < OUCH - 0.02 else 0.0
		if _is_between(OUCH, AGAIN):
			blow = pow(_at(AGAIN - 0.12, 0.12), 2.0)
		elif _time < HIT:
			blow = pow(_at(HIT - 0.15, 0.15), 2.0)
		_winner_does(Fighter.State.READY, PetRig.Face.CALM if _time < HIT or _time > OUCH else PetRig.Face.SHUT)
		winner.rotation = way * 0.12 * _at(OUCH + 0.1, 0.15) * (1.0 - _at(AGAIN - 0.2, 0.1))
		winner.grip = winner.position + Vector2(way * (64.0 - 8.0 * blow), -112.0 + 50.0 * blow)
		_wield("bone_mallet", MALLET_END, 0.86, lerpf(-0.8, 1.0, blow))
	if _time < HIT:
		loser.position = ground.lerp(where, _at(0.6, 0.4)) - Vector2(0, sin(_at(0.6, 0.4) * PI) * 110.0)
		return
	_land(ground, "", 0.4)
	if _time < OUCH and _once("note %d" % played):
		_hear("bell", NOTES[TUNE[played]] * 1.3, -7.0)
		_say("♪", where + Vector2(0, -230.0), Color.from_hsv(TUNE[played] / 6.0, 0.4, 1.0), 0.6)
	if _time < OUCH:
		_rival_does(Fighter.State.STUNNED, PetRig.Face.SCARED if played % 2 == 0 else PetRig.Face.HURT)
		_hold_loser(where + Vector2(0, -62.0 - sin(knock * PI) * 92.0), way * (played + knock) * PI, 0.8)
		return
	# That one was wrong.
	if _once("ouch"):
		_hear("clang", 0.7, -4.0)
		boom.emit(where, 0.4, false)
	if _when(AGAIN, "right"):
		_hear("bell", NOTES[LAST] * 1.3, -4.0)
		_say("♪", where + Vector2(0, -190.0), Style.SUN, 0.8)
		boom.emit(where, 0.3, false)
	_rival_does(Fighter.State.STUNNED if _time < AGAIN else Fighter.State.DIZZY, PetRig.Face.HURT)
	var hop := sin(_at(AGAIN, 0.36) * PI) * 120.0
	loser.position = where + Vector2(0, -8.0 - hop)
	_squash(1.2 - 0.1 * float(_time > AGAIN), 0.5 if hop < 1.0 else 0.8)
	if _time > ITSELF - 0.35:
		# Now it has the tune in its head.
		var key: Vector2 = place.call(float(LAST - 1))
		loser.face = PetRig.Face.CALM if _time < ITSELF + 1.0 else PetRig.Face.SHUT
		loser.scale.y *= 1.0 + 0.36 * _at(ITSELF - 0.35, 0.15)
		loser.grip = key + Vector2(0, -92.0 * _at(ITSELF - 0.35, 0.2) * (1.0 - pow(_at(ITSELF - 0.08, 0.08), 2.0)) - 12.0)
		if _when(ITSELF, "by itself"):
			_hear("bell", NOTES[LAST - 1] * 1.3, -4.0)
			_say("♪", key + Vector2(0, -170.0), Style.SUN, 0.8)


## His head gets carried away.
func chew_toy(ground: Vector2) -> void:
	const OUT := 2.35
	const BACK := 2.75
	const LAND := 0.4
	var head: Node2D = winner.get_node("Parts/Head")
	head.visible = _time < STRIKE or _time > BACK + 0.25
	var mouth := ground + Vector2(-way * 40.0, -104.0)
	var home := _at(BACK, 0.25)
	if not head.visible:
		var from := _home + Vector2(way * 10.0, -150.0)
		var come := ease(_fall, 1.6) * (1.0 - home)
		var size := lerpf(0.35, 1.25, come)
		var shake := sin(_since * 24.0) * (1.0 - _at(OUT - 0.2, 0.15)) * float(_since > 0.12)
		var at := from.lerp(mouth, come) + Vector2(shake * 46.0, -26.0 * absf(shake))
		var turn := shake * 0.3
		var open := 1.0 - _fall * _fall if _time < HIT else 0.2 + _at(OUT, 0.08) * 0.9 * (1.0 - home)
		_cue(STRIKE, "whoosh", 1.2, -4.0)
		if _time > HIT:
			_winner_does(Fighter.State.GUARD)
		for i in 2:
			var jaw := _put(["skull_jaw", "skull_top"][i], at + Vector2(0, [38.0, -46.0][i] * open * size).rotated(turn), size, turn + [0.34, -0.3][i] * open * way)
			jaw.scale.x *= way
		if _is_between(HIT, OUT):
			_land(ground, "crunch", 0.8)
			_cue(HIT + 0.02, "squeak", 0.8, 0.0)
			_rival_does(Fighter.State.STUNNED, PetRig.Face.HURT if _time < 1.3 else PetRig.Face.SCARED)
			# The head looks out on the far side.
			_hold_loser(at + Vector2(way * 178.0, 6.0), PI / 2.0 * way + turn * 2.0, 0.9)
			if randf() < _delta * 20.0:
				_splash(at + Vector2(way * 60.0, 30.0), SPIT, 1, 40.0)
			var number := int(_since * 24.0 / PI)
			if _time > 1.3 and number % 2 == 0 and _time < OUT - 0.15 and _once("shake %d" % number):
				_hear("squeak", 0.9 + 0.1 * (number % 3), -5.0)
				boom.emit(at, 0.2, false)
	if _time < OUT:
		return
	if _once("ptooey"):
		_hear("pop", 0.7, 0.0)
		boom.emit(mouth, 0.4, false)
		_splash(mouth + Vector2(way * 70.0, 0), SPIT, 12, 40.0)
	var t := _at(OUT, LAND)
	var far := minf(130.0, _room(130.0, 90.0))
	loser.position = ground + Vector2(way * far * t, -sin(t * PI) * 130.0)
	_rival_does(Fighter.State.KNOCKED_OUT if t < 1.0 else Fighter.State.DIZZY, PetRig.Face.HURT if _time < 3.4 or _now_and_then(3.6) > 0.0 else PetRig.Face.CALM)
	if t < 1.0:
		return
	var spot := ground + Vector2(way * far, 0)
	_bump("splat", spot, 0.5, "splash")
	loser.modulate = Color(0.82, 0.95, 1.12)
	_squash(1.1, 0.8 + 0.03 * sin(_clock * 20.0))
	if randf() < _delta * 8.0:
		_add_effect("drop", spot + Vector2(randf_range(-50.0, 50.0), -90.0), SPIT, 0.8, 0.4)
	if _time < 3.3:
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)


# ---- Nine ----

## She's in there somewhere.
func stop_hitting_yourself(ground: Vector2) -> void:
	const BLOWS: Array[float] = [1.36, 1.76, 2.5]
	const OUT := 2.72
	if _time < HIT:
		_go(ground, 0.5, 0.5)
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
		winner.position.y -= 40.0 * sin(_at(0.5, 0.5) * PI)
		winner.modulate.a = 1.0 - 0.85 * _at(0.65, 0.35)
		return
	_bump("in", ground, 0.2, "slide_down")
	if _time < OUT:
		winner.modulate.a = 0.0
		var glow := 0.5 + 0.5 * sin(_clock * 9.0)
		loser.modulate = Color(0.7, 0.86, 1.5).lerp(Color.WHITE, 0.3 * glow)
		var float_by := Vector2(0, -14.0 - 6.0 * sin(_clock * 5.0))
		loser.position += float_by
		var number := 0 if _time < BLOWS[0] + 0.1 else 1 if _time < BLOWS[1] + 0.12 else 2
		var due := BLOWS[number]
		var is_last := number == 2
		var start := 1.05 if number == 0 else BLOWS[number - 1] + 0.12
		# The paw goes out by itself, all the way.
		var away := ground + float_by + Vector2(-way * 158.0, -150.0)
		var chin := loser.head_place() + Vector2(-way * 34.0, 14.0)
		var draws := smoothstep(start, start + 0.16, _time)
		var blow := pow(_at(due - 0.07, 0.07), 2.0)
		var fight := float(is_last) * _at(start + 0.14, 0.1) * (1.0 - blow)
		var paw := (ground + float_by + Vector2(-way * 60.0, -70.0)).lerp(away, draws).lerp(chin, blow)
		paw += Vector2(sin(_clock * 55.0) * 8.0, cos(_clock * 47.0) * 6.0) * fight
		_rival_does(Fighter.State.READY, PetRig.Face.SCARED if _time < due else PetRig.Face.HURT)
		loser.grip = paw
		# A white glove, so that everybody sees whose it is.
		_dot(loser.paw_place(), 20.0, suffering.pet.color.lightened(0.35))
		loser.rotation = way * (0.12 * draws * (1.0 - blow) + 0.4 * blow * exp(-maxf(0.0, _time - due) * 9.0)) + 0.05 * sin(_clock * 50.0) * fight
		if fight > 0.3:
			_sweat()
			_cue(start + 0.2, "scrape", 1.6, -8.0)
		for i in BLOWS.size():
			if _time >= BLOWS[i] and _once("blow %d" % i):
				_add_effect("star", chin, Style.SUN, 1.1 + 0.3 * i, 0.28)
				if i < 2:
					_hear("hit_light" if i == 0 else "hit_heavy")
					boom.emit(chin + Vector2(0, 100.0), 0.45, false)
				else:
					_land(ground)
		return
	_rival_does(Fighter.State.KNOCKED_OUT, PetRig.Face.HURT)
	var twitch := sin(_at(3.6, 0.5) * PI)
	if twitch > 0.0:
		# Not again.
		loser.grip = loser.head_place() + Vector2(-way * (70.0 - 30.0 * absf(sin(_time * 24.0))), -40.0)
		_dot(loser.paw_place(), 20.0, suffering.pet.color.lightened(0.35))
		loser.face = PetRig.Face.SCARED
		_cue(3.6, "squeak", 1.5, -8.0)
	_dazed = ground + Vector2(way * 40.0, -110.0)
	# Out she comes, and back to where she was.
	var t := _at(OUT, 0.5)
	_cue(OUT, "slide_up", 1.2, -8.0)
	winner.position = ground.lerp(ground - Vector2(way * 235.0, 0), ease(t, 0.6)) - Vector2(0, sin(t * PI) * 190.0)
	winner.modulate.a = 0.2 + 0.8 * t
	if t < 1.0:
		_winner_does(Fighter.State.HOP, PetRig.Face.CALM)


## All of them, for once in agreement.
func the_other_eight(ground: Vector2) -> void:
	const LIFT := 1.2
	var side := _roomy_side(ground, 480.0)
	var up := ease(_at(LIFT, 0.3), 0.5)
	var walked := maxf(0.0, _time - LIFT - 0.2)
	# To the edge of the yard, where they stop for a word.
	var far := absf(_in_view(ground.x + side * 330.0, 356.0) - ground.x)
	var march := side * minf(135.0 * walked, far)
	var is_walking := absf(march) < far
	var step := sin(walked * 8.0) * float(is_walking)
	# Nine goes in front, with a light.
	var lead := ground + Vector2(side * 254.0, 0)
	_go(lead, 0.45, 0.5)
	if _time > 0.95:
		winner.position = lead + Vector2(march, 0)
		_winner_does(Fighter.State.READY, PetRig.Face.SHUT if _now_and_then(1.6, 0.9) > 0.0 else PetRig.Face.CALM)
		acting.facing = int(side)
	if _time > 0.3:
		var ahead := side if _time > 0.95 else float(way)
		winner.grip = winner.position + Vector2(ahead * 62.0, -100.0)
		_in_paw("candle", Vector2(ahead * 6.0, -34.0), 0.62, 0.05 * step)
	for i in 8:
		var is_bearer := i < 4
		# Four underneath, and four behind, looking sad about it.
		var place := Vector2(side * (i - 1.5) * 90.0, -44.0) if is_bearer else Vector2(-side * (222.0 + (i - 4) * 74.0), -56.0 - 40.0 * ((i - 4) % 2))
		var bob := Vector2(0, absf(sin(walked * 8.0 + i * 0.7)) * -10.0 * float(is_walking) + 4.0 * sin(_clock * 3.0 + i))
		var late := clampf(_at(0.5, 0.5) * 1.5 - i * 0.06, 0.0, 1.0)
		var from := ground + Vector2(-side * 620.0, -260.0 - 50.0 * (i % 3))
		if late <= 0.0:
			continue
		var ghost := _put("nine/life_%d" % (i + 1), from.lerp(ground + place + Vector2(march, 0), ease(late, 0.5)) + bob, 0.62 if is_bearer else 0.5, 0.06 * sin(_clock * 6.0 + i), not is_bearer)
		ghost.scale.x *= side
		ghost.modulate.a = 0.94
	if _time < HIT:
		return
	_land(ground, "", 0.3)
	suffering.facing = int(side)
	var peeps := _is_between(2.25, 2.55) or _now_and_then(3.9, 0.35) > 0.0
	_rival_does(Fighter.State.STUNNED if _time < LIFT else Fighter.State.READY, PetRig.Face.HURT if _time < LIFT else PetRig.Face.CALM if peeps else PetRig.Face.SHUT)
	loser.is_frozen = _time > LIFT + 0.2
	# On its back, feet first.
	_hold_loser((ground + Vector2(march, -MIDDLE)).lerp(ground + Vector2(march, -138.0 - absf(step) * 8.0), up), -side * PI / 2.0 * up)
	_cue(2.25, "squeak", 1.5, -12.0)
	for i in 3:
		_cue(1.2 + i * 0.8, "bell", 0.5, -3.0)


## There was one frame left.
func hang_in_there(ground: Vector2) -> void:
	const IN := 1.42
	const SLIP := 1.75
	const STRAIGHT := 2.5
	const AGAIN := 3.25
	var nail := ground + Vector2(0, -306.0)
	var drop := _drop(0.95, 0.4)
	var swing := 0.0
	if _time > 0.95:
		swing = 0.2 * exp(-(_time - 0.95) * 2.4) * cos((_time - 0.95) * 9.0)
	for slip: float in [SLIP, AGAIN]:
		if _time > slip:
			swing += way * _at(slip, 0.12) * (0.4 + 0.16 * exp(-(_time - slip) * 5.0) * cos((_time - slip) * 20.0)) * (1.0 - float(slip == SLIP) * smoothstep(STRAIGHT - 0.2, STRAIGHT, _time))
	var hang := func(down: Vector2) -> Vector2: return nail + down.rotated(swing) - Vector2(0, drop)
	# He'll have that straight in no time.
	_go(ground - Vector2(way * 205.0, 0), 2.0, 0.28)
	_go(ground - Vector2(way * 285.0, 0), AGAIN + 0.1, 0.25)
	if _is_between(1.3, AGAIN + 0.35):
		_winner_does(Fighter.State.READY, PetRig.Face.CALM if _time < AGAIN else PetRig.Face.HURT)
	if _is_between(STRAIGHT - 0.24, STRAIGHT + 0.16):
		winner.grip = hang.call(Vector2(-way * 100.0, 180.0))
	_cheers_at = AGAIN + 0.5
	if _time < 0.55:
		return
	_put("portrait_back", hang.call(Vector2(0, 146.0)), 1.0, swing, true)
	_put("portrait", hang.call(Vector2(0, 146.0)), 1.0, swing)
	_dot(nail, 6.0, Color("c4cee2"))
	if _time > 0.95:
		_bump("nailed", nail, 0.2, "block")
	if _time < HIT:
		return
	_land(ground, "slide_up", 0.4)
	var t := _at(HIT, IN - HIT)
	var slid := _at(SLIP, 0.12) * (1.0 - _at(STRAIGHT - 0.2, 0.2)) + _at(AGAIN, 0.12)
	var inside: Vector2 = hang.call(Vector2(4.0 * sin(_clock * 3.0), 148.0 + 14.0 * slid))
	_rival_does(Fighter.State.STUNNED if t < 1.0 else Fighter.State.GUARD if _is_between(2.75, AGAIN) else Fighter.State.READY,
		PetRig.Face.SCARED if t < 1.0 or slid > 0.5 and _time < 2.2 else PetRig.Face.SHUT if _is_between(STRAIGHT, AGAIN) else PetRig.Face.HURT if _is_between(AGAIN, 3.7) else PetRig.Face.CALM)
	_hold_loser((ground + Vector2(0, -MIDDLE)).lerp(inside, ease(t, 1.8)), t * TAU * way + swing, lerpf(1.0, 0.72, t))
	if t < 1.0:
		_add_effect("gust", loser.position, Color("cfe0ff"), 2.2, 0.3)
		return
	_bump("inside", inside, 0.3, "pop")
	if _time > SLIP:
		_bump("slip", inside, 0.3, "scrape")
	if _time > STRAIGHT:
		_bump("straight", inside, 0.1, "chime")
	if _time > AGAIN:
		_bump("slip again", inside, 0.3, "scrape")


# ---- Bubbles ----

## Three good pumps.
func unclogged(ground: Vector2) -> void:
	const PUMPS := 3
	const BEAT := 0.3
	const PULL := HIT + BEAT * PUMPS
	const POP := PULL + 0.42
	const SIZE := 0.86
	var high := 1.0
	if _is_between(HIT, PULL):
		high = 1.0 - 0.5 * sin(fmod(_since, BEAT) / BEAT * PI)
		if _once("pump %d" % int(_since / BEAT)):
			_hear("glug", 0.8 + 0.12 * int(_since / BEAT), 0.0)
			boom.emit(ground, 0.3, false)
	elif _is_between(PULL, POP):
		# Pulls, and pulls.
		high = 1.0 + 0.8 * ease(_at(PULL, 0.42), 2.0)
		_cue(PULL, "slide_up", 0.9, -4.0)
	var crown := _head_high + 34.0
	var cup := ground + Vector2(sin(_clock * 50.0) * 4.0 * float(high > 1.2), -crown * high - 88.0 - _drop(HIT, 0.4))
	if _time < 0.6:
		# Up, and out of the picture.
		winner.position = _home.lerp(Vector2(ground.x - way * 58.0, ground.y - SKY), pow(_at(0.26, 0.34), 1.6))
		if _time > 0.26:
			_winner_does(Fighter.State.HOP, PetRig.Face.ROAR)
			_cue(0.28, "slide_up", 1.4, -10.0)
	if _time < POP:
		if _time > 0.6:
			_put("plunger", cup, SIZE)
			# He has the stick, and hangs on for dear life.
			var stick := cup + Vector2(0, -58.0)
			winner.position = Vector2(stick.x - way * 58.0, minf(ground.y, stick.y + 118.0))
			winner.grip = stick
			_winner_does(Fighter.State.HOP, PetRig.Face.SHUT if _time > PULL else PetRig.Face.ROAR)
			winner.rotation = -way * 0.25 * _at(PULL, 0.4)
		if _time < HIT:
			return
		_land(ground, "", 0.7)
		_rival_does(Fighter.State.STUNNED, PetRig.Face.HURT if _time < PULL else PetRig.Face.SCARED)
		_squash(1.0 / sqrt(high), high)
		return
	var gone := _time - POP
	_bump("pop", ground + Vector2(0, -160.0), 0.9, "pop")
	if _once("wet"):
		_splash(ground + Vector2(0, -190.0), WATER, 16, 60.0)
	# Both of them land somewhere.
	var back := _at(POP, 0.45)
	var side := ground - Vector2(way * 250.0, 0)
	winner.position = _arc(ground + Vector2(-way * 58.0, -210.0), side, back, 90.0)
	if back < 1.0:
		_winner_does(Fighter.State.STUNNED, PetRig.Face.SCARED)
		winner.rotation = -way * back * TAU
		_put("plunger", winner.position + Vector2(way * 30.0, -120.0), SIZE, -way * back * TAU)
	else:
		_bump("he lands", side, 0.3)
		# It isn't done yet.
		var leaps := _at(3.4, 0.45)
		var stands := side - Vector2(way * 96.0, -4.0)
		if leaps < 1.0:
			_stand("plunger", _arc(stands, loser.head_place() + Vector2(0, 14.0), leaps, 190.0), 0.66).rotation = _wobble(POP + 0.45, 0.2)
			_cue(3.4, "pop", 1.3, -6.0)
		else:
			_stand("plunger", loser.head_place() + Vector2(0, 14.0), 0.66).rotation = _wobble(3.85, 0.2)
			_bump("and on", ground, 0.4, "splash")
	# Snaps back, and folds up like an accordion.
	var t := minf(gone / 0.5, 1.0)
	_rival_does(Fighter.State.STUNNED if t < 1.0 else Fighter.State.DIZZY, PetRig.Face.SCARED if t < 1.0 else PetRig.Face.HURT)
	loser.position = ground - Vector2(0, sin(t * PI) * 170.0)
	loser.rotation = way * t * TAU
	if t >= 1.0:
		_bump("down", ground, 0.6)
		_cue(POP + 0.52, "boing", 1.0, -4.0)
		_squash(1.25, 0.56 + 0.26 * exp(-(gone - 0.5) * 2.4) * cos((gone - 0.5) * 20.0))


## You could walk away from it. If it weren't for the slime.
func escargot(ground: Vector2) -> void:
	const REACH := 2.5
	const OVER := 0.7
	const DONE := 3.35
	var crept := _at(HIT, REACH + OVER - HIT)
	# Pulls itself together, and stretches.
	var pulse := sin(_since * 8.0)
	var room := _room(215.0, 130.0)
	var x := way * (lerpf(-330.0, maxf(room, 160.0), crept) + pulse * 7.0 - 260.0 * (1.0 - _at(0.4, 0.6)))
	var snail := _put("big_snail", ground + Vector2(x, -124.0), 1.0)
	snail.scale *= Vector2(way * (1.0 + 0.07 * pulse), 1.0 - 0.05 * pulse)
	# Somebody has to steer.
	if _time < 0.6:
		_leap(ground + Vector2(x - way * 54.0, -204.0), 0.2, 0.4, 90.0)
	elif room > 150.0 or _time < DONE:
		winner.position = ground + Vector2(x - way * 54.0, -204.0 + 8.0 * pulse)
		winner.z_index = 1
		if _time < DONE:
			_winner_does(Fighter.State.READY, PetRig.Face.CALM if _time < REACH else PetRig.Face.SHUT)
			if _time > HIT and _time < REACH:
				winner.grip = winner.position + Vector2(way * 70.0, -120.0 - 10.0 * pulse)
	else:
		# No room out there. Then rather back here.
		winner.position = ground + Vector2(x - way * 54.0, -204.0)
		_leap(ground - Vector2(way * 230.0, 0), DONE, 0.4)
	var trail_from := ground + Vector2(-way * 530.0, 6.0)
	var trail_to := ground + Vector2(x, 6.0)
	_floor_drawings.append(func() -> void:
		_floor.draw_line(trail_from, trail_to, Color(SLIME, 0.8), 17.0, true)
		_floor.draw_line(trail_from - Vector2(0, 4), trail_to - Vector2(0, 4), Color(1, 1, 1, 0.45), 4.0, true))
	_oval(ground + Vector2(0, 6), 88.0 * ease(_at(0.7, 0.3), 0.4), SLIME, Color("6f9f56"), 0.2)
	if _time < HIT:
		return
	_bump("stuck", ground, 0.2, "splash")
	if _time < REACH:
		# Runs for its life, on the spot.
		var looks := _is_between(1.3, 1.55) or _is_between(1.95, REACH)
		suffering.act_out(Fighter.State.READY, MoveData.Motion.BITE, 0.0, way * 2.0)
		loser.walk(900.0 * _delta)
		loser.face = PetRig.Face.SCARED if looks or _time > 2.0 else PetRig.Face.HURT
		suffering.facing = -way if looks else way
		loser.position.x += way * (18.0 + 6.0 * sin(_clock * 20.0))
		loser.rotation = way * (0.12 if not looks else 0.04)
		loser.z_index = 1
		_sweat()
		for i in 5:
			_cue(1.1 + i * 0.28, "glug", 0.6 + 0.05 * i, -9.0 + i)
		return
	_land(ground, "splash", 0.7)
	loser.modulate = Color(0.82, 1.08, 0.7) * (1.7 if suffering.pet.color.get_luminance() < 0.45 else 1.0)
	loser.modulate.a = 1.0
	var flat := _at(REACH, 0.4)
	# Comes unstuck again, one end at a time.
	var up := _at(REACH + OVER + 0.1, 0.5)
	_rival_does(Fighter.State.DIZZY, PetRig.Face.HURT if _time < 3.9 else PetRig.Face.CALM)
	_squash(1.0 + 0.6 * flat - 0.4 * up, 1.0 - 0.86 * flat + 0.42 * up + 0.02 * sin(_clock * 18.0))
	if up >= 1.0:
		_dazed = loser.head_place() + Vector2(0, -50.0)


## Goes off every day at the same time.
func old_faithful(ground: Vector2) -> void:
	const FLUSH := 1.12
	const UP := 1.5
	const DIES := 2.2
	const FALLS := 2.42
	const IN := 2.62
	const SIZE := 1.1
	var rim := ground.y - 92.0
	var shaking := _at(FLUSH + 0.1, UP - FLUSH - 0.1) * float(_time < UP)
	var jitter := Vector2(sin(_clock * 60.0) * 7.0 * shaking, 0)
	var high := 0.0
	if _time > UP:
		high = (150.0 + 24.0 * sin((_time - UP) * 8.0)) * ease(_at(UP, 0.18), 0.4) * (1.0 - pow(_at(DIES, 0.16), 2.0))
	_go(ground - Vector2(way * 176.0, 0), 0.4, 0.4)
	_put("toilet_bowl", ground + jitter + Vector2(0, -96.0 - _drop(0.92, 0.36)), SIZE, _wobble(IN, 0.06), true)
	if _is_between(0.8, FLUSH + 0.3):
		# Pulls the handle, and takes a step back.
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
		winner.grip = ground + Vector2(-way * 74.0, -178.0 + 26.0 * _at(FLUSH - 0.08, 0.08))
	_go(ground - Vector2(way * 262.0, 0), FLUSH + 0.3, 0.2)
	if _time > FLUSH + 0.3:
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
	if _time > _cheers_at + 0.5:
		_winner_does(Fighter.State.WON)
	if _time < 0.92:
		loser.position.y -= 84.0 * _at(0.6, 0.3)
		return
	_bump("sat", ground, 0.5, "block")
	if _time < UP:
		_cue(FLUSH, "glug", 0.7, 0.0)
		_cue(FLUSH + 0.18, "glug", 0.55, 2.0)
		_rival_does(Fighter.State.READY, PetRig.Face.CALM if _time < FLUSH + 0.05 else PetRig.Face.SCARED)
		loser.position = ground + jitter + Vector2(0, -88.0)
		_squash(0.86, 0.8)
		if randf() < _delta * 30.0 * shaking:
			_splash(ground + Vector2(0, -80.0), WATER, 1, 70.0)
		return
	_land(ground, "splash")
	_cue(UP, "hiss", 0.7, -2.0)
	var top := ground + Vector2(sin(_clock * 6.0) * 10.0, -100.0 - high)
	if _time < IN:
		var hangs := Vector2(top.x, ground.y - 100.0 - 150.0 * ease(_at(UP, 0.18), 0.4) - 78.0)
		var down := _at(FALLS, IN - FALLS)
		# There is a moment when it knows.
		_rival_does(Fighter.State.STUNNED, PetRig.Face.HURT if _time < DIES else PetRig.Face.SCARED)
		var turns := minf(_time, DIES) - UP
		_hold_loser(hangs + Vector2(0, 122.0 * down * down), way * turns / (DIES - UP) * TAU * 1.5, 0.8)
		_cue(FALLS, "slide_down", 1.5, -8.0)
	else:
		# Head first. Only the feet are still about.
		_bump("stuck", ground, 0.6, "splash")
		if _once("in"):
			_splash(Vector2(ground.x, rim), WATER, 14, 60.0)
		_rival_does(Fighter.State.DIZZY, PetRig.Face.HURT)
		loser.rotation = PI + 0.05 * sin(_clock * 13.0) * maxf(_now_and_then(2.9, 0.9), sin(_at(4.2, 0.8) * PI))
		loser.scale *= 0.86
		loser.position = Vector2(ground.x, rim - 64.0 - 6.0 * absf(sin(_clock * 13.0)) * _now_and_then(2.9, 1.0))
		_bury_below(rim)
		for i in 4:
			if _when(3.3 + 0.32 * i, "bubble %d" % i):
				_add_effect("ring", Vector2(ground.x - 40.0 + 28.0 * i, rim), Color("eafff2"), 0.5, 0.35)
				_hear("glug", 1.3 + 0.15 * i, -10.0)
	if high < 8.0:
		return
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in 25:
		var t := i / 24.0
		var middle := (ground + Vector2(0, -98.0)).lerp(top + Vector2(0, 24.0), t)
		var half := lerpf(34.0, 50.0, t * t) + 5.0 * sin(t * 12.0 - _clock * 26.0) + 2.5 * sin(t * 29.0 - _clock * 41.0)
		left.append(middle - Vector2(half, 0))
		right.append(middle + Vector2(half, 0))
	right.reverse()
	var column := left + right
	_drawings.append(func() -> void:
		draw_colored_polygon(column, WATER)
		draw_polyline(left, Style.INK, 6.0, true)
		draw_polyline(right, Style.INK, 6.0, true)
		# Shoots up in streaks, and breaks into foam.
		for i in 6:
			var side := [-20.0, 8.0, 22.0, -6.0, 15.0, -26.0][i] as float
			var up := fmod(_clock * 2.6 + i * 0.37, 1.0)
			var from := (ground + Vector2(side, -112.0)).lerp(top + Vector2(side * 1.3, 20.0), up * 0.8)
			draw_line(from, from + Vector2(0, -26.0 - 22.0 * up).limit_length(maxf(6.0, from.y - top.y - 8.0)), Color(1, 1, 1, 0.65), 7.0, true)
		for grown: Array in [[6.0, Style.INK], [0.0, Color("eafff9")]]:
			for i in 7:
				var bob := 7.0 * sin(_clock * 17.0 + i * 2.1)
				draw_circle(top + Vector2((i - 3) * 19.0, 6.0 * absf(i - 3.0) + 18.0 + bob), 17.0 + 4.0 * sin(i * 2.4) + grown[0], grown[1], true, -1.0, true)
				draw_circle(ground + Vector2((i - 3) * 17.0, -100.0 + 0.4 * bob), 12.0 + 3.0 * sin(i * 1.9) + grown[0], grown[1], true, -1.0, true))
	if randf() < _delta * 18.0:
		# Only to the sides, or nobody would see that face.
		var side := 1.0 if randf() < 0.5 else -1.0
		_throw_effect("drop", top + Vector2(side * 56.0, 20.0), WATER, Vector2(side * randf_range(90.0, 220.0), randf_range(-160.0, -40.0)), randf_range(0.6, 1.0), 0.45)


# ---- Count Nibbles ----

## Use fresh.
func garlic_press(ground: Vector2) -> void:
	const SQUEEZES: Array[float] = [1.0, 1.42, 1.84]
	const HIGHS: Array[float] = [0.6, 0.38, 0.2]
	const OPEN := 2.36
	const SIZE := 1.1
	const SMALL := 0.75
	const LONG := 122.0
	var high := 1.0
	for i in SQUEEZES.size():
		if _time > SQUEEZES[i] - 0.08:
			high = lerpf(high, HIGHS[i], _at(SQUEEZES[i] - 0.08, 0.1))
	var tall := (_head_high + 52.0) * SMALL
	var floor_of_it := ground + Vector2(0, -36.0)
	# The rival lies in it, and the lid lies on the rival.
	var under := floor_of_it.y - tall * high + 42.0 * minf(1.0, 2.0 * (1.0 - high))
	var hinge := Vector2(ground.x + way * LONG, under - 62.0)
	var swung := (1.0 - pow(_at(3.5, 0.16), 2.0)) * 1.15 * maxf(1.0 - _at(0.62, 0.3) * _at(0.62, 0.3), ease(_at(OPEN, 0.3), 0.4))
	var lift := way * swung
	var lid := hinge + Vector2(-way * LONG, 0).rotated(lift)
	_put("press_bottom", ground + Vector2(0, -26.0 - _drop(0.6, 0.3)), SIZE, 0.0, true).scale.x *= way
	if _time > 0.6:
		_bump("press", ground, 0.2, "clang")
		_line(PackedVector2Array([ground + Vector2(way * LONG, -20.0), hinge]), Color("c4cee2"), 13.0)
		_put("press_top", lid, SIZE, lift).scale.x *= -way
		_dot(hinge, 11.0, Color("8f9bb5"))
	var shuts := pow(_at(3.5, 0.16), 2.0)
	if _time > 3.66:
		_bump("by itself", ground, 0.6, "clang")
	loser.scale *= SMALL
	loser.position = ground.lerp(floor_of_it + Vector2(0, 6.0), _at(0.36, 0.25)) - Vector2(0, 60.0 * sin(_at(0.36, 0.25) * PI))
	# He hangs on the handle with all he has, which isn't much.
	var knob := hinge + Vector2(-way * (LONG + 114.0), -36.0).rotated(lift)
	if _time < 0.62:
		_leap(Vector2(knob.x - way * 74.0, minf(ground.y, knob.y + 112.0)), 0.22, 0.4, 90.0)
	elif _time < OPEN:
		var dip := 0.0
		for due in SQUEEZES:
			dip = maxf(dip, _at(due - 0.2, 0.14) * (1.0 - _at(due + 0.05, 0.15)))
		winner.position = Vector2(knob.x - way * 74.0, minf(ground.y, knob.y + 112.0 - 14.0 * dip))
		winner.grip = knob
		_winner_does(Fighter.State.READY, PetRig.Face.ROAR if dip > 0.2 else PetRig.Face.SHUT)
		winner.rotation = way * 0.16 * dip
	else:
		winner.position = Vector2(lerpf(ground.x - way * 200.0, ground.x - way * 245.0, _at(OPEN, 0.3)), ground.y)
		if _time < 4.2:
			# Garlic. Of all things.
			_winner_does(Fighter.State.GUARD, PetRig.Face.HURT if shuts < 1.0 else PetRig.Face.SCARED)
			winner.grip = winner.mouth_place() + Vector2(way * 6.0, -10.0)
			_cue(OPEN + 0.3, "hiss", 1.6, -10.0)
		_cheers_at = 4.2
	if _time < HIT:
		return
	_land(ground, "crunch", 0.8)
	for i in range(1, SQUEEZES.size()):
		if _time > SQUEEZES[i]:
			_bump("squeeze %d" % i, ground, 0.5, "crunch")
	_rival_does(Fighter.State.STUNNED if _time < OPEN else Fighter.State.DIZZY, PetRig.Face.HURT if _time < 1.3 or _time > 1.8 else PetRig.Face.SCARED)
	var spring := 0.4 * ease(_at(OPEN + 0.1, 0.4), 0.4)
	_squash(1.0 + 0.6 * (1.0 - high) - 0.4 * spring, high + spring + 0.04 * sin(_clock * 16.0) * _at(OPEN, 0.3))
	# What comes out of the holes smells terrible.
	for i in 5:
		var long := 40.0 * _at(HIT + 0.05, 0.9) + 3.0 * sin(_clock * 9.0 + i)
		var from := ground + Vector2((i - 2) * 27.0, -8.0)
		_line(PackedVector2Array([from, from + Vector2(5.0 * sin(i * 2.0), long * 0.6), from + Vector2(-4.0 * sin(i * 2.0), long)]), Color("f4ecd0"), 7.0)
	if randf() < _delta * 12.0:
		_add_effect("puff", ground + Vector2(randf_range(-110.0, 110.0), randf_range(-120.0, 0.0)), SLIME, 1.2, 0.7)


## One size fits nobody.
func does_not_fit(ground: Vector2) -> void:
	const SLAMS: Array[float] = [1.0, 1.42]
	const JUMP := 1.8
	const SIT := 2.12
	const KNOCK := 2.7
	const REPLY := 3.15
	var open := 1.0 - _fall * _fall
	for slam in SLAMS:
		if _time > slam and slam + 0.42 > _time:
			open = 0.16 + 0.55 * sin((_time - slam) / 0.42 * PI)
	if _time > JUMP:
		open = 0.2 - 0.2 * _at(SIT, 0.06)
	# Knock, knock.
	var from_inside := 0.0
	for i in 3:
		from_inside += sin(_at(KNOCK + i * 0.13, 0.12) * PI)
		_cue(KNOCK + i * 0.13, "block", 0.9, -2.0)
		_cue(REPLY + i * 0.13, "block", 1.4, -2.0)
	open += 0.09 * from_inside
	var bed := ground + Vector2(0, -44.0)
	if _fall <= 0.0:
		return
	_put("coffin_bed", bed, 1.12).modulate.a = _at(STRIKE, 0.08)
	var lid := _put("coffin_lid", bed + Vector2(-way * 20.0 * open, -46.0 - 150.0 * open - 420.0 * (1.0 - _fall)), 1.12, -way * open * 0.5)
	lid.z_index = 1
	_rival_does(Fighter.State.KNOCKED_OUT, PetRig.Face.SCARED)
	loser.position = ground + Vector2(way * 20.0, -58.0)
	_squash(0.9, 0.86)
	if _time > SIT:
		# It really doesn't fit. The head stays outside.
		var side := _roomy_side(ground, 270.0)
		_rival_does(Fighter.State.STUNNED, PetRig.Face.HURT if _time < 2.6 or _time > REPLY else PetRig.Face.CALM)
		loser.scale = Vector2(signf(loser.scale.x), 1.0) * _tall
		_squash(0.8, 0.94 + 0.05 * sin(_clock * 7.0))
		loser.rotation = side * (PI / 2.0 + 0.09 * sin(_clock * 13.0))
		loser.position = ground + Vector2(side * 52.0, -66.0)
		if _time < KNOCK:
			_dazed = loser.head_place() + Vector2(0, -62.0)
	if _time < HIT:
		return
	for i in SLAMS.size():
		if _time > SLAMS[i]:
			_bump("slam %d" % i, ground, 0.5, "block")
	if _time < JUMP:
		return
	# Then the Count sits on it, the way one does with a suitcase.
	var t := _at(JUMP, SIT - JUMP)
	var top := bed + Vector2(-way * 10.0, -62.0 - 60.0 * open)
	winner.position = _arc(_home, top, t, 190.0)
	winner.z_index = 2
	if t < 1.0:
		acting.act_out(Fighter.State.HOP)
		return
	_land(ground)
	_cheers_at = 3.75
	if _time < _cheers_at:
		_winner_does(Fighter.State.READY, PetRig.Face.CALM if _time < KNOCK + 0.1 or _time > 2.95 else PetRig.Face.SCARED)
	if _is_between(REPLY - 0.1, REPLY + 0.45):
		winner.grip = top + Vector2(way * 50.0, -26.0 * absf(cos((_time - REPLY) / 0.13 * PI)))


## They sleep all day. You get used to the smell.
func hang_out(ground: Vector2) -> void:
	const DOGS: Array[String] = ["pug", "beagle", "chihuahua"]
	const FLAPS := 3
	const BEAT := 0.27
	const TOP := HIT + BEAT * 3
	const JOINS := 2.05
	var perch := ground + Vector2(-way * 44.0, -268.0)
	# Three beats of their wings, and a bit lower after each.
	var beat := _since / BEAT
	var t := minf(1.0, (floorf(beat) + ease(fmod(beat, 1.0), 0.35)) / FLAPS) if _time > HIT else 0.0
	var sway := sin(_clock * 2.0) * 0.08 * _at(TOP, 0.4)
	var branch := _put("branch", perch + Vector2(0, -300.0 * (1.0 - ease(_at(0.5, 0.35), 0.4))), 1.5, 0.0, true)
	branch.scale.x *= way * 1.28
	if _time < 0.5:
		return
	var hung := ground + Vector2(way * 56.0, -MIDDLE)
	var body := (ground + Vector2(0, -MIDDLE)).lerp(Vector2(hung.x, perch.y + 112.0), t)
	for i in 3:
		var side := i - 1.0
		var is_flying := _time < TOP + 0.15
		var grip := body + Vector2(side * 96.0, -96.0 - 20.0 * float(i == 1))
		var from := _home + Vector2(-way * 380.0, -340.0 + 70.0 * i)
		var at := from.lerp(grip, ease(minf(1.0, _at(0.5, 0.5) * 1.2), 0.6)) if _time < HIT else grip
		# Then each has its own place.
		var roost := perch + Vector2(way * [-226.0, 160.0, 226.0][i], 58.0)
		at = at.lerp(roost, smoothstep(TOP + 0.1, TOP + 0.5, _time)) + Vector2(0, sin(_since / BEAT * TAU + PI / 2.0) * 9.0 * float(is_flying))
		var bat := _put("nibbles/%s_bat" % DOGS[i], at, 1.35 if is_flying else 1.1, PI * _at(TOP + 0.35, 0.2) + (sway if not is_flying else 0.0))
		bat.hframes = 2
		bat.frame = int(_time / BEAT * 2.0) % 2 if _time < TOP + 0.5 else 1
	for i in FLAPS:
		_cue(HIT + i * BEAT, "whoosh", 1.3 + 0.1 * i, -4.0)
	if _time < HIT:
		return
	_land(ground, "", 0.3)
	var turned := ease(_at(TOP - 0.3, 0.32), 0.6)
	_hold_loser(body, PI * turned + sway, 0.9)
	_cue(TOP, "block", 0.7, -6.0)
	# All of them, one after another.
	_rival_does(Fighter.State.STUNNED if _time < TOP + 0.4 else Fighter.State.GUARD,
		PetRig.Face.SCARED if _time < 3.0 or _is_between(3.5, 3.95) or _now_and_then(4.6, 0.5) > 0.0 else PetRig.Face.SHUT)
	if _time < JOINS:
		if _time > 1.2:
			_winner_does(Fighter.State.READY, PetRig.Face.CALM)
		return
	var joined := _at(JOINS, 0.36)
	var place := perch + Vector2(-way * 112.0, 6.0)
	winner.position = _arc(_home, place, joined, 60.0)
	winner.rotation = PI * ease(joined, 1.6) + sway * joined
	_winner_does(Fighter.State.GUARD if joined >= 1.0 else Fighter.State.HOP, PetRig.Face.CALM if _time < 2.75 else PetRig.Face.SHUT)
	_cue(JOINS + 0.36, "block", 0.9, -6.0)
	if _time > 2.8 and _once("z%d" % int(_time * 1.5)):
		_say("z", place + Vector2(-way * 60.0, 90.0), Color("cfe0ff"), 0.9)


# ---- Patches ----

## A very good likeness.
func mini_you(ground: Vector2) -> void:
	const SHAKE := 1.5
	const SPIN := 1.92
	const SLAM := 2.3
	const LIFTS := 2.72
	var small := _doll()
	_go(ground - Vector2(way * 262.0, 0), 0.05, 0.3)
	var hand := winner.position + Vector2(way * 84.0, -118.0)
	small.visible = _time > 0.3
	var turn := 0.0
	var move_by := Vector2.ZERO
	var size := Vector2.ONE
	var dangled := 0.0
	if _is_between(HIT + 0.1, SHAKE):
		move_by.x = sin(_since * 34.0)
		turn = sin(_since * 34.0) * 0.35
	elif _is_between(SHAKE, SPIN):
		var t := _at(SHAKE, SPIN - SHAKE)
		move_by.y = -1.3 * sin(t * PI)
		turn = ease(t, -2.0) * TAU * 2.0 * way
	elif _is_between(SPIN, SLAM):
		# As long as it will go.
		var t := _at(SPIN, 0.26)
		size = Vector2(1.0 - 0.35 * t, 1.0 + 0.6 * t)
		move_by.y = -1.2 * _at(SLAM - 0.12, 0.05)
	elif _time >= SLAM:
		# Down on the ground once, and then up by one foot.
		var down := _at(SLAM, 0.09)
		dangled = ease(_at(LIFTS, 0.35), 0.4)
		move_by.y = -1.2 * (1.0 - down)
		size = Vector2.ONE.lerp(Vector2(1.5, 0.3 + 0.03 * sin(_clock * 15.0)), down * (1.0 - dangled))
		turn = way * dangled * (PI + 0.3 * sin(_since * 4.0))
	var low := _at(SLAM, 0.09) * (1.0 - dangled)
	small.position = hand.lerp(winner.position + Vector2(way * 92.0, 0), low) + move_by * 30.0 + Vector2(0, 54.0 * (1.0 - _at(SLAM, 0.09)) - 58.0 * dangled)
	small.rotation = turn
	small.scale = Vector2(-way, 1.0) * _tall * 0.56 * size * ease(_at(0.3, 0.2), 0.4)
	small.z_index = 1
	_doll_rig.face = loser.face if _time < HIT else PetRig.Face.HURT if low > 0.5 else PetRig.Face.SCARED
	if _time < 3.4:
		_winner_does(Fighter.State.READY, PetRig.Face.CALM if _time < SLAM - 0.1 or _time > SLAM + 0.3 else PetRig.Face.ROAR)
		if _time > 0.3:
			winner.grip = small.position + Vector2(-way * 20.0, -50.0 * (1.0 - low) * size.y).rotated(turn if _time < SHAKE else 0.0)
	else:
		winner.grip = small.position
		_winner_does(Fighter.State.READY, PetRig.Face.SHUT if _now_and_then(3.5, 0.8) > 0.0 else PetRig.Face.CALM)
	if _is_between(0.6, 1.14):
		# It only hurts a little.
		var stick := _put("needle", small.position + Vector2(way * lerpf(130.0, 66.0, _at(0.7, 0.3)), -lerpf(130.0, 92.0, _at(0.7, 0.3))), 0.56)
		stick.scale.x *= way
		stick.z_index = 1
	if _time < HIT:
		return
	_bump("poke", ground + Vector2(0, -90.0), 0.3, "squeak")
	for i in 4:
		_cue(1.14 + i * 0.1, "whoosh", 1.3 + 0.15 * (i % 2), -12.0)
	_cue(SHAKE + 0.05, "slide_up", 1.4, -8.0)
	_cue(SPIN, "scrape", 0.7, -6.0)
	_cue(LIFTS, "slide_up", 1.0, -10.0)
	_rival_does(Fighter.State.STUNNED if low < 0.5 else Fighter.State.DIZZY, PetRig.Face.SCARED if _is_between(1.14, SLAM) or dangled > 0.2 else PetRig.Face.HURT)
	if _time < 1.12:
		loser.position.y -= 40.0 * sin(_at(HIT, 0.12) * PI)
	loser.scale *= size
	if _is_between(SHAKE, SPIN):
		_hold_loser(ground + Vector2(0, -MIDDLE) + move_by * 130.0, turn)
	elif dangled > 0.0:
		_hold_loser(ground + Vector2(0, -MIDDLE - 70.0 * dangled), turn)
	else:
		loser.position += move_by * Vector2(90.0, 130.0)
		loser.rotation = turn
	if _time > SLAM + 0.09:
		_land(ground)
	# A thread that nobody else can see.
	if _time < SLAM and int(_clock * 12.0) % 2 == 0:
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
	_doll_rig.show_fighter(pose, 0.0, 0.0, _delta)
	return _things["doll"]


## She only wanted to help with that.
func loose_thread(ground: Vector2) -> void:
	const GONE := 2.35
	const EYES := 2.65
	var thread := suffering.pet.color.lightened(0.15)
	_go(ground - Vector2(way * 255.0, 0), 0.05, 0.3)
	var t := _at(HIT, GONE - HIT)
	var reels := float(_time < GONE) * smoothstep(HIT, HIT + 0.2, _time)
	var hand := winner.position + Vector2(way * (54.0 + 26.0 * sin(_since * 22.0) * reels), -118.0 + 16.0 * cos(_since * 22.0) * reels)
	if _time < GONE + 0.2:
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
		if _time > 0.45:
			winner.grip = hand
			hand = winner.paw_place()
	elif _time < 3.1:
		# Oh.
		_winner_does(Fighter.State.READY, PetRig.Face.SCARED if _time < EYES + 0.3 else PetRig.Face.CALM)
	_cheers_at = 3.1
	if _time < HIT:
		if _time > STRIKE:
			_line(PackedVector2Array([hand, hand.lerp(ground + Vector2(-way * 40.0, -30.0), ease(_fall, 0.5))]), thread, 4.0)
		return
	_bump("hooked", ground + Vector2(0, -40.0), 0.2, "squeak")
	for i in 9:
		_cue(1.06 + i * 0.145, "zip", 0.7 + 0.13 * i, -9.0 + 0.6 * i)
	# Goes from the feet up, turning as it runs out.
	var turn := _since * 17.0
	var heap := ease(t, 0.7)
	_put("thread_heap", ground + Vector2(0, 10.0 - 92.0 * heap), 0.3 + 0.62 * heap).modulate = thread
	var top := ground + Vector2(0, -80.0 * heap)
	var left := 1.0 - t
	if left > 0.0:
		_rival_does(Fighter.State.STUNNED, PetRig.Face.SCARED)
		loser.position = top
		_squash((0.62 + 0.38 * absf(cos(turn))) * (1.0 if t < 0.8 else left * 5.0), maxf(0.02, left))
		var hip := top + Vector2(cos(turn) * 44.0, -6.0)
		_line(PackedVector2Array([hand, hand.lerp(hip, 0.5) + Vector2(0, 10.0 * sin(_clock * 40.0)), hip]), thread, 4.0)
		return
	loser.modulate.a = 0.0
	_land(ground, "pop", 0.5)
	# It's still in there.
	if _time > EYES and fmod(_time - EYES, 1.0) < 0.88:
		_cue(EYES, "squeak", 1.2, -6.0)
		for side: float in [-1.0, 1.0]:
			var at := ground + Vector2(side * 26.0, -92.0)
			_dot(at, 14.0, Color.WHITE)
			_dot(at + Vector2(-way * 4.0, 2.0), 3.0, Style.INK)


## The instructions were for a lamp.
func wrong_way_up(ground: Vector2) -> void:
	const DONE := 1.55
	const MIRROR := 2.2
	const SEES := 2.6
	const FLIPS := 3.5
	_go(ground - Vector2(way * 120.0, 0), 0.4, 0.45)
	if _time < DONE:
		if _time > 0.5:
			winner.grip = winner.position + Vector2(way * (64.0 + 20.0 * sin(_clock * 26.0)), -110.0 + 40.0 * cos(_clock * 26.0) * _at(HIT, 0.1))
			_put("needle", winner.paw_place() + Vector2(way * 34.0, -14.0), 0.6, 0.0).scale.x *= way
			_winner_does(Fighter.State.READY, PetRig.Face.CALM if _time < HIT else PetRig.Face.ROAR)
		if _time < HIT:
			return
		_land(ground, "zip", 0.5)
		loser.position.x += sin(_since * 30.0) * 22.0
		loser.rotation = sin(_since * 26.0) * 0.5
		_rival_does(Fighter.State.STUNNED, PetRig.Face.SCARED)
		# Nobody needs to see this.
		for i in 3:
			_add_effect("puff", ground + Vector2(randf_range(-120.0, 120.0), randf_range(-200.0, 0.0)), [Color("fff6e3"), Color("e6dccb"), Color("f3ead8")].pick_random(), randf_range(2.4, 3.4), 0.26)
		for i in 3:
			_cue(1.16 + i * 0.18, ["zip", "scrape", "pop"][i], 1.2, -4.0)
	# What wasn't needed.
	for i in 3:
		var t := _at(1.16 + i * 0.18, 0.75)
		if t <= 0.0 or (t >= 1.0 and i < 2):
			continue
		var from := ground + Vector2(0, -130.0)
		var at := _arc(from, ground + Vector2(way * [-90.0, 175.0, 118.0][i], 0), t, [230.0, 190.0, 150.0][i])
		if i == 0:
			_put("patches/button", at, 0.3, t * 11.0)
		elif i == 1:
			_dot(at, 17.0, suffering.pet.color.lightened(0.2))
			_dot(at + Vector2(12.0, -10.0).rotated(t * 9.0), 7.0, suffering.pet.color.lightened(0.2))
		else:
			_put("patches/button", at + Vector2(0, -14.0), 0.24, t * 9.0, false, 1)
	if _time < DONE:
		return
	if _once("ta-da"):
		_hear("chime", 1.0)
		boom.emit(ground, 0.3, false)
		for i in 12:
			_add_effect("ray", ground + Vector2.from_angle(i * TAU / 12.0) * 120.0 + Vector2(0, -100.0), Style.SUN, 1.1, 0.5)
	_go(ground - Vector2(way * 245.0, 0), DONE + 0.1, 0.3)
	_cheers_at = 3.3
	if _time > DONE + 0.4 and _time < _cheers_at:
		_winner_does(Fighter.State.READY, PetRig.Face.CALM if _time < SEES + 0.2 else PetRig.Face.SCARED)
	# Everything is back on. The head is on upside down.
	var still := 1.0 - _at(MIRROR - 0.2, 0.2)
	var step := sin(_since * 9.0) * still
	_rival_does(Fighter.State.READY, PetRig.Face.CALM if _time < SEES else PetRig.Face.SCARED if _time < FLIPS + 0.3 else PetRig.Face.SHUT if _is_between(FLIPS + 0.45, FLIPS + 1.2) else PetRig.Face.CALM)
	loser.rotation = 0.07 * step
	loser.position = ground + Vector2(step * 14.0, -6.0 * absf(step))
	if _time > SEES:
		_cue(SEES, "screech", 1.5, -8.0)
		loser.position.y -= 34.0 * sin(_at(SEES, 0.24) * PI)
	if _time > MIRROR - 0.2:
		loser.grip = loser.position + Vector2(-way * 92.0, -96.0)
		var glass := _put("mirror", loser.position + Vector2(-way * 112.0, -142.0), 0.86 * ease(_at(MIRROR - 0.2, 0.15), 0.4), -way * 0.12 + way * PI * smoothstep(FLIPS, FLIPS + 0.3, _time))
		# Turns the mirror over. There. Much better.
		_cue(FLIPS, "whoosh", 1.5, -10.0)
		_cue(FLIPS + 0.35, "chime", 1.4, -8.0)
		glass.modulate = Color.WHITE
	var head := loser.get_node_or_null("Parts/Head") as Node2D
	if head is Sprite2D and _time > MIRROR:
		var glass: Sprite2D = _things["mirror 0"]
		var seen := (head as Sprite2D).texture
		var wide := 74.0 / maxf(seen.get_width(), seen.get_height())
		_drawings.append(func() -> void:
			draw_set_transform_matrix(glass.transform * Transform2D(PI, Vector2(way * wide, wide), 0.0, Vector2(3.0, -33.0)))
			draw_texture(seen, -seen.get_size() / 2.0, Color(0.86, 0.94, 1.0))
			draw_set_transform(Vector2.ZERO))
	if head:
		head.transform = Transform2D(PI + 0.12 * sin(_since * 4.5) * still, head.scale, 0.0, head.position + Vector2(0, -122.0))
	var neck := loser.position + Vector2(0, -72.0)
	_drawings.append(func() -> void:
		for i in 3:
			var at := neck + Vector2((i - 1) * 20.0, 3.0 * float(i == 1))
			draw_line(at + Vector2(-2.0, -7.0), at + Vector2(2.0, 7.0), Style.INK, 4.0, true)
		draw_polyline(PackedVector2Array([neck - Vector2(30.0, 2.0), neck + Vector2(0, 3.0), neck + Vector2(30.0, -2.0)]), Style.INK, 3.0, true))
