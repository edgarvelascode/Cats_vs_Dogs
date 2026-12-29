class_name FinisherShow
extends Node2D
## Plays the winner's comic last move. Whoever uses this places both pets as
## usual, then this moves them about and adds the big prop.

## Strength 1 is the main hit. Anything less is a bump along the way.
signal boom(at: Vector2, strength: float)

## Moments in the show, as shares of its length.
const STRIKE := 0.2
const LANDED := 0.36
const GOLD: Shader = preload("res://fight/gold.gdshader")
## The winner makes room for the large prop in these.
const STEPS_BACK: Array[FinisherData.Kind] = [
	FinisherData.Kind.DROP, FinisherData.Kind.DROP_IN, FinisherData.Kind.CAGE, FinisherData.Kind.WRAP_STAY,
	FinisherData.Kind.WRAP_ROLL, FinisherData.Kind.WRAP_FLOAT, FinisherData.Kind.RIDE, FinisherData.Kind.WHEEL,
	FinisherData.Kind.SPIN, FinisherData.Kind.RAIN, FinisherData.Kind.STOMP, FinisherData.Kind.BLAST,
	FinisherData.Kind.NUDGE,
]
## Halfway up a pet, on screen and in the pet's own drawing units.
const MIDDLE := 95.0
const MIDDLE_OF_RIG := 145.0
## Props from this width on are drawn at twice the size.
const LARGE := 400

var move: FinisherData
var winner: PetRig
var loser: PetRig
var pet: PetData
## Stand-ins that strike the poses, for the winner and the loser.
var acting: Fighter
var suffering: Fighter
## Where the winner faces: 1 is right.
var way := 1
var effects: Effects

var _prop: Sprite2D
## A shower has many.
var _pieces: Array[Sprite2D] = []
## How large one pixel of the prop is.
var _unit := 1.0
var _bottom := 0.0
var _clock := 0.0
## Seconds since the main hit. Goes on when the show is over.
var _since := 0.0
var _seen := {}
var _gold: ShaderMaterial
## Lines and shapes for _draw().
var _thread := PackedVector2Array()
var _spring := PackedVector2Array()
var _shelf := Rect2()
var _twinkle := Vector2.INF
var _eyes := Vector2.INF
var _hole := Vector2.INF
## Where stars go round somebody's head.
var _dazed := Vector2.INF
var _top := INF
var _is_solid := false
var _hole_size := Vector2.ONE
## Marshmallow: where it runs down, how far along it is, and which way.
var _ooze := Vector2.INF
var _oozed := 0.0
var _ooze_side := 1.0
## Where to show who that used to be.
var _bubble := Vector2.INF


## The kind of show that knows this move.
static func for_move(which: FinisherData) -> FinisherShow:
	if which.kind != FinisherData.Kind.OWN:
		return FinisherShow.new()
	var show: FinisherShow = VisitorShow.new()
	if not show.has_method(which.act):
		show.free()
		show = UndeadShow.new()
	return show


func start(which: FinisherData, winning: PetRig, losing: PetRig, champion: PetData, victim: PetData, facing: int) -> void:
	move = which
	winner = winning
	loser = losing
	pet = champion
	way = facing
	acting = Fighter.new(pet)
	acting.facing = way
	suffering = Fighter.new(victim)
	suffering.facing = -way
	suffering.act_out(Fighter.State.DIZZY)
	winner.dances = true
	if move.prop == null:
		return
	_unit = 0.5 if move.prop.get_width() > LARGE else 1.0
	_prop = _make_sprite()
	if move.is_see_through and move.kind == FinisherData.Kind.WRAP_FLOAT:
		_prop.modulate.a = 0.75
	if move.kind in [FinisherData.Kind.SWIRL, FinisherData.Kind.WHEEL, FinisherData.Kind.STUCK]:
		# Behind both pets.
		var home := loser.get_parent()
		home.add_child(_prop)
		home.move_child(_prop, mini(winner.get_index(), loser.get_index()))
		tree_exiting.connect(_prop.queue_free)
	else:
		add_child(_prop)
	if move.kind == FinisherData.Kind.RAIN:
		_pieces.append(_prop)
		for i in 8:
			_pieces.append(_make_sprite())
			if move.more_props:
				_pieces[-1].texture = move.more_props[i % move.more_props.size()]
			add_child(_pieces[-1])


func _make_sprite() -> Sprite2D:
	var result := Sprite2D.new()
	result.texture = move.prop
	result.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	result.visible = false
	return result


## What a boom looks and sounds like.
static func burst(on: Effects, champion: PetData, at: Vector2, strength: float) -> void:
	if strength < 1.0:
		on.add("dust", at, Color("f0d9a0"), 1.6 * strength + 0.4, 0.4)
		Sound.play(preload("res://sounds/thump.wav"), 1.5 - 0.6 * strength, -8.0 + 6.0 * strength)
		return
	on.add("star", at + Vector2(0, -110), Style.SUN, 1.8, 0.35)
	on.add("dust", at, Color("f0d9a0"), 1.8, 0.6)
	on.add_element(champion.element, at + Vector2(0, -90), 1.4, 12)
	Sound.play(preload("res://sounds/smack.wav"), 0.7)


func stand_in(rig: PetRig) -> Fighter:
	return acting if rig == winner else suffering


## Call every frame after the pets are in place. `share` goes from 0 to 1.
func play(share: float, delta: float) -> void:
	_clock += delta
	if share >= LANDED:
		_since += delta
	_pose_winner(share)
	loser.modulate.a = 1.0
	loser.rotation = 0.0
	loser.scale = Vector2(signf(loser.scale.x), 1.0) * absf(winner.scale.y)
	_dazed = Vector2.INF
	var ground := loser.position
	var fall := clampf((share - STRIKE) / (LANDED - STRIKE), 0.0, 1.0)
	if fall >= 1.0 and move.kind not in [FinisherData.Kind.NUDGE, FinisherData.Kind.OWN]:
		_bump("landed", ground, 1.0)
	loser.suffers = share > 0.0
	if move.kind in STEPS_BACK:
		winner.position.x = _in_view(winner.position.x - way * (110.0 if move.after == FinisherData.After.ROLL else 60.0) * smoothstep(0.0, 1.0, fall), 80.0)
	match move.kind:
		FinisherData.Kind.DROP, FinisherData.Kind.DROP_IN, FinisherData.Kind.CAGE:
			_drop(ground, fall)
		FinisherData.Kind.LAUNCH:
			_launch(ground, share)
		FinisherData.Kind.FETCH:
			_fetch(ground, share)
		FinisherData.Kind.GILD:
			_gild(ground, fall, share)
		FinisherData.Kind.DRIVE:
			_drive(ground, fall)
		FinisherData.Kind.RIDE:
			_ride(ground, fall)
		FinisherData.Kind.SPRING:
			_jump_out(ground, fall)
		FinisherData.Kind.SLIP:
			_slip(ground, fall)
		FinisherData.Kind.SWIRL:
			_swirl(ground, fall)
		FinisherData.Kind.SWAP:
			_swap(ground, fall)
		FinisherData.Kind.WEAR, FinisherData.Kind.WIG:
			_wear(ground, fall)
		FinisherData.Kind.RAIN:
			_rain(ground, share)
		FinisherData.Kind.SPLAT:
			_splat(ground, share, fall)
		FinisherData.Kind.NUDGE:
			_nudge(ground, fall)
		FinisherData.Kind.STOMP:
			_stomp(ground, fall)
		FinisherData.Kind.WHEEL:
			_run(ground, fall)
		FinisherData.Kind.BLAST:
			_blast(ground, fall)
		FinisherData.Kind.COOK:
			_cook(ground, fall, delta)
		FinisherData.Kind.SPRAY:
			_spray(ground, share, fall, delta)
		FinisherData.Kind.SPIN:
			_spin(ground, fall)
		FinisherData.Kind.POUCH:
			_pocket(ground, fall)
		FinisherData.Kind.YOYO:
			_yoyo(ground, fall)
		FinisherData.Kind.STUCK:
			_stick(ground, fall)
		FinisherData.Kind.OWN:
			_play_own(ground, fall, share)
		_:
			_wrap(ground, fall)
	if share < LANDED:
		_dread(ground, share, delta)
	queue_redraw()


## See OwnShow.
func _play_own(_ground: Vector2, _fall: float, _share: float) -> void:
	pass


func _pose_winner(share: float) -> void:
	var motion := MoveData.Motion.ROAR
	match move.kind:
		FinisherData.Kind.LAUNCH, FinisherData.Kind.FETCH:
			motion = pet.heavy.motion if move.prop == null else MoveData.Motion.THROW
		FinisherData.Kind.DROP, FinisherData.Kind.DROP_IN, FinisherData.Kind.SLIP, FinisherData.Kind.SPRAY, \
				FinisherData.Kind.SPLAT, FinisherData.Kind.NUDGE, FinisherData.Kind.WEAR, FinisherData.Kind.WIG, FinisherData.Kind.YOYO:
			motion = MoveData.Motion.THROW
	if share < STRIKE:
		acting.act_out(Fighter.State.WINDUP, motion)
		acting.move.windup = 100
		acting.frames = int(100.0 * (1.0 - share / STRIKE))
	elif share < LANDED + 0.1:
		acting.act_out(Fighter.State.RECOVER, motion)
		acting.move.recovery = 100
		acting.frames = 100
	else:
		acting.act_out(Fighter.State.WON)


## Something hits something, once.
func _bump(id: String, at: Vector2, strength := 0.4) -> void:
	if id not in _seen:
		_seen[id] = true
		boom.emit(at, strength)


func _add_effect(kind: String, at: Vector2, color: Color, size := 1.0, life := 0.3) -> void:
	if effects:
		effects.add(kind, at, color, size, life)


## Puts the loser's middle at `at`, turned and at a share of its size.
func _hold_loser(at: Vector2, turn := 0.0, size := 1.0) -> void:
	loser.scale *= size
	loser.rotation = turn
	loser.position = at + Vector2(0, MIDDLE_OF_RIG * absf(loser.scale.y)).rotated(turn)


## It sees it coming: shivers and sweats, under a shadow that grows.
func _dread(ground: Vector2, share: float, delta: float) -> void:
	var fear := clampf(share / LANDED, 0.0, 1.0)
	loser.position.x += sin(_clock * 52.0) * 5.0 * fear
	if randf() < delta * 16.0 * fear:
		_add_effect("drop", ground + Vector2(randf_range(-70.0, 70.0), randf_range(-215.0, -160.0)), Color("8fd4f5"), 0.8, 0.45)


## Keeps something where the camera can see it.
func _in_view(x: float, margin := 110.0) -> float:
	var view := get_viewport().get_canvas_transform().affine_inverse()
	var left := (view * Vector2.ZERO).x
	var right := (view * Vector2(get_viewport_rect().size.x, 0)).x
	return clampf(x, left + margin, right - margin)


## The side that has space for something this long. Rather away from the winner.
func _roomy_side(ground: Vector2, long: float) -> float:
	return way if is_equal_approx(_in_view(ground.x + way * long, 0.0), ground.x + way * long) else -way


## Falls out of the sky, lands on its face and stays there. `t` counts seconds.
func _crash(at: Vector2, t: float) -> void:
	const FALL := 0.22
	var down := clampf(t / FALL, 0.0, 1.0)
	loser.modulate.a = 1.0 if t > 0.0 else 0.0
	suffering.act_out(Fighter.State.STUNNED)
	if down < 1.0:
		_hold_loser(at + Vector2(0, -MIDDLE - 760.0 * (1.0 - down * down)), way * (1.0 - down) * 9.0)
		return
	_bump("crash", at, 0.9)
	var after := t - FALL
	if after < 0.4:
		# One bounce, flat as a pancake at both ends of it.
		var hop := after / 0.4
		_hold_loser(at + Vector2(0, -76.0 - sin(hop * PI) * 90.0), way * hop * PI / 2.0)
		loser.scale *= Vector2(1.0 + 0.4 * (1.0 - hop), 1.0 - 0.4 * (1.0 - hop))
		return
	_bump("crash again", at, 0.4)
	_hold_loser(at + Vector2(0, -76.0), way * (PI / 2.0 + 0.05 * sin(_clock * 9.0)))
	loser.scale *= Vector2(0.86, 1.0)
	_dazed = at + Vector2(way * 30.0, -160.0)


func _size_prop(size: float) -> void:
	_prop.scale = Vector2.ONE * size * _unit


## Stands the prop on the ground.
func _stand_prop(at: Vector2, size: float) -> void:
	_size_prop(size)
	_prop.position = at - Vector2(0, _bottom_of_prop() * size - 8.0)


## A hop that gets smaller.
func _bounce_after_landing(height := 34.0) -> float:
	return absf(sin(_since * 7.6)) * height * exp(-_since * 4.0) if _since > 0.0 else 0.0


## The prop falls out of the sky and stays.
func _drop(ground: Vector2, fall: float) -> void:
	var into := move.kind != FinisherData.Kind.DROP
	var is_cage := move.kind == FinisherData.Kind.CAGE
	var big := 1.12 if into else 1.35
	if is_cage:
		big = 1.24
	_prop.visible = fall > 0.0
	var bounce := _bounce_after_landing()
	# Something that lies on somebody never lies quite still.
	var kick := maxf(0.0, sin(_since * 9.0)) * maxf(0.0, sin(_since * 2.3)) if _since > 0.5 else 0.0
	_stand_prop(ground - Vector2(0, bounce + (0.0 if into else 26.0 + 9.0 * kick) + (1.0 - fall * fall) * 760.0), big)
	_prop.rotation = 0.0 if into else 0.06 * way + 0.05 * kick * way
	if fall < 1.0:
		return
	if is_cage:
		# Throws itself against the bars, left and right.
		loser.scale *= 0.84
		var beat := fmod(_since, 0.5) / 0.5
		var side := 1.0 if int(_since / 0.5) % 2 == 0 else -1.0
		loser.position.x += lerpf(-34.0, 34.0, ease(minf(1.0, beat * 2.5), 2.0)) * side
		loser.rotation = 0.16 * side * (1.0 - beat)
		_prop.position.x += side * 12.0 * exp(-maxf(0.0, beat - 0.4) * 14.0) * float(beat > 0.4)
		_prop.rotation = 0.03 * side * exp(-maxf(0.0, beat - 0.4) * 9.0) * float(beat > 0.4)
		suffering.act_out(Fighter.State.STUNNED if beat > 0.4 else Fighter.State.DIZZY)
	elif into:
		_struggle(ground, _prop.position.y + _top_of_prop() * big - bounce)
	else:
		_lie_under(ground, big, kick)


## Flat on its belly, with only its head out from under whatever that was.
func _lie_under(ground: Vector2, big: float, kick: float) -> void:
	var half := _prop.texture.get_width() * _unit * big / 2.0
	var side := _roomy_side(ground, half + 120.0)
	suffering.act_out(Fighter.State.STUNNED)
	loser.scale *= Vector2(0.8 + 0.1 * kick, 1.0)
	loser.rotation = side * (PI / 2.0 - 0.1 * kick)
	loser.position = ground + Vector2(side * (half - 105.0), -76.0)
	var head := ground + Vector2(side * (half + 16.0), -76.0)
	_dazed = head - Vector2(0, 84.0)
	match move.after:
		FinisherData.After.BOUNCE:
			# Squeak. Squeak. Squeak.
			const HOP := 0.56
			var t := fmod(_since, HOP) / HOP
			var up := sin(t * PI)
			_stand_prop(ground - Vector2(0, 14.0 + 130.0 * up), big)
			_prop.scale *= Vector2(1.0 + 0.22 * maxf(0.0, 0.35 - up), 1.0 - 0.4 * maxf(0.0, 0.35 - up))
			_prop.rotation = 0.12 * sin(_since * 9.0)
			loser.scale *= Vector2(0.62 + 0.38 * up, 1.0 + 0.12 * (1.0 - up))
			var hop := int(_since / HOP)
			if hop > 0 and "hop %d" % hop not in _seen:
				_bump("hop %d" % hop, ground, 0.4)
				if hop < 9:
					Sound.play(preload("res://sounds/bell.wav"), 2.6, -14.0)
		FinisherData.After.BURY:
			var deep := smoothstep(0.3, 0.8, _since)
			_prop.position.y += 58.0 * deep
			_prop.show_behind_parent = true
			loser.position += Vector2(side * 46.0, -20.0) * deep
			_dazed += Vector2(side * 46.0, -20.0) * deep
			if deep > 0.0:
				_hole = ground + Vector2(side * -14.0, 8.0)
				_hole_size = Vector2(1.6, 1.7) * deep
			if deep > 0.0 and deep < 1.0 and randf() < 0.6:
				_add_effect("rock", ground + Vector2(randf_range(-150.0, 150.0), -30.0), Color("8a5a34"), randf_range(0.6, 1.1), 0.5)
		FinisherData.After.ROLL:
			# Like dough.
			var swing := maxf(0.0, _since - 0.3)
			var out := sin(swing * 3.2)
			var x := way * maxf(130.0, minf(250.0, absf(_in_view(ground.x + way * 250.0, 110.0) - ground.x))) * absf(out) # Never over the winner.
			_prop.position = ground + Vector2(x, -_bottom_of_prop() * big + 6.0 - 10.0 * absf(out))
			_prop.rotation = 0.5 * absf(out) * way
			loser.rotation = 0.0
			loser.position = ground
			loser.scale.x = signf(loser.scale.x) * absf(winner.scale.y)
			loser.scale.y = absf(winner.scale.y)
			loser.scale *= Vector2(1.5, 0.16 + 0.75 * maxf(0.0, absf(out) - 0.4) + 0.03 * sin(_clock * 16.0))
			_dazed = ground + Vector2(0, -130.0) if absf(out) > 0.8 else Vector2.INF
			_bump("roll %d" % int(swing * 3.2 / PI), ground, 0.35)
		FinisherData.After.OOZE:
			_prop.show_behind_parent = true
			_prop.scale.y *= 1.0 - 0.08 * smoothstep(0.2, 1.2, _since)
			_ooze = ground + Vector2(side * (half - 40.0), -124.0)
			_oozed = smoothstep(0.25, 1.5, _since)
			_ooze_side = side
		FinisherData.After.SCREECH:
			# Too close to the speakers.
			const BEAT := 0.5
			var number := int(_since / BEAT)
			var howl := exp(-fmod(_since, BEAT) * 5.0)
			_prop.rotation += sin(_clock * 60.0) * 0.05 * howl
			loser.position += Vector2(sin(_clock * 71.0), cos(_clock * 57.0)) * 6.0 * howl
			if "howl %d" % number not in _seen:
				_bump("howl %d" % number, ground, 0.2)
				_add_effect("ring", _prop.position + Vector2(0, -60.0), Style.SUN, 1.6, 0.5)


## Goes under in whatever it has landed in, comes up for air, and can't get out.
func _struggle(ground: Vector2, rim: float) -> void:
	const DUNK := 0.95
	loser.scale *= 0.86
	var beat := fmod(_since, DUNK) / DUNK
	# Up fast, a moment of panic, and down again.
	var up := ease(clampf(beat / 0.18, 0.0, 1.0), 0.4) * (1.0 - smoothstep(0.75, 1.0, beat))
	loser.position = Vector2(ground.x + sin(_clock * 30.0) * 5.0 * up, rim + lerpf(125.0, 58.0, up))
	loser.rotation = 0.14 * sin(_clock * 11.0) * up
	_prop.rotation = 0.035 * sin(_clock * 22.0) * up
	suffering.act_out(Fighter.State.STUNNED if beat < 0.45 else Fighter.State.DIZZY)
	if _since > 0.2:
		_bump("up %d" % int(_since / DUNK), Vector2(ground.x, rim), 0.16)
	if beat < 0.3 and randf() < 0.35:
		_add_effect("drop", Vector2(ground.x + randf_range(-90.0, 90.0), rim - randf_range(20.0, 120.0)), Color("8fd4f5"), 0.9, 0.45)


## Off into the sky, ending in a twinkle. What goes up comes down.
func _launch(ground: Vector2, share: float) -> void:
	const BACK := 1.15
	if _prop:
		_prop.visible = share < LANDED + 0.12
		_size_prop(0.5)
		var slide := clampf(share / LANDED, 0.0, 1.0)
		_prop.position = winner.position.lerp(ground, slide) + Vector2(0, -14.0 - sin(slide * PI) * 90.0)
	if _since < BACK:
		_fly_off(ground, clampf((share - LANDED) / 0.28, 0.0, 1.0))
		return
	_twinkle = Vector2.INF
	_crash(Vector2(_in_view(ground.x + way * 150.0, 170.0), ground.y), _since - BACK)


func _fly_off(ground: Vector2, gone: float) -> void:
	if gone <= 0.0:
		return
	loser.position = ground + Vector2(way * 340.0 * gone, -440.0 * ease(gone, 0.6))
	loser.rotation = way * gone * 14.0
	loser.scale *= 1.0 - 0.94 * gone
	if gone >= 1.0:
		loser.modulate.a = 0.0
		_twinkle = loser.position


## Off into the sky, and back down, head first into the grass.
func _fetch(ground: Vector2, share: float) -> void:
	const BACK := 1.0
	const FALL := 0.24
	if _since < BACK:
		_fly_off(ground, clampf((share - LANDED) / 0.26, 0.0, 1.0))
		return
	_twinkle = Vector2.INF
	var down := clampf((_since - BACK) / FALL, 0.0, 1.0)
	var wobble := 0.0
	if down >= 1.0:
		_bump("back", ground, 0.8)
		var after := _since - BACK - FALL
		wobble = sin(after * 24.0) * 0.22 * exp(-after * 3.0) + sin(_clock * 7.0) * 0.04
		_hole = ground
	suffering.act_out(Fighter.State.KNOCKED_OUT if down < 1.0 else Fighter.State.DASH, MoveData.Motion.BITE, 0.0, 0.3)
	# The head is under the grass, so only the rest shows.
	var head := loser.get_node_or_null("Parts/Head") as Node2D
	if head and down >= 1.0:
		head.self_modulate.a = 0.0
	_hold_loser(ground + Vector2(0, (2.0 if down >= 1.0 else -34.0) - 760.0 * (1.0 - down * down)), PI + wobble)


## Packed inside the prop, which then stays, rolls about or floats up.
func _wrap(ground: Vector2, grow: float) -> void:
	const BIG := 1.02
	const POP := 1.05
	var middle := ground + Vector2(0, -78)
	_prop.visible = grow > 0.0
	_size_prop(BIG * maxf(0.01, ease(grow, 0.4)))
	_prop.position = middle
	_prop.rotation = 0.0
	if grow <= 0.0:
		return
	var top := _top_of_prop() * BIG
	# What can't be looked through lets the head stick out.
	var deep := top + 34.0 if _is_solid else 58.0
	loser.scale *= lerpf(1.0, 0.72, grow)
	loser.position = middle + Vector2(0, deep * grow + 78.0 * (1.0 - grow))
	if grow < 1.0:
		return
	suffering.act_out(Fighter.State.STUNNED if fmod(_since, 0.8) < 0.4 else Fighter.State.DIZZY)
	var fight_it := sin(_clock * 26.0) * maxf(0.0, sin(_clock * 4.0))
	match move.kind:
		FinisherData.Kind.WRAP_STAY:
			_prop.rotation = fight_it * 0.09
			_prop.position = ground + Vector2(0, 6.0 - _bottom_of_prop() * BIG)
			# Pushes until its head pops out, and gets pulled back in.
			var push := maxf(0.0, sin(_since * 5.2)) if _is_solid else 0.0
			_prop.scale *= Vector2(1.0 - 0.07 * push, 1.0 + 0.08 * push)
			loser.position = _prop.position + Vector2(0, deep + 48.0 - 40.0 * push).rotated(_prop.rotation)
			if not _is_solid:
				loser.position = _prop.position + Vector2(fight_it * 6.0, deep)
			loser.rotation = _prop.rotation * 1.6
		FinisherData.Kind.WRAP_ROLL:
			# As far as the fence, back again, and a last wobble.
			var far := absf(_in_view(ground.x + way * 420.0, 120.0) - ground.x)
			var out := clampf((_since - 0.3) / 0.6, 0.0, 1.0)
			var back := clampf((_since - 0.9) / 0.9, 0.0, 1.0)
			var distance := way * far * (out * out - 0.86 * ease(back, 0.5))
			if _since > 0.9:
				_bump("fence", ground + Vector2(way * far, -60.0), 0.6)
			if back >= 1.0:
				distance += sin(_since * 9.0) * 26.0 * exp(-(_since - 1.8) * 2.0)
				_dazed = middle + Vector2(distance, top - (112.0 if _is_solid else 24.0))
			_prop.position += Vector2(distance, 0)
			# Ends the right way up.
			_prop.rotation = distance / (0.14 * far) * TAU * 0.43 if back < 1.0 else 0.012 * (distance - way * 0.14 * far)
			if back < 1.0:
				_prop.rotation = way * (out * out - ease(back, 0.5)) * TAU * 2.0
			loser.position = _prop.position + Vector2(0, deep).rotated(_prop.rotation)
			loser.rotation = _prop.rotation
		FinisherData.Kind.WRAP_FLOAT:
			var up := 270.0 * ease(clampf(_since / 0.9, 0.0, 1.0), -1.8)
			var swing := sin(_since * 3.4) * 0.28
			if _is_solid:
				# Hung up for later, by the feet, in a long bag.
				var hook := ground + Vector2(0, -900.0)
				_prop.position = hook + Vector2(0, 900.0 + middle.y - ground.y - up * 0.6).rotated(swing * 0.3)
				_prop.scale *= Vector2(0.92, 1.4)
				deep = top * 1.4 + 34.0
				_prop.rotation = PI + swing + fight_it * 0.08
				loser.position = _prop.position + Vector2(0, deep).rotated(_prop.rotation)
				loser.rotation = _prop.rotation
				_thread = PackedVector2Array([hook, _prop.position + Vector2(0, -top * 1.4 - 6.0).rotated(_prop.rotation)])
			elif _since < POP:
				_prop.position += Vector2(sin(_since * 5.0) * 30.0, -up)
				_prop.scale *= 1.0 + 0.05 * sin(_clock * 14.0)
				loser.position = _prop.position + Vector2(fight_it * 8.0, deep)
				loser.rotation = fight_it * 0.2
			else:
				_prop.visible = false
				if "burst" not in _seen:
					_bump("burst", middle - Vector2(0, up), 0.5)
					for i in 12:
						_add_effect("drop" if i % 2 else "puff", middle + Vector2(randf_range(-80.0, 80.0), -up + randf_range(-80.0, 80.0)), Color("e6f7ff"), 1.2, 0.6)
				_plunge(ground, _since - POP, up + 78.0)


## Hangs in the air for a moment, looks, and drops flat on the ground.
func _plunge(ground: Vector2, t: float, high: float) -> void:
	const LOOK := 0.22
	var down := clampf((t - LOOK) / 0.2, 0.0, 1.0)
	suffering.act_out(Fighter.State.STUNNED)
	loser.rotation = 0.0
	loser.position = ground - Vector2(0, high * (1.0 - down * down))
	if down < 1.0:
		return
	_bump("plunged", ground, 0.9)
	var after := t - LOOK - 0.2
	loser.scale *= Vector2(1.5, 0.42 + 0.3 * exp(-after * 5.0) * sin(after * 24.0))
	suffering.act_out(Fighter.State.DIZZY)
	_dazed = ground + Vector2(0, -105.0)


## A golden light runs up the rival, which freezes, and a pedestal pushes it up.
func _gild(ground: Vector2, fall: float, share: float) -> void:
	if _gold == null:
		_gold = ShaderMaterial.new()
		_gold.shader = GOLD
		var parts := loser.get_node("Parts") as Node2D
		parts.material = _gold
		_paint(parts)
	var rise := smoothstep(LANDED + 0.06, LANDED + 0.22, share)
	var tall := absf(loser.scale.y)
	_gold.set_shader_parameter("line", lerpf(ground.y + 20.0, ground.y - 420.0 * tall, fall))
	if fall > 0.0:
		suffering.act_out(Fighter.State.STUNNED) # Not how it wanted to be remembered.
	if fall >= 1.0:
		_gold.set_shader_parameter("line", -10000.0) # Gold all over, wherever it goes.
		loser.is_frozen = true
	var high := 146.0 * rise
	_prop.visible = rise > 0.0
	_size_prop(1.1)
	_prop.position = ground + Vector2(0, 6.0 - _bottom_of_prop() * 1.1 + 150.0 * (1.0 - rise))
	_prop.region_enabled = true
	# Only the part above the grass shows while it comes up.
	var shown := _prop.texture.get_height() / 2.0 + _bottom_of_prop() - 136.0 * (1.0 - rise)
	_prop.region_rect = Rect2(0, 0, _prop.texture.get_width(), shown)
	_prop.offset.y = (shown - _prop.texture.get_height()) / 2.0
	loser.position = ground + Vector2(0, -high)


func _paint(node: Node) -> void:
	for child in node.get_children():
		if child is CanvasItem:
			(child as CanvasItem).use_parent_material = true
		_paint(child)


## A truck runs the rival over. The next one is right behind it.
func _drive(ground: Vector2, fall: float) -> void:
	const NOSE := 190.0
	const NEXT := 1.2
	const SPEED := 2100.0
	var is_second := _since > NEXT - 0.5
	var time := _since - NEXT if is_second else _since if fall >= 1.0 else (fall - 1.0) * 0.45
	var front := ground.x + way * SPEED * time
	_prop.visible = fall > 0.0 and time < 0.75
	_stand_prop(Vector2(front - way * NOSE, ground.y - absf(sin(_clock * 22.0)) * 5.0 + 14.0), 1.55)
	_prop.scale.x *= way
	if _prop.visible and Engine.get_process_frames() % 5 == 0:
		_add_effect("dust", Vector2(front - way * 330.0, ground.y), Color("e8dcc8"), 0.9, 0.4)
	if fall < 1.0:
		return
	# Flat, peels itself off the road, sees the other one, and flat again.
	var up := smoothstep(0.35, 0.7, _since)
	if _since > NEXT:
		_bump("next", ground, 0.9)
		up = 0.62 * smoothstep(NEXT + 0.5, NEXT + 1.0, _since)
	else:
		loser.position.x += sin(_clock * 60.0) * 5.0 * smoothstep(0.7, 0.9, _since)
	suffering.act_out(Fighter.State.STUNNED if up < 0.5 or _since < NEXT else Fighter.State.DIZZY)
	loser.scale *= Vector2(1.7 - 0.6 * up, 0.15 + 0.62 * up + 0.03 * sin(_clock * 17.0))
	if _since > NEXT + 0.9:
		_dazed = ground + Vector2(0, -125.0)


## Carried home, very slowly.
func _ride(ground: Vector2, fall: float) -> void:
	_prop.visible = fall > 0.0
	var crawl := 34.0 * _since + 7.0 * sin(_since * 5.0)
	var at := ground + Vector2(way * (crawl - 700.0 * (1.0 - fall) * (1.0 - fall)), 0.0)
	_stand_prop(at, 1.3)
	_prop.scale *= Vector2(way * (1.0 + 0.03 * sin(_since * 5.0)), 1.0)
	if fall >= 1.0:
		var hop := clampf(_since / 0.35, 0.0, 1.0)
		loser.scale *= 0.8
		loser.position = ground.lerp(at + Vector2(way * -26.0, -178.0), hop) - Vector2(0, sin(hop * PI) * 90.0)
		if hop >= 1.0:
			_bump("sat down", loser.position, 0.2)


## Falls into the box, and pops out of it on a spring.
func _jump_out(ground: Vector2, fall: float) -> void:
	const WAIT := 0.55
	_prop.visible = fall > 0.0
	_stand_prop(ground - Vector2(0, _bounce_after_landing() + (1.0 - fall * fall) * 760.0), 1.12)
	if fall < 1.0:
		return
	if _since < WAIT:
		# Rattles before it opens.
		_prop.rotation = sin(_since * 60.0) * 0.06 * _since / WAIT
		loser.modulate.a = 0.0
		return
	_prop.rotation = 0.0
	var lid := ground + Vector2(0, -150)
	_bump("open", lid, 0.6)
	var out := _since - WAIT
	var high := 110.0 + 130.0 * exp(-out * 1.7) * cos(out * 13.0) if out > 0.1 else 2400.0 * out
	var lean := sin(out * 5.0) * 0.2
	var seat := lid + Vector2(sin(lean) * high, -high)
	loser.scale *= 0.74
	loser.position = seat
	loser.rotation = lean
	suffering.act_out(Fighter.State.STUNNED)
	_spring.clear()
	for i in 41:
		var t := i / 40.0
		_spring.append(lid.lerp(seat, t) + Vector2(sin(t * TAU * 6.0) * 26.0, 8.0))


## One peel, two feet in the air.
func _slip(ground: Vector2, fall: float) -> void:
	const FLIGHT := 0.75
	var throw := clampf(fall, 0.0, 1.0)
	_prop.visible = throw > 0.0
	_size_prop(0.62)
	var spot := ground + Vector2(way * -20.0, -16.0)
	_prop.position = (winner.position + Vector2(way * 60.0, -140.0)).lerp(spot, throw) - Vector2(0, sin(throw * PI) * 70.0)
	_prop.rotation = way * (1.0 - throw) * 6.0
	if throw < 1.0:
		return
	var air := clampf(_since / FLIGHT, 0.0, 1.0)
	suffering.act_out(Fighter.State.STUNNED)
	var turn := -way * (air * (TAU + PI / 2.0))
	var lying := ground + Vector2(way * 40.0, -44.0)
	var up := sin(air * PI) * 250.0
	_hold_loser((ground + Vector2(0, -MIDDLE)).lerp(lying, air) - Vector2(0, up), turn)
	# The peel comes down last, on its face.
	var peel := clampf(_since / (FLIGHT + 0.42), 0.0, 1.0)
	var face := lying + Vector2(way * -78.0, -44.0)
	_prop.position = spot.lerp(face, peel) - Vector2(0, sin(peel * PI) * 340.0)
	_prop.rotation = way * peel * TAU * 2.0
	if air >= 1.0:
		_bump("down", ground, 0.8)
	if peel >= 1.0:
		_bump("peel", face, 0.15)


## The plug is out.
func _swirl(ground: Vector2, fall: float) -> void:
	const TIME := 1.35
	_prop.visible = fall > 0.0
	_size_prop(1.5 * ease(fall, 0.4) * (1.0 - smoothstep(TIME + 0.35, TIME + 0.7, _since)))
	_prop.position = ground + Vector2(0, 4)
	if fall < 1.0:
		return
	var gone := clampf(_since / TIME, 0.0, 1.0)
	var turn := gone * gone * 26.0 + _since * 4.0
	suffering.act_out(Fighter.State.STUNNED)
	loser.scale *= Vector2(cos(turn), 1.0) * (1.0 - gone)
	loser.position = ground + Vector2(cos(turn * 0.6) * 90.0, sin(turn * 0.6) * 24.0) * (1.0 - gone) * minf(1.0, _since * 4.0)
	if randf() < 0.3 and gone < 1.0:
		_add_effect("drop", ground + Vector2(randf_range(-130.0, 130.0), randf_range(-60.0, 0.0)), Color("58b8f0"), 0.8, 0.4)
	if _since > TIME + 0.4:
		# Even the drain gives it back.
		_spit_out(ground, _since - TIME - 0.4)
	elif gone >= 1.0:
		loser.modulate.a = 0.0
		if "gulp" not in _seen:
			_bump("gulp", ground, 0.3)
			for i in 9:
				_add_effect("drop", ground + Vector2(randf_range(-40.0, 40.0), -20.0 - i * 12.0), Color("58b8f0"), 1.1, 0.5)


## Up out of the hole, and down next to it, soaked.
func _spit_out(ground: Vector2, t: float) -> void:
	var fly := clampf(t / 0.5, 0.0, 1.0)
	var land := Vector2(_in_view(ground.x + way * 120.0), ground.y)
	loser.scale = Vector2(signf(loser.scale.x), 1.0) * absf(winner.scale.y)
	loser.modulate = Color(0.72, 0.9, 1.15)
	_bump("burp", ground, 0.6)
	if fly < 1.0:
		suffering.act_out(Fighter.State.STUNNED)
		_hold_loser((ground + Vector2(0, -20.0)).lerp(land + Vector2(0, -MIDDLE), fly) - Vector2(0, sin(fly * PI) * 260.0), way * fly * TAU, minf(1.0, fly * 3.0 + 0.2))
		_add_effect("drop", loser.position, Color("58b8f0"), 1.2, 0.5)
		return
	_bump("plop", land, 0.7)
	suffering.act_out(Fighter.State.DIZZY)
	loser.position = land
	loser.scale *= Vector2(1.16, 0.74 + 0.02 * sin(_clock * 20.0))
	_dazed = land + Vector2(0, -170.0)
	if randf() < 0.25:
		_add_effect("drop", land + Vector2(randf_range(-60.0, 60.0), -110.0), Color("58b8f0"), 0.9, 0.45)


## A puff, and there stands somebody else.
func _swap(ground: Vector2, fall: float) -> void:
	if fall < 1.0:
		if fall > 0.0:
			loser.position.x += sin(_clock * 60.0) * 7.0 * fall
			loser.modulate = Color(1, 1, 1).lerp(Color(3, 3, 3), fall)
		return
	loser.modulate = Color(1, 1, 1, 0)
	if "puff" not in _seen:
		_seen.puff = true
		for i in 14:
			_add_effect("puff", ground + Vector2(randf_range(-80.0, 80.0), randf_range(-190.0, 0.0)), Color("fff6e3"), randf_range(1.6, 3.0), 0.7)
	_prop.visible = true
	var pop := 1.0 + 0.5 * exp(-_since * 5.0) * cos(_since * 18.0) - exp(-_since * 14.0)
	var hop := maxf(0.0, sin(_since * 4.4) - 0.5) * 90.0
	var squash := 1.0 - 0.12 * maxf(0.0, -sin(_since * 4.4 + 0.6))
	_stand_prop(ground, 0.72 * maxf(pop, 0.01))
	_prop.position.y -= hop
	_prop.scale *= Vector2((2.0 - squash) * -way, squash)
	if _since > 0.6:
		_bubble = ground + Vector2(way * 112.0, -208.0 - 0.3 * hop) # Remembers better days.


## Falls onto the rival, who has to keep it on.
func _wear(ground: Vector2, fall: float) -> void:
	var is_wig := move.kind == FinisherData.Kind.WIG
	var part := loser.get_node_or_null("Parts/Head" if is_wig else "Parts/Body") as Sprite2D
	if part == null: # A snake is mostly neck.
		part = loser.get_node("Parts/Coils") as Sprite2D
	_prop.visible = fall > 0.0
	var area := part.get_rect()
	var wide := (area.size.x * 1.02 if is_wig else area.size.x * 1.55)
	var spot := area.get_center() + (Vector2(0, -area.size.y * 0.24) if is_wig else Vector2(0, -area.size.y * 0.04))
	if fall < 1.0:
		_size_prop(1.1)
		_prop.position = ground + Vector2(0, -150.0 - 640.0 * (1.0 - fall * fall))
		return
	var head := loser.get_node_or_null("Parts/Head") as Sprite2D
	if _prop.get_parent() == self:
		remove_child(_prop)
		if is_wig or head == null:
			part.add_child(_prop)
		else:
			# Over legs and body, under the chin.
			var parts := head.get_parent()
			parts.add_child(_prop)
			parts.move_child(_prop, head.get_index())
		if effects:
			for i in 10:
				effects.add("ray", ground + Vector2(randf_range(-110.0, 110.0), randf_range(-230.0, 0.0)), Color.from_hsv(randf(), 0.5, 1.0), 1.0, 0.7)
	_prop.position = spot
	if not is_wig and head:
		wide = clampf(head.get_rect().size.x * head.scale.x * 0.92, area.size.x * 1.75, area.size.x * 2.1)
		_prop.position = part.transform * spot + Vector2(0, 14.0)
		_prop.rotation = part.rotation
	# The drawing fills most of its picture.
	_prop.scale = Vector2.ONE * wide / (_prop.texture.get_width() * 0.8) * (1.0 + 0.35 * exp(-_since * 7.0) * cos(_since * 26.0))
	# Everybody can see it. There is nowhere to hide.
	var is_hiding := fmod(_since, 1.3) > 0.65
	suffering.act_out(Fighter.State.GUARD if is_hiding else Fighter.State.DIZZY)
	loser.scale *= Vector2(1.04, 0.9) if is_hiding else Vector2.ONE
	loser.position.x += sin(_clock * 46.0) * (5.0 if is_hiding else 2.0)
	if randf() < 0.12:
		_add_effect("drop", ground + Vector2(randf_range(-60.0, 60.0), -170.0), Color("8fd4f5"), 0.9, 0.5)


## A shower that ends in a pile.
func _rain(ground: Vector2, share: float) -> void:
	const ROWS: Array[int] = [4, 3, 2]
	const DROP := 0.2
	var size := 0.42 if _unit < 1.0 else 0.34
	var step := 240.0 * size * 0.8
	var time := (share - LANDED) * Fight.FINISHER_FRAMES / 60.0 if _since == 0.0 else _since
	var i := 0
	for row in ROWS.size():
		for at in ROWS[row]:
			# From the ends to the middle, one after the other.
			var due := i * 0.1 + (0.0 if i == 0 else 0.12)
			var fall := clampf((time - due) / DROP + 1.0, 0.0, 1.0)
			var piece := _pieces[i]
			var x := (at - (ROWS[row] - 1) / 2.0) * step
			var rest := ground + Vector2(x, -step * 0.42 - row * step * 0.72)
			piece.visible = fall > 0.0
			piece.scale = Vector2.ONE * size * _unit
			piece.position = rest - Vector2(0, 760.0 * (1.0 - fall))
			piece.rotation = (1.0 - fall) * 9.0 + i * 1.3
			if fall >= 1.0:
				_bump("piece %d" % i, piece.position, 0.18)
			i += 1
	if _since <= 0.0:
		return
	# Sinks a little further with every hit, and then looks out over the top.
	var down := clampf(_since / 0.85, 0.0, 1.0)
	var out := clampf((_since - 1.25) / 0.2, 0.0, 1.0)
	loser.position.y -= out * ((34.0 if move.is_see_through else 108.0) + 5.0 * sin(_clock * 3.4))
	loser.rotation = out * 0.14 * sin(_clock * 3.4)
	if out >= 1.0:
		_dazed = loser.position + Vector2(0, -190.0)
	loser.scale *= Vector2(1.0 + 0.1 * down, 1.0 - 0.16 * down - 0.07 * absf(sin(minf(_since, 1.0) * 31.0)))
	suffering.act_out(Fighter.State.STUNNED if down < 1.0 else Fighter.State.DIZZY)


## Into the screen, and slowly down it.
func _splat(ground: Vector2, share: float, fall: float) -> void:
	const FLIGHT := 0.34
	_prop.visible = share > STRIKE * 0.5 and _since < 0.5
	_size_prop(0.8 + 0.5 * fall)
	var from := winner.position + Vector2(way * -60.0, -130.0)
	_prop.position = from.lerp(ground + Vector2(way * -80.0, -110.0), fall * fall) + Vector2(way * -900.0 * maxf(0.0, _since - 0.2), 0)
	_prop.rotation = way * PI / 2.0
	_prop.flip_h = way < 0
	if fall < 1.0:
		return
	var view := get_viewport().get_canvas_transform().affine_inverse()
	var middle := view * (get_viewport_rect().size * Vector2(0.5, 0.45))
	var near := view.get_scale().x # Large on screen, however far the camera is.
	var out := clampf(_since / FLIGHT, 0.0, 1.0)
	var slide := maxf(0.0, _since - FLIGHT - 0.5)
	if slide > 1.0:
		loser.z_index = 0
		_crash(Vector2(_in_view(ground.x, 190.0), ground.y), slide - 1.0)
		return
	suffering.act_out(Fighter.State.STUNNED)
	loser.z_index = 3
	var at := (ground + Vector2(0, -MIDDLE)).lerp(middle, out) + Vector2(0, 640.0 * slide * slide * near)
	_hold_loser(at, way * (1.0 - out) * 8.0 + 0.12 * way, lerpf(1.0, 3.5 * near, out * out))
	if out >= 1.0:
		_bump("glass", middle, 0.9)
		# Squashed flat against the glass at first.
		var flat := exp(-(_since - FLIGHT) * 6.0)
		loser.scale *= Vector2(1.0 + 0.3 * flat, 1.0 - 0.2 * flat)


## A cat, a shelf, and something on the shelf.
func _nudge(ground: Vector2, fall: float) -> void:
	const HIGH := 150.0
	const PUSHES: Array[Vector2] = [Vector2(0.1, 36.0), Vector2(0.62, 72.0), Vector2(1.14, 150.0)]
	var up := HIGH * ease(fall, 0.3)
	_shelf = Rect2(ground.x - way * 25.0 - 105.0, ground.y - up, 210.0, up)
	var pushed := 0.0
	var paw := 0.0
	for push in PUSHES:
		var part := clampf((_since - push.x) / 0.16, 0.0, 1.0)
		pushed = lerpf(pushed, push.y, part)
		paw = maxf(paw, part * (1.0 - clampf((_since - push.x - 0.26) / 0.16, 0.0, 1.0)))
	_prop.visible = fall > 0.0
	_size_prop(1.0)
	_prop.scale.x *= way
	_prop.position = ground + Vector2(way * (pushed - 172.0 - 60.0 * (1.0 - paw) - 260.0 * (1.0 - fall)), -up - 74.0)
	var over := _since - PUSHES[-1].x - 0.16
	if over < 0.0:
		loser.position = ground + Vector2(way * pushed, -up)
		if paw > 0.5:
			loser.position.x += sin(_clock * 50.0) * 3.0
		return
	# Looks, and then falls.
	var drop := clampf((over - 0.18) / 0.22, 0.0, 1.0)
	suffering.act_out(Fighter.State.STUNNED)
	loser.position = ground + Vector2(way * (pushed + 20.0 * drop), -up * (1.0 - drop * drop))
	if drop >= 1.0:
		_bump("landed", loser.position, 1.0)
		loser.scale *= Vector2(1.3, 0.3 + 0.14 * exp(-(over - 0.4) * 4.0) * sin(over * 30.0))


## A very large foot, twice.
func _stomp(ground: Vector2, fall: float) -> void:
	const AGAIN := 0.85
	const FALL := 0.14
	var high := 1.0 - fall * fall
	if _since > 0.0:
		var lift := clampf((_since - 0.25) / 0.3, 0.0, 1.0)
		high = lift
		if _since > AGAIN - FALL:
			high = 1.0 - clampf((_since - AGAIN + FALL) / FALL, 0.0, 1.0)
		if _since > AGAIN:
			_bump("again", ground, 0.9)
			high = clampf((_since - AGAIN - 0.35) / 0.35, 0.0, 1.0)
	_prop.visible = fall > 0.0
	_stand_prop(ground + Vector2(0, -12.0 - 720.0 * high), 1.8)
	_prop.scale.x *= way
	if fall < 1.0:
		return
	# Peels itself off the ground, only to be flattened again.
	var up := clampf((_since - 0.5) / 0.3, 0.0, 1.0) if _since < AGAIN else 0.0
	var flutter := 0.03 * sin(_clock * 16.0)
	if _since > AGAIN + 0.8:
		up = 0.36 * smoothstep(AGAIN + 0.8, AGAIN + 1.3, _since) # Never quite the same again.
		_dazed = ground + Vector2(0, -110.0)
	loser.scale *= Vector2(1.45 - 0.3 * up, 0.12 + 0.5 * up + flutter)
	suffering.act_out(Fighter.State.DIZZY)


## Leg day. Until the legs can't keep up.
func _run(ground: Vector2, fall: float) -> void:
	const TIRED := 0.85
	var size := 1.36 * ease(fall, 0.4)
	_prop.visible = fall > 0.0
	_size_prop(maxf(size, 0.01))
	var middle := ground + Vector2(0, -118.0 * size)
	_prop.position = middle + Vector2(0, sin(_clock * 40.0) * 2.0 * fall)
	var turn := minf(_since, TIRED)
	var round_we_go := maxf(0.0, _since - TIRED) * 8.0
	_prop.rotation = way * (turn * turn * 11.0 + round_we_go)
	if fall < 1.0:
		return
	loser.scale *= 0.74
	if _since < TIRED:
		var slip := smoothstep(TIRED - 0.35, TIRED, _since)
		loser.position = ground + Vector2(way * (-24.0 + 24.0 * slip) + sin(_since * 22.0) * 7.0, -14.0)
		loser.rotation = way * 0.22
		suffering.act_out(Fighter.State.DASH, MoveData.Motion.BITE, 0.0, -way * 5.0)
		if randf() < 0.5:
			_add_effect("drop", loser.position + Vector2(randf_range(-40.0, 40.0), -170.0), Color("8fd4f5"), 0.9, 0.45)
		return
	# Over the top, and over the top again.
	_bump("tripped", ground, 0.5)
	suffering.act_out(Fighter.State.STUNNED)
	var rim := middle.distance_to(ground) - 14.0
	loser.position = middle + Vector2(0, rim).rotated(way * round_we_go)
	loser.rotation = way * round_we_go
	_bump("over %d" % int(round_we_go / TAU), ground, 0.2)


## Turned all the way up.
func _blast(ground: Vector2, fall: float) -> void:
	const HOLD := 1.15
	const BEAT := 0.24
	_prop.visible = fall > 0.0
	var spot := Vector2((winner.position.x + ground.x) / 2.0 + way * 46.0, ground.y + 6.0)
	var beat := exp(-fmod(_since, BEAT) * 14.0) if _since > 0.0 else 0.0
	_stand_prop(spot - Vector2(0, _bounce_after_landing(20.0) + (1.0 - fall * fall) * 760.0), 1.0)
	_prop.scale *= Vector2(1.0 + 0.1 * beat, 1.0 - 0.05 * beat)
	if fall < 1.0:
		return
	var number := int(_since / BEAT)
	if "beat %d" % number not in _seen:
		_bump("beat %d" % number, spot, 0.22)
		_add_effect("ring", spot + Vector2(way * 40.0, -90.0), Style.SUN, 1.5, 0.45)
	suffering.act_out(Fighter.State.STUNNED)
	if _since < HOLD:
		# Holds on to the grass while its feet are already flying.
		var lift := minf(_since / 0.3, 1.0)
		loser.rotation = way * (1.25 * lift + 0.12 * sin(_clock * 34.0))
		loser.position = ground + Vector2(way * (30.0 * lift + 14.0 * _since), -46.0 * lift + sin(_clock * 41.0) * 5.0)
		return
	var gone := _since - HOLD
	var wall := _in_view(ground.x + way * 600.0, 46.0)
	var flown := ground.x + way * (110.0 + 1500.0 * gone)
	if (wall - flown) * way > 0.0:
		_hold_loser(Vector2(flown, ground.y - 100.0 - 260.0 * gone), way * (1.25 + gone * 14.0))
		return
	# There is a fence there, and the music won't let it down.
	_bump("fence", Vector2(wall, ground.y - 150.0), 0.8)
	_hold_loser(Vector2(wall, ground.y - 170.0 + 16.0 * beat), way * PI / 2.0 + 0.1 * beat, 1.0)
	loser.scale *= Vector2(1.25 + 0.1 * beat, 0.55 - 0.12 * beat)


## Red in the sun, black in the fire.
func _cook(ground: Vector2, fall: float, delta: float) -> void:
	var done := clampf(_since / 0.8, 0.0, 1.0) if _prop else clampf(_since / 0.35, 0.0, 1.0)
	var head := ground + Vector2(0, -205.0)
	if _prop:
		_prop.visible = fall > 0.0
		_size_prop(1.0 + 0.05 * sin(_clock * 6.0))
		_prop.position = ground + Vector2(way * -20.0, -330.0 - 420.0 * (1.0 - ease(fall, 0.4)))
		_prop.rotation = sin(_clock * 1.6) * 0.2
	elif fall > 0.0 and _since < 0.5 and effects:
		effects.add_element(pet.element, ground + Vector2(randf_range(-70.0, 70.0), randf_range(-150.0, 0.0)), 1.5, 3)
	loser.modulate = Color.WHITE.lerp(Color(1.0, 0.42, 0.34) if _prop else Color(0.13, 0.11, 0.13), done)
	if done <= 0.0:
		return
	if randf() < delta * 14.0:
		_add_effect("puff", head + Vector2(randf_range(-50.0, 50.0), 10.0), Color(0.45, 0.42, 0.46), randf_range(1.0, 1.8), 0.8)
	if _prop == null:
		# Only a pair of eyes is left.
		suffering.act_out(Fighter.State.READY)
		_eyes = head if fmod(_since, 1.1) < 0.95 else Vector2.INF
	else:
		loser.position.x += sin(_clock * 44.0) * 3.0 * done


## A cloud of pine, and over it goes.
func _spray(ground: Vector2, share: float, fall: float, delta: float) -> void:
	const HOLD := 0.95
	_prop.visible = share > STRIKE * 0.5
	_size_prop(0.7)
	_prop.scale.x *= way
	var is_on := fall > 0.0 and _since < HOLD - 0.2
	_prop.position = winner.position.lerp(ground, 0.42) + Vector2(sin(_clock * 50.0) * 3.0 if is_on else 0.0, -96.0)
	_prop.rotation = way * 0.12
	if _since > HOLD:
		_prop.position.y += minf(1.0, (_since - HOLD) * 3.0) * 30.0
	if is_on and randf() < delta * 40.0:
		var color: Color = [Color("bff0d8"), Color("fff6e3"), Color("8fdcb0")].pick_random()
		_add_effect("puff", _prop.position + Vector2(way * randf_range(60.0, 200.0), randf_range(-90.0, 30.0)), color, randf_range(1.6, 2.8), 0.6)
		_add_effect("leaf", ground + Vector2(randf_range(-80.0, 80.0), randf_range(-210.0, -40.0)), Color("6cc04a"), 0.8, 0.5)
	if fall < 1.0:
		return
	if _since < HOLD:
		suffering.act_out(Fighter.State.STUNNED)
		loser.modulate = Color.WHITE.lerp(Color(0.72, 1.0, 0.8), _since / HOLD)
		return
	# Stiff as a board.
	var tip := clampf((_since - HOLD) / 0.34, 0.0, 1.0)
	loser.modulate = Color(0.72, 1.0, 0.8)
	loser.is_frozen = true
	loser.rotation = way * tip * tip * PI / 2.0
	loser.position = ground + Vector2(way * -60.0 * tip, -46.0 * tip)
	if tip >= 1.0:
		_bump("tipped", ground, 0.6)
		if randf() < delta * 6.0:
			_add_effect("ray", ground + Vector2(way * randf_range(-40.0, 170.0), randf_range(-120.0, -20.0)), Color("eafff2"), 0.8, 0.6)


## Tucked in, spun, off the fence and back.
func _spin(ground: Vector2, fall: float) -> void:
	const SPIN_UP := 0.4
	const BACK := 0.85
	const STOP := 1.55
	_prop.visible = fall > 0.0
	var far := _in_view(ground.x + way * 420.0, 150.0) - ground.x
	var out := clampf((_since - SPIN_UP) / (BACK - SPIN_UP), 0.0, 1.0)
	var back := ease(clampf((_since - BACK) / (STOP - BACK), 0.0, 1.0), 0.5)
	var at := ground + Vector2(far * (out * out - 0.9 * back), 0)
	_stand_prop(at - Vector2(0, _bounce_after_landing() + (1.0 - fall * fall) * 760.0), 1.22)
	if fall < 1.0:
		return
	if _since > BACK:
		_bump("fence", ground + Vector2(far, -60.0), 0.6)
	var spin := minf(_since, STOP)
	var turn := spin * 26.0 - 6.0 * spin * spin
	if _since < STOP:
		_prop.scale.x *= 0.72 + 0.28 * absf(cos(turn))
		_prop.rotation = 0.05 * sin(turn * 0.5)
		_prop.flip_h = cos(turn) < 0.0
		if randf() < 0.4:
			_add_effect("dust", at + Vector2(randf_range(-100.0, 100.0), 0), Color("e8dcc8"), 0.7, 0.35)
	# The head goes round as well, and round, long after the shell has stopped.
	var rim := _prop.position.y + _top_of_prop() * 1.22
	var wobble := sin(_since * 7.0)
	loser.scale *= 0.8
	loser.scale.x *= cos(turn) if _since < STOP and absf(cos(turn)) > 0.25 else 1.0
	loser.position = Vector2(at.x + (0.0 if _since < STOP else 12.0 * wobble), rim + 46.0)
	loser.rotation = 0.0 if _since < STOP else 0.16 * wobble
	suffering.act_out(Fighter.State.STUNNED if _since < STOP else Fighter.State.DIZZY)
	if _since >= STOP:
		_dazed = Vector2(loser.position.x + 14.0 * wobble, rim - 125.0)


## There's always room for one more.
func _pocket(ground: Vector2, fall: float) -> void:
	const SMALL := 0.44
	var tall := absf(winner.scale.y)
	var belly := winner.position + Vector2(way * 8.0, -105.0) * tall
	if _since > 0.0:
		belly.y -= 40.0 * absf(sin(_clock * 6.0)) * tall # Leaps along.
	_prop.visible = _since > 0.1
	_size_prop(0.36)
	_prop.position = belly
	_prop.z_index = 2
	if fall < 1.0:
		loser.scale *= Vector2(1.0, 1.0 - 0.3 * fall)
		return
	loser.z_index = 1
	var hop := clampf(_since / 0.5, 0.0, 1.0)
	loser.scale *= lerpf(1.0, SMALL, hop)
	loser.position = ground.lerp(belly + Vector2(0, 14.0), hop) - Vector2(0, sin(hop * PI) * 190.0)
	loser.rotation = way * -TAU * hop
	if hop >= 1.0:
		_bump("tucked in", belly, 0.25)
		loser.rotation = sin(_clock * 6.0) * 0.1


## Up and down, up and down.
func _yoyo(ground: Vector2, fall: float) -> void:
	if fall <= 0.0:
		return
	var top := ground + Vector2(0, -900.0)
	var middle := ground + Vector2(0, -MIDDLE)
	if fall < 1.0:
		_thread = PackedVector2Array([top, top.lerp(middle, fall)])
		return
	var at := ground + Vector2(sin(_since * 1.7) * 40.0 * way, -230.0 - 165.0 * cos(_since * 5.4 + PI * exp(-_since * 9.0)))
	suffering.act_out(Fighter.State.STUNNED)
	_hold_loser(at, _since * 9.0 * way, 0.86)
	_thread = PackedVector2Array([top, at])
	if at.y > ground.y - 85.0:
		_bump("down %d" % int(_since * 5.4 / TAU), ground, 0.2)


## Something for over the sofa.
func _stick(ground: Vector2, fall: float) -> void:
	var middle := ground + Vector2(way * 10.0, -205.0)
	_prop.visible = fall > 0.0
	var give := 0.16 * exp(-_since * 3.0) * cos(_since * 22.0) if _since > 0.0 else 0.0
	_size_prop(1.75 * maxf(0.01, ease(fall, 0.4)) * (1.0 + give))
	_prop.position = middle
	_prop.rotation = sin(_clock * 1.8) * 0.06
	if fall < 1.0:
		return
	var up := clampf(_since / 0.22, 0.0, 1.0)
	suffering.act_out(Fighter.State.WON) # Arms and legs everywhere.
	_hold_loser((ground + Vector2(0, -MIDDLE)).lerp(middle, up), PI * up + _prop.rotation, 0.96)
	if up >= 1.0:
		_bump("stuck", middle, 0.4)
		loser.is_frozen = _since > 0.45


## Distance from the middle of the prop's picture down to where it ends, at its
## usual size.
func _bottom_of_prop() -> float:
	_measure()
	return _bottom


## The same, up to where it begins. Less than 0.
func _top_of_prop() -> float:
	_measure()
	return _top


func _measure() -> void:
	if _top == INF:
		var picture := _prop.texture.get_image()
		if picture.is_compressed():
			picture.decompress()
		var used := picture.get_used_rect()
		_bottom = (used.end.y - picture.get_height() / 2.0) * _unit
		_top = (used.position.y - picture.get_height() / 2.0) * _unit
		_is_solid = not move.is_see_through
		for spot: Vector2 in [Vector2(0.38, 0.62), Vector2(0.62, 0.62), Vector2(0.4, 0.72), Vector2(0.6, 0.42)]:
			_is_solid = _is_solid and picture.get_pixelv(used.position + Vector2i(Vector2(used.size) * spot)).a > 0.95


func _draw() -> void:
	if loser == null:
		return
	if _twinkle != Vector2.INF:
		# Where the loser went.
		for i in 4:
			var arm := Vector2.from_angle(i * PI / 2.0 + _clock) * 34.0
			draw_line(_twinkle - arm * 0.2, _twinkle + arm, Color.WHITE, 7.0, true)
		draw_circle(_twinkle, 9.0, Style.SUN)
	if _thread:
		draw_polyline(_thread, Style.INK, 9.0, true)
		draw_polyline(_thread, Color("f2f0fa"), 4.0, true)
	if _spring:
		draw_polyline(_spring, Style.INK, 15.0, true)
		draw_polyline(_spring, Color("c4cee2"), 7.0, true)
	if _shelf.size.y > 24.0:
		var legs := [_shelf.position.x + 26.0, _shelf.end.x - 42.0]
		for x: float in legs:
			draw_style_box(Style.box(Color("a8623e"), 3, 5), Rect2(x, _shelf.position.y + 8.0, 18.0, _shelf.size.y - 4.0))
		draw_style_box(Style.box(Color("c98d55"), 6, 5), Rect2(_shelf.position - Vector2(0, 2), Vector2(_shelf.size.x, 24.0)))
	if _hole != Vector2.INF:
		# One heap, with stones in it.
		var heap := PackedVector2Array()
		for i in 25:
			var turn := PI + PI * i / 24.0
			heap.append(_hole + Vector2(cos(turn) * 92.0, sin(turn) * (52.0 + 5.0 * sin(i * 1.7))) * _hole_size + Vector2(0, 14))
		if _hole_size.y > 0.05:
			draw_colored_polygon(heap, Color("8a5a34"))
			heap.append(heap[0])
			draw_polyline(heap, Style.INK, 9.0, true)
			for i in 7:
				draw_circle(_hole + Vector2((i - 3) * 22.0, -8.0 - 14.0 * (i % 2)) * _hole_size, 6.0, Color("b8834c"))
	if _ooze != Vector2.INF and _oozed > 0.0:
		# Down over the head, slower and slower.
		for is_rim: bool in [true, false]:
			for i in 5:
				var at := _ooze + Vector2(_ooze_side * i * 16.0 * _oozed, 4.0 * sin(i * 1.9) + 2.0 * i)
				var wide := (17.0 - 1.5 * i) * minf(1.0, _oozed * 1.6)
				var drip := at + Vector2(0, (26.0 + 30.0 * absf(sin(i * 2.3))) * _oozed)
				var color := Style.INK if is_rim else Color("fffaf0")
				var more := 5.0 if is_rim else 0.0
				draw_circle(at, wide + more, color)
				if i % 2 == 0:
					draw_line(at, drip, color, 13.0 + more * 2.0)
					draw_circle(drip, 6.5 + more, color)
	if _bubble != Vector2.INF:
		for dot: Array in [[Vector2(-way * 62.0, 92.0), 9.0], [Vector2(-way * 46.0, 68.0), 14.0], [Vector2.ZERO, 58.0]]:
			draw_circle(_bubble + dot[0], dot[1] + 5.0, Style.INK)
			draw_circle(_bubble + dot[0], dot[1], Style.PAPER)
		draw_texture_rect(suffering.pet.portrait, Rect2(_bubble - Vector2(46, 46), Vector2(92, 92)), false)
	_draw_dazed()
	if _eyes != Vector2.INF:
		for side: float in [-1.0, 1.0]:
			var at := _eyes + Vector2(side * 24.0, 62.0)
			draw_circle(at, 15.0, Color.WHITE)
			draw_circle(at + Vector2(-way * 4.0, 2.0), 6.0, Style.INK)


## Stars go round, half of them behind the head.
func _draw_dazed() -> void:
	if _dazed == Vector2.INF:
		return
	for i in 4:
		var turn := _clock * 4.2 + i * TAU / 4.0
		var at := _dazed + Vector2(cos(turn) * 62.0, sin(turn) * 17.0)
		var size := 13.0 + 4.0 * sin(turn)
		var star := PackedVector2Array()
		for j in 10:
			star.append(at + Vector2.from_angle(j * TAU / 10.0 + _clock * 2.0) * size * (1.0 if j % 2 == 0 else 0.48))
		draw_colored_polygon(star, Style.SUN)
		star.append(star[0])
		draw_polyline(star, Style.INK, 3.5, true)
