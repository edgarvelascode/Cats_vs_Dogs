class_name Signature
## Heavy and Special poses that belong to one pet. The other pets share the
## poses of their Motion. These only change how a move looks, never what it does.

const HAND_NEAR := PetRig.HAND_NEAR
const HAND_FAR := PetRig.HAND_FAR
const FOOT_NEAR := PetRig.FOOT_NEAR
const FOOT_FAR := PetRig.FOOT_FAR


## Which of its own moves the pet is using, or nothing.
static func _key(fighter: Fighter, move: MoveData) -> String:
	var pet := fighter.pet
	if move == null:
		return ""
	if move == pet.heavy:
		return pet.name + " heavy"
	if move == pet.special_1:
		return pet.name + " first"
	if move == pet.special_2:
		return pet.name + " second"
	return ""


## Moves, leans and squashes the body and turns the head, `k` of the way.
static func _body(pose: PetRig.Pose, k: float, shift: Vector2, lean: float, squash := 1.0, head := Vector2.ZERO, turn := 0.0) -> void:
	pose.shift = shift * k
	pose.lean = lean * k
	pose.squash = lerpf(1.0, squash, k)
	pose.head = head * k
	pose.head_turn = turn * k


## Sets the hands, then the feet.
static func _limbs(pose: PetRig.Pose, hand: Vector2, far_hand: Vector2, foot := Vector2.ZERO, far_foot := Vector2.ZERO) -> void:
	pose.limbs[HAND_NEAR] = hand
	pose.limbs[HAND_FAR] = far_hand
	pose.limbs[FOOT_NEAR] = foot
	pose.limbs[FOOT_FAR] = far_foot


## Gathering for the blow. `ready` goes from 0 to 1.
static func windup(fighter: Fighter, move: MoveData, ready: float, clock: float, out: PetRig.Pose) -> void:
	var key := _key(fighter, move)
	var p := ease(ready, 0.4)
	var pose := PetRig.Pose.new()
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
			_limbs(pose, Vector2(-156, -140) * p, Vector2(-128, -164) * p, Vector2(-22, 0) * p, Vector2(22, 0) * p)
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
		"Iggy heavy":
			# Puffs out its throat, chin in the air.
			pose.shift = Vector2(-18, -6) * p
			pose.lean = -0.2 * p
			pose.squash = 1.0 + 0.16 * p
			pose.belly = 0.5 * p
			pose.head = Vector2(-10, -30) * p
			pose.head_turn = -0.5 * p
			_limbs(pose, Vector2(-66, 6) * p, Vector2(-50, 10) * p)
		"Iggy first":
			# Ah... ah...
			var shiver := sin(clock * 44.0) * 3.0
			pose.shift = Vector2(-12.0 + shiver, 0) * p
			pose.lean = -0.4 * p
			pose.head = Vector2(-14, -10.0 + shiver) * p
			pose.head_turn = -0.45 * p
			_limbs(pose, Vector2(-30, -62) * p, Vector2(-14, -58) * p)
		"Iggy second":
			# Low down, tail up and waving.
			pose.shift = Vector2(-16, 18) * p
			pose.lean = 0.4 * p
			pose.squash = 1.0 - 0.16 * p
			pose.head_turn = -0.3 * p
			pose.tail = 1.0 * p + sin(clock * 26.0) * 0.3
			_limbs(pose, Vector2(34, 24) * p, Vector2(20, 24) * p, Vector2(-22, 0) * p, Vector2(22, 0) * p)
		"Pocket heavy":
			# Swings its long arm back and over.
			var arm := Vector2.from_angle(lerpf(2.6, 3.4, ready)) * 100.0
			pose.shift = Vector2(-20, 8) * p
			pose.lean = -0.3 * p
			pose.squash = 1.0 - 0.06 * p
			pose.head_turn = 0.2 * p
			pose.open = p
			_limbs(pose, (Vector2(-20, -50) + arm) * p, Vector2(50, -30) * p, Vector2.ZERO, Vector2(14, -20) * p)
		"Pocket first":
			# Juggles the bananas first.
			var turn := sin(clock * 20.0)
			pose.lean = -0.16 * p
			pose.head = Vector2(0, -6.0 * absf(turn)) * p
			pose.head_turn = -0.3 * p
			pose.open = p
			_limbs(pose, Vector2(-30, -20.0 + 56.0 * turn) * p, Vector2(10, -20.0 - 56.0 * turn) * p)
		"Pocket second":
			# Down on its knuckles.
			pose.shift = Vector2(-22, 22) * p
			pose.lean = 0.46 * p
			pose.squash = 1.0 - 0.18 * p
			pose.head_turn = -0.4 * p
			pose.tail = 0.8 * p
			_limbs(pose, Vector2(-34, 44) * p, Vector2(30, 40) * p, Vector2(-20, 0) * p, Vector2(20, 0) * p)
		"Velvet heavy":
			# Rears up with everything spread.
			var shake := sin(clock * 34.0) * 5.0
			pose.shift = Vector2(-18, -16) * p
			pose.lean = -0.5 * p
			pose.squash = 1.0 + 0.12 * p
			pose.head_turn = -0.3 * p
			pose.open = p
			_limbs(pose, Vector2(-112, -124.0 + shake) * p, Vector2(70, -130.0 - shake) * p, Vector2(30, -26) * p)
		"Velvet first":
			# Weaves a net between its paws.
			var weave := Vector2.from_angle(clock * 18.0) * 30.0
			pose.lean = -0.14 * p
			pose.head = Vector2(0, 8) * p
			pose.head_turn = 0.2 * p
			pose.open = p
			_limbs(pose, (Vector2(52, 46) + weave) * p, (Vector2(74, 46) - weave) * p)
		"Velvet second":
			# Turns round to spin.
			pose.shift = Vector2(-14, 14) * p
			pose.squash = 1.0 - 0.14 * p
			pose.flip = smoothstep(0.1, 0.7, ready)
			pose.lean = -0.2 * p
			_limbs(pose, Vector2(-70, 20) * p, Vector2(-54, 26) * p)
		"Matilda heavy":
			# The glove drops low behind for a big one.
			pose.shift = Vector2(-26, 20) * p
			pose.lean = -0.16 * p
			pose.squash = 1.0 - 0.14 * p
			pose.head_turn = 0.26 * p
			pose.tail = 0.3 * p
			_limbs(pose, Vector2(-112, 30) * p, Vector2(30, -50) * p, Vector2(-24, 0) * p, Vector2(20, 0) * p)
		"Matilda first":
			# Sits back on its tail, both feet coming up.
			pose.shift = Vector2(-26, -20) * p
			pose.lean = -0.5 * p
			pose.tail = -0.5 * p
			pose.head_turn = 0.24 * p
			_limbs(pose, Vector2(-60, -10) * p, Vector2(-44, -16) * p, Vector2(-4, -44) * p, Vector2(10, -56) * p)
		"Matilda second":
			# Bounces and shadow boxes.
			var beat := sin(clock * 24.0)
			pose.shift = Vector2(-8, -26.0 * absf(beat)) * p
			pose.lean = 0.1 * p
			_limbs(pose, Vector2(46.0 * maxf(0.0, beat), -34) * p, Vector2(46.0 * maxf(0.0, -beat), -44) * p,
				Vector2(0, -20.0 * absf(beat)) * p, Vector2(0, -20.0 * absf(beat)) * p)
		"Axel heavy":
			# Blows itself up like a ball.
			_body(pose, p, Vector2(-20, -10), -0.15, 1.22, Vector2(-8, -8), -0.2)
			pose.belly = p
			_limbs(pose, Vector2(-70, -20) * p, Vector2(-50, -60) * p, Vector2(-16, 0) * p, Vector2(16, 0) * p)
		"Axel first":
			# Puffs into its hands.
			_body(pose, p, Vector2(-10, -4), -0.3, 1.14, Vector2(-6, -6), -0.24)
			_limbs(pose, Vector2(64, 44) * p, Vector2(76, 44) * p)
		"Axel second":
			# Draws a foot far back through the mud.
			_body(pose, p, Vector2(-16, 16), 0.42, 0.88, Vector2.ZERO, -0.3)
			_limbs(pose, Vector2(20, 20) * p, Vector2(30, -10) * p, Vector2(-66, -22) * p, Vector2(8, 0) * p)
		"Bandit heavy":
			# Hoists the bin lid over its head.
			_body(pose, p, Vector2(-14, -10), -0.34, 1.1, Vector2.ZERO, -0.2)
			_limbs(pose, Vector2(-112, -136) * p, Vector2(-80, -158) * p, Vector2(-12, 0) * p, Vector2(12, 0) * p)
		"Bandit first":
			# Winds the lid across its chest.
			_body(pose, p, Vector2(-18, 6), 0.22, 0.94, Vector2.ZERO, -0.2)
			pose.flip = 0.2 * p
			_limbs(pose, Vector2(34, -26) * p, Vector2(-30, -20) * p, Vector2.ZERO, Vector2(10, -20) * p)
		"Bandit second":
			# Rubs its paws together.
			var rub := sin(clock * 30.0) * 12.0
			_body(pose, p, Vector2(-8, 12), 0.32, 0.9, Vector2(6, 6), 0.1)
			pose.tail = sin(clock * 18.0) * 0.4
			_limbs(pose, Vector2(8.0 + rub, -52) * p, Vector2(22.0 - rub, -50) * p)
		"Boulder second":
			# Rocks in its shell to get going.
			var rock := sin(clock * 22.0)
			_body(pose, p, Vector2(-14.0 + 12.0 * rock, 16), 0.2 * rock, 0.78, Vector2(-18, 30), 0.0)
			_limbs(pose, Vector2(-10, 18) * p, Vector2(-10, 22) * p)
		"Bubbles heavy":
			# Tips the whole bowl back.
			_body(pose, p, Vector2(-24, 0), -0.64, 1.04, Vector2(-26, -8), -0.42)
			_limbs(pose, Vector2(-30, 14) * p, Vector2(-10, 10) * p)
		"Bubbles first":
			# Gargles.
			var gargle := sin(clock * 30.0) * 5.0
			_body(pose, p, Vector2(-10, -4), -0.3, 1.16, Vector2(-8.0 + gargle, -14), -0.4)
			_limbs(pose, Vector2(-20, 10) * p, Vector2(-10, 12) * p)
		"Bubbles second":
			# Floats up, limp.
			var drift := sin(clock * 6.0) * 6.0
			_body(pose, p, Vector2(-10, -36.0 + drift), -0.6, 1.0, Vector2.ZERO, -0.3)
			_limbs(pose, Vector2(-70, 10.0 + drift) * p, Vector2(40, -20.0 - drift) * p, Vector2(30, -40) * p, Vector2(40, -30) * p)
		"Cinder heavy":
			# The tail goes up high and curls.
			_body(pose, p, Vector2(-20, 8), 0.34, 0.92, Vector2.ZERO, 0.2)
			pose.tail = 1.1 * p + sin(clock * 16.0) * 0.2
			_limbs(pose, Vector2(-30, 0) * p, Vector2(-10, 6) * p)
		"Cinder first":
			# Fills its whole chest, wings back.
			_body(pose, p, Vector2(-16, -10), -0.48, 1.2, Vector2(-14, -22), -0.46)
			pose.belly = 0.5 * p
			_limbs(pose, Vector2(-112, -66) * p, Vector2(-86, -100) * p)
		"Cinder second":
			# Flaps up into the air.
			var flap := sin(clock * 28.0) * 46.0
			_body(pose, p, Vector2(-14, -52), -0.2, 1.06, Vector2.ZERO, 0.2)
			_limbs(pose, Vector2(-104, -80.0 + flap) * p, Vector2(64, -100.0 + flap) * p, Vector2(6, -30) * p, Vector2(10, -34) * p)
		"Crumbs heavy":
			# Goes stiff as a cookie and tips back.
			_body(pose, p, Vector2(-22, 0), -0.72, 1.05)
			_limbs(pose, Vector2(-96, -44) * p, Vector2(66, -44) * p, Vector2(14, 0) * p, Vector2(-14, 0) * p)
		"Crumbs first":
			# Shakes its gumdrops loose.
			var shake := sin(clock * 40.0) * 12.0
			_body(pose, p, Vector2(shake, -6), 0.0, 1.08, Vector2(-shake * 0.6, 0), 0.0)
			pose.head_turn = shake * 0.02 * p
			_limbs(pose, Vector2(-112, -124) * p, Vector2(70, -124) * p)
		"Crumbs second":
			# Hugs itself small and rocks.
			var rock := sin(clock * 18.0)
			_body(pose, p, Vector2(-12, 14), -0.2 + 0.26 * rock, 0.8, Vector2(0, 22), 0.2)
			_limbs(pose, Vector2(20, 14) * p, Vector2(10, 18) * p)
		"Fizz first":
			# Bends down to light the fuse.
			var fizz := sin(clock * 46.0) * 3.0
			_body(pose, p, Vector2(-6.0 + fizz, 20), 0.5, 0.84, Vector2(8, 10), 0.2)
			_limbs(pose, Vector2(54, 40) * p, Vector2(-40, -20) * p, Vector2(-16, 0) * p)
		"Fizz second":
			# Winds its arms up like a wheel.
			var arm := Vector2.from_angle(clock * 26.0) * 46.0
			_body(pose, p, Vector2(-10, 6), 0.14, 0.9)
			_limbs(pose, (Vector2(-50, -40) + arm) * p, (Vector2(20, -40) - arm) * p)
		"Flurry heavy":
			# Jumps with both fists over its head.
			_body(pose, p, Vector2(-10, -40), -0.3, 1.14, Vector2.ZERO, -0.2)
			_limbs(pose, Vector2(-112, -134) * p, Vector2(-78, -158) * p, Vector2(-8, -38) * p, Vector2(14, -44) * p)
		"Flurry first":
			# Shivers until the icicles form.
			var shiver := sin(clock * 50.0) * 6.0
			_body(pose, p, Vector2(shiver, 8), 0.16, 0.86, Vector2(0, 10), 0.14)
			_limbs(pose, Vector2(22, -4) * p, Vector2(-20, -8) * p)
		"Flurry second":
			# Lines up like a swimmer.
			_body(pose, p, Vector2(-24, 14), 0.56, 0.9, Vector2.ZERO, -0.45)
			_limbs(pose, Vector2(-104, -36) * p, Vector2(-86, -56) * p, Vector2(-20, 0) * p, Vector2(20, 0) * p)
		"Midas heavy":
			# Folds its wing away low, half turned.
			_body(pose, p, Vector2(-18, 12), 0.3, 0.9, Vector2.ZERO, 0.3)
			pose.flip = 0.2 * p
			_limbs(pose, Vector2(-26, 26) * p, Vector2(36, -12) * p)
		"Midas first":
			# Curls up round its own light.
			_body(pose, p, Vector2(-6, 14), 0.32, 0.8, Vector2(0, 18), 0.3)
			_limbs(pose, Vector2(0, -16) * p, Vector2(8, -20) * p)
		"Midas second":
			# Soars.
			_body(pose, p, Vector2(-20, -66), -0.24, 1.1, Vector2.ZERO, -0.3)
			pose.tail = -0.4 * p
			_limbs(pose, Vector2(-118, -126) * p, Vector2(58, -144) * p, Vector2(0, -26) * p, Vector2(10, -30) * p)
		"Monty heavy":
			# Rears up as high as it can.
			_body(pose, p, Vector2.ZERO, 0.0, 0.9, Vector2(-44, -74), -0.48)
		"Monty first":
			# The blade goes up over its head.
			_body(pose, p, Vector2.ZERO, 0.0, 0.92, Vector2(16, 30), 0.2)
			pose.limbs[HAND_NEAR] = Vector2(-16, -128) * p
		"Monty second":
			# Weaves from side to side.
			var weave := sin(clock * 16.0)
			_body(pose, p, Vector2.ZERO, 0.0, 0.78, Vector2(-20.0 + 30.0 * weave, 4), 0.2 * weave)
			pose.limbs[HAND_NEAR] = Vector2(40.0 - 30.0 * weave, -20) * p
		"Count Nibbles heavy":
			# Wraps itself in its cape.
			_body(pose, p, Vector2(-14, -4), -0.24, 1.08, Vector2.ZERO, 0.22)
			pose.flip = 0.18 * p
			_limbs(pose, Vector2(24, -26) * p, Vector2(-8, -30) * p)
		"Count Nibbles first":
			# Calls its bats.
			var wave := sin(clock * 24.0) * 10.0
			_body(pose, p, Vector2(-8, -12), -0.22, 1.1, Vector2.ZERO, -0.3)
			_limbs(pose, Vector2(-114, -114.0 + wave) * p, Vector2(74, -130.0 - wave) * p)
		"Count Nibbles second":
			# Hangs in the air, wings folded.
			_body(pose, p, Vector2(-16, -58), 0.2, 0.86, Vector2(0, 16), 0.4)
			_limbs(pose, Vector2(10, -10) * p, Vector2(14, -16) * p, Vector2(0, -20) * p, Vector2(6, -24) * p)
		"Nine heavy":
			# Gets both paws under the table.
			_body(pose, p, Vector2(-12, 26), 0.4, 0.78, Vector2(0, 8), -0.2)
			_limbs(pose, Vector2(-20, 52) * p, Vector2(0, 46) * p, Vector2(-20, 0) * p, Vector2(20, 0) * p)
		"Nine first":
			# Peekaboo.
			_body(pose, p, Vector2(-10, 10), 0.16, 0.88, Vector2(0, 8), 0.1)
			_limbs(pose, Vector2(14, -58) * p, Vector2(34, -64) * p)
		"Nine second":
			# Shivers.
			var shiver := sin(clock * 54.0) * 8.0
			_body(pose, p, Vector2(shiver, 4), -0.1, 0.9)
			_limbs(pose, Vector2(24, -16) * p, Vector2(-14, -20) * p)
		"Saint Nip heavy":
			# Takes a big boot back.
			_body(pose, p, Vector2(-18, 2), 0.24, 0.96, Vector2.ZERO, -0.14)
			_limbs(pose, Vector2(-44, -70) * p, Vector2(50, -66) * p, Vector2(-74, -40) * p)
		"Saint Nip first":
			# Bends under the sack on its back.
			_body(pose, p, Vector2(-14, 12), 0.42, 0.88, Vector2(4, 8), -0.3)
			_limbs(pose, Vector2(-106, -78) * p, Vector2(-80, -96) * p, Vector2(-16, 0) * p, Vector2(16, 0) * p)
		"Saint Nip second":
			# Wags a finger.
			var wag := sin(clock * 18.0)
			_body(pose, p, Vector2(-8, -4), -0.14, 1.06)
			pose.head_turn = 0.22 * wag * p
			_limbs(pose, Vector2(58.0 + 22.0 * wag, -108) * p, Vector2(4, 30) * p)
		"Patches heavy":
			# The borrowed arm swings round behind.
			var arm := Vector2.from_angle(lerpf(1.8, 4.3, ready)) * 118.0
			_body(pose, p, Vector2(-24, 6), -0.36, 1.0, Vector2.ZERO, 0.2)
			pose.open = p
			_limbs(pose, (Vector2(-10, -40) + arm) * p, Vector2(40, 10) * p, Vector2.ZERO, Vector2(12, -16) * p)
		"Patches first":
			# Threads the needle, very carefully.
			var poke := sin(clock * 20.0) * 4.0
			_body(pose, p, Vector2(-6, 8), 0.24, 0.94, Vector2(10, 4), 0.26)
			_limbs(pose, Vector2(4.0 + poke, -14) * p, Vector2(28, -14) * p)
		"Patches second":
			# Wobbles on whatever legs it has.
			var wobble := sin(clock * 24.0)
			_body(pose, p, Vector2(-12, 22), 0.26 * wobble, 0.76, Vector2(8.0 * wobble, 6), -0.2 * wobble)
			_limbs(pose, Vector2(-30, 30) * p, Vector2(20, 26) * p, Vector2(-24, 0) * p, Vector2(24, 0) * p)
		"Petunia heavy":
			# One claw high, one low.
			_body(pose, p, Vector2(-20, 6), -0.16, 0.96, Vector2.ZERO, 0.14)
			pose.open = p
			_limbs(pose, Vector2(-112, -122) * p, Vector2(-20, 40) * p)
		"Petunia first":
			# Turns round and lifts that tail.
			_body(pose, p, Vector2(-14, 10), 0.44, 0.9, Vector2(0, 8), 0.0)
			pose.flip = smoothstep(0.1, 0.7, ready)
			pose.tail = 1.2 * p + sin(clock * 34.0) * 0.16
			_limbs(pose, Vector2(-30, 30) * p, Vector2(-20, 34) * p)
		"Petunia second":
			# Up on its hands, as skunks do.
			_body(pose, p, Vector2(-6, -16), 1.05, 1.0, Vector2(0, -6), -0.9)
			pose.tail = 0.8 * p
			_limbs(pose, Vector2(10, 58) * p, Vector2(-6, 58) * p, Vector2(-44, -62) * p, Vector2(-60, -44) * p)
		"Rattles heavy":
			# Holds its own leg like a bat.
			_body(pose, p, Vector2(-22, 4), -0.28, 1.0, Vector2.ZERO, 0.24)
			pose.flip = 0.2 * p
			_limbs(pose, Vector2(-112, -90) * p, Vector2(-96, -108) * p, Vector2(-16, 0) * p, Vector2(12, -22) * p)
		"Rattles first":
			# Plays a tune on its ribs.
			var tap := sin(clock * 30.0) * 22.0
			_body(pose, p, Vector2(-8, 0), -0.22, 1.06, Vector2(0, -4), -0.16)
			_limbs(pose, Vector2(-14, -20.0 + tap) * p, Vector2(10, -20.0 - tap) * p)
		"Rattles second":
			# Takes its skull back like a bowling ball.
			_body(pose, p, Vector2(-20, 20), 0.34, 0.86, Vector2(-34, 34), -0.5)
			_limbs(pose, Vector2(-92, 30) * p, Vector2(30, 20) * p, Vector2(-26, 0) * p, Vector2(20, 0) * p)
		"Sniffles heavy":
			# Antlers right down to the grass.
			_body(pose, p, Vector2(-24, 18), 0.48, 0.86, Vector2(12, 30), 0.6)
			_limbs(pose, Vector2(-40, 22) * p, Vector2(-24, 24) * p, Vector2(-28.0 + 10.0 * sin(clock * 30.0), -8) * p)
		"Sniffles first":
			# Ah... AH...
			var flutter := sin(clock * 34.0) * 10.0
			_body(pose, p, Vector2(-18, -10), -0.5, 1.12, Vector2(-16, -16), -0.5)
			_limbs(pose, Vector2(-70, -60.0 + flutter) * p, Vector2(40, -70.0 - flutter) * p)
		"Sniffles second":
			# Rears up and paws the air.
			var paw := sin(clock * 24.0) * 26.0
			_body(pose, p, Vector2(-18, -18), -0.56, 1.06, Vector2.ZERO, 0.3)
			_limbs(pose, Vector2(44.0 + paw, -76.0 - paw) * p, Vector2(30.0 - paw, -70.0 + paw) * p)
		"Tiny first":
			# Little arms in, chest out.
			_body(pose, p, Vector2(-12, 16), 0.3, 0.84, Vector2(-4, 14), 0.24)
			_limbs(pose, Vector2(-20, -16) * p, Vector2(-6, -18) * p)
		"Tiny second":
			# Lifts one enormous foot.
			_body(pose, p, Vector2(-20, -8), -0.3, 1.08, Vector2.ZERO, -0.18)
			_limbs(pose, Vector2(-120, 20) * p, Vector2(50, -66) * p, Vector2(10, -92) * p)
		"Twinkle heavy":
			# Rears up, front hoofs high.
			_body(pose, p, Vector2(-14, -22), -0.56, 1.06, Vector2.ZERO, 0.42)
			pose.tail = 0.5 * p
			_limbs(pose, Vector2(44, -84) * p, Vector2(26, -64) * p)
		"Twinkle first":
			# Sulks with its back half turned.
			_body(pose, p, Vector2(-12, 12), 0.2, 0.9, Vector2(0, 18), 0.34)
			pose.flip = 0.85 * smoothstep(0.1, 0.6, ready)
			_limbs(pose, Vector2(40, 40) * p, Vector2(-6, -22) * p)
		"Twinkle second":
			# Prances on the spot.
			var step := sin(clock * 26.0)
			_body(pose, p, Vector2(-10, -20.0 * absf(step)), -0.12, 1.04, Vector2.ZERO, 0.3)
			pose.tail = 0.6 * step * p
			_limbs(pose, Vector2(10, -50.0 - 40.0 * maxf(0.0, step)) * p, Vector2(0, -50.0 - 40.0 * maxf(0.0, -step)) * p,
				Vector2(0, -36.0 * maxf(0.0, step)) * p, Vector2(0, -36.0 * maxf(0.0, -step)) * p)
		"Boulder first":
			# Pulls right into its shell.
			_body(pose, p, Vector2(-30, 30), 0.0, 0.7, Vector2(-30, 34), 0.3)
			_limbs(pose, Vector2(-10, 22) * p, Vector2(-10, 26) * p)
		_:
			return
	out.approach(pose, 1.0)


## The blow itself. `hold` is 1 as it lands and falls to 0 while recovering.
static func strike(fighter: Fighter, move: MoveData, hold: float, clock: float, out: PetRig.Pose) -> void:
	var key := _key(fighter, move)
	var pose := PetRig.Pose.new()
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
			pose.shift = Vector2(52, -20) * hold
			pose.lean = 0.78 * hold
			pose.head = Vector2(30, 6) * hold
			pose.head_turn = -0.2 * hold
			pose.tail = -0.6 * hold
			_limbs(pose, Vector2(64, -6) * hold, Vector2(46, -28) * hold, Vector2(-74, -36) * hold, Vector2(-88, -18) * hold)
		"Marmalade heavy":
			# One long slash from high behind to low in front.
			pose.shift = Vector2(44, -16) * hold
			pose.lean = -0.1 * hold
			pose.squash = 1.0 - 0.08 * hold
			pose.head_turn = -0.2 * hold
			pose.tail = 0.6 * hold
			pose.open = hold
			_limbs(pose, Vector2(130, -30) * hold, Vector2(-86, -82) * hold, Vector2(-22, 0) * hold, Vector2(40, 0) * hold)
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
			_limbs(pose, Vector2(112, -92) * hold, Vector2(-26, 30) * hold, Vector2(4, -34) * hold, Vector2(28, -46) * hold)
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
			pose.shift = Vector2(36, 18) * hold
			pose.lean = 0.7 * hold
			pose.squash = 1.0 - 0.2 * hold
			pose.head_turn = -0.24 * hold
			pose.tail = -0.6 * hold
			pose.open = hold
			_limbs(pose, Vector2(132, 34) * hold, Vector2(112, 22) * hold, Vector2(-16, -20) * hold, Vector2(18, -10) * hold)
		"Echo first":
			# Throws the whole fan forward.
			pose.shift = Vector2(20, 0) * hold
			pose.lean = 0.3 * hold
			pose.head_turn = -0.2 * hold
			pose.tail = -0.4 * hold
			pose.open = hold
			_limbs(pose, Vector2(116, -76) * hold, Vector2(96, 4) * hold, Vector2(-14, 0) * hold, Vector2(26, 0) * hold)
		"Iggy heavy":
			# Slams its chin down on the rival.
			pose.shift = Vector2(56, 16) * hold
			pose.lean = 0.68 * hold
			pose.squash = 1.0 - 0.14 * hold
			pose.head = Vector2(36, 24) * hold
			pose.head_turn = 0.42 * hold
			pose.tail = 0.7 * hold
			_limbs(pose, Vector2(-96, -30) * hold, Vector2(-84, -44) * hold, Vector2(-30, -6) * hold, Vector2(36, 0) * hold)
		"Iggy first":
			# CHOO, which knocks it backwards.
			pose.shift = Vector2(-30, -8) * hold
			pose.lean = 0.56 * hold
			pose.squash = 1.0 - 0.16 * hold
			pose.head = Vector2(44, 16) * hold
			pose.head_turn = 0.34 * hold
			_limbs(pose, Vector2(-100, -54) * hold, Vector2(-84, -72) * hold, Vector2(-10, 0) * hold, Vector2(-44, -30) * hold)
		"Iggy second":
			# Spins and lashes.
			pose.shift = Vector2(84, -6) * hold
			pose.flip = hold
			pose.lean = 0.34 * hold
			pose.head_turn = -0.3 * hold
			pose.tail = -0.9 * hold
			_limbs(pose, Vector2(30, -70) * hold, Vector2(20, -20) * hold, Vector2(-20, -28) * hold)
		"Pocket heavy":
			# Over the top, off its feet.
			pose.shift = Vector2(44, -22) * hold
			pose.lean = 0.5 * hold
			pose.head_turn = -0.24 * hold
			pose.tail = -0.5 * hold
			pose.open = hold
			_limbs(pose, Vector2(128, -18) * hold, Vector2(-90, -60) * hold, Vector2(-36, -30) * hold, Vector2(20, -34) * hold)
		"Pocket first":
			# Both bananas, underarm.
			pose.shift = Vector2(20, -14) * hold
			pose.lean = 0.14 * hold
			pose.squash = 1.0 + 0.1 * hold
			pose.head_turn = -0.3 * hold
			pose.open = hold
			_limbs(pose, Vector2(104, -96) * hold, Vector2(92, -116) * hold, Vector2(0, -20) * hold, Vector2(20, -20) * hold)
		"Pocket second":
			# Got it! Hauls it home.
			var home := 1.0 - smoothstep(0.3, 0.6, hold)
			pose.shift = Vector2(20, -6).lerp(Vector2(-20, 6), home) * hold
			pose.lean = lerpf(0.8, -0.46, home) * hold
			pose.head_turn = 0.3 * hold
			pose.tail = 0.6 * hold
			_limbs(pose, Vector2(146, -34).lerp(Vector2(-48, -72), home) * hold, Vector2(-30, -66) * hold, Vector2(40, 0) * hold, Vector2(-10, 0) * hold)
		"Velvet heavy":
			# Fangs first, the whole spider on top.
			pose.shift = Vector2(56, 14) * hold
			pose.lean = 0.76 * hold
			pose.squash = 1.0 - 0.12 * hold
			pose.head = Vector2(36, 22) * hold
			pose.head_turn = 0.3 * hold
			pose.open = hold
			_limbs(pose, Vector2(108, 40) * hold, Vector2(86, 8) * hold, Vector2(-44, -18) * hold, Vector2(24, 0) * hold)
		"Velvet first":
			# Flings the net wide.
			pose.shift = Vector2(22, 0) * hold
			pose.lean = 0.3 * hold
			pose.head_turn = -0.2 * hold
			pose.open = hold
			_limbs(pose, Vector2(118, 20) * hold, Vector2(92, -108) * hold, Vector2(-16, 0) * hold, Vector2(26, 0) * hold)
		"Velvet second":
			# Sets the trap down behind itself.
			pose.shift = Vector2(20, 24) * hold
			pose.flip = hold
			pose.squash = 1.0 - 0.2 * hold
			pose.head_turn = 0.2 * hold
			_limbs(pose, Vector2(-86, 46) * hold, Vector2(-60, 50) * hold)
		"Matilda heavy":
			# A great big hook up into the chin.
			pose.shift = Vector2(42, -26) * hold
			pose.lean = 0.3 * hold
			pose.squash = 1.0 + 0.12 * hold
			pose.head_turn = -0.3 * hold
			pose.tail = -0.4 * hold
			_limbs(pose, Vector2(134, -80) * hold, Vector2(-70, -10) * hold, Vector2(6, -24) * hold, Vector2(30, -10) * hold)
		"Matilda first":
			# Both big feet at once.
			pose.shift = Vector2(34, -34) * hold
			pose.lean = -0.74 * hold
			pose.tail = -0.7 * hold
			pose.head_turn = 0.34 * hold
			_limbs(pose, Vector2(-70, -40) * hold, Vector2(-50, -56) * hold, Vector2(100, -54) * hold, Vector2(84, -78) * hold)
		"Axel heavy":
			# Bounces off the ground belly first.
			_body(pose, hold, Vector2(140, -30), -0.62, 1.12, Vector2(-20, 4), 0.1)
			pose.belly = hold
			_limbs(pose, Vector2(-64, -96) * hold, Vector2(-92, -70) * hold, Vector2(24, -34) * hold, Vector2(46, -28) * hold)
		"Axel first":
			# Lets the giant bubble go.
			_body(pose, hold, Vector2(20, 0), 0.32, 0.92, Vector2(28, 4), 0.14)
			pose.open = hold
			_limbs(pose, Vector2(96, -106) * hold, Vector2(84, 6) * hold, Vector2.ZERO, Vector2(24, 0) * hold)
		"Axel second":
			# Sweeps the mud up, low and long.
			_body(pose, hold, Vector2(30, 14), -0.54, 0.92, Vector2.ZERO, 0.3)
			_limbs(pose, Vector2(-84, 34) * hold, Vector2(-72, 22) * hold, Vector2(116, -6) * hold, Vector2(-10, 0) * hold)
		"Bandit heavy":
			# Slams the lid down.
			_body(pose, hold, Vector2(44, 14), 0.7, 0.84, Vector2(10, 8), -0.14)
			_limbs(pose, Vector2(116, 34) * hold, Vector2(92, 46) * hold, Vector2(-26, -10) * hold, Vector2(38, 0) * hold)
		"Bandit first":
			# Flicks it off like a plate.
			_body(pose, hold, Vector2(22, -4), -0.12, 1.06, Vector2.ZERO, -0.26)
			pose.open = hold
			_limbs(pose, Vector2(134, -72) * hold, Vector2(-92, -16) * hold, Vector2(-10, -18) * hold, Vector2(20, 0) * hold)
		"Bandit second":
			# Grabs with both paws.
			_body(pose, hold, Vector2(34, -6), 0.5, 1.0, Vector2(14, 0), -0.3)
			pose.open = hold
			_limbs(pose, Vector2(118, -20) * hold, Vector2(98, -66) * hold, Vector2(-30, -12) * hold, Vector2(34, 0) * hold)
		"Bubbles heavy":
			# And brings the bowl down.
			_body(pose, hold, Vector2(46, 8), 0.58, 0.92, Vector2(54, 30), 0.58)
			_limbs(pose, Vector2(-96, -60) * hold, Vector2(-76, -84) * hold, Vector2(-24, -8) * hold, Vector2(36, 0) * hold)
		"Bubbles first":
			# Spouts it all out.
			_body(pose, hold, Vector2(16, -6), 0.36, 1.0, Vector2(34, -10), -0.3)
			_limbs(pose, Vector2(-96, -70) * hold, Vector2(72, -104) * hold, Vector2(-16, 0) * hold, Vector2(20, 0) * hold)
		"Bubbles second":
			# Lands belly up.
			_body(pose, hold, Vector2(66, -4), -1.1, 1.0, Vector2.ZERO, -0.2)
			pose.belly = hold
			_limbs(pose, Vector2(-70, -20) * hold, Vector2(-60, -40) * hold, Vector2(50, -66) * hold, Vector2(72, -52) * hold)
		"Cinder heavy":
			# Spins off the ground, tail first.
			_body(pose, hold, Vector2(50, -30), 0.2, 1.04, Vector2.ZERO, -0.26)
			pose.flip = hold
			pose.tail = -1.0 * hold
			_limbs(pose, Vector2(20, -80) * hold, Vector2(10, -40) * hold, Vector2(-10, -30) * hold, Vector2(10, -38) * hold)
		"Cinder first":
			# Breathes fire from its toes up.
			var shiver := sin(clock * 60.0) * 3.0
			_body(pose, hold, Vector2(20.0 + shiver, 10), 0.46, 0.88, Vector2(50, 14.0 + shiver), 0.2)
			pose.open = hold
			_limbs(pose, Vector2(-116, -34) * hold, Vector2(-96, -76) * hold, Vector2(-22, 0) * hold, Vector2(34, 0) * hold)
		"Cinder second":
			# Claws into the ground.
			_body(pose, hold, Vector2(34, 18), 0.5, 0.8, Vector2.ZERO, -0.3)
			pose.open = hold
			_limbs(pose, Vector2(96, 44) * hold, Vector2(70, 44) * hold, Vector2(-36, 0) * hold, Vector2(36, 0) * hold)
		"Crumbs heavy":
			# Topples over onto the rival, stiff.
			_body(pose, hold, Vector2(52, 16), 1.3, 1.05, Vector2.ZERO, 0.2)
			_limbs(pose, Vector2(-92, -40) * hold, Vector2(70, -40) * hold, Vector2(-44, -20) * hold, Vector2(-56, -12) * hold)
		"Crumbs first":
			# Showers them forward.
			_body(pose, hold, Vector2(18, 0), 0.3, 0.94, Vector2(12, 4), 0.1)
			pose.open = hold
			_limbs(pose, Vector2(116, -64) * hold, Vector2(94, -30) * hold, Vector2.ZERO, Vector2(24, 0) * hold)
		"Fizz first":
			# Hops back from the bang, hands over its ears.
			_body(pose, hold, Vector2(-32, -20), -0.44, 1.08, Vector2.ZERO, 0.2)
			_limbs(pose, Vector2(-56, -118) * hold, Vector2(40, -126) * hold, Vector2(20, -26) * hold, Vector2(30, -20) * hold)
		"Flurry heavy":
			# Breaks the ice.
			_body(pose, hold, Vector2(46, 26), 0.54, 0.72, Vector2(8, 10), -0.1)
			_limbs(pose, Vector2(104, 52) * hold, Vector2(84, 56) * hold, Vector2(-34, 0) * hold, Vector2(44, 0) * hold)
		"Flurry first":
			# Flings its arms open.
			_body(pose, hold, Vector2(8, -10), -0.18, 1.16, Vector2(0, -10), -0.34)
			pose.open = hold
			_limbs(pose, Vector2(96, -122) * hold, Vector2(-108, -112) * hold, Vector2(-20, 0) * hold, Vector2(26, 0) * hold)
		"Flurry second":
			# Slides in on its front.
			_body(pose, hold, Vector2(56, 26), 1.3, 1.0, Vector2(0, -10), -0.8)
			_limbs(pose, Vector2(108, -6) * hold, Vector2(90, -22) * hold, Vector2(-52, -8) * hold, Vector2(-64, -6) * hold)
		"Midas heavy":
			# A backhand that rises like the sun.
			_body(pose, hold, Vector2(40, -30), -0.22, 1.12, Vector2.ZERO, -0.3)
			pose.open = hold
			_limbs(pose, Vector2(124, -116) * hold, Vector2(-108, 26) * hold, Vector2(8, -22) * hold, Vector2(22, -34) * hold)
		"Midas first":
			# Bursts into light, wings high.
			_body(pose, hold, Vector2(12, -54), -0.1, 1.16, Vector2(0, -14), -0.42)
			pose.open = hold
			_limbs(pose, Vector2(20, -170) * hold, Vector2(-30, -170) * hold, Vector2(-8, -24) * hold, Vector2(14, -28) * hold)
		"Midas second":
			# Talons first, wings up.
			_body(pose, hold, Vector2(70, -26), -0.52, 1.0, Vector2.ZERO, 0.3)
			_limbs(pose, Vector2(-108, -110) * hold, Vector2(-70, -134) * hold, Vector2(130, -44) * hold, Vector2(72, -64) * hold)
		"Monty heavy":
			# Down on top of the rival.
			_body(pose, hold, Vector2(34, 0), 0.0, 1.08, Vector2(126, 30), 0.56)
			pose.limbs[HAND_NEAR] = Vector2(-30, 24) * hold
		"Monty first":
			# Chops down with the blade.
			_body(pose, hold, Vector2(16, 0), 0.0, 1.0, Vector2(-34, 26), 0.1)
			pose.limbs[HAND_NEAR] = Vector2(340, 46) * hold
		"Monty second":
			# Squeezes.
			_body(pose, hold, Vector2(58, 0), 0.0, 1.28, Vector2(40, -56), 0.45)
			pose.limbs[HAND_NEAR] = Vector2(206, -92) * hold
		"Count Nibbles heavy":
			# Throws the cape wide open.
			_body(pose, hold, Vector2(60, 10), 0.75, 1.06, Vector2.ZERO, -0.24)
			pose.open = hold
			_limbs(pose, Vector2(128, -58) * hold, Vector2(-114, -104) * hold, Vector2(-20, 0) * hold, Vector2(32, 0) * hold)
		"Count Nibbles first":
			# Points, and off they go.
			_body(pose, hold, Vector2(16, -4), 0.2, 1.0, Vector2(8, 0), -0.14)
			_limbs(pose, Vector2(136, -52) * hold, Vector2(-70, 4) * hold, Vector2.ZERO, Vector2(20, 0) * hold)
		"Count Nibbles second":
			# Lands fangs first.
			_body(pose, hold, Vector2(40, 0), 0.62, 1.0, Vector2(34, 16), 0.14)
			_limbs(pose, Vector2(96, -6) * hold, Vector2(-80, -96) * hold, Vector2(-30, -20) * hold, Vector2(-40, -10) * hold)
		"Nine heavy":
			# Flips it!
			_body(pose, hold, Vector2(90, -10), -0.36, 1.18, Vector2.ZERO, -0.3)
			pose.open = hold
			_limbs(pose, Vector2(140, -80) * hold, Vector2(110, -100) * hold, Vector2(-16, 0) * hold, Vector2(26, -16) * hold)
		"Nine first":
			# BOO!
			_body(pose, hold, Vector2(34, -22), 0.26, 1.16, Vector2(34, -8), -0.2)
			pose.open = hold
			_limbs(pose, Vector2(108, -92) * hold, Vector2(-112, -90) * hold, Vector2(-20, -16) * hold, Vector2(20, -20) * hold)
		"Nine second":
			# Drifts right through.
			_body(pose, hold, Vector2(48, -20), 0.56, 0.94, Vector2.ZERO, -0.34)
			_limbs(pose, Vector2(102, -44) * hold, Vector2(86, -16) * hold, Vector2(-44, -22) * hold, Vector2(-52, -12) * hold)
		"Saint Nip heavy":
			# Punts.
			_body(pose, hold, Vector2(90, -22), -0.62, 1.04, Vector2.ZERO, 0.34)
			_limbs(pose, Vector2(-92, -26) * hold, Vector2(-70, -48) * hold, Vector2(170, -90) * hold, Vector2(16, -6) * hold)
		"Saint Nip first":
			# Heaves the sack over its shoulder.
			_body(pose, hold, Vector2(30, 10), 0.52, 0.9, Vector2(10, 6), -0.16)
			_limbs(pose, Vector2(114, -72) * hold, Vector2(92, -94) * hold, Vector2(-30, -20) * hold, Vector2(30, 0) * hold)
		"Saint Nip second":
			# NO.
			_body(pose, hold, Vector2(18, -16), -0.5, 1.2, Vector2(6, -18), -0.46)
			pose.belly = hold
			_limbs(pose, Vector2(124, -116) * hold, Vector2(-120, -110) * hold, Vector2(-44, 0) * hold, Vector2(44, 0) * hold)
		"Patches heavy":
			# The long arm comes over the top.
			_body(pose, hold, Vector2(40, 10), 0.58, 0.9, Vector2.ZERO, -0.2)
			pose.open = hold
			_limbs(pose, Vector2(144, 16) * hold, Vector2(-44, 34) * hold, Vector2(-30, -16) * hold, Vector2(36, 0) * hold)
		"Patches first":
			# Fences with it.
			_body(pose, hold, Vector2(34, 14), 0.46, 0.92, Vector2(12, 0), -0.14)
			_limbs(pose, Vector2(146, -54) * hold, Vector2(-104, -96) * hold, Vector2(-48, 0) * hold, Vector2(48, 0) * hold)
		"Patches second":
			# Arrives in all directions at once.
			_body(pose, hold, Vector2(40, -8), 0.3, 1.12, Vector2.ZERO, 0.5)
			pose.open = hold
			_limbs(pose, Vector2(112, -100) * hold, Vector2(-100, -40) * hold, Vector2(84, -20) * hold, Vector2(-60, -44) * hold)
		"Petunia heavy":
			# Crosses both claws.
			_body(pose, hold, Vector2(42, 4), 0.4, 0.94, Vector2.ZERO, -0.2)
			pose.open = hold
			_limbs(pose, Vector2(116, 40) * hold, Vector2(100, -96) * hold, Vector2(-28, -8) * hold, Vector2(34, 0) * hold)
		"Petunia first":
			# Lets it all out.
			_body(pose, hold, Vector2(22, -8), 0.6, 1.0, Vector2(0, 4), -0.4)
			pose.flip = 0.8 * hold
			pose.tail = 1.35 * hold
			_limbs(pose, Vector2(46, 40) * hold, Vector2(26, 42) * hold, Vector2(-66, -66) * hold)
		"Petunia second":
			# Over it goes, tail coming down.
			_body(pose, hold, Vector2(80, -20), 1.25, 1.06, Vector2(0, -6), -1.0)
			pose.tail = -1.0 * hold
			_limbs(pose, Vector2(34, 56) * hold, Vector2(14, 58) * hold, Vector2(-10, -96) * hold, Vector2(-34, -84) * hold)
		"Rattles heavy":
			# Swings for the fences.
			_body(pose, hold, Vector2(34, 4), 0.22, 1.0, Vector2.ZERO, -0.36)
			_limbs(pose, Vector2(134, -34) * hold, Vector2(116, -10) * hold, Vector2(-30, 0) * hold, Vector2(30, 0) * hold)
		"Rattles first":
			# Every rib rings out.
			_body(pose, hold, Vector2(26, -4), -0.34, 1.18, Vector2(20, 0), 0.1)
			_limbs(pose, Vector2(-94, -40) * hold, Vector2(-74, -82) * hold, Vector2(-24, 0) * hold, Vector2(24, 0) * hold)
		"Sniffles heavy":
			# Tosses the rival up with its antlers.
			_body(pose, hold, Vector2(46, -22), 0.22, 1.12, Vector2(30, -20), 0.5)
			_limbs(pose, Vector2(-90, 10) * hold, Vector2(-76, 20) * hold, Vector2(-20, -14) * hold, Vector2(34, -10) * hold)
		"Sniffles first":
			# CHOO!
			_body(pose, hold, Vector2(-28, 6), 0.62, 0.86, Vector2(50, 30), 0.4)
			_limbs(pose, Vector2(-106, -60) * hold, Vector2(-90, -80) * hold, Vector2(-34, -24) * hold, Vector2(-10, 0) * hold)
		"Sniffles second":
			# Pulls up short, nose first.
			_body(pose, hold, Vector2(30, 6), 0.5, 0.92, Vector2(20, 8), 0.3)
			_limbs(pose, Vector2(70, 30) * hold, Vector2(52, 34) * hold, Vector2(-40, -30) * hold, Vector2(-54, -20) * hold)
		"Tiny first":
			# A roar with its whole tail.
			var shiver := sin(clock * 60.0) * 3.0
			_body(pose, hold, Vector2(22.0 + shiver, 6), 0.44, 0.92, Vector2(42, -6.0 + shiver), -0.38)
			pose.tail = 0.6 * hold
			_limbs(pose, Vector2(58, -60) * hold, Vector2(-44, -60) * hold, Vector2(-24, 0) * hold, Vector2(36, 0) * hold)
		"Tiny second":
			# Stamps.
			_body(pose, hold, Vector2(24, 28), 0.2, 0.72, Vector2(0, 6), 0.1)
			_limbs(pose, Vector2(-120, 20) * hold, Vector2(62, -88) * hold, Vector2(58, 0) * hold, Vector2(-30, 0) * hold)
		"Twinkle heavy":
			# Runs its horn straight in.
			_body(pose, hold, Vector2(64, 4), 0.9, 1.0, Vector2(36, 12), 0.3)
			_limbs(pose, Vector2(-100, -14) * hold, Vector2(-88, 2) * hold, Vector2(-64, -34) * hold, Vector2(-30, 0) * hold)
		"Twinkle first":
			# Tosses its mane.
			_body(pose, hold, Vector2(16, -16), -0.4, 1.12, Vector2(0, -20), -0.5)
			pose.tail = -0.6 * hold
			_limbs(pose, Vector2(-104, -112) * hold, Vector2(72, -132) * hold)
		"Twinkle second":
			# Lands prancing.
			_body(pose, hold, Vector2(56, -24), -0.24, 1.08, Vector2.ZERO, -0.3)
			_limbs(pose, Vector2(96, -70) * hold, Vector2(70, -46) * hold, Vector2(-30, -10) * hold, Vector2(-50, -30) * hold)
		"Fizz heavy":
			# Throws its spines into the rival.
			_body(pose, hold, Vector2(80, -6), 0.5, 0.92, Vector2(0, 10), -0.2)
			_limbs(pose, Vector2(30, -10) * hold, Vector2(24, -8) * hold, Vector2(-8, -14) * hold)
		"Boulder heavy":
			# The whole shell rams home.
			_body(pose, hold, Vector2(74, -10), 0.5, 0.9, Vector2(-4, 18), 0.0)
			_limbs(pose, Vector2(-8, 10) * hold, Vector2(-8, 14) * hold)
		"Boulder first":
			# Stays in there.
			_body(pose, hold, Vector2(-30, 30), 0.0, 0.7, Vector2(-30, 34), 0.3)
			_limbs(pose, Vector2(-10, 22) * hold, Vector2(-10, 26) * hold)
		_:
			return
	out.approach(pose, 1.0)


## In the air, on the way to the rival.
static func lunge(fighter: Fighter, clock: float, pose: PetRig.Pose) -> void:
	match _key(fighter, fighter.move):
		"Biscuit second":
			# Gallops at the rival, front paws then back paws.
			var beat := sin(clock * 22.0)
			pose.clear()
			pose.shift = Vector2(10, -40.0 * absf(beat))
			pose.lean = 0.9 + 0.2 * beat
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
		"Pocket second":
			# One arm stretched as far as it goes.
			pose.clear()
			pose.shift = Vector2(20, -6)
			pose.lean = 0.8
			pose.head_turn = -0.45
			pose.tail = -0.6
			pose.open = 1.0
			_limbs(pose, Vector2(146, -34), Vector2(-90, -20), Vector2(-56, -26), Vector2(-40, -6))
		"Bandit second":
			# Scurries on all fours.
			var scurry := sin(clock * 30.0)
			pose.clear()
			_body(pose, 1.0, Vector2(8, -6.0 * absf(scurry)), 1.05, 0.96, Vector2.ZERO, -0.7)
			_limbs(pose, Vector2(34.0 + 40.0 * scurry, 40), Vector2(20.0 - 40.0 * scurry, 40), Vector2(-30.0 * scurry, -10), Vector2(30.0 * scurry, -10))
		"Cinder second":
			# Dives, wings swept back.
			pose.clear()
			_body(pose, 1.0, Vector2(12, -16), 1.2, 1.08, Vector2(16, 8), -0.5)
			_limbs(pose, Vector2(-112, -50), Vector2(-92, -80), Vector2(-56, -40), Vector2(-66, -24))
		"Midas second":
			# A comet.
			pose.clear()
			_body(pose, 1.0, Vector2(20, -12), 1.3, 1.14, Vector2(12, 0), -0.8)
			pose.tail = -0.6
			_limbs(pose, Vector2(-120, -16), Vector2(-108, -52), Vector2(-60, -30), Vector2(-70, -14))
		"Count Nibbles second":
			# Flaps in.
			var flap := sin(clock * 34.0) * 56.0
			pose.clear()
			_body(pose, 1.0, Vector2(6, -26), 0.6, 1.0, Vector2.ZERO, -0.3)
			pose.open = 1.0
			_limbs(pose, Vector2(-110, -70.0 + flap), Vector2(60, -96.0 + flap), Vector2(-30, -26), Vector2(-20, -36))
		"Nine second":
			# Floats in, paws hanging.
			var drift := sin(clock * 14.0) * 10.0
			pose.clear()
			_body(pose, 1.0, Vector2(8, -40.0 + drift), 0.8, 1.04, Vector2.ZERO, -0.5)
			_limbs(pose, Vector2(96, -12.0 + drift), Vector2(80, 10.0 - drift), Vector2(-50, -20), Vector2(-60, -8))
		"Patches second":
			# Tumbles through the air.
			var flail := Vector2.from_angle(clock * 24.0) * 50.0
			pose.clear()
			_body(pose, 1.0, Vector2(8, -20), 0.5, 1.0, Vector2.ZERO, 0.3)
			_limbs(pose, Vector2(40, -50) + flail, Vector2(-40, -50) - flail, Vector2(-20, -20) + flail * 0.6, Vector2(20, -20) - flail * 0.6)
		"Sniffles second":
			# Stampedes, head down and hoofs going.
			var beat := sin(clock * 30.0)
			pose.clear()
			_body(pose, 1.0, Vector2(10, -16.0 * absf(beat)), 0.7, 1.0, Vector2(16, 20), 0.55)
			_limbs(pose, Vector2(30.0 + 50.0 * beat, 24), Vector2(20.0 - 50.0 * beat, 24), Vector2(-40.0 * beat, -20.0 * maxf(0.0, beat)), Vector2(40.0 * beat, -20.0 * maxf(0.0, -beat)))
		"Twinkle second":
			# Flies, front hoofs tucked and back legs long.
			var beat := sin(clock * 16.0)
			pose.clear()
			_body(pose, 1.0, Vector2(10, -34.0 - 8.0 * beat), 0.48, 1.04, Vector2.ZERO, -0.1)
			pose.tail = -0.5 + 0.2 * beat
			_limbs(pose, Vector2(44, -10), Vector2(30, -26), Vector2(-76, -34), Vector2(-86, -16))
