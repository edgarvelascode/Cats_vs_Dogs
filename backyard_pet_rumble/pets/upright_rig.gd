class_name UprightRig
extends PetRig
## A pet on two legs. Feet are placed first: on the ground while standing, or
## through a run that covers exactly the distance moved. The body, head and tail
## follow, and the hands hold a boxing stance or go out towards the rival in an
## attack. Arms and legs then bend to join everything up.

## Hovers over the ground, for pets without feet.
@export var floats := false
## Another tail for attacks, and where its joint is.
@export var tail_attack: Texture2D
@export var tail_attack_offset := Vector2.ZERO

## Where each piece of a pet that falls apart ends up, and how far it turns.
const PIECES := {
	"Head": [Vector2(52, 96), 1.9], "Body": [Vector2(-6, 44), 1.35], "Tail": [Vector2(-74, 34), -1.2],
	"ArmNear": [Vector2(64, 58), 0.9], "ArmFar": [Vector2(-92, 62), -1.0],
	"LegNear": [Vector2(-48, -2), -0.5], "LegFar": [Vector2(84, -4), 0.6],
}

@onready var _body: Sprite2D = $Parts/Body
@onready var _head: Sprite2D = $Parts/Head
@onready var _tail: Sprite2D = $Parts/Tail
@onready var _limbs: Array[PetLimb] = [
	$Parts/LegFar, $Parts/ArmFar, $Parts/LegNear, $Parts/ArmNear,
]
@onready var _body_home := _body.position
@onready var _head_home := _head.position
@onready var _tail_home := _tail.position
## How much longer the tail looks while the pet has its back turned.
var _tail_growth := 0.3

@onready var _tail_calm := _tail.texture
@onready var _tail_calm_offset := _tail.offset


func _hop_pose(fighter: Fighter, pose: Pose) -> float:
	# 1 when leaving the ground, -1 when about to land.
	var rise := clampf(fighter.climb() / 2.2, -1.0, 1.0)
	Manner.hop(manner, rise, _clock, pose)
	_show_face(head_calm)
	if fighter.air_move:
		_show_face(head_attack)
		if fighter.air_frames > 0:
			_windup_pose(fighter.air_move.motion, 1.0, pose)
			Signature.windup(fighter, fighter.air_move, 1.0, _clock, pose)
		elif fighter.air_frames > -10:
			_strike_pose(fighter.air_move.motion, 1.0, pose)
			Signature.strike(fighter, fighter.air_move, 1.0, _clock, pose)
		return 45.0
	return 24.0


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
			# Draws the claws far back, close to the ground.
			pose.shift = Vector2(-22, 12) * pull
			pose.lean = 0.12 * pull
			pose.squash = 1.0 - 0.08 * pull
			pose.head_turn = 0.1 * pull
			pose.limbs[HAND_NEAR] = Vector2(-122, -10) * pull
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
		MoveData.Motion.KICK:
			# Sits back on one leg and draws the other knee up.
			pose.shift = Vector2(-16, 4) * pull
			pose.lean = -0.3 * pull
			pose.limbs[FOOT_FAR] = Vector2(-6, -40) * pull
			pose.limbs[HAND_NEAR] = Vector2(-20, -6) * pull
			pose.limbs[HAND_FAR] = Vector2(-10, -6) * pull
		MoveData.Motion.ROLL:
			_curl(pull, pose)
			pose.shift = Vector2(-14, 18) * pull
		MoveData.Motion.TAIL:
			pose.shift = Vector2(-10, 6) * pull
			pose.lean = 0.12 * pull
			pose.squash = 1.0 - 0.1 * pull
			pose.tail = 0.5 * pull
			pose.limbs[HAND_NEAR] = Vector2(26, -10) * pull
		MoveData.Motion.FLOP:
			pose.shift = Vector2(-10, 18) * pull
			pose.squash = 1.0 - 0.24 * pull
			pose.limbs[HAND_NEAR] = Vector2(-58, -40) * pull
			pose.limbs[HAND_FAR] = Vector2(30, -40) * pull
		MoveData.Motion.TUCK:
			_curl(pull * 0.7, pose)
		MoveData.Motion.SMASH:
			# Both fists go up behind the head.
			pose.shift = Vector2(-12, -10) * pull
			pose.lean = -0.34 * pull
			pose.squash = 1.0 + 0.1 * pull
			pose.head_turn = -0.14 * pull
			pose.limbs[HAND_NEAR] = Vector2(-96, -112) * pull
			pose.limbs[HAND_FAR] = Vector2(-104, -118) * pull
			pose.limbs[FOOT_FAR] = Vector2(14, -20) * pull
		MoveData.Motion.WING:
			# Turns away with both wings spread.
			pose.shift = Vector2(-16, -4) * pull
			pose.lean = -0.24 * pull
			pose.squash = 1.0 + 0.06 * pull
			pose.head_turn = 0.16 * pull
			pose.limbs[HAND_NEAR] = Vector2(-100, -66) * pull
			pose.limbs[HAND_FAR] = Vector2(-84, -88) * pull
			pose.tail = 0.4 * pull
			pose.open = pull
		MoveData.Motion.UPPERCUT:
			# Down low, with the fist almost on the ground.
			pose.shift = Vector2(-14, 20) * pull
			pose.squash = 1.0 - 0.17 * pull
			pose.lean = 0.2 * pull
			pose.head_turn = 0.12 * pull
			pose.limbs[HAND_NEAR] = Vector2(-52, 44) * pull
			pose.limbs[HAND_FAR] = Vector2(14, -14) * pull
			pose.limbs[FOOT_NEAR] = Vector2(-16, 0) * pull
		MoveData.Motion.WHIRL:
			# Turns its back, and comes round with the blow.
			pose.shift = Vector2(-12, 8) * pull
			pose.lean = -0.16 * pull
			pose.squash = 1.0 - 0.08 * pull
			pose.flip = smoothstep(0.1, 0.6, ready)
			pose.head_turn = 0.2 * pull
			pose.limbs[HAND_NEAR] = Vector2(-92, -14) * pull
			pose.limbs[HAND_FAR] = Vector2(-60, -6) * pull
			pose.open = pull
		MoveData.Motion.BELLY:
			# Draws the belly in first.
			pose.shift = Vector2(-26, 6) * pull
			pose.lean = 0.24 * pull
			pose.squash = 1.0 - 0.12 * pull
			pose.head_turn = -0.12 * pull
			pose.limbs[HAND_NEAR] = Vector2(-24, -40) * pull
			pose.limbs[HAND_FAR] = Vector2(30, -40) * pull
			pose.limbs[FOOT_NEAR] = Vector2(-20, 0) * pull
		MoveData.Motion.HORN:
			# Head down, scraping the ground with one foot.
			pose.shift = Vector2(-20, 12) * pull
			pose.lean = 0.3 * pull
			pose.squash = 1.0 - 0.1 * pull
			pose.head = Vector2(10, 22) * pull
			pose.head_turn = 0.42 * pull
			pose.limbs[HAND_NEAR] = Vector2(-60, 6) * pull
			pose.limbs[HAND_FAR] = Vector2(-44, 12) * pull
			pose.limbs[FOOT_NEAR] = Vector2(-22.0 + 8.0 * sin(_clock * 30.0), -6) * pull
		MoveData.Motion.SHELL:
			# Pulls everything in and turns its back.
			pose.shift = Vector2(-22, 10) * pull
			pose.squash = 1.0 - 0.12 * pull
			pose.head = Vector2(-6, 20) * pull
			pose.flip = smoothstep(0.3, 0.8, ready)
			pose.limbs[HAND_NEAR] = Vector2(-10, 14) * pull
			pose.limbs[HAND_FAR] = Vector2(-10, 18) * pull
		MoveData.Motion.CHOMP:
			# The head goes up, and up.
			pose.shift = Vector2(-16, -4) * pull
			pose.lean = -0.36 * pull
			pose.squash = 1.0 + 0.1 * pull
			pose.head = Vector2(-10, -24) * pull
			pose.head_turn = -0.4 * pull
			pose.limbs[HAND_NEAR] = Vector2(-10, -14) * pull
			pose.limbs[HAND_FAR] = Vector2(8, -18) * pull
			pose.limbs[FOOT_FAR] = Vector2(12, -18) * pull
		MoveData.Motion.SPIKES:
			# Crouches and turns its back, spines up.
			pose.shift = Vector2(-20, 14) * pull
			pose.squash = 1.0 - 0.16 * pull
			pose.lean = 0.1 * pull
			pose.head = Vector2(0, 12) * pull
			pose.flip = smoothstep(0.3, 0.8, ready)
			pose.limbs[HAND_NEAR] = Vector2(20, -6) * pull
			pose.limbs[HAND_FAR] = Vector2(14, -4) * pull
		MoveData.Motion.PECK:
			# The head goes up and back, with the wings out.
			pose.lean = -0.16 * pull
			pose.shift = Vector2(-10, 2) * pull
			pose.head = Vector2(-20, -16) * pull
			pose.head_turn = -0.34 * pull
			pose.limbs[HAND_NEAR] = Vector2(-60, -30) * pull
			pose.limbs[HAND_FAR] = Vector2(-44, -34) * pull
		MoveData.Motion.SHOVE:
			# Both hands to the chest, and all the weight on the back foot.
			pose.shift = Vector2(-18, 6) * pull
			pose.lean = -0.2 * pull
			pose.squash = 1.0 - 0.07 * pull
			pose.limbs[HAND_NEAR] = Vector2(6, -34) * pull
			pose.limbs[HAND_FAR] = Vector2(-6, -36) * pull
			pose.open = pull
		MoveData.Motion.SCOOP:
			# The paw hangs low behind.
			pose.shift = Vector2(-10, 12) * pull
			pose.lean = 0.2 * pull
			pose.squash = 1.0 - 0.1 * pull
			pose.head_turn = 0.12 * pull
			pose.limbs[HAND_NEAR] = Vector2(-76, 22) * pull
			pose.limbs[HAND_FAR] = Vector2(20, -20) * pull
			pose.open = pull
		MoveData.Motion.JAB:
			# The fist only goes back to the shoulder.
			pose.lean = -0.08 * pull
			pose.shift = Vector2(-6, 2) * pull
			pose.limbs[HAND_NEAR] = Vector2(-24, -22) * pull
			pose.limbs[HAND_FAR] = Vector2(4, -20) * pull
			pose.limbs[FOOT_FAR] = Vector2(4, -10) * pull
		MoveData.Motion.STOMP:
			# Rears up.
			pose.lean = -0.24 * pull
			pose.shift = Vector2(-8, -6) * pull
			pose.squash = 1.0 + 0.05 * pull
			pose.head_turn = -0.12 * pull
			pose.limbs[HAND_NEAR] = Vector2(10, -88) * pull
			pose.limbs[HAND_FAR] = Vector2(14, -60) * pull


func _strike_pose(motion: MoveData.Motion, hold: float, pose: Pose) -> void:
	_tail_growth = 0.45 if motion == MoveData.Motion.TAIL else 0.3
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
		MoveData.Motion.POUNCE:
			# Lands on the rival with both paws.
			pose.shift = Vector2(34, -14) * hold
			pose.lean = 0.6 * hold
			pose.head_turn = -0.35 * hold
			pose.limbs[HAND_NEAR] = Vector2(118, -18) * hold
			pose.limbs[HAND_FAR] = Vector2(92, -36) * hold
			pose.limbs[FOOT_NEAR] = Vector2(-40, -20) * hold
			pose.limbs[FOOT_FAR] = Vector2(-46, -8) * hold
			pose.tail = -0.4 * hold
			pose.open = hold
		MoveData.Motion.CHARGE:
			# Runs its head into the rival's belly.
			pose.shift = Vector2(34, 4) * hold
			pose.lean = 0.6 * hold
			pose.head = Vector2(16, 8) * hold
			pose.limbs[HAND_NEAR] = Vector2(-92, -8) * hold
			pose.limbs[HAND_FAR] = Vector2(-90, 4) * hold
			pose.limbs[FOOT_FAR] = Vector2(40, 0) * hold
			pose.limbs[FOOT_NEAR] = Vector2(-18, 0) * hold
			pose.tail = -0.4 * hold
		MoveData.Motion.FLURRY:
			pose.shift = Vector2(16, 0) * hold
			pose.lean = 0.2 * hold
			pose.limbs[HAND_NEAR] = Vector2(120, -22) * hold
			pose.limbs[HAND_FAR] = Vector2(40, 0) * hold
			pose.limbs[FOOT_FAR] = Vector2(20, 0) * hold
			pose.open = hold
		MoveData.Motion.KICK:
			pose.shift = Vector2(20, -8) * hold
			pose.lean = -0.5 * hold
			pose.head_turn = 0.2 * hold
			pose.limbs[FOOT_FAR] = Vector2(78, -56) * hold
			pose.limbs[FOOT_NEAR] = Vector2(66, -30) * hold
			pose.limbs[HAND_NEAR] = Vector2(-50, 0) * hold
			pose.limbs[HAND_FAR] = Vector2(-40, 0) * hold
		MoveData.Motion.ROLL:
			# Still a ball as it hits. It unrolls afterwards.
			_curl(hold, pose)
			pose.shift = Vector2(42, -8) * hold
			pose.limbs[FOOT_NEAR] = Vector2(10, -16) * hold
			pose.limbs[FOOT_FAR] = Vector2(-10, -16) * hold
			_spin = lerpf(TAU, 0.9, hold)
			_lift = 26.0 * absf(sin(_spin * 0.5))
		MoveData.Motion.TAIL:
			# Spins round so the tail does the hitting.
			pose.shift = Vector2(30, 2) * hold
			pose.flip = hold
			pose.lean = 0.2 * hold
			pose.head_turn = -0.1 * hold
			pose.tail = -0.5 * hold
			pose.limbs[HAND_NEAR] = Vector2(-10, -16) * hold
		MoveData.Motion.FLOP:
			# Flat on its belly.
			pose.shift = Vector2(20, 22) * hold
			pose.lean = 1.25 * hold
			pose.head = Vector2(0, -8) * hold
			pose.head_turn = -0.55 * hold
			pose.limbs[HAND_NEAR] = Vector2(60, 20) * hold
			pose.limbs[HAND_FAR] = Vector2(52, 24) * hold
			pose.limbs[FOOT_NEAR] = Vector2(-40, -6) * hold
			pose.limbs[FOOT_FAR] = Vector2(-52, -4) * hold
		MoveData.Motion.TUCK:
			_curl(1.0 if hold > 0.05 else 0.0, pose)
		MoveData.Motion.SMASH:
			# Down on the rival's head, and nearly over it.
			pose.shift = Vector2(30, 12) * hold
			pose.lean = 0.56 * hold
			pose.squash = 1.0 - 0.13 * hold
			pose.head = Vector2(8, 8) * hold
			pose.head_turn = -0.16 * hold
			pose.limbs[HAND_NEAR] = Vector2(112, 26) * hold
			pose.limbs[HAND_FAR] = Vector2(84, 32) * hold
			pose.limbs[FOOT_FAR] = Vector2(38, 0) * hold
			pose.limbs[FOOT_NEAR] = Vector2(-20, -12) * hold
		MoveData.Motion.WING:
			# Both wings clap shut on the rival.
			pose.shift = Vector2(28, -12) * hold
			pose.lean = 0.3 * hold
			pose.head_turn = -0.2 * hold
			pose.limbs[HAND_NEAR] = Vector2(132, 18) * hold
			pose.limbs[HAND_FAR] = Vector2(104, -44) * hold
			pose.limbs[FOOT_FAR] = Vector2(10, -18) * hold
			pose.limbs[FOOT_NEAR] = Vector2(-20, -8) * hold
			pose.tail = -0.5 * hold
			pose.open = hold
		MoveData.Motion.UPPERCUT:
			# Up through the chin and off the ground.
			pose.shift = Vector2(32, -30) * hold
			pose.lean = -0.2 * hold
			pose.squash = 1.0 + 0.16 * hold
			pose.head_turn = -0.26 * hold
			pose.limbs[HAND_NEAR] = Vector2(98, -94) * hold
			pose.limbs[HAND_FAR] = Vector2(-52, 30) * hold
			pose.limbs[FOOT_FAR] = Vector2(26, -34) * hold
			pose.limbs[FOOT_NEAR] = Vector2(4, -12) * hold
		MoveData.Motion.WHIRL:
			# A whole turn, with both arms flying out.
			pose.shift = Vector2(24, 0) * hold
			pose.lean = 0.12 * hold
			pose.head_turn = -0.22 * hold
			pose.limbs[HAND_NEAR] = Vector2(138, 12) * hold
			pose.limbs[HAND_FAR] = Vector2(-108, -4) * hold
			pose.limbs[FOOT_FAR] = Vector2(30, 0) * hold
			pose.limbs[FOOT_NEAR] = Vector2(-26, 0) * hold
			pose.open = hold
		MoveData.Motion.BELLY:
			# Belly first, with everything else left behind.
			pose.shift = Vector2(84, -10) * hold
			pose.lean = -0.55 * hold
			pose.squash = 1.0 + 0.08 * hold
			pose.head = Vector2(-20, 6) * hold
			pose.head_turn = 0.1 * hold
			pose.limbs[HAND_NEAR] = Vector2(-10, 30) * hold
			pose.limbs[HAND_FAR] = Vector2(-92, -34) * hold
			pose.belly = hold
			pose.limbs[FOOT_FAR] = Vector2(34, 0) * hold
			pose.limbs[FOOT_NEAR] = Vector2(4, 0) * hold
		MoveData.Motion.HORN:
			# Hooks upwards.
			pose.shift = Vector2(36, -10) * hold
			pose.lean = 0.42 * hold
			pose.squash = 1.0 + 0.08 * hold
			pose.head = Vector2(22, -4) * hold
			pose.head_turn = -0.4 * hold
			pose.limbs[HAND_NEAR] = Vector2(-80, 6) * hold
			pose.limbs[HAND_FAR] = Vector2(-70, 14) * hold
			pose.limbs[FOOT_FAR] = Vector2(40, 0) * hold
			pose.limbs[FOOT_NEAR] = Vector2(-22, -8) * hold
		MoveData.Motion.SHELL:
			# Backs into the rival.
			pose.shift = Vector2(48, 2) * hold
			pose.flip = hold
			pose.lean = -0.3 * hold
			pose.squash = 1.0 - 0.06 * hold
			pose.head = Vector2(-4, 18) * hold
			pose.limbs[HAND_NEAR] = Vector2(-8, 10) * hold
			pose.limbs[HAND_FAR] = Vector2(-8, 14) * hold
		MoveData.Motion.CHOMP:
			# And down it comes.
			pose.shift = Vector2(26, 10) * hold
			pose.lean = 0.5 * hold
			pose.squash = 1.0 - 0.12 * hold
			pose.head = Vector2(34, 14) * hold
			pose.head_turn = 0.18 * hold
			pose.limbs[HAND_NEAR] = Vector2(-20, 6) * hold
			pose.limbs[HAND_FAR] = Vector2(-20, 10) * hold
			pose.limbs[FOOT_FAR] = Vector2(38, 0) * hold
			pose.limbs[FOOT_NEAR] = Vector2(-18, -10) * hold
			pose.tail = 0.4 * hold
		MoveData.Motion.SPIKES:
			# Throws its back at the rival.
			pose.shift = Vector2(50, -4) * hold
			pose.flip = hold
			pose.lean = -0.35 * hold
			pose.squash = 1.0 - 0.1 * hold
			pose.head = Vector2(0, 10) * hold
			pose.limbs[HAND_NEAR] = Vector2(30, -10) * hold
			pose.limbs[HAND_FAR] = Vector2(24, -8) * hold
			pose.limbs[FOOT_NEAR] = Vector2(-8, -14) * hold
		MoveData.Motion.PECK:
			# Beak first and down.
			pose.shift = Vector2(28, 4) * hold
			pose.lean = 0.36 * hold
			pose.head = Vector2(34, 14) * hold
			pose.head_turn = 0.3 * hold
			pose.limbs[HAND_NEAR] = Vector2(-78, -40) * hold
			pose.limbs[HAND_FAR] = Vector2(-66, -48) * hold
			pose.limbs[FOOT_FAR] = Vector2(24, 0) * hold
		MoveData.Motion.SHOVE:
			# Out of the way!
			pose.shift = Vector2(34, 2) * hold
			pose.lean = 0.3 * hold
			pose.head_turn = -0.14 * hold
			pose.limbs[HAND_NEAR] = Vector2(104, -22) * hold
			pose.limbs[HAND_FAR] = Vector2(96, -46) * hold
			pose.limbs[FOOT_FAR] = Vector2(30, 0) * hold
			pose.limbs[FOOT_NEAR] = Vector2(-18, 0) * hold
			pose.open = hold
		MoveData.Motion.SCOOP:
			# Up from below, right under the chin.
			pose.shift = Vector2(18, -8) * hold
			pose.lean = -0.14 * hold
			pose.squash = 1.0 + 0.06 * hold
			pose.head_turn = -0.12 * hold
			pose.limbs[HAND_NEAR] = Vector2(98, -84) * hold
			pose.limbs[HAND_FAR] = Vector2(-30, 8) * hold
			pose.limbs[FOOT_FAR] = Vector2(22, 0) * hold
			pose.open = hold
		MoveData.Motion.JAB:
			# Straight from the shoulder.
			pose.shift = Vector2(18, 0) * hold
			pose.lean = 0.16 * hold
			pose.limbs[HAND_NEAR] = Vector2(128, -34) * hold
			pose.limbs[HAND_FAR] = Vector2(-14, -18) * hold
			pose.limbs[FOOT_FAR] = Vector2(26, 0) * hold
		MoveData.Motion.STOMP:
			# Both front hoofs come down.
			pose.shift = Vector2(20, 4) * hold
			pose.lean = 0.32 * hold
			pose.squash = 1.0 - 0.06 * hold
			pose.limbs[HAND_NEAR] = Vector2(110, 18) * hold
			pose.limbs[HAND_FAR] = Vector2(92, -6) * hold
			pose.limbs[FOOT_FAR] = Vector2(24, 0) * hold


## Pulls the head and limbs in, like a ball or a turtle in its shell.
func _curl(share: float, pose: Pose) -> void:
	pose.squash = 1.0 - 0.2 * share
	pose.head = Vector2(0, 34) * share
	pose.shift = Vector2(0, 14) * share
	pose.limbs[HAND_NEAR] = Vector2(-10, 16) * share
	pose.limbs[HAND_FAR] = Vector2(-10, 20) * share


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
		MoveData.Motion.ROLL:
			_curl(1.0, pose)
			pose.shift = Vector2(0, 6)
			pose.limbs[FOOT_NEAR] = Vector2(10, -16)
			pose.limbs[FOOT_FAR] = Vector2(-10, -16)
			_spin = fmod(_clock * 21.0, TAU)
			# Its middle is lower when it stands on its head.
			_lift = 26.0 * absf(sin(_spin * 0.5))
		MoveData.Motion.FLOP:
			var slope := clampf(fighter.flight(), -1.0, 1.0)
			pose.lean = 0.9 - 0.6 * slope
			pose.head_turn = -0.4
			pose.limbs[HAND_NEAR] = Vector2(30, -80)
			pose.limbs[HAND_FAR] = Vector2(40, -70)
			pose.limbs[FOOT_NEAR] = Vector2(-44, -30)
			pose.limbs[FOOT_FAR] = Vector2(-50, -20)
		MoveData.Motion.KICK:
			# Both feet first.
			pose.lean = -0.7
			pose.head_turn = 0.3
			pose.limbs[FOOT_NEAR] = Vector2(78, -52)
			pose.limbs[FOOT_FAR] = Vector2(56, -66)
			pose.limbs[HAND_NEAR] = Vector2(-60, -10)
			pose.limbs[HAND_FAR] = Vector2(-20, -30)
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


func _show_face(usual: Texture2D) -> void:
	_head.texture = _face_to_show(usual)
	if tail_attack:
		var is_out := usual == head_attack
		_tail.texture = tail_attack if is_out else _tail_calm
		_tail.offset = tail_attack_offset if is_out else _tail_calm_offset


func _hold_at() -> Vector2:
	return _limbs[HAND_NEAR].hand_place()


func _place(fighter: Fighter) -> void:
	var pose := _pose
	var pace := minf(1.0, pose.gait)
	var squash := pose.squash + _bounce
	# The body rises between footfalls and rolls from side to side.
	var bob: float = absf(cos(_phase * TAU)) * -Manner.STEPS[manner][1] * pace
	var sway: float = sin(_phase * TAU) * Manner.STEPS[manner][3] * pace
	if floats and fighter.state not in [Fighter.State.KNOCKED_OUT, Fighter.State.DIZZY]:
		bob = -13.0 + sin(_clock * 2.6) * 6.0

	# Lean from the hips, and squash towards the ground.
	var hips := Vector2(0, -46)
	var body := (
		Transform2D(0.0, pose.shift + Vector2(0, bob + 34.0 * splits) + hips)
		* Transform2D(pose.lean + sway, Vector2.ZERO)
		* Transform2D(0.0, Vector2(2.0 - squash, squash), 0.0, Vector2.ZERO)
		* Transform2D(0.0, -hips)
	)
	_body.transform = body * Transform2D(0.0, Vector2(0.5 + 0.2 * pose.belly, 0.5 + 0.05 * pose.belly), 0.0, _body_home + Vector2(16, 0) * pose.belly)
	_tail.transform = body * Transform2D(pose.tail + _tail_swing, Vector2.ONE * (0.5 + _tail_growth * pose.flip), 0.0, _tail_home)
	var neck := body * _head_home + pose.head
	# The heavy head stays more upright than the body and lags behind it.
	var stretch := Vector2(1.5 - squash * 0.5, 0.5 + squash * 0.5) * 0.5 * head_size
	_head.transform = Transform2D(pose.lean * 0.55 + pose.head_turn - sway * 0.6, stretch, 0.0, neck)

	for i in 4:
		var limb := _limbs[i]
		var joint := body * limb.joint
		if i == FOOT_NEAR or i == FOOT_FAR:
			var step := _run_step(_phase + (0.5 if i == FOOT_FAR else 0.0)) * Vector2(pace, minf(1.3, pose.gait))
			# The feet come together under the body while running.
			var foot := limb.rest * Vector2(1.0 - 0.6 * pace, 1.0) + pose.limbs[i] + step
			foot.x += 78.0 * splits * (1.0 if i == FOOT_FAR else -1.0)
			if fighter.y < 1.0:
				foot.y = minf(foot.y, limb.rest.y)
			var raised := clampf((limb.rest.y - foot.y) / 40.0, 0.0, 1.0)
			# A lifted foot hangs from its leg, toes down behind and up in front.
			var tilt := clampf((joint.x - foot.x) / 40.0, -0.6, 1.0) * raised
			limb.reach_for(joint, foot, tilt)
		else:
			var swing := sin((_phase + (0.5 if i == HAND_FAR else 0.0)) * TAU) * 9.0 * pace * float(fighter.state == Fighter.State.READY)
			var hand := body * limb.rest + pose.limbs[i] + Vector2(swing, 0)
			var out := clampf(pose.limbs[i].length() / 50.0, 0.0, 1.0)
			if i == HAND_NEAR and grip != Vector2.INF:
				hand = _grip_in_parts()
				out = 1.0
			limb.open = pose.open > 0.35 and out > 0.6
			limb.hand_size = 1.0 + 0.28 * pose.open * out
			limb.reach_for(joint, hand, (hand - joint).angle() * out)
	# Nothing is in front of a belly on its way.
	var leads := int(pose.belly > 0.3)
	for part: Node2D in [_body, _head]:
		part.z_index = leads
	# Both hands cover the face while guarding.
	_limbs[HAND_FAR].z_index = 1 if fighter.state == Fighter.State.GUARD and not on_stage else 0
	_limbs[HAND_NEAR].z_index = _limbs[HAND_FAR].z_index

	_scatter(fighter)
	# Falling over turns everything around the middle of the body.
	var fallen := clampf(pose.roll / FALLEN, 0.0, 1.0)
	var middle := Vector2(0, -64)
	# Turning round never leaves the pet paper-thin.
	var turned := 1.0 - 2.0 * pose.flip
	turned = maxf(turned, 0.45) if turned > 0.0 else minf(turned, -0.45)
	_parts.transform = (
		Transform2D(0.0, middle + Vector2(26, 14) * fallen - Vector2(0, _lift)) * Transform2D(pose.roll + _spin + tumble, Vector2(turned, 1.0), 0.0, Vector2.ZERO)
		* Transform2D(0.0, -middle)
	)
	_show_held(fighter)


## Lets the pieces drop to the ground, and pulls them together again.
func _scatter(fighter: Fighter) -> void:
	if fighter.pet.specialty != PetData.Specialty.FALLS_APART:
		return
	var t := 1.0 - fighter.pieces_frames / float(Fighter.PIECES_FRAMES)
	var out := ease(clampf(t / 0.2, 0.0, 1.0), 0.6) * (1.0 - smoothstep(0.74, 1.0, t))
	var hop := sin(clampf(t / 0.2, 0.0, 1.0) * PI) * 46.0
	for id: String in PIECES:
		var piece: Node2D = _parts.get_node(id)
		var place: Vector2 = PIECES[id][0] * out - Vector2(0, hop)
		var turn: float = PIECES[id][1] * out
		if piece is PetLimb:
			# These are drawn from the ground up, so they turn around their middle.
			var middle := Vector2(0, -50)
			piece.transform = Transform2D(0.0, middle + place) * Transform2D(turn, Vector2.ZERO) * Transform2D(0.0, -middle)
		else:
			piece.transform = Transform2D(turn, place + piece.position) * Transform2D(0.0, -piece.position) * piece.transform


## Where a foot is during a run. On the ground it slides back exactly as fast
## as the pet moves forward, so it looks planted.
func _run_step(phase: float) -> Vector2:
	var t := fposmod(phase, 1.0)
	if t < 0.5:
		return Vector2(_stride() * (0.5 - t * 2.0), 0.0)
	var swing := (t - 0.5) * 2.0
	return Vector2(_stride() * (smoothstep(0.0, 1.0, swing) - 0.5), -Manner.STEPS[manner][2] * sin(PI * swing))
