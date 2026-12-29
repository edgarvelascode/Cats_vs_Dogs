class_name SnakeRig
extends PetRig
## A pet with no arms or legs. The coils stay on the ground, a long neck carries
## the head out to bite, and a bladed tail swings over the top.
## Poses use the place of the near hand for the tip of the tail.

const TAIL := HAND_NEAR

@onready var _coils: Sprite2D = $Parts/Coils
@onready var _neck: PetLimb = $Parts/Neck
@onready var _tail: PetLimb = $Parts/Tail
@onready var _head: Sprite2D = $Parts/Head


func _stride() -> float:
	return 90.0


## Rises up and shakes the tip of its tail.
func _fidget(t: float, pose: Pose) -> void:
	var up := sin(t * PI)
	pose.head += Vector2(-16.0 + 14.0 * sin(t * TAU * 2.0), -22) * up
	pose.head_turn -= 0.14 * up
	pose.limbs[TAIL] += Vector2(7.0 * sin(t * 60.0), -34) * up


func _show_face(usual: Texture2D) -> void:
	_head.texture = _face_to_show(usual)


func paw_place() -> Vector2:
	return transform * _parts.transform * _tail.hand_place()


func _hold_at() -> Vector2:
	return _head.position + Vector2(58, 0)


func _hop_pose(fighter: Fighter, pose: Pose) -> float:
	var rise := clampf(fighter.climb() / 2.2, -1.0, 1.0)
	pose.squash = 1.0 + 0.16 * absf(rise)
	pose.head = Vector2(0, 14.0 * rise)
	pose.limbs[TAIL] = Vector2(10, 46.0 * rise)
	_show_face(head_calm)
	if fighter.air_move:
		_show_face(head_attack)
		if fighter.air_frames > 0:
			_windup_pose(fighter.air_move.motion, 1.0, pose)
		elif fighter.air_frames > -10:
			_strike_pose(fighter.air_move.motion, 1.0, pose)
		return 45.0
	return 24.0


func _windup_pose(motion: MoveData.Motion, ready: float, pose: Pose) -> void:
	var pull := ease(ready, 0.4)
	pose.squash = 1.0 - 0.08 * pull
	match motion:
		MoveData.Motion.TAIL:
			pose.head = Vector2(20, 18) * pull
			pose.limbs[TAIL] = Vector2(-44, -50) * pull
		MoveData.Motion.POUNCE, MoveData.Motion.FLOP:
			pose.squash = 1.0 - 0.22 * pull
			pose.head = Vector2(-30, 22) * pull
			pose.head_turn = 0.1 * pull
			pose.limbs[TAIL] = Vector2(sin(_clock * 34.0) * 10.0, -16) * pull
		_:
			# Draws back like a spring.
			pose.head = Vector2(-52, -14) * pull
			pose.head_turn = -0.22 * pull


func _strike_pose(motion: MoveData.Motion, hold: float, pose: Pose) -> void:
	match motion:
		MoveData.Motion.TAIL:
			pose.head = Vector2(-22, 16) * hold
			pose.head_turn = 0.12 * hold
			pose.limbs[TAIL] = Vector2(290, 8) * hold
		MoveData.Motion.POUNCE, MoveData.Motion.FLOP:
			# Throws a whole coil round the rival.
			pose.shift = Vector2(56, 0) * hold
			pose.squash = 1.0 + 0.2 * hold
			pose.head = Vector2(66, -10) * hold
			pose.head_turn = 0.2 * hold
			pose.limbs[TAIL] = Vector2(250, -60) * hold
		MoveData.Motion.THROW:
			pose.head = Vector2(44, 4) * hold
			pose.head_turn = 0.16 * hold
		MoveData.Motion.HEADBUTT:
			pose.shift = Vector2(24, 0) * hold
			pose.head = Vector2(118, 40) * hold
			pose.head_turn = 0.26 * hold
			pose.limbs[TAIL] = Vector2(-20, 20) * hold
		_:
			pose.shift = Vector2(10, 0) * hold
			pose.head = Vector2(104, 26) * hold
			pose.head_turn = 0.1 * hold


func _lunge_pose(_fighter: Fighter, pose: Pose) -> void:
	pose.gait = 1.4
	pose.head = Vector2(60, 24)
	pose.limbs[TAIL] = Vector2(-20, 30)


func _place(fighter: Fighter) -> void:
	var pose := _pose
	var pace := minf(1.0, pose.gait)
	# Slithering stretches the coils out and gathers them in again.
	var ripple := sin(_phase * TAU) * 0.09 * pace
	var squash := pose.squash + _bounce - ripple - 0.4 * splits
	var body := Transform2D(0.0, Vector2(2.0 - squash, squash), 0.0, Vector2(pose.shift.x, minf(0.0, pose.shift.y)))
	_coils.transform = body * Transform2D(0.0, Vector2(0.5, 0.5), 0.0, Vector2.ZERO)

	var beaten := fighter.state == Fighter.State.KNOCKED_OUT
	var sway := Vector2(sin(_clock * 2.2) * 5.0 + sin(_phase * TAU) * 7.0 * pace, 0)
	var head := body * _neck.rest + pose.head + sway + Vector2(pose.lean * 70.0, absf(pose.lean) * 26.0)
	var turn := pose.lean * 0.3 + pose.head_turn
	if beaten:
		# The head drops onto the grass in front.
		head = _head.position.lerp(Vector2(96, -26), 0.14)
		turn = lerpf(_head.rotation, 0.5, 0.14)
	_neck.reach_for(body * _neck.joint, head, 0.0)
	_head.transform = Transform2D(turn, Vector2(0.5, 0.5) * head_size, 0.0, _neck.hand_place())

	var swing := Vector2(sin(_clock * 3.0) * 6.0 - pose.tail * 30.0, cos(_clock * 3.0) * 3.0)
	var tip := body * _tail.rest + swing + (Vector2(-16, 58) if beaten else pose.limbs[TAIL])
	if grip != Vector2.INF:
		tip = _grip_in_parts()
	var from := body * _tail.joint
	# The blade points away from the base of the tail.
	_tail.reach_for(from, tip, (tip - from).angle() + PI)
	_tail.z_index = 1 if pose.limbs[TAIL].x > 90.0 else 0
	var middle := Vector2(0, -64)
	_parts.transform = Transform2D(0.0, middle) * Transform2D(tumble, Vector2.ZERO) * Transform2D(0.0, -middle)
	_show_held(fighter)
