class_name Manner
extends RefCounted
## How each kind of pet carries itself: the way it stands, walks, dashes and
## hops, and what it does when nothing happens. Only looks: every pet covers the
## same ground in the same time whatever its manner.

enum Kind {
	PLAIN,
	## Slow, wide steps that shake the head.
	HEAVY,
	## Never off its toes.
	SPRINGY,
	## A bird or a bat: jerky head, busy wings.
	FLAPPING,
	## Crouched and quick, on all fours in a dash.
	LOW,
	## Sneaks up with its hands feeling the way.
	CREEPING,
	## Drifts, with everything trailing behind.
	FLOATING,
	## Held together by not much.
	LOOSE,
	## A slow strut with the tail in the air.
	PROUD,
	## Baked hard: rocks from side to side without bending.
	STIFF,
}

## How hard a pet comes down after a hop.
static func bulk(manner: Kind) -> float:
	match manner:
		Kind.HEAVY:
			return 1.0
		Kind.LOW, Kind.FLAPPING, Kind.FLOATING:
			return 0.2
	return 0.5


## Length of a step, how far the body rises between steps, how high the feet
## go, and how far the body rolls from side to side.
const STEPS := {
	Kind.PLAIN: [58.0, 7.0, 20.0, 0.05],
	Kind.HEAVY: [76.0, 10.0, 15.0, 0.13],
	Kind.SPRINGY: [92.0, 24.0, 34.0, 0.03],
	Kind.FLAPPING: [48.0, 5.0, 24.0, 0.1],
	Kind.LOW: [44.0, 4.0, 16.0, 0.03],
	Kind.CREEPING: [66.0, 2.0, 38.0, 0.08],
	Kind.FLOATING: [104.0, 10.0, 12.0, 0.06],
	Kind.LOOSE: [62.0, 13.0, 30.0, 0.17],
	Kind.PROUD: [70.0, 5.0, 30.0, 0.04],
	Kind.STIFF: [40.0, 6.0, 12.0, 0.2],
}
## Seconds that a habit takes.
const HABIT := 1.1

const FOOT_FAR := PetRig.FOOT_FAR
const HAND_FAR := PetRig.HAND_FAR
const FOOT_NEAR := PetRig.FOOT_NEAR
const HAND_NEAR := PetRig.HAND_NEAR


## The boxing stance. `still` is 1 while standing and 0 at full speed.
static func stand(kind: Kind, clock: float, still: float, pose: PetRig.Pose) -> void:
	match kind:
		Kind.HEAVY:
			# Breathes with the whole body and shifts its weight.
			var breath := sin(clock * 2.6)
			var shift := sin(clock * 1.3)
			pose.squash = 1.0 + 0.04 * breath * still
			pose.shift = Vector2(6.0 * shift, 3) * still
			pose.lean = 0.05 * shift * still
			pose.head = Vector2(2.0 * shift, 5.0 * breath + 3.0) * still
			pose.head_turn = -0.05 * shift * still
			pose.limbs[HAND_NEAR] = Vector2(-10, 10.0 - 5.0 * breath) * still + Vector2(-22, 14) * (1.0 - still)
			pose.limbs[HAND_FAR] = Vector2(10, 8.0 - 4.0 * breath) * still + Vector2(-2, 12) * (1.0 - still)
			pose.limbs[FOOT_NEAR] = Vector2(-9, 0) * still
			pose.limbs[FOOT_FAR] = Vector2(9, 0) * still
		Kind.SPRINGY:
			var up := absf(sin(clock * 5.4))
			var beat := sin(clock * 10.8)
			pose.shift = Vector2(0, -13.0 * up) * still
			pose.squash = 1.0 + (0.05 * up - 0.03) * still
			pose.head = Vector2(0, 3.0 * up) * still
			pose.limbs[FOOT_NEAR] = Vector2(-2, -10.0 * up) * still
			pose.limbs[FOOT_FAR] = Vector2(4, -6.0 * up) * still
			pose.limbs[HAND_NEAR] = Vector2(5.0 * beat, -6.0 * up) * still
			pose.limbs[HAND_FAR] = Vector2(-5.0 * beat, -8.0 * up) * still
		Kind.FLAPPING:
			# The head jumps from one spot to the next, as birds' heads do.
			var spot := floorf(clock * 1.7)
			var breath := sin(clock * 6.5)
			pose.head = Vector2(6.0 * sin(spot * 2.4), 3.0 * cos(spot * 4.1)) * still
			pose.head_turn = 0.13 * sin(spot * 5.3) * still
			pose.squash = 1.0 + 0.02 * breath * still
			var lift := maxf(0.0, sin(clock * 13.0)) * (1.0 - still)
			pose.limbs[HAND_NEAR] = Vector2(-52, 14.0 + 3.0 * breath) * still + Vector2(-66, 6.0 - 40.0 * lift) * (1.0 - still)
			pose.limbs[HAND_FAR] = Vector2(14, 10.0 + 3.0 * breath) * still + Vector2(20, 4.0 - 40.0 * lift) * (1.0 - still)
		Kind.LOW:
			var breath := sin(clock * 8.5)
			var hop := sin(clock * 4.2)
			pose.squash = 0.93 + 0.022 * breath * still
			pose.lean = 0.13
			pose.shift = Vector2(4.0 * hop * still - 2.0, 6)
			pose.head = Vector2(4, 4.0 + 2.0 * breath * still)
			pose.head_turn = -0.09
			pose.limbs[HAND_NEAR] = Vector2(6.0 + 3.0 * hop, 8.0 + 4.0 * breath) * still + Vector2(4, 20) * (1.0 - still)
			pose.limbs[HAND_FAR] = Vector2(3.0 * hop, 10.0 - 4.0 * breath) * still + Vector2(2, 22) * (1.0 - still)
			pose.limbs[FOOT_NEAR] = Vector2(-8, -5.0 * maxf(0.0, hop)) * still
			pose.limbs[FOOT_FAR] = Vector2(6, -5.0 * maxf(0.0, -hop)) * still
		Kind.CREEPING:
			# Hands up like claws, feeling the air one after the other.
			var slow := sin(clock * 2.1)
			pose.squash = 0.91 + 0.02 * slow
			pose.shift = Vector2(7.0 * slow * still, 7)
			pose.lean = 0.17 + 0.04 * slow
			pose.head = Vector2(8, 5.0 - 2.0 * slow)
			pose.head_turn = -0.12 + 0.04 * sin(clock * 1.3)
			pose.limbs[HAND_NEAR] = Vector2(26.0 + 9.0 * sin(clock * 3.4), -2.0 + 12.0 * sin(clock * 5.1))
			pose.limbs[HAND_FAR] = Vector2(20.0 - 9.0 * sin(clock * 3.4), -8.0 - 12.0 * sin(clock * 5.1))
			pose.limbs[FOOT_NEAR] = Vector2(-12, 0) * still
			pose.limbs[FOOT_FAR] = Vector2(10, 0) * still
		Kind.FLOATING:
			# As if standing in deep water.
			var drift := sin(clock * 1.7)
			var rise := sin(clock * 2.3)
			pose.shift = Vector2(5.0 * drift, -5.0 + 5.0 * rise)
			pose.lean = 0.05 * sin(clock * 1.7 - 0.9)
			pose.squash = 1.0 + 0.02 * rise
			pose.head = Vector2(3.0 * sin(clock * 1.7 - 1.4), 3.0 * sin(clock * 2.3 - 1.0))
			pose.head_turn = 0.05 * sin(clock * 1.7 - 1.8)
			pose.limbs[HAND_NEAR] = Vector2(-28.0 + 12.0 * sin(clock * 1.9), 2.0 + 14.0 * sin(clock * 2.3 - 1.6))
			pose.limbs[HAND_FAR] = Vector2(14.0 - 12.0 * sin(clock * 1.9), 2.0 - 14.0 * sin(clock * 2.3 - 1.6))
			pose.limbs[FOOT_NEAR] = Vector2(-4, minf(0.0, -4.0 + 5.0 * rise)) * still
			pose.tail = 0.24 * sin(clock * 1.9 - 1.2)
		Kind.LOOSE:
			# The head never quite follows, and one arm just hangs there.
			var roll := sin(clock * 2.9)
			pose.lean = 0.08 * roll * still
			pose.shift = Vector2(5.0 * roll, 0) * still
			pose.squash = 1.0 + 0.02 * sin(clock * 5.8) * still
			pose.head = Vector2(7.0 * sin(clock * 2.9 - 1.5), 2.0 + 3.0 * absf(roll))
			pose.head_turn = 0.17 * sin(clock * 2.9 - 1.9)
			pose.limbs[HAND_NEAR] = Vector2(-14.0 + 10.0 * sin(clock * 2.9 - 1.2), 36)
			pose.limbs[HAND_FAR] = Vector2(-4.0 * roll, -4.0 + 4.0 * roll)
		Kind.PROUD:
			# Chin up, hips from side to side, and the tail for all to see.
			var hip := sin(clock * 2.2)
			pose.shift = Vector2(6.0 * hip * still, -2)
			pose.lean = -0.07 - 0.05 * hip * still
			pose.squash = 1.03 + 0.015 * sin(clock * 4.4) * still
			pose.head = Vector2(-3.0 * hip * still, -2)
			pose.head_turn = -0.12 + 0.06 * hip * still
			pose.tail = 0.28 + 0.16 * sin(clock * 2.2 - 0.9)
			pose.limbs[HAND_NEAR] = Vector2(-22, 12.0 + 3.0 * hip) * still + Vector2(-14, 6) * (1.0 - still)
			pose.limbs[HAND_FAR] = Vector2(8.0 + 4.0 * hip, -10.0 - 5.0 * hip)
			pose.limbs[FOOT_NEAR] = Vector2(-4, 0) * still
			pose.limbs[FOOT_FAR] = Vector2(8, -6.0 * maxf(0.0, hip)) * still
		Kind.STIFF:
			# Like something standing on its edge.
			var tick := clampf(sin(clock * 3.6) * 2.2, -1.0, 1.0)
			pose.lean = 0.1 * tick * still
			pose.shift = Vector2(4.0 * tick, -3.0 * absf(tick)) * still
			pose.head_turn = -0.02 * tick
			pose.limbs[HAND_NEAR] = Vector2(-34, -6.0 - 6.0 * tick)
			pose.limbs[HAND_FAR] = Vector2(30, -6.0 + 6.0 * tick)
			pose.limbs[FOOT_NEAR] = Vector2(-6, -9.0 * maxf(0.0, tick)) * still
			pose.limbs[FOOT_FAR] = Vector2(6, -9.0 * maxf(0.0, -tick)) * still
		_:
			# Rocks from foot to foot with the fists up.
			var breath := sin(clock * 5.0)
			var rock := sin(clock * 2.5)
			pose.squash = 1.0 + breath * 0.022 * still
			pose.head = Vector2(0, breath * 2.4) * still
			pose.head_turn = rock * 0.025 * still
			pose.limbs[HAND_NEAR] = Vector2(rock * 2.0, breath * 3.0) * still
			pose.limbs[HAND_FAR] = Vector2(-rock * 2.0, -breath * 2.0) * still


## What it does now and then while it stands. `t` goes from 0 to 1.
static func fidget(kind: Kind, t: float, pose: PetRig.Pose) -> void:
	var on := smoothstep(0.0, 0.18, t) * (1.0 - smoothstep(0.8, 1.0, t))
	var turn := t * HABIT * TAU
	match kind:
		Kind.HEAVY:
			# Pounds one fist into the other hand, twice.
			var blow := absf(sin(turn * 1.0))
			pose.limbs[HAND_NEAR] = pose.limbs[HAND_NEAR].lerp(Vector2(34.0 - 46.0 * blow, -8.0 - 26.0 * blow), on)
			pose.limbs[HAND_FAR] = pose.limbs[HAND_FAR].lerp(Vector2(0, 2), on)
			pose.head += Vector2(4, 8.0 * (1.0 - blow)) * on
		Kind.SPRINGY:
			# Boxes its own shadow.
			var jab := sin(turn * 3.0)
			pose.limbs[HAND_NEAR] += Vector2(34.0 + 40.0 * jab, -12) * on
			pose.limbs[HAND_FAR] += Vector2(20.0 - 36.0 * jab, -8) * on
			pose.lean += 0.12 * on
		Kind.FLAPPING:
			# Shakes out its feathers.
			pose.squash += (0.07 + 0.03 * sin(turn * 9.0)) * on
			pose.head_turn = lerpf(pose.head_turn, 0.16 * sin(turn * 8.0), on)
			pose.limbs[HAND_NEAR] += Vector2(-34, -34.0 + 22.0 * sin(turn * 7.0)) * on
			pose.limbs[HAND_FAR] += Vector2(34, -30.0 + 22.0 * sin(turn * 7.0)) * on
			pose.tail += 0.2 * sin(turn * 9.0) * on
		Kind.LOW:
			# Scratches the ground, ready to go.
			var scratch := sin(turn * 3.0)
			pose.limbs[FOOT_NEAR] += Vector2(-20.0 + 20.0 * scratch, -7.0 - 7.0 * cos(turn * 3.0)) * on
			pose.lean += 0.12 * on
			pose.head += Vector2(4, 6) * on
			pose.tail += 0.3 * sin(turn * 6.0) * on
		Kind.CREEPING:
			# Rubs its hands.
			var rub := sin(turn * 4.0)
			pose.limbs[HAND_NEAR] = pose.limbs[HAND_NEAR].lerp(Vector2(30.0 + 7.0 * rub, 6.0 - 5.0 * rub), on)
			pose.limbs[HAND_FAR] = pose.limbs[HAND_FAR].lerp(Vector2(-2.0 - 7.0 * rub, 14.0 + 5.0 * rub), on)
			pose.head += Vector2(2, 5) * on
			pose.head_turn += 0.1 * on
		Kind.FLOATING:
			# Rolls over backwards a little, and comes back up.
			pose.lean -= 0.26 * sin(t * PI)
			pose.shift += Vector2(-4, -14) * sin(t * PI)
			pose.limbs[FOOT_FAR] += Vector2(22, -20) * sin(t * PI)
			pose.limbs[FOOT_NEAR] += Vector2(10, -12) * sin(t * PI)
		Kind.LOOSE:
			# The head slips off to one side. Back it goes.
			var slip := smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(0.62, 0.7, t))
			pose.head += Vector2(-16, 10) * slip
			pose.head_turn -= 0.5 * slip
			pose.limbs[HAND_FAR] += Vector2(-20, -34) * smoothstep(0.4, 0.62, t) * (1.0 - smoothstep(0.75, 1.0, t))
		Kind.PROUD:
			# Looks over its shoulder and shakes the tail at the rival.
			pose.head_turn -= 0.16 * on
			pose.tail += (0.3 + 0.26 * sin(turn * 5.0)) * on
			pose.lean -= 0.08 * on
			pose.limbs[HAND_FAR] += Vector2(-16, -22) * on
		Kind.STIFF:
			# Checks that nothing has crumbled off.
			pose.head_turn += 0.3 * on
			pose.head += Vector2(2, 4) * on
			pose.limbs[HAND_NEAR] = pose.limbs[HAND_NEAR].lerp(Vector2(14, 16.0 + 6.0 * sin(turn * 4.0)), on)
		_:
			# Looks round, and waves the rival over.
			pose.head_turn -= 0.1 * on
			pose.limbs[HAND_FAR] += Vector2(30.0 + 9.0 * sin(turn * 3.0), -4.0 - 9.0 * sin(turn * 3.0)) * on


## `way` is 1 towards the rival and -1 away from it, and `beat` counts steps.
static func dash(kind: Kind, way: float, beat: float, clock: float, pose: PetRig.Pose) -> void:
	var forward := way > 0.0
	var gallop := sin(beat * TAU)
	match kind:
		Kind.HEAVY:
			# Shoulder first, like a wardrobe down the stairs.
			pose.lean = 0.46 if forward else -0.2
			pose.shift = Vector2(8.0 * way, 8)
			pose.head = Vector2(6, 10)
			pose.limbs[HAND_NEAR] = Vector2(20, 10) if forward else Vector2(26, 0)
			pose.limbs[HAND_FAR] = Vector2(-40, 20) if forward else Vector2(12, 4)
		Kind.SPRINGY:
			pose.lean = 0.24 if forward else -0.3
			pose.shift = Vector2(4.0 * way, -8)
			pose.squash = 1.06
			pose.limbs[HAND_NEAR] = Vector2(-46.0 + 30.0 * gallop, -26)
			pose.limbs[HAND_FAR] = Vector2(-6.0 - 30.0 * gallop, -22)
		Kind.FLAPPING:
			# Half running, half flying.
			var beat_down := sin(clock * 34.0)
			pose.lean = 0.42 if forward else -0.36
			pose.shift = Vector2(4.0 * way, -12)
			pose.gait = 0.8
			pose.head = Vector2(12.0 * way, 2)
			pose.limbs[HAND_NEAR] = Vector2(-72, -34.0 + 52.0 * beat_down)
			pose.limbs[HAND_FAR] = Vector2(30, -34.0 + 52.0 * beat_down)
		Kind.LOW:
			pose.gait = 1.5
			if forward:
				# On all fours.
				pose.lean = 0.74 + 0.1 * gallop
				pose.shift = Vector2(2, 8.0 - 6.0 * absf(gallop))
				pose.head_turn = -0.42
				pose.head = Vector2(12, 14)
				pose.limbs[HAND_NEAR] = Vector2(-14.0 + 40.0 * gallop, 36.0 - 14.0 * maxf(0.0, cos(beat * TAU)))
				pose.limbs[HAND_FAR] = Vector2(-26.0 + 40.0 * gallop, 26.0 - 14.0 * maxf(0.0, cos(beat * TAU)))
				pose.tail = -0.5
				return
			pose.lean = -0.1
			pose.shift = Vector2(-6, 12)
			pose.limbs[HAND_NEAR] = Vector2(18, 24)
			pose.limbs[HAND_FAR] = Vector2(14, 28)
		Kind.CREEPING:
			# Everything skitters.
			pose.gait = 1.6
			pose.lean = 0.36 if forward else -0.06
			pose.shift = Vector2(6.0 * way, 14)
			pose.squash = 0.86
			pose.head = Vector2(10, 4)
			pose.limbs[HAND_NEAR] = Vector2(34.0 + 30.0 * sin(clock * 38.0), 20.0 + 16.0 * cos(clock * 38.0))
			pose.limbs[HAND_FAR] = Vector2(26.0 - 30.0 * sin(clock * 38.0), 12.0 - 16.0 * cos(clock * 38.0))
		Kind.FLOATING:
			# Stretched out, feet and all.
			pose.gait = 0.15
			pose.lean = 0.62 if forward else -0.5
			pose.shift = Vector2(6.0 * way, -16)
			pose.squash = 1.05
			pose.limbs[HAND_NEAR] = Vector2(-86.0 * way, 6)
			pose.limbs[HAND_FAR] = Vector2(-80.0 * way, 18)
			pose.limbs[FOOT_NEAR] = Vector2(-34.0 * way, -16)
			pose.limbs[FOOT_FAR] = Vector2(-46.0 * way, -24)
		Kind.LOOSE:
			# Arms in the air. The head comes later.
			pose.lean = 0.22 if forward else -0.3
			pose.shift = Vector2(6.0 * way, 2)
			pose.head = Vector2(-14.0 * way, 4)
			pose.head_turn = -0.26 * way
			pose.limbs[HAND_NEAR] = Vector2(-66, -66.0 + 26.0 * sin(clock * 27.0))
			pose.limbs[HAND_FAR] = Vector2(-30, -84.0 - 26.0 * sin(clock * 27.0))
			return
		Kind.PROUD:
			# In a hurry, but not to be seen in one.
			pose.lean = 0.2 if forward else -0.3
			pose.shift = Vector2(5.0 * way, -4)
			pose.tail = 0.5
			pose.limbs[HAND_NEAR] = Vector2(-56, -10)
			pose.limbs[HAND_FAR] = Vector2(6, -34)
		Kind.STIFF:
			# Tips from edge to edge. Nothing bends.
			pose.gait = 1.6
			pose.lean = (0.2 if forward else -0.2) + 0.12 * gallop
			pose.shift = Vector2(5.0 * way, -7.0 * absf(gallop))
			pose.limbs[HAND_NEAR] = Vector2(-52, -26)
			pose.limbs[HAND_FAR] = Vector2(46, -26)
		_:
			pose.lean = 0.34 if forward else -0.26
			pose.shift = Vector2(6 if forward else -4, 5)
			# Arms trail behind the rush.
			pose.limbs[HAND_NEAR] = Vector2(-66, 4) if forward else Vector2(22, -6)
			pose.limbs[HAND_FAR] = Vector2(-74, 14) if forward else Vector2(18, 0)
	pose.head_turn = -pose.lean * 0.42


## In the air. `rise` is 1 when leaving the ground and -1 when about to land.
static func hop(kind: Kind, rise: float, clock: float, pose: PetRig.Pose) -> void:
	var tuck := 1.0 - absf(rise)
	pose.lean = 0.12 * rise
	pose.squash = 1.0 + 0.13 * absf(rise) - 0.06 * tuck
	pose.tail = 0.4 * rise
	# Legs trail on the way up, tuck at the top and reach for the ground.
	pose.limbs[FOOT_NEAR] = Vector2(-20.0 * rise, -4.0 - 26.0 * tuck)
	pose.limbs[FOOT_FAR] = Vector2(-10.0 * rise, -12.0 - 24.0 * tuck)
	pose.limbs[HAND_NEAR] = Vector2(-54, -26.0 + 26.0 * rise)
	pose.limbs[HAND_FAR] = Vector2(24, -22.0 + 22.0 * rise)
	match kind:
		Kind.HEAVY:
			# Hardly believes it either.
			pose.squash = 1.0 + 0.07 * absf(rise)
			pose.limbs[HAND_NEAR] = Vector2(-70, -40.0 + 34.0 * rise)
			pose.limbs[HAND_FAR] = Vector2(44, -40.0 + 34.0 * rise)
			pose.limbs[FOOT_NEAR] = Vector2(-16, -8.0 * tuck)
			pose.limbs[FOOT_FAR] = Vector2(18, -12.0 * tuck)
			pose.head = Vector2(0, 8.0 * rise)
			pose.lean = -0.26 - 0.12 * tuck
		Kind.SPRINGY:
			pose.squash = 1.0 + 0.18 * absf(rise) - 0.12 * tuck
			pose.lean = 0.2 * rise
			pose.limbs[FOOT_NEAR] = Vector2(-30.0 * rise + 14.0 * tuck, -6.0 - 40.0 * tuck)
			pose.limbs[FOOT_FAR] = Vector2(-18.0 * rise + 18.0 * tuck, -12.0 - 38.0 * tuck)
			pose.limbs[HAND_NEAR] = Vector2(-10, -60.0 * maxf(0.0, rise) + 14.0 * tuck)
			pose.limbs[HAND_FAR] = Vector2(4, -64.0 * maxf(0.0, rise) + 12.0 * tuck)
		Kind.FLAPPING:
			var wings := sin(clock * 26.0)
			pose.limbs[HAND_NEAR] = Vector2(-92, -30.0 + 92.0 * wings)
			pose.limbs[HAND_FAR] = Vector2(66, -30.0 + 92.0 * wings)
			pose.limbs[FOOT_NEAR] = Vector2(-22, -12)
			pose.limbs[FOOT_FAR] = Vector2(-16, -18)
			pose.shift = Vector2(0, -9.0 * wings)
		Kind.LOW:
			# A long leap, stretched out.
			pose.lean = 0.5 + 0.2 * -rise
			pose.head_turn = -0.36 + 0.1 * rise
			pose.limbs[HAND_NEAR] = Vector2(26, -18.0 + 26.0 * -rise)
			pose.limbs[HAND_FAR] = Vector2(16, -26.0 + 26.0 * -rise)
			pose.limbs[FOOT_NEAR] = Vector2(-30, -10.0 - 12.0 * tuck)
			pose.limbs[FOOT_FAR] = Vector2(-34, -14.0 - 12.0 * tuck)
		Kind.CREEPING:
			# All limbs out, like something dropping off the ceiling.
			pose.lean = 0.42
			pose.head_turn = -0.3
			pose.squash = 0.94 + 0.08 * absf(rise)
			pose.limbs[HAND_NEAR] = Vector2(-60, -52.0 + 8.0 * sin(clock * 30.0))
			pose.limbs[HAND_FAR] = Vector2(52, -52.0 - 8.0 * sin(clock * 30.0))
			pose.limbs[FOOT_NEAR] = Vector2(-28, -18)
			pose.limbs[FOOT_FAR] = Vector2(28, -20)
		Kind.FLOATING:
			# Lies back and lets itself be carried.
			pose.lean = -0.62 - 0.1 * rise
			pose.squash = 1.02
			pose.head_turn = 0.2
			pose.limbs[HAND_NEAR] = Vector2(-58, -10.0 + 40.0 * rise)
			pose.limbs[HAND_FAR] = Vector2(40, -10.0 + 40.0 * rise)
			pose.limbs[FOOT_NEAR] = Vector2(26, -26.0 + 10.0 * sin(clock * 5.0))
			pose.limbs[FOOT_FAR] = Vector2(30, -36.0 - 10.0 * sin(clock * 5.0))
			pose.tail = 0.5 * rise
		Kind.LOOSE:
			pose.head = Vector2(0, 14.0 * rise)
			pose.head_turn = 0.22 * sin(clock * 11.0)
			pose.limbs[HAND_NEAR] = Vector2(-60, -30.0 + 70.0 * rise)
			pose.limbs[HAND_FAR] = Vector2(40, -40.0 + 70.0 * rise)
			pose.limbs[FOOT_NEAR] = Vector2(-18, -8.0 - 16.0 * absf(sin(clock * 13.0)))
			pose.limbs[FOOT_FAR] = Vector2(16, -8.0 - 16.0 * absf(cos(clock * 13.0)))
		Kind.PROUD:
			pose.lean = -0.14 - 0.08 * rise
			pose.tail = 0.6
			pose.head_turn = -0.14
			pose.limbs[HAND_NEAR] = Vector2(-62, -20.0 + 20.0 * rise)
			pose.limbs[HAND_FAR] = Vector2(30, -52)
			pose.limbs[FOOT_FAR] = Vector2(20, -20.0 * tuck)
		Kind.STIFF:
			# A whole star of cookie, tipping over in the air.
			pose.lean = -0.3 * rise
			pose.squash = 1.0
			pose.limbs[HAND_NEAR] = Vector2(-66, -40)
			pose.limbs[HAND_FAR] = Vector2(54, -40)
			pose.limbs[FOOT_NEAR] = Vector2(-22, -6)
			pose.limbs[FOOT_FAR] = Vector2(22, -6)
