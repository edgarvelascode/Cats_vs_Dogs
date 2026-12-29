class_name VisitorShow
extends FinisherShow
## The finishers of the holiday visitors.

const SNOT := Color("b9e07a")
const WATER := Color("6cc0f0")


# ---- Sniffles ----

## The rival catches it, and takes off like a leaky balloon.
func contagious(ground: Vector2) -> void:
	const SNEEZES: Array[float] = [1.4, 1.72]
	const OFF := 2.0
	const FLIGHT := 0.9
	_go(ground - Vector2(way * 225.0, 0), 0.05, 0.25)
	if _time < 1.2:
		# Ah... ah...
		var breath := smoothstep(0.35, 0.72, _time) * (1.0 - _at(0.78, 0.05))
		_winner_does(Fighter.State.READY, PetRig.Face.SHUT if _time < 0.78 else PetRig.Face.ROAR)
		winner.rotation = -way * 0.3 * breath + way * 0.24 * _at(0.78, 0.05) * (1.0 - _at(0.95, 0.2))
		winner.scale *= Vector2(1.0 + 0.1 * breath, 1.0 + 0.08 * breath)
		_cue(0.78, "hiss", 1.3, -2.0)
		if _is_between(0.78, 1.02):
			for i in 3:
				_throw_effect("puff", winner.mouth_place(), SNOT, Vector2(way * randf_range(420.0, 900.0), randf_range(-140.0, 120.0)), randf_range(1.2, 2.2), 0.4)
	elif _time < OFF + FLIGHT:
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
	else:
		# Much better.
		_winner_does(Fighter.State.READY, PetRig.Face.SHUT if _time < 3.6 else PetRig.Face.CALM)
		winner.grip = winner.mouth_place() + Vector2(way * 4.0, 0) if _time < 3.6 else winner.position + Vector2(way * 60.0, -60.0)
		_in_paw("sniffles/tissue", Vector2(way * 4.0, -2.0), 0.42 + 0.06 * absf(sin(_clock * 20.0)) * float(_time < 3.5))
		_cue(3.0, "horn", 1.7, -8.0)
	if _time < HIT:
		return
	_land(ground, "", 0.3)
	var sick := _at(HIT, 0.3)
	loser.modulate = Color.WHITE.lerp(Color(0.8, 1.12, 0.62), sick)
	if _time < OFF:
		var due := SNEEZES[0] if _time < SNEEZES[0] + 0.14 else SNEEZES[1] if _time < SNEEZES[1] + 0.12 else OFF
		var hard := 0.55 if due == SNEEZES[0] else 1.0 if due == SNEEZES[1] else 1.3
		var breath := _at(due - 0.22, 0.2) * (1.0 - _at(due, 0.03))
		var out := _at(due, 0.03) * (1.0 - _at(due + 0.03, 0.12))
		_rival_does(Fighter.State.READY, PetRig.Face.HURT if out > 0.0 or _time < 1.15 else PetRig.Face.SHUT if breath > 0.1 else PetRig.Face.SCARED)
		loser.rotation = way * 0.3 * hard * breath - way * 0.5 * hard * out
		loser.position.x += way * 30.0 * hard * out
		_squash(1.0 + 0.24 * hard * breath, 1.0 + 0.16 * hard * breath - 0.1 * out)
		if _time > due and _once("sneeze %.1f" % due):
			_hear("hiss", 1.7 - 0.4 * hard, -8.0 + 6.0 * hard)
			boom.emit(ground, 0.25 * hard, false)
			for i in int(16 * hard):
				_throw_effect("drop", loser.mouth_place(), SNOT, Vector2(-way * randf_range(160.0, 620.0) * hard, randf_range(-260.0, 60.0)), randf_range(0.7, 1.4), 0.5)
		return
	var t := _at(OFF, FLIGHT)
	_bump("off", ground, 0.5, "hiss")
	_cue(OFF + 0.05, "slide_up", 1.3, -4.0)
	_cue(OFF + 0.5, "slide_down", 1.3, -4.0)
	if t < 1.0:
		_rival_does(Fighter.State.STUNNED, PetRig.Face.SCARED)
		# Straight up first, so as not to fly through Sniffles.
		var aside := 200.0 * smoothstep(0.12, 0.3, t) * (1.0 - 0.8 * smoothstep(0.5, 0.7, t))
		var loops := Vector2(sin(t * PI * 3.0) * aside * -way, -300.0 * sin(pow(t, 0.55) * PI) - 50.0 * sin(t * PI * 5.0) * sin(t * PI))
		_hold_loser(ground + Vector2(0, -MIDDLE) + loops, t * TAU * 3.0 * way, 1.2 - 0.4 * t)
		_add_effect("puff", loser.position, SNOT, 1.3, 0.5)
		return
	_bump("down", ground, 0.6)
	_rival_does(Fighter.State.DIZZY, PetRig.Face.HURT)
	_squash(1.05, 0.5 + 0.02 * sin(_clock * 5.0))
	_dazed = loser.head_place() + Vector2(0, -56.0)
	if _time > 3.5:
		# Bless you, too.
		var breath := _at(3.5, 0.2) * (1.0 - _at(3.72, 0.04))
		_squash(1.0, 1.0 + 0.5 * breath)
		loser.face = PetRig.Face.SHUT if _time < 3.72 else PetRig.Face.ROAR if _time < 3.95 else PetRig.Face.HURT
		_cue(3.72, "hiss", 1.6, -4.0)
		if _is_between(3.72, 3.84):
			_throw_effect("puff", loser.mouth_place(), SNOT, Vector2(-way * randf_range(380.0, 620.0), randf_range(-160.0, -20.0)), randf_range(1.2, 1.9), 0.45)
		if _time > 3.8:
			_cheers_at = 100.0
			_winner_does(Fighter.State.READY, PetRig.Face.SCARED if _time < 4.4 else PetRig.Face.HURT)


## The thermometer goes all the way up.
func say_aah(ground: Vector2) -> void:
	const POP := 2.4
	const COUGH := 2.95
	const SIZE := 0.8
	const LONG := 98.0
	_go(ground - Vector2(way * 226.0, 0), 0.1, 0.3)
	var hot := _at(1.12, POP - 1.12)
	var mouth := loser.mouth_place() + Vector2(way * 12.0, 0)
	if _time < POP:
		# The bulb goes in the mouth. Sniffles has the other end.
		var into := smoothstep(0.62, HIT, _time)
		var turn := -way * (PI / 2.0 - 0.18)
		var far := Vector2(-way * (LONG * SIZE + 60.0 * (1.0 - into)), 15.0)
		var shiver := Vector2(0, sin(_clock * 50.0) * 4.0 * hot)
		_put("thermometer", mouth + far + shiver, SIZE * ease(_at(0.3, 0.15), 0.4), turn)
		_winner_does(Fighter.State.READY, PetRig.Face.CALM if hot < 0.55 else PetRig.Face.SCARED)
		if _time > 0.3:
			winner.grip = mouth + far + shiver + Vector2(-way * LONG * SIZE * 0.86, -8.0)
	if _time < HIT:
		loser.face = PetRig.Face.CALM if _time < 0.62 else PetRig.Face.SCARED
		return
	_bump("in", mouth, 0.1, "block")
	if _time < POP:
		_rival_does(Fighter.State.GUARD if hot < 0.3 else Fighter.State.STUNNED, PetRig.Face.CALM if hot < 0.3 else PetRig.Face.SCARED if hot < 0.7 else PetRig.Face.HURT)
		loser.rotation = 0.0
		loser.modulate = Color.WHITE.lerp(Color(1.3, 0.34, 0.26), hot)
		_squash(1.0 + 0.34 * hot + 0.03 * sin(_clock * 40.0) * hot, 1.0 + 0.16 * hot)
		loser.position.x += sin(_clock * 46.0) * 5.0 * hot
		var marks: Array[String] = ["99°", "140°", "212°"]
		var step := mini(2, int(hot * 3.0))
		_stamp_words(marks[step], ground + Vector2(way * 40.0, -236.0 - 30.0 * hot), Style.SUN.lerp(Style.HEAVY, step / 2.0), way * 0.05, false, 44 + 12 * step)
		for i in 5:
			_cue(1.2 + i * 0.24, "whistle", 0.7 + 0.18 * i, -16.0 + 2.5 * i)
		if hot > 0.45:
			# Whistles like a kettle, out of both ears.
			for side: float in [-1.0, 1.0]:
				_throw_effect("puff", loser.head_place() + Vector2(side * 66.0, -20.0), Color("fff6e3"), Vector2(side * 260.0, -80.0), randf_range(0.8, 1.7), 0.35)
		return
	_land(ground, "crack", 0.9)
	if _once("glass"):
		_splash(mouth, Color("e8433f"), 14, 70.0)
		for i in 10:
			_throw_effect("shard", mouth, Color("e6f2ff"), Vector2(randf_range(-420.0, 420.0), randf_range(-420.0, -40.0)), 1.1, 0.6)
	if _time < 3.3:
		_winner_does(Fighter.State.GUARD if _time < POP + 0.4 else Fighter.State.READY, PetRig.Face.HURT if _time < POP + 0.4 else PetRig.Face.CALM)
	# All the air is out.
	var out := _time - POP
	_rival_does(Fighter.State.DIZZY, PetRig.Face.HURT if _time < COUGH + 0.3 else PetRig.Face.CALM)
	loser.modulate = Color(1.3, 0.34, 0.26).lerp(Color(1.05, 0.84, 0.82), _at(POP, 0.6))
	_squash(0.86 + 0.4 * exp(-out * 5.0) * cos(out * 24.0), 0.8 + 0.3 * exp(-out * 5.0) * sin(out * 24.0))
	var spat := _at(COUGH, 0.4)
	if spat > 0.0:
		# And one more thing.
		_cue(COUGH, "pop", 1.2, -2.0)
		_dot(_arc(loser.mouth_place(), ground + Vector2(-way * 120.0, -6.0), spat, 70.0), 13.0, Color("e8433f"))
		_cue(COUGH + 0.4, "chime", 1.8, -12.0)
		loser.rotation = -way * 0.16 * (1.0 - spat)


## Crumpled up in a tissue, and thrown away. Nearly.
func wastebasket(ground: Vector2) -> void:
	const THROWN := 1.42
	const RIM := 1.88
	const IN := 2.36
	const BIN := 0.72
	var middle := _home.lerp(ground, 0.62) + Vector2(way * 40.0, 4.0)
	var top := middle + Vector2(0, -_height("tissue_box") * BIN)
	var wrapped := ease(_at(0.62, HIT - 0.62), 0.5)
	var paw := winner.paw_place() + Vector2(way * 26.0, -36.0)
	# Off to the side with it, for a proper throw.
	var shot := ground - Vector2(way * 330.0, 0)
	_go(ground - Vector2(way * 120.0, 0), 0.2, 0.36)
	_go(shot, 1.04, 0.3)
	var ball := ground + Vector2(0, -84.0)
	var size := lerpf(0.4, 1.0, wrapped) * (1.0 + 0.09 * sin(_clock * 44.0) * float(_time < 1.04))
	var turn := 0.0
	var bin_turn := 0.0
	if _time > 1.0:
		var held := _at(HIT, 0.12)
		ball = ball.lerp(paw, held)
		size *= lerpf(1.0, 0.6, held)
	if _is_between(0.56, 1.0):
		_winner_does(Fighter.State.READY, PetRig.Face.ROAR)
		winner.grip = ball + Vector2(-way * 60.0, 20.0 * sin(_clock * 40.0))
	elif _is_between(1.0, THROWN):
		winner.grip = winner.position + Vector2(way * lerpf(50.0, -26.0, _at(1.2, 0.14)), -130.0 - 40.0 * _at(1.2, 0.14))
	elif _is_between(THROWN, 1.62):
		_strike(MoveData.Motion.THROW, THROWN)
	elif _time < IN + 0.05 and _time > 1.6:
		# Nothing but... net?
		_winner_does(Fighter.State.READY, PetRig.Face.CALM if _time < RIM else PetRig.Face.SCARED)
		winner.position.y -= 30.0 * sin(_at(1.6, 0.22) * PI)
		winner.is_frozen = _time > RIM
		winner.grip = winner.position + Vector2(-way * 40.0, -210.0)
	elif _time > IN:
		_winner_does(Fighter.State.WON)
	for i in 3:
		_cue(0.62 + i * 0.12, "scrape", 1.7 + 0.15 * i, -10.0)
	_cue(THROWN, "slide_up", 1.4, -8.0)
	if _time > THROWN:
		var from := shot + Vector2(way * 60.0, -170.0)
		var t := _at(THROWN, RIM - THROWN)
		ball = _arc(from, top + Vector2(way * 56.0, -26.0), t, 130.0)
		turn = (_time - THROWN) * 9.0 * way
	if _time > RIM:
		# Round and round the rim.
		_bump("rim", ball, 0.2, "clang")
		var t := _at(RIM, IN - RIM)
		var angle := t * TAU * 1.5
		ball = top + Vector2(way * cos(angle) * 56.0 * (1.0 - 0.4 * t), sin(angle) * 9.0 - 26.0)
		bin_turn = 0.09 * sin((_time - RIM) * 22.0) * (1.0 - t)
	if _time > 1.12:
		_stand("tissue_box", middle - Vector2(0, _drop(1.42, 0.3)), BIN).rotation = bin_turn + _wobble(IN, 0.1)
	if _time > 1.42:
		_bump("bin", middle, 0.2)
	if _time < HIT:
		if wrapped > 0.6:
			loser.modulate.a = 0.0
		_squash(1.0 - 0.3 * wrapped, 1.0 - 0.3 * wrapped)
	elif _time < IN + 0.18:
		loser.modulate.a = 0.0
	if _time < IN:
		if wrapped > 0.0:
			_put("tissue_ball", ball, size, turn)
		if _time > HIT:
			_land(ground, "", 0.1)
		return
	_bump("goal", top, 0.4, "thump")
	_cue(IN + 0.05, "chime", 1.3, -6.0)
	# Comes up for air, with a hat.
	_sit_in(middle.x, top.y + 10.0, 1.16 * ease(_at(IN + 0.18, 0.2), 0.4), 0.7)
	_show_tail(loser, false)
	_rival_does(Fighter.State.READY, PetRig.Face.HURT if _time < 2.9 else PetRig.Face.CALM)
	_put("tissue_ball", loser.head_place() + Vector2(4.0 * sin(_clock * 3.4), -46.0), 0.34, sin(_clock * 3.4) * 0.12)


# ---- Flurry ----

## With the carrot and everything.
func snowman(ground: Vector2) -> void:
	const BALLS: Array[float] = [0.6, 0.8, 1.0]
	const NOSE := 1.46
	const HAT := 1.96
	const SNEEZE := 2.52
	var grow := 0.0
	for i in BALLS.size():
		var t := _at(BALLS[i] - 0.17, 0.17)
		if t > 0.0 and t < 1.0:
			_put("flurry/snowball", _arc(winner.paw_place(), ground + Vector2(0, -60.0 - i * 30.0), t, 60.0), 0.32 + 0.1 * i, t * 7.0, false, i)
		if t >= 1.0:
			_bump("ball %d" % i, ground + Vector2(0, -80.0), 0.2, "thump")
			if _once("snow %d" % i):
				_puffs(ground + Vector2(0, -80.0), Color.WHITE, 6, 70.0)
		grow += ease(_at(BALLS[i], 0.1), 0.4) / 3.0
	if _time < 1.2:
		_strike(MoveData.Motion.THROW, 0.42 + 0.2 * clampf(floorf((_time - 0.4) / 0.2 + 0.5), 0.0, 2.0), 0.12, 0.1)
	if grow <= 0.0:
		return
	var sneeze := _at(SNEEZE, 0.05) * (1.0 - _at(SNEEZE + 0.05, 0.22))
	var breath := _at(SNEEZE - 0.3, 0.26) * (1.0 - _at(SNEEZE, 0.04))
	var shiver := sin(_clock * 42.0) * 2.5 * float(_is_between(HAT + 0.1, SNEEZE - 0.3))
	var body := ground + Vector2(shiver, 8.0)
	loser.scale *= 0.86
	loser.position = body + Vector2(0, _head_high * 0.86 - lerpf(_head_high, 214.0, grow))
	loser.rotation = way * 0.16 * breath - way * 0.2 * sneeze
	_stand("snow_body", body, 0.66 * (0.35 + 0.65 * grow) * (1.0 + _wobble(HIT, 0.07)))
	_bury_below(body.y - 60.0 * grow)
	if _time < HIT:
		return
	_land(ground, "", 0.5)
	_rival_does(Fighter.State.STUNNED if _time < 1.3 else Fighter.State.READY, PetRig.Face.HURT if _time < 1.3 or sneeze > 0.0 else PetRig.Face.SHUT if breath > 0.0 else PetRig.Face.CALM if _time < 3.3 else PetRig.Face.SCARED if _now_and_then(3.3, 1.0) > 0.0 else PetRig.Face.CALM)
	loser.is_frozen = _time > 1.5 and breath + sneeze <= 0.0 and _time < 2.9
	# He does the finishing touches himself.
	_go(ground - Vector2(way * 172.0, 0), 1.06, 0.26)
	_go(ground - Vector2(way * 232.0, 0), 2.1, 0.24)
	var face := loser.mouth_place() + Vector2(way * 4.0, -20.0)
	if _is_between(1.18, HAT + 0.1):
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
		winner.grip = (winner.position + Vector2(way * 60.0, -130.0)).lerp(face - Vector2(way * 40.0, 0), _at(NOSE - 0.12, 0.12) * (1.0 - _at(NOSE + 0.05, 0.14)))
		if _time > 1.66:
			winner.grip = winner.position + Vector2(way * 40.0, -190.0)
	elif _is_between(2.0, 2.9):
		_winner_does(Fighter.State.READY, PetRig.Face.CALM if _time < SNEEZE + 0.12 else PetRig.Face.SCARED)
	var flies := _at(SNEEZE, 0.14)
	var carrot := winner.paw_place() + Vector2(way * 10.0, -4.0) if _time < NOSE else face
	if flies > 0.0:
		carrot = _arc(face, winner.mouth_place() + Vector2(way * 16.0, -20.0), flies, 30.0)
	if _time > 1.16:
		# The point looks away from whose nose it is.
		var nose := _put("carrot", carrot + Vector2(-way * 26.0 * (1.0 - 2.0 * float(flies >= 1.0)), 0), 0.38, 0.0)
		nose.scale.x *= -way if flies < 1.0 else way
		nose.rotation = flies * TAU * float(flies < 1.0)
	if _time > NOSE:
		_bump("nose", face, 0.1, "squeak")
	if _time > 1.62:
		var put := _at(HAT - 0.2, 0.2)
		var crown := loser.head_place() + Vector2(4.0, -86.0 - 40.0 * sin(_at(SNEEZE, 0.3) * PI))
		_put("top_hat", _arc(winner.paw_place() + Vector2(way * 10.0, -30.0), crown, put, 50.0), 0.6, way * 0.1 * put + loser.rotation)
		if put >= 1.0:
			_bump("hat", crown, 0.1, "thump")
	if _time > SNEEZE:
		if _once("achoo"):
			_hear("hiss", 1.4, 0.0)
			boom.emit(ground, 0.3, false)
			for i in 14:
				_throw_effect("puff", face, Color.WHITE, Vector2(-way * randf_range(100.0, 560.0), randf_range(-160.0, 100.0)), randf_range(0.9, 1.7), 0.5)
		_cue(SNEEZE + 0.14, "pop", 1.2)


## A boot, first.
func ice_fishing(ground: Vector2) -> void:
	const BOOT := 1.5
	const FISH := 2.22
	const LAKE := Color("2f6fa8")
	_winner_does(Fighter.State.READY, PetRig.Face.CALM)
	_go(ground - Vector2(way * 300.0, 0), 0.05, 0.3)
	_oval(ground + Vector2(0, 4), 100.0 * ease(_at(0.62, 0.3), 0.4), LAKE, Color("eafaff"))
	if _time > 0.6:
		_bump("cracks", ground, 0.2, "crack")
	var pull := maxf(sin(_at(BOOT - 0.12, 0.36) * PI), _at(FISH - 0.16, 0.24))
	winner.grip = winner.position + Vector2(way * (70.0 - 16.0 * pull), -84.0 - 26.0 * pull)
	var hand := winner.paw_place()
	if _time < HIT:
		loser.face = PetRig.Face.CALM if _time < 0.66 else PetRig.Face.SCARED
		if _time > 0.8:
			# Hangs there for a moment, as one does.
			var drop := _at(0.88, 0.12)
			loser.position.y += 250.0 * drop * drop
			_bury_below(ground.y + 8.0)
		return
	_land(ground, "splash", 0.5)
	if _once("in"):
		_splash(ground, WATER, 14, 50.0)
	var tip := hand.lerp(ground, 0.62) + Vector2(0, -170.0 + 30.0 * pull)
	var hook := ground + Vector2(0, -6.0 + 5.0 * sin(_clock * 9.0))
	loser.modulate.a = 0.0
	if _is_between(BOOT, BOOT + 0.6):
		var up := _at(BOOT, 0.2)
		var away := _at(BOOT + 0.28, 0.3)
		hook = ground + Vector2(0, -130.0 * up * (1.0 - away))
		_put("old_boot", hook + Vector2(way * 230.0 * away, 40.0 - sin(away * PI) * 160.0), 0.5, way * away * 9.0 + 0.3)
		if _time < BOOT + 0.5:
			winner.face = PetRig.Face.HURT
		if _once("boot"):
			_hear("splash", 1.4, -8.0)
			_hear("sad_trombone", 1.5, -10.0)
			_splash(ground, WATER, 8, 40.0)
	if _time > FISH:
		var up := ease(_at(FISH, 0.3), 0.4)
		if _once("fish"):
			_hear("splash", 0.9, -2.0)
			boom.emit(ground, 0.4, false)
			_splash(ground, WATER, 14, 50.0)
		loser.modulate = Color(0.68, 0.88, 1.15)
		_rival_does(Fighter.State.STUNNED, PetRig.Face.SCARED if _time < 3.0 else PetRig.Face.HURT if _now_and_then(3.2, 0.7) > 0.0 else PetRig.Face.CALM)
		var swing := sin((_time - FISH) * 5.0) * 0.2 * exp(-(_time - FISH) * 0.5) + 0.03 * sin(_clock * 2.0)
		hook = ground + Vector2(sin(swing) * -60.0, -262.0 * up)
		tip = Vector2(lerpf(tip.x, hook.x, 0.92 * up), minf(tip.y, hook.y - 70.0))
		# Hung up by the feet.
		loser.rotation = PI + swing
		loser.position = hook + Vector2(0, 8.0)
		_squash(1.0, maxf(0.05, up))
		if randf() < _delta * 9.0:
			_add_effect("drop", hook + Vector2(randf_range(-40.0, 40.0), 190.0), WATER, 0.8, 0.4)
		if _time > 2.75:
			var board := winner.position + Vector2(-way * 92.0, -190.0 + 60.0 * (1.0 - ease(_at(2.75, 0.14), 0.4)))
			_line(PackedVector2Array([winner.position + Vector2(-way * 60.0, -66.0), board]), Color("c98d55"), 6.0)
			_dot(winner.position + Vector2(-way * 60.0, -72.0), 13.0, acting.pet.color.lightened(0.5))
			_sign("Too small.", board, 28, -way * 0.08)
			_cue(2.75, "pop", 0.9, -8.0)
	_line(PackedVector2Array([tip, hook]), Color("f2f0fa"), 2.0)
	var rod := PackedVector2Array()
	for i in 9:
		var t := i / 8.0
		rod.append((hand - Vector2(way * 20.0, -22.0)).lerp(tip, t) + Vector2(0, -34.0 * sin(t * PI)))
	_line(rod, Color("c98d55"), 6.0)


## Right on the button.
func curling(ground: Vector2) -> void:
	const STOPS := 1.86
	const SECOND := 2.3
	var house := Vector2(_in_view(ground.x + way * 130.0, 250.0), ground.y + 14.0)
	var rings: Array = [[138.0, Color("5fa8e8")], [102.0, Color.WHITE], [64.0, Color("e8433f")], [27.0, Color.WHITE]]
	for ring: Array in rings:
		_oval(house, ring[0] * ease(_at(0.35, 0.3), 0.4), ring[1])
	var slide := 1.0 - pow(1.0 - _at(HIT, STOPS - HIT), 2.4)
	var stone := (_home + Vector2(way * 90.0, 0)).lerp(ground, pow(_at(0.62, HIT - 0.62), 2.0))
	if _time > HIT:
		stone = ground.lerp(house - Vector2(0, 10.0), slide)
	var turn := _since * (1.0 - slide) * 9.0
	var hit := maxf(0.0, _time - SECOND)
	if hit > 0.0:
		# As far as the fence, still sitting on it.
		var fence := _in_view(house.x + way * 600.0, 170.0)
		stone.x += way * minf(700.0 * hit * hit + 160.0 * hit, maxf(0.0, (fence - house.x) * way))
		if is_equal_approx(stone.x, fence):
			_bump("fence", stone, 0.7, "block")
	# He gives it a push, and sweeps in front of it.
	if _time < 0.62:
		_go(_home - Vector2(way * 10.0, 0), 0.1, 0.2)
		_strike(MoveData.Motion.SHOVE, 0.6, 0.3)
	elif _time < STOPS:
		_winner_does(Fighter.State.READY, PetRig.Face.ROAR if _time < 1.2 else PetRig.Face.CALM)
		winner.position.x = lerpf(_home.x, ground.x - way * 60.0, _at(0.62, 0.9))
		acting.speed = way * 0.5
		winner.grip = winner.position + Vector2(way * (64.0 + 16.0 * sin(_clock * 34.0)), -44.0)
		if _once("sweep %d" % int(_time * 9.0)):
			_hear("scrape", 2.0, -16.0)
	else:
		winner.position.x = lerpf(ground.x - way * 60.0, ground.x - way * 200.0, smoothstep(STOPS, SECOND - 0.25, _time))
		if _time < SECOND + 0.6:
			_winner_does(Fighter.State.READY, PetRig.Face.CALM)
	if _is_between(SECOND - 0.4, SECOND):
		_strike(MoveData.Motion.SHOVE, SECOND - 0.24, 0.16)
	if _time > 0.4:
		_put("curling_stone", stone + Vector2(0, -40.0), 0.7, 0.03 * sin(_clock * 30.0) * (1.0 - slide)).modulate.a = _at(0.4, 0.08)
	if _time < HIT:
		return
	_land(ground, "slide_up", 0.4)
	_cue(1.1, "scrape", 0.6, -8.0)
	var is_glad := _is_between(STOPS - 0.05, SECOND)
	_rival_does(Fighter.State.WON if is_glad else Fighter.State.STUNNED if _time < STOPS or _is_between(SECOND, 2.9) else Fighter.State.READY,
		PetRig.Face.SCARED if _time < STOPS - 0.05 else PetRig.Face.SHUT if is_glad else PetRig.Face.HURT if _time < 3.0 else PetRig.Face.ROAR if _time < 3.9 else PetRig.Face.CALM)
	_cue(STOPS, "chime", 1.2, -4.0)
	loser.position = stone + Vector2(0, -78.0)
	loser.scale.x *= cos(turn) if absf(cos(turn)) > 0.3 else 0.3
	_squash(0.86, 0.86)
	if _time > SECOND - 0.24:
		# Somebody had one stone left.
		var come := _at(SECOND - 0.24, 0.24)
		var other := (ground - Vector2(way * 120.0, 0)).lerp(house + Vector2(-way * 130.0, -10.0), come) + Vector2(way * minf(hit, 0.6) * 90.0, 0)
		other.x = way * minf(other.x * way, stone.x * way - 150.0)
		_put("curling_stone", other + Vector2(0, -40.0), 0.7, 0.0, false, 1)
		if come >= 1.0:
			_bump("knock", house + Vector2(-way * 60.0, -30.0), 0.9, "block")


# ---- Crumbs ----

## Until the dough is thin enough.
func rolled_out(ground: Vector2) -> void:
	const DONE := 2.2
	const LOOKS := 2.62
	_cheers_at = 3.9
	var thick := lerpf(0.34, 0.09, _at(HIT, DONE - HIT))
	var side := way * -sin(_since * 9.0) * 105.0 * _at(HIT, 0.2) * (1.0 - _at(DONE, 0.1))
	var pin := ground + Vector2(side, -26.0 - 190.0 * thick)
	# He has both hands on it, and leans.
	var raised := (1.0 - pow(_at(0.8, 0.2), 2.0)) * _at(0.3, 0.2)
	var beside := pin - Vector2(way * 128.0, 0)
	if _time < DONE + 0.1:
		winner.position.x = lerpf(_home.x, ground.x - way * 122.0, smoothstep(0.35, 0.75, _time)) if _time < HIT else beside.x + way * 6.0
		_winner_does(Fighter.State.READY, PetRig.Face.CALM if _time < 0.75 else PetRig.Face.ROAR if _time < 1.3 else PetRig.Face.CALM)
		winner.grip = winner.position + Vector2(way * 56.0, -70.0 - 90.0 * raised) if _time < HIT else pin + Vector2(-way * 104.0, -4.0)
		winner.rotation = way * 0.13 * _at(HIT, 0.1)
		if _time > 0.3:
			_put("rolling_pin", (winner.paw_place() + Vector2(way * 96.0, -40.0)).lerp(pin, _at(0.86, 0.14)), 1.06, 0.05 * sin(_since * 19.0) - way * 0.2 * raised)
	else:
		winner.position.x = ground.x - way * lerpf(122.0, 178.0, smoothstep(DONE + 0.1, DONE + 0.3, _time))
		_put("rolling_pin", ground - Vector2(way * 250.0, 26.0), 0.8, way * 0.3)
	if _time < HIT:
		return
	_land(ground)
	for i in 4:
		if _time > 1.16 + i * 0.3:
			_bump("roll %d" % i, ground + Vector2(side, 0), 0.2, "scrape")
	if randf() < _delta * 30.0 and _time < DONE:
		_add_effect("puff", ground + Vector2(side + randf_range(-120.0, 120.0), -14.0), Color("fff6e3"), 1.1, 0.4)
	_rival_does(Fighter.State.DIZZY, PetRig.Face.HURT if _time < DONE + 0.2 else PetRig.Face.SCARED if _time < 3.3 else PetRig.Face.CALM)
	# Curls up at the edges when nobody is leaning on it. Then he holds it up to
	# the light.
	var curl := ease(_at(DONE + 0.1, 0.3), 0.5)
	var held := smoothstep(LOOKS, LOOKS + 0.3, _time)
	_squash(lerpf(1.35, 2.3, _at(HIT, DONE - HIT)) - 0.4 * curl - 0.8 * held, thick + 0.1 * curl + 0.82 * held + 0.02 * sin(_clock * 18.0) * curl)
	if held > 0.0:
		_cue(LOOKS, "slide_up", 1.4, -10.0)
		if _time < _cheers_at:
			_winner_does(Fighter.State.READY, PetRig.Face.CALM)
			winner.grip = loser.head_place() + Vector2(-way * 60.0, -30.0)
		loser.modulate.a = lerpf(1.0, 0.88, held)
		# He shakes it out like a sheet.
		loser.is_frozen = true
		loser.skew = 0.16 * sin(_clock * 11.0) * held
		# And turns it round. Yes, that's all there is.
		var quarters := 0.0
		for at: float in [3.0, 3.55, 4.6, 5.15]:
			quarters += smoothstep(at, at + 0.22, _time)
		var edge := cos(quarters * PI / 2.0 + 0.05 * sin(_clock * 9.0))
		loser.scale.x *= edge if absf(edge) > 0.07 else 0.07
		loser.scale.y *= 1.0 + 0.07 * sin(_clock * 22.0)


## One of a dozen.
func cookie_cutter(ground: Vector2) -> void:
	const LIFTS := 1.32
	const TIPS := 1.72
	const MORE := 2.32
	var lift := _at(LIFTS, 0.3)
	if _time > 0.55:
		_put("cookie_cutter", ground + Vector2(0, -108.0 - _drop(HIT, 0.36) - 760.0 * lift * lift), 0.98)
	if _is_between(0.4, 1.3):
		_strike(MoveData.Motion.SMASH, HIT, 0.4)
	elif _is_between(1.3, 2.8):
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
	_go(ground - Vector2(way * 320.0, 0), 1.75, 0.3)
	if _time < HIT:
		return
	_land(ground)
	if _once("flour"):
		for i in 12:
			_add_effect("puff", ground + Vector2(randf_range(-130.0, 130.0), randf_range(-200.0, 0.0)), Color("fff6e3"), randf_range(1.4, 2.6), 0.6)
	_rival_does(Fighter.State.WON, PetRig.Face.SCARED if _time < 2.2 else PetRig.Face.CALM)
	loser.is_frozen = _time > 1.1
	_paint(Look.GINGER)
	var tip := _at(TIPS, 0.32)
	var turn := way * (tip * tip * PI / 2.0 + 0.06 * sin(_since * 14.0) * (1.0 - tip) * _at(LIFTS + 0.1, 0.2))
	loser.rotation = turn
	loser.position = ground + Vector2(way * -40.0 * tip, -30.0 * tip)
	for i in 3:
		_dot(loser.position + Vector2(0, -34.0 - i * 24.0).rotated(turn), 6.5, [Color("ff7a9a"), Color("fff6e3"), Color("6cc0ff")][i])
	if tip < 1.0:
		return
	# Hard on the outside, and rather crumbly.
	_bump("clack", ground, 0.7, "crack")
	if _once("crumbs"):
		for i in 16:
			_throw_effect("rock", ground + Vector2(way * randf_range(-30.0, 150.0), randf_range(-60.0, -10.0)), Color("b8723c"), Vector2(randf_range(-120.0, 120.0), randf_range(-240.0, -40.0)), randf_range(0.5, 1.1), 0.6)
	# There are always more where that came from.
	for i in 3:
		var due := MORE + i * 0.16
		var fall := _at(due - 0.16, 0.16)
		if fall > 0.0:
			var spot := ground + Vector2(way * (-84.0 - i * 56.0), 14.0 + 5.0 * i)
			var small := _double("cookie %d" % i, suffering, spot - Vector2(0, 380.0 * (1.0 - fall * fall)), 0.46, Fighter.State.WON, way * [-0.14, 0.08, 0.2][i] + _wobble(due, 0.2) - way * 1.4 * pow(_at(3.4, 0.25), 2.0) * float(i == 2))
			small.is_frozen = _time > due
			small.face = PetRig.Face.SCARED if i != 1 else PetRig.Face.HURT
			if _once("dough %d" % i):
				(small.get_node("Parts") as Node2D).material = _coat
				_share_material(small.get_node("Parts"))
			for j in 2:
				_dot(small.position + Vector2(0, -20.0 - j * 13.0).rotated(small.rotation), 3.6, [Color("ff7a9a"), Color("6cc0ff")][j])
			if i == 2:
				small.position += Vector2(-way * 6.0, -14.0) * pow(_at(3.4, 0.25), 2.0)
				_cue(3.65, "crack", 1.6, -8.0)
			if fall >= 1.0:
				_cue(due, "block", 1.3 + 0.2 * i, -4.0)


## With a cherry.
func icing(ground: Vector2) -> void:
	const TIERS: Array = [[-24.0, 1.12], [-74.0, 0.88], [-120.0, 0.64]]
	const EACH := 0.3
	const NOSE := 2.2
	const TOP := 2.46
	var done := HIT + EACH * TIERS.size()
	var layer := clampi(int(_since / EACH), 0, 2)
	var top: float = TIERS[layer][0]
	var swirl := cos(_since * 20.0) * 74.0 * float(TIERS[layer][1]) * float(_time < done and _time > HIT)
	# He holds the bag himself.
	_go(ground - Vector2(way * 172.0, 0), 0.2, 0.36)
	if _time < done + 0.2:
		_winner_does(Fighter.State.READY, PetRig.Face.CALM if _time < HIT else PetRig.Face.ROAR)
		winner.position += Vector2(way * swirl * 0.2, 0)
		var bag := (winner.position + Vector2(way * 74.0, -190.0)).lerp(ground + Vector2(swirl - way * 40.0, top - 176.0), smoothstep(0.8, HIT, _time) * (1.0 - _at(done, 0.2)))
		winner.grip = bag + Vector2(-way * 26.0, 30.0)
		if _time > 0.35:
			bag = winner.paw_place() + Vector2(way * 34.0, -34.0)
			_put("icing_bag", bag, 0.8, -way * 0.22 + swirl * 0.002)
		if _time > HIT and _once("squirt %d" % layer):
			_hear("glug", 1.5 - 0.15 * layer, -4.0)
	if _time < HIT:
		return
	_land(ground, "", 0.3)
	var wobble := sin(_clock * 7.0) * 0.03 * float(_time < 3.0)
	# It was a lot of icing.
	var sags := _at(3.5, 0.25)
	_cue(3.5, "slide_down", 0.8, -8.0)
	_rival_does(Fighter.State.STUNNED if _time < 1.4 else Fighter.State.READY, PetRig.Face.HURT if _time < 1.35 or _is_between(NOSE, TOP) else PetRig.Face.SCARED if _time < NOSE else PetRig.Face.CALM if _time < 2.7 or _time > 3.3 else PetRig.Face.SHUT)
	loser.rotation = wobble
	# Only the head stays above it.
	loser.scale *= 0.86
	loser.position = ground + Vector2(sin(wobble) * 90.0, lerpf(0.0, _head_high * 0.86 - 206.0, _at(1.2, 0.7)) + 20.0 * sags)
	for i in TIERS.size():
		var grow := _at(HIT + i * EACH, EACH)
		if grow > 0.0:
			var tier := _put("frosting", ground + Vector2(wobble * -TIERS[i][0], TIERS[i][0] * (1.0 - 0.17 * sags)), TIERS[i][1], wobble, false, i)
			tier.scale *= Vector2(grow * (1.0 + 0.1 * sags), (0.4 + 0.6 * grow) * (1.0 - 0.12 * sags))
			if grow >= 1.0:
				_bump("tier %d" % i, ground, 0.1, "")
	# Nearly.
	var nose := loser.mouth_place() + Vector2(way * 4.0, -24.0)
	var crown := loser.head_place() + Vector2(0, -74.0)
	var cherry := _at(NOSE - 0.24, 0.24)
	if _is_between(done + 0.02, NOSE):
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
	if cherry > 0.0:
		var at := _arc(winner.paw_place(), nose, cherry, 70.0) if cherry < 1.0 else _arc(nose, crown, _at(NOSE, TOP - NOSE), 90.0)
		var slips := pow(_at(3.62, 0.3), 2.0)
		at = at.lerp(nose + Vector2(0, -6.0), slips)
		_put("cherry", at, 0.4, wobble * 3.0 + _at(NOSE, TOP - NOSE) * TAU + way * 0.7 * slips)
		if slips >= 1.0:
			_bump("nose again", nose, 0.1, "squeak")
			loser.face = PetRig.Face.HURT
	if cherry >= 1.0:
		_bump("nose", nose, 0.1, "squeak")
	if _time > TOP:
		_bump("cherry", crown, 0.1, "pop")
	if _is_between(2.7, 3.3):
		# Not bad, actually.
		var lick := loser.mouth_place() + Vector2(way * (18.0 + 16.0 * sin(_time * 16.0)), 0)
		_dot(lick, 9.0, Color("ff7a9a"))
		_cue(2.72, "squeak", 1.3, -10.0)


# ---- Saint Nip ----

## The first stamp was a mistake.
func checked_twice(ground: Vector2) -> void:
	const AGAIN := 1.98
	_go(ground - Vector2(way * 215.0, 0), 0.1, 0.3)
	var press := pow(_at(0.8, 0.2), 2.0) * (1.0 - _at(1.1, 0.12)) + pow(_at(AGAIN - 0.14, 0.14), 2.0) * (1.0 - _at(AGAIN + 0.12, 0.14))
	var is_flat := _time > AGAIN
	var spot := ground + Vector2(-way * 10.0, -92.0 if not is_flat else -72.0)
	# The list says so.
	if _is_between(1.24, AGAIN - 0.2):
		_winner_does(Fighter.State.READY, PetRig.Face.CALM if _time < 1.62 else PetRig.Face.SHUT)
		winner.grip = winner.position + Vector2(way * 66.0, -112.0)
		var list := winner.paw_place() + Vector2(way * 20.0, -14.0)
		_put("card", list, 0.5, PI / 2.0 + 0.1 * way)
		_drawings.append(func() -> void:
			for i in 5:
				draw_line(list + Vector2(-20.0, -34.0 + i * 16.0), list + Vector2(20.0 - 12.0 * (i % 2), -34.0 + i * 16.0), Style.INK if i != 3 else Style.HEAVY, 4.0))
		if _is_between(1.6, AGAIN - 0.2):
			winner.rotation = 0.09 * sin((_time - 1.6) * 34.0)
		_cue(1.3, "scrape", 2.0, -14.0)
	elif _time < AGAIN + 0.5:
		var first := HIT if _time < 1.3 else AGAIN
		_strike(MoveData.Motion.SMASH, first, 0.3, 0.3)
	if _is_between(0.35, 1.24) or _is_between(AGAIN - 0.2, AGAIN + 0.4):
		var from := winner.paw_place() + Vector2(way * 40.0, -104.0)
		_put("rubber_stamp", from.lerp(spot + Vector2(0, -78.0 if not is_flat else -66.0), clampf(press * 1.2, 0.0, 1.0)), 0.78, way * 0.7 * press if not is_flat else 0.0)
	if _time < HIT:
		return
	_bump("first", ground, 0.4, "thump")
	if _time < AGAIN:
		# It always knew.
		_rival_does(Fighter.State.STUNNED if _time < 1.14 else Fighter.State.READY, PetRig.Face.HURT if _time < 1.14 else PetRig.Face.SHUT if _time < 1.66 else PetRig.Face.SCARED)
		_cue(1.16, "chime", 1.3, -4.0)
		if _is_between(1.16, 1.66):
			loser.position.y -= 16.0 * absf(sin((_time - 1.16) * 12.0))
		if _time > 1.1:
			_stamp_words("NICE", loser.position + Vector2(0, -46.0), Color("5fc07a"), -0.1, _time > 1.7, 52)
		return
	_land(ground, "hit_heavy")
	var curl := _at(AGAIN + 0.6, 0.5)
	_rival_does(Fighter.State.DIZZY, PetRig.Face.HURT)
	_squash(1.7 - 0.3 * curl, 0.3 + 0.2 * curl + 0.03 * sin(_clock * 15.0))
	if _time > AGAIN + 0.14:
		_stamp_words("NAUGHTY", ground + Vector2(0, -70.0 - 84.0 * _at(AGAIN + 0.6, 0.3)), Color("ff5a4a"), -0.1, false, 56)
		_cue(AGAIN + 0.5, "sad_trombone", 1.0, -8.0)
	if _time < 2.9:
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)


## Left, right, left.
func in_the_sack(ground: Vector2) -> void:
	const BEAT := 0.36
	const SLAMS := 4
	const REACH := 172.0
	const SIZE := 0.86
	_go(ground - Vector2(way * REACH, 0), 0.1, 0.45)
	var stand := ground - Vector2(way * REACH, 0)
	if _time < HIT:
		var t := _at(0.62, HIT - 0.62)
		if _time > 0.2:
			_put("sack", (winner.paw_place() + Vector2(way * 10.0, 40.0)).lerp(ground + Vector2(0, -92.0), ease(t, 0.5)) - Vector2(0, sin(t * PI) * 130.0), lerpf(0.4, SIZE, t), way * t * TAU)
		if t > 0.0:
			_squash(1.0 - 0.6 * t, 1.0 - 0.6 * t)
			loser.modulate.a = 1.0 if t < 0.8 else 0.0
		return
	_land(ground, "", 0.5)
	_cue(HIT, "zip", 0.9, -4.0)
	var total := HIT + BEAT * SLAMS
	var rest := ground + Vector2(0, 8.0 - _bottom("sack") * SIZE)
	loser.modulate.a = 0.0
	if _time < total:
		var number := int(_since / BEAT)
		var t := ease(fmod(_since, BEAT) / BEAT, 1.8)
		var side := way * (1.0 if number % 2 == 0 else -1.0)
		var turn := t * PI
		var hand := stand + Vector2(side * cos(turn) * 60.0, -120.0 - 60.0 * sin(turn))
		winner.position = stand
		_winner_does(Fighter.State.READY, PetRig.Face.ROAR)
		winner.rotation = side * cos(turn) * 0.24
		winner.grip = hand
		var at := stand + Vector2(cos(turn) * REACH * side, rest.y - stand.y - sin(turn) * 235.0)
		# He has it by the knot. It only stands up when it lies on the ground.
		var pull := (hand - at).normalized()
		_put("sack", at, SIZE, lerp_angle(0.0, pull.angle() + PI / 2.0, minf(1.0, sin(turn) * 2.2)))
		_line(PackedVector2Array([winner.paw_place(), at + pull * 104.0]), Color("c0392f"), 13.0)
		if number > 0:
			_bump("slam %d" % number, stand + Vector2(side * REACH, 0), 0.9, "hit_huge" if number == 3 else "hit_heavy")
		return
	_bump("last", ground, 0.9, "hit_huge")
	if _time < 3.0:
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
	# Out comes a head. It has seen things.
	# And it has seen enough.
	var up := ease(_at(total + 0.22, 0.2), 0.4) * (1.0 - _at(3.6, 0.12) * (1.0 - 0.7 * _at(4.1, 0.2)))
	_cue(3.6, "zip", 1.4, -6.0)
	if _time > 3.72:
		_bump("back in", rest, 0.15, "pop")
	var twitch := sin(_clock * 30.0) * 0.05 * _now_and_then(3.4, 0.5)
	_put("sack", rest, SIZE * (1.0 + _wobble(total, 0.1)), twitch, false, 1)
	if up > 0.0:
		_cue(total + 0.22, "pop", 0.7, -4.0)
		loser.modulate.a = 1.0
		loser.z_index = 1
		loser.scale *= 0.72
		loser.position = Vector2(ground.x, rest.y - 74.0 * SIZE + _head_high * 0.72 - lerpf(-20.0, 40.0, up))
		loser.scale *= Vector2(1.0, 0.4 + 0.6 * up)
		_bury_below(rest.y - 58.0 * SIZE)
		_rival_does(Fighter.State.READY, PetRig.Face.HURT if _time < 3.1 else PetRig.Face.SCARED)
		_dazed = loser.head_place() + Vector2(0, -62.0)


## Plugged in.
func lit_up(ground: Vector2) -> void:
	const STAR := 1.36
	const PLUG := 1.92
	const POP := 2.6
	const BULBS: Array[Color] = [Color("ff5a4a"), Color("ffd23e"), Color("5fb0ff"), Color("8fe07a"), Color("ff8ad0")]
	var wrapped := _at(0.5, HIT - 0.5)
	var is_on := _is_between(PLUG, POP)
	_go(ground - Vector2(way * 128.0, 0), 0.15, 0.3)
	_circle(0.45, 0.55, 2.0)
	if _time > 0.99:
		winner.position = ground - Vector2(way * lerpf(150.0, 235.0, smoothstep(1.0, 1.2, _time)), 0)
	if wrapped > 0.1 and _time < POP:
		_rival_does(Fighter.State.READY, PetRig.Face.SCARED if _time < 1.5 or _time > PLUG - 0.3 else PetRig.Face.CALM)
		loser.is_frozen = _time > 1.15
	if _time >= HIT:
		_bump("wrapped", ground, 0.2, "zip")
	if _time < PLUG:
		loser.modulate = Color.WHITE.lerp(Color(0.72, 1.0, 0.7), wrapped)
	elif is_on:
		var flash := int(_clock * 18.0) % 2 == 0
		loser.modulate = Color(0.1, 0.1, 0.2) if flash else Color(2.4, 2.4, 1.4)
		loser.position.x += sin(_clock * 70.0) * 6.0
		_land(ground, "sizzle", 0.8)
		if randf() < _delta * 20.0 and effects:
			effects.add("bolt", ground + Vector2(randf_range(-70.0, 70.0), randf_range(-170.0, -20.0)), Style.SUN, 1.2, 0.2)
	# Round and round, from the feet to the head.
	var wire := PackedVector2Array()
	var middle := loser.position
	for i in int(46 * wrapped):
		var t := i / 45.0
		wire.append(middle + Vector2(sin(t * 19.0) * lerpf(92.0, 58.0, t), -14.0 - (_head_high + 46.0) * t + cos(t * 19.0) * 11.0))
	if wire.size() > 1 and _time < POP + 0.2:
		_line(wire, Color("3f7a4a"), 3.0)
		for i in range(2, wire.size(), 4):
			var color := BULBS[(i / 4 + (int(_clock * 9.0) if is_on else 0)) % BULBS.size()]
			if not is_on and _time > HIT:
				color = color.darkened(0.45)
			_dot(wire[i], 7.5, color)
	# The plug. And the socket, right there in the grass.
	if _time > 1.15 and _time < 3.4:
		var socket := winner.position + Vector2(way * 74.0, -8.0)
		_drawings.append(func() -> void:
			draw_style_box(Style.box(Color("fff6e3"), 7, 5), Rect2(socket - Vector2(21, 34), Vector2(42, 42)))
			for side: float in [-7.0, 7.0]:
				draw_line(socket + Vector2(side, -19.0), socket + Vector2(side, -9.0), Style.INK, 5.0))
		var into := _at(PLUG - 0.12, 0.12)
		if _time < PLUG + 0.3:
			_winner_does(Fighter.State.READY, PetRig.Face.CALM if _time < 1.6 else PetRig.Face.SHUT if _is_between(1.66, 1.76) else PetRig.Face.CALM)
			winner.grip = (winner.position + Vector2(way * 62.0, -150.0)).lerp(socket + Vector2(0, -52.0), into)
		elif _time < POP + 0.3:
			_winner_does(Fighter.State.READY, PetRig.Face.CALM)
		var plug := winner.paw_place() + Vector2(way * 6.0, 14.0) if into < 1.0 else socket + Vector2(0, -34.0)
		_string(plug, ground + Vector2(-way * 60.0, -8.0), Color("3f7a4a"), 5.0, 50.0)
		_drawings.append(func() -> void:
			for side: float in [-7.0, 7.0]:
				draw_line(plug + Vector2(side, 8.0), plug + Vector2(side, 24.0), Style.INK, 6.0)
			draw_style_box(Style.box(Color("4f8f5a"), 7, 5), Rect2(plug - Vector2(17, 14), Vector2(34, 26))))
		if into >= 1.0:
			_cue(PLUG, "block", 1.4)
	var drop := _at(STAR - 0.2, 0.2)
	if drop > 0.0:
		var fell := _at(POP, 0.3)
		_put("star_top", loser.head_place() + Vector2(way * 70.0 * fell, -76.0 - 400.0 * (1.0 - drop * drop) + 190.0 * fell), 0.46 * (1.0 + (0.15 * sin(_clock * 30.0) if is_on else 0.0)), fell * 2.0 * way)
	if drop >= 1.0:
		_bump("star", ground + Vector2(0, -200.0), 0.1, "chime")
	if _time > POP:
		_bump("pop", ground, 0.9, "pop")
		_soot()
		if _time > 3.65:
			# One of them still works.
			var is_lit := _time > 3.95 or int(_time * 24.0) % 2 == 0
			_dot(loser.mouth_place() + Vector2(-way * 2.0, -20.0), 11.0, Color("ff5a4a") if is_lit else Color("5a2c3a"))
			_cue(3.65, "zip", 1.8, -10.0)
			_cue(3.95, "chime", 1.7, -8.0)


# ---- Fizz ----

## All the fun of the fair.
func catherine_wheel(ground: Vector2) -> void:
	const RUNS := 1.8
	const LAST := 3.15
	const LETS_GO := 3.7
	var hub := ground + Vector2(0, -172.0 - _drop(0.62, 0.3))
	if _time < 0.34:
		return
	# Faster and faster, and then it runs out, the wrong way up.
	var time := minf(_since, RUNS)
	var kick := 0.25 * (1.0 - exp(-maxf(0.0, _time - LAST) * 5.0))
	var turn := way * ((0.5 - 0.5 * cos(time / RUNS * PI)) * 5.5 - kick) * TAU
	var speed := sin(time / RUNS * PI)
	_put("fire_wheel", hub, 1.3, turn, true)
	if _time > 0.62:
		_bump("wheel", ground, 0.3)
	# Light the blue paper, and stand well back.
	_go(ground - Vector2(way * 185.0, 0), 0.3, 0.3)
	_go(_home, HIT, 0.3)
	if _is_between(0.55, HIT):
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
		winner.grip = hub + Vector2(-way * 118.0, 40.0)
		_cue(0.74, "sizzle", 1.4, -6.0)
		_add_effect("ray", winner.paw_place() + Vector2(way * 10.0, -6.0), Style.SUN, randf_range(0.6, 1.2), 0.2)
	elif _is_between(1.3, LETS_GO + 0.35):
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
	var tied := _at(0.66, 0.16)
	_hold_loser((ground + Vector2(0, -MIDDLE)).lerp(hub, tied), turn, lerpf(1.0, 0.86, tied))
	if tied > 0.0:
		_rival_does(Fighter.State.WON, PetRig.Face.SCARED)
		loser.is_frozen = _time > 0.95 and _time < HIT + RUNS
	if _time < HIT:
		return
	_land(ground, "whistle", 0.4)
	_cue(1.4, "whoosh", 1.0, -6.0)
	_cue(1.75, "whoosh", 1.3, -4.0)
	_cue(2.05, "whoosh", 1.5, -4.0)
	_cue(2.4, "whoosh", 1.2, -6.0)
	if _time > HIT + RUNS:
		_rival_does(Fighter.State.DIZZY, PetRig.Face.HURT)
	elif _time > 1.6:
		loser.face = PetRig.Face.HURT
	_cheers_at = LETS_GO + 0.35
	if speed > 0.08 and _since > 0.1 and effects:
		for i in 3:
			var arm := Vector2.from_angle(turn + i * TAU / 3.0)
			_throw_effect("ray", hub + arm * 138.0, Color.from_hsv(randf(), 0.55, 1.0), arm.orthogonal() * way * 420.0 * speed, randf_range(0.7, 1.4), 0.55)
	if _time > LETS_GO:
		# And that was the last of the rope.
		var fall := _at(LETS_GO, 0.2)
		loser.scale = Vector2(signf(loser.scale.x), 1.0) * _tall
		_hold_loser(hub.lerp(ground + Vector2(0, -MIDDLE + 6.0), fall * fall), way * PI + _wobble(LETS_GO + 0.2, 0.2), 0.9)
		_cue(LETS_GO, "pop", 1.2, -6.0)
		if fall >= 1.0:
			_bump("on its head", ground, 0.7)
			_dazed = ground + Vector2(0, -190.0)
			loser.scale.y *= 1.0 - absf(_wobble(LETS_GO + 0.2, 0.3))
	if _is_between(LAST, LAST + 0.25):
		_cue(LAST, "whistle", 1.5, -8.0)
		_throw_effect("ray", hub + Vector2(way * 138.0, 0), Style.SUN, Vector2(0, 300.0), 1.2, 0.5)
	if _since >= RUNS and randf() < _delta * 12.0:
		_add_effect("puff", hub + Vector2(randf_range(-100.0, 100.0), -90.0), Color(0.5, 0.47, 0.52), 1.3, 0.8)


## Everybody says ooh.
func name_in_lights(ground: Vector2) -> void:
	const BURST := 1.34
	const FALLS := 2.42
	const LANDS := 2.62
	var sky := ground + Vector2(-way * 60.0, -300.0)
	if _is_between(0.3, 0.75):
		_go(ground - Vector2(way * 140.0, 0), 0.1, 0.3)
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
		winner.grip = ground + Vector2(-way * 60.0, -14.0)
		_add_effect("ray", winner.paw_place(), Style.SUN, randf_range(0.6, 1.2), 0.2)
		_cue(0.5, "sizzle", 1.3, -6.0)
	elif _time < 0.3:
		_go(ground - Vector2(way * 140.0, 0), 0.1, 0.3)
	else:
		winner.position.x = lerpf(ground.x - way * 140.0, _home.x, smoothstep(0.75, 1.0, _time))
	if _time < HIT:
		if _time > 0.62:
			_add_effect("ray", ground + Vector2(randf_range(-40.0, 40.0), -6.0), Style.SUN, 1.3, 0.3)
			loser.position.x += sin(_clock * 60.0) * 5.0 * _at(0.62, 0.3)
			_rival_does(Fighter.State.GUARD, PetRig.Face.SCARED)
		return
	_bump("lift", ground, 0.6, "whistle")
	if _time < LANDS + 0.3:
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
	_rival_does(Fighter.State.STUNNED, PetRig.Face.SCARED)
	if _time < BURST:
		var t := _at(HIT, BURST - HIT)
		_hold_loser((ground + Vector2(0, -MIDDLE)).lerp(sky, ease(t, 0.6)), way * t * 12.0, 1.0 - 0.7 * t)
		for i in 2:
			_add_effect("ray", loser.position + Vector2(randf_range(-14.0, 14.0), 20.0), Color.from_hsv(randf(), 0.5, 1.0), 1.2, 0.5)
		return
	if _once("burst"):
		_hear("hit_huge", 1.2, -2.0)
		boom.emit(sky, 0.25, true)
		if effects:
			for i in 46:
				var arm := Vector2.from_angle(i * TAU / 23.0)
				_throw_effect("ray", sky + arm * 30.0, Color.from_hsv(fmod(i / 23.0, 1.0), 0.6, 1.0), arm * (270.0 if i < 23 else 170.0), 1.5, 1.1)
	_cue(BURST + 0.25, "sizzle", 1.8, -8.0)
	if _time < FALLS:
		loser.modulate.a = 0.0
		var t := _at(BURST, FALLS - BURST)
		var face := _portrait_in_lights()
		face.position = sky + Vector2(0, 30.0 * t * t)
		face.scale = Vector2.ONE * 330.0 / face.texture.get_width() * (0.3 + 0.8 * ease(minf(1.0, t * 4.0), 0.3) + 0.12 * t)
		var glow := Color.from_hsv(fmod(_since * 0.9, 1.0), 0.35, 1.0) * 1.5
		face.modulate = Color(glow, (1.0 - pow(t, 5.0)) * (0.85 + 0.15 * sin(_clock * 40.0)))
		if randf() < _delta * 40.0:
			_add_effect("ray", sky + Vector2(randf_range(-190.0, 190.0), randf_range(-150.0, 170.0)), Color.from_hsv(randf(), 0.5, 1.0), randf_range(0.5, 1.0), 0.5)
		return
	# What goes up.
	_cue(FALLS, "slide_down", 1.7, -8.0)
	var down := _at(FALLS, LANDS - FALLS)
	loser.position = ground - Vector2(0, 700.0 * (1.0 - down * down))
	if down < 1.0:
		return
	_bump("down", ground, 0.9)
	# Won't wash out before February.
	_rival_does(Fighter.State.DIZZY, PetRig.Face.HURT if _time < 3.3 else PetRig.Face.CALM)
	loser.modulate = Color.from_hsv(fmod(_since * 0.5, 1.0), 0.5, 1.0) * 1.25
	loser.modulate.a = 1.0
	_dazed = loser.head_place() + Vector2(0, -66.0)
	if randf() < _delta * 20.0:
		_add_effect("ray", ground + Vector2(randf_range(-90.0, 90.0), randf_range(-200.0, 0.0)), Color.from_hsv(randf(), 0.5, 1.0), 0.8, 0.4)
	if _time > 2.9:
		_winner_does(Fighter.State.READY, PetRig.Face.SHUT if _time < 3.6 else PetRig.Face.CALM)
		winner.grip = winner.position + Vector2(way * 66.0, -166.0)
		_sign("10", winner.paw_place() + Vector2(0, -34.0), 54, 0.07 * sin(_clock * 3.0), Style.HEAVY)
		_cue(2.92, "chime", 1.3)


func _portrait_in_lights() -> Sprite2D:
	if "lights 0" not in _things:
		var made := Sprite2D.new()
		made.texture = suffering.pet.portrait
		made.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(made)
		_things["lights 0"] = made
	_things["lights 0"].visible = true
	return _things["lights 0"]


## It's a long fuse.
func wait_for_it(ground: Vector2) -> void:
	const BURNT := 1.85
	const BOOM := 2.8
	var fuse := PackedVector2Array()
	var from := _home + Vector2(way * 56.0, -6.0)
	for i in 61:
		var t := i / 60.0
		var loop := Vector2.ZERO
		if t > 0.35 and t < 0.65:
			var turn := (t - 0.35) / 0.3 * TAU
			loop = Vector2(sin(turn) * 34.0, -34.0 * (1.0 - cos(turn)))
		fuse.append(from.lerp(ground + Vector2(-way * 6.0, -4.0), t) + loop * Vector2(way, 1.0))
	var burnt := 0.35 * _at(0.5, 0.5) if _time < HIT else 0.35 + 0.65 * _at(HIT, BURNT - HIT)
	var left := fuse.slice(int(burnt * 60.0))
	if _is_between(0.2, 0.62):
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
		winner.grip = from + Vector2(0, -10.0)
	elif _time < BOOM - 0.25:
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
	elif _time < BOOM + 0.3:
		_winner_does(Fighter.State.GUARD, PetRig.Face.SHUT)
	else:
		_winner_does(Fighter.State.WON)
	if left.size() > 1:
		_line(left, Color("e6c79a"), 5.0)
		if _time > 0.5:
			_add_effect("ray", left[0], Style.SUN, randf_range(0.7, 1.3), 0.2)
			_cue(0.5, "sizzle", 1.5, -8.0)
			_cue(1.1, "sizzle", 1.6, -8.0)
	if _time < BURNT:
		if _time > 0.62:
			# Watches it come.
			_rival_does(Fighter.State.GUARD, PetRig.Face.SCARED)
			loser.position.x += sin(_clock * 50.0) * 2.5
		return
	if _time < BOOM:
		if _once("fizzle"):
			_add_effect("puff", ground, Color(0.6, 0.57, 0.6), 1.2, 0.7)
			_hear("hiss", 1.8, -14.0)
		_rival_does(Fighter.State.READY, PetRig.Face.SCARED if _time < BURNT + 0.2 else PetRig.Face.CALM)
		# Is that it?
		if _is_between(BURNT + 0.35, BOOM - 0.1):
			_stamp_words("?", loser.head_place() + Vector2(way * 74.0, -50.0), Style.PAPER, way * 0.2, false, 58)
			_cue(BURNT + 0.35, "squeak", 1.6, -12.0)
		loser.rotation = -way * 0.34 * ease(_at(BURNT + 0.3, 0.35), 0.5)
		return
	_land(ground, "hit_huge")
	if _time < BOOM + 0.3 and effects:
		for i in 3:
			effects.add("flame", ground + Vector2(randf_range(-110.0, 110.0), randf_range(-140.0, 0.0)), Color("ff6a2e"), randf_range(1.6, 2.8), 0.4)
			effects.add("ray", ground + Vector2(randf_range(-150.0, 150.0), randf_range(-240.0, 0.0)), Color.from_hsv(randf(), 0.6, 1.0), 1.5, 0.5)
	_soot()
