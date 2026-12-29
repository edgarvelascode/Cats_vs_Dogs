class_name FinisherShow
extends Node2D
## Plays the winner's comic last move. Whoever uses this places both pets as
## usual, then this moves them about and adds the props.
## Each act is a function in one of the SHOWS. It is called every frame with the
## spot where the rival stands. `_time` counts the seconds from the start, and
## `_since` those from the main hit on. Both stand still for a moment when
## something hits hard.
## Props that an act doesn't `_put` somewhere are hidden for that frame.

## Strength 1 is the main hit. Anything less is a bump along the way. After
## `is_main`, the rival cries out.
signal boom(at: Vector2, strength: float, is_main: bool)

const SHOWS: Array[String] = [
	"res://fight/yard_show.gd", "res://fight/wild_show.gd", "res://fight/visitor_show.gd", "res://fight/undead_show.gd",
]
const LENGTH := Fight.FINISHER_FRAMES / 60.0
## When the winner lets go, and when the main hit usually lands.
const STRIKE := 0.55
const HIT := 1.0
## How long everything stands still on a hard hit.
const STOP := 0.085
const FONT: Font = preload("res://art/lilita_one.woff2")
const PAINT: Shader = preload("res://fight/paint.gdshader")
enum Look { NONE, GOLD, SUNBURN, GREEN, PAPER, TOMATO, PINE, BARE, GINGER }
## Halfway up a pet, on screen and in the pet's own drawing units.
const MIDDLE := 95.0
const MIDDLE_OF_RIG := 145.0
## Props from this width on are drawn at twice the size.
const LARGE := 400
## As high as something can fall from.
const SKY := 760.0
const NEAREST := 250.0
const FARTHEST := 350.0
const NOWHERE := 100000.0
const SWEAT := Color("8fd4f5")
const SOIL := Color("8a5a34")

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

var _delta := 0.0
## Goes on evenly, for anything that shivers.
var _clock := 0.0
## See the top. `_real` never stands still, and `_lag` is the difference.
var _time := 0.0
var _since := 0.0
var _real := 0.0
var _lag := 0.0
var _stop := 0.0
## From 0 to 1 between the strike and the hit.
var _fall := 0.0
## When the winner begins to dance.
var _cheers_at := 2.35
## Main hits happen once.
var _seen := {}
## File name, and a number where there are several -> sprite, or a pet.
var _things := {}
## The stand-ins of those that `_double` made.
var _doubles := {}
var _tall := 1.0
## Where the winner stood.
var _home := Vector2.ZERO
var _ground := Vector2.ZERO
## What to draw this frame, in order: over everything, and on the ground behind
## both pets.
var _drawings: Array[Callable] = []
var _floor_drawings: Array[Callable] = []
var _floor: Node2D
## Where stars go round somebody's head.
var _dazed := Vector2.INF
var _twinkle := Vector2.INF
var _star_at := Vector2.INF
var _star_age := 1.0
## What `_paint` puts on the rival, and what parts without a material get when
## `_bury_below` hides them.
var _coat: ShaderMaterial
var _bare := ShaderMaterial.new()
var _is_buried := false
var _last_x := {}
var _head_size := 1.0
## From the ground to the middle of the rival's head, standing.
var _head_high := 130.0

## Picture -> the part of it that isn't empty, in pixels from its middle.
static var _areas := {}


## The kind of show that knows this move.
static func for_move(which: FinisherData) -> FinisherShow:
	for file in SHOWS:
		var script: GDScript = load(file)
		var show: FinisherShow = script.new()
		if show.has_method(which.act):
			return show
		show.free()
	return null


func start(which: FinisherData, winning: PetRig, losing: PetRig, champion: PetData, victim: PetData, facing: int) -> void:
	move = which
	winner = winning
	loser = losing
	pet = champion
	way = facing
	_tall = absf(winning.scale.y)
	acting = Fighter.new(pet)
	suffering = Fighter.new(victim)
	acting.facing = way
	suffering.facing = -way
	suffering.act_out(Fighter.State.DIZZY)
	winner.dances = true
	_head_size = winning.head_size
	_bare.shader = PAINT
	_floor = Node2D.new()
	_floor.draw.connect(func() -> void:
		for drawing in _floor_drawings:
			drawing.call())
	_put_behind(_floor)
	for rig: PetRig in [winner, loser]:
		rig.on_stage = true
		tree_exiting.connect(func() -> void:
			if is_instance_valid(rig):
				rig.on_stage = false
				_show_tail(rig, true))


## What a boom looks like.
static func burst(on: Effects, champion: PetData, at: Vector2, strength: float, is_main: bool) -> void:
	if strength >= 0.3:
		on.add("dust", at, Color("f0d9a0"), minf(1.8, 1.5 * strength + 0.4), 0.4 + 0.2 * float(is_main))
	if is_main and strength >= 0.9:
		on.add_element(champion.element, at + Vector2(0, -90), 1.0, 4)


func stand_in(rig: PetRig) -> Fighter:
	return acting if rig == winner else suffering


## Call every frame after the pets are in place. `share` goes from 0 to 1.
func play(share: float, delta: float) -> void:
	_pass_time(share, delta)
	if _once("measured"):
		_head_high = loser.position.y - loser.head_place().y
	_take_places()
	_tall = absf(winner.scale.y)
	_reset()
	_pose_both()
	call(move.act, _ground)
	if _time < HIT:
		_dread()
	_draw_shadows()
	_star_age += delta
	if _star_age < 0.16 and _star_at != Vector2.INF:
		_draw_star()
	for rig: PetRig in [winner, loser]:
		# Whoever gets moved about walks.
		if rig in _last_x and absf(rig.position.x - _last_x[rig]) < 40.0:
			rig.walk(absf(rig.position.x - _last_x[rig]))
		_last_x[rig] = rig.position.x
		if rig.grip != Vector2.INF:
			rig.grip = rig.transform.affine_inverse() * rig.grip
	queue_redraw()
	_floor.queue_redraw()


## They stay on the ground, whatever happens to the pets. Nobody who is under the
## ground or inside something has one.
func _draw_shadows() -> void:
	var rigs: Array[PetRig] = [winner, loser]
	for id: String in _doubles:
		if _things[id].visible:
			rigs.append(_things[id])
	for rig in rigs:
		var size := absf(rig.scale.y) / _tall
		if rig.modulate.a < 0.5 or size > 1.3 or (rig == loser and _is_buried):
			continue
		var middle := rig.position - Vector2(0, MIDDLE_OF_RIG * absf(rig.scale.y)).rotated(rig.rotation)
		var up := maxf(0.0, _ground.y - middle.y - MIDDLE)
		var wide := 92.0 * absf(rig.scale.x) * maxf(0.0, 1.0 - up / 420.0)
		if wide > 1.0:
			var shade := Color(0, 0, 0, 0.24)
			_floor_drawings.append(func() -> void:
				_floor.draw_set_transform(Vector2(middle.x, maxf(_ground.y, rig.position.y if up <= 0.0 else _ground.y)), 0.0, Vector2(1.0, 0.1))
				_floor.draw_circle(Vector2.ZERO, wide, shade)
				_floor.draw_set_transform(Vector2.ZERO))


## A hard hit stops the show for a moment, and then it catches up.
func _pass_time(share: float, delta: float) -> void:
	_delta = delta
	_clock += delta
	var before := _real
	_real = maxf(_real, share * LENGTH) if share < 1.0 else maxf(_real, LENGTH) + delta
	if _stop > 0.0:
		_stop -= delta
		_lag += _real - before
	else:
		_lag = maxf(0.0, _lag - (_real - before) * 0.3)
	_time = maxf(_time, _real - _lag)
	_since = maxf(0.0, _time - HIT)
	_fall = clampf((_time - STRIKE) / (HIT - STRIKE), 0.0, 1.0)


## Neither too close nor too far apart. The rival moves only where the winner has
## no space.
func _take_places() -> void:
	var share := smoothstep(0.0, 1.0, minf(1.0, _real / 0.35))
	var apart := (loser.position.x - winner.position.x) * way
	var goal := clampf(apart, NEAREST, FARTHEST)
	var home := loser.position.x - way * goal
	var left := FightScreen.to_screen(Fighter.BODY / 2.0, 0.0).x
	var right := FightScreen.to_screen(Fighter.YARD + Fighter.BODY / 2.0, 0.0).x
	var inside := home if loser.get_parent() is not FightScreen else clampf(home, left, right)
	_home = Vector2(lerpf(winner.position.x, inside, share), winner.position.y)
	_ground = loser.position + Vector2((inside - home) * share, 0)
	winner.position = _home


## What the camera looks at.
func middle() -> float:
	return (_home.x + _ground.x) / 2.0


func _reset() -> void:
	for thing: Node2D in _things.values():
		thing.visible = false
	_drawings.clear()
	_floor_drawings.clear()
	_dazed = Vector2.INF
	_twinkle = Vector2.INF
	acting.facing = way
	suffering.facing = -way
	for rig: PetRig in [winner, loser]:
		rig.modulate = Color.WHITE
		rig.rotation = 0.0
		rig.skew = 0.0
		rig.scale = Vector2(signf(rig.scale.x), 1.0) * _tall
		rig.z_index = 0
		rig.is_frozen = false
		rig.grip = Vector2.INF
		rig.splits = 0.0
	_show_tail(loser, true)
	z_index = 0
	winner.head_size = _head_size
	loser.position = _ground
	if _is_buried:
		_bury_below(NOWHERE)
		_is_buried = false


## What both do unless the act says something else: the winner shouts, watches
## what comes of it, and only then dances. The rival looks up, and gets it.
func _pose_both() -> void:
	winner.face = PetRig.Face.OWN
	if _time < HIT + 0.25:
		_strike(MoveData.Motion.ROAR, HIT - 0.3)
	elif _time < _cheers_at:
		acting.act_out(Fighter.State.READY)
	else:
		acting.act_out(Fighter.State.WON)
	if _time < 0.4:
		suffering.act_out(Fighter.State.DIZZY)
		loser.face = PetRig.Face.CALM
	elif _time < HIT:
		suffering.act_out(Fighter.State.READY)
		loser.face = PetRig.Face.SCARED
	else:
		suffering.act_out(Fighter.State.STUNNED if _since < 0.6 else Fighter.State.DIZZY)
		loser.face = PetRig.Face.HURT


# ---- Time ----

## How much of a stretch of time after the main hit has passed, from 0 to 1.
func _part(from: float, length: float) -> float:
	return clampf((_since - from) / length, 0.0, 1.0)


## The same, counted from the start.
func _at(from: float, length: float) -> float:
	return clampf((_time - from) / length, 0.0, 1.0)


func _is_between(from: float, to: float) -> bool:
	return _time >= from and _time < to


## True once, the first time it is asked.
func _once(id: String) -> bool:
	if id in _seen:
		return false
	_seen[id] = true
	return true


## True once, at this time.
func _when(at: float, id: String) -> bool:
	return _time >= at and _once(id)


## Now and then, for as long as anybody looks. Never quite regular. Goes from 0
## to 1 and back within `length`.
func _now_and_then(from: float, length := 0.4) -> float:
	var t := _time - from
	if t < 0.0:
		return 0.0
	for start: float in [0.0, 1.5, 2.3, 4.2, 5.1, 6.9, 8.4, 9.1, 11.2]:
		if t >= start and t < start + length:
			return sin((t - start) / length * PI)
	return 0.0


# ---- Hits and sounds ----

func _hear(sound: String, pitch := 1.0, volume := -4.0) -> void:
	Sound.play(load("res://sounds/%s.wav" % sound), pitch, volume)


## A sound at this time, once.
func _cue(at: float, sound: String, pitch := 1.0, volume := -4.0) -> void:
	if _when(at, "%s %.2f" % [sound, at]):
		_hear(sound, pitch, volume)


## Something hits something, once.
func _bump(id: String, at: Vector2, strength := 0.4, sound := "thump") -> void:
	if not _once(id):
		return
	if sound == "thump":
		_hear(sound, 1.5 - 0.6 * strength, -8.0 + 6.0 * strength)
	elif sound:
		_hear(sound)
	if strength >= 0.9:
		_stop = STOP
	boom.emit(at, strength, false)


## The main hit. The rival cries out. A soft one has no star and hardly shakes.
func _land(at: Vector2, sound := "smack", strength := 1.0) -> void:
	if not _once("landed"):
		return
	if sound:
		_hear(sound, 0.7 if sound == "smack" else 1.0, -2.0)
	if strength >= 0.9:
		_stop = STOP
		_star_at = at + Vector2(0, -100.0)
		_star_age = 0.0
	boom.emit(at, strength, true)


func _draw_star() -> void:
	var at := _star_at
	var wide := 105.0 + 260.0 * _star_age
	_floor_drawings.append(func() -> void:
		for ring: Array in [[1.12, Style.INK], [1.0, Style.SUN], [0.62, Color.WHITE]]:
			var points := PackedVector2Array()
			for i in 20:
				points.append(at + Vector2.from_angle(i * TAU / 20.0 + 0.2) * wide * ring[0] * (1.0 if i % 2 == 0 else 0.6))
			_floor.draw_colored_polygon(points, ring[1]))


# ---- The two pets ----

## The winner strikes at this moment.
func _strike(motion: MoveData.Motion, at: float, windup := 0.35, hold := 0.35) -> void:
	_swing(acting, motion, at, windup, hold)


func _swing(who: Fighter, motion: MoveData.Motion, at: float, windup := 0.35, hold := 0.35) -> void:
	if who.move == who.pet.heavy:
		who.move = null # A finisher uses the plain swing.
	if _time < at - windup:
		who.act_out(Fighter.State.READY)
	elif _time < at:
		who.act_out(Fighter.State.WINDUP, motion)
		who.move.windup = 100
		who.frames = int(100.0 * (at - _time) / windup)
	elif _time < at + hold:
		who.act_out(Fighter.State.RECOVER, motion)
		who.move.recovery = 100
		who.frames = int(100.0 - 40.0 * (_time - at) / hold)


## The winner runs or strolls to a spot. Call these in the order they happen.
func _go(to: Vector2, from: float, length: float) -> void:
	var t := _at(from, length)
	if t <= 0.0:
		return
	var before := winner.position
	winner.position = before.lerp(to, smoothstep(0.0, 1.0, t))
	if t < 1.0:
		var goes := signf(to.x - before.x)
		acting.act_out(Fighter.State.READY, MoveData.Motion.BITE, 0.0, goes * 0.6)
		if goes:
			acting.facing = int(goes)


## The winner leaps to a spot.
func _leap(to: Vector2, from: float, length: float, height := 150.0) -> void:
	var t := _at(from, length)
	if t <= 0.0:
		return
	winner.position = _arc(winner.position, to, t, height)
	if t < 1.0:
		acting.act_out(Fighter.State.HOP, MoveData.Motion.BITE, 2.0 - 4.0 * t)


## Another one of a pet, standing on `at`. `state` is the pose it is in.
func _double(id: String, who: Fighter, at: Vector2, size: float, state := Fighter.State.READY, turn := 0.0) -> PetRig:
	if id not in _things:
		var made: PetRig = who.pet.rig.instantiate()
		add_child(made)
		made.show_behind_parent = true
		made.on_stage = true
		_things[id] = made
		_doubles[id] = Fighter.new(who.pet)
	var rig: PetRig = _things[id]
	var actor: Fighter = _doubles[id]
	actor.facing = -way
	if actor.state != state:
		actor.act_out(state)
	rig.visible = true
	rig.position = at
	rig.rotation = turn
	rig.scale = Vector2(-way, 1.0) * _tall * size
	rig.show_fighter(actor, 0.0, 0.0, _delta)
	return rig


## Puts something from the wardrobe on, for good. The names are those of the
## pictures.
func _lend(who: Fighter, file: String) -> void:
	if _once("%d wears %s" % [who.get_instance_id(), file]):
		Wardrobe.lend(winner if who == acting else loser, who.pet.name, file)


func _winner_does(state: Fighter.State, face := PetRig.Face.OWN) -> void:
	acting.act_out(state)
	winner.face = face


func _rival_does(state: Fighter.State, face := PetRig.Face.OWN) -> void:
	suffering.act_out(state)
	loser.face = face


## Next to the rival, on the winner's side.
func _beside(far := 118.0) -> Vector2:
	return _ground - Vector2(way * far, 0)


## The winner runs round and round the rival, half the time behind it.
func _circle(from: float, length: float, rounds: float) -> void:
	var t := _at(from, length)
	if t <= 0.0 or t >= 1.0:
		return
	var turn := t * TAU * rounds
	winner.position = _ground + Vector2(-way * cos(turn) * 128.0, sin(turn) * 12.0)
	acting.act_out(Fighter.State.READY, MoveData.Motion.BITE, 0.0, way * sin(turn) * 0.6)
	acting.facing = way if sin(turn) > 0.0 else -way
	winner.z_index = 1 if sin(turn) > 0.0 else 0
	loser.z_index = 0 if sin(turn) > 0.0 else 1


func _arc(from: Vector2, to: Vector2, t: float, height: float) -> Vector2:
	return from.lerp(to, t) - Vector2(0, sin(t * PI) * height)


## Puts the loser's middle at `at`, turned and at a share of its size.
func _hold_loser(at: Vector2, turn := 0.0, size := 1.0) -> void:
	loser.scale *= size
	loser.rotation = turn
	loser.position = at + Vector2(0, MIDDLE_OF_RIG * absf(loser.scale.y)).rotated(turn)


## Flattens or stretches the loser where it stands.
func _squash(wide: float, high: float) -> void:
	loser.scale *= Vector2(wide, high)


## Some tails are longer than the thing their pet sits in.
func _show_tail(rig: PetRig, is_out: bool) -> void:
	var tail := rig.get_node_or_null("Parts/Tail") as Node2D
	if tail:
		tail.visible = is_out


## Sits in something with this rim. `out` is how much of it looks over the rim,
## from nothing to all of the head.
func _sit_in(x: float, rim: float, out: float, size := 0.86) -> void:
	loser.scale *= size
	loser.position = Vector2(x, rim + _head_high * size - lerpf(-72.0, 56.0, out))
	_bury_below(_ground.y - 4.0)


## It sees it coming: shivers and sweats.
func _dread() -> void:
	var fear := clampf((_time - 0.35) / (HIT - 0.35), 0.0, 1.0)
	loser.position.x += sin(_clock * 52.0) * 4.0 * fear
	if randf() < _delta * 12.0 * fear:
		_add_effect("drop", _ground + Vector2(randf_range(-70.0, 70.0), randf_range(-215.0, -160.0)), SWEAT, 0.8, 0.45)


## Falls out of the sky, lands on its face and stays there. `t` counts seconds.
func _crash(at: Vector2, t: float) -> void:
	const FALL := 0.22
	var down := clampf(t / FALL, 0.0, 1.0)
	loser.modulate.a = 1.0 if t > 0.0 else 0.0
	_rival_does(Fighter.State.STUNNED, PetRig.Face.SCARED if down < 1.0 else PetRig.Face.HURT)
	if down < 1.0:
		_hold_loser(at + Vector2(0, -MIDDLE - SKY * (1.0 - down * down)), way * (1.0 - down) * 9.0)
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
	_hold_loser(at + Vector2(0, -76.0), way * PI / 2.0)
	loser.scale *= Vector2(0.86, 1.0)
	_dazed = at + Vector2(way * 30.0, -160.0)


## Hangs in the air for a moment, looks, and drops flat on the ground.
func _plunge(ground: Vector2, t: float, high: float) -> void:
	const LOOK := 0.24
	var down := clampf((t - LOOK) / 0.2, 0.0, 1.0)
	_rival_does(Fighter.State.STUNNED if t > LOOK else Fighter.State.READY, PetRig.Face.SCARED)
	loser.rotation = 0.0
	loser.position = ground - Vector2(0, high * (1.0 - down * down))
	if t > LOOK and _once("falling"):
		_hear("slide_down", 1.3, -8.0)
	if down < 1.0:
		return
	_bump("plunged", ground, 0.9)
	var after := t - LOOK - 0.2
	_squash(1.5, 0.42 + 0.3 * exp(-after * 5.0) * sin(after * 24.0))
	_rival_does(Fighter.State.DIZZY, PetRig.Face.HURT)
	_dazed = ground + Vector2(0, -105.0)


## Off into the sky, ending in a twinkle.
func _fly_off(gone: float) -> void:
	if gone <= 0.0:
		return
	_rival_does(Fighter.State.STUNNED, PetRig.Face.SCARED)
	loser.position = _ground + Vector2(way * 300.0 * gone, -400.0 * ease(gone, 0.6))
	loser.rotation = way * gone * 14.0
	loser.scale *= 1.0 - 0.94 * gone
	if gone >= 1.0:
		loser.modulate.a = 0.0
		_twinkle = loser.position


## Paints the rival from its feet up to `high` pixels, as long as the act calls
## this.
func _paint(look: Look, high := 1000.0) -> void:
	_wear_coat()
	_coat.set_shader_parameter("look", look)
	_coat.set_shader_parameter("line", loser.position.y - high)
	_coat.set_shader_parameter("grass", NOWHERE)


## Hides whatever part of the rival is lower than the ground.
func _bury_below(y: float) -> void:
	_is_buried = true
	if _coat:
		_coat.set_shader_parameter("grass", y)
	else:
		_hide_below(loser.get_node("Parts"), y)


## Each part keeps the material it has, and there the look that the player chose.
func _hide_below(node: Node, y: float) -> void:
	for child in node.get_children():
		if child is CanvasItem:
			var part := child as CanvasItem
			if part.material == null:
				part.material = _bare
			(part.material as ShaderMaterial).set_shader_parameter("grass", y)
		_hide_below(child, y)


func _wear_coat() -> void:
	if _coat:
		return
	_coat = ShaderMaterial.new()
	_coat.shader = PAINT
	var parts := loser.get_node("Parts") as Node2D
	parts.material = _coat
	_share_material(parts)


func _share_material(node: Node) -> void:
	for child in node.get_children():
		if child is CanvasItem:
			(child as CanvasItem).use_parent_material = true
		_share_material(child)


## Black with soot, with nothing but two eyes that blink.
func _soot() -> void:
	loser.modulate = Color(0.13, 0.11, 0.13)
	_rival_does(Fighter.State.READY, PetRig.Face.SHUT)
	if randf() < _delta * 8.0:
		_add_effect("puff", loser.head_place() + Vector2(randf_range(-40.0, 40.0), -50.0), Color(0.45, 0.42, 0.46), randf_range(0.9, 1.6), 0.8)
	if fmod(_since, 1.1) < 0.95:
		_draw_eyes(_eyes(), 15.0)


## Where the rival's eyes are right now.
func _eyes() -> Array[Vector2]:
	var head := loser.get_node("Parts/Head") as Sprite2D
	var result: Array[Vector2] = []
	for spot in Wardrobe.eyes_of(suffering.pet.name):
		result.append(loser.transform * (loser.get_node("Parts") as Node2D).transform * head.transform * (head.get_rect().position + spot))
	return result


func _draw_eyes(places: Array[Vector2], size: float, look := Vector2.INF) -> void:
	for at in places:
		var to := (Vector2(-way * 0.28, 0.12) if look == Vector2.INF else look) * size
		_dot(at, size, Color.WHITE)
		_drawings.append(func() -> void: draw_circle(at + to, size * 0.42, Style.INK))


# ---- Props ----

## Shows a prop. Its middle goes to `at`. `behind` puts it behind both pets.
func _put(id: String, at: Vector2, size := 1.0, turn := 0.0, behind := false, number := 0) -> Sprite2D:
	var key := "%s %d" % [id, number]
	if key not in _things:
		var made := Sprite2D.new()
		made.texture = load(_file(id))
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
	thing.scale = Vector2.ONE * size * _unit(thing.texture)
	thing.modulate = Color.WHITE
	return thing


## The same, standing on `at`.
func _stand(id: String, at: Vector2, size := 1.0, behind := false, number := 0) -> Sprite2D:
	return _put(id, at - Vector2(0, _bottom(id) * size), size, 0.0, behind, number)


## In the winner's paw. `offset` is from the paw to the middle of the prop.
func _in_paw(id: String, offset := Vector2.ZERO, size := 1.0, turn := 0.0, number := 0) -> Sprite2D:
	return _put(id, winner.paw_place() + offset, size, turn, false, number)


## Something of a pet's own is "pet/picture".
func _file(id: String) -> String:
	return "res://pets/%s.png" % id if "/" in id else "res://art/finishers/%s.png" % id


func _unit(picture: Texture2D) -> float:
	return 0.5 if picture.get_width() > LARGE else 1.0


## From the middle of a prop down to where it ends, and up to where it begins.
## The second is less than 0. Both are at its usual size.
func _bottom(id: String) -> float:
	return _area(id).end.y


func _top(id: String) -> float:
	return _area(id).position.y


## How tall it is, and so where the rim of something is that stands on the ground.
func _height(id: String) -> float:
	return _area(id).size.y


func _area(id: String) -> Rect2:
	if id not in _areas:
		var texture: Texture2D = load(_file(id))
		var picture := texture.get_image()
		if picture.is_compressed():
			picture.decompress()
		var used := Rect2(picture.get_used_rect())
		used.position -= Vector2(picture.get_size()) / 2.0
		_areas[id] = Rect2(used.position * _unit(texture), used.size * _unit(texture))
	return _areas[id]


## Behind both pets, and gone when the show is.
func _put_behind(thing: Node2D) -> void:
	var yard := loser.get_parent()
	yard.add_child(thing)
	yard.move_child(thing, mini(winner.get_index(), loser.get_index()))
	tree_exiting.connect(thing.queue_free)


## How far something is still up, falling so that it lands at this time.
func _drop(lands: float, length := 0.4, from := SKY) -> float:
	var t := _at(lands - length, length)
	return from * (1.0 - t * t)


## A hop that gets smaller, after something has landed.
func _settle(landed: float, height := 26.0) -> float:
	var t := _time - landed
	return absf(sin(t * 8.6)) * height * exp(-t * 5.0) if t > 0.0 else 0.0


## Swings back and forth less and less, after a knock.
func _wobble(from: float, size := 0.12, speed := 22.0, tired := 5.0) -> float:
	var t := _time - from
	return size * sin(t * speed) * exp(-t * tired) if t > 0.0 else 0.0


# ---- Where the camera looks ----

## Keeps something where the camera can see it.
func _in_view(x: float, margin := 110.0) -> float:
	var view := get_viewport().get_canvas_transform().affine_inverse()
	var left := (view * Vector2.ZERO).x
	var right := (view * Vector2(get_viewport_rect().size.x, 0)).x
	return clampf(x, left + margin, right - margin)


## The side that has space for something this long. Rather away from the winner.
func _roomy_side(ground: Vector2, long: float) -> float:
	return way if is_equal_approx(_in_view(ground.x + way * long, 0.0), ground.x + way * long) else -way


## How far away from the winner there is room, up to `far`.
func _room(far: float, margin := 110.0) -> float:
	return maxf(0.0, (_in_view(_ground.x + way * far, margin) - _ground.x) * way)


# ---- Drawing ----

func _add_effect(kind: String, at: Vector2, color: Color, size := 1.0, life := 0.3) -> void:
	if effects:
		effects.add(kind, at, color, size, life)


func _throw_effect(kind: String, at: Vector2, color: Color, speed: Vector2, size := 1.0, life := 0.5) -> void:
	if effects:
		effects.add(kind, at, color, size, life)
		effects._effects[-1].speed = speed


func _splash(at: Vector2, color: Color, count := 8, spread := 60.0) -> void:
	for i in count:
		_throw_effect("drop", at + Vector2(randf_range(-spread, spread), randf_range(-spread, 0.0)), color,
			Vector2(randf_range(-160.0, 160.0), randf_range(-320.0, -80.0)), randf_range(0.7, 1.3))


func _puffs(at: Vector2, color: Color, count := 10, spread := 80.0) -> void:
	for i in count:
		_add_effect("puff", at + Vector2(randf_range(-spread, spread), randf_range(-spread, spread)), color, randf_range(1.6, 3.0), 0.6)


func _sweat() -> void:
	if randf() < _delta * 9.0:
		_add_effect("drop", loser.head_place() + Vector2(randf_range(-60.0, 60.0), -50.0), SWEAT, 0.9, 0.45)


func _say(words: String, at: Vector2, color: Color, life := 0.6) -> void:
	if effects:
		effects.add("words", at, color, 1.0, life, words)


## An eighth note, held at its head.
func _note(at: Vector2, size: float, color: Color) -> void:
	var top := at + Vector2(13.0, -58.0) * size
	_line(PackedVector2Array([at + Vector2(13.0, 0) * size, top, top + Vector2(20.0, 20.0) * size]), color, 8.0 * size)
	_dot(at, 17.0 * size, color)


func _line(points: PackedVector2Array, color: Color, width: float) -> void:
	_drawings.append(func() -> void:
		draw_polyline(points, Style.INK, width + 7.0, true)
		draw_polyline(points, color, width, true))


func _string(from: Vector2, to: Vector2, color := Color("f2f0fa"), width := 3.0, slack := 0.0) -> void:
	var points := PackedVector2Array()
	for i in 13:
		points.append(from.lerp(to, i / 12.0) + Vector2(0, sin(i / 12.0 * PI) * slack))
	_line(points, color, width)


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


## Something to push things off.
func _shelf(at: Vector2, wide: float, high: float) -> void:
	if high < 24.0:
		return
	_floor_drawings.append(func() -> void:
		for x: float in [at.x - wide / 2.0 + 26.0, at.x + wide / 2.0 - 42.0]:
			_floor.draw_style_box(Style.box(Color("a8623e"), 3, 5), Rect2(x, at.y - high + 8.0, 18.0, high - 4.0))
		_floor.draw_style_box(Style.box(Color("c98d55"), 6, 5), Rect2(at.x - wide / 2.0, at.y - high - 2.0, wide, 24.0)))


func _spring(from: Vector2, to: Vector2) -> void:
	var coils := PackedVector2Array()
	for i in 41:
		var t := i / 40.0
		coils.append(from.lerp(to, t) + Vector2(sin(t * TAU * 4.5) * 28.0, 8.0))
	_line(coils, Color("c4cee2"), 7.0)


## A heap of earth with stones in it, in front of everything.
func _heap(at: Vector2, size := Vector2.ONE) -> void:
	if size.y < 0.05:
		return
	_drawings.append(func() -> void:
		var heap := PackedVector2Array()
		for i in 25:
			var turn := PI + PI * i / 24.0
			heap.append(at + Vector2(cos(turn) * 92.0, sin(turn) * (52.0 + 5.0 * sin(i * 1.7))) * size + Vector2(0, 14))
		draw_colored_polygon(heap, SOIL)
		heap.append(heap[0])
		draw_polyline(heap, Style.INK, 9.0, true)
		for i in 7:
			draw_circle(at + Vector2((i - 3) * 22.0, -8.0 - 14.0 * (i % 2)) * size, 6.0, Color("b8834c")))


## Rings of sound that go out from somewhere.
func _loud(at: Vector2, size := 1.5, color := Style.SUN) -> void:
	_add_effect("ring", at, color, size, 0.5)


## A sheet of paper with words on it.
func _sign(words: String, at: Vector2, size := 26, turn := 0.0, color := Style.INK, paper := Color("fff6e3")) -> void:
	var lines := tr(words).split("\n")
	_drawings.append(func() -> void:
		var wide := 0.0
		for line in lines:
			wide = maxf(wide, FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
		var tall := size * 1.1 * lines.size()
		draw_set_transform(at, turn, Vector2.ONE)
		draw_style_box(Style.box(paper, 6, 4), Rect2(-wide / 2.0 - 13.0, -tall / 2.0 - 7.0, wide + 26.0, tall + 14.0))
		for i in lines.size():
			var line_wide := FONT.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			draw_string(FONT, Vector2(-line_wide / 2.0, -tall / 2.0 + size * (0.86 + 1.1 * i)), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
		draw_set_transform(Vector2.ZERO))


## Words as if stamped on something.
func _stamp_words(words: String, at: Vector2, color: Color, turn: float, is_crossed := false, size := 46) -> void:
	var said := tr(words)
	_drawings.append(func() -> void:
		var wide := FONT.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		draw_set_transform(at, turn, Vector2.ONE)
		draw_string_outline(FONT, Vector2(-wide / 2.0, 0), said, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 16, Style.INK)
		draw_string(FONT, Vector2(-wide / 2.0, 0), said, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
		if is_crossed:
			draw_line(Vector2(-wide / 2.0 - 12.0, -2.0), Vector2(wide / 2.0 + 12.0, -30.0), Style.INK, 13.0, true)
			draw_line(Vector2(-wide / 2.0 - 9.0, -3.0), Vector2(wide / 2.0 + 9.0, -29.0), Color("ff5a4a"), 6.0, true)
		draw_set_transform(Vector2.ZERO))


## A cloud with a picture of who that used to be.
func _remembers(at: Vector2) -> void:
	_drawings.append(func() -> void:
		for dot: Array in [[Vector2(-way * 62.0, 92.0), 9.0], [Vector2(-way * 46.0, 68.0), 14.0], [Vector2.ZERO, 58.0]]:
			draw_circle(at + dot[0], dot[1] + 5.0, Style.INK)
			draw_circle(at + dot[0], dot[1], Style.PAPER)
		draw_texture_rect(suffering.pet.portrait, Rect2(at - Vector2(46, 46), Vector2(92, 92)), false))


func _draw() -> void:
	for drawing in _drawings:
		drawing.call()
	_draw_dazed()
	if _twinkle != Vector2.INF:
		# Where the loser went.
		for i in 4:
			var arm := Vector2.from_angle(i * PI / 2.0 + _clock) * 34.0
			draw_line(_twinkle - arm * 0.2, _twinkle + arm, Color.WHITE, 7.0, true)
		draw_circle(_twinkle, 9.0, Style.SUN)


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
