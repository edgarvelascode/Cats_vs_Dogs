class_name WildShow
extends FinisherShow
## The finishers of Axel, Boulder, Cinder, Echo, Iggy, Midas, Tiny, Twinkle and
## Velvet.

const WATER := Color("58b8f0")
const SILK := Color("f2f0fa")


# ---- Axel ----

## Blown by hand. Well, by mouth.
func bubble_trouble(ground: Vector2) -> void:
	const SIZE := 1.72
	const POPS := 2.1
	var radius := _bottom("axel/bubble")
	_go(ground - Vector2(way * 235.0, 0), 0.1, 0.25)
	var up := 150.0 * smoothstep(1.1, 1.75, _time)
	# One, two, three breaths.
	var size := 0.12 + 0.24 * ease(_at(0.38, 0.12), 0.4) + 0.3 * ease(_at(0.56, 0.12), 0.4) + 0.36 * ease(_at(0.74, 0.12), 0.4)
	for i in 3:
		_cue(0.38 + i * 0.18, "squeak", 0.7 + 0.15 * i, -12.0)
	if _time < 1.0:
		_winner_does(Fighter.State.READY, PetRig.Face.ROAR)
		winner.rotation = -way * 0.1 * absf(sin(_time * 17.0))
	elif _time < POPS + 0.6:
		_winner_does(Fighter.State.READY)
	var middle := ground + Vector2(0, -104.0 - up)
	if _time < POPS and _time > 0.36:
		var off := smoothstep(0.88, HIT, _time)
		var at := (winner.mouth_place() + Vector2(way * (radius * size + 6.0), 0)).lerp(middle, off)
		size = lerpf(size, SIZE * (1.0 + _wobble(HIT, 0.1)), off)
		var bubble := _put("axel/bubble", at + Vector2(5.0 * sin(_clock * 3.0), 0) * off, size)
		bubble.modulate.a = 0.45
		var wide := radius * size
		_drawings.append(func() -> void: draw_arc(bubble.position, wide - 3.0, 0.0, TAU, 40, Color("cdf6ff"), 5.0, true))
	if _time < HIT:
		return
	_land(ground, "boing", 0.2)
	if _time < POPS:
		# Oh. This is nice. Oh.
		_rival_does(Fighter.State.READY, PetRig.Face.SCARED if _time < 1.4 or _time > 1.95 else PetRig.Face.CALM)
		_hold_loser(middle + Vector2(5.0 * sin(_clock * 3.0), 0), 0.12 * sin(_clock * 2.4), 0.88)
		return
	if _once("pop"):
		_hear("pop", 0.8, 0.0)
		_splash(middle, Color("cdf6ff"), 18, 90.0)
	_plunge(ground, _time - POPS, up)
	if _time > 3.2:
		# Hic.
		loser.face = PetRig.Face.CALM
		var rises := _at(3.24, 0.62)
		_cue(3.24, "squeak", 1.6, -8.0)
		_cue(3.86, "pop", 1.6, -8.0)
		_squash(1.0, 1.0 + _wobble(3.24, 0.3))
		if _time > 3.86:
			# That woke it up.
			loser.face = PetRig.Face.SCARED if _time < 4.4 else PetRig.Face.CALM
			_squash(lerpf(1.0, 0.7, _at(3.86, 0.12)), lerpf(1.0, 2.0, _at(3.86, 0.12)) + _wobble(3.98, 0.2))
		if rises < 1.0:
			_put("axel/bubble", ground + Vector2(12.0 * sin(rises * 7.0), -58.0 - 130.0 * rises), 0.34 * minf(1.0, rises * 6.0)).modulate.a = 0.85


## The plug is out.
func down_the_drain(ground: Vector2) -> void:
	const SPITS := 2.06
	var size := 1.5 * ease(_at(0.62, 0.3), 0.4) * (1.0 - _at(2.7, 0.3))
	if size > 0.01:
		var hole := _put("drain", ground + Vector2(0, 4), size, 0.0, true)
		hole.scale.x *= 1.0 + 0.03 * sin(_clock * 16.0)
	# There's a chain, and Axel has it.
	if _time < 1.5:
		_winner_does(Fighter.State.READY)
		var pull := ease(_at(0.58, 0.12), 0.5)
		winner.grip = winner.position + Vector2(way * (76.0 - 66.0 * pull), -96.0 - 26.0 * pull)
		if _is_between(0.3, 1.3):
			var end := (ground + Vector2(-way * 60.0, -4.0)).lerp(winner.paw_place() + Vector2(way * 60.0, 44.0), pull)
			_string(winner.paw_place(), end, Color("c4cee2"), 5.0, 10.0)
			_dot(end, 15.0, Color("4b4458"))
		_cue(0.58, "pop", 0.7)
	if _time < HIT:
		loser.position.x += way * 8.0 * sin(_clock * 13.0) * _at(0.7, 0.2)
		return
	_land(ground, "glug", 0.3)
	_cue(1.35, "glug", 0.8, -6.0)
	var gone := _at(HIT, 0.82)
	var turn := gone * gone * 24.0 + _since * 4.0
	if _time < SPITS:
		_rival_does(Fighter.State.STUNNED, PetRig.Face.SCARED)
		_squash(cos(turn) * (1.0 - gone), 1.0 - gone)
		loser.position = ground + Vector2(cos(turn * 0.6) * 90.0, sin(turn * 0.6) * 24.0) * (1.0 - gone) * minf(1.0, _since * 4.0)
		if gone < 1.0 and randf() < _delta * 18.0:
			_add_effect("drop", ground + Vector2(randf_range(-130.0, 130.0), randf_range(-60.0, 0.0)), WATER, 0.8, 0.4)
		if gone >= 1.0:
			loser.modulate.a = 0.0
			_cue(1.84, "glug", 1.3, -2.0)
		return
	# Even the drain gives it back.
	var t := _at(SPITS, 0.34)
	var land := ground + Vector2(way * _room(120.0), 0)
	loser.modulate = Color(0.72, 0.9, 1.15)
	_bump("burp", ground, 0.5, "")
	_cue(SPITS, "horn", 0.5, -12.0)
	if t < 1.0:
		_rival_does(Fighter.State.STUNNED, PetRig.Face.SCARED)
		_hold_loser(_arc(ground + Vector2(0, -20.0), land + Vector2(0, -MIDDLE), t, 230.0), way * t * TAU, minf(1.0, t * 3.0 + 0.2))
		_splash(loser.position, WATER, 1, 30.0)
		return
	_bump("plop", land, 0.6, "splash")
	_rival_does(Fighter.State.DIZZY, PetRig.Face.HURT if _time < 3.4 else PetRig.Face.CALM)
	loser.position = land
	_squash(1.12, 0.8 + 0.02 * sin(_clock * 20.0))
	_dazed = loser.head_place() + Vector2(0, -70.0)
	if randf() < _delta * 9.0:
		_add_effect("drop", land + Vector2(randf_range(-60.0, 60.0), -110.0), WATER, 0.9, 0.45)
	_cheers_at = 100.0
	if _time < 3.4:
		_winner_does(Fighter.State.WON)
	else:
		# And there was some left.
		loser.face = PetRig.Face.ROAR if _time < 3.8 else PetRig.Face.CALM
		_cue(3.4, "hiss", 0.8, -4.0)
		if _time < 3.75:
			_throw_effect("drop", loser.mouth_place(), WATER, (winner.head_place() - loser.mouth_place()) * 2.6 + Vector2(randf_range(-40.0, 40.0), -110.0), 1.3, 0.38)
		_winner_does(Fighter.State.READY if _time < 4.4 else Fighter.State.WON, PetRig.Face.CALM if _time < 3.62 else PetRig.Face.HURT if _time < 4.4 else PetRig.Face.OWN)
		if _time > 3.75:
			_bump("wet face", winner.head_place(), 0.2, "splash")



## It only looks harmless.
func rubber_ducky(ground: Vector2) -> void:
	const HOPS: Array[float] = [1.0, 1.42, 1.78]
	const HIGHS: Array[float] = [170.0, 90.0, 0.0]
	const SIZE := 1.36
	const CLIMBS := 2.12
	var high := _drop(HOPS[0], 0.36)
	var flat := 0.0
	for i in HOPS.size():
		if _time >= HOPS[i]:
			var next := HOPS[i + 1] if i < HOPS.size() - 1 else HOPS[i] + 1.0
			var t := _at(HOPS[i] + 0.08, next - HOPS[i] - 0.08)
			high = HIGHS[i] * sin(t * PI)
			flat = 1.0 - clampf((_time - HOPS[i]) / 0.18, 0.0, 1.0)
			if i > 0:
				_bump("hop %d" % i, ground, 0.6)
			_cue(HOPS[i], "squeak", 0.62 + 0.08 * i, -2.0)
	var squeezed := maxf(0.0, _wobble(2.5, 1.0, 26.0, 5.0)) + _now_and_then(3.6, 0.3)
	flat = maxf(flat, squeezed * 0.8)
	var duck := Vector2(ground.x, ground.y - 4.0 - high)
	if _time > 0.6:
		var shown := _stand("duck", duck, SIZE)
		shown.scale *= Vector2(way * (1.0 + 0.16 * flat), 1.0 - 0.2 * flat)
		shown.position.y += _bottom("duck") * SIZE * 0.2 * flat
	if _time < HIT:
		return
	_land(ground, "", 0.9)
	# A head on one side, and two feet on the other.
	var side := -way
	_rival_does(Fighter.State.STUNNED if flat > 0.0 else Fighter.State.READY, PetRig.Face.HURT if flat > 0.0 or _time < 1.8 else PetRig.Face.CALM)
	loser.rotation = side * PI / 2.0
	loser.scale *= Vector2(1.0, 1.12)
	loser.position = Vector2(ground.x + side * 66.0, ground.y - 46.0 - minf(high, 30.0) * 0.4)
	loser.scale.x *= 1.0 - 0.2 * flat
	# Up there, for the view.
	_leap(duck - Vector2(way * 56.0, _height("duck") * SIZE * 0.5), CLIMBS, 0.32, 80.0)
	if _time > CLIMBS + 0.32:
		winner.position.y += 34.0 * flat
		_winner_does(Fighter.State.READY if _time < 2.75 else Fighter.State.WON)
		winner.z_index = 1
		_cue(2.5, "squeak", 0.5, 0.0)
		_cue(2.68, "squeak", 1.7, -8.0)
		_cue(3.7, "squeak", 0.8, -6.0)


# ---- Boulder ----

## Bring your own.
func rock_bottom(ground: Vector2) -> void:
	const SIZE := 1.24
	const STOPS := 2.1
	const ROCK := Color("a89a94")
	var radius := _height("boulder/rock") * SIZE / 2.0
	# Over it, back over it, and there it stays.
	var x := lerpf(-300.0, 0.0, ease(_at(0.5, 0.5), 1.6)) + 130.0 * sin(_at(HIT, 0.62) * PI) - 110.0 * sin(_at(1.62, STOPS - 1.62) * PI)
	x = minf(x, _room(130.0, 130.0)) if x > 0.0 else x
	_go(ground - Vector2(way * 215.0, 0), 0.05, 0.3)
	if _is_between(0.25, 0.72):
		_strike(MoveData.Motion.SHOVE, 0.55, 0.25)
	elif _is_between(1.4, STOPS + 0.1):
		acting.act_out(Fighter.State.READY)
	var on_top := clampf(1.0 - absf(x) / 150.0, 0.0, 1.0)
	if _time > 0.3:
		var rock := _put("boulder/rock", ground + Vector2(way * x, -radius + 8.0 - 24.0 * on_top * float(_time > 0.9)), SIZE, way * x / radius * float(_time < STOPS) + _wobble(STOPS, 0.07), _time < 0.6)
		rock.modulate.a = _at(0.3, 0.08)
		# It sleeps through all of it.
		var at := rock.position
		var turn := rock.rotation
		var pixel := rock.scale
		if _time > 0.38:
			_drawings.append(func() -> void:
				draw_set_transform(at, turn, pixel)
				# Over the small eyes that it has in a fight.
				draw_circle(Vector2(-47.0, 37.0), 20.0, ROCK)
				draw_circle(Vector2(33.0, 16.0), 28.0, ROCK)
				for eye: Vector2 in [Vector2(-42.0, 14.0), Vector2(36.0, 10.0)]:
					draw_arc(eye, 22.0, 0.25, PI - 0.25, 14, Style.INK, 8.0, true)
				draw_arc(Vector2(-3.0, 48.0), 9.0, 0.0, TAU, 18, Style.INK, 6.0, true)
				draw_set_transform(Vector2.ZERO))
		_cue(0.5, "scrape", 0.5, -4.0)
	if _time < HIT:
		return
	_land(ground, "thump", 0.9)
	_cue(1.3, "scrape", 0.45, -5.0)
	_cue(1.62, "scrape", 0.5, -5.0)
	if _time > STOPS:
		_bump("stops", ground, 0.6)
	_rival_does(Fighter.State.STUNNED, PetRig.Face.HURT if _time < 2.8 else PetRig.Face.CALM)
	# As flat as the ground, with its head sticking out.
	var under := smoothstep(STOPS - 0.1, STOPS, _time)
	loser.rotation = way * PI / 2.0 * under
	_squash(lerpf(1.7, 0.62, under), lerpf(0.16 + 0.05 * sin(_clock * 17.0) * (1.0 - on_top), 1.0, under))
	loser.position = ground + Vector2(way * 12.0, -34.0) * under
	_go(ground - Vector2(way * (radius + 42.0), 0), STOPS + 0.05, 0.25)
	if _time > STOPS + 0.3:
		# That was a lot of work.
		_winner_does(Fighter.State.READY, PetRig.Face.SHUT)
		winner.rotation = way * 0.14 + 0.02 * sin(_clock * 1.6)
		if _once("z%d" % int(_time * 1.4)):
			_say("z", winner.head_place() + Vector2(-way * 40.0, -60.0), Color("cfe0ff"), 1.0)


## Carried home, very slowly.
func slow_ride(ground: Vector2) -> void:
	const SIZE := 1.36
	var crept := lerpf(-250.0, 0.0, _at(0.05, 1.05)) + 26.0 * maxf(0.0, _time - 1.1)
	var pulse := sin(_time * 5.0)
	var snail := ground + Vector2(way * (crept + 6.0 * pulse), 8.0)
	var shown := _stand("snail", snail, SIZE, _time < 0.98)
	shown.scale *= Vector2(way * (1.0 + 0.03 * pulse), 1.0)
	shown.modulate.a = _at(0.05, 0.2)
	if _time > 0.5:
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
	if _time > 2.4:
		# Even Boulder gets there first.
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
		var ahead := minf(1.0, (_time - 2.4) / 2.1)
		winner.position = _home.lerp(ground + Vector2(way * (120.0 + _room(150.0)), 12.0), ahead)
		winner.z_index = 1
		acting.speed = way * 0.4 * float(ahead < 1.0)
	if _time > 1.9:
		var fly := _at(1.9, 1.7)
		var at := snail + Vector2(way * lerpf(-330.0, 420.0, fly), -258.0 + 26.0 * sin(_time * 9.0))
		if fly < 1.0:
			_put("fly", at, 0.4, 0.2 * sin(_time * 30.0)).scale.x *= -way
			_cue(2.1, "zip", 0.6, -18.0)
	var hop := _at(0.96, 0.34)
	if hop <= 0.0:
		loser.face = PetRig.Face.CALM if _time < 0.6 else PetRig.Face.SCARED
		return
	_land(ground, "", 0.1)
	loser.scale *= lerpf(1.0, 0.84, hop)
	var saddle := snail + Vector2(way * -24.0, -_height("snail") * SIZE + 18.0 - 4.0 * absf(pulse))
	loser.position = _arc(ground, saddle, hop, 60.0)
	_cue(1.28, "squeak", 0.6, -12.0)
	_rival_does(Fighter.State.READY, PetRig.Face.SCARED if _time < 1.4 else PetRig.Face.CALM)
	suffering.facing = way if _time > 1.35 else -way
	if _is_between(1.75, 2.25):
		# What time is it?
		loser.grip = loser.head_place() + Vector2(way * 26.0, 34.0)
		loser.rotation = way * 0.08
	elif _is_between(2.3, 2.95) or _now_and_then(4.2, 0.6) > 0.0:
		loser.face = PetRig.Face.SHUT
		_squash(1.03, 0.94)
		if _once("sigh"):
			_hear("hiss", 0.6, -12.0)
			_throw_effect("puff", loser.mouth_place(), Style.PAPER, Vector2(way * 70.0, -10.0), 1.2, 0.8)


## Tucked in, spun, off the fence and back.
func shell_shocked(ground: Vector2) -> void:
	const KICKED := 1.3
	const FENCE := 1.78
	const STOPS := 2.5
	const SIZE := 1.14
	var far := maxf(110.0, _room(330.0, 130.0))
	var out := _at(KICKED, FENCE - KICKED)
	var back := ease(_at(FENCE, STOPS - FENCE), 0.5)
	var at := ground + Vector2(way * far * (out * out - 0.86 * back), 8.0 - _drop(HIT, 0.36) - _settle(HIT, 16.0))
	_go(ground - Vector2(way * 150.0, 0), 1.0, 0.24)
	if _is_between(1.12, 1.7):
		_strike(MoveData.Motion.KICK, KICKED, 0.18)
	_go(_home, 1.6, 0.4)
	if _time > 0.6:
		var shell := _stand("shell", at, SIZE)
		var spin := _time - KICKED
		if spin > 0.0 and _time < STOPS:
			var turn := spin * 30.0 - 9.0 * spin * spin
			shell.scale.x *= (0.82 + 0.18 * absf(cos(turn))) * signf(cos(turn))
			shell.rotation = 0.06 * sin(turn * 0.5)
			for i in 3:
				var y := -36.0 - i * 52.0
				var long := 120.0 + 34.0 * sin(_clock * 30.0 + i * 2.0)
				var dir := -1.0 if _time < FENCE else 1.0
				_drawings.append(func() -> void:
					draw_line(at + Vector2(dir * way * 100.0, y), at + Vector2(dir * way * (100.0 + long), y), Color(1, 1, 1, 0.75), 7.0, true))
			if randf() < _delta * 24.0:
				_add_effect("dust", at + Vector2(randf_range(-100.0, 100.0), 0), Color("e8dcc8"), 0.7, 0.35)
			if _once("whirr %d" % int(spin * 7.0)):
				_hear("whoosh", 1.7 - spin * 0.5, -10.0)
	if _time < HIT:
		return
	_land(ground, "thump", 0.8)
	if _time > KICKED:
		_bump("kick", ground, 0.4, "smack")
	if _time > FENCE:
		_bump("fence", ground + Vector2(way * far, -60.0), 0.7, "block")
	if _time < STOPS + 0.06:
		loser.modulate.a = 0.0
		return
	# Out comes the head, and it hasn't stopped yet.
	_cue(STOPS + 0.06, "pop", 0.8, -6.0)
	var turn := maxf(0.0, 3.3 - _time) * 11.0
	_rival_does(Fighter.State.DIZZY, PetRig.Face.HURT)
	# At the front, where a tortoise has it.
	var pokes := ease(_at(STOPS + 0.06, 0.16), 0.4)
	var door := Vector2(at.x - way * 62.0, ground.y - 58.0)
	_drawings.append(func() -> void:
		draw_set_transform(door, 0.0, Vector2(0.86, 1.0))
		draw_circle(Vector2.ZERO, 62.0, Style.INK)
		draw_circle(Vector2.ZERO, 53.0, Color("5a2c3a"))
		draw_set_transform(Vector2.ZERO))
	loser.z_index = 1
	loser.scale *= 0.74 * lerpf(0.5, 1.0, pokes)
	loser.position = Vector2(at.x - way * lerpf(30.0, 60.0, pokes), ground.y - 76.0 + _head_high * 0.74 + 5.0 * sin(_time * 6.0))
	loser.scale.x *= cos(turn) if absf(cos(turn)) > 0.3 else 0.3
	loser.rotation = 0.1 * sin(_time * 6.0)
	_show_tail(loser, false)
	_bury_below(ground.y - 4.0)
	_dazed = loser.head_place() + Vector2(0, -72.0)


# ---- Cinder ----

## Mine. All mine. That one too.
func into_the_hoard(ground: Vector2) -> void:
	const SIZE := 1.0
	const SHUTS := 1.62
	var chest := ground + Vector2(way * _room(120.0, 150.0), 8.0 - _drop(0.72, 0.3) - _settle(0.72, 14.0))
	var rim := ground.y - 122.0 * SIZE
	_go(ground - Vector2(way * 122.0, 0), 0.4, 0.34)
	if _is_between(0.62, 1.5):
		_strike(MoveData.Motion.TAIL, HIT, 0.3, 0.3)
	if _time > 0.4:
		var box := _stand("cinder/chest", chest, SIZE)
		box.rotation = _wobble(1.26, 0.06)
		if _time > SHUTS:
			# The treasure is under somebody now.
			box.region_enabled = true
			box.region_rect = Rect2(0, 84, 240, 156)
			box.offset.y = 42.0
	if _time > 0.72:
		_bump("chest", chest, 0.5)
	if _time < HIT:
		return
	_land(ground, "smack", 0.7)
	var t := _at(HIT, 0.24)
	var opens := smoothstep(2.5, 2.64, _time)
	var shut := _at(SHUTS - 0.1, 0.1)
	if t < 1.0:
		_rival_does(Fighter.State.STUNNED, PetRig.Face.SCARED)
		loser.scale *= 1.0 - 0.14 * t
		loser.position = _arc(ground, Vector2(chest.x, rim + 60.0), t, 180.0)
		loser.rotation = way * t * TAU
		return
	_cue(1.24, "chime", 0.8)
	_cue(1.34, "chime", 1.1, -8.0)
	if _once("coins"):
		for i in 16:
			_throw_effect("dust", Vector2(chest.x, rim), Style.SUN, Vector2(randf_range(-260.0, 260.0), randf_range(-480.0, -160.0)), 0.5, 0.7)
	for i in 5:
		# They lie around it.
		_stand("coin", Vector2(chest.x + (i - 2) * 58.0, ground.y + 12.0 + 6.0 * (i % 2)), 0.17 * _at(1.24 + i * 0.05, 0.1), false, i)
	_sit_in(chest.x, rim, 1.7 * (1.0 - shut) + opens)
	_rival_does(Fighter.State.READY, PetRig.Face.SCARED if _time < 2.0 else PetRig.Face.CALM)
	var lift := 158.0 * opens
	if shut > 0.0:
		var lid := Vector2(chest.x, rim - 44.0 - lift - 70.0 * (1.0 - shut))
		_put("chest_lid", lid, SIZE, _wobble(SHUTS, 0.08) + way * 0.05 * opens)
		if shut >= 1.0:
			_bump("lid", lid, 0.6)
		# Curls up on top of it.
		var bed := Vector2(chest.x, lid.y - 56.0)
		_leap(bed, 1.72, 0.3, 120.0)
		if _time > 2.02:
			winner.z_index = 1
			_winner_does(Fighter.State.GUARD, PetRig.Face.SHUT if _time < 2.5 else PetRig.Face.CALM)
			winner.scale *= Vector2(1.08, 0.86 + 0.02 * sin(_clock * 2.2))
	if opens > 0.0:
		_lend(suffering, "crown")
		_cue(2.5, "squeak", 0.5, -8.0)
		_put("price_tag", loser.head_place() + Vector2(way * 62.0, 26.0), 0.36 * opens, 0.2 * sin(_clock * 2.0) + _wobble(2.6, 0.4))


## As ordered.
func well_done(ground: Vector2) -> void:
	const COUGH := 2.0
	const PEEL := 2.42
	_go(ground - Vector2(way * 225.0, 0), 0.05, 0.3)
	if _is_between(0.3, 1.36):
		_winner_does(Fighter.State.READY, PetRig.Face.CALM if _time < 0.56 else PetRig.Face.ROAR)
		winner.rotation = -way * 0.16 * (1.0 - _at(0.52, 0.1)) + way * 0.1 * _at(0.52, 0.1)
	elif _time < _cheers_at + 0.6:
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
	_cue(0.58, "hiss", 0.6, -2.0)
	_cue(0.98, "hiss", 0.55, -3.0)
	if _is_between(0.58, 1.32):
		var mouth := winner.mouth_place()
		for i in 3:
			_throw_effect("flame", mouth + Vector2(way * randf_range(10.0, 40.0), 0), [Color("ff6a2e"), Color("ffb13c"), Color("ff8a2e")].pick_random(),
				Vector2(way * randf_range(480.0, 760.0), randf_range(-150.0, 110.0)), randf_range(1.1, 2.3), 0.34)
	if _time < HIT:
		if _time > 0.76:
			loser.modulate = Color.WHITE.lerp(Color(1.25, 0.62, 0.4), _at(0.76, 0.2))
			_rival_does(Fighter.State.GUARD, PetRig.Face.SCARED)
		return
	_land(ground, "sizzle", 0.5)
	if _time < PEEL:
		_soot()
		if _is_between(COUGH, COUGH + 0.3):
			loser.rotation = -way * 0.12 * sin(_at(COUGH, 0.3) * PI)
			if _once("cough"):
				_hear("hiss", 1.4, -12.0)
				for i in 5:
					_throw_effect("puff", loser.mouth_place(), Color(0.4, 0.38, 0.42), Vector2(-way * randf_range(60.0, 180.0), randf_range(-60.0, 10.0)), randf_range(1.0, 1.7), 0.8)
		return
	# It all comes off in one piece.
	if _once("peel"):
		_hear("crack", 1.2, -2.0)
		for i in 22:
			_throw_effect("rock", ground + Vector2(randf_range(-70.0, 70.0), randf_range(-190.0, -10.0)), Color(0.15, 0.13, 0.15), Vector2(randf_range(-160.0, 160.0), randf_range(-160.0, 60.0)), randf_range(0.8, 1.6), 0.55)
	_paint(Look.BARE)
	_rival_does(Fighter.State.GUARD if _time > PEEL + 0.35 else Fighter.State.READY, PetRig.Face.CALM if _time < PEEL + 0.35 else PetRig.Face.SCARED)
	loser.position.x += 3.0 * sin(_clock * 40.0) * float(_time > PEEL + 0.35)
	_cue(PEEL + 0.36, "squeak", 1.5, -8.0)


## One for the road.
func campfire_snack(ground: Vector2) -> void:
	const SIZE := 1.2
	const TOAST := 1.52
	const BITE := 2.24
	var low := _height("smore_bottom") * SIZE
	var thick := 104.0 + _wobble(HIT, 26.0, 24.0, 6.0) + 5.0 * _now_and_then(3.2) - 20.0 * _at(1.62, 0.08) - 22.0 * _at(1.2, 0.1)
	var rise := ease(_at(0.42, 0.3), 0.5)
	var drop := _drop(HIT, 0.36)
	var parts: Array[Sprite2D] = []
	if rise > 0.0:
		parts.append(_stand("smore_bottom", ground + Vector2(-way * 300.0 * (1.0 - rise), 10.0), SIZE, true))
		parts[0].modulate.a = rise
	loser.position.y -= (low - 26.0) * rise
	if _time > 0.6:
		parts.append(_stand("smore_top", ground + Vector2(0, 10.0 - low - thick + 44.0 - drop - maxf(0.0, 190.0 - thick) * float(_time < HIT)), SIZE))
	if _time < HIT:
		return
	_land(ground, "thump", 0.9)
	_rival_does(Fighter.State.STUNNED if _time < 1.3 else Fighter.State.GUARD, PetRig.Face.HURT if _time < 1.3 or _is_between(TOAST + 0.1, 2.0) else PetRig.Face.SCARED)
	# Between the chocolate and the marshmallow.
	loser.position = ground + Vector2(0, 40.0 - low)
	_squash(1.34, (thick + 30.0) / 160.0)
	if _is_between(TOAST, 2.05):
		_winner_does(Fighter.State.READY, PetRig.Face.ROAR)
		_cue(TOAST, "sizzle")
		if _time < 1.86:
			for i in 2:
				_throw_effect("flame", winner.mouth_place(), [Color("ff6a2e"), Color("ffb13c")].pick_random(), Vector2(way * randf_range(420.0, 640.0), randf_range(-90.0, 60.0)), randf_range(0.9, 1.7), 0.34)
	var brown := _at(TOAST + 0.1, 0.35)
	for part in parts:
		part.modulate = Color(1, 1, 1, part.modulate.a).lerp(Color(0.86, 0.66, 0.46, part.modulate.a), brown)
	_go(ground - Vector2(way * 214.0, 0), 1.92, 0.24)
	_go(ground - Vector2(way * 262.0, 0), 2.44, 0.3)
	var corner := ground + Vector2(-way * 150.0, -low - thick * 0.6)
	if _time > 2.0:
		_winner_does(Fighter.State.READY, PetRig.Face.ROAR if _time < BITE else PetRig.Face.CALM)
		winner.rotation = way * 0.22 * smoothstep(2.05, BITE, _time) * (1.0 - _at(BITE + 0.1, 0.2))
	if _time > BITE:
		if _once("bite"):
			_hear("crunch", 0.8, 0.0)
			boom.emit(corner, 0.25, false)
			for i in 10:
				_throw_effect("rock", corner, Color("c98d55"), Vector2(randf_range(-160.0, 160.0), randf_range(-260.0, -60.0)), randf_range(0.4, 0.9), 0.5)
		for part in parts:
			if part.material == null:
				part.material = _bitten
			_bitten.shader = PAINT
			_bitten.set_shader_parameter("bite", Vector3(corner.x, corner.y, 104.0))
		# Chews. Not bad.
		winner.head_size = _head_size * (1.0 + 0.05 * absf(sin(_time * 12.0)) * float(_time < 3.4))
		_cue(2.55, "crunch", 1.2, -10.0)
		_cue(2.85, "crunch", 1.3, -12.0)
	if _time > 3.4 and _time < 3.95:
		# Excuse me.
		_cheers_at = 3.95
		_winner_does(Fighter.State.READY, PetRig.Face.SHUT if _time < 3.62 else PetRig.Face.ROAR)
		winner.rotation = -way * 0.14 * sin(_at(3.4, 0.3) * PI)
		_cue(3.62, "horn", 0.6, -10.0)
		if _is_between(3.62, 3.78):
			_throw_effect("flame", winner.mouth_place(), [Color("ff6a2e"), Color("ffb13c")].pick_random(), Vector2(way * randf_range(60.0, 150.0), randf_range(-220.0, -120.0)), randf_range(0.7, 1.1), 0.4)
	elif _time >= 3.95:
		_winner_does(Fighter.State.WON)
		loser.position.x += way * 14.0 * _at(BITE, 0.15)
	if _time > 3.0 and _time < 4.6:
		# Looks at the hole. That was close.
		_draw_eyes(_eyes(), 11.0, Vector2(-way * 0.45, 0.05))
		if _time > 4.1:
			_cue(4.1, "glug", 1.6, -8.0)
			loser.scale.y *= 1.0 - 0.14 * sin(_at(4.1, 0.25) * PI)


var _bitten := ShaderMaterial.new()


# ---- Echo ----

## They want more. They really shouldn't.
func encore(ground: Vector2) -> void:
	const AGAIN := 2.16
	var lit := _at(0.42, 0.1) * (1.0 - _at(3.8, 0.04))
	_cue(3.8, "block", 0.6, -6.0)
	var wall := _in_view(ground.x + way * 620.0, 84.0)
	_oval(ground + Vector2(0, 4), 120.0 * lit, Color(1.0, 0.96, 0.7, 0.75), Color(1, 1, 1, 0))
	var beam := Color(1.0, 0.95, 0.62, 0.3 * lit)
	_floor_drawings.append(func() -> void:
		_floor.draw_colored_polygon(PackedVector2Array([ground + Vector2(-34.0, -760.0), ground + Vector2(34.0, -760.0), ground + Vector2(126.0, 6.0), ground + Vector2(-126.0, 6.0)]), beam))
	_cue(0.42, "block", 0.7, -6.0)
	for first: float in [HIT, AGAIN]:
		var is_second := first == AGAIN
		if _is_between(first - 0.32, first + 0.34):
			_winner_does(Fighter.State.READY, PetRig.Face.CALM if _time < first - 0.12 else PetRig.Face.ROAR)
			winner.rotation = -way * 0.2 * _at(first - 0.32, 0.2) * (1.0 - _at(first - 0.12, 0.08)) + way * 0.12 * _at(first - 0.12, 0.08)
			if _time > first - 0.12:
				_cue(first - 0.1, "screech", 0.62 if not is_second else 0.8, -2.0 if is_second else -6.0)
				if _once("ring %.1f %d" % [first, int(_time * 14.0)]):
					_loud(winner.mouth_place() + Vector2(way * 30.0, 0), 1.4 if not is_second else 2.4)
		for i in 5:
			var t := _at(first - 0.1 + 0.08 * i, 0.7)
			if t > 0.0 and t < 1.0:
				_note(_home + Vector2(way * (90.0 + 300.0 * t), -130.0 - 50.0 * (i % 3) - 60.0 * t + 14.0 * sin(t * 12.0 + i)), (0.8 if not is_second else 1.15) * minf(1.0, minf(t, 1.0 - t) * 6.0), Style.SUN if i % 2 == 0 else Style.HEAVY)
	if _is_between(1.36, 1.92):
		# Thank you. Thank you.
		_winner_does(Fighter.State.READY, PetRig.Face.SHUT)
		winner.rotation = way * 0.5 * sin(_at(1.36, 0.5) * PI)
	if _is_between(1.58, 2.16):
		_cue(1.58, "whistle", 1.2, -10.0)
		_stamp_words("Encore!", _home + Vector2(way * 30.0, -262.0 - 8.0 * absf(sin(_time * 12.0))), Style.SUN, -0.07, false, 50)
	for i in 4:
		var t := _at(1.56 + i * 0.09, 0.4)
		var from := _home + Vector2(-way * 420.0, -260.0 + i * 40.0)
		var spot := _home + Vector2(way * (-70.0 + i * 46.0), 4.0 + 9.0 * (i % 2))
		if t > 0.0:
			_put("rose", _arc(from, spot, t, 130.0), 0.4, lerpf(-6.0, 1.3 + 0.3 * i, t), false, i)
	if _time < HIT:
		return
	_land(ground, "", 0.6)
	if _time < AGAIN:
		# Blown over, up again, and no, no, no.
		var down := _at(HIT, 0.14) * (1.0 - smoothstep(1.3, 1.6, _time))
		_rival_does(Fighter.State.STUNNED if down > 0.3 else Fighter.State.READY, PetRig.Face.HURT if down > 0.3 else PetRig.Face.SCARED)
		loser.rotation = way * 1.4 * down
		loser.position = ground + Vector2(way * 40.0 * _at(HIT, 0.2), -30.0 * down)
		if _is_between(1.66, 2.1):
			loser.rotation = 0.16 * sin((_time - 1.66) * 34.0)
			loser.grip = loser.position + Vector2(-way * (70.0 + 14.0 * sin(_clock * 30.0)), -110.0)
		return
	var gone := _at(AGAIN, 0.24)
	if gone < 1.0:
		_rival_does(Fighter.State.STUNNED, PetRig.Face.SCARED)
		_hold_loser(Vector2(lerpf(ground.x + way * 40.0, wall, gone), ground.y - MIDDLE - 90.0 * gone), way * gone * (TAU + PI / 2.0))
		return
	var stuck := Vector2(wall, ground.y - 185.0)
	_bump("fence", stuck, 0.9, "block")
	_slide_down_the_fence(stuck, ground.y, _time - AGAIN - 0.24, 0.7)


## Flat against it, and after a while down to the ground.
func _slide_down_the_fence(stuck: Vector2, grass: float, t: float, holds: float) -> void:
	var slid := smoothstep(holds, holds + 0.9, t)
	_rival_does(Fighter.State.STUNNED if slid < 1.0 else Fighter.State.DIZZY, PetRig.Face.HURT)
	_hold_loser(Vector2(stuck.x, lerpf(stuck.y, grass - 76.0, slid)), way * PI / 2.0)
	_squash(1.2, 0.56)
	if t > holds:
		if _once("slides"):
			_hear("squeak", 0.5, -8.0)
	_dazed = loser.position + Vector2(-way * 50.0, -90.0)


## Thank you, good night.
func mic_drop(ground: Vector2) -> void:
	const LETS_GO := 0.76
	const JERKS: Array[float] = [1.28, 1.52, 1.76]
	var hand := winner.position + Vector2(way * 88.0, -128.0)
	if _time < 1.12:
		_winner_does(Fighter.State.READY, PetRig.Face.CALM if _time < 0.6 or _time > 0.72 else PetRig.Face.SHUT)
		if _time > 0.1:
			winner.grip = hand
	var sunk := 0.0
	for jerk in JERKS:
		sunk += _at(jerk, 0.07) / JERKS.size()
		if _time > jerk:
			_bump("jerk %.1f" % jerk, ground, 0.5)
			_cue(jerk, "screech", 0.7 + 0.2 * (jerk - 1.2), -5.0)
			if _once("loud %.1f" % jerk):
				_loud(ground + Vector2(0, -200.0), 2.6, Color.WHITE)
	var depth := (_head_high - 50.0) * sunk
	var top := ground.y - _head_high - 28.0 + depth
	var t := _at(LETS_GO, HIT - LETS_GO)
	var size := lerpf(0.26, 0.98, ease(t, 1.6))
	if _time > 0.1:
		# It grows on the way down.
		var paw := winner.paw_place() + Vector2(way * 4.0, -16.0)
		var rest := Vector2(ground.x, top - _bottom("microphone") * 0.98)
		var mic := _put("microphone", _arc(paw, rest, t, 210.0), size, way * TAU * t)
		if _time > HIT:
			var tips := smoothstep(2.1, 2.5, _time)
			mic.position = rest + Vector2(way * 128.0 * tips, 170.0 * tips * tips)
			mic.rotation = way * 1.35 * tips + 0.03 * sin(_clock * 50.0) * float(_time < 1.9)
			if tips >= 1.0:
				_bump("rolls off", ground + Vector2(way * 130.0, 0), 0.3)
	if _time > 1.12:
		# Doesn't look back.
		var walks := _at(1.2, 2.6)
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
		winner.position.x = lerpf(_home.x, _in_view(_home.x - way * 170.0, 90.0), walks)
		acting.facing = -way
		acting.speed = -way * 0.5 * float(walks < 1.0)
	if _time < HIT:
		return
	_land(ground, "clang", 1.0)
	_rival_does(Fighter.State.STUNNED if _time < 1.9 else Fighter.State.READY, PetRig.Face.HURT if _time < 2.2 else PetRig.Face.SCARED if _time < 3.0 else PetRig.Face.CALM)
	loser.position = ground + Vector2(4.0 * sin(_clock * 60.0) * float(_time < 1.9), depth)
	_bury_below(ground.y + 6.0)
	_heap(ground + Vector2(0, 8), Vector2(0.9, 0.36 * sunk))


## This one goes to eleven.
func turn_it_up(ground: Vector2) -> void:
	const CLICKS: Array[float] = [1.0, 1.36, 1.72]
	const MARKS: Array[String] = ["3", "7", "11"]
	const FLIES := 1.86
	const BEAT := 0.2
	var spot := _home.lerp(ground, 0.5) + Vector2(way * 26.0, 6.0)
	var loud := 0
	for i in CLICKS.size():
		if _time > CLICKS[i]:
			loud = i + 1
			if _once("click %d" % i):
				_hear("block", 1.6 + 0.2 * i, -4.0)
	if loud > 0 and _time < 2.7:
		_stamp_words(MARKS[loud - 1], spot + Vector2(0, -290.0), Style.SUN.lerp(Style.HEAVY, (loud - 1) / 2.0), 0.0, false, 40 + 14 * loud)
	var beat := exp(-fmod(_since, BEAT) * 14.0) * loud / 3.0 if _since > 0.0 and _time < 3.6 else 0.0
	if _time > 0.34:
		var speaker := _stand("speaker", spot - Vector2(0, _drop(0.7, 0.32) + _settle(0.7, 16.0)), 0.92)
		speaker.scale *= Vector2(1.0 + 0.13 * beat, 1.0 - 0.06 * beat)
	if _time > 0.7:
		_bump("lands", spot, 0.4)
	if _is_between(0.74, 2.2):
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
		winner.position.x += (spot.x - way * 158.0 - winner.position.x) * _at(0.74, 0.16)
		winner.grip = spot + Vector2(-way * 66.0, -150.0) + Vector2.from_angle(loud * 1.4) * 9.0
	if _time < HIT:
		return
	_land(ground, "", 0.4)
	if beat > 0.0 and _once("beat %d" % int(_since / BEAT)):
		_hear("thump", 1.3 - 0.2 * loud, -14.0 + 4.0 * loud)
		_loud(spot + Vector2(way * 40.0, -90.0), 0.7 + 0.6 * loud)
	_rival_does(Fighter.State.STUNNED if loud > 1 else Fighter.State.GUARD, PetRig.Face.SCARED)
	if _time < FLIES:
		# Leans into it, and then holds on to the grass.
		var lift := _at(CLICKS[1], 0.24)
		loser.rotation = way * (0.2 + 1.05 * lift + 0.05 * loud * sin(_clock * 34.0))
		loser.position = ground + Vector2(way * (14.0 + 30.0 * lift), -46.0 * lift + sin(_clock * 41.0) * 2.0 * loud)
		return
	var wall := _in_view(ground.x + way * 600.0, 118.0)
	var gone := _at(FLIES, 0.24)
	if gone < 1.0:
		_hold_loser(Vector2(lerpf(ground.x + way * 44.0, wall, gone), ground.y - 100.0 - 90.0 * gone), way * (1.25 + gone * (TAU + 0.3 - 1.25)))
		return
	# There is a fence there, and the music won't let it down.
	var stuck := Vector2(wall, ground.y - 190.0 + 16.0 * beat)
	_bump("fence", stuck, 0.9, "block")
	_slide_down_the_fence(stuck, ground.y, _time - FLIES - 0.24, 1.2)
	# All fours apart, and its face to everybody.
	loser.scale = Vector2(signf(loser.scale.x), 1.0) * _tall
	var slid := smoothstep(1.2, 2.1, _time - FLIES - 0.24)
	_rival_does(Fighter.State.WON if slid < 1.0 else Fighter.State.DIZZY, PetRig.Face.HURT)
	loser.is_frozen = slid < 1.0 and _time > FLIES + 0.4
	_hold_loser(Vector2(stuck.x, lerpf(stuck.y, ground.y - MIDDLE, slid)), way * 0.3 * (1.0 - slid))
	_squash(1.12 + 0.1 * beat, 0.86 - 0.12 * beat + 0.12 * slid)
	_dazed = loser.head_place() + Vector2(0, -70.0)


# ---- Iggy ----

## Shake well.
func coco_loco(ground: Vector2) -> void:
	const ROWS: Array[int] = [4, 3, 1]
	const SIZE := 0.42
	const LAST := 2.3
	var tree := ground + Vector2(-way * 128.0, 8.0)
	var grown := ease(_at(0.3, 0.28), 0.4)
	var shaken := 0.05 * sin(_clock * 40.0) * float(_is_between(0.75, 1.75)) + _wobble(LAST - 0.3, 0.06)
	var palm := _stand("palm", tree, 2.0 * maxf(grown, 0.01), true)
	palm.rotation = shaken
	palm.scale.x *= way
	palm.modulate.a = _at(0.3, 0.08)
	var crown := tree + Vector2(way * 40.0, -372.0)
	_go(ground - Vector2(way * 248.0, 0), 0.3, 0.3)
	if _is_between(0.7, 1.8):
		_winner_does(Fighter.State.READY, PetRig.Face.ROAR)
		winner.position.x += 6.0 * sin(_clock * 40.0)
		winner.grip = tree + Vector2(-way * 26.0, -110.0 + 5.0 * sin(_clock * 40.0))
	elif _is_between(1.8, 2.7):
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
	if _is_between(0.7, 1.7) and randf() < _delta * 12.0:
		_add_effect("leaf", crown + Vector2(randf_range(-120.0, 120.0), 0), Color("6cc04a"), 1.0, 0.8)
	var step := _height("coconut") * SIZE * 0.96
	var number := 0
	for row in ROWS.size():
		for at in ROWS[row]:
			var due := HIT + number * 0.085
			var fall := _at(due - 0.2, 0.2)
			var rest := ground + Vector2((at - (ROWS[row] - 1) / 2.0) * step + (62.0 * way if row == 2 else 0.0), 6.0 - step * 0.5 - row * step * 0.8)
			if fall > 0.0:
				_put("coconut", (crown + Vector2(sin(number * 2.0) * 90.0, 0)).lerp(rest, fall * fall), SIZE, (1.0 - fall) * 9.0 + number * 1.3, false, number)
			if fall >= 1.0:
				_bump("nut %d" % number, rest, 0.16, "")
				_cue(due, "block", 0.8 + number * 0.12, -5.0)
			number += 1
	if _time < HIT:
		return
	_land(ground, "", 0.5)
	var up := smoothstep(1.75, 1.95, _time)
	_rival_does(Fighter.State.GUARD if _time < 1.75 else Fighter.State.READY, PetRig.Face.HURT if _time < 1.75 or _is_between(LAST, LAST + 0.5) else PetRig.Face.CALM)
	if suffering.pet.color.get_luminance() < 0.45:
		loser.modulate = Color(1.5, 1.5, 1.6) # Not another coconut.
	loser.position.y -= maxf(0.0, step * 1.9 + 34.0 - _head_high) * up
	_squash(1.0, 1.0 - 0.1 * float(_time < 1.75) * absf(sin(_time * 30.0)))
	# One more. It takes its time.
	var hat := loser.head_place() + Vector2(0, -48.0 if _head_high > 185.0 else -32.0)
	if _time < LAST - 0.16:
		_put("coconut", crown + Vector2(way * 20.0, 26.0), SIZE * 1.3, 0.35 * sin(_time * 16.0) * _at(1.8, 0.2), false, 20)
	elif _time < LAST:
		_put("coconut", (crown + Vector2(way * 20.0, 26.0)).lerp(hat, pow(_at(LAST - 0.16, 0.16), 2.0)), SIZE * 1.3, 0.3, false, 20)
	else:
		_bump("last", hat, 0.6, "crack")
		if _once("split"):
			for i in 8:
				_throw_effect("shard", hat, [Color("8a5a34"), Color("fff6e3")][i % 2], Vector2(randf_range(-240.0, 240.0), randf_range(-340.0, -80.0)), 0.8, 0.5)
		# Half of it suits it.
		var half := _put("coconut", hat + Vector2(0, -8.0), SIZE * 1.3, 0.1 + _wobble(LAST, 0.2), false, 20)
		_upper_half(half)


func _upper_half(thing: Sprite2D) -> void:
	thing.region_enabled = true
	var size := thing.texture.get_size()
	thing.region_rect = Rect2(0, 0, size.x, size.y * 0.52)
	thing.offset.y = -size.y * 0.24


## On the rocks.
func iced_coconut(ground: Vector2) -> void:
	const SIZE := 1.2
	const FREEZES := 1.72
	const SIPS := 2.12
	var rim := ground.y - _height("smoothie") * SIZE + 92.0
	_go(ground - Vector2(way * 230.0, 0), 0.05, 0.25)
	if _time > 0.3:
		var bowl := _stand("smoothie", ground + Vector2(0, 8.0 - _drop(0.6, 0.28) - _settle(0.6, 12.0)), SIZE)
		bowl.rotation = _wobble(0.6, 0.06) + _wobble(3.2, 0.05)
		bowl.scale.x *= -way # The umbrella is on the far side.
		var left := _at(SIPS + 0.08, 0.98)
		var full := bowl.position + Vector2(0, -49.0 * SIZE / 2.0)
		if left > 0.0:
			# The bottom of the bowl comes up. That is, the juice goes down.
			_drawings.append(func() -> void:
				draw_set_transform(full, 0.0, Vector2(1.0, 0.115))
				draw_circle(Vector2.ZERO, 108.0, Color("fff6e3"))
				draw_set_transform(full + Vector2(0, 5.0 * left), 0.0, Vector2(1.0, 0.115))
				draw_circle(Vector2.ZERO, lerpf(94.0, 34.0, left), Color("ffb0c6"))
				draw_set_transform(Vector2.ZERO))
	if _time < 0.6:
		_rival_does(Fighter.State.READY, PetRig.Face.SCARED if _time > 0.35 else PetRig.Face.CALM)
		return
	_bump("bowl", ground, 0.5, "splash")
	# One, two, three.
	for i in 3:
		var t := _at(0.62 + i * 0.13, 0.13)
		if t > 0.0 and t < 1.0:
			_put("flurry/ice", _arc(winner.paw_place(), Vector2(ground.x + (i - 1) * 40.0, rim), t, 90.0), 0.34, t * 5.0, false, i)
		elif t >= 1.0:
			_cue(0.75 + i * 0.13, "splash", 1.5 + 0.2 * i, -6.0)
			if _once("cube %d" % i):
				_splash(Vector2(ground.x + (i - 1) * 40.0, rim), Color("ff9ab0"), 6, 20.0)
	if _time < 1.1:
		_strike(MoveData.Motion.THROW, 0.66 + 0.13 * floorf(maxf(0.0, _time - 0.6) / 0.13), 0.1, 0.1)
	var frozen := _at(FREEZES, 0.1)
	var drunk := _at(SIPS + 0.1, 0.9)
	var cold := _at(HIT, 0.5)
	var up := smoothstep(FREEZES, FREEZES + 0.25, _time)
	_sit_in(ground.x, rim, 1.0 + 0.5 * up - 0.3 * drunk - 0.35 * _at(3.1, 0.1))
	loser.modulate = Color.WHITE.lerp(Color(0.55, 0.85, 1.35), cold)
	_rival_does(Fighter.State.GUARD if _time > HIT else Fighter.State.READY, PetRig.Face.SCARED if _time < 1.15 else PetRig.Face.HURT if _time < FREEZES else PetRig.Face.CALM)
	loser.position.x += sin(_clock * 60.0) * 5.0 * cold * (1.0 - frozen)
	loser.is_frozen = _time > FREEZES + 0.05
	if _time < HIT:
		return
	_land(ground, "", 0.3)
	_cue(1.2, "squeak", 1.8, -14.0)
	_cue(1.4, "squeak", 1.9, -14.0)
	if frozen > 0.0:
		_cue(FREEZES, "crack", 1.4)
		var block := _put("ice_block", Vector2(ground.x, loser.head_place().y + 20.0), 0.74 * (1.0 + _wobble(FREEZES, 0.12)), 0.05 + 0.03 * sin(_clock * 2.0))
		block.modulate.a = 0.62 * frozen
		block.region_enabled = true
		# The rest of it is in the juice.
		var size := block.texture.get_size()
		var shown := clampf((rim - 4.0 - block.position.y) / (size.y * absf(block.scale.y)) + 0.5, 0.1, 1.0)
		block.region_rect = Rect2(0, 0, size.x, size.y * shown)
		block.offset.y = -size.y * (1.0 - shown) / 2.0
	if _time > 1.95:
		var end := Vector2(ground.x - way * 74.0, rim - 2.0)
		var mouth := winner.mouth_place()
		_winner_does(Fighter.State.READY, PetRig.Face.CALM if _time < SIPS else PetRig.Face.SHUT)
		var over := Vector2(end.x - way * 14.0, minf(end.y - 74.0, mouth.y - 40.0))
		var straw := PackedVector2Array([end])
		var lips := mouth + Vector2(way * 32.0, 0)
		for i in 9:
			var t := i / 8.0
			straw.append(end.lerp(over, 0.72).lerp(over, t).lerp(over.lerp(lips, t), t))
		_line(straw, Color("ff7a9a"), 8.0)
		_cue(SIPS + 0.05, "glug", 1.3, -5.0)
		_cue(SIPS + 0.45, "glug", 1.5, -5.0)
		_cue(SIPS + 0.8, "scrape", 1.8, -8.0)
		if _time > 3.2:
			_bump("clunk", Vector2(ground.x, rim), 0.3, "block")
		if _time > 3.3:
			winner.face = PetRig.Face.CALM


## Ten more minutes.
func no_sunscreen(ground: Vector2) -> void:
	const LEAVES := 1.78
	const POKE := 2.08
	var pulled := ease(_at(0.38, 0.6), 0.6)
	var left := ease(_at(LEAVES, 0.4), 2.0)
	var sun := ground + Vector2(-way * 74.0, -760.0 + 442.0 * pulled - 500.0 * left)
	var hand := winner.position + Vector2(way * 46.0, -150.0 + 66.0 * absf(sin(_at(0.38, 0.6) * PI * 3.0)))
	_put("sun", sun, 0.86 + 0.03 * sin(_clock * 6.0), 0.12 * sin(_clock * 1.6))
	if _time < LEAVES:
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
		winner.grip = hand
		_string(winner.paw_place(), sun + Vector2(-way * 74.0, 74.0), Color("ffe08a"), 4.0, 12.0 * (1.0 - pulled))
		for i in 3:
			_cue(0.4 + i * 0.2, "squeak", 0.7 + 0.1 * i, -14.0)
	if _time > 0.95:
		if _once("cool"):
			_hear("chime", 1.0, -8.0)
		_lend(acting, "shades")
	if _time < HIT:
		return
	_land(ground, "sizzle", 0.3)
	# From the toes up.
	var red := smoothstep(HIT, 1.7, _time)
	_paint(Look.SUNBURN, 260.0 * red)
	if randf() < _delta * 10.0 and _time < 3.5:
		_add_effect("puff", ground + Vector2(randf_range(-70.0, 70.0), -200.0 * red), Color("fff6e3"), 1.0, 0.7)
	_rival_does(Fighter.State.READY, PetRig.Face.CALM if _time < 1.45 else PetRig.Face.SCARED if _time < POKE else PetRig.Face.HURT)
	_go(ground - Vector2(way * 146.0, 0), 1.74, 0.24)
	if _is_between(1.9, 2.5):
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
		winner.grip = ground + Vector2(-way * lerpf(96.0, 30.0, _at(POKE - 0.1, 0.1) * (1.0 - _at(POKE + 0.08, 0.1))), -72.0)
	elif _is_between(2.5, 2.8):
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
	if _time < POKE:
		return
	# Does this hurt?
	_bump("poke", ground + Vector2(0, -70.0), 0.4, "smack")
	_cue(POKE + 0.03, "slide_up", 1.5, -8.0)
	var jump := sin(_at(POKE + 0.02, 0.4) * PI)
	loser.position.y -= 84.0 * jump
	_rival_does(Fighter.State.STUNNED if jump > 0.0 else Fighter.State.GUARD, PetRig.Face.HURT if _time < 3.4 or _now_and_then(4.4, 0.6) > 0.0 else PetRig.Face.CALM)
	var mark := loser.position + Vector2(-way * 6.0, -72.0)
	_drawings.append(func() -> void:
		draw_circle(mark + Vector2(0, 9.0), 19.0, Color("fff3ea"))
		for i in 4:
			draw_circle(mark + Vector2((i - 1.5) * 15.5, -14.0 - 6.0 * float(i in [1, 2])), 8.4, Color("fff3ea")))


# ---- Midas ----

## So close.
func second_place(ground: Vector2) -> void:
	_go(ground - Vector2(way * 142.0, 0), 0.12, 0.34)
	_go(_home, 0.98, 0.3)
	if _is_between(0.4, 0.95):
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
		winner.grip = ground + Vector2(-way * lerpf(90.0, 40.0, _at(0.5, 0.1)), -66.0)
		_cue(0.6, "chime", 0.7)
	if _time < 0.6:
		return
	# It stops under the chin, for just long enough.
	var neck := _head_high - 34.0
	var high := neck * ease(_at(0.6, 0.28), 0.6) + (300.0 - neck) * _at(HIT, 0.12)
	_paint(Look.GOLD, high if _time < HIT + 0.12 else 1000.0)
	_rival_does(Fighter.State.READY, PetRig.Face.SCARED)
	if _time < HIT:
		loser.rotation = -way * 0.1 * _at(0.86, 0.06)
		if randf() < _delta * 20.0:
			_add_effect("ray", ground + Vector2(randf_range(-70.0, 70.0), -high), Style.SUN, 0.9, 0.4)
		return
	_land(ground, "clang", 0.6)
	loser.is_frozen = _time > HIT + 0.05
	var rise := smoothstep(1.28, 1.6, _time)
	var high_up := 132.0 * rise
	if rise > 0.0:
		_cue(1.28, "scrape", 0.6, -5.0)
		var stand := _stand("midas/pedestal", ground + Vector2(0, 6.0 + 150.0 * (1.0 - rise)), 1.08, true)
		stand.region_enabled = true
		# Only the part above the grass shows while it comes up.
		var tall := stand.texture.get_height()
		var shown := tall / 2.0 + _bottom("midas/pedestal") - 139.0 * (1.0 - rise)
		stand.region_rect = Rect2(0, 0, stand.texture.get_width(), shown)
		stand.offset.y = (shown - tall) / 2.0
	loser.position = ground + Vector2(3.0 * sin(_clock * 50.0) * float(_is_between(1.28, 1.6)), -high_up)
	if randf() < _delta * 5.0:
		_add_effect("ray", loser.position + Vector2(randf_range(-60.0, 60.0), randf_range(-190.0, -20.0)), Color("fff3b0"), 0.7, 0.5)
	if _time > 1.62:
		_bump("stands", ground, 0.4)
	# All statues get one sooner or later.
	var lands := _at(2.02, 0.4)
	if lands > 0.0:
		var perch := loser.head_place() + Vector2(way * 6.0, -76.0)
		var flap := sin(_clock * 30.0) * (1.0 - lands)
		var pecks := _now_and_then(3.0, 0.3)
		var pigeon := _put("pigeon", _arc(perch + Vector2(way * 360.0, -260.0), perch, lands, 20.0), 0.52, 0.25 * pecks * -way + 0.2 * flap)
		pigeon.scale *= Vector2(-way, 1.0 + 0.2 * flap)
		_cue(2.42, "squeak", 0.55, -8.0)
		_cue(3.05, "squeak", 0.5, -12.0)
	if _is_between(1.3, 2.9):
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)


## It all adds up.
func loose_change(ground: Vector2) -> void:
	const COUNT := 30
	const EMPTY := 2.12
	var toss := _at(0.4, 0.58)
	if _time < 0.7:
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
		winner.grip = winner.position + Vector2(way * 66.0, -112.0 - 40.0 * _at(0.34, 0.08))
		_cue(0.4, "chime", 1.5)
	var crown := ground + Vector2(0, -_head_high - 60.0)
	if _time < HIT:
		if _time > 0.12:
			var coin := _put("coin", _arc(winner.paw_place() + Vector2(way * 10.0, -20.0), crown, toss, 190.0) if toss > 0.0 else winner.paw_place() + Vector2(way * 10.0, -22.0), 0.36)
			coin.scale.x *= cos(toss * 26.0)
		loser.face = PetRig.Face.CALM if _time < 0.8 else PetRig.Face.SCARED
		loser.rotation = way * 0.1 * _at(0.5, 0.2)
		return
	_land(crown + Vector2(0, 60.0), "clang", 0.6)
	# The machine pays out.
	var paid := _at(1.16, EMPTY - 1.16)
	for i in COUNT:
		var t := _at(1.16 + i * 0.031, 0.34)
		var side := sin(i * 2.4)
		var rest := ground + Vector2(side * (60.0 + 80.0 * absf(cos(i * 1.3))), 16.0 - 14.0 * absf(side) * (i % 3))
		if t > 0.0:
			var coin := _put("coin", _arc(ground + Vector2(-way * 20.0, -84.0), rest, t, 110.0 + 40.0 * cos(i)), 0.2, 0.0, false, i + 1)
			coin.scale.x *= cos(t * 14.0) if t < 1.0 else 1.0
			coin.scale.y *= 0.6 if t >= 1.0 else 1.0
		if t > 0.0 and _once("coin %d" % i) and i % 2 == 0:
			_hear("chime", 1.2 + 0.5 * randf(), -15.0)
	_rival_does(Fighter.State.STUNNED if _time < 1.9 else Fighter.State.DIZZY, PetRig.Face.HURT if _time < 1.2 else PetRig.Face.SCARED if _time < 1.9 else PetRig.Face.HURT if _time < 2.8 else PetRig.Face.CALM)
	loser.position.x += 7.0 * sin(_clock * 50.0) * float(paid > 0.0 and paid < 1.0)
	var empty := smoothstep(EMPTY, EMPTY + 0.3, _time)
	_cue(EMPTY, "slide_down", 1.2, -8.0)
	# Nothing left inside.
	_squash(1.0 - 0.5 * paid + 0.62 * empty, 1.0 + 0.08 * paid - 0.56 * empty + 0.03 * sin(_clock * 12.0) * empty)
	var last := _at(3.55, 0.4)
	if last > 0.0:
		# One more. The house always pays in the end.
		_cue(3.55, "pop", 1.4, -6.0)
		_cue(3.95, "chime", 1.8, -6.0)
		_put("coin", _arc(loser.mouth_place(), ground + Vector2(-way * 96.0, 10.0), last, 110.0), 0.3, 0.0, false, 60).scale.x *= cos((1.0 - last) * 14.0)
		loser.face = PetRig.Face.ROAR if last < 0.5 else PetRig.Face.CALM
	if _time < 2.2:
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
	_go(ground - Vector2(way * 172.0, 0), 1.9, 0.3)
	if _is_between(2.2, 3.1):
		var bites := _at(2.38, 0.14)
		_winner_does(Fighter.State.READY, PetRig.Face.CALM if bites < 1.0 else PetRig.Face.SHUT)
		winner.grip = (winner.position + Vector2(way * 40.0, -20.0)).lerp(winner.mouth_place() + Vector2(way * 8.0, 6.0), bites)
		_put("coin", winner.paw_place() + Vector2(way * 8.0, -8.0), 0.26)
		_cue(2.52, "clang", 2.0, -6.0)
	elif _is_between(3.5, 4.3):
		_winner_does(Fighter.State.READY, PetRig.Face.SCARED)
	elif _time > 3.1:
		_winner_does(Fighter.State.WON)


## A clean slate.
func fresh_start(ground: Vector2) -> void:
	const SITS := 2.34
	if _time < HIT:
		var bright := _at(0.56, HIT - 0.56)
		if _is_between(0.4, HIT):
			_winner_does(Fighter.State.READY, PetRig.Face.ROAR)
			winner.grip = winner.position + Vector2(way * 86.0, -116.0)
			if randf() < _delta * 26.0:
				_throw_effect("ray", winner.paw_place(), Style.SUN, Vector2(way * 460.0, randf_range(-90.0, 90.0)), 0.9, 0.5)
		loser.modulate = Color.WHITE.lerp(Color(3, 3, 3), bright)
		_cue(0.56, "slide_up", 1.2, -8.0)
		return
	_land(ground, "pop", 0.3)
	loser.modulate.a = 0.0
	if _once("puff"):
		_puffs(ground + Vector2(0, -100.0), Color("fff6e3"), 14, 90.0)
		_hear("chime", 1.4, -8.0)
	var sat := _at(SITS, 0.1)
	var hop := maxf(0.0, sin(_since * 6.0) - 0.4) * 60.0 * float(_time < 2.0)
	var pop := 1.0 + 0.5 * exp(-_since * 5.0) * cos(_since * 18.0) - exp(-_since * 14.0)
	var chick := _stand("chick", ground - Vector2(0, hop - 4.0), 0.72 * maxf(pop, 0.01))
	chick.scale *= Vector2(-way * (1.0 + 0.12 * sat), 1.0 - 0.1 * sat)
	chick.position.y += _bottom("chick") * 0.072 * sat
	if hop > 0.0:
		_cue(1.2, "squeak", 1.6, -10.0)
	if _is_between(1.45, SITS - 0.1):
		_remembers(ground + Vector2(way * 112.0, -208.0)) # Better days.
	# It'll be fine. They grow up so fast.
	_leap(ground + Vector2(0, -_height("chick") * 0.62 + 24.0), 2.02, SITS - 2.02, 120.0)
	if _time > SITS:
		_bump("sits", ground, 0.3)
		winner.z_index = 1
		_winner_does(Fighter.State.GUARD, PetRig.Face.SHUT if _time < 3.3 or _now_and_then(4.4, 1.0) > 0.0 else PetRig.Face.CALM)
		winner.scale *= Vector2(1.12, 0.84 + 0.02 * sin(_clock * 2.4))
		if _is_between(2.7, 4.4) and _once("love"):
			_say("♥", ground + Vector2(way * 110.0, -150.0), Style.HEAVY, 1.2)
			_hear("squeak", 1.9, -10.0)


# ---- Tiny ----

## Late Tuesday period.
func fossilized(ground: Vector2) -> void:
	const RESIN := Color("e0a030")
	const CARD := 2.2
	var middle := ground + Vector2(0, -118.0)
	var down := _at(0.42, HIT - 0.42)
	if _time < HIT:
		_winner_does(Fighter.State.READY)
		# One drop. No hurry.
		var at := ground + Vector2(0, lerpf(-470.0, -190.0, down * down))
		if down > 0.0:
			var wide := 34.0 + 74.0 * down
			for layer: Array in [[9.0, Style.INK], [0.0, RESIN]]:
				_drawings.append(func() -> void:
					var drop := PackedVector2Array()
					for i in 25:
						var turn := PI * (0.0 + i / 24.0)
						drop.append(at + Vector2(cos(turn), sin(turn)) * (wide + layer[0]))
					drop.append(at + Vector2(-wide * 0.3, -wide * 1.3))
					drop.append(at + Vector2(0, -wide * 2.6 - layer[0] * 2.0))
					drop.append(at + Vector2(wide * 0.3, -wide * 1.3))
					draw_colored_polygon(drop, layer[1]))
			_drawings.append(func() -> void: draw_circle(at + Vector2(-wide * 0.4, 0), wide * 0.2, Color("ffe6a8")))
			_cue(0.5, "slide_down", 0.7, -10.0)
		_rival_does(Fighter.State.READY, PetRig.Face.CALM if _time < 0.6 else PetRig.Face.SCARED)
		loser.rotation = way * 0.12 * _at(0.5, 0.2)
		if _time > 0.86:
			# Not like this!
			_rival_does(Fighter.State.WON, PetRig.Face.SCARED)
		return
	_land(ground, "splash", 0.4)
	_cue(1.12, "crack", 0.8, -8.0)
	_rival_does(Fighter.State.WON, PetRig.Face.SHUT)
	loser.is_frozen = _time > 1.02
	loser.scale *= 0.84
	loser.position = ground + Vector2(0, -24.0)
	var give := _wobble(HIT, 0.16, 26.0, 6.0)
	var block := _put("tiny/amber", middle, 1.24, 0.0)
	block.scale *= Vector2(1.0 + give, 1.0 - give)
	block.modulate.a = 0.72
	# Only the eyes are still at work.
	var look := Vector2(-way * 0.4, 0.0)
	if _is_between(1.35, 1.7):
		look = Vector2(way * 0.4, 0)
	elif _is_between(1.7, 2.05) or _now_and_then(3.0, 0.5) > 0.0:
		look = Vector2(0, -0.4)
	elif _is_between(CARD, 2.9):
		look = Vector2(-way * 0.2, 0.42)
	if fmod(_time, 2.3) > 0.13 and _time > 1.1:
		_draw_eyes(_eyes(), 14.0, look)
	_go(ground - Vector2(way * 232.0, 0), 1.7, 0.3)
	if _is_between(1.95, 2.42):
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
		winner.grip = ground + Vector2(-way * 96.0, -60.0)
	elif _is_between(2.42, 2.9):
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
	if _time > 1.95:
		var stuck := _at(2.02, 0.18)
		_sign("Loser.\nVery old.", (winner.paw_place() + Vector2(0, -20.0)).lerp(ground + Vector2(0, -34.0), stuck), 24, -0.05 + _wobble(CARD, 0.12))
		if stuck >= 1.0:
			_bump("card", ground, 0.1, "block")


## A very large foot, twice. Tiny has always wanted one.
func foot_note(ground: Vector2) -> void:
	const HITS: Array[float] = [1.0, 1.9]
	var high := _drop(HITS[0], 0.3, 1.0)
	if _time > HITS[0]:
		high = _at(HITS[0] + 0.25, 0.3) * (1.0 - pow(_at(HITS[1] - 0.14, 0.14), 2.0))
	if _time > HITS[1]:
		_bump("again", ground, 1.0, "hit_huge")
		high = _at(HITS[1] + 0.4, 0.35)
	if _time > 0.6:
		var foot := _stand("foot", ground + Vector2(0, 14.0 - 740.0 * high), 1.8)
		foot.scale.x *= way
	# In step with it.
	for at in HITS:
		if _is_between(at - 0.5, at + 0.35):
			_strike(MoveData.Motion.STOMP, at, 0.5, 0.35)
	if _is_between(1.35, 1.4):
		acting.act_out(Fighter.State.READY)
	if _time < HIT:
		return
	_land(ground, "hit_huge")
	# Peels itself off the ground, only to be flattened again.
	var up := smoothstep(1.42, 1.7, _time) if _time < HITS[1] else 0.42 * smoothstep(2.6, 3.1, _time)
	_cue(1.44, "squeak", 0.8, -10.0)
	_cue(2.62, "squeak", 0.6, -10.0)
	_rival_does(Fighter.State.DIZZY, PetRig.Face.HURT if _time < 1.62 or _time > HITS[1] else PetRig.Face.SCARED)
	_squash(1.45 - 0.3 * up, 0.12 + 0.5 * up + 0.03 * sin(_clock * 16.0))
	if _time > 2.7:
		_dazed = ground + Vector2(0, -110.0)


## He means well.
func back_in_the_egg(ground: Vector2) -> void:
	const SIZE := 0.94
	const SITS := 1.72
	const HATCH := 2.36
	var nest := ground - Vector2(way * 96.0, 0)
	var rolled := smoothstep(1.16, 1.5, _time)
	var close := ease(_at(0.62, HIT - 0.62), 2.0)
	var egg := ground.lerp(nest, rolled)
	var turn := -way * rolled * TAU
	var middle := egg + Vector2(0, 6.0 - 133.0 * SIZE)
	var rocks := 0.05 * sin(_clock * 44.0) * float(_is_between(1.95, HATCH))
	if _time < HATCH and _time > 0.55:
		# Click.
		var apart := 1.0 - close
		_put("eggshell", middle + Vector2(-way * 220.0 * apart, 33.0 * SIZE).rotated(turn + rocks), SIZE, turn + rocks).modulate.a = _at(0.55, 0.08)
		_put("egg_top", middle + Vector2(way * 40.0 * apart, -31.0 * SIZE - 330.0 * apart).rotated(turn + rocks), SIZE, turn + rocks)
	if _time < HIT:
		if _time > 0.86:
			_rival_does(Fighter.State.GUARD, PetRig.Face.SCARED)
			_squash(0.9, 0.9)
		return
	_land(ground, "block", 0.4)
	loser.modulate.a = 0.0
	_leap(Vector2(nest.x, middle.y - 112.0 * SIZE), 1.46, SITS - 1.46, 90.0)
	if _time > SITS:
		_bump("sits", nest, 0.2)
		_winner_does(Fighter.State.GUARD, PetRig.Face.SHUT if _time < 1.98 else PetRig.Face.CALM if _time < HATCH else PetRig.Face.SCARED)
		winner.z_index = 1
		winner.rotation = rocks * 0.7
		_cue(2.0, "crack", 1.3, -8.0)
		_cue(2.2, "crack", 1.1, -6.0)
	if _is_between(2.0, HATCH):
		var cracks := _at(2.0, 0.3)
		_drawings.append(func() -> void:
			var line := PackedVector2Array()
			for i in int(2 + cracks * 7.0):
				line.append(middle + Vector2(-70.0 + i * 19.0, 26.0 * (1.0 if i % 2 else -1.0)))
			draw_polyline(line, Style.INK, 6.0, true))
	if _time < HATCH:
		return
	# It looks just like him. It thinks.
	if _once("hatched"):
		_hear("crack", 0.9, 0.0)
		for i in 12:
			_throw_effect("shard", middle, Color("f7f3dc"), Vector2(randf_range(-300.0, 300.0), randf_range(-380.0, -60.0)), 1.2, 0.6)
	_leap(Vector2(nest.x - way * 146.0, ground.y), HATCH, 0.22, 60.0)
	if _time > HATCH + 0.2:
		_winner_does(Fighter.State.READY, PetRig.Face.SCARED if _time < 3.6 else PetRig.Face.SHUT if _now_and_then(3.6, 0.8) > 0.0 else PetRig.Face.CALM)
	_stand("eggshell", nest + Vector2(0, 8.0), 0.62)
	loser.modulate.a = 1.0
	loser.scale *= 0.56
	loser.position = nest + Vector2(0, -44.0 - 18.0 * absf(sin(_time * 7.0)) * float(_time < 3.4))
	_rival_does(Fighter.State.READY, PetRig.Face.SCARED if _time < 3.3 else PetRig.Face.CALM)
	_put("egg_top", loser.head_place() + Vector2(0, -44.0), 0.4, -way * 0.12)
	if _time > 2.62:
		if _once("mama"):
			_hear("squeak", 1.7, -4.0)
		if _time < 4.2:
			_sign("Mama?", loser.head_place() + Vector2(way * 104.0, -52.0), 28, 0.06)


# ---- Twinkle ----

## Every silver lining has a cloud.
func cloud_nine(ground: Vector2) -> void:
	const SIZE := 1.5
	const POKE := 2.08
	var up := 164.0 * ease(_at(0.98, 0.42), 0.6) + 6.0 * sin(_clock * 2.4)
	var cloud := ground + Vector2(0, -up - 8.0)
	var come := ease(_at(0.45, 0.5), 0.6)
	if _time < POKE:
		_put("twinkle/cloud", cloud + Vector2(-way * 260.0 * (1.0 - come), 14.0), SIZE * lerpf(0.4, 1.0, come), 0.0, true).modulate.a = come
	_cue(0.5, "chime", 1.2, -6.0)
	if _is_between(0.3, 0.9):
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
		winner.grip = winner.position + Vector2(way * 84.0, -120.0)
	elif _is_between(1.0, 1.8):
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
	_go(ground - Vector2(way * 150.0, 0), 1.66, 0.24)
	if _is_between(1.86, 2.4):
		_strike(MoveData.Motion.HORN, POKE, 0.2, 0.2)
	if _time < HIT:
				return
	_land(ground, "slide_up", 0.1)
	if _time < POKE:
		# So this is what it's like.
		_rival_does(Fighter.State.READY, PetRig.Face.SCARED if _time < 1.3 else PetRig.Face.SHUT if _time < 1.96 else PetRig.Face.SCARED)
		loser.position = ground + Vector2(0, -up + 18.0)
		loser.scale *= 0.9
		loser.rotation = 0.07 * sin(_clock * 2.0)
		if _is_between(1.35, 1.95) and _once("ah"):
			_say("♪", loser.head_place() + Vector2(way * 70.0, -40.0), Style.PAPER, 0.6)
		return
	if _once("pop"):
		_hear("pop", 0.7, 0.0)
		_puffs(cloud, Color.WHITE, 12, 90.0)
		for i in 12:
			_add_effect("ray", cloud + Vector2(randf_range(-110.0, 110.0), randf_range(-90.0, 30.0)), Color.from_hsv(i / 12.0, 0.5, 1.0), 1.0, 0.6)
	_plunge(ground, _time - POKE, up - 18.0)
	_go(ground - Vector2(way * 278.0, 0), 2.4, 0.3)
	# And then it rains. Only there.
	var gray := smoothstep(2.9, 3.3, _time)
	if gray > 0.0:
		_dazed = Vector2.INF
		var over := ground + Vector2(way * 260.0 * (1.0 - gray), -262.0 + 5.0 * sin(_clock * 2.0))
		_put("rain_cloud", over, 0.92).modulate.a = gray
		_cue(3.2, "hiss", 0.5, -14.0)
		if _when(3.9, "lightning"):
			_hear("zip", 0.6, -4.0)
			_add_effect("bolt", ground + Vector2(0, -120.0), Style.SUN, 1.6, 0.25)
		_squash(1.0, 1.0 + _wobble(3.9, 0.4))
		for i in 2:
			if randf() < _delta * 22.0 * gray:
				_throw_effect("drop", over + Vector2(randf_range(-80.0, 80.0), 44.0), WATER, Vector2(0, 480.0), 0.9, 0.4)
		loser.face = PetRig.Face.CALM


## Beauty comes from within, or out of a bottle.
func makeover(ground: Vector2) -> void:
	const OPENS := 1.5
	const LOVES := 2.42
	var shut := ease(_at(0.6, 0.26), 0.5) * (1.0 - ease(_at(OPENS, 0.22), 0.5))
	_go(ground - Vector2(way * 205.0, 0), 0.1, 0.3)
	if _time > OPENS - 0.1:
		_put_on_make_up()
	if shut > 0.0:
		# Two curtains full of glitter.
		var wide := 128.0
		for side: float in [-1.0, 1.0]:
			var edge := ground.x + side * (wide + 14.0)
			var inner := lerpf(edge, ground.x - side * 4.0, shut)
			_drawings.append(func() -> void:
				var cloth := PackedVector2Array([Vector2(edge, ground.y - 268.0), Vector2(inner, ground.y - 268.0), Vector2(inner, ground.y + 12.0), Vector2(edge, ground.y + 12.0)])
				draw_colored_polygon(cloth, Color("f58ac0"))
				for i in 1 + int(absf(inner - edge) / 30.0):
					var x := edge + (inner - edge) * (i + 0.5) / (1 + int(absf(inner - edge) / 30.0))
					draw_line(Vector2(x, ground.y - 262.0), Vector2(x, ground.y + 6.0), Color("d9609f"), 7.0)
				cloth.append(cloth[0])
				draw_polyline(cloth, Style.INK, 7.0, true))
		_drawings.append(func() -> void: draw_line(ground + Vector2(-wide - 26.0, -270.0), ground + Vector2(wide + 26.0, -270.0), Style.INK, 13.0, true))
		_cue(0.6, "zip", 0.7, -8.0)
		_cue(OPENS, "zip", 0.9, -8.0)
		if randf() < _delta * 40.0:
			_add_effect("ray", ground + Vector2(randf_range(-150.0, 150.0), randf_range(-280.0, 0.0)), Color.from_hsv(randf(), 0.45, 1.0), 0.9, 0.5)
		# Busy, busy.
		var busy := float(shut > 0.95)
		for i in 3:
			var t := _time * 9.0 + i * TAU / 3.0
			_put(["brush", "lips", "needle"][i], ground + Vector2(cos(t) * 140.0, -130.0 + 110.0 * sin(t * 1.3)), 0.4 * busy, t).modulate.a = busy
		for i in 4:
			if busy > 0.0:
				_cue(0.95 + i * 0.13, ["hiss", "squeak", "scrape", "pop"][i], 1.6, -14.0)
		if _time < OPENS and _time > 0.85:
			loser.position.x += 6.0 * sin(_clock * 30.0)
	if _time < HIT:
		return
	_land(ground, "", 0.1)
	if _time < OPENS:
		return
	_cue(OPENS + 0.1, "chime", 1.3, -4.0)
	var holds := _time > 1.76
	if holds:
		_winner_does(Fighter.State.READY, PetRig.Face.CALM if _time < LOVES + 0.2 else PetRig.Face.HURT if _time < 3.3 else PetRig.Face.CALM)
		winner.grip = winner.position + Vector2(way * 82.0, -112.0)
		_in_paw("mirror", Vector2(way * 4.0, -46.0), 0.56, way * 0.1)
	if _time < LOVES:
		# Is that... me?
		_rival_does(Fighter.State.READY, PetRig.Face.CALM if _time < 1.95 else PetRig.Face.SCARED)
		loser.rotation = -way * 0.1 * _at(1.9, 0.1)
		if _time > 1.95:
			_cue(1.95, "squeak", 1.5, -8.0)
		return
	# Hello, gorgeous.
	_cue(LOVES, "whistle", 0.8, -8.0)
	_rival_does(Fighter.State.READY, PetRig.Face.SHUT if _is_between(LOVES, 2.9) or _now_and_then(3.5, 0.6) > 0.0 else PetRig.Face.CALM)
	loser.rotation = 0.12 * sin((_time - LOVES) * 5.0)
	loser.grip = loser.head_place() + Vector2(-way * 60.0, 30.0)
	if _once("heart %d" % int(_time * 1.6)):
		_say("♥", loser.head_place() + Vector2(randf_range(-80.0, 80.0), -70.0), Style.HEAVY, 0.9)
	if _time > 3.55:
		# Too gorgeous.
		var glass := winner.paw_place() + Vector2(way * 4.0, -62.0)
		_bump("mirror", glass, 0.25, "crack")
		_drawings.append(func() -> void:
			for i in 5:
				var arm := Vector2.from_angle(i * TAU / 5.0 + 0.4)
				draw_polyline(PackedVector2Array([glass, glass + arm * 13.0 + arm.orthogonal() * 4.0, glass + arm * 27.0]), Style.INK, 3.0, true))
		loser.face = PetRig.Face.SCARED if _time < 4.1 else PetRig.Face.CALM
		winner.face = PetRig.Face.SCARED if _time < 4.1 else PetRig.Face.CALM


func _put_on_make_up() -> void:
	var head := loser.get_node("Parts/Head") as Sprite2D
	if _once("make-up"):
		var wide := head.get_rect().size.x
		var wig := Sprite2D.new()
		wig.texture = load("res://art/finishers/wig.png")
		wig.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		wig.scale = Vector2.ONE * wide * 0.98 / 472.0
		wig.position = head.get_rect().get_center() + Vector2(0, -head.get_rect().size.y * 0.34)
		head.add_child(wig)
		var lips := Sprite2D.new()
		lips.texture = load("res://art/finishers/lips.png")
		lips.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var eyes := Wardrobe.eyes_of(suffering.pet.name)
		var apart := eyes[0].distance_to(eyes[1])
		lips.scale = Vector2.ONE * apart / 260.0
		lips.position = head.get_rect().position + (eyes[0] + eyes[1]) / 2.0 + Vector2(apart * 0.12, apart * 0.66)
		head.add_child(lips)
		for i in 2:
			for j in 3:
				var lash := Line2D.new()
				var from := head.get_rect().position + eyes[i] + Vector2((j - 1) * apart * 0.13, -apart * 0.2)
				lash.points = PackedVector2Array([from, from + Vector2((j - 0.6) * apart * 0.1, -apart * 0.17)])
				lash.width = 7.0
				lash.default_color = Style.INK
				lash.begin_cap_mode = Line2D.LINE_CAP_ROUND
				lash.end_cap_mode = Line2D.LINE_CAP_ROUND
				head.add_child(lash)


## Some things are better left alone.
func never_ever_after(ground: Vector2) -> void:
	const KISS := 2.28
	if _time < HIT:
		var bright := _at(0.56, HIT - 0.56)
		if _is_between(0.35, HIT):
			_winner_does(Fighter.State.READY, PetRig.Face.CALM)
			winner.grip = winner.position + Vector2(way * 86.0, -126.0 + 16.0 * sin(_time * 16.0))
			if randf() < _delta * 30.0:
				_throw_effect("ray", winner.paw_place(), Color.from_hsv(randf(), 0.45, 1.0), Vector2(way * 460.0, randf_range(-90.0, 90.0)), 0.9, 0.5)
		loser.modulate = Color.WHITE.lerp(Color(2.6, 1.8, 2.8), bright)
		_cue(0.5, "chime", 0.9, -6.0)
		return
	_land(ground, "pop", 0.3)
	loser.modulate.a = 0.0
	if _once("puff"):
		_puffs(ground + Vector2(0, -100.0), Color("ffd6f0"), 14, 90.0)
	var hop := maxf(0.0, sin(_since * 5.6) - 0.5) * 80.0 * float(_time < 1.9 or _time > 3.1)
	var pop := 1.0 + 0.5 * exp(-_since * 5.0) * cos(_since * 18.0) - exp(-_since * 14.0)
	var puckers := smoothstep(1.95, 2.15, _time) * (1.0 - smoothstep(2.5, 2.7, _time))
	# It doesn't take no for an answer.
	var closer := _at(3.85, 0.3)
	hop = lerpf(hop, 70.0 * sin(closer * PI), float(_is_between(3.7, 4.3)))
	_cue(3.85, "squeak", 0.45, -5.0)
	var frog := _stand("frog", ground + Vector2(-way * (14.0 * puckers + 66.0 * closer), 4.0 - hop), 0.68 * maxf(pop, 0.01))
	frog.scale *= Vector2(-way, 1.0 + 0.07 * puckers)
	frog.rotation = -way * 0.1 * puckers
	_cue(1.3, "squeak", 0.45, -5.0)
	if _is_between(1.4, 2.0) or _time > 3.0:
		_remembers(ground + Vector2(way * (112.0 - 66.0 * closer), -216.0 - 0.3 * hop))
	_go(ground - Vector2(way * 152.0, 0), 1.6, 0.34)
	if _time > 1.94:
		# Closer... closer... wait.
		var bend := smoothstep(1.96, KISS - 0.06, _time) * (1.0 - _at(KISS + 0.12, 0.08))
		_winner_does(Fighter.State.READY, PetRig.Face.SHUT if _time < KISS else PetRig.Face.SCARED if _time < 2.75 else PetRig.Face.HURT if _time < 3.4 else PetRig.Face.CALM)
		winner.rotation = way * 0.34 * bend
		winner.position.x = lerpf(winner.position.x, _home.x, smoothstep(KISS + 0.22, KISS + 0.5, _time))
		_cue(KISS, "screech", 1.3, -10.0)
		if closer > 0.0:
			winner.position.x -= way * 58.0 * _at(4.0, 0.2)
			winner.face = PetRig.Face.SCARED
		if _is_between(2.75, 3.6):
			_stamp_words("NO", winner.head_place() + Vector2(0, -84.0), Style.HEAVY, -0.08, false, 54)


# ---- Velvet ----

## Leftovers.
func cocoon(ground: Vector2) -> void:
	const SIZE := 0.92
	const LIFTS := 1.2
	const TAG := 2.2
	_go(ground - Vector2(way * 128.0, 0), 0.12, 0.3)
	_circle(0.42, 0.58, 3.0)
	if _time > 0.99:
		winner.position = ground - Vector2(way * 180.0, 0)
	var wound := _at(0.45, 0.52)
	var up := 74.0 * ease(_at(LIFTS, 0.35), 0.4)
	# Last week's.
	for i in 2:
		var late := ease(_at(1.25 + i * 0.12, 0.4), 0.4)
		var old := ground + Vector2(way * (150.0 + 116.0 * i) * (1.0 if _room(300.0, 60.0) > 250.0 else -1.5), -286.0 - 40.0 * i - 420.0 * (1.0 - late))
		if late > 0.0:
			_floor_drawings.append(func() -> void: _floor.draw_line(old + Vector2(0, -900.0), old + Vector2(0, -70.0), Color("c9c4dc"), 4.0, true))
			var shown := _put("cocoon", old, 0.52 - 0.06 * i, 0.05 * sin(_clock * 1.3 + i), true, i + 1)
			shown.modulate = Color(0.72, 0.7, 0.84)
	if _time < HIT:
		for i in 3:
			_cue(0.45 + i * 0.18, "whoosh", 1.2 + 0.2 * i, -10.0)
		_rival_does(Fighter.State.STUNNED if wound > 0.0 else Fighter.State.READY, PetRig.Face.SCARED)
		loser.is_frozen = wound > 0.25
		_squash(1.0 - 0.16 * wound, 1.0)
		for i in int(wound * 12.0):
			var wide := 74.0 - 1.5 * i + 7.0 * sin(i * 1.9)
			var strand := PackedVector2Array()
			for j in 9:
				strand.append(ground + Vector2(lerpf(-wide, wide, j / 8.0), 2.0 - i * 13.0 + 20.0 * sin(j / 8.0 * PI) - 10.0 * (i % 2) * (j / 4.0 - 1.0)))
			_line(strand, SILK if i % 2 else SILK.darkened(0.12), 10.0)
		if wound > 0.0:
			_string(winner.paw_place(), ground + Vector2(0, -20.0 - 150.0 * wound), SILK, 4.0)
		return
	_land(ground, "zip", 0.3)
	loser.modulate.a = 0.0
	var swing := 0.1 * sin((_time - LIFTS) * 3.2) * exp(-maxf(0.0, _time - LIFTS) * 0.5) * _at(LIFTS, 0.2) + _wobble(TAG, 0.08)
	var hook := ground + Vector2(0, -900.0)
	var middle := ground + Vector2(sin(swing) * -240.0, 6.0 - _bottom("cocoon") * SIZE - up)
	_cue(LIFTS, "slide_up", 0.9, -8.0)
	if up > 0.0:
		_string(hook, middle + Vector2(0, _top("cocoon") * SIZE + 8.0), SILK, 5.0)
	_put("cocoon", middle, SIZE, swing + 0.05 * sin(_clock * 30.0) * float(_time < 1.18))
	# A slit to look out of.
	var slit := middle + Vector2(-way * 6.0, -46.0).rotated(swing)
	_drawings.append(func() -> void:
		draw_set_transform(slit, swing, Vector2(1.0, 0.42))
		draw_circle(Vector2.ZERO, 60.0, Style.INK)
		draw_set_transform(Vector2.ZERO))
	if fmod(_time, 1.7) > 0.12:
		var look := Vector2(-way * 0.42, 0.0) if _time < 1.5 or _is_between(1.95, 2.1) else Vector2(0, 0.36) if _is_between(TAG, 2.9) else Vector2(way * 0.4, 0.0) if fmod(_time, 2.4) < 1.0 else Vector2(-way * 0.3, 0.1)
		var eyes: Array[Vector2] = [slit + Vector2(-23.0, 0).rotated(swing), slit + Vector2(23.0, 0).rotated(swing)]
		_draw_eyes(eyes, 17.0, look)
	if _is_between(1.0, 2.9):
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
	if _is_between(1.92, 2.45):
		winner.position.x += way * 30.0 * smoothstep(1.92, 2.0, _time)
		winner.grip = middle + Vector2(-way * 60.0, 26.0)
	if _time > 1.92:
		var hung := _at(2.02, 0.18)
		var tag := middle + Vector2(way * 10.0, 78.0).rotated(swing)
		if hung >= 1.0:
			_string(middle + Vector2(-way * 20.0, 26.0), tag + Vector2(-way * 30.0, -16.0), Color("e8433f"), 3.0)
			_cue(TAG, "chime", 0.8, -8.0)
		_sign("Tuesday", (winner.paw_place() + Vector2(0, -10.0)).lerp(tag, hung), 26, 0.07 + swing + _wobble(TAG, 0.2))


## Round the world.
func yo_yo(ground: Vector2) -> void:
	const SIZE := 0.68
	const WORLD := 1.62
	const SLEEP := 2.2
	const SNAP := 2.78
	var stand := ground - Vector2(way * 255.0, 0)
	_go(stand, 0.05, 0.3)
	# The stage is hers, and so is the light.
	var lit := _at(0.4, 0.15)
	_oval(stand + Vector2(way * 60.0, 4.0), 210.0 * lit, Color(0.96, 0.9, 1.0, 0.3), Color(1, 1, 1, 0), 0.16)
	_floor_drawings.append(func() -> void:
		_floor.draw_colored_polygon(PackedVector2Array([stand + Vector2(way * 20.0, -760.0), stand + Vector2(way * 100.0, -760.0), stand + Vector2(way * 270.0, 8.0), stand + Vector2(-way * 150.0, 8.0)]), Color(0.96, 0.9, 1.0, 0.24 * lit)))
	var hand := winner.position + Vector2(way * 134.0, -142.0)
	var middle := ground + Vector2(0, -MIDDLE)
	if _time > SNAP:
		_winner_does(Fighter.State.READY if _time < 3.3 else Fighter.State.WON, PetRig.Face.CALM if _time < 3.3 else PetRig.Face.OWN)
	else:
		_winner_does(Fighter.State.READY, PetRig.Face.CALM if _time < WORLD else PetRig.Face.ROAR if _time < SLEEP else PetRig.Face.SHUT)
		if _time > 0.45:
			winner.grip = hand + Vector2(0, 24.0 * sin(_at(HIT, 0.6) * TAU))
	if _time < HIT:
		var hooked := _at(0.58, 0.16)
		if hooked > 0.0:
			_string(winner.paw_place(), winner.paw_place().lerp(middle, hooked), SILK, 4.0, 18.0 * (1.0 - _at(0.74, 0.1)))
			_cue(0.58, "whoosh", 1.4, -8.0)
		if _time > 0.78:
			# Wound up, tight.
			var reel := ease(_at(0.78, HIT - 0.78), 1.6)
			_rival_does(Fighter.State.STUNNED, PetRig.Face.SCARED)
			_hold_loser(middle.lerp(hand + Vector2(way * 20.0, 34.0), reel), way * reel * TAU, lerpf(1.0, SIZE, reel))
		return
	_land(hand, "whoosh", 0.2)
	var at := hand
	var spin := _since * 26.0
	if _time < WORLD:
		# Down, and up again.
		at = hand + Vector2(way * 20.0, 34.0 + (hand.y * -1.0 + ground.y - 92.0) * sin(_at(HIT, WORLD - HIT) * PI))
		_cue(HIT, "slide_down", 1.3, -8.0)
		_cue(1.3, "slide_up", 1.3, -8.0)
	elif _time < SLEEP:
		var turn := smoothstep(0.0, 1.0, _at(WORLD, SLEEP - WORLD)) * TAU
		at = hand + Vector2(way * sin(turn + 0.001) * 175.0, cos(turn) * -34.0 - (1.0 - cos(turn)) * 74.0 + 68.0 * float(turn < 0.01))
		at = hand + Vector2(way * 20.0, 34.0).rotated(-way * turn) * lerpf(1.0, 5.2, sin(turn / 2.0))
		winner.z_index = 1 # It goes round behind.
		_cue(WORLD + 0.1, "whoosh", 0.8, -4.0)
	elif _time < SNAP:
		at = Vector2(hand.x + way * 20.0, lerpf(hand.y + 34.0, ground.y - 52.0, ease(_at(SLEEP, 0.14), 0.5)))
		at.x += way * 26.0
		at.x += 2.5 * sin(_clock * 60.0)
		if _time > SLEEP + 0.14 and randf() < _delta * 30.0:
			_add_effect("dust", Vector2(at.x, ground.y), Color("e8dcc8"), 0.5, 0.3)
		_cue(SLEEP + 0.14, "zip", 0.7, -8.0)
	if _time < SNAP:
		_rival_does(Fighter.State.STUNNED, PetRig.Face.SCARED if _time < SLEEP else PetRig.Face.HURT)
		_string(winner.paw_place(), at, SILK, 4.0)
		_hold_loser(at, way * spin, SIZE)
		return
	# Walkies.
	_cue(SNAP, "boing", 1.8, -4.0)
	var from := Vector2(hand.x + way * 46.0, ground.y - 52.0)
	var to := Vector2(_in_view(ground.x + way * 200.0, 170.0), ground.y - 66.0)
	var rolls := ease(_at(SNAP, 0.95), 0.45)
	var stop := way * roundf((spin + 9.0) / TAU) * TAU
	loser.scale *= SIZE
	_rival_does(Fighter.State.DIZZY, PetRig.Face.HURT)
	if rolls < 1.0:
		loser.scale /= SIZE
		_hold_loser(from.lerp(to, rolls), way * (SNAP - HIT) * 26.0 + (stop - way * (SNAP - HIT) * 26.0) * 0.0 + way * rolls * 15.0, lerpf(SIZE, 0.9, rolls))
		return
	loser.scale *= 0.9 / SIZE
	loser.position = Vector2(to.x, ground.y)
	_dazed = loser.head_place() + Vector2(0, -70.0)
	_string(loser.position + Vector2(-way * 20.0, -40.0), loser.position + Vector2(-way * 130.0, 4.0), SILK, 4.0, 14.0)


## Something for over the sofa.
func wall_decoration(ground: Vector2) -> void:
	const SIZE := 1.46
	const TURNS := 1.82
	const FRAMES := 2.32
	const SLIPS := 3.3
	var middle := ground + Vector2(way * 12.0, -206.0)
	var spun := ease(_at(0.3, 0.4), 0.4)
	var give := 0.2 * exp(-_since * 3.4) * cos(_since * 19.0) if _since > 0.0 else 0.0
	_put("big_web", middle, SIZE * maxf(0.01, spun) * (1.0 - give), 0.02 * sin(_clock * 1.8), true)
	_cue(0.32, "zip", 1.3, -10.0)
	_go(ground - Vector2(way * 120.0, 0), 0.42, 0.26)
	if _is_between(0.66, 1.3):
		_strike(MoveData.Motion.SCOOP, 0.86, 0.2, 0.3)
	_go(ground - Vector2(way * 230.0, 0), 1.2, 0.26)
	var t := _at(0.86, HIT - 0.86)
	if t <= 0.0:
		return
	var turned := smoothstep(TURNS, TURNS + 0.22, _time)
	var tilt := PI * (1.0 - turned) if _time > HIT else PI * t
	if _time < HIT:
		_rival_does(Fighter.State.STUNNED, PetRig.Face.SCARED)
		_hold_loser((ground + Vector2(0, -MIDDLE)).lerp(middle, t), PI * t)
		return
	_land(middle + Vector2(0, 90.0), "boing", 0.5)
	# It gives way, and springs back. Arms and legs everywhere.
	_rival_does(Fighter.State.WON, PetRig.Face.HURT if _time < 1.5 else PetRig.Face.SCARED if _time < 2.5 else PetRig.Face.CALM)
	loser.is_frozen = _time > 1.03
	var slip := _at(SLIPS, 0.1) * (0.3 + _wobble(SLIPS, 0.2, 16.0, 3.0))
	_hold_loser(middle + Vector2(0, 6.0 * _wobble(HIT, 1.0)), tilt + way * slip * 0.4, 0.94 * (1.0 - 1.4 * give))
	if _is_between(1.46, TURNS):
		# Something's not right.
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
		winner.rotation = way * 0.2 * smoothstep(1.46, 1.6, _time)
	_go(ground - Vector2(way * 170.0, 0), TURNS - 0.14, 0.12)
	if _is_between(TURNS - 0.04, TURNS + 0.3):
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
		winner.grip = middle + Vector2(-way * 60.0, 40.0 - 60.0 * turned)
		_cue(TURNS, "squeak", 0.7, -8.0)
	if _time > 2.12:
		var hung := _at(FRAMES - 0.14, 0.14)
		var face := loser.head_place()
		var frame := _put("portrait", (winner.paw_place() + Vector2(way * 20.0, -30.0)).lerp(face + Vector2(0, 6.0), hung), 0.86, way * slip + _wobble(FRAMES, 0.06))
		if _is_between(2.12, FRAMES + 0.12):
			_winner_does(Fighter.State.READY, PetRig.Face.CALM)
			winner.grip = middle + Vector2(-way * 80.0, 26.0)
		if hung >= 1.0:
			_bump("framed", face, 0.2, "block")
		if _time > SLIPS:
			# One corner comes loose.
			_bump("slips", face, 0.2, "squeak")
			frame.position += Vector2(way * 8.0, 20.0) * _at(SLIPS, 0.1)
