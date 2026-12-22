class_name PetRig
extends Node2D
## Moves a pet's drawings to match its Fighter.
##
## Paws are placed first: on the ground while standing, through a trot that
## covers exactly the distance walked, or out towards the rival in an attack.
## The body, head and tail follow, and each leg bends to join the two.
## Everything here is for a pet facing right, in drawing units with (0, 0) on
## the ground under the pet.

## Pixels in one step of the yard.
const STEP := 9.0
## Ground covered while a paw is planted.
const STRIDE := 74.0
enum { BACK_FAR, FRONT_FAR, BACK_NEAR, FRONT_NEAR }
## Which half of the trot each leg moves in: opposite corners move together.
const TROT := [0.5, 0.0, 0.0, 0.5]
## In a gallop, the back legs push together and then the front legs reach.
const GALLOP := [0.0, 0.5, 0.1, 0.6]

@export var head_calm: Texture2D
@export var head_attack: Texture2D
@export var head_hurt: Texture2D
## Where a held projectile sits, measured from the neck.
@export var mouth := Vector2(80, -24)


## The numbers that make up one pose. Poses are blended, never jumped between.
class Pose:
	var shift := Vector2.ZERO
	## Tilt of the body. Below 0 rears up on the back legs.
	var pitch := 0.0
	var squash := 1.0
	var head := Vector2.ZERO
	var head_turn := 0.0
	var tail := 0.0
	## Turns the whole pet, for falling over.
	var roll := 0.0
	var gait := 0.0
	var claws := 0.0
	## How far each paw is from its resting place.
	var paws: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]

	func approach(goal: Pose, share: float) -> void:
		shift = shift.lerp(goal.shift, share)
		pitch = lerpf(pitch, goal.pitch, share)
		squash = lerpf(squash, goal.squash, share)
		head = head.lerp(goal.head, share)
		head_turn = lerpf(head_turn, goal.head_turn, share)
		tail = lerpf(tail, goal.tail, share)
		roll = lerpf(roll, goal.roll, share)
		gait = lerpf(gait, goal.gait, share)
		claws = lerpf(claws, goal.claws, share)
		for i in 4:
			paws[i] = paws[i].lerp(goal.paws[i], share)


@onready var _parts: Node2D = $Parts
@onready var _body: Sprite2D = $Parts/Body
@onready var _chest: Sprite2D = $Parts/Chest
@onready var _head: Sprite2D = $Parts/Head
@onready var _tail: Sprite2D = $Parts/Tail
@onready var _legs: Array[PetLimb] = [
	$Parts/LegBackFar, $Parts/LegFrontFar, $Parts/LegBackNear, $Parts/LegFrontNear,
]
@onready var _body_home := _body.position
@onready var _chest_home := _chest.position
@onready var _head_home := _head.position
@onready var _tail_home := _tail.position

var _pose := Pose.new()
var _phase := 0.0
var _clock := 0.0
var _flash := 0.0
var _height := 0.0
var _last_x := INF
var _tail_swing := 0.0
## Landing bounce.
var _bounce := 0.0
var _bounce_speed := 0.0
var _held: Sprite2D


func _ready() -> void:
	_held = Sprite2D.new()
	_held.visible = false
	_parts.add_child(_held)


## A spot somewhere along the back, in the same space as this rig's position.
func spot_on_back() -> Vector2:
	var along := randf()
	return transform * _parts.transform * Vector2(lerpf(-110.0, 60.0, along), lerpf(-138.0, -170.0, along) + _pose.shift.y)


func flash() -> void:
	_flash = 1.0


## Squeezes the body for a moment, as when landing.
func bounce(strength: float) -> void:
	_bounce_speed -= strength


## `x` and `y` are in steps and may lie between two frames of the fight.
func show_fighter(fighter: Fighter, x: float, y: float, delta: float) -> void:
	_clock += delta
	var moved := 0.0 if _last_x == INF else (x - _last_x) * fighter.facing * STEP / absf(scale.y)
	_last_x = x
	if signf(scale.x) != fighter.facing:
		scale.x = absf(scale.x) * fighter.facing
		_tail_swing += 0.6
	_height = y

	var goal := Pose.new()
	# How quickly the pose is taken up. Strikes snap, the rest eases.
	var snap := _choose_pose(fighter, goal, delta)
	_pose.approach(goal, 1.0 - exp(-snap * delta))

	if y < 1.0:
		_phase += moved / (STRIDE * 2.0)
	_bounce_speed += (-_bounce * 420.0 - _bounce_speed * 22.0) * delta
	_bounce = clampf(_bounce + _bounce_speed * delta, -0.3, 0.2)
	_tail_swing = lerpf(_tail_swing, clampf(-moved * 0.03, -0.5, 0.5), 1.0 - exp(-7.0 * delta))
	_place(fighter)

	_flash = maxf(0.0, _flash - delta * 7.0)
	_parts.modulate = Color.WHITE.lerp(Color(2.0, 1.9, 1.8), _flash)
	queue_redraw()


## Fills in the pose this moment calls for and returns how fast to reach it.
func _choose_pose(fighter: Fighter, pose: Pose, _delta: float) -> float:
	var breath := sin(_clock * 4.2)
	pose.tail = sin(_clock * 3.5) * 0.12
	match fighter.state:
		Fighter.State.READY:
			var pace := clampf(absf(fighter.speed) / 0.6, 0.0, 1.0)
			pose.gait = pace
			pose.squash = 1.0 + breath * 0.014 * (1.0 - pace)
			pose.head = Vector2(0, breath * 2.0) * (1.0 - pace)
			pose.pitch = 0.05 * pace * signf(fighter.speed * fighter.facing)
			pose.head_turn = -pose.pitch * 0.6
			_show_face(head_calm)
			return 20.0
		Fighter.State.DASH:
			pose.gait = 1.4
			var forward := fighter.speed * fighter.facing > 0.0
			pose.pitch = 0.1 if forward else -0.12
			pose.shift = Vector2(0, 8)
			pose.squash = 0.93
			pose.head = Vector2(14, 8) if forward else Vector2(-6, 0)
			pose.tail = -0.5
			_show_face(head_calm)
			return 34.0
		Fighter.State.HOP:
			return _hop_pose(fighter, pose)
		Fighter.State.GUARD:
			pose.squash = 0.86
			pose.shift = Vector2(-12, 14)
			pose.pitch = -0.1
			pose.head = Vector2(-20, 16)
			pose.head_turn = 0.28
			pose.paws[FRONT_NEAR] = Vector2(34, -104)
			pose.paws[FRONT_FAR] = Vector2(14, 0)
			_show_face(head_calm)
			return 30.0
		Fighter.State.WINDUP:
			_show_face(head_attack)
			var ready := 1.0 - float(fighter.frames) / maxf(1.0, fighter.move.windup)
			_windup_pose(fighter.move.motion, ready, pose)
			return 26.0
		Fighter.State.LUNGE:
			_show_face(head_attack)
			_lunge_pose(fighter, pose)
			return 40.0
		Fighter.State.RECOVER:
			var left := clampf(float(fighter.frames) / maxf(1.0, fighter.move.recovery), 0.0, 1.0)
			_show_face(head_attack if left > 0.45 else head_calm)
			# Hold the end of the strike, then settle back.
			_strike_pose(fighter.move.motion, smoothstep(0.0, 0.6, left), pose)
			return 60.0 if left > 0.7 else 16.0
		Fighter.State.STUNNED:
			_show_face(head_hurt)
			pose.shift = Vector2(-22, 0)
			pose.pitch = -0.22
			pose.head = Vector2(-16, 4)
			pose.head_turn = -0.42
			pose.paws[FRONT_NEAR] = Vector2(26, -46)
			pose.paws[FRONT_FAR] = Vector2(18, -18)
			pose.paws[BACK_NEAR] = Vector2(-16, 0)
			pose.tail = 0.5
			return 48.0
		Fighter.State.KNOCKED_OUT:
			_show_face(head_hurt)
			pose.roll = -2.75
			pose.head = Vector2(-6, 26)
			pose.head_turn = 0.35
			var twitch := sin(_clock * 9.0) * 5.0
			for i in 4:
				pose.paws[i] = Vector2(-14 if i % 2 == 0 else 18, -10 + (twitch if i > 1 else 0.0))
			return 8.0
		Fighter.State.WON:
			_show_face(head_attack)
			var leap := absf(sin(_clock * 6.0))
			pose.shift = Vector2(-10, -34.0 * leap)
			pose.pitch = -0.5
			pose.head_turn = 0.25
			var wave := sin(_clock * 12.0) * 16.0
			pose.paws[FRONT_NEAR] = Vector2(26, -130 + wave)
			pose.paws[FRONT_FAR] = Vector2(40, -130 - wave)
			pose.paws[BACK_NEAR] = Vector2(0, -28.0 * leap)
			pose.paws[BACK_FAR] = Vector2(0, -28.0 * leap)
			pose.tail = sin(_clock * 16.0) * 0.5
			return 22.0
	return 20.0


func _hop_pose(fighter: Fighter, pose: Pose) -> float:
	# 1 when leaving the ground, -1 when about to land.
	var rise := clampf(fighter.climb() / 2.2, -1.0, 1.0)
	pose.pitch = -0.24 * rise
	pose.squash = 1.0 + 0.07 * absf(rise)
	pose.head_turn = 0.16 * rise
	pose.tail = 0.5 * rise
	# Push off with the back legs, tuck at the top, then reach for the ground.
	var tuck := 1.0 - absf(rise)
	for i in 4:
		var back := i == BACK_FAR or i == BACK_NEAR
		var reach := (-34.0 if back else 6.0) if rise > 0.0 else (10.0 if back else 34.0)
		var lift := (6.0 if back else -34.0) if rise > 0.0 else (-22.0 if back else 4.0)
		pose.paws[i] = Vector2(reach * absf(rise), lift * absf(rise) - 34.0 * tuck)
	_show_face(head_calm)
	if fighter.air_move:
		_show_face(head_attack)
		if fighter.air_frames > 0:
			_windup_pose(fighter.air_move.motion, 1.0, pose)
		elif fighter.air_frames > -10:
			_strike_pose(fighter.air_move.motion, 1.0, pose)
		return 45.0
	return 24.0


## Gathering for the blow. `ready` goes from 0 to 1.
func _windup_pose(motion: MoveData.Motion, ready: float, pose: Pose) -> void:
	var pull := ease(ready, 0.4)
	match motion:
		MoveData.Motion.BITE:
			pose.shift = Vector2(-12, 4) * pull
			pose.head = Vector2(-18, -4) * pull
			pose.head_turn = -0.3 * pull
		MoveData.Motion.HEADBUTT:
			pose.shift = Vector2(-34, 12) * pull
			pose.squash = 1.0 - 0.12 * pull
			pose.head = Vector2(-14, 22) * pull
			pose.head_turn = 0.55 * pull
			# Paws the ground before charging in.
			pose.paws[FRONT_NEAR] = Vector2(-26.0 * absf(sin(ready * TAU)), -10.0 * absf(sin(ready * TAU)))
		MoveData.Motion.SWAT:
			pose.shift = Vector2(-10, 0) * pull
			pose.pitch = -0.08 * pull
			pose.paws[FRONT_NEAR] = Vector2(-4, -76) * pull
			pose.claws = pull
		MoveData.Motion.SWIPE:
			pose.shift = Vector2(-16, 4) * pull
			pose.pitch = -0.5 * pull
			pose.head_turn = 0.2 * pull
			pose.paws[FRONT_NEAR] = Vector2(-36, -250) * pull
			pose.paws[FRONT_FAR] = Vector2(24, -62) * pull
			pose.claws = pull
		MoveData.Motion.ROAR:
			pose.shift = Vector2(-20, 6) * pull
			pose.pitch = -0.12 * pull
			pose.head = Vector2(-20, -8) * pull
			pose.head_turn = -0.5 * pull
			_show_face(head_calm)
		MoveData.Motion.THROW:
			pose.shift = Vector2(-10, 0) * pull
			pose.pitch = -0.1 * pull
			pose.head = Vector2(-16, -4) * pull
			pose.head_turn = -0.55 * pull
		MoveData.Motion.CHARGE, MoveData.Motion.POUNCE:
			# Crouch, with a wiggle just before leaping.
			pose.shift = Vector2(-30, 24) * pull
			pose.squash = 1.0 - 0.18 * pull
			pose.pitch = 0.08 * pull
			pose.head = Vector2(6, 18) * pull
			pose.tail = sin(_clock * 34.0) * 0.35
		MoveData.Motion.FLURRY:
			pose.shift = Vector2(-22, 0) * pull
			pose.pitch = -0.6 * pull
			pose.head_turn = 0.3 * pull
			pose.paws[FRONT_NEAR] = Vector2(0, -170) * pull
			pose.paws[FRONT_FAR] = Vector2(20, -150) * pull
			pose.claws = pull


## The blow itself. `hold` is 1 as it lands and falls to 0 while recovering.
func _strike_pose(motion: MoveData.Motion, hold: float, pose: Pose) -> void:
	match motion:
		MoveData.Motion.BITE:
			pose.shift = Vector2(30, 2) * hold
			pose.pitch = 0.07 * hold
			pose.head = Vector2(36, 8) * hold
			pose.head_turn = 0.22 * hold
			pose.paws[FRONT_NEAR] = Vector2(30, 0) * hold
			pose.paws[FRONT_FAR] = Vector2(16, 0) * hold
		MoveData.Motion.HEADBUTT:
			pose.shift = Vector2(46, 0) * hold
			pose.pitch = 0.14 * hold
			pose.head = Vector2(34, 16) * hold
			pose.head_turn = 0.6 * hold
			pose.paws[FRONT_NEAR] = Vector2(42, 0) * hold
			pose.paws[FRONT_FAR] = Vector2(30, 0) * hold
			pose.paws[BACK_NEAR] = Vector2(-14, 0) * hold
		MoveData.Motion.SWAT:
			pose.shift = Vector2(20, 0) * hold
			pose.pitch = 0.03 * hold
			pose.paws[FRONT_NEAR] = Vector2(128, -104) * hold
			pose.claws = hold
		MoveData.Motion.SWIPE:
			pose.shift = Vector2(38, 2) * hold
			pose.pitch = 0.1 * hold
			pose.head_turn = 0.1 * hold
			pose.paws[FRONT_NEAR] = Vector2(122, -48) * hold
			pose.paws[FRONT_FAR] = Vector2(26, 0) * hold
			pose.claws = hold
		MoveData.Motion.ROAR:
			var shiver := sin(_clock * 60.0) * 2.5 * hold
			pose.shift = Vector2(18 + shiver, 6) * hold
			pose.head = Vector2(28, 6 + shiver) * hold
			pose.head_turn = 0.12 * hold
			pose.squash = 1.0 - 0.07 * hold
			pose.paws[FRONT_NEAR] = Vector2(22, 0) * hold
			pose.paws[FRONT_FAR] = Vector2(-10, 0) * hold
			pose.tail = 0.6 * hold
		MoveData.Motion.THROW:
			pose.shift = Vector2(18, 0) * hold
			pose.pitch = 0.05 * hold
			pose.head = Vector2(22, 4) * hold
			pose.head_turn = 0.3 * hold
		MoveData.Motion.CHARGE, MoveData.Motion.POUNCE:
			pose.shift = Vector2(16, 8) * hold
			pose.squash = 1.0 - 0.1 * hold
			pose.head = Vector2(10, 8) * hold
			pose.paws[FRONT_NEAR] = Vector2(34, 0) * hold
			pose.paws[FRONT_FAR] = Vector2(24, 0) * hold
		MoveData.Motion.FLURRY:
			pose.shift = Vector2(20, 0) * hold
			pose.pitch = -0.3 * hold
			pose.paws[FRONT_NEAR] = Vector2(128, -120) * hold
			pose.paws[FRONT_FAR] = Vector2(92, -66) * hold
			pose.claws = hold


func _lunge_pose(fighter: Fighter, pose: Pose) -> void:
	match fighter.move.motion:
		MoveData.Motion.POUNCE:
			# Stretched out in the air, claws first.
			var slope := clampf(fighter.flight(), -1.0, 1.0)
			pose.pitch = -0.32 * slope
			pose.shift = Vector2(10, -6)
			pose.head = Vector2(12, 0)
			pose.squash = 0.94
			pose.paws[FRONT_NEAR] = Vector2(106, -80)
			pose.paws[FRONT_FAR] = Vector2(66, -52)
			pose.paws[BACK_NEAR] = Vector2(-58, -20)
			pose.paws[BACK_FAR] = Vector2(-48, -8)
			pose.claws = 1.0
			pose.tail = -0.5
		MoveData.Motion.FLURRY:
			var beat := sin(_clock * 46.0)
			pose.pitch = -0.38
			pose.shift = Vector2(12, 0)
			pose.head_turn = 0.2
			pose.paws[FRONT_NEAR] = Vector2(98 + 40 * beat, -120 + 40 * beat)
			pose.paws[FRONT_FAR] = Vector2(74 - 40 * beat, -120 - 40 * beat)
			pose.claws = 1.0
			pose.gait = 1.0
		_:
			pose.gait = 1.7
			pose.pitch = 0.06 + sin(_phase * TAU) * 0.08
			pose.shift = Vector2(8, 4)
			pose.head = Vector2(20, 16)
			pose.head_turn = 0.3
			pose.tail = -0.4


func _show_face(face: Texture2D) -> void:
	_head.texture = face


func _place(fighter: Fighter) -> void:
	var pose := _pose
	var galloping := fighter.state == Fighter.State.LUNGE or fighter.state == Fighter.State.DASH
	var beat: Array = GALLOP if galloping else TROT
	var squash := pose.squash + _bounce
	# The body bobs twice in every full step of the trot.
	var bob := absf(sin(_phase * TAU)) * -6.0 * minf(1.0, pose.gait)

	# Rear up around the back legs, and dip around the front ones.
	var pivot := _legs[BACK_NEAR].hip if pose.pitch < 0.0 else _legs[FRONT_FAR].hip
	var body := (
		Transform2D(0.0, pose.shift + Vector2(0, bob))
		* Transform2D(0.0, pivot) * Transform2D(pose.pitch, Vector2.ZERO) * Transform2D(0.0, -pivot)
		* Transform2D(0.0, Vector2(0, -50)) * Transform2D(0.0, Vector2(2.0 - squash, squash), 0.0, Vector2.ZERO)
		* Transform2D(0.0, Vector2(0, 50))
	)
	_body.transform = body * Transform2D(0.0, Vector2(0.5, 0.5), 0.0, _body_home)
	_chest.transform = body * Transform2D(0.0, Vector2(0.5, 0.5), 0.0, _chest_home)
	_tail.transform = body * Transform2D(pose.tail + _tail_swing, Vector2(0.5, 0.5), 0.0, _tail_home)
	var neck := body * _head_home + pose.head
	var nod := sin(_phase * TAU * 2.0) * 0.03 * minf(1.0, pose.gait)
	_head.transform = Transform2D(pose.pitch * 0.5 + pose.head_turn + nod, Vector2(0.5, 0.5), 0.0, neck)

	for i in 4:
		var leg := _legs[i]
		var step := _trot(_phase + beat[i]) * Vector2(minf(1.0, pose.gait), minf(1.3, pose.gait))
		var paw := leg.rest + pose.paws[i] + step
		if paw.y > leg.rest.y and fighter.y < 1.0:
			paw.y = leg.rest.y
		# Raised paws point the way they are swung; planted ones lie flat.
		var raised := clampf((leg.rest.y - paw.y) / 60.0, 0.0, 1.0)
		var hip := body * leg.hip
		var tilt := ((paw - hip).angle() - PI / 2.0) * raised if i % 2 == 1 else 0.5 * raised
		leg.claws_out = pose.claws * raised if i % 2 == 1 else 0.0
		# A paw raised to strike passes in front of the face.
		leg.z_index = 1 if i == FRONT_NEAR and leg.claws_out > 0.3 else 0
		leg.reach_for(hip, paw, tilt + (PI / 2.0 * raised if i % 2 == 1 and raised > 0.0 else 0.0))

	# Falling over turns everything around the middle of the body.
	var middle := Vector2(-10, -96)
	var drop := Vector2(-10, -12) * clampf(pose.roll / -2.75, 0.0, 1.0)
	_parts.transform = (
		Transform2D(0.0, middle + drop) * Transform2D(pose.roll, Vector2.ZERO) * Transform2D(0.0, -middle)
	)
	_show_held(fighter)


## Where a paw is during a walk. On the ground it slides back exactly as fast
## as the pet moves forward, so it looks planted.
func _trot(phase: float) -> Vector2:
	var t := fposmod(phase, 1.0)
	if t < 0.5:
		return Vector2(STRIDE * (0.5 - t * 2.0), 0.0)
	var swing := (t - 0.5) * 2.0
	return Vector2(STRIDE * (smoothstep(0.0, 1.0, swing) - 0.5), -26.0 * sin(PI * swing))


## Shows the projectile in the pet's mouth until it is let go.
func _show_held(fighter: Fighter) -> void:
	var move: MoveData = null
	if fighter.state == Fighter.State.WINDUP:
		move = fighter.move
	elif fighter.state == Fighter.State.HOP and fighter.air_frames > 0:
		move = fighter.air_move
	_held.visible = move != null and move.kind == MoveData.Kind.TOSS
	if _held.visible:
		_held.texture = move.texture
		_held.scale = Vector2.ONE * 0.25 * move.size
		_held.position = _head.transform.get_origin() + mouth.rotated(_head.rotation)
		_held.rotation = _head.rotation


## The shadow stays on the ground and shrinks as the pet rises.
func _draw() -> void:
	var ground := _height * STEP / absf(scale.y)
	draw_set_transform(Vector2(-6.0, ground), 0.0, Vector2(1.0, 0.09))
	draw_circle(Vector2.ZERO, 150.0 * (1.0 - _height * 0.02), Color(0, 0, 0, 0.22))
