class_name VisitorShow
extends OwnShow
## The finishers of the holiday visitors.

const SNOT := Color("b9e07a")
const WATER := Color("6cc0f0")


# ---- Sniffles ----

## The rival catches it, and takes off like a leaky balloon.
func contagious(ground: Vector2, fall: float) -> void:
	const SNEEZES: Array[float] = [0.42, 0.86]
	const OFF := 1.3
	const FLIGHT := 1.5
	if fall < 1.0:
		_add_effect("puff", _home.lerp(ground, fall) + Vector2(0, randf_range(-150.0, -60.0)), SNOT, randf_range(1.4, 2.6), 0.6)
		return
	_land(ground)
	var sick := _part(0.0, 0.3)
	loser.modulate = Color.WHITE.lerp(Color(0.8, 1.12, 0.62), sick)
	suffering.act_out(Fighter.State.DIZZY)
	var back := 0.0
	for i in SNEEZES.size():
		var due := SNEEZES[i]
		# Ah... ah... CHOO.
		loser.rotation += way * 0.3 * _part(due - 0.3, 0.26) * (1.0 - _part(due, 0.05))
		if _since > due:
			loser.rotation -= way * 0.5 * (1.0 - _part(due, 0.22))
			back += 24.0 * ease(_part(due, 0.2), 0.4)
			if _once("sneeze %d" % i):
				_bump("choo %d" % i, ground, 0.35)
				_splash(ground + Vector2(-way * 60.0, -130.0), SNOT, 9, 24.0)
	loser.position = ground + Vector2(way * back, 0)
	if _since < OFF:
		_squash(1.0 + 0.2 * _part(OFF - 0.35, 0.33), 1.0 + 0.16 * _part(OFF - 0.35, 0.33))
		return
	var t := _part(OFF, FLIGHT)
	_bump("off", ground, 0.6)
	var from := ground + Vector2(way * back, -MIDDLE)
	suffering.act_out(Fighter.State.STUNNED)
	if t < 1.0:
		var loops := Vector2(sin(t * 15.0) * 250.0 * way, -210.0 * sin(t * PI) - 110.0 * sin(t * 22.0) * sin(t * PI))
		_hold_loser(from + loops, t * 24.0, 1.0 - 0.25 * t)
		_add_effect("puff", loser.position, SNOT, 1.3, 0.5)
	else:
		suffering.act_out(Fighter.State.KNOCKED_OUT)
		_bump("down", ground, 0.5)
		loser.position = ground + Vector2(way * back + sin(15.0) * 250.0 * way, 0)
		_squash(0.8, 0.7)


## The thermometer goes all the way up.
func say_aah(ground: Vector2, fall: float) -> void:
	const POP := 1.45
	var mouth := ground + Vector2(-way * 26.0, -128.0)
	if _since < POP:
		var from := _home + Vector2(way * 40.0, -330.0)
		var turn := -way * 2.05
		var shiver := sin(_clock * 50.0) * 4.0 * _part(0.5, 0.9)
		_put("thermometer", from.lerp(mouth + Vector2(-way * 82.0, -36.0 + shiver), ease(fall, 0.4)), 0.85, turn * fall)
	if fall < 1.0:
		return
	_bump("in", mouth, 0.3)
	suffering.act_out(Fighter.State.STUNNED if _since < POP else Fighter.State.DIZZY)
	var hot := _part(0.1, POP - 0.1)
	if _since < POP:
		loser.modulate = Color.WHITE.lerp(Color(1.3, 0.34, 0.26), hot)
		_squash(1.0 + 0.36 * hot + 0.03 * sin(_clock * 40.0), 1.0 + 0.16 * hot)
		loser.position.x += sin(_clock * 46.0) * 5.0 * hot
		var marks: Array[String] = ["99°", "140°", "212°"]
		for i in 3:
			if _since > 0.12 + i * 0.44 and _once("mark %d" % i):
				_say(marks[i], mouth + Vector2(way * 20.0, -130.0), Style.SUN.lerp(Style.HEAVY, i / 2.0), 0.55)
		if hot > 0.45:
			# Whistles like a kettle, out of both ears.
			for side: float in [-1.0, 1.0]:
				_add_effect("puff", ground + Vector2(side * (70.0 + 50.0 * randf()), -165.0 - 26.0 * randf()), Color("fff6e3"), randf_range(0.8, 1.7), 0.35)
		return
	_land(mouth)
	if _once("glass"):
		_splash(mouth, Color("e8433f"), 14, 70.0)
		for i in 8:
			_add_effect("shard", mouth + Vector2(randf_range(-70.0, 70.0), randf_range(-60.0, 40.0)), Color("e6f2ff"), 1.1, 0.7)
	# All the air is out.
	var out := _since - POP
	loser.modulate = Color(1.3, 0.34, 0.26).lerp(Color(1.05, 0.8, 0.78), _part(POP, 0.6))
	_squash(0.72 + 0.4 * exp(-out * 5.0) * cos(out * 24.0), 0.62 + 0.3 * exp(-out * 5.0) * sin(out * 24.0))


## Crumpled up in a tissue, and thrown away. Nearly.
func wastebasket(ground: Vector2, fall: float) -> void:
	const THROW := 0.45
	const RIM := 1.0
	const IN := 1.45
	var middle := (_home + ground) / 2.0
	var bin_at := middle + Vector2(0, -98.0)
	var ball := ground + Vector2(0, -70.0)
	var bin_turn := 0.0
	var size := lerpf(0.4, 0.95, ease(fall, 0.5)) * (1.0 + 0.09 * sin(_clock * 44.0) * (1.0 - _part(0.2, 0.2)))
	if _since > THROW:
		var t := _part(THROW, RIM - THROW)
		ball = ground.lerp(middle + Vector2(way * 66.0, -130.0), t) + Vector2(0, -70.0 * (1.0 - t) - sin(t * PI) * 280.0)
		size *= lerpf(1.0, 0.62, t)
	if _since > RIM:
		_bump("rim", ball, 0.35)
		bin_turn = 0.16 * exp(-(_since - RIM) * 5.0) * cos((_since - RIM) * 22.0) * way
		var t := _part(RIM, IN - RIM)
		ball = middle + Vector2(way * 66.0 * (1.0 - t), -160.0 + 60.0 * t * t - sin(t * PI) * 170.0)
	if _since > IN:
		_land(bin_at)
		bin_turn = 0.1 * exp(-(_since - IN) * 4.0) * cos((_since - IN) * 26.0)
	var hidden := fall > 0.75 and _since < IN
	if hidden:
		loser.modulate.a = 0.0
	else:
		_squash(1.0 - 0.6 * fall * float(_since == 0.0), 1.0 - 0.5 * fall * float(_since == 0.0))
	if _since > IN:
		# Comes up for air, with a hat.
		suffering.act_out(Fighter.State.DIZZY)
		var up := ease(_part(IN + 0.15, 0.25), 0.4)
		_squash(0.7, 0.7)
		loser.position = middle + Vector2(0, -20.0 - 92.0 * up + 4.0 * sin(_clock * 6.0))
		_put("tissue_ball", loser.position + Vector2(sin(_clock * 3.4) * 9.0, -132.0), 0.36, sin(_clock * 3.4) * 0.2)
	elif fall > 0.0:
		_put("tissue_ball", ball, size, _since * 7.0 * way * float(_since > THROW))
	if _since > 0.0:
		var drop := _part(0.0, 0.3)
		if drop >= 1.0:
			_bump("bin", middle, 0.3)
		_put("tissue_box", bin_at - Vector2(0, 560.0 * (1.0 - drop * drop)), 0.78, bin_turn)


# ---- Flurry ----

## With the carrot and everything.
func snowman(ground: Vector2, fall: float) -> void:
	const HAT := 0.95
	var lift := 142.0 * ease(fall, 0.5)
	var shiver := sin(_clock * 42.0) * 2.5 * _part(HAT + 0.3, 0.3)
	if fall <= 0.0:
		return
	var grow := ease(fall, 0.5) * (1.0 + 0.12 * exp(-_since * 6.0) * cos(_since * 24.0) if _since > 0.0 else 1.0)
	loser.position = ground + Vector2(shiver, -lift)
	_squash(0.86, 0.86)
	_put("snow_body", ground + Vector2(shiver, 8.0 - 96.0 * grow), 0.8 * grow)
	if randf() < 0.6 and fall < 1.0:
		_add_effect("puff", ground + Vector2(randf_range(-100.0, 100.0), randf_range(-140.0, 0.0)), Color.WHITE, 1.8, 0.4)
	if fall < 1.0:
		return
	_land(ground)
	suffering.act_out(Fighter.State.STUNNED if _since < 0.7 else Fighter.State.DIZZY)
	loser.is_frozen = _since > 0.7
	var face := loser.position + Vector2(-way * 24.0, -88.0)
	var stuck := _part(0.3, 0.2)
	var carrot := (_home + Vector2(way * 60.0, -160.0)).lerp(face + Vector2(-way * 20.0, 0), stuck)
	# The point looks at the winner.
	var nose := _put("carrot", carrot, 0.4, -way * 0.08)
	nose.scale.x *= -way
	if stuck >= 1.0:
		_bump("nose", face, 0.35)
	var fallen := _part(HAT - 0.25, 0.25)
	if fallen > 0.0:
		_put("top_hat", loser.position + Vector2(way * 4.0, -190.0 - 420.0 * (1.0 - fallen * fallen)), 0.62, way * 0.12 * fallen)
	if fallen >= 1.0:
		_bump("hat", loser.position + Vector2(0, -190.0), 0.25)


## A boot, first.
func ice_fishing(ground: Vector2, fall: float) -> void:
	const BOOT := 0.55
	const FISH := 1.35
	const LAKE := Color("2f6fa8")
	acting.act_out(Fighter.State.READY)
	if fall > 0.3:
		_oval(ground + Vector2(0, 4), 96.0 * ease(minf(1.0, fall), 0.4), LAKE, Color("eafaff"))
	if fall < 1.0:
		_squash(1.0, 1.0 - 0.95 * maxf(0.0, fall - 0.6) / 0.4)
		suffering.act_out(Fighter.State.STUNNED)
		return
	_land(ground)
	if _once("in"):
		_splash(ground, WATER, 14, 50.0)
	var grip := _home + Vector2(way * 40.0, -92.0)
	var pull := maxf(sin(_part(BOOT - 0.15, 0.4) * PI), _part(FISH - 0.2, 0.3))
	var tip := grip.lerp(ground, 0.62) + Vector2(0, -150.0 + 26.0 * pull)
	var hook := ground + Vector2(0, -6.0 + 5.0 * sin(_clock * 9.0))
	loser.modulate.a = 0.0
	if _since > BOOT and _since < BOOT + 0.6:
		var up := _part(BOOT, 0.22)
		var away := _part(BOOT + 0.3, 0.3)
		hook = ground + Vector2(0, -130.0 * up * (1.0 - away))
		var boot := hook + Vector2(way * 260.0 * away, 40.0 - sin(away * PI) * 160.0)
		_put("old_boot", boot, 0.5, way * away * 9.0 + 0.3)
		if _once("boot"):
			_bump("boot out", ground, 0.2)
			_splash(ground, WATER, 8, 40.0)
	if _since > FISH:
		var up := ease(_part(FISH, 0.3), 0.4)
		if _once("fish"):
			_bump("fish out", ground, 0.6)
			_splash(ground, WATER, 14, 50.0)
		loser.modulate = Color(0.68, 0.88, 1.15)
		suffering.act_out(Fighter.State.STUNNED)
		var swing := sin(_since * 5.0) * 0.16
		hook = ground + Vector2(sin(swing) * -60.0, -262.0 * up)
		tip.y = minf(tip.y, hook.y - 60.0)
		# Hung up by the feet.
		loser.rotation = PI + swing
		loser.position = hook + Vector2(0, 8.0)
		_squash(1.0, maxf(0.05, up))
		if randf() < 0.25:
			_add_effect("drop", hook + Vector2(randf_range(-40.0, 40.0), 190.0), WATER, 0.8, 0.4)
	_line(PackedVector2Array([tip, hook]), Color("f2f0fa"), 2.0)
	var rod := PackedVector2Array()
	for i in 9:
		var t := i / 8.0
		rod.append(grip.lerp(tip, t) + Vector2(0, -34.0 * sin(t * PI)))
	_line(rod, Color("c98d55"), 6.0)


## Right on the button.
func curling(ground: Vector2, fall: float) -> void:
	const SECOND := 1.25
	var house := Vector2(_in_view(ground.x + way * 190.0, 170.0), ground.y + 4.0)
	var rings: Array = [[92.0, Color("5fa8e8")], [66.0, Color.WHITE], [42.0, Color("e8433f")], [18.0, Color.WHITE]]
	for ring: Array in rings:
		_oval(house, ring[0] * ease(minf(1.0, fall * 1.4), 0.4), ring[1])
	var slide := 1.0 - pow(1.0 - _part(0.0, 1.1), 2.4)
	var stone := (_home + Vector2(way * 70.0, 0)).lerp(ground, fall * fall) if _since == 0.0 else ground.lerp(house, slide)
	var turn := _since * (1.0 - slide) * 9.0
	var hit := maxf(0.0, _since - SECOND)
	if hit > 0.0:
		# As far as the fence, still sitting on it.
		var fence := _in_view(house.x + way * 600.0, 170.0)
		stone.x += way * minf(700.0 * hit * hit + 160.0 * hit, maxf(0.0, (fence - house.x) * way))
		if is_equal_approx(stone.x, fence):
			_bump("fence", stone, 0.7)
			_dazed = stone + Vector2(0, -270.0)
			turn = 0.0
	if fall > 0.0:
		_put("curling_stone", stone + Vector2(0, -40.0), 0.7, 0.03 * sin(_clock * 30.0) * (1.0 - slide))
	if fall < 1.0:
		_keep_sweeping()
		return
	_land(ground)
	suffering.act_out(Fighter.State.STUNNED if _since < 0.9 or hit > 0.0 else Fighter.State.WON)
	loser.position = stone + Vector2(0, -78.0)
	loser.scale.x *= cos(turn) if absf(cos(turn)) > 0.3 else 0.3
	_squash(0.86, 0.86)
	if _since > SECOND - 0.3:
		# Somebody had one stone left.
		var come := _part(SECOND - 0.3, 0.3)
		var other := _home.lerp(house + Vector2(-way * 130.0, 0), come) + Vector2(way * minf(hit, 0.6) * 90.0, 0)
		other.x = way * minf(other.x * way, stone.x * way - 150.0)
		_put("curling_stone", other + Vector2(0, -40.0), 0.7, 0.0, false, 1)
		if come >= 1.0:
			_bump("knock", house + Vector2(-way * 60.0, -30.0), 0.8)
	elif _since < 0.9:
		_keep_sweeping()


func _keep_sweeping() -> void:
	acting.act_out(Fighter.State.READY, MoveData.Motion.BITE, 0.0, way * 0.5 * signf(sin(_clock * 24.0)))


# ---- Crumbs ----

## Until the dough is thin enough.
func rolled_out(ground: Vector2, fall: float) -> void:
	const DONE := 1.3
	var side := sin(_since * 9.5) * 105.0 * _part(0.0, 0.2) * (1.0 - _part(DONE, 0.1))
	var away := _part(DONE + 0.1, 0.35)
	var thick := lerpf(0.34, 0.09, _part(0.0, DONE))
	_put("rolling_pin", ground + Vector2(side, -30.0 - 190.0 * thick - SKY * (1.0 - fall * fall) - 700.0 * away * away),
		1.15, 0.05 * sin(_since * 19.0))
	if fall < 1.0:
		return
	_land(ground)
	acting.act_out(Fighter.State.GUARD if _since < DONE else Fighter.State.WON)
	for i in 4:
		if _since > 0.16 + i * 0.33:
			_bump("roll %d" % i, ground + Vector2(side, 0), 0.22)
	if randf() < 0.5 and _since < DONE:
		_add_effect("puff", ground + Vector2(side + randf_range(-120.0, 120.0), -14.0), Color("fff6e3"), 1.1, 0.4)
	# Curls up at the edges when nobody is leaning on it.
	var curl := ease(_part(DONE + 0.25, 0.4), 0.5)
	_squash(lerpf(1.35, 2.3, _part(0.0, DONE)) - 0.5 * curl, thick + 0.3 * curl + 0.03 * sin(_clock * 18.0) * curl)


## One of a dozen.
func cookie_cutter(ground: Vector2, fall: float) -> void:
	const STAY := 0.4
	const TIP := 0.95
	var lift := _part(STAY, 0.3)
	_put("cookie_cutter", ground + Vector2(0, -108.0 - SKY * (1.0 - fall * fall) - 760.0 * lift * lift), 0.98)
	if fall < 1.0:
		return
	_land(ground)
	if _once("flour"):
		for i in 12:
			_add_effect("puff", ground + Vector2(randf_range(-130.0, 130.0), randf_range(-200.0, 0.0)), Color("fff6e3"), randf_range(1.4, 2.6), 0.7)
	suffering.act_out(Fighter.State.WON)
	loser.is_frozen = _since > 0.1
	loser.modulate = Color(0.95, 0.62, 0.34)
	var tip := _part(TIP, 0.32)
	var turn := way * (tip * tip * PI / 2.0 + 0.06 * sin(_since * 14.0) * (1.0 - tip) * _part(STAY, 0.2))
	loser.rotation = turn
	loser.position = ground + Vector2(way * -40.0 * tip, -30.0 * tip)
	if tip < 1.0:
		for i in 3:
			_dot(loser.position + Vector2(0, -34.0 - i * 24.0).rotated(turn), 6.5, [Color("ff7a9a"), Color("fff6e3"), Color("6cc0ff")][i])
		return
	# Hard on the outside, and rather crumbly.
	_bump("clack", ground, 0.7)
	if _once("crumbs"):
		for i in 16:
			_add_effect("rock", ground + Vector2(way * randf_range(-30.0, 190.0), randf_range(-60.0, -10.0)), Color("b8723c"), randf_range(0.5, 1.1), 0.6)


## With a cherry.
func icing(ground: Vector2, fall: float) -> void:
	const TIERS: Array = [[-24.0, 1.12], [-74.0, 0.88], [-120.0, 0.64]]
	const EACH := 0.32
	var done := EACH * TIERS.size()
	var layer := clampi(int(_since / EACH), 0, 2)
	var top: float = TIERS[layer][0]
	var gone := _part(done, 0.3)
	var swirl := Vector2(cos(_since * 20.0) * 90.0 * TIERS[layer][1] * float(_since < done and _since > 0.0), 0)
	if gone < 1.0:
		_put("icing_bag", ground + swirl + Vector2(0, top - 160.0 - SKY * (1.0 - ease(fall, 0.4)) - 600.0 * gone), 0.9, swirl.x * 0.003)
	if fall < 1.0:
		return
	_land(ground)
	suffering.act_out(Fighter.State.STUNNED if _since < done else Fighter.State.DIZZY)
	var wobble := sin(_clock * 7.0) * 0.03
	_squash(0.86, 0.86)
	loser.rotation = wobble
	# Only the head stays above it.
	loser.position = ground + Vector2(sin(wobble) * 90.0, -96.0 * _part(0.2, done - 0.2))
	for i in TIERS.size():
		var grow := _part(i * EACH, EACH)
		if grow > 0.0:
			var tier := _put("frosting", ground + Vector2(wobble * -TIERS[i][0], TIERS[i][0]), TIERS[i][1], wobble, false, i)
			tier.scale *= Vector2(grow, 0.4 + 0.6 * grow)
			if grow >= 1.0:
				_bump("tier %d" % i, ground, 0.15)
	var drop := _part(done + 0.15, 0.25)
	if drop > 0.0:
		_put("cherry", ground + Vector2(sin(wobble) * 260.0, -268.0 - 420.0 * (1.0 - drop * drop)), 0.4, wobble * 3.0)
	if drop >= 1.0:
		_bump("cherry", ground + Vector2(0, -190.0), 0.3)


# ---- Saint Nip ----

## The first stamp was a mistake.
func checked_twice(ground: Vector2, fall: float) -> void:
	const AGAIN := 0.85
	var beside := ground + Vector2(-way * 128.0, 0)
	var over := ground
	var at := beside
	var high := 1.0 - fall * fall
	if _since > 0.0:
		high = _part(0.2, 0.25)
		at = beside.lerp(over, _part(0.4, 0.25))
		if _since > AGAIN - 0.12:
			high = 1.0 - _part(AGAIN - 0.12, 0.12)
		if _since > AGAIN + 0.3:
			high = _part(AGAIN + 0.3, 0.35) * 2.2
	_put("rubber_stamp", at + Vector2(0, -92.0 - 380.0 * high), 0.95)
	if fall >= 1.0:
		_bump("first", beside, 0.6)
		if _since < AGAIN + 0.4 and high > 0.15 or _since > AGAIN + 0.3:
			_stamp_words("NICE", ground + Vector2(0, -196.0) if _since > AGAIN else beside + Vector2(0, -4), Color("5fc07a"), -0.06, true)
	suffering.act_out(Fighter.State.STUNNED if _since < 0.35 or _since > AGAIN else Fighter.State.READY)
	if _since < AGAIN:
		loser.suffers = _since < 0.35
		return
	_land(ground)
	var curl := _part(AGAIN + 0.7, 0.5)
	_squash(1.5 - 0.3 * curl, 0.16 + 0.26 * curl + 0.03 * sin(_clock * 15.0))
	if _since > AGAIN + 0.36:
		_stamp_words("NAUGHTY", ground + Vector2(0, -118.0), Color("ff5a4a"), -0.1, false)


func _stamp_words(words: String, at: Vector2, color: Color, turn: float, is_crossed: bool) -> void:
	var said := tr(words)
	_drawings.append(func() -> void:
		var wide := FONT.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x
		draw_set_transform(at, turn, Vector2.ONE)
		draw_string_outline(FONT, Vector2(-wide / 2.0, 0), said, HORIZONTAL_ALIGNMENT_LEFT, -1, 46, 16, Style.INK)
		draw_string(FONT, Vector2(-wide / 2.0, 0), said, HORIZONTAL_ALIGNMENT_LEFT, -1, 46, color)
		if is_crossed:
			draw_line(Vector2(-wide / 2.0 - 12.0, -2.0), Vector2(wide / 2.0 + 12.0, -30.0), Style.INK, 13.0, true)
			draw_line(Vector2(-wide / 2.0 - 9.0, -3.0), Vector2(wide / 2.0 + 9.0, -29.0), Color("ff5a4a"), 6.0, true)
		draw_set_transform(Vector2.ZERO))


## Left, right, left.
func in_the_sack(ground: Vector2, fall: float) -> void:
	const BEAT := 0.42
	const SLAMS := 4
	var rest := ground + Vector2(0, -92.0)
	if fall < 1.0:
		if fall > 0.0:
			_put("sack", _home.lerp(ground, ease(fall, 0.5)) + Vector2(0, -92.0 - sin(fall * PI) * 120.0), 0.4 + 0.5 * fall, way * fall * TAU)
			_squash(1.0 - 0.6 * fall, 1.0 - 0.6 * fall)
			loser.modulate.a = 1.0 if fall < 0.8 else 0.0
		return
	_land(ground)
	var total := BEAT * SLAMS
	loser.modulate.a = 0.0
	if _since < total:
		acting.act_out(Fighter.State.WON if fmod(_since, BEAT) < 0.25 else Fighter.State.GUARD)
		var number := int(_since / BEAT)
		var t := ease(fmod(_since, BEAT) / BEAT, 1.8)
		var side := way * (1.0 if number % 2 == 0 else -1.0)
		var reach := absf(ground.x - _home.x)
		var turn := t * PI
		var at := _home + Vector2(cos(turn) * reach * side, -92.0 - sin(turn) * 260.0)
		_put("sack", at, 0.9, side * (-turn * 0.9) if side > 0.0 else turn * 0.9)
		_line(PackedVector2Array([_home + Vector2(0, -66.0), at + (_home + Vector2(0, -66.0) - at).normalized() * 80.0]), Color("c0392f"), 13.0)
		if number > 0:
			_bump("slam %d" % number, _home + Vector2(side * reach, 0), 0.75)
		return
	_bump("last", ground, 0.75)
	# Out comes a head. It has seen things.
	var up := ease(_part(total + 0.25, 0.25), 0.4)
	var twitch := sin(_clock * 30.0) * 0.05 * maxf(0.0, sin(_clock * 5.0))
	if up > 0.0:
		loser.modulate.a = 1.0
		suffering.act_out(Fighter.State.DIZZY)
		_squash(0.7, 0.7)
		loser.position = ground + Vector2(0, -20.0 - 104.0 * up)
	_put("sack", rest, 0.9, twitch)


## Plugged in.
func lit_up(ground: Vector2, fall: float) -> void:
	const STAR := 0.4
	const PLUG := 0.85
	const POP := 1.75
	const BULBS: Array[Color] = [Color("ff5a4a"), Color("ffd23e"), Color("5fb0ff"), Color("8fe07a"), Color("ff8ad0")]
	if fall <= 0.0:
		return
	var is_on := _since > PLUG and _since < POP
	if fall >= 1.0:
		_bump("wrapped", ground, 0.4)
		suffering.act_out(Fighter.State.GUARD)
		loser.is_frozen = _since > 0.15 and _since < POP
	var wrapped := fall if _since == 0.0 else 1.0
	if _since <= PLUG:
		loser.modulate = Color.WHITE.lerp(Color(0.62, 1.0, 0.6), wrapped)
	elif is_on:
		var flash := int(_clock * 18.0) % 2 == 0
		loser.modulate = Color(0.1, 0.1, 0.2) if flash else Color(2.4, 2.4, 1.4)
		loser.position.x += sin(_clock * 70.0) * 6.0
		_land(ground)
		if randf() < 0.35 and effects:
			effects.add("bolt", ground + Vector2(randf_range(-70.0, 70.0), randf_range(-170.0, -20.0)), Style.SUN, 1.2, 0.2)
	# Round and round, from the feet to the head.
	var wire := PackedVector2Array()
	var middle := loser.position
	for i in int(46 * wrapped):
		var t := i / 45.0
		wire.append(middle + Vector2(sin(t * 19.0) * lerpf(92.0, 58.0, t), -14.0 - 176.0 * t + cos(t * 19.0) * 11.0))
	if wire.size() > 1 and _since < POP + 0.5:
		_line(wire, Color("3f7a4a"), 3.0)
		for i in range(2, wire.size(), 4):
			var color := BULBS[(i / 4 + (int(_clock * 9.0) if is_on else 0)) % BULBS.size()]
			if _since > POP or (not is_on and _since > 0.0):
				color = color.darkened(0.45)
			_dot(wire[i], 7.5, color)
	var drop := _part(STAR - 0.2, 0.2)
	if drop > 0.0:
		_put("star_top", middle + Vector2(0, -226.0 - 400.0 * (1.0 - drop * drop) + 190.0 * _part(POP, 0.3)), 0.46 * (1.0 + (0.15 * sin(_clock * 30.0) if is_on else 0.0)), _part(POP, 0.3) * 2.0 * way)
	if drop >= 1.0:
		_bump("star", middle + Vector2(0, -200.0), 0.25)
	if _since > POP:
		_bump("pop", ground, 0.8)
		_soot(ground + Vector2(0, -205.0))


# ---- Fizz ----

## All the fun of the fair.
func catherine_wheel(ground: Vector2, fall: float) -> void:
	var hub := ground + Vector2(0, -178.0 - SKY * (1.0 - fall * fall) * float(fall < 1.0))
	var post := _part(0.0, 0.01)
	if fall <= 0.0:
		return
	# Faster and faster, and then it runs out, the wrong way up.
	var time := minf(_since, 2.1)
	var turn := way * (0.5 - 0.5 * cos(time / 2.1 * PI)) * TAU * 5.5
	var speed := sin(time / 2.1 * PI)
	_put("fire_wheel", hub, 1.32, turn, true)
	if post > 0.0:
		_land(ground)
		_hold_loser((ground + Vector2(0, -MIDDLE)).lerp(hub, _part(0.0, 0.12)), turn, 0.86)
		suffering.act_out(Fighter.State.WON if speed > 0.1 and _since < 2.1 else Fighter.State.DIZZY)
		loser.is_frozen = _since > 0.3 and _since < 2.1
	if speed > 0.08 and _since > 0.1 and effects:
		for i in 3:
			var arm := Vector2.from_angle(turn + i * TAU / 3.0)
			effects.add("ray", hub + arm * 138.0, Color.from_hsv(randf(), 0.55, 1.0), randf_range(0.7, 1.4), 0.55)
			effects._effects[-1].speed = arm.orthogonal() * way * 420.0 * speed
	if _since >= 2.1 and randf() < 0.2:
		_add_effect("puff", hub + Vector2(randf_range(-100.0, 100.0), -90.0), Color(0.5, 0.47, 0.52), 1.3, 0.8)


## Everybody says ooh.
func name_in_lights(ground: Vector2, fall: float) -> void:
	const BURST := 0.5
	const BACK := 2.2
	var sky := ground + Vector2(0, -360.0)
	if fall < 1.0:
		if fall > 0.0:
			_add_effect("ray", ground + Vector2(randf_range(-40.0, 40.0), -6.0), Style.SUN, 1.3, 0.3)
			loser.position.x += sin(_clock * 60.0) * 5.0 * fall
			suffering.act_out(Fighter.State.GUARD)
		return
	_bump("lift", ground, 0.6)
	suffering.act_out(Fighter.State.STUNNED)
	if _since < BURST:
		var t := _part(0.0, BURST)
		_hold_loser((ground + Vector2(0, -MIDDLE)).lerp(sky, ease(t, 0.6)), way * t * 12.0, 1.0 - 0.7 * t)
		for i in 2:
			_add_effect("ray", loser.position + Vector2(randf_range(-14.0, 14.0), 20.0), Color.from_hsv(randf(), 0.5, 1.0), 1.2, 0.5)
		return
	if _once("burst"):
		_bump("landed", sky, 1.0)
		if effects:
			for i in 46:
				var arm := Vector2.from_angle(i * TAU / 23.0)
				effects.add("ray", sky + arm * 30.0, Color.from_hsv(fmod(i / 23.0, 1.0), 0.6, 1.0), 1.5, 1.3)
				effects._effects[-1].speed = arm * (270.0 if i < 23 else 170.0)
	if _since < BACK:
		loser.modulate.a = 0.0
		var t := _part(BURST, BACK - BURST)
		var face := _portrait_in_lights()
		face.position = sky + Vector2(0, 50.0 * t * t)
		face.scale = Vector2.ONE * 330.0 / face.texture.get_width() * (0.3 + 0.9 * ease(minf(1.0, t * 4.0), 0.3) + 0.12 * t)
		var glow := Color.from_hsv(fmod(_since * 0.9, 1.0), 0.35, 1.0) * 1.5
		face.modulate = Color(glow, (1.0 - t * t) * (0.8 + 0.2 * sin(_clock * 40.0)))
		if randf() < 0.7:
			_add_effect("ray", sky + Vector2(randf_range(-190.0, 190.0), randf_range(-150.0, 170.0)), Color.from_hsv(randf(), 0.5, 1.0), randf_range(0.5, 1.0), 0.5)
		return
	# What goes up.
	var down := _part(BACK, 0.25)
	loser.position = ground - Vector2(0, 700.0 * (1.0 - down * down))
	if down >= 1.0:
		_bump("down", ground, 0.7)
		# Won't wash out before February.
		suffering.act_out(Fighter.State.DIZZY)
		loser.modulate = Color.from_hsv(fmod(_since * 0.8, 1.0), 0.6, 1.0) * 1.25
		loser.modulate.a = 1.0
		if randf() < 0.5:
			_add_effect("ray", ground + Vector2(randf_range(-90.0, 90.0), randf_range(-200.0, 0.0)), Color.from_hsv(randf(), 0.5, 1.0), 0.8, 0.4)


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
func wait_for_it(ground: Vector2, fall: float) -> void:
	const BURNT := 0.85
	const BOOM := 1.8
	var fuse := PackedVector2Array()
	var from := _home + Vector2(way * 56.0, -6.0)
	for i in 61:
		var t := i / 60.0
		var loop := Vector2.ZERO
		if t > 0.35 and t < 0.65:
			var turn := (t - 0.35) / 0.3 * TAU
			loop = Vector2(sin(turn) * 34.0, -34.0 * (1.0 - cos(turn)))
		fuse.append(from.lerp(ground + Vector2(-way * 6.0, -4.0), t) + loop * Vector2(way, 1.0))
	var burnt := 0.35 * fall if _since == 0.0 else 0.35 + 0.65 * _part(0.0, BURNT)
	var left := fuse.slice(int(burnt * 60.0))
	if left.size() > 1:
		_line(left, Color("e6c79a"), 5.0)
		if fall > 0.0:
			_add_effect("ray", left[0], Style.SUN, randf_range(0.7, 1.3), 0.2)
	if _since == 0.0:
		return
	acting.act_out(Fighter.State.READY if _since < BOOM - 0.25 else (Fighter.State.GUARD if _since < BOOM + 0.3 else Fighter.State.WON))
	if _since < BURNT:
		# Watches it come.
		suffering.act_out(Fighter.State.GUARD)
		loser.position.x += sin(_clock * 50.0) * 2.5
		return
	if _since < BOOM:
		if _once("fizzle"):
			_add_effect("puff", ground, Color(0.6, 0.57, 0.6), 1.2, 0.7)
			_bump("pfft", ground, 0.1)
		suffering.act_out(Fighter.State.READY)
		loser.suffers = false
		# Is that it?
		if _since > BURNT + 0.35 and _once("huh"):
			_say("?", ground + Vector2(-10.0, -215.0), Style.PAPER, 0.5)
		loser.rotation = -way * 0.34 * ease(_part(BURNT + 0.3, 0.35), 0.5)
		return
	_land(ground)
	if _since < BOOM + 0.3 and effects:
		for i in 3:
			effects.add("flame", ground + Vector2(randf_range(-110.0, 110.0), randf_range(-140.0, 0.0)), Color("ff6a2e"), randf_range(1.6, 2.8), 0.4)
			effects.add("ray", ground + Vector2(randf_range(-150.0, 150.0), randf_range(-240.0, 0.0)), Color.from_hsv(randf(), 0.6, 1.0), 1.5, 0.5)
	_soot(ground + Vector2(0, -205.0))
