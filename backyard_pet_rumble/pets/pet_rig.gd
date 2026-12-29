class_name PetRig
extends Node2D
## Moves a pet's drawings to match its Fighter. This part picks a pose for each
## moment of the fight. UprightRig and SnakeRig know the attacks and put the
## drawings in place.
## Everything here is for a pet facing right, in drawing units with (0, 0) on
## the ground under the pet.

## Pixels in one step of the yard.
const STEP := 9.0
## How far a beaten pet tips onto its back.
const FALLEN := -1.46
enum { FOOT_FAR, HAND_FAR, FOOT_NEAR, HAND_NEAR }
enum Face { OWN, CALM, SHUT, SCARED, ROAR, HURT }

@export var head_calm: Texture2D
## The same with its eyes closed.
@export var head_blink: Texture2D
@export var head_attack: Texture2D
@export var head_hurt: Texture2D
## With its eyes wide open.
@export var head_scared: Texture2D
@export var manner := Manner.Kind.PLAIN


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
	## 1 turns the pet's back to the rival, for tail attacks.
	var flip := 0.0
	## Sticks the belly out.
	var belly := 0.0
	## How far each foot is from its resting place, and each hand from its
	## place in the boxing stance.
	var limbs: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]

	## Back to standing in the boxing stance.
	func clear() -> void:
		approach(Pose.new(), 1.0)

	func approach(goal: Pose, share: float) -> void:
		shift = shift.lerp(goal.shift, share)
		lean = lerpf(lean, goal.lean, share)
		squash = lerpf(squash, goal.squash, share)
		belly = lerpf(belly, goal.belly, share)
		head = head.lerp(goal.head, share)
		head_turn = lerpf(head_turn, goal.head_turn, share)
		tail = lerpf(tail, goal.tail, share)
		roll = lerpf(roll, goal.roll, share)
		gait = lerpf(gait, goal.gait, share)
		open = lerpf(open, goal.open, share)
		flip = lerpf(flip, goal.flip, share)
		for i in 4:
			limbs[i] = limbs[i].lerp(goal.limbs[i], share)


@onready var _parts: Node2D = $Parts

## Celebrates in its own way. Whoever strikes a winning pose without having won
## gets the plain one.
var dances := false
## Holds the pose it is in, whatever happens.
var is_frozen := false
## In a finisher the show draws its shadow, and its paws stay behind the props.
var on_stage := false
## For fights with big heads.
var head_size := 1.0

var _pose := Pose.new()
var _phase := 0.0
## Starts anywhere, so that no two pets breathe together.
var _clock := randf() * 20.0
var _flash := 0.0
var _height := 0.0
var _last_x := INF
var _tail_swing := 0.0
## Landing bounce.
var _bounce := 0.0
var _bounce_speed := 0.0
## 1 just after a heavy landing, and 0 soon after.
var _landing := 0.0
var _held: Sprite2D
## Turns the pet like a wheel.
var _spin := 0.0
## How far off the ground a dance takes it.
var _lift := 0.0
## Turns the pet over in the air, on top of its pose.
var tumble := 0.0
## How hard the last hit was: 0 for a nip, 1 for the hardest.
var hurt := 0.5
## A face to keep on, whatever it is doing. OWN goes with the pose.
var face := Face.OWN
## Where the near hand goes. INF leaves it to the pose.
var grip := Vector2.INF
## 1 slides the feet as far apart as they go.
var splits := 0.0
var _snaps := false
var _last_state := Fighter.State.READY
var _until_blink := randf_range(0.5, 4.0)
var _until_fidget := randf_range(2.0, 7.0)


func _ready() -> void:
	_held = Sprite2D.new()
	_held.visible = false
	_parts.add_child(_held)


## Puts a thin light edge around the whole pet, for fights. The drawings are
## put together first, so that the edge only goes round the outside.
func add_rim() -> void:
	var item := _parts.get_canvas_item()
	RenderingServer.canvas_item_set_canvas_group_mode(item, RenderingServer.CANVAS_GROUP_MODE_TRANSPARENT, 10.0, true, 10.0)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://fight/rim.gdshader")
	_parts.material = paint


## Takes the edge off again. Finishers paint and cut up the drawings their own
## way.
func remove_rim() -> void:
	RenderingServer.canvas_item_set_canvas_group_mode(_parts.get_canvas_item(), RenderingServer.CANVAS_GROUP_MODE_DISABLED)
	_parts.material = null
	_parts.queue_redraw() # Or the group leaves a white box behind.


## A spot somewhere around the body, in the same space as this rig's position.
func spot_around_body() -> Vector2:
	var side := Vector2.from_angle(randf() * TAU) * Vector2(104.0, 106.0)
	return transform * _parts.transform * (Vector2(0, -118) + side + _pose.shift)


## Where the near hand, the middle of the head and the front of the face are, in
## the same space as this rig's position.
func paw_place() -> Vector2:
	return transform * _parts.transform * _hold_at()


func head_place() -> Vector2:
	var head := _parts.get_node("Head") as Sprite2D
	return transform * _parts.transform * head.transform * head.get_rect().get_center()


func mouth_place() -> Vector2:
	var head := _parts.get_node("Head") as Sprite2D
	var area := head.get_rect()
	return transform * _parts.transform * head.transform * (area.position + area.size * Vector2(0.84, 0.74))


## Moves the legs for so many pixels of walking.
func walk(pixels: float) -> void:
	_phase += pixels / absf(scale.y) / (_stride() * 2.0)


func _grip_in_parts() -> Vector2:
	return _parts.transform.affine_inverse() * grip


func _face_to_show(usual: Texture2D) -> Texture2D:
	match face:
		Face.CALM:
			return _calm_face()
		Face.SHUT:
			return head_blink if head_blink else head_calm
		Face.SCARED:
			return head_scared if head_scared else head_hurt
		Face.ROAR:
			return head_attack
		Face.HURT:
			return head_hurt
	return usual


## Takes up the next pose at once. The game freezes on every hit, and this way it
## freezes on the blow and not on the way there.
func snap() -> void:
	_snaps = true


func flash() -> void:
	_flash = 1.0


## Squeezes the body for a moment, as when landing.
func bounce(strength: float) -> void:
	_bounce_speed -= strength


## Comes down from a hop. Heavy pets go deep into their knees.
func land() -> void:
	var bulk := Manner.bulk(manner)
	_bounce = -0.27 * bulk
	_bounce_speed = 0.0
	_landing = bulk


## `x` and `y` are in steps and may lie between two frames of the fight.
func show_fighter(fighter: Fighter, x: float, y: float, delta: float) -> void:
	_until_blink -= delta
	if _until_blink < -0.11:
		_until_blink = randf_range(0.12, 0.2) if randf() < 0.2 else randf_range(1.6, 5.0)
	if is_frozen:
		if face != Face.OWN:
			_show_face(head_calm)
		return
	_clock += delta
	if hurt > 0.5:
		hurt = maxf(0.5, hurt - delta * 0.9) # Gets a grip again.
	var moved := 0.0 if _last_x == INF else (x - _last_x) * fighter.facing * STEP / absf(scale.y)
	_last_x = x
	if signf(scale.x) != fighter.facing:
		scale.x = absf(scale.x) * fighter.facing
		_tail_swing += 0.6
	_height = y

	_until_fidget = _until_fidget - delta if fighter.state == Fighter.State.READY and absf(fighter.speed) < 0.05 else maxf(_until_fidget, 1.0)
	if _until_fidget < -Manner.HABIT:
		_until_fidget = randf_range(4.0, 9.0)
	if fighter.state != _last_state:
		_change_state(fighter.state)
	var goal := Pose.new()
	# How quickly the pose is taken up. Strikes snap, the rest eases.
	var snap := _choose_pose(fighter, goal)
	_pose.approach(goal, 1.0 if _snaps else 1.0 - exp(-snap * delta))
	_snaps = false

	if y < 1.0:
		_phase += moved / (_stride() * 2.0)
	_bounce_speed += (-_bounce * 420.0 - _bounce_speed * 22.0) * delta
	_landing = maxf(0.0, _landing - delta * 5.0)
	_bounce = clampf(_bounce + _bounce_speed * delta, -0.3, 0.2)
	_tail_swing = lerpf(_tail_swing, clampf(-moved * 0.03, -0.5, 0.5), 1.0 - exp(-7.0 * delta))
	_place(fighter)

	# By the clock on the wall, so that the face is back while the hit still freezes.
	_flash = maxf(0.0, _flash - get_process_delta_time() * 7.0)
	var tint := Color.WHITE
	if fighter.is_ghostly():
		tint.a = 0.5
	elif fighter.is_undead():
		tint = Color(0.8, 1.15, 0.7)
	_parts.modulate = tint.lerp(Color(1.6, 1.55, 1.5), _flash)
	queue_redraw()


func _change_state(state: Fighter.State) -> void:
	_last_state = state
	match state:
		Fighter.State.HOP:
			# Down and up again before the feet are far off the ground.
			_bounce = -0.2
			_bounce_speed = 6.0
		Fighter.State.WON:
			_clock = 0.0 # Dances start at the beginning.


## The calm face, which blinks.
func _calm_face() -> Texture2D:
	return head_blink if head_blink and _until_blink < 0.0 else head_calm


## Fills in the pose this moment calls for and returns how fast to reach it.
func _choose_pose(fighter: Fighter, pose: Pose) -> float:
	pose.tail = sin(_clock * 3.5) * 0.1
	_spin = 0.0
	_lift = 0.0
	match fighter.state:
		Fighter.State.READY:
			var pace := clampf(absf(fighter.speed) / 0.6, 0.0, 1.0)
			pose.gait = pace
			Manner.stand(manner, _clock, 1.0 - pace, pose)
			pose.lean += 0.1 * pace * signf(fighter.speed * fighter.facing)
			pose.head.y += 14.0 * _landing
			pose.limbs[FOOT_NEAR].x -= 16.0 * _landing
			pose.limbs[FOOT_FAR].x += 16.0 * _landing
			if _until_fidget < 0.0:
				_fidget(-_until_fidget / Manner.HABIT, pose)
			_show_face(_calm_face())
			return 20.0
		Fighter.State.DASH:
			pose.gait = 1.4
			pose.tail = -0.35
			Manner.dash(manner, signf(fighter.speed * fighter.facing), _phase, _clock, pose)
			_show_face(_calm_face())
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
			_show_face(_calm_face())
			return 34.0
		Fighter.State.WINDUP:
			_show_face(head_attack)
			var ready := 1.0 - float(fighter.frames) / maxf(1.0, fighter.move.windup)
			_windup_pose(fighter.move.motion, ready, pose)
			Signature.windup(fighter, fighter.move, ready, _clock, pose)
			# A long one keeps winding up until the very end.
			var more := ready * clampf((fighter.move.windup - 8.0) / 10.0, 0.0, 1.0)
			pose.shift += Vector2(-16, 5) * more
			pose.lean -= 0.1 * more
			pose.squash -= 0.07 * more
			return 28.0
		Fighter.State.LUNGE:
			_show_face(head_attack)
			_lunge_pose(fighter, pose)
			Signature.lunge(fighter, _clock, pose)
			return 40.0
		Fighter.State.RECOVER:
			var left := clampf(float(fighter.frames) / maxf(1.0, fighter.move.recovery), 0.0, 1.0)
			_show_face(head_attack if left > 0.45 else head_calm)
			# Hold the end of the strike, then settle back.
			_strike_pose(fighter.move.motion, smoothstep(0.0, 0.6, left), pose)
			Signature.strike(fighter, fighter.move, smoothstep(0.0, 0.6, left), _clock, pose)
			return 60.0 if left > 0.7 else 16.0
		Fighter.State.STUNNED:
			_show_face(head_hurt)
			_hurt_pose(pose)
			return 48.0
		Fighter.State.DIZZY:
			# Sways round in circles, arms hanging.
			_show_face(head_hurt)
			var sway := sin(_clock * 3.4)
			pose.lean = 0.16 * sway
			pose.shift = Vector2(12.0 * sway, 4)
			pose.head = Vector2(8.0 * sway, 5.0 + 4.0 * cos(_clock * 6.8))
			pose.head_turn = 0.2 * sway
			pose.limbs[HAND_NEAR] = Vector2(-10.0 + 8.0 * sway, 34)
			pose.limbs[HAND_FAR] = Vector2(-6.0 + 8.0 * sway, 38)
			return 14.0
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
			if dances and fighter.pet.dance != PetData.Dance.HOP:
				return _dance_pose(fighter.pet.dance, pose)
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


## A nip only jerks the head back. A hard hit sends arms and legs flying.
func _hurt_pose(pose: Pose) -> void:
	pose.shift = Vector2(-20, 0)
	pose.lean = -0.38
	pose.head = Vector2(-12, 4)
	pose.head_turn = -0.12
	pose.limbs[HAND_NEAR] = Vector2(48, 4)
	pose.limbs[HAND_FAR] = Vector2(36, -14)
	pose.limbs[FOOT_FAR] = Vector2(14, -14)
	pose.limbs[FOOT_NEAR] = Vector2(-16, 0)
	pose.tail = 0.4
	var other := Pose.new()
	if hurt < 0.5:
		other.shift = Vector2(-7, 0)
		other.lean = -0.06
		other.head = Vector2(-16, 1)
		other.head_turn = -0.34
		other.limbs[HAND_NEAR] = Vector2(8, 8)
		other.limbs[HAND_FAR] = Vector2(4, 6)
		other.tail = 0.15
	else:
		other.shift = Vector2(-30, -8)
		other.lean = -0.72
		other.squash = 1.06
		other.head = Vector2(-20, 10)
		other.head_turn = 0.3
		other.limbs[HAND_NEAR] = Vector2(74, -62)
		other.limbs[HAND_FAR] = Vector2(66, -84)
		other.limbs[FOOT_FAR] = Vector2(46, -40)
		other.limbs[FOOT_NEAR] = Vector2(6, -6)
		other.tail = 0.8
	pose.approach(other, absf(hurt - 0.5) * 2.0)


## The steps of every victory dance but the hop.
func _dance_pose(dance: PetData.Dance, pose: Pose) -> float:
	match dance:
		PetData.Dance.SNEEZE:
			# Ah... ah... CHOO, which nearly knocks her over.
			var t := fmod(_clock, 1.5) / 1.5
			var ah := smoothstep(0.0, 0.62, t) * (1.0 - smoothstep(0.62, 0.66, t))
			var choo := smoothstep(0.62, 0.66, t) * (1.0 - smoothstep(0.72, 0.98, t))
			_show_face(head_hurt if t < 0.62 else head_attack)
			pose.lean = -0.36 * ah + 0.62 * choo
			pose.head_turn = -0.34 * ah + 0.4 * choo
			pose.squash = 1.0 + 0.1 * ah - 0.14 * choo
			pose.shift = Vector2(-8.0 * ah - 34.0 * choo, -20.0 * choo)
			pose.limbs[HAND_NEAR] = Vector2(-30, -40) * ah + Vector2(-90, -30) * choo
			pose.limbs[HAND_FAR] = Vector2(-20, -46) * ah + Vector2(-80, -50) * choo
			return 40.0
		PetData.Dance.SNOW_ANGEL:
			# On his back, arms and legs in and out.
			var flap := sin(_clock * 6.0)
			_show_face(head_calm)
			pose.roll = FALLEN
			pose.head = Vector2(18, 10)
			pose.limbs[HAND_NEAR] = Vector2(-60, -50.0 - 62.0 * flap)
			pose.limbs[HAND_FAR] = Vector2(50, -50.0 - 62.0 * flap)
			pose.limbs[FOOT_NEAR] = Vector2(-20.0 - 22.0 * flap, -8)
			pose.limbs[FOOT_FAR] = Vector2(20.0 + 22.0 * flap, -8)
			pose.tail = 0.9
			return 14.0
		PetData.Dance.TWIRL:
			# A pirouette on one foot, and a stamp.
			var t := fmod(_clock, 1.3) / 1.3
			var turning := float(t < 0.7)
			pose.flip = 0.5 - 0.5 * cos(t / 0.7 * TAU * 2.0) if t < 0.7 else 0.0
			pose.shift = Vector2(0, -22.0 * sin(minf(1.0, t / 0.7) * PI))
			pose.squash = 1.07 if t < 0.7 else 0.88
			pose.limbs[HAND_NEAR] = Vector2(-46, -150) * turning + Vector2(-90, -30) * (1.0 - turning)
			pose.limbs[HAND_FAR] = Vector2(26, -150) * turning + Vector2(66, -30) * (1.0 - turning)
			pose.limbs[FOOT_FAR] = Vector2(-24, -44) * turning
			return 36.0
		PetData.Dance.BELLY_LAUGH:
			# Ho. Ho. Ho.
			var ho := absf(sin(_clock * 8.0))
			pose.lean = -0.24
			pose.head_turn = -0.22 + 0.1 * ho
			pose.head = Vector2(-4, -7.0 * ho)
			pose.squash = 0.96 - 0.09 * ho
			pose.limbs[HAND_NEAR] = Vector2(18, 30.0 - 9.0 * ho)
			pose.limbs[HAND_FAR] = Vector2(4, 34.0 - 9.0 * ho)
			return 44.0
		PetData.Dance.SOMERSAULT:
			var t := fmod(_clock, 0.95) / 0.95
			var up := sin(minf(1.0, t / 0.75) * PI)
			_spin = minf(1.0, t / 0.75) * TAU
			pose.squash = 1.0 - 0.18 * float(t > 0.78)
			pose.limbs[HAND_NEAR] = Vector2(-84, -84) * up
			pose.limbs[HAND_FAR] = Vector2(70, -84) * up
			pose.limbs[FOOT_NEAR] = Vector2(-14, -26) * up
			pose.limbs[FOOT_FAR] = Vector2(14, -26) * up
			_lift = 120.0 * up
			return 40.0
		PetData.Dance.HEAD_TOSS:
			# Up it goes. He catches it, mostly.
			var t := fmod(_clock, 1.0)
			var up := 4.0 * t * (1.0 - t)
			pose.head = Vector2(10.0 * sin(t * TAU), -150.0 * up)
			pose.head_turn = t * TAU
			pose.squash = 0.93 + 0.07 * up
			pose.limbs[HAND_NEAR] = Vector2(-20, -70.0 - 24.0 * up)
			pose.limbs[HAND_FAR] = Vector2(24, -76.0 - 24.0 * up)
			return 400.0
		PetData.Dance.LOOP:
			# Round and round through the air, bored.
			_show_face(head_calm)
			var turn := _clock * 3.2
			_spin = fmod(turn, TAU)
			_lift = 90.0 - 70.0 * cos(turn)
			pose.limbs[HAND_NEAR] = Vector2(-40, 20)
			pose.limbs[HAND_FAR] = Vector2(-30, 24)
			pose.tail = 0.4 * sin(turn)
			return 24.0
		PetData.Dance.BELLY_UP:
			# As he was found.
			var t := fmod(_clock, 2.4)
			_show_face(head_hurt if t < 1.7 else head_attack)
			_spin = PI * (smoothstep(0.0, 0.3, t) + smoothstep(1.7, 1.95, t))
			_lift = 128.0 * absf(sin(_spin * 0.5)) + 14.0 * sin(_clock * 3.0)
			pose.limbs[HAND_NEAR] = Vector2(-50, 20)
			pose.limbs[HAND_FAR] = Vector2(40, 20)
			return 30.0
		PetData.Dance.BOW:
			# To the left of the castle, and to the right.
			var t := fmod(_clock, 1.9) / 1.9
			var down := smoothstep(0.1, 0.3, t) * (1.0 - smoothstep(0.55, 0.72, t))
			var up := smoothstep(0.72, 0.8, t) * (1.0 - smoothstep(0.93, 1.0, t))
			_show_face(head_calm if down > 0.4 else head_attack)
			pose.lean = 0.62 * down - 0.12 * up
			pose.head = Vector2(18, 20) * down
			pose.head_turn = 0.36 * down - 0.14 * up
			pose.limbs[HAND_NEAR] = Vector2(-96, -20) * down + Vector2(-110, -110) * up
			pose.limbs[HAND_FAR] = Vector2(-20, 30) * down + Vector2(70, -110) * up
			pose.limbs[FOOT_NEAR] = Vector2(-26, 0) * down
			return 30.0
		PetData.Dance.WINDMILL:
			# One arm goes all the way round. It isn't hers anyway.
			var arm := Vector2.from_angle(_clock * 15.0) * 96.0
			pose.limbs[HAND_NEAR] = Vector2(-50, -50) + arm
			pose.limbs[HAND_FAR] = Vector2(50, -96.0 + 10.0 * sin(_clock * 9.0))
			pose.lean = 0.1 * sin(_clock * 7.5)
			pose.head_turn = 0.3 * sin(_clock * 3.75)
			pose.shift = Vector2(0, -12.0 * absf(sin(_clock * 7.5)))
			return 60.0
	return 22.0


## What this pet does when nothing happens. `t` goes from 0 to 1.
func _fidget(t: float, pose: Pose) -> void:
	Manner.fidget(manner, t, pose)


## Ground covered between two footfalls.
func _stride() -> float:
	return Manner.STEPS[manner][0]


func _show_face(_face: Texture2D) -> void:
	pass


func _hop_pose(_fighter: Fighter, _goal: Pose) -> float:
	return 24.0


## Gathering for the blow. `ready` goes from 0 to 1.
func _windup_pose(_motion: MoveData.Motion, _ready_share: float, _goal: Pose) -> void:
	pass


## The blow itself. `hold` is 1 as it lands and falls to 0 while recovering.
func _strike_pose(_motion: MoveData.Motion, _hold: float, _goal: Pose) -> void:
	pass


func _lunge_pose(_fighter: Fighter, _goal: Pose) -> void:
	pass


## Moves every drawing to match `_pose`.
func _place(_fighter: Fighter) -> void:
	pass


## Where a held projectile goes.
func _hold_at() -> Vector2:
	return Vector2.ZERO


## Shows the projectile until it is let go.
func _show_held(fighter: Fighter) -> void:
	var move: MoveData = null
	if fighter.state == Fighter.State.WINDUP:
		move = fighter.move
	elif fighter.state == Fighter.State.HOP and fighter.air_frames > 0:
		move = fighter.air_move
	_held.visible = move != null and move.kind == MoveData.Kind.TOSS
	if _held.visible:
		_held.texture = move.picture(fighter.throws)
		_held.hframes = 2 if move.has_wings else 1
		_held.scale = Vector2.ONE * 0.5 * move.size
		_held.position = _hold_at() + Vector2(-4, -20.0 * move.size)
		_held.rotation = -0.5


## The shadow stays on the ground and shrinks as the pet rises.
func _draw() -> void:
	if on_stage:
		return
	var ground := _height * STEP / absf(scale.y)
	draw_set_transform(Vector2(0.0, ground), 0.0, Vector2(1.0, 0.1))
	draw_circle(Vector2.ZERO, 92.0 * (1.0 - _height * 0.02), Color(0, 0, 0, 0.24))
