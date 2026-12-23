class_name PetRig
extends Node2D
## Moves a pet's drawings to match its Fighter. Pets stand on two legs.
##
## Feet are placed first: on the ground while standing, or through a run that
## covers exactly the distance moved. The body, head and tail follow, and the
## hands hold a boxing stance or go out towards the rival in an attack. Arms and
## legs then bend to join everything up.
## Everything here is for a pet facing right, in drawing units with (0, 0) on
## the ground under the pet.

## Pixels in one step of the yard.
const STEP := 9.0
## Ground covered while a foot is planted.
const STRIDE := 58.0
## How far a beaten pet tips onto its back.
const FALLEN := -1.24
enum { FOOT_FAR, HAND_FAR, FOOT_NEAR, HAND_NEAR }

@export var head_calm: Texture2D
@export var head_attack: Texture2D
@export var head_hurt: Texture2D


## The numbers that make up one pose. Poses are blended, never jumped between.
class Pose:
	var shift := Vector2.ZERO
	## Lean of the body. Above 0 leans towards the rival.
	var lean := 0.0
	var squash := 1.0
	var head := Vector2.ZERO
	var head_turn := 0.0
	var tail := 0.0
	## Turns the whole pet, for falling over.
	var roll := 0.0
	var gait := 0.0
	var open := 0.0
	## How far each foot is from its resting place, and each hand from its
	## place in the boxing stance.
	var limbs: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]

	func approach(goal: Pose, share: float) -> void:
		shift = shift.lerp(goal.shift, share)
		lean = lerpf(lean, goal.lean, share)
		squash = lerpf(squash, goal.squash, share)
		head = head.lerp(goal.head, share)
		head_turn = lerpf(head_turn, goal.head_turn, share)
		tail = lerpf(tail, goal.tail, share)
		roll = lerpf(roll, goal.roll, share)
		gait = lerpf(gait, goal.gait, share)
		open = lerpf(open, goal.open, share)
		for i in 4:
			limbs[i] = limbs[i].lerp(goal.limbs[i], share)


@onready var _parts: Node2D = $Parts
@onready var _body: Sprite2D = $Parts/Body
@onready var _head: Sprite2D = $Parts/Head
@onready var _tail: Sprite2D = $Parts/Tail
@onready var _limbs: Array[PetLimb] = [
	$Parts/LegFar, $Parts/ArmFar, $Parts/LegNear, $Parts/ArmNear,
]
@onready var _body_home := _body.position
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


## A spot somewhere around the body, in the same space as this rig's position.
func spot_around_body() -> Vector2:
	var side := Vector2.from_angle(randf() * TAU) * Vector2(104.0, 106.0)
	return transform * _parts.transform * (Vector2(0, -118) + side + _pose.shift)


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
	var snap := _choose_pose(fighter, goal)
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
func _choose_pose(fighter: Fighter, pose: Pose) -> float:
	var breath := sin(_clock * 5.0)
	pose.tail = sin(_clock * 3.5) * 0.1
	match fighter.state:
		Fighter.State.READY:
			var pace := clampf(absf(fighter.speed) / 0.6, 0.0, 1.0)
			var still := 1.0 - pace
			pose.gait = pace
			# Rocks from foot to foot with the fists up.
			pose.squash = 1.0 + breath * 0.022 * still
			pose.head = Vector2(0, breath * 2.4) * still
			pose.head_turn = sin(_clock * 2.5) * 0.025 * still
			pose.limbs[HAND_NEAR] = Vector2(sin(_clock * 2.5) * 2.0, breath * 3.0) * still
			pose.limbs[HAND_FAR] = Vector2(-sin(_clock * 2.5) * 2.0, -breath * 2.0) * still
			pose.lean = 0.1 * pace * signf(fighter.speed * fighter.facing)
			_show_face(head_calm)
			return 20.0
		Fighter.State.DASH:
			var forward := fighter.speed * fighter.facing > 0.0
			pose.gait = 1.4
			pose.lean = 0.34 if forward else -0.26
			pose.shift = Vector2(6 if forward else -4, 5)
			pose.head_turn = -0.14 if forward else 0.1
			# Arms trail behind the rush.
			pose.limbs[HAND_NEAR] = Vector2(-66, 4) if forward else Vector2(22, -6)
			pose.limbs[HAND_FAR] = Vector2(-74, 14) if forward else Vector2(18, 0)
			pose.tail = -0.35
			_show_face(head_calm)
			return 34.0
		Fighter.State.HOP:
			return _hop_pose(fighter, pose)
		Fighter.State.GUARD:
			pose.squash = 0.9
			pose.shift = Vector2(-6, 6)
			pose.lean = -0.06
			pose.head = Vector2(-6, 8)
			pose.head_turn = 0.08
			pose.limbs[HAND_NEAR] = Vector2(44, -34)
			pose.limbs[HAND_FAR] = Vector2(28, -58)
			pose.limbs[FOOT_NEAR] = Vector2(-10, 0)
			_show_face(head_calm)
			return 34.0
		Fighter.State.WINDUP:
			_show_face(head_attack)
			var ready := 1.0 - float(fighter.frames) / maxf(1.0, fighter.move.windup)
			_windup_pose(fighter.move.motion, ready, pose)
			return 28.0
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
			pose.shift = Vector2(-20, 0)
			pose.lean = -0.38
			pose.head = Vector2(-12, 4)
			pose.head_turn = -0.12
			pose.limbs[HAND_NEAR] = Vector2(48, 4)
			pose.limbs[HAND_FAR] = Vector2(36, -14)
			pose.limbs[FOOT_FAR] = Vector2(14, -14)
			pose.limbs[FOOT_NEAR] = Vector2(-16, 0)
			pose.tail = 0.4
			return 48.0
		Fighter.State.KNOCKED_OUT:
			# Flat on its back with its feet in the air.
			_show_face(head_hurt)
			pose.roll = FALLEN
			pose.head = Vector2(18, 10)
			pose.head_turn = 0.12
			var twitch := sin(_clock * 9.0) * 3.0
			pose.limbs[FOOT_NEAR] = Vector2(30, -14 + twitch)
			pose.limbs[FOOT_FAR] = Vector2(22, -6 - twitch)
			pose.limbs[HAND_NEAR] = Vector2(-14, -56)
			pose.limbs[HAND_FAR] = Vector2(30, -30)
			pose.tail = 0.9 # Keeps it above the ground.
			return 9.0
		Fighter.State.WON:
			_show_face(head_attack)
			var leap := absf(sin(_clock * 6.0))
			pose.shift = Vector2(0, -40.0 * leap)
			pose.squash = 0.94 + 0.1 * leap
			pose.head_turn = -0.1
			var wave := sin(_clock * 12.0) * 6.0
			pose.limbs[HAND_NEAR] = Vector2(-104, -128 + wave)
			pose.limbs[HAND_FAR] = Vector2(66, -118 - wave)
			pose.limbs[FOOT_NEAR] = Vector2(-8, -40.0 * leap)
			pose.limbs[FOOT_FAR] = Vector2(8, -40.0 * leap)
			pose.tail = sin(_clock * 16.0) * 0.4
			return 22.0
	return 20.0


func _hop_pose(fighter: Fighter, pose: Pose) -> float:
	# 1 when leaving the ground, -1 when about to land.
	var rise := clampf(fighter.climb() / 2.2, -1.0, 1.0)
	var tuck := 1.0 - absf(rise)
	pose.lean = 0.12 * rise
	pose.squash = 1.0 + 0.08 * absf(rise)
	pose.tail = 0.4 * rise
	# Legs trail on the way up, tuck at the top and reach for the ground.
	pose.limbs[FOOT_NEAR] = Vector2(-20.0 * rise, -4.0 - 26.0 * tuck)
	pose.limbs[FOOT_FAR] = Vector2(-10.0 * rise, -12.0 - 24.0 * tuck)
	pose.limbs[HAND_NEAR] = Vector2(-54, -26.0 + 26.0 * rise)
	pose.limbs[HAND_FAR] = Vector2(24, -22.0 + 22.0 * rise)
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
			pose.lean = -0.2 * pull
			pose.head = Vector2(-14, -4) * pull
			pose.head_turn = -0.16 * pull
			pose.limbs[HAND_NEAR] = Vector2(-30, 8) * pull
			pose.limbs[HAND_FAR] = Vector2(-20, 10) * pull
		MoveData.Motion.HEADBUTT:
			# Rocks right back before swinging the head in.
			pose.shift = Vector2(-20, 8) * pull
			pose.lean = -0.42 * pull
			pose.squash = 1.0 - 0.1 * pull
			pose.head = Vector2(-10, 2) * pull
			pose.head_turn = -0.2 * pull
			pose.limbs[HAND_NEAR] = Vector2(-44, 10) * pull
			pose.limbs[HAND_FAR] = Vector2(16, -8) * pull
			pose.limbs[FOOT_FAR] = Vector2(6, -16) * pull
		MoveData.Motion.SWAT:
			pose.lean = -0.14 * pull
			pose.shift = Vector2(-8, 0) * pull
			pose.limbs[HAND_NEAR] = Vector2(-62, -16) * pull
			pose.open = pull
		MoveData.Motion.SWIPE:
			pose.shift = Vector2(-14, 4) * pull
			pose.lean = -0.36 * pull
			pose.head_turn = 0.1 * pull
			pose.limbs[HAND_NEAR] = Vector2(-86, -92) * pull
			pose.limbs[HAND_FAR] = Vector2(26, -6) * pull
			pose.limbs[FOOT_FAR] = Vector2(8, -18) * pull
			pose.open = pull
		MoveData.Motion.ROAR:
			# A deep breath in.
			pose.shift = Vector2(-10, 0) * pull
			pose.lean = -0.3 * pull
			pose.squash = 1.0 + 0.08 * pull
			pose.head = Vector2(-6, -4) * pull
			pose.head_turn = -0.18 * pull
			pose.limbs[HAND_NEAR] = Vector2(-18, 8) * pull
			pose.limbs[HAND_FAR] = Vector2(-10, 8) * pull
			_show_face(head_calm)
		MoveData.Motion.THROW:
			pose.shift = Vector2(-8, 0) * pull
			pose.lean = -0.26 * pull
			pose.limbs[HAND_NEAR] = Vector2(-104, -72) * pull
			pose.limbs[HAND_FAR] = Vector2(34, -4) * pull
			pose.limbs[FOOT_FAR] = Vector2(8, -14) * pull
		MoveData.Motion.CHARGE, MoveData.Motion.POUNCE:
			# Crouch, with a wiggle just before leaping.
			pose.shift = Vector2(-16 + sin(_clock * 40.0) * 2.0, 12) * pull
			pose.squash = 1.0 - 0.16 * pull
			pose.lean = 0.16 * pull
			pose.limbs[HAND_NEAR] = Vector2(-58, 10) * pull
			pose.limbs[HAND_FAR] = Vector2(-50, 14) * pull
			pose.limbs[FOOT_NEAR] = Vector2(-10, 0) * pull
			pose.tail = sin(_clock * 34.0) * 0.3
			pose.open = pull if motion == MoveData.Motion.POUNCE else 0.0
		MoveData.Motion.FLURRY:
			pose.shift = Vector2(-14, 4) * pull
			pose.lean = -0.24 * pull
			pose.limbs[HAND_NEAR] = Vector2(-66, -30) * pull
			pose.limbs[HAND_FAR] = Vector2(26, -44) * pull
			pose.open = pull


## The blow itself. `hold` is 1 as it lands and falls to 0 while recovering.
func _strike_pose(motion: MoveData.Motion, hold: float, pose: Pose) -> void:
	match motion:
		MoveData.Motion.BITE:
			pose.shift = Vector2(16, 0) * hold
			pose.lean = 0.3 * hold
			pose.head = Vector2(24, 2) * hold
			pose.head_turn = -0.1 * hold
			pose.limbs[HAND_NEAR] = Vector2(-50, 4) * hold
			pose.limbs[HAND_FAR] = Vector2(-50, 16) * hold
			pose.limbs[FOOT_FAR] = Vector2(26, 0) * hold
		MoveData.Motion.HEADBUTT:
			pose.shift = Vector2(28, 4) * hold
			pose.lean = 0.62 * hold
			pose.head = Vector2(20, 10) * hold
			pose.head_turn = 0.12 * hold
			pose.limbs[HAND_NEAR] = Vector2(-92, -10) * hold
			pose.limbs[HAND_FAR] = Vector2(-90, 4) * hold
			pose.limbs[FOOT_FAR] = Vector2(40, 0) * hold
			pose.limbs[FOOT_NEAR] = Vector2(-16, 0) * hold
		MoveData.Motion.SWAT:
			pose.shift = Vector2(14, 0) * hold
			pose.lean = 0.18 * hold
			pose.limbs[HAND_NEAR] = Vector2(132, -8) * hold
			pose.limbs[HAND_FAR] = Vector2(-16, 0) * hold
			pose.limbs[FOOT_FAR] = Vector2(18, 0) * hold
			pose.open = hold
		MoveData.Motion.SWIPE:
			pose.shift = Vector2(26, 6) * hold
			pose.lean = 0.4 * hold
			pose.head_turn = -0.12 * hold
			pose.limbs[HAND_NEAR] = Vector2(126, 2) * hold
			pose.limbs[HAND_FAR] = Vector2(-70, 6) * hold
			pose.limbs[FOOT_FAR] = Vector2(34, 0) * hold
			pose.limbs[FOOT_NEAR] = Vector2(-14, 0) * hold
			pose.open = hold
		MoveData.Motion.ROAR:
			var shiver := sin(_clock * 60.0) * 2.0
			pose.shift = Vector2(12 + shiver, 4) * hold
			pose.lean = 0.24 * hold
			pose.squash = 1.0 - 0.07 * hold
			pose.head = Vector2(14, shiver) * hold
			pose.head_turn = -0.12 * hold
			pose.limbs[HAND_NEAR] = Vector2(-66, 14) * hold
			pose.limbs[HAND_FAR] = Vector2(26, 10) * hold
			pose.limbs[FOOT_FAR] = Vector2(20, 0) * hold
			pose.limbs[FOOT_NEAR] = Vector2(-12, 0) * hold
			pose.tail = 0.4 * hold
			pose.open = hold
		MoveData.Motion.THROW:
			pose.shift = Vector2(12, 0) * hold
			pose.lean = 0.24 * hold
			pose.limbs[HAND_NEAR] = Vector2(76, -14) * hold
			pose.limbs[HAND_FAR] = Vector2(-44, 8) * hold
			pose.limbs[FOOT_FAR] = Vector2(22, 0) * hold
			pose.open = hold
		MoveData.Motion.CHARGE, MoveData.Motion.POUNCE:
			pose.shift = Vector2(10, 6) * hold
			pose.squash = 1.0 - 0.1 * hold
			pose.lean = 0.2 * hold
			pose.limbs[FOOT_FAR] = Vector2(22, 0) * hold
			pose.limbs[HAND_NEAR] = Vector2(20, 14) * hold
		MoveData.Motion.FLURRY:
			pose.shift = Vector2(16, 0) * hold
			pose.lean = 0.2 * hold
			pose.limbs[HAND_NEAR] = Vector2(120, -22) * hold
			pose.limbs[HAND_FAR] = Vector2(40, 0) * hold
			pose.limbs[FOOT_FAR] = Vector2(20, 0) * hold
			pose.open = hold


func _lunge_pose(fighter: Fighter, pose: Pose) -> void:
	match fighter.move.motion:
		MoveData.Motion.POUNCE:
			# Stretched out in the air, claws first.
			var slope := clampf(fighter.flight(), -1.0, 1.0)
			pose.lean = 0.7 - 0.3 * slope
			pose.shift = Vector2(6, -10)
			pose.head_turn = -0.4 + 0.2 * slope
			pose.limbs[HAND_NEAR] = Vector2(74, -34)
			pose.limbs[HAND_FAR] = Vector2(52, -50)
			pose.limbs[FOOT_NEAR] = Vector2(-42, -28)
			pose.limbs[FOOT_FAR] = Vector2(-48, -14)
			pose.open = 1.0
			pose.tail = -0.4
		MoveData.Motion.FLURRY:
			# One fist after the other, too fast to count.
			var beat := sin(_clock * 46.0)
			pose.lean = 0.24
			pose.shift = Vector2(10, 0)
			pose.head_turn = -0.08
			pose.limbs[HAND_NEAR] = Vector2(60 + 66 * beat, -20 + 14 * beat)
			pose.limbs[HAND_FAR] = Vector2(40 - 58 * beat, -14 - 14 * beat)
			pose.open = 1.0
			pose.gait = 1.2
		_:
			# Head down and arms back, like a bull.
			pose.gait = 1.5
			pose.lean = 0.58
			pose.shift = Vector2(8, 6)
			pose.head = Vector2(12, 6)
			pose.head_turn = -0.1
			pose.limbs[HAND_NEAR] = Vector2(-92, -8)
			pose.limbs[HAND_FAR] = Vector2(-90, 4)
			pose.tail = -0.4


func _show_face(face: Texture2D) -> void:
	_head.texture = face


func _place(fighter: Fighter) -> void:
	var pose := _pose
	var pace := minf(1.0, pose.gait)
	var squash := pose.squash + _bounce
	# The body rises between footfalls and rolls from side to side.
	var bob := absf(cos(_phase * TAU)) * -7.0 * pace
	var sway := sin(_phase * TAU) * 0.05 * pace

	# Lean from the hips, and squash towards the ground.
	var hips := Vector2(0, -46)
	var body := (
		Transform2D(0.0, pose.shift + Vector2(0, bob) + hips)
		* Transform2D(pose.lean + sway, Vector2.ZERO)
		* Transform2D(0.0, Vector2(2.0 - squash, squash), 0.0, Vector2.ZERO)
		* Transform2D(0.0, -hips)
	)
	_body.transform = body * Transform2D(0.0, Vector2(0.5, 0.5), 0.0, _body_home)
	_tail.transform = body * Transform2D(pose.tail + _tail_swing, Vector2(0.5, 0.5), 0.0, _tail_home)
	var neck := body * _head_home + pose.head
	# The heavy head stays more upright than the body and lags behind it.
	var stretch := Vector2(1.5 - squash * 0.5, 0.5 + squash * 0.5) * 0.5
	_head.transform = Transform2D(pose.lean * 0.55 + pose.head_turn - sway * 0.6, stretch, 0.0, neck)

	for i in 4:
		var limb := _limbs[i]
		var joint := body * limb.joint
		if i == FOOT_NEAR or i == FOOT_FAR:
			var step := _run_step(_phase + (0.5 if i == FOOT_FAR else 0.0)) * Vector2(pace, minf(1.3, pose.gait))
			# The feet come together under the body while running.
			var foot := limb.rest * Vector2(1.0 - 0.6 * pace, 1.0) + pose.limbs[i] + step
			if fighter.y < 1.0:
				foot.y = minf(foot.y, limb.rest.y)
			var raised := clampf((limb.rest.y - foot.y) / 40.0, 0.0, 1.0)
			# A lifted foot hangs from its leg, toes down behind and up in front.
			var tilt := clampf((joint.x - foot.x) / 40.0, -0.6, 1.0) * raised
			limb.reach_for(joint, foot, tilt)
		else:
			var swing := sin((_phase + (0.5 if i == HAND_FAR else 0.0)) * TAU) * 9.0 * pace
			var hand := body * limb.rest + pose.limbs[i] + Vector2(swing, 0)
			var out := clampf(pose.limbs[i].length() / 50.0, 0.0, 1.0)
			limb.open = pose.open > 0.35 and out > 0.6
			limb.hand_size = 1.0 + 0.28 * pose.open * out
			limb.reach_for(joint, hand, (hand - joint).angle() * out)
	# Both hands cover the face while guarding.
	_limbs[HAND_FAR].z_index = 1 if fighter.state == Fighter.State.GUARD else 0
	_limbs[HAND_NEAR].z_index = _limbs[HAND_FAR].z_index

	# Falling over turns everything around the middle of the body.
	var fallen := clampf(pose.roll / FALLEN, 0.0, 1.0)
	var middle := Vector2(0, -64)
	_parts.transform = (
		Transform2D(0.0, middle + Vector2(26, 14) * fallen) * Transform2D(pose.roll, Vector2.ZERO)
		* Transform2D(0.0, -middle)
	)
	_show_held(fighter)


## Where a foot is during a run. On the ground it slides back exactly as fast
## as the pet moves forward, so it looks planted.
func _run_step(phase: float) -> Vector2:
	var t := fposmod(phase, 1.0)
	if t < 0.5:
		return Vector2(STRIDE * (0.5 - t * 2.0), 0.0)
	var swing := (t - 0.5) * 2.0
	return Vector2(STRIDE * (smoothstep(0.0, 1.0, swing) - 0.5), -20.0 * sin(PI * swing))


## Shows the projectile in the pet's hand until it is let go.
func _show_held(fighter: Fighter) -> void:
	var move: MoveData = null
	if fighter.state == Fighter.State.WINDUP:
		move = fighter.move
	elif fighter.state == Fighter.State.HOP and fighter.air_frames > 0:
		move = fighter.air_move
	_held.visible = move != null and move.kind == MoveData.Kind.TOSS
	if _held.visible:
		_held.texture = move.texture
		_held.scale = Vector2.ONE * 0.3 * move.size
		_held.position = _limbs[HAND_NEAR].hand_place() + Vector2(-4, -20.0 * move.size)
		_held.rotation = -0.5


## The shadow stays on the ground and shrinks as the pet rises.
func _draw() -> void:
	var ground := _height * STEP / absf(scale.y)
	draw_set_transform(Vector2(0.0, ground), 0.0, Vector2(1.0, 0.1))
	draw_circle(Vector2.ZERO, 92.0 * (1.0 - _height * 0.02), Color(0, 0, 0, 0.24))
