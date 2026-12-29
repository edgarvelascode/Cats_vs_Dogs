class_name YardShow
extends FinisherShow
## The finishers of Bandit, Biscuit, Marmalade, Matilda, Monty, Peanut, Petunia
## and Pocket.

const YARN := Color("f07ab0")
const FOAM := Color("f4fbff")
const DIRT := Color("8a5a34")
const RED := Color("e8433f")


# ---- Bandit ----

## Lid included.
func trash_day(ground: Vector2) -> void:
	const SIZE := 1.0
	var rim := ground.y - _height("bin") * SIZE + 16.0
	var pushed := ease(_at(0.5, 0.35), 0.6)
	var bin := ground + Vector2(-way * (1.0 - pushed) * 190.0, 4)
	_go(ground - Vector2(way * 190.0, 0), 0.25, 0.25)
	if _time > 0.45:
		_strike(MoveData.Motion.SHOVE, 0.7, 0.2, 0.4)
		var shown := _stand("bin", bin - Vector2(0, _settle(1.0, 10.0)), SIZE)
		shown.rotation = _wobble(1.0, 0.09)
		shown.modulate.a = _at(0.45, 0.08)
		_cue(0.5, "scrape", 1.0, -8.0)
	if _is_between(0.72, HIT):
		# Scooped up, and in.
		var t := _at(0.72, HIT - 0.72)
		loser.position = _arc(ground, Vector2(ground.x, rim + 60.0), t, 190.0)
		loser.rotation = way * t * TAU
		_squash(0.86, 0.86)
		return
	if _time < HIT:
		return
	_land(ground, "clang", 0.7)
	var peek := smoothstep(2.4, 2.55, _time) * (0.7 + 0.3 * _now_and_then(3.2, 0.7))
	var out := 1.0 - _at(1.52, 0.08) + 0.95 * peek
	_sit_in(bin.x, rim, out * (1.0 + 0.24 * peek))
	_rival_does(Fighter.State.GUARD if _time < 1.5 else Fighter.State.READY, PetRig.Face.HURT if _time < 1.3 else PetRig.Face.SCARED if _time < 1.8 else PetRig.Face.CALM)
	# The lid, and then the lid with somebody on it.
	var top := Vector2(bin.x, rim - 22.0 - 108.0 * peek)
	if _time < 1.35:
		return
	var paw := winner.paw_place()
	var lid := _put("bin_lid", top if _time > 1.6 else paw.lerp(top - Vector2(0, 90.0), _at(1.38, 0.14)).lerp(top, _at(1.52, 0.08)), 1.0, _wobble(1.6, 0.1) + 0.05 * way * peek)
	if _time > 1.6:
		_bump("lid", top, 0.7, "clang")
		_leap(top - Vector2(0, 14.0), 1.66, 0.24, 110.0)
	if _time > 1.9:
		_bump("sits", top, 0.3)
		winner.position = top - Vector2(0, 14.0)
		_squash_winner(1.92)
		lid.rotation += winner.rotation
	if peek > 0.0:
		_cue(2.4, "squeak", 0.8, -8.0)
		_put("peel", loser.head_place() + Vector2(way * 58.0, -56.0), 0.3, way * 0.7)


## The winner sinks a little on landing.
func _squash_winner(landed: float) -> void:
	var t := _time - landed
	if t > 0.0:
		var give := 0.2 * exp(-t * 9.0) * cos(t * 26.0)
		winner.scale *= Vector2(1.0 + give, 1.0 - give)


## They take everything.
func pickup_day(ground: Vector2) -> void:
	const SIZE := 1.62
	const LONG := 185.0
	const LEAVES := 2.95
	var stop := ground.x + way * 236.0
	var away := maxf(0.0, _in_view(ground.x + way * 900.0, 40.0) - stop) if way > 0 else minf(0.0, _in_view(ground.x + way * 900.0, 40.0) - stop)
	var x := lerpf(ground.x - way * 1100.0, stop, ease(_at(0.62, 0.52), 0.75))
	x -= way * 58.0 * smoothstep(1.5, 1.75, _time)
	x += (away + way * 58.0) * ease(_at(2.35, 0.7), 1.8)
	x += way * 1500.0 * pow(_at(LEAVES, 0.8), 2.0)
	var shaking := sin(_clock * 60.0) * (2.0 + 7.0 * float(_is_between(1.88, 2.25)))
	var rear := Vector2(x - way * LONG, ground.y - 96.0)
	# Out of the way first. He heard it coming.
	_winner_does(Fighter.State.READY)
	if _time < 0.6:
		_strike(MoveData.Motion.ROAR, 0.4)
	winner.position += Vector2(-way * 20.0, 0) * _at(0.5, 0.2)
	if _time > 0.6:
		var truck := _stand("garbage_truck", Vector2(x, ground.y + 16.0 - absf(shaking) * 0.6), SIZE)
		truck.scale.x *= way
		truck.rotation = shaking * 0.002
		if randf() < _delta * 14.0:
			_add_effect("dust", rear + Vector2(0, 96.0), Color("e8dcc8"), 0.9, 0.4)
	_cue(0.55, "horn")
	_cue(1.0, "screech", 0.8, -10.0)
	_cue(1.5, "whistle", 1.0, -6.0)
	for i in 3:
		_cue(1.56 + i * 0.12, "chime", 0.8, -16.0)
	if _time < HIT:
		loser.position.x += way * 30.0 * _at(0.96, 0.04)
		return
	_land(ground, "smack")
	if _time < 1.72:
		# Run over, and nearly up again.
		var up := smoothstep(1.3, 1.6, _time)
		_rival_does(Fighter.State.STUNNED if up < 0.5 else Fighter.State.DIZZY, PetRig.Face.HURT if up < 0.7 else PetRig.Face.SCARED)
		_squash(1.7 - 0.7 * up, 0.16 + 0.8 * up + 0.03 * sin(_clock * 17.0))
		if _is_between(1.42, 1.72):
			winner.grip = winner.mouth_place()
			_put("whistle", winner.mouth_place() + Vector2(way * 16.0, 4.0), 0.24).scale.x *= -way
		return
	if _time < 2.0:
		_strike(MoveData.Motion.SCOOP, 1.78, 0.1)
	var inside := rear + Vector2(way * 8.0, 26.0)
	var t := _at(1.72, 0.18)
	_rival_does(Fighter.State.DASH, PetRig.Face.SCARED if t < 1.0 else PetRig.Face.HURT)
	suffering.speed = 3.0
	if t < 1.0:
		_hold_loser(_arc(ground + Vector2(0, -MIDDLE), inside + Vector2(way * 40.0, 0), t, 120.0), way * t * (TAU + PI / 2.0), 1.0 - 0.2 * t)
		return
	if _once("crunch"):
		_hear("crunch", 0.8, -1.0)
		boom.emit(inside, 0.5, false)
	# Only the legs are still out, and they are not happy.
	loser.scale *= 0.8
	loser.rotation = way * (PI / 2.0 + 0.1 * sin(_clock * 15.0))
	loser.position = inside + Vector2(-way * (38.0 + 9.0 * sin(_clock * 9.0)), shaking * 0.4)
	if _time > 2.05:
		_winner_does(Fighter.State.READY if _time < 3.5 else Fighter.State.WON, PetRig.Face.CALM if _time < 3.5 else PetRig.Face.OWN)
	if _time > LEAVES + 0.12:
		# Even they don't want it.
		var from := Vector2(stop + away - way * LONG, ground.y - 70.0)
		var spot := Vector2(_in_view(from.x, 150.0), ground.y)
		var fell := _at(LEAVES + 0.12, 0.3)
		loser.scale = Vector2(signf(loser.scale.x), 1.0) * _tall
		_cue(LEAVES, "horn", 1.2, -10.0)
		if fell < 1.0:
			_hold_loser(_arc(from, spot + Vector2(0, -MIDDLE), fell, 90.0), way * TAU * fell)
			return
		_bump("thrown out", spot, 0.6, "clang")
		loser.rotation = 0.0
		loser.position = spot
		_squash(1.0 + _wobble(LEAVES + 0.42, 0.2), 1.0 - _wobble(LEAVES + 0.42, 0.2))
		_rival_does(Fighter.State.DIZZY, PetRig.Face.HURT if _time < 3.9 else PetRig.Face.CALM)
		_put("peel", loser.head_place() + Vector2(0, -56.0), 0.36, 0.1 * sin(_clock * 3.0))


## Who, me?
func took_the_blame(ground: Vector2) -> void:
	const SIZE := 1.32
	var bag := ground + Vector2(-way * 98.0, -26.0)
	_go(ground - Vector2(way * 150.0, 0), 0.12, 0.3)
	if _time < 0.5:
		bag = winner.paw_place() + Vector2(way * 26.0, -10.0)
		winner.grip = winner.position + Vector2(way * 52.0, -76.0)
	elif _time < 1.35:
		# Points at the culprit.
		_winner_does(Fighter.State.READY, PetRig.Face.ROAR)
		winner.grip = winner.position + Vector2(way * 84.0, -104.0 + 5.0 * sin(_clock * 26.0))
	if _time > 0.5:
		_bump("bag", bag, 0.15, "chime")
		_rival_does(Fighter.State.READY, PetRig.Face.CALM if _time < 0.78 else PetRig.Face.SCARED)
	_put("loot_bag", bag, 0.44, _wobble(0.5, 0.2)).z_index = 1
	var drop := _drop(HIT, 0.34)
	if _time > 0.66:
		var cell := _stand("cell", ground + Vector2(0, 14.0 - drop - _settle(HIT, 16.0)), SIZE)
		cell.scale.x *= way # The lock is on the far side.
		cell.rotation = 0.012 * sin(_clock * 40.0) * float(_shakes_bars())
	_go(_home, 1.5, 0.45)
	if _time < HIT:
		return
	_land(ground, "clang", 0.8)
	_rival_does(Fighter.State.READY, PetRig.Face.HURT if _time < 1.25 else PetRig.Face.SCARED if _time < 1.7 else PetRig.Face.CALM)
	if _shakes_bars():
		loser.face = PetRig.Face.ROAR
		loser.position.x += sin(_clock * 40.0) * 6.0
		if _once("rattle %d" % int(_time * 5.0)):
			_hear("clang", 1.7, -18.0)
	loser.grip = ground + Vector2(-way * 44.0, -74.0)
	# That isn't even its bag.
	var looks := _at(3.0, 0.12) * (1.0 - _at(3.5, 0.12))
	loser.rotation = -way * 0.13 * looks
	if looks > 0.0:
		loser.face = PetRig.Face.SCARED
	if _time > 1.95:
		# Whistles a tune and looks at the clouds.
		acting.act_out(Fighter.State.READY)
		acting.facing = -way
		winner.face = PetRig.Face.CALM
		winner.rotation = -way * 0.06
		if _once("tune %d" % int((_time - 1.95) / 0.42)) and _time < 5.0:
			var number := int((_time - 1.95) / 0.42)
			_hear("whistle", [1.0, 1.25, 1.12, 1.5, 1.25, 1.0, 1.4, 1.25][number % 8], -15.0)
			_say("♪", winner.head_place() + Vector2(-way * 60.0, -50.0), Style.PAPER, 0.7)


func _shakes_bars() -> bool:
	return _is_between(1.25, 1.62) or _now_and_then(2.7, 0.35) > 0.0


# ---- Biscuit ----

## Where he'll never find it again.
func bury_the_bone(ground: Vector2) -> void:
	_go(ground - Vector2(way * 168.0, 0), 0.1, 0.24)
	var hole := ease(_at(0.45, 0.55), 0.6)
	_oval(ground + Vector2(0, 6), 88.0 * hole, Color("4a2f22"), DIRT)
	if _is_between(0.36, HIT + 0.08):
		# Digs the way dogs dig: backwards.
		acting.act_out(Fighter.State.DASH, MoveData.Motion.BITE, 0.0, -way * 2.0)
		acting.facing = -way
		winner.walk(900.0 * _delta)
		winner.rotation = -way * 0.16
		for i in 2:
			_throw_effect("rock", winner.position + Vector2(way * 40.0, -10.0), [DIRT, Color("b8834c")].pick_random(),
				Vector2(way * randf_range(200.0, 620.0), randf_range(-520.0, -180.0)), randf_range(0.5, 1.1), 0.5)
		_cue(0.4, "scrape", 1.4, -10.0)
		_cue(0.72, "scrape", 1.6, -10.0)
	if _time < HIT:
		loser.position.x += sin(_clock * 44.0) * 5.0 * hole
		return
	_land(ground, "thump", 0.9)
	var sunk := (_head_high - 40.0) * ease(_at(HIT, 0.1), 0.5) + 112.0 * _at(1.68, 0.1) - 104.0 * smoothstep(2.62, 2.8, _time) - 5.0 * _now_and_then(3.4, 0.5)
	_rival_does(Fighter.State.READY, PetRig.Face.HURT if _time < 1.25 else PetRig.Face.SCARED if _time < 2.6 else PetRig.Face.CALM)
	loser.position = ground + Vector2(sin(_clock * 15.0) * 3.0 * float(_time < 1.7), sunk)
	_bury_below(ground.y + 8.0)
	var pat := 0.0
	for at: float in [2.0, 2.26]:
		pat = maxf(pat, 1.0 - absf(_time - at) / 0.1)
		if _time > at:
			_bump("pat %.1f" % at, ground - Vector2(0, 20), 0.2, "thump")
	var heap := 0.28 * _at(HIT, 0.1) + 0.72 * _at(1.7, 0.16)
	heap *= 1.0 - 0.16 * pat - 0.42 * smoothstep(2.62, 2.8, _time)
	_heap(ground + Vector2(0, 4), Vector2(1.1 + 0.2 * pat, heap * 0.9))
	# The bone goes on top. The rival is only in its way.
	var top := Vector2(ground.x, ground.y - _head_high + sunk - 58.0)
	var rest := Vector2(ground.x, minf(ground.y - 50.0 * heap - 14.0, top.y))
	rest.y = lerpf(rest.y, loser.head_place().y - 58.0, smoothstep(2.62, 2.8, _time))
	if _time > 1.3:
		var laid := _at(1.5, 0.2)
		_put("biscuit/bone", (winner.paw_place() + Vector2(way * 24.0, -8.0)).lerp(rest + Vector2(0, 12.0 * pat), laid), 0.86, _wobble(1.7, 0.2) + 0.07 * sin(_clock * 3.0) * smoothstep(2.62, 2.8, _time))
	if _time > 1.1:
		acting.act_out(Fighter.State.READY)
	if _time > 1.35:
		winner.position.x += way * 40.0 * smoothstep(1.35, 1.5, _time)
		winner.grip = winner.position + Vector2(way * 70.0, -92.0) if _time < 1.72 else rest + Vector2(-way * 26.0, -46.0 + 50.0 * pat) if _time < 2.4 else Vector2.INF
	if _time > 2.6:
		_cue(2.62, "slide_up", 1.4, -12.0)
		_winner_does(Fighter.State.READY, PetRig.Face.HURT)
		winner.position.x -= way * 34.0 * _at(2.65, 0.15)
		if _time > 3.4:
			_winner_does(Fighter.State.WON)


## Nobody signed for it.
func return_to_sender(ground: Vector2) -> void:
	const SIZE := 1.6
	_leap(ground - Vector2(way * 150.0, 0), 0.25, 0.28, 90.0)
	_leap(_home, 0.94, 0.3, 110.0)
	var truck_x := ground.x + way * (_time - 1.04) * 2100.0
	var is_gone := (truck_x - ground.x) * way > -60.0
	if _is_between(0.35, 0.95):
		# Stamp on the forehead.
		var press := maxf(0.0, 1.0 - absf(_time - 0.8) / 0.11)
		_strike(MoveData.Motion.SMASH, 0.8, 0.3, 0.2)
		_put("rubber_stamp", winner.paw_place().lerp(loser.head_place() + Vector2(-way * 6.0, -92.0 + 28.0 * press), smoothstep(0.55, 0.78, _time)), 0.55, -way * 0.4 * (1.0 - _at(0.55, 0.2)))
	if _time > 0.8:
		_bump("stamp", ground + Vector2(0, -150), 0.4, "thump")
	_cue(0.86, "horn")
	if _is_between(0.5, 1.75):
		var truck := _stand("mail_truck", Vector2(truck_x, ground.y + 14.0 - absf(sin(_clock * 22.0)) * 5.0), SIZE)
		truck.scale.x *= way
		if randf() < _delta * 20.0:
			_add_effect("dust", Vector2(truck_x - way * 180.0, ground.y), Color("e8dcc8"), 0.9, 0.4)
	if not is_gone:
		if _time > 0.8:
			_rival_does(Fighter.State.READY, PetRig.Face.HURT if _time < 0.92 else PetRig.Face.SCARED)
			_forehead("NO")
		return
	_land(ground, "smack", 0.8)
	loser.modulate.a = 0.0
	# Back from the same side, a moment later.
	var landed := 2.16
	if _time < 1.72:
		_winner_does(Fighter.State.READY)
		return
	var t := _at(1.72, landed - 1.72)
	var from := ground + Vector2(way * 700.0, -420.0)
	var out := smoothstep(2.36, 2.5, _time)
	var at := _arc(from, ground, t, 120.0)
	_cue(1.74, "slide_down", 1.4, -8.0)
	if t >= 1.0:
		_bump("returned", ground, 0.7)
	if out > 0.0:
		loser.modulate.a = 1.0
		_cue(2.38, "pop")
		_sit_in(ground.x, ground.y - _height("parcel") * 0.8 + 34.0, 1.2 * out)
		_rival_does(Fighter.State.READY, PetRig.Face.CALM if _now_and_then(3.0) <= 0.0 else PetRig.Face.SHUT)
		_forehead("NO")
	var parcel := _stand("parcel", at + Vector2(0, 4.0), 0.8)
	parcel.position.y -= 26.0 * sin(_at(3.45, 0.24) * PI)
	_cue(3.45, "boing", 1.6, -12.0)
	parcel.rotation = -way * (1.0 - t) * 7.0 + _wobble(landed, 0.14) + _wobble(2.38, 0.08)
	if _time < 2.6:
		_winner_does(Fighter.State.READY)


func _forehead(words: String) -> void:
	_stamp_words(words, loser.head_place() + Vector2(0, -30.0), Color("ff5a4a"), -0.16, false, 32)


## Good boy.
func fetch(ground: Vector2) -> void:
	const BACK := 2.02
	_go(ground - Vector2(way * 128.0, 0), 0.25, 0.42)
	if _is_between(0.62, 1.35):
		_strike(MoveData.Motion.KICK, HIT)
	_go(ground - Vector2(way * 190.0, 0), 1.62, 0.3)
	if _time < HIT:
		return
	_land(ground)
	_cue(1.04, "slide_up", 1.0, -6.0)
	_cue(BACK - 0.34, "slide_down", 1.0, -6.0)
	var t := _at(HIT, 0.5)
	if _time < BACK - 0.36:
		_fly_off(t)
		if _time > 1.3:
			# Follows it with his eyes, and his tail.
			_winner_does(Fighter.State.READY, PetRig.Face.CALM)
			winner.rotation = -way * 0.12
			winner.position.y -= absf(sin(_clock * 16.0)) * 10.0
		return
	var down := _at(BACK - 0.36, 0.36)
	_rival_does(Fighter.State.STUNNED, PetRig.Face.SCARED)
	suffering.act_out(Fighter.State.STUNNED if down < 1.0 or _now_and_then(BACK + 0.1, 0.7) > 0.0 else Fighter.State.READY)
	# Head first. The rest of it is still coming to terms with that.
	var wag := _wobble(BACK, 0.3, 26.0, 3.0) + 0.16 * sin(_clock * 22.0) * _now_and_then(BACK + 0.5, 0.8)
	loser.rotation = PI + wag
	loser.position = ground + Vector2(sin(wag) * 100.0, 72.0 - _head_high - SKY * (1.0 - down * down))
	_bury_below(ground.y + 6.0)
	if down < 1.0:
		return
	_bump("planted", ground, 0.9)
	_heap(ground + Vector2(0, 4), Vector2(0.86, 0.3))
	_winner_does(Fighter.State.READY)
	var brought := smoothstep(2.35, 2.55, _time)
	if _is_between(2.3, 2.62):
		winner.grip = winner.position + Vector2(way * 74.0, -30.0)
	_put("biscuit/bone", winner.paw_place().lerp(ground + Vector2(-way * 128.0, -12.0), brought), 0.5, -0.2 * way)
	if _time > 2.6:
		# Again! Again!
		_winner_does(Fighter.State.WON)


# ---- Marmalade ----

## Cats hate this. She'd know.
func bath_time(ground: Vector2) -> void:
	const SIZE := 1.3
	var rim := ground.y - _height("marmalade/tub") * SIZE + 70.0
	var drop := _drop(HIT, 0.36)
	_go(ground - Vector2(way * 206.0, 0), 1.2, 0.3)
	winner.z_index = int(_is_between(1.2, 2.65))
	if _time > 0.6:
		_stand("marmalade/tub", ground + Vector2(0, 10.0 - drop - _settle(HIT, 14.0)), SIZE).rotation = _wobble(HIT, 0.05)
	if _time < HIT:
		return
	_land(ground, "splash", 0.7)
	if _once("wet"):
		_splash(ground + Vector2(0, -110), Color("8fd4f5"), 22, 110.0)
	# One paw on the head, and down.
	var under := smoothstep(1.62, 1.74, _time) * (1.0 - smoothstep(2.14, 2.26, _time))
	_sit_in(ground.x, rim, 1.5 - 1.65 * under)
	_rival_does(Fighter.State.READY if _time > 1.3 else Fighter.State.STUNNED, PetRig.Face.HURT if _time < 1.25 else PetRig.Face.SCARED if _time < 2.0 else PetRig.Face.ROAR if _time < 3.2 else PetRig.Face.CALM)
	loser.position.x += sin(_clock * 26.0) * 5.0 * float(_time < 1.6)
	_go(ground - Vector2(way * 256.0, 0), 2.62, 0.2)
	if _is_between(1.35, 2.0):
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
		winner.grip = loser.head_place() + Vector2(-way * 12.0, -40.0)
		winner.grip.y = minf(winner.grip.y, rim + 6.0)
	elif _is_between(2.0, 2.65):
		# Ew. Wet.
		_winner_does(Fighter.State.READY, PetRig.Face.HURT)
		winner.position.x -= way * 26.0 * _at(2.0, 0.1)
		winner.grip = winner.position + Vector2(way * (64.0 + 14.0 * sin(_clock * 44.0)), -120.0)
		if randf() < _delta * 30.0:
			_splash(winner.paw_place(), Color("8fd4f5"), 1, 12.0)
	_cue(1.64, "glug", 1.0, -3.0)
	if _is_between(1.75, 2.1) and randf() < _delta * 20.0:
		_add_effect("ring", Vector2(ground.x + randf_range(-50.0, 50.0), rim - 6.0), FOAM, 0.4, 0.4)
	if _time > 2.18:
		_cue(2.18, "splash", 1.4, -8.0)
		_beard()
		_put("duck", loser.head_place() + Vector2(way * 4.0, -70.0), 0.3, 0.08 * sin(_clock * 3.0)).scale.x *= -way


func _beard() -> void:
	var chin := loser.head_place() + Vector2(-way * 14.0, 40.0)
	for i in 5:
		_dot(chin + Vector2((i - 2) * 19.0, 12.0 - absf(i - 2.0) * 9.0 + 8.0 * float(i == 2)), 17.0 - absf(i - 2.0) * 2.0, FOAM)
	for i in 5:
		var at := chin + Vector2((i - 2) * 19.0, 10.0 - absf(i - 2.0) * 9.0 + 6.0 * float(i == 2))
		_drawings.append(func() -> void: draw_circle(at, 14.0, FOAM))


## A cat, a shelf, and something on the shelf.
func off_the_shelf(ground: Vector2) -> void:
	const HIGH := 150.0
	const PUSHES: Array[Vector2] = [Vector2(1.05, 36.0), Vector2(1.52, 72.0), Vector2(2.12, 150.0)]
	var up := HIGH * ease(_at(0.45, 0.4), 0.3)
	_shelf(ground - Vector2(way * 25.0, 0), 210.0, up)
	var pushed := 0.0
	var paw := 0.0
	for push in PUSHES:
		var part := _at(push.x, 0.15)
		if part > 0.0:
			_bump("push %.1f" % push.x, ground + Vector2(way * push.y, -up), 0.15, "scrape")
		pushed = lerpf(pushed, push.y, part)
		paw = maxf(paw, part * (1.0 - _at(push.x + 0.24, 0.14)))
	var leaves := smoothstep(2.6, 3.0, _time)
	var hand := _put("paw", ground + Vector2(way * (pushed - 172.0 - 60.0 * (1.0 - paw) - 300.0 * (1.0 - _at(0.7, 0.25)) - 420.0 * leaves), -up - 74.0), 1.0)
	hand.scale.x *= way
	hand.modulate.a = _at(0.7, 0.1) * (1.0 - leaves)
	_winner_does(Fighter.State.READY, PetRig.Face.CALM)
	for push in PUSHES:
		if _is_between(push.x - 0.12, push.x + 0.3):
			winner.grip = winner.position + Vector2(way * (62.0 + 26.0 * _at(push.x, 0.12)), -100.0)
	if _is_between(1.72, 2.06):
		# Looks at you first. Yes, you.
		winner.face = PetRig.Face.SHUT if _time > 1.94 else PetRig.Face.CALM
		winner.rotation = -way * 0.1
	if _time > 2.9:
		_winner_does(Fighter.State.WON)
	var over := _time - PUSHES[-1].x - 0.15
	if over < 0.0:
		_rival_does(Fighter.State.READY, PetRig.Face.CALM if _time < 0.6 else PetRig.Face.SCARED)
		loser.position = ground + Vector2(way * pushed, -up)
		if paw > 0.5:
			loser.position.x += sin(_clock * 50.0) * 3.0
		return
	# Looks, and then falls.
	var drop := _at(PUSHES[-1].x + 0.33, 0.2)
	_cue(PUSHES[-1].x + 0.3, "slide_down", 1.6, -8.0)
	_rival_does(Fighter.State.STUNNED if drop > 0.0 else Fighter.State.READY, PetRig.Face.SCARED if drop < 1.0 else PetRig.Face.HURT)
	loser.position = ground + Vector2(way * (pushed + 20.0 * drop), -up * (1.0 - drop * drop))
	if drop >= 1.0:
		_land(loser.position)
		_squash(1.3, 0.3 + 0.14 * exp(-(over - 0.4) * 4.0) * sin(over * 30.0) + 0.1 * _at(3.0, 0.5))
		_dazed = loser.position + Vector2(0, -110.0)


## Nobody touches it but her.
func ball_of_yarn(ground: Vector2) -> void:
	const SIZE := 1.18
	const SWATS: Array[float] = [1.62, 1.92, 2.2]
	_go(ground - Vector2(way * 128.0, 0), 0.15, 0.3)
	_circle(0.45, 0.55, 2.0)
	if _time > 0.98:
		winner.position = ground - Vector2(way * 165.0, 0)
	var wound := _at(0.5, 0.5)
	var radius := _bottom("yarn") * SIZE
	if _time < HIT:
		_cue(0.5, "whoosh", 1.2, -10.0)
		_cue(0.75, "whoosh", 1.4, -10.0)
		_rival_does(Fighter.State.STUNNED if wound > 0.1 else Fighter.State.READY, PetRig.Face.SCARED)
		# More and more of it, from the feet up.
		for i in int(wound * 13.0):
			var y := -10.0 - i * 15.0
			var wide := 78.0 + 12.0 * sin(i * 1.9)
			var strand := PackedVector2Array()
			for j in 9:
				strand.append(ground + Vector2(lerpf(-wide, wide, j / 8.0), y + 22.0 * sin(j / 8.0 * PI) - 8.0 * (i % 2) * (j / 4.0 - 1.0)))
			_line(strand, YARN if i % 2 else YARN.darkened(0.12), 11.0)
		if wound > 0.0:
			_string(winner.paw_place(), ground + Vector2(0, -20.0 - 170.0 * wound), YARN, 5.0)
		return
	_land(ground, "pop", 0.4)
	loser.modulate.a = 0.0
	# There and back, from one paw to the other.
	var out := 0.0
	for i in SWATS.size():
		var t := _time - SWATS[i]
		if t > 0.0:
			out = (96.0 - 12.0 * i) * sin(clampf(t / 0.28, 0.0, 1.0) * PI)
			_bump("swat %d" % i, ground + Vector2(-way * 90.0, -90.0), 0.25, "thump")
	var ball := ground + Vector2(way * out, 6.0 - radius)
	var turn := out / radius * way
	var give := 0.0
	if _time < 2.42:
		for at in SWATS:
			if _is_between(at - 0.2, at + 0.12):
				_strike(MoveData.Motion.SWAT, at, 0.16, 0.14)
		if _is_between(1.05, 1.42):
			acting.act_out(Fighter.State.READY)
	_leap(ball - Vector2(0, radius - 34.0), 2.44, 0.24, 90.0)
	if _time > 2.68:
		_bump("sits", ball, 0.25)
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
		give = 0.1 + _wobble(2.68, 0.1)
	winner.z_index = 1
	var yarn := _put("yarn", ball + Vector2(0, radius * give * 0.8), SIZE, turn)
	yarn.scale *= Vector2(1.0 + give * 0.6, 1.0 - give * 0.8)
	# It's in there. It would like to come out.
	var look := Vector2(-way * 0.3, 0.1) if _time < 2.45 else Vector2(0, -0.45)
	if fmod(_time, 1.9) > 0.12:
		var eyes: Array[Vector2] = []
		for side: float in [-1.0, 1.0]:
			eyes.append(ball + Vector2(side * 24.0 - way * 8.0, -8.0 + radius * give).rotated(turn * 0.35))
		_draw_eyes(eyes, 17.0, look)
	var hand := ball + (Vector2(way * 100.0, 14.0 + 12.0 * sin(_clock * 13.0) * float(_time > 1.3))).rotated(turn * 0.35)
	_line(PackedVector2Array([ball + Vector2(way * 78.0, 18.0).rotated(turn * 0.35), hand]), suffering.pet.color, 13.0)
	_dot(hand, 12.0, suffering.pet.color.lightened(0.12))
	_string(ball + Vector2(way * 40.0, radius - 6.0), ground + Vector2(way * 210.0, 4.0), YARN, 5.0, 14.0)


# ---- Matilda ----

## Not enough postage.
func airmail(ground: Vector2) -> void:
	const LANDS := 2.6
	_leap(ground - Vector2(way * 122.0, 0), 0.2, 0.3, 80.0)
	_leap(_home, 1.36, 0.3, 100.0)
	if _is_between(0.42, 0.72):
		_winner_does(Fighter.State.READY)
		winner.grip = loser.head_place() + Vector2(-way * 26.0, -26.0)
	if _is_between(0.72, 1.32):
		_strike(MoveData.Motion.UPPERCUT, HIT, 0.28, 0.3)
	if _time > 0.58:
		_bump("stamped", loser.head_place(), 0.2, "thump")
	if _time < HIT:
		if _time > 0.58:
			_postage()
		return
	_land(ground)
	_cue(1.05, "slide_up", 1.0, -6.0)
	if _time < 1.85:
		_fly_off(_at(HIT, 0.5))
		_postage()
		if _time > 1.4:
			_winner_does(Fighter.State.READY, PetRig.Face.CALM)
		return
	var t := _at(1.85, LANDS - 1.85)
	var head := winner.position + Vector2(0, -196.0)
	var rest := head + Vector2(0, 4.0)
	var swing := sin(_time * 5.0) * 0.16 * (1.0 - t)
	var at := Vector2(head.x + sin(_time * 5.0) * 60.0 * (1.0 - t), rest.y - 420.0 * (1.0 - t))
	var tilt := swing + _wobble(LANDS, 0.14) + 0.03 * sin(_clock * 2.4) * float(t >= 1.0)
	_cue(1.9, "slide_down", 0.7, -12.0)
	# Comes down in no hurry, with a look over the edge.
	var peek := smoothstep(LANDS + 0.25, LANDS + 0.45, _time) + 0.5 * float(_time < LANDS)
	loser.modulate.a = 1.0
	loser.scale *= 0.62
	loser.rotation = tilt
	loser.position = at + Vector2(0, _head_high * 0.62 - lerpf(50.0, 128.0, minf(peek, 1.0)))
	_rival_does(Fighter.State.READY, PetRig.Face.CALM)
	_bury_below(at.y + 4.0)
	z_index = 1
	var open := 1.0 - _at(LANDS + 0.05, 0.35)
	var chute := _put("parachute", at + Vector2(0, -182.0).rotated(tilt) + Vector2(way * 130.0 * (1.0 - open), 90.0 * (1.0 - open)), 1.0, tilt + way * 1.2 * (1.0 - open))
	chute.modulate.a = open
	chute.scale.y *= 0.3 + 0.7 * open
	_stand("parcel", at + Vector2(0, 8.0), 0.56).rotation = tilt
	if t >= 1.0:
		_bump("delivered", rest, 0.6)
		_winner_does(Fighter.State.STUNNED if _time < LANDS + 0.3 else Fighter.State.READY, PetRig.Face.HURT if _time < LANDS + 0.7 else PetRig.Face.CALM)
		_squash_winner(LANDS)
	else:
		_winner_does(Fighter.State.READY, PetRig.Face.CALM if _time < 2.4 else PetRig.Face.SCARED)


func _postage() -> void:
	var at := loser.head_place() + Vector2(0, -28.0).rotated(loser.rotation) * absf(loser.scale.y) / _tall
	if loser.modulate.a > 0.0:
		_put("card", at, 0.27 * absf(loser.scale.y) / _tall, loser.rotation - 0.15)
		_put("matilda/boomerang", at, 0.17 * absf(loser.scale.y) / _tall, loser.rotation - 0.15)


## Into the screen, and slowly down it.
func say_cheese(ground: Vector2) -> void:
	const GLASS := 1.32
	const SLIDES := 1.95
	const GONE := 2.95
	_cheers_at = 3.65
	_leap(ground - Vector2(way * 132.0, 0), 0.35, 0.3, 90.0)
	_leap(_home, 1.4, 0.3, 80.0)
	if _is_between(0.66, 1.36):
		_strike(MoveData.Motion.UPPERCUT, HIT, 0.3, 0.3)
	if _time < HIT:
		return
	_land(ground)
	var view := get_viewport().get_canvas_transform().affine_inverse()
	var screen := get_viewport_rect().size
	var middle := view * (screen * Vector2(0.5, 0.45))
	var near := view.get_scale().x # Large on screen, however far the camera is.
	var out := _at(HIT, GLASS - HIT)
	if _time > GONE:
		_crash(Vector2(_in_view(ground.x, 190.0), ground.y), _time - GONE)
		return
	var slide := maxf(0.0, _time - SLIDES)
	_rival_does(Fighter.State.STUNNED, PetRig.Face.SCARED if out < 1.0 else PetRig.Face.HURT if _time < SLIDES else PetRig.Face.CALM)
	loser.z_index = 3
	z_index = 4
	var at := (ground + Vector2(0, -MIDDLE)).lerp(middle, out) + Vector2(0, (120.0 * slide + 640.0 * slide * slide) * near)
	_hold_loser(at, way * (1.0 - out) * 8.0 + 0.12 * way, lerpf(1.0, 3.3 * near, out * out))
	if out < 1.0:
		return
	_bump("glass", middle, 0.9, "crack")
	_cue(GLASS + 0.02, "smack", 0.8, -4.0)
	_cue(SLIDES + 0.05, "squeak", 0.6, -4.0)
	_cue(SLIDES + 0.45, "squeak", 0.5, -4.0)
	# Squashed flat against it at first.
	var flat := exp(-(_time - GLASS) * 6.0)
	_squash(1.0 + 0.3 * flat, 1.0 - 0.2 * flat)
	var corner := middle + Vector2(way * 262.0, -196.0) * near
	_drawings.append(func() -> void:
		for i in 7:
			var arm := Vector2.from_angle(i * 0.9 + 0.3) * near
			var bend := arm * (34.0 + 9.0 * (i % 3)) + arm.orthogonal() * (9.0 if i % 2 else -9.0)
			var crack := PackedVector2Array([corner, corner + bend, corner + arm * (78.0 + 24.0 * (i % 3))])
			draw_polyline(crack, Style.INK, 11.0 * near, true)
			draw_polyline(crack, Color.WHITE, 6.0 * near, true))
	var flash := 1.0 - _at(GLASS, 0.22)
	if flash > 0.0:
		_drawings.append(func() -> void: draw_rect(Rect2(view * Vector2.ZERO, screen * near), Color(1, 1, 1, 0.85 * flash)))


## There's always room for one more.
func pouch_potato(ground: Vector2) -> void:
	const SMALL := 0.5
	_go(ground - Vector2(way * 200.0, 0), 0.2, 0.4)
	var hop := 0.0
	for at: float in [1.62, 2.02]:
		hop = maxf(hop, sin(_at(at, 0.32) * PI))
		if _time > at:
			_bump("hop %.1f" % at, winner.position, 0.0, "boing")
	if _time > 1.4:
		_winner_does(Fighter.State.READY if hop <= 0.0 else Fighter.State.HOP, PetRig.Face.CALM)
	winner.position.y -= 60.0 * hop
	var belly := winner.position + Vector2(way * 8.0, -36.0)
	if _time > 0.55:
		var pouch := _put("pouch", belly, 0.5 * ease(_at(0.55, 0.2), 0.4), 0.0)
		pouch.scale.y *= 1.0 + 0.16 * hop
	if _is_between(0.6, HIT):
		# Come on in.
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
		winner.grip = winner.position + Vector2(way * (74.0 + 16.0 * sin(_clock * 18.0)), -100.0)
	if _time < 0.8:
		return
	winner.z_index = 0
	loser.z_index = 1
	z_index = 2
	var t := _at(0.8, 0.42)
	loser.scale *= lerpf(1.0, SMALL, t)
	loser.position = _arc(ground, belly + Vector2(0, _head_high * SMALL - 44.0), t, 190.0)
	loser.rotation = way * -TAU * t
	_rival_does(Fighter.State.STUNNED, PetRig.Face.SCARED)
	if t < 1.0:
		return
	_land(belly, "boing", 0.2)
	loser.rotation = 0.05 * sin(_clock * 3.0)
	_show_tail(loser, false)
	loser.position.y += -14.0 * sin(hop * PI) + 14.0 * maxf(0.0, _wobble(1.22, 1.0, 20.0, 6.0))
	_bury_below(belly.y + 6.0)
	_rival_does(Fighter.State.READY, PetRig.Face.SCARED if _time < 1.55 or hop > 0.0 else PetRig.Face.ROAR if _time < 2.4 else PetRig.Face.CALM)
	if _is_between(2.38, 3.1):
		# There, there.
		var pat := absf(sin((_time - 2.38) * 13.0))
		_winner_does(Fighter.State.READY, PetRig.Face.SHUT)
		winner.grip = loser.head_place() + Vector2(way * 16.0, -16.0 - 18.0 * pat)
		loser.position.y += 6.0 * (1.0 - pat)
	elif _time > 3.1:
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)


# ---- Monty ----

## You shouldn't have.
func gift_wrapped(ground: Vector2) -> void:
	_go(ground - Vector2(way * 128.0, 0), 0.15, 0.3)
	_circle(0.45, 0.55, 2.0)
	if _time > 0.98:
		winner.position = ground - Vector2(way * 172.0, 0)
	var wrapped := _at(0.5, 0.5)
	if wrapped > 0.0:
		_paint(Look.PAPER, 230.0 * wrapped - 10.0)
		_cue(0.5, "scrape", 1.6, -10.0)
		_cue(0.75, "scrape", 1.9, -10.0)
	if _time < HIT:
		loser.is_frozen = wrapped > 0.6
		loser.face = PetRig.Face.SCARED
		return
	_land(ground, "zip", 0.4)
	_rival_does(Fighter.State.GUARD, PetRig.Face.SHUT)
	loser.is_frozen = _time > 1.2
	var hop := sin(_at(2.42, 0.24) * PI) + 0.7 * _now_and_then(3.6, 0.22)
	loser.position.y -= 46.0 * hop
	if _time > 2.66:
		_bump("hopped", ground, 0.2)
	_cue(2.42, "boing", 1.4, -8.0)
	loser.rotation = _wobble(2.66, 0.08) + _wobble(1.62, 0.05)
	loser.position.x += 2.5 * sin(_clock * 30.0) * float(_is_between(1.1, 1.4))
	var up := loser.head_place() + Vector2(0, -66.0).rotated(loser.rotation)
	# A ribbon round the middle, and the bow on top.
	var tied := _at(1.35, 0.25)
	if tied > 0.0:
		var ribbon := loser.position + Vector2(0, -52.0)
		var band := PackedVector2Array()
		for i in 9:
			var t := i / 8.0 * tied
			band.append(ribbon + Vector2(-47.0 + 94.0 * t, 9.0 * sin(t * PI)))
		_line(band, Color("ffcf3a"), 13.0)
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
		if _time < 1.75:
			winner.grip = up + Vector2(-way * 30.0, 10.0 + 12.0 * sin(_clock * 30.0))
	if _time > 1.6:
		_bump("bow", up, 0.0, "pop")
		_put("bow", up, 0.62 * (1.0 + _wobble(1.6, 0.5, 26.0, 7.0)), loser.rotation)
	if _time > 1.95:
		var tag := loser.position + Vector2(way * 82.0, -100.0)
		_string(loser.position + Vector2(way * 40.0, -60.0), tag - Vector2(way * 40.0, 0), Color("ffcf3a"), 3.0)
		_sign("To: nobody", tag + Vector2(way * 22.0, 0), 23, _wobble(1.95, 0.5, 14.0, 4.0) + 0.08)
		_cue(1.95, "chime", 1.0, -10.0)


## Turn the crank.
func jack_in_the_box(ground: Vector2) -> void:
	const SIZE := 1.14
	const OPENS := 1.72
	const SHUTS := 2.62
	const AGAIN := 3.6
	var rim := ground.y - _height("jack_box") * SIZE + 20.0
	var drop := _drop(HIT, 0.36)
	_go(ground - Vector2(way * 205.0, 0), 1.0, 0.25)
	if _time > 0.62:
		var box := _stand("jack_box", ground + Vector2(0, 8.0 - drop - _settle(HIT, 14.0)), SIZE)
		box.scale.x *= -way # The crank is on Monty's side.
		box.rotation = 0.05 * sin(_clock * 60.0) * _at(1.2, 0.5) * float(_time < OPENS) + _wobble(OPENS, 0.08) + _wobble(SHUTS, 0.08) + 0.03 * sin(_clock * 40.0) * _now_and_then(3.5)
	if _time < HIT:
		return
	_land(ground, "smack", 0.8)
	var crank := ground + Vector2(-way * 128.0, -96.0)
	if _is_between(1.16, OPENS + 0.1):
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
		winner.grip = crank + Vector2.from_angle(way * (_time - 1.16) * 15.0) * 22.0
		for i in 4:
			_cue(1.2 + i * 0.13, "chime", [0.8, 0.9, 1.0, 0.9][i], -10.0)
	elif _time > OPENS and _time < 2.3:
		_winner_does(Fighter.State.READY)
	if _time < OPENS:
		loser.modulate.a = 0.0
		return
	var lid := Vector2(ground.x, rim)
	_bump("open", lid, 0.6, "boing")
	var out := _time - OPENS
	var is_again := _is_between(AGAIN, AGAIN + 0.62)
	if is_again:
		# By itself this time.
		_bump("again", lid, 0.5, "boing")
		_winner_does(Fighter.State.HOP if _time < AGAIN + 0.3 else Fighter.State.READY, PetRig.Face.SCARED)
		winner.position -= Vector2(way * 20.0, 60.0 * sin(_at(AGAIN, 0.3) * PI))
	if _time < SHUTS or is_again:
		var high := 132.0 + 116.0 * exp(-out * 1.7) * cos(out * 13.0) if out > 0.1 else 2300.0 * out
		if is_again:
			high = 190.0 * sin(_at(AGAIN, 0.62) * PI)
		var lean := sin(out * 6.0) * 0.24
		var seat := lid + Vector2(sin(lean) * high, -high)
		loser.scale *= 0.74
		loser.position = seat
		loser.rotation = lean
		_rival_does(Fighter.State.STUNNED, PetRig.Face.SCARED)
		_spring(lid, seat)
		if _is_between(SHUTS - 0.12, SHUTS):
			loser.position = seat.lerp(lid + Vector2(0, 100.0), _at(SHUTS - 0.12, 0.12))
		return
	# Back inside. Nearly all of it.
	_bump("shut", lid, 0.4, "thump")
	_sit_in(ground.x, rim, 1.15 + 0.14 * _now_and_then(4.6))
	_rival_does(Fighter.State.READY, PetRig.Face.HURT if _time < 3.3 or _time > AGAIN else PetRig.Face.CALM)


## From Grandma, with love.
func ugly_sweater(ground: Vector2) -> void:
	const OUT := 1.72
	if _time < HIT:
		# Out of his coils, and over the rival's head.
		if _time < 0.62:
			_winner_does(Fighter.State.READY, PetRig.Face.CALM)
		else:
			_strike(MoveData.Motion.THROW, 0.66, 0.2, 0.3)
		var t := _at(0.62, HIT - 0.62)
		if _time > 0.3:
			_put("sweater", _arc(winner.paw_place() + Vector2(way * 14.0, -10.0), ground + Vector2(0, -122.0), t, 210.0), lerpf(0.42 * _at(0.3, 0.12), 1.0, t), way * TAU * ease(t, 0.6) + 0.1 * sin(_clock * 9.0))
		return
	_land(ground, "", 0.2)
	_cue(HIT, "whoosh", 0.8, -4.0)
	if _time < OUT:
		# Where is the hole for the head?
		var push := Vector2(sin(_time * 31.0), cos(_time * 23.0))
		_rival_does(Fighter.State.GUARD, PetRig.Face.SHUT)
		_squash(1.0, 0.86)
		loser.position.x += push.x * 14.0
		var finds := 0.34 * _at(1.18, 0.08) + 0.3 * _at(1.36, 0.08) + 0.36 * _at(1.54, 0.12)
		push *= 1.0 - 0.7 * minf(1.0, finds * 3.0)
		var wool := _put("sweater", loser.position + Vector2(push.x * 16.0, -88.0 + push.y * 9.0), 1.0, push.x * 0.17)
		wool.scale *= Vector2(1.0 + 0.16 * push.y, 1.0 - 0.17 * push.y)
		wool.skew = 0.22 * cos(_time * 27.0) * (1.0 - minf(1.0, finds * 3.0))
		# First an ear finds the way out, then half a face, and then all of it.
		if finds > 0.0:
			loser.z_index = 1
			wool.position.y += 24.0 * finds
			# It can only come out where the collar is.
			var collar := wool.position + Vector2(0, -50.0 * wool.scale.y / absf(wool.scale.x)).rotated(wool.rotation)
			loser.position = Vector2(collar.x, collar.y + lerpf(_head_high * 0.86 + 34.0, 74.0, finds))
			_bury_below(collar.y)
			# It is a tight one.
			loser.scale.x *= 0.62
			var front := _put("sweater_front", wool.position, 1.0, wool.rotation)
			front.scale = wool.scale
			front.skew = wool.skew
			front.z_index = 2
			loser.face = PetRig.Face.SHUT if finds < 0.9 else PetRig.Face.HURT
			_cue(1.18, "pop", 1.5, -12.0)
			_cue(1.36, "pop", 1.3, -10.0)
		if _once("bulge %d" % int(_time * 6.0)):
			_hear("scrape", 2.0, -18.0)
		return
	if _once("on"):
		_hear("pop")
		Wardrobe.put_on(loser, SWEATER)
		boom.emit(ground, 0.25, false)
		_puffs(ground + Vector2(0, -90.0), Color("ffd0c8"), 4, 50.0)
	loser.position.y -= 40.0 * (1.0 - pow(_at(OUT, 0.12), 2.0))
	loser.scale *= Vector2(1.0, 1.0 + _wobble(OUT, 0.2))
	# Looks down at it. Then at you.
	var down := _is_between(2.0, 2.45)
	_rival_does(Fighter.State.READY, PetRig.Face.SCARED if _time < 2.0 else PetRig.Face.CALM if down else PetRig.Face.ROAR if _time < 3.3 or _now_and_then(4.0, 0.7) > 0.0 else PetRig.Face.CALM)
	loser.rotation = -way * 0.13 * float(down)
	if _time > 2.36:
		if _once("both"):
			_hear("chime")
			Wardrobe.put_on(winner, SWEATER)
			_puffs(winner.position + Vector2(0, -90.0), Color("ffd0c8"), 4, 50.0)
		_winner_does(Fighter.State.WON)


const SWEATER: Array = ["", "ugly_sweater", 0, 0, 0, "", Color("d8413c"), Color("4fae5a")]


# ---- Peanut ----

## His spare one.
func hamster_ball(ground: Vector2) -> void:
	const SIZE := 1.32
	var radius := _bottom("peanut/ball") * SIZE
	var far := _room(900.0, 150.0) # As far as the fence.
	# Rolls in, swallows the rival, and off they go.
	var x := lerpf(_home.x + way * 60.0, ground.x, _at(0.55, 0.45))
	var runs := smoothstep(1.2, 1.75, _time)
	var back := ease(_at(1.75, 0.7), 0.7)
	x += way * (far * runs - (far + 30.0) * back)
	# Another push later on, and it never stops for good.
	var late := maxf(0.0, _time - 3.0)
	x += way * minf(260.0, far) * sin(minf(late / 1.1, 1.0) * PI) if late > 0.0 else 0.0
	_cue(3.0, "whoosh", 0.9, -8.0)
	var ball := Vector2(x, ground.y + 6.0 - radius)
	var turn := (x - ground.x) / radius
	if _time < 0.55:
		_strike(MoveData.Motion.SHOVE, 0.55, 0.3)
	elif _time < 2.3:
		acting.act_out(Fighter.State.READY)
	if _is_between(2.3, 3.2):
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
		winner.position.x = ground.x - way * 206.0
		winner.grip = Vector2(x - way * (radius - 6.0), ground.y - 92.0)
	_go(ground - Vector2(way * 206.0, 0), 1.7, 0.5)
	if _time > 0.5:
		_put("peanut/ball", ball, SIZE, turn).modulate = Color(0.75, 0.97, 1.0, 0.62)
		for ring: Array in [[radius, 11.0, Style.INK], [radius, 5.0, Color("c8f4ff")]]:
			_drawings.append(func() -> void: draw_arc(ball, ring[0], 0.0, TAU, 48, ring[2], ring[1], true))
		var shine := ball + Vector2(-radius * 0.46, -radius * 0.5)
		_drawings.append(func() -> void: draw_line(shine, shine + Vector2(26.0, -22.0), Color(1, 1, 1, 0.9), 11.0, true))
	if _time < HIT:
		return
	_land(ground, "boing", 0.5)
	loser.scale *= 0.84
	_show_tail(loser, false)
	if _time < 1.75:
		_rival_does(Fighter.State.DASH if _time > 1.15 else Fighter.State.STUNNED, PetRig.Face.SCARED)
		suffering.speed = way * 3.0
		suffering.facing = way
		loser.walk(700.0 * _delta)
		loser.position = Vector2(x, ground.y - 12.0)
		if randf() < _delta * 12.0:
			_sweat()
		return
	_bump("fence", ball + Vector2(way * radius, 0), 0.6, "block")
	if _time < 2.45:
		# Its legs gave up. The ball did not.
		_rival_does(Fighter.State.STUNNED, PetRig.Face.HURT)
		_hold_loser(ball, turn * 2.4)
		_cue(1.8, "slide_down", 1.2, -10.0)
		return
	_rival_does(Fighter.State.DIZZY if late <= 0.0 or late > 1.1 else Fighter.State.DASH, PetRig.Face.HURT if _time < 3.0 else PetRig.Face.SCARED if late < 1.3 else PetRig.Face.CALM)
	if late > 0.0 and late < 1.1:
		suffering.speed = way * 3.0
		suffering.facing = way if late < 0.55 else -way
		loser.walk(700.0 * _delta)
	loser.position = Vector2(x, ground.y - 10.0)
	loser.rotation = 0.3 * sin(late * 5.7) * float(late < 1.1)
	if late <= 0.0 or late > 1.1:
		_dazed = Vector2(x, ground.y - 190.0)


## Until the legs can't keep up.
func leg_day(ground: Vector2) -> void:
	const TIRED := 1.72
	const THROWN := 2.38
	var fence := _room(300.0, 100.0)
	# Leaves some room to fall into.
	_go(_home - Vector2(way * 50.0, 0), 0.4, 0.3)
	ground.x -= way * 80.0 * smoothstep(0.42, 0.75, _time)
	var size := 1.4 * ease(_at(0.5, 0.35), 0.4)
	var middle := ground + Vector2(0, -(_bottom("run_wheel") + 10.0) * size)
	var speed := _time - HIT
	var turn := maxf(0.0, minf(speed, TIRED - HIT))
	var over := maxf(0.0, minf(_time, THROWN) - TIRED) * TAU * 1.9 / (THROWN - TIRED) * 1.0
	var coast := maxf(0.0, _time - THROWN)
	if size > 0.01:
		for side: float in [-1.0, 1.0]:
			var foot := ground + Vector2(side * 96.0 * size / 1.4, 8.0)
			_floor_drawings.append(func() -> void:
				_floor.draw_line(middle, foot, Style.INK, 18.0, true)
				_floor.draw_line(middle, foot, Color("c4cee2"), 10.0, true))
		_put("run_wheel", middle, size, way * (turn * turn * 14.0 + over + 5.0 * (1.0 - exp(-coast * 1.5))), true)
	_winner_does(Fighter.State.READY)
	if _time > 0.45 and _time < 2.75:
		# Faster!
		var blows := _is_between(0.8, 1.0) or _is_between(1.3, 1.5) or _is_between(1.62, 1.8)
		winner.grip = winner.mouth_place() + Vector2(way * 4.0, 0)
		_put("whistle", winner.mouth_place() + Vector2(way * 16.0, 4.0), 0.26 + 0.03 * float(blows)).scale.x *= -way
		for at: float in [0.82, 1.32, 1.62]:
			_cue(at, "whistle", 1.0 + at * 0.2, -7.0)
			if _when(at, "loud %.1f" % at):
				_loud(winner.mouth_place(), 0.7)
	elif _time > 2.75:
		_winner_does(Fighter.State.WON)
	if _time < HIT:
		loser.position.y -= 14.0 * _at(0.7, 0.2)
		return
	if _time < TIRED:
		if _once("starts"):
			_hear("squeak", 0.9, -8.0)
		loser.scale *= 0.74
		var slip := smoothstep(TIRED - 0.3, TIRED, _time)
		loser.position = ground + Vector2(way * (-24.0 + 24.0 * slip) + sin(_time * 22.0) * 7.0, -18.0)
		loser.rotation = way * 0.22
		_rival_does(Fighter.State.DASH, PetRig.Face.CALM if _time < 1.3 else PetRig.Face.SCARED)
		suffering.speed = -way * 5.0
		loser.walk(1100.0 * _delta)
		_sweat()
		return
	_land(ground, "smack", 0.6)
	if _time < THROWN:
		loser.scale *= 0.74
		_rival_does(Fighter.State.STUNNED, PetRig.Face.HURT)
		var rim := middle.distance_to(ground) - 18.0
		loser.position = middle + Vector2(0, rim).rotated(way * over)
		loser.rotation = way * over
		return
	# Out of the wheel. The legs haven't heard yet.
	var to := Vector2(_ground.x + way * clampf(fence, 60.0, 190.0), ground.y)
	var t := _at(THROWN, 0.34)
	_cue(THROWN, "slide_down", 1.7, -8.0)
	_rival_does(Fighter.State.DASH, PetRig.Face.HURT)
	suffering.speed = -way * 5.0
	loser.scale *= 0.88
	loser.walk((1100.0 if _time < 3.6 or _now_and_then(4.2, 0.7) > 0.0 else 160.0) * _delta)
	loser.rotation = -way * (0.34 + 0.04 * sin(_clock * 30.0)) - way * TAU * (1.0 - t)
	loser.position = _arc(middle, to, t, 90.0)
	if t >= 1.0:
		_bump("out", to, 0.6)
		_dazed = loser.head_place() + Vector2(0, -72.0)


## Forty of them, and he had them on him all along.
func snack_attack(ground: Vector2) -> void:
	const COUNT := 40
	const EATS := 1.72
	const DONE := 2.42
	var full := _at(0.25, 0.4) * (1.0 - 0.9 * _at(0.8, 0.75)) + 0.85 * _at(EATS, DONE - EATS)
	winner.head_size = _head_size * (1.0 + 0.34 * full)
	_go(ground - Vector2(way * 215.0, 0), 0.2, 0.4)
	var heap := ground + Vector2(0, 6.0)
	var grown := _at(0.95, 0.6)
	var eaten := _at(EATS, DONE - EATS)
	if _is_between(0.68, 1.6):
		_winner_does(Fighter.State.READY, PetRig.Face.ROAR)
		winner.rotation = way * 0.1
		if _once("rattle %d" % int(_time * 14.0)):
			_hear("block", 1.6 + 0.4 * randf(), -20.0)
	for i in COUNT:
		var t := _at(0.72 + i * 0.019, 0.26)
		if t > 0.0 and t < 1.0:
			var goal := ground + Vector2(sin(i * 2.4) * 90.0, -30.0 - 90.0 * grown * absf(cos(i * 1.7)))
			_put("peanut/seed", _arc(winner.mouth_place(), goal, t, 90.0 + 40.0 * sin(i * 1.3)), 0.34, t * 9.0 + i, false, i)
	var size := 1.12 * grown
	var top := _height("seed_heap") * size
	if grown > 0.0 and eaten < 0.8:
		# Eats his way through it, from his side to the other.
		var pile := _stand("seed_heap", heap, maxf(size, 0.05))
		if pile.material == null:
			pile.material = ShaderMaterial.new()
			pile.material.shader = PAINT
		pile.material.set_shader_parameter("bite", Vector3(heap.x - way * 150.0, heap.y - 60.0, 330.0 * eaten))
	if _time < HIT:
		return
	_land(ground, "crunch", 0.4)
	_rival_does(Fighter.State.GUARD if _time < EATS + 0.3 else Fighter.State.READY, PetRig.Face.HURT if _time < 1.3 else PetRig.Face.SCARED if _time < DONE + 0.2 else PetRig.Face.SHUT if _time < 2.95 else PetRig.Face.CALM)
	# Only the head is out.
	loser.position.y -= maxf(0.0, top + 16.0 - _head_high) * (1.0 - eaten)
	loser.position.x += 5.0 * sin(_clock * 34.0) * float(_time < 1.6)
	if _is_between(EATS - 0.12, DONE + 0.3):
		winner.position.x = lerpf(winner.position.x, ground.x - way * 112.0, smoothstep(EATS - 0.12, DONE, _time))
		_winner_does(Fighter.State.READY, PetRig.Face.ROAR if int(_time * 16.0) % 2 == 0 else PetRig.Face.CALM)
		winner.rotation = way * 0.12
		if _time > EATS and _time < DONE and _once("bite %d" % int(_time * 11.0)):
			_hear("crunch", 1.3 + 0.4 * randf(), -9.0)
			for i in 4:
				_throw_effect("shard", winner.mouth_place() + Vector2(way * 26.0, 0), Color("5a5266"), Vector2(randf_range(-160.0, 160.0), randf_range(-260.0, -60.0)), 0.5, 0.4)
	if _time > DONE and _once("lick"):
		_hear("squeak", 0.7, -6.0)
		_splash(loser.head_place(), Color("bfe8f5"), 6, 24.0)
	if _time > DONE:
		loser.rotation = way * 0.14 * (1.0 - _at(DONE + 0.1, 0.3))
	for i in 6:
		# He didn't quite get them all.
		if eaten > (i + 1) / 7.0:
			_put("peanut/seed", ground + Vector2(sin(i * 2.4) * 112.0, 8.0 + 5.0 * (i % 2)), 0.26, i * 1.7, false, 100 + i)
	if _is_between(3.42, 3.75):
		# Excuse me.
		_cue(3.42, "horn", 0.55, -6.0)
		if _once("burp"):
			_loud(winner.mouth_place(), 1.6)
			for i in 6:
				_throw_effect("shard", winner.mouth_place(), Color("5a5266"), Vector2(way * randf_range(260.0, 520.0), randf_range(-90.0, 40.0)), 0.6, 0.45)
		loser.rotation = way * 0.2 * sin(_at(3.42, 0.33) * PI)
		loser.face = PetRig.Face.HURT
	if _time > DONE + 0.3:
		winner.position.x = lerpf(ground.x - way * 112.0, _home.x, smoothstep(DONE + 0.3, 3.3, _time))
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
		acting.speed = -way * 0.6 * float(_time < 3.3)
		acting.facing = -way if _time < 3.3 else way
		if _is_between(3.42, 3.75):
			winner.face = PetRig.Face.ROAR


# ---- Petunia ----

## Would you like to try our new fragrance?
func perfume_sample(ground: Vector2) -> void:
	const SNIFFS := 1.45
	const KNOWS := 1.95
	const FALLS := 2.42
	var flower := ground + Vector2(-way * 104.0, 6.0)
	if _time < 1.88:
		_stand("daisy", flower, 0.42 * ease(_at(0.2, 0.2), 0.4)).rotation = 0.05 * sin(_clock * 3.0)
	else:
		_stand("daisy_wilted", flower, 0.42).scale.x *= way
	# Excuse me.
	_winner_does(Fighter.State.READY, PetRig.Face.CALM if _time < 0.85 or _time > 1.25 else PetRig.Face.SHUT)
	_go(ground - Vector2(way * 215.0, 0), 0.05, 0.3)
	if _is_between(0.35, 2.1):
		acting.facing = -way
		winner.rotation = -way * 0.18 * _at(0.4, 0.3) * (1.0 - _at(1.7, 0.3))
		winner.position.y -= 6.0 * absf(sin(_clock * 26.0)) * float(_is_between(0.8, HIT))
	if _time > 2.9:
		_winner_does(Fighter.State.WON)
	_cue(HIT, "hiss", 1.5, -4.0)
	if _time > HIT:
		var t := _at(HIT, SNIFFS - HIT)
		var from := winner.position + Vector2(way * 66.0, -70.0)
		var fades := _at(KNOWS + 0.1, 0.5)
		var cloud := _put("stink_cloud", from.lerp(loser.head_place() + Vector2(-way * 124.0, 4.0), ease(t, 0.6)) + Vector2(0, 7.0 * sin(_clock * 4.0)), lerpf(0.16, 0.66, ease(t, 0.5)) + 0.1 * fades, 0.08 * sin(_clock * 3.0))
		cloud.modulate.a = 0.86 * (1.0 - fades)
		cloud.scale.x *= way
	var green := _at(KNOWS, 0.24)
	if green > 0.0:
		_paint(Look.GREEN, 260.0 * green - 10.0)
	if _time < SNIFFS:
		_rival_does(Fighter.State.READY, PetRig.Face.CALM)
		return
	if _time < KNOWS:
		# Sniff, sniff. And then, for a moment, nothing.
		var sniff := absf(sin((_time - SNIFFS) * 22.0)) * float(_time < SNIFFS + 0.22)
		_rival_does(Fighter.State.READY, PetRig.Face.CALM)
		loser.rotation = -way * 0.09 * sniff
		loser.position.y -= 5.0 * sniff
		loser.is_frozen = _time > SNIFFS + 0.24
		_cue(SNIFFS, "squeak", 1.7, -16.0)
		return
	_land(ground, "sad_trombone", 0.3)
	_rival_does(Fighter.State.STUNNED, PetRig.Face.SCARED if _time < FALLS + 0.3 else PetRig.Face.HURT)
	loser.is_frozen = _time > KNOWS + 0.1
	if _time < FALLS:
		loser.position.x += sin(_clock * 60.0) * 4.0
		_squash(1.0 + 0.1 * _at(KNOWS, 0.05), 1.0 + 0.1 * _at(KNOWS, 0.05))
		# Every hair stands on end.
		var middle := loser.position + Vector2(0, -104.0)
		var grown := _at(KNOWS, 0.06)
		_floor_drawings.append(func() -> void:
			for i in 16:
				var arm := Vector2.from_angle(i * TAU / 16.0) * Vector2(1.0, 1.14)
				var from := middle + arm * 62.0
				_floor.draw_line(from, middle + arm * (92.0 + (30.0 if i % 2 else 18.0) * grown), Style.INK, 7.0, true))
		return
	var tip := _at(FALLS, 0.28)
	loser.rotation = way * tip * tip * PI / 2.0
	loser.position = ground + Vector2(way * -50.0 * tip, -44.0 * tip)
	if tip >= 1.0:
		_bump("fell", ground, 0.7)
		if randf() < _delta * 5.0:
			_add_effect("puff", ground + Vector2(way * randf_range(-20.0, 130.0), -90.0), Color("a9d86a"), 1.3, 0.9)
		# The last petal. It couldn't take any more either.
		var drifts := _at(3.2, 0.85)
		if drifts > 0.0 and _time < 4.5:
			var nose := loser.head_place() + Vector2(-way * 6.0, -58.0)
			var petal := _arc(flower + Vector2(0, -56.0), nose, drifts, 120.0) + Vector2(16.0 * sin(drifts * 14.0) * (1.0 - drifts), 0)
			var turned := sin(drifts * 11.0) * (1.0 - drifts)
			_drawings.append(func() -> void:
				draw_set_transform(petal, turned, Vector2(1.0, 0.55))
				draw_circle(Vector2.ZERO, 20.0, Style.INK)
				draw_circle(Vector2.ZERO, 14.0, Color.WHITE)
				draw_set_transform(Vector2.ZERO))
			_cue(3.2, "slide_down", 1.8, -16.0)
		if _time > 4.05:
			# That tickles.
			loser.face = PetRig.Face.SHUT if _time < 4.5 else PetRig.Face.HURT
			loser.position.y -= 34.0 * sin(_at(4.5, 0.22) * PI)
			_cue(4.5, "hiss", 1.8, -5.0)
			if _is_between(4.5, 4.6):
				_throw_effect("puff", loser.head_place(), Color("a9d86a"), Vector2(way * randf_range(60.0, 260.0), randf_range(-320.0, -160.0)), 1.4, 0.5)


## A cloud of pine, and over it goes.
func pine_fresh(ground: Vector2) -> void:
	const HOLDS := 1.72
	_go(ground - Vector2(way * 212.0, 0), 0.1, 0.4)
	var is_on := _is_between(0.72, 1.25)
	_winner_does(Fighter.State.READY, PetRig.Face.SHUT if _time > 0.6 else PetRig.Face.CALM)
	if _time < 2.0:
		winner.grip = winner.position + Vector2(way * 84.0, -84.0 + 4.0 * sin(_clock * 50.0) * float(is_on))
		var can := _in_paw("spray", Vector2(way * 8.0, 10.0), 0.52, way * 0.1)
		can.scale.x *= -way
	_cue(0.72, "hiss", 1.0, -3.0)
	_cue(1.24, "hiss", 1.15, -3.0)
	if is_on:
		var nozzle := winner.paw_place() + Vector2(way * 34.0, -36.0)
		for i in 2:
			if randf() < _delta * 18.0:
				_throw_effect("puff", nozzle + Vector2(0, 40.0), [Color("bff0d8", 0.5), Color("fff6e3", 0.5), Color("8fdcb0", 0.5)].pick_random(), Vector2(way * randf_range(250.0, 420.0), randf_range(60.0, 170.0)), randf_range(0.9, 1.5), 0.5)
				_add_effect("leaf", ground + Vector2(randf_range(-80.0, 80.0), randf_range(-210.0, -40.0)), Color("6cc04a"), 0.8, 0.5)
	if _time < HIT:
		return
	_land(ground, "", 0.2)
	var green := _at(HIT, HOLDS - HIT)
	_paint(Look.PINE, 260.0 * green)
	if _time < HOLDS:
		_rival_does(Fighter.State.GUARD if _time < 1.4 else Fighter.State.STUNNED, PetRig.Face.SCARED if _time < 1.5 else PetRig.Face.HURT)
		return
	# Stiff as a board.
	var tip := _at(HOLDS + 0.16, 0.32)
	_rival_does(Fighter.State.READY, PetRig.Face.HURT)
	loser.is_frozen = _time > HOLDS + 0.12
	loser.rotation = way * (tip * tip * PI / 2.0 + _wobble(HOLDS + 0.48, 0.07))
	loser.position = ground + Vector2(way * -60.0 * tip, -46.0 * tip)
	if tip < 1.0:
		return
	_bump("tipped", ground, 0.7)
	if randf() < _delta * 6.0:
		_add_effect("ray", ground + Vector2(way * randf_range(-40.0, 170.0), randf_range(-120.0, -20.0)), Color("eafff2"), 0.8, 0.6)
	var toe := loser.position + Vector2(way * 2.0, -32.0)
	_go(ground - Vector2(way * 150.0, 0), 2.3, 0.25)
	if _is_between(2.3, 3.0):
		winner.grip = toe + Vector2(-way * 10.0, -20.0)
		winner.face = PetRig.Face.SHUT
	if _time > 2.42:
		var hung := smoothstep(2.5, 2.62, _time)
		_cue(2.6, "chime", 1.2, -8.0)
		var tree := (winner.paw_place() + Vector2(0, 34.0)).lerp(toe + Vector2(-way * 6.0, 42.0), hung)
		_string(tree + Vector2(0, -50.0), toe if hung > 0.9 else winner.paw_place(), Color("fff6e3"), 3.0)
		_put("car_tree", tree, 0.56, 0.2 * sin(_clock * 4.0) * exp(-maxf(0.0, _time - 2.6)) + 0.04 * sin(_clock * 2.0))
	if _is_between(3.0, 4.1):
		# Sniffs. Yes, that will do.
		_winner_does(Fighter.State.READY, PetRig.Face.SHUT)
		winner.rotation = way * (0.12 * _at(3.0, 0.2) * (1.0 - _at(3.4, 0.15)) + 0.12 * absf(sin(_at(3.55, 0.5) * TAU)))
		_cue(3.1, "squeak", 1.7, -14.0)
		_cheers_at = 4.1
	elif _time > 3.0:
		_winner_does(Fighter.State.WON)


## They say it helps.
func tomato_bath(ground: Vector2) -> void:
	const SIZE := 1.12
	const COUNT := 6
	const RISES := 2.3
	var rim := ground.y - _height("wash_tub") * SIZE + 26.0
	var pushed := ease(_at(0.5, 0.32), 0.6)
	_go(ground - Vector2(way * 205.0, 0), 0.2, 0.3)
	if _time < 0.95:
		_strike(MoveData.Motion.SHOVE, 0.66, 0.2)
	var filled := 0
	for i in COUNT:
		var t := _at(1.1 + i * 0.1, 0.22)
		var goal := Vector2(ground.x + sin(i * 2.1) * 44.0, rim - 74.0 + 26.0 * (i % 3))
		if t > 0.0 and t < 1.0:
			_put("tomato", _arc(winner.paw_place(), goal, t, 100.0), 0.34, t * 6.0, false, i)
		elif t >= 1.0:
			filled += 1
			var splat := 1.0 - _at(1.32 + i * 0.1, 0.24)
			if splat > 0.0:
				_put("tomato_splat", goal, 0.5 + 0.25 * (1.0 - splat), i * 1.1, false, i).modulate.a = splat
			if _once("tomato %d" % i):
				_hear("splash", 1.5 + 0.1 * i, -9.0)
				_splash(goal, RED, 7, 24.0)
	if _is_between(1.05, 1.75):
		_strike(MoveData.Motion.THROW, 1.12 + 0.2 * floorf((_time - 1.02) / 0.2), 0.1, 0.1)
	if _time > 0.45:
		_stand("wash_tub", ground + Vector2(-way * (1.0 - pushed) * 180.0, 8.0 - _settle(HIT, 8.0)), SIZE).modulate.a = _at(0.45, 0.06)
		_cue(0.5, "scrape", 0.9, -8.0)
	if _is_between(0.76, HIT):
		var t := _at(0.76, HIT - 0.76)
		loser.position = _arc(ground, Vector2(ground.x, rim + 58.0), t, 170.0)
		loser.rotation = way * t * TAU
		_squash(1.0 - 0.14 * t, 1.0 - 0.14 * t)
		return
	if _time < HIT:
		return
	_land(ground, "clang", 0.6)
	var red := filled / float(COUNT)
	var up := smoothstep(RISES, RISES + 0.16, _time)
	if red > 0.0:
		_paint(Look.TOMATO, 60.0 + 200.0 * red)
	_sit_in(ground.x, rim, 1.0 + 0.4 * up)
	_rival_does(Fighter.State.GUARD if _time < 1.8 else Fighter.State.READY, PetRig.Face.HURT if _time < 1.75 else PetRig.Face.SHUT if _time < RISES else PetRig.Face.CALM)
	if _is_between(1.78, RISES):
		# Behind the ears, too.
		var rub := sin(_time * 34.0)
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
		winner.position.x += way * 34.0 * _at(1.78, 0.08)
		winner.grip = loser.head_place() + Vector2(-way * 48.0, 26.0 + 22.0 * rub)
		_in_paw("brush", Vector2(way * 26.0, -4.0), 0.52, 0.2 * rub).scale.x *= -way
		loser.position.x += 5.0 * rub
		if _once("rub %d" % int(_time * 34.0 / PI)):
			_hear("squeak", 1.4, -16.0)
			_add_effect("drop", loser.head_place() + Vector2(randf_range(-50.0, 50.0), 0), RED, 0.9, 0.4)
	elif _time > 1.75 and _time < 2.9:
		_winner_does(Fighter.State.READY)
	if up <= 0.0:
		return
	_cue(RISES, "splash", 1.0, -8.0)
	# Has it helped? It has not.
	if _is_between(2.55, 2.86):
		loser.grip = loser.mouth_place() + Vector2(way * 10.0, 6.0)
		_cue(2.6, "squeak", 1.7, -14.0)
	elif _time > 2.86:
		# One sniff is enough for anybody.
		_cheers_at = 100.0
		var leans := smoothstep(2.9, 3.05, _time)
		var down := _at(3.3, 0.24)
		_winner_does(Fighter.State.READY if _time < 3.12 else Fighter.State.STUNNED, PetRig.Face.SHUT if _time < 3.12 else PetRig.Face.SCARED if down < 1.0 else PetRig.Face.HURT)
		winner.position.x += way * 24.0 * leans * (1.0 - _at(3.12, 0.1))
		winner.rotation = way * 0.14 * leans * (1.0 - _at(3.12, 0.08)) - way * PI / 2.0 * down * down
		winner.position += Vector2(way * 50.0, -44.0) * down
		_cue(2.98, "squeak", 1.7, -12.0)
		if down >= 1.0:
			_bump("fainted", winner.position - Vector2(way * 90.0, 0), 0.6)
		loser.face = PetRig.Face.HURT if _time < 3.6 or _now_and_then(4.4, 0.8) > 0.0 else PetRig.Face.CALM
		_cue(2.88, "sad_trombone", 1.0, -8.0)
		if randf() < _delta * 5.0:
			_add_effect("puff", loser.head_place() + Vector2(randf_range(-70.0, 70.0), -30.0), Color("a9d86a"), 1.3, 0.9)


# ---- Pocket ----

## With a cherry on top.
func banana_split(ground: Vector2) -> void:
	_winner_does(Fighter.State.READY)
	if _time < 0.75:
		_strike(MoveData.Motion.THROW, 0.55)
	var split := ease(_at(HIT, 0.55), 0.6)
	for i in 2:
		var side := i * 2.0 - 1.0
		var t := _at(0.5 + i * 0.12, 0.26)
		var spot := ground + Vector2(side * (30.0 + 74.0 * split), 2.0)
		if t > 0.0:
			_put("peel", _arc(winner.paw_place(), spot, t, 120.0), 0.4, (1.0 - t) * 8.0, false, i)
			if t >= 1.0:
				_bump("peel %d" % i, spot, 0.0, "squeak")
	if _time < HIT:
		return
	_land(ground, "", 0.2)
	_cue(HIT, "slide_up", 1.0, -3.0)
	_cue(1.56, "zip", 1.0, -4.0)
	loser.splits = split
	_rival_does(Fighter.State.STUNNED if _time < 1.2 else Fighter.State.READY, PetRig.Face.SCARED)
	loser.position = ground + Vector2(5.0 * sin(_clock * 40.0) * float(_time < 1.6), 4.0)
	# Careful not to spill.
	_go(ground - Vector2(way * 190.0, 0), 1.45, 0.3)
	# Leaves some room for that tongue.
	_go(ground - Vector2(way * 262.0, 0), 2.85, 0.3)
	var crown := loser.head_place() + Vector2(0, -78.0)
	if _is_between(1.62, 2.45):
		_winner_does(Fighter.State.READY, PetRig.Face.CALM)
		winner.grip = winner.position + Vector2(way * 74.0, -136.0)
	var scoop := _at(1.74, 0.16)
	var give := _wobble(1.9, 0.3, 26.0, 8.0)
	if _time > 1.55:
		var ice := _put("ice_cream", _arc(winner.paw_place() + Vector2(way * 10.0, -14.0), crown, scoop, 130.0), 0.66)
		ice.scale *= Vector2(1.0 + give, 1.0 - give)
	if scoop >= 1.0:
		_bump("scoop", crown, 0.2, "thump")
		var cherry := _at(2.18, 0.14)
		if _time > 1.98:
			_put("cherry", _arc(winner.paw_place() + Vector2(way * 8.0, -12.0), crown + Vector2(0, -66.0), cherry, 60.0), 0.4, 0.1 * sin(_clock * 3.0))
		if cherry >= 1.0:
			_cue(2.32, "pop")
			loser.face = PetRig.Face.CALM
			var tries := sin(_at(3.4, 0.28) * PI) + sin(_at(3.75, 0.28) * PI) + sin(_at(4.1, 0.34) * PI)
			if tries > 0.0:
				# So close.
				var mouth := loser.mouth_place()
				_drawings.append(func() -> void:
					for grown: Array in [[5.0, Style.INK], [0.0, Color("ff7a9a")]]:
						for i in 25:
							# Out of the side of the mouth, up, and its tip curls back.
							var t := i / 24.0
							var bend := t * tries
							var at := mouth + Vector2(-way * (62.0 * sin(bend * 2.3) + 8.0 * bend), 14.0 * sin(bend * PI) - 78.0 * bend * bend)
							draw_circle(at, lerpf(11.0, 6.0, t) + grown[0], grown[1], true, -1.0, true))
				_cue(3.4, "slide_up", 1.7, -8.0)
				_cue(3.78, "pop", 1.5, -10.0)
				loser.face = PetRig.Face.SHUT
			if _time < 2.9:
				# Looks up at it with both eyes.
				var eyes := _eyes()
				for i in 2:
					_draw_eyes([eyes[i]], 15.0, Vector2(0.45 * signf(eyes[1 - i].x - eyes[i].x), -0.35))


## Works every time.
func oldest_trick(ground: Vector2) -> void:
	const FLIGHT := 0.75
	var spot := ground + Vector2(way * -20.0, -10.0)
	# Elevenses.
	if _time < 0.62:
		_winner_does(Fighter.State.READY, PetRig.Face.ROAR if int(_time * 11.0) % 2 == 0 else PetRig.Face.CALM)
		acting.facing = -way
		winner.grip = winner.mouth_place() + Vector2(-way * 6.0, 8.0)
		var bites := 1.0 - 0.6 * _at(0.12, 0.42)
		_put("pocket/banana", winner.mouth_place() + Vector2(-way * 26.0, 4.0), 0.42 * bites, 0.4 * way)
		_cue(0.14, "crunch", 1.5, -10.0)
		_cue(0.34, "crunch", 1.7, -10.0)
	elif _time < 1.9:
		# Doesn't even look.
		_winner_does(Fighter.State.READY, PetRig.Face.SHUT if _time < 1.1 else PetRig.Face.CALM)
		acting.facing = -way if _time < 1.5 else way
		if _time < 0.8:
			winner.grip = winner.position + Vector2(way * 40.0, -170.0)
	var throw := _at(0.62, 0.36)
	if throw > 0.0 and _time < HIT:
		_put("peel", _arc(winner.position + Vector2(way * 30.0, -160.0), spot, throw, 130.0), 0.6, way * (1.0 - throw) * 6.0)
	if _time < HIT:
		loser.face = PetRig.Face.CALM
		return
	_land(ground, "slide_up", 0.4)
	var air := _at(HIT, FLIGHT)
	_rival_does(Fighter.State.STUNNED, PetRig.Face.SCARED if air < 1.0 else PetRig.Face.HURT)
	var lying := ground + Vector2(way * 40.0, -44.0)
	_hold_loser(_arc(ground + Vector2(0, -MIDDLE), lying, air, 250.0), -way * air * (TAU + PI / 2.0))
	if air >= 1.0:
		loser.position.y += 6.0 * _wobble(HIT + FLIGHT, 1.0)
	# The peel comes down last, on its face.
	var peel := _at(HIT, FLIGHT + 0.62)
	var face := lying + Vector2(-way * (_head_high - 132.0), -62.0)
	_put("peel", _arc(spot, face, peel, 390.0), 0.6, way * peel * TAU * 2.0)
	if air >= 1.0:
		_bump("down", ground, 0.9)
	if peel >= 1.0:
		_bump("peel", face, 0.15, "splash")


## One, two, three, four.
func barrel_of_monkeys(ground: Vector2) -> void:
	const SIZE := 1.08
	const POPS: Array[float] = [1.4, 1.62, 1.84]
	const LAST := 2.22
	var rim := ground.y - _height("barrel") * SIZE + 14.0
	var drop := _drop(HIT, 0.38)
	var knock := 0.0
	for at: float in [3.25, 5.0, 7.5]:
		knock = maxf(knock, _at(at, 0.06) * (1.0 - smoothstep(at + 0.7, at + 0.85, _time)))
		if _time > at:
			_bump("knock %.1f" % at, ground - Vector2(way * 110.0, 90.0), 0.2, "block")
		if _is_between(at - 0.4, at + 0.6):
			_winner_does(Fighter.State.READY, PetRig.Face.CALM)
			winner.grip = Vector2(ground.x - way * 122.0, ground.y - 104.0) - Vector2(way * 26.0 * (1.0 - _at(at - 0.1, 0.1)), 0)
	_go(ground - Vector2(way * 205.0, 0), 1.2, 0.3)
	if _is_between(1.5, 2.8):
		acting.act_out(Fighter.State.READY)
	if _time > 0.6:
		var barrel := _stand("barrel", ground + Vector2(0, 8.0 - drop - _settle(HIT, 14.0)), SIZE)
		barrel.rotation = 0.05 * sin(_clock * 50.0) * float(_is_between(1.12, 1.4)) + _wobble(3.25, 0.05)
	if _time < HIT:
		return
	_land(ground, "smack", 0.9)
	# Somebody was in there already.
	for i in 3:
		var up := smoothstep(POPS[i], POPS[i] + 0.09, _time) * (1.0 - knock)
		if up > 0.0:
			var x: float = [-66.0, 62.0, -6.0][i]
			var high: float = [34.0, 30.0, 92.0][i]
			var head := _put("pocket/head", Vector2(ground.x + x, rim + 70.0 - (high + 60.0) * up + 4.0 * sin(_clock * 5.0 + i * 2.0)), 0.52, 0.1 * sin(_clock * 4.0 + i), true, i)
			if fmod(_clock + i * 0.7, 2.1) < 0.12:
				head.scale.y *= 0.94
			head.scale.x *= -way if i != 1 else way
		if _time > POPS[i]:
			_bump("tick %d" % i, Vector2(ground.x, rim), 0.0, "pop")
	var out := smoothstep(LAST, LAST + 0.1, _time) * (1.0 - knock)
	_sit_in(ground.x + way * 10.0, rim, 0.92 * out, 0.8)
	_rival_does(Fighter.State.READY, PetRig.Face.CALM if _time > LAST + 0.5 else PetRig.Face.SCARED)
	if out > 0.0:
		_cue(LAST, "pop", 0.7)
		var mouth := loser.mouth_place()
		_put("pocket/banana", mouth + Vector2(-way * 4.0, 2.0), 0.36, 0.15)
