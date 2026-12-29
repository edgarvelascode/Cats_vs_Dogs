class_name Signature
## Heavy and Special poses that belong to one pet. The other pets share the
## poses of their Motion. These only change how a move looks, never what it does.

const HAND_NEAR := PetRig.HAND_NEAR
const HAND_FAR := PetRig.HAND_FAR
const FOOT_NEAR := PetRig.FOOT_NEAR
const FOOT_FAR := PetRig.FOOT_FAR


## Which of its own moves the pet is using, or nothing if it has no poses for it.
static func _key(fighter: Fighter, move: MoveData) -> String:
	var pet := fighter.pet
	if move == null or pet.name not in ["Biscuit", "Marmalade", "Peanut", "Echo"]:
		return ""
	if move == pet.heavy:
		return pet.name + " heavy"
	if move == pet.special_1:
		return pet.name + " first"
	if move == pet.special_2:
		return pet.name + " second"
	return ""


## Sets the hands, then the feet.
static func _limbs(pose: PetRig.Pose, hand: Vector2, far_hand: Vector2, foot := Vector2.ZERO, far_foot := Vector2.ZERO) -> void:
	pose.limbs[HAND_NEAR] = hand
	pose.limbs[HAND_FAR] = far_hand
	pose.limbs[FOOT_NEAR] = foot
	pose.limbs[FOOT_FAR] = far_foot


## Gathering for the blow. `ready` goes from 0 to 1.
static func windup(fighter: Fighter, move: MoveData, ready: float, clock: float, pose: PetRig.Pose) -> void:
	var key := _key(fighter, move)
	if key.is_empty():
		return
	var p := ease(ready, 0.4)
	pose.clear()
	match key:
		"Biscuit heavy":
			# Rears up on its hind legs, paws tucked, tail going.
			pose.shift = Vector2(-18, -18) * p
			pose.lean = -0.55 * p
			pose.squash = 1.0 + 0.1 * p
			pose.head = Vector2(-10, -12) * p
			pose.head_turn = -0.32 * p
			pose.tail = sin(clock * 30.0) * 0.55
			_limbs(pose, Vector2(-30, -26) * p, Vector2(-18, -36) * p, Vector2(-10, 0) * p)
		"Biscuit first":
			# Heaves the giant bone up over its head, and wobbles under it.
			var wobble := sin(clock * 16.0)
			pose.lean = (-0.42 + 0.07 * wobble) * p
			pose.squash = 1.0 + 0.12 * p
			pose.head_turn = -0.3 * p
			pose.open = p
			_limbs(pose, Vector2(-62, -160) * p, Vector2(-26, -156) * p, Vector2(-22, 0) * p, Vector2(22, 0) * p)
		"Biscuit second":
			# A play bow: nose down, tail wagging in the air.
			pose.shift = Vector2(-18, 20) * p
			pose.lean = 0.66 * p
			pose.head = Vector2(8, 10) * p
			pose.head_turn = -0.55 * p
			pose.tail = 0.3 + sin(clock * 34.0) * 0.5
			_limbs(pose, Vector2(46, 34) * p, Vector2(30, 34) * p, Vector2(-24, 0) * p)
		"Marmalade heavy":
			# The claws go up high behind its head while its rear wiggles.
			pose.shift = Vector2(-20.0 + 4.0 * sin(clock * 28.0), 4) * p
			pose.lean = -0.24 * p
			pose.squash = 1.0 + 0.06 * p
			pose.head_turn = 0.22 * p
			pose.tail = sin(clock * 12.0) * 0.45
			pose.open = p
			_limbs(pose, Vector2(-92, -148) * p, Vector2(44, -24) * p, Vector2.ZERO, Vector2(10, -18) * p)
		"Marmalade first":
			# Curls up small around the roar.
			pose.shift = Vector2(-6, 16) * p
			pose.lean = 0.3 * p
			pose.squash = 1.0 - 0.18 * p
			pose.head = Vector2(0, 16) * p
			pose.head_turn = 0.3 * p
			_limbs(pose, Vector2(-30, -8) * p, Vector2(-6, -12) * p)
		"Marmalade second":
			# Flat to the ground, rear up and wiggling.
			pose.shift = Vector2(-24.0 + 6.0 * sin(clock * 30.0), 24) * p
			pose.lean = 0.56 * p
			pose.squash = 1.0 - 0.18 * p
			pose.head_turn = -0.5 * p
			pose.tail = 0.6 + sin(clock * 30.0) * 0.35
			_limbs(pose, Vector2(36, 28) * p, Vector2(22, 26) * p, Vector2(-26, 0) * p)
		"Peanut heavy":
			# Winds the arm round and round.
			var arm := Vector2.from_angle(ready * TAU * 1.75 + 1.6) * 82.0
			pose.shift = Vector2(-14, 8) * p
			pose.lean = -0.14 * p
			pose.squash = 1.0 - 0.1 * p
			pose.head_turn = 0.14 * p
			_limbs(pose, Vector2(-36, -52) * p + arm * p, Vector2(-8, 26) * p, Vector2(-16, 0) * p, Vector2(10, 0) * p)
		"Peanut first":
			# Fills its cheeks, head back.
			pose.shift = Vector2(-16, -4) * p
			pose.lean = -0.34 * p
			pose.squash = 1.0 + 0.14 * p
			pose.belly = 0.7 * p
			pose.head = Vector2(-12, -8) * p
			pose.head_turn = -0.34 * p
			_limbs(pose, Vector2(-44, 20) * p, Vector2(10, 22) * p)
		"Peanut second":
			# Runs on the spot until the wheel catches.
			var step := sin(clock * 34.0)
			pose.shift = Vector2(-10, 6) * p
			pose.lean = 0.34 * p
			pose.head_turn = -0.2 * p
			_limbs(pose, Vector2(-40.0 + 46.0 * step, -10) * p, Vector2(-30.0 - 46.0 * step, -10) * p,
				Vector2(26.0 * step, -20.0 * maxf(0.0, step)) * p, Vector2(-26.0 * step, -20.0 * maxf(0.0, -step)) * p)
		"Echo heavy":
			# Both wings go straight up, turned half away.
			pose.shift = Vector2(-18, -8) * p
			pose.lean = -0.3 * p
			pose.squash = 1.0 + 0.12 * p
			pose.head_turn = 0.2 * p
			pose.tail = 0.5 * p
			pose.open = p
			_limbs(pose, Vector2(-104, -140) * p, Vector2(-36, -164) * p)
		"Echo first":
			# Spreads its feathers like a fan and rattles them.
			var shake := sin(clock * 40.0) * 8.0
			pose.lean = -0.16 * p
			pose.squash = 1.0 + 0.08 * p
			pose.head = Vector2(0, 6.0 * sin(clock * 20.0)) * p
			pose.tail = 0.6 * p
			pose.open = p
			_limbs(pose, Vector2(-124, -66.0 + shake) * p, Vector2(78, -136.0 - shake) * p, Vector2(-18, 0) * p, Vector2(18, 0) * p)
		"Echo second":
			# Cocks its head, a wing to its ear.
			pose.lean = 0.18 * p
			pose.head = Vector2(12, 4) * p
			pose.head_turn = 0.5 * p
			_limbs(pose, Vector2(-18, -112) * p, Vector2(-20, 16) * p, Vector2.ZERO, Vector2(8, -12) * p)


## The blow itself. `hold` is 1 as it lands and falls to 0 while recovering.
static func strike(fighter: Fighter, move: MoveData, hold: float, clock: float, pose: PetRig.Pose) -> void:
	var key := _key(fighter, move)
	if key.is_empty():
		return
	pose.clear()
	match key:
		"Biscuit heavy":
			# The whole corgi flies in head first.
			pose.shift = Vector2(62, -26) * hold
			pose.lean = 0.95 * hold
			pose.head = Vector2(30, 6) * hold
			pose.head_turn = 0.2 * hold
			pose.tail = -0.6 * hold
			_limbs(pose, Vector2(-96, -26) * hold, Vector2(-92, -8) * hold, Vector2(-46, -30) * hold, Vector2(-58, -18) * hold)
		"Biscuit first":
			# Flings it so hard that a back foot leaves the ground.
			pose.shift = Vector2(32, 8) * hold
			pose.lean = 0.6 * hold
			pose.head_turn = -0.24 * hold
			pose.open = hold
			_limbs(pose, Vector2(112, -16) * hold, Vector2(90, -40) * hold, Vector2(-54, -36) * hold, Vector2(20, 0) * hold)
		"Biscuit second":
			# Skids to a stop on its heels.
			pose.shift = Vector2(20, 14) * hold
			pose.lean = -0.34 * hold
			pose.head_turn = 0.2 * hold
			pose.tail = 0.6 * hold
			_limbs(pose, Vector2(56, -40) * hold, Vector2(40, -60) * hold, Vector2(54, 0) * hold, Vector2(40, 0) * hold)
		"Marmalade heavy":
			# One long slash from high behind to low in front.
			pose.shift = Vector2(36, 12) * hold
			pose.lean = 0.52 * hold
			pose.squash = 1.0 - 0.08 * hold
			pose.head_turn = -0.2 * hold
			pose.tail = 0.6 * hold
			pose.open = hold
			_limbs(pose, Vector2(126, 34) * hold, Vector2(-86, -82) * hold, Vector2(-22, 0) * hold, Vector2(40, 0) * hold)
		"Marmalade first":
			# Bursts open: claws wide, head up.
			var shiver := sin(clock * 60.0) * 3.0
			pose.shift = Vector2(8.0 + shiver, -10) * hold
			pose.lean = -0.1 * hold
			pose.squash = 1.0 + 0.18 * hold
			pose.head = Vector2(18, -20.0 + shiver) * hold
			pose.head_turn = -0.38 * hold
			pose.tail = -0.5 * hold
			pose.open = hold
			_limbs(pose, Vector2(96, -106) * hold, Vector2(-112, -102) * hold, Vector2(-30, 0) * hold, Vector2(30, 0) * hold)
		"Marmalade second":
			# Pins the rival down with both paws.
			pose.shift = Vector2(34, 8) * hold
			pose.lean = 0.74 * hold
			pose.head_turn = -0.45 * hold
			pose.tail = 0.7 * hold
			pose.open = hold
			_limbs(pose, Vector2(106, 24) * hold, Vector2(84, 14) * hold, Vector2(-44, -24) * hold, Vector2(-50, -10) * hold)
		"Peanut heavy":
			# Leaps and chops straight up, fist over its head.
			pose.shift = Vector2(32, -54) * hold
			pose.lean = -0.12 * hold
			pose.squash = 1.0 + 0.16 * hold
			pose.head_turn = -0.3 * hold
			pose.open = hold
			_limbs(pose, Vector2(72, -158) * hold, Vector2(-26, 30) * hold, Vector2(4, -34) * hold, Vector2(28, -46) * hold)
		"Peanut first":
			# Spits with its whole body.
			pose.shift = Vector2(20, 6) * hold
			pose.lean = 0.5 * hold
			pose.squash = 1.0 - 0.1 * hold
			pose.head = Vector2(38, 10) * hold
			pose.head_turn = 0.22 * hold
			_limbs(pose, Vector2(-92, 2) * hold, Vector2(-86, -12) * hold, Vector2.ZERO, Vector2(-30, -20) * hold)
		"Echo heavy":
			# Both wings come down together.
			pose.shift = Vector2(34, -14) * hold
			pose.lean = 0.46 * hold
			pose.squash = 1.0 - 0.08 * hold
			pose.head_turn = -0.24 * hold
			pose.tail = -0.6 * hold
			pose.open = hold
			_limbs(pose, Vector2(132, 40) * hold, Vector2(112, 8) * hold, Vector2(-16, -20) * hold, Vector2(18, -10) * hold)
		"Echo first":
			# Throws the whole fan forward.
			pose.shift = Vector2(20, 0) * hold
			pose.lean = 0.3 * hold
			pose.head_turn = -0.2 * hold
			pose.tail = -0.4 * hold
			pose.open = hold
			_limbs(pose, Vector2(116, -76) * hold, Vector2(96, 4) * hold, Vector2(-14, 0) * hold, Vector2(26, 0) * hold)
		"Echo second":
			# Squawks it back, head bobbing and wings flapping.
			var bob := absf(sin(clock * 22.0))
			var flap := sin(clock * 30.0) * 30.0
			pose.shift = Vector2(14, 0) * hold
			pose.lean = 0.22 * hold
			pose.head = Vector2(30.0 * bob, -10.0 * bob) * hold
			pose.head_turn = -0.24 * hold
			pose.open = hold
			_limbs(pose, Vector2(-80, -60.0 + flap) * hold, Vector2(-60, -90.0 + flap) * hold, Vector2(-14, 0) * hold, Vector2(20, 0) * hold)


## In the air, on the way to the rival.
static func lunge(fighter: Fighter, clock: float, pose: PetRig.Pose) -> void:
	match _key(fighter, fighter.move):
		"Biscuit second":
			# Gallops at the rival, front paws then back paws.
			var beat := sin(clock * 22.0)
			pose.clear()
			pose.shift = Vector2(10, -22.0 * absf(beat))
			pose.lean = 0.56 + 0.2 * beat
			pose.head_turn = -0.34
			pose.tail = -0.3 + 0.3 * beat
			_limbs(pose, Vector2(30.0 + 70.0 * beat, 16.0 - 30.0 * maxf(0.0, beat)), Vector2(16.0 + 66.0 * beat, 8),
				Vector2(-20.0 - 46.0 * beat, -18.0 * maxf(0.0, -beat)), Vector2(-30.0 - 40.0 * beat, -10))
		"Marmalade second":
			# Stretched out flat, both paws first.
			var slope := clampf(fighter.flight(), -1.0, 1.0)
			pose.clear()
			pose.shift = Vector2(14, -14)
			pose.lean = 1.0 - 0.3 * slope
			pose.head_turn = -0.6 + 0.2 * slope
			pose.tail = -0.55
			pose.open = 1.0
			_limbs(pose, Vector2(122, -40), Vector2(104, -60), Vector2(-60, -34), Vector2(-66, -18))
