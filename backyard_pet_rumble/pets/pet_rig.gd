class_name PetRig
extends Node2D
## Draws a pet from separate drawings and moves them to match its Fighter.
## All angles are for a pet facing right.

## Pixels in one step of the yard.
const STEP := 9.0

@export var head_calm: Texture2D
@export var head_attack: Texture2D
@export var head_hurt: Texture2D

@onready var _parts: Node2D = $Parts
@onready var _head: Sprite2D = $Parts/Head
@onready var _arm: Sprite2D = $Parts/Arm
@onready var _body: Sprite2D = $Parts/Body
@onready var _tail: Sprite2D = $Parts/Tail
@onready var _legs: Array[Sprite2D] = [
	$Parts/LegBackFar, $Parts/LegFrontFar, $Parts/LegBackNear,
]

var _home := {}
var _stride := 0.0
var _clock := 0.0
var _flash := 0.0
var _height := 0.0


func _ready() -> void:
	for part: Node2D in _parts.get_children():
		_home[part] = part.position


func flash() -> void:
	_flash = 1.0


func show_fighter(fighter: Fighter, delta: float) -> void:
	_clock += delta
	scale.x = absf(scale.x) * fighter.facing
	# Targets for this frame. Everything eases towards them.
	var lean := 0.0
	var shift := Vector2.ZERO
	var squash := 1.0
	var head := 0.0
	var arm := 0.0
	var arm_out := 0.0
	var legs := 0.0
	var face := head_calm
	var snap := 18.0
	var breath := sin(_clock * 4.0)

	match fighter.state:
		Fighter.State.READY:
			if fighter.walking != 0.0:
				_stride += delta * 13.0 * fighter.walking * fighter.facing
				legs = sin(_stride)
				shift.y = -absf(cos(_stride)) * 7.0
				lean = 0.04 * fighter.walking * fighter.facing
			else:
				squash = 1.0 + breath * 0.015
				head = breath * 0.03
				arm = breath * 0.05
		Fighter.State.HOP:
			lean = -0.12
			legs = 0.9
			squash = 1.06
		Fighter.State.GUARD:
			squash = 0.84
			shift.x = -12.0
			head = 0.22
			arm = -0.75
		Fighter.State.WINDUP:
			var ready := 1.0 - float(fighter.frames) / maxf(1.0, fighter.move.windup)
			face = head_attack
			if fighter.move == fighter.pet.quick:
				arm = 0.5
				shift.x = -10.0 * ready
			elif fighter.move.kind == MoveData.Kind.TOSS:
				head = -0.4 * ready
				lean = -0.06
			else:
				arm = -1.5 * ready
				lean = -0.2 * ready
				shift.x = -26.0 * ready
				squash = 1.0 - 0.1 * ready
		Fighter.State.LUNGE:
			face = head_attack
			snap = 40.0
			lean = 0.12 if fighter.y < 1.0 else -0.1
			arm = -0.7
			arm_out = 14.0
			legs = sin(_clock * 38.0)
		Fighter.State.RECOVER:
			var fresh := clampf(float(fighter.frames) / maxf(1.0, fighter.move.recovery), 0.0, 1.0)
			face = head_attack if fresh > 0.4 else head_calm
			snap = 45.0
			if fighter.move == fighter.pet.quick:
				arm = -0.55 * fresh
				arm_out = 34.0 * fresh
				shift.x = 22.0 * fresh
			elif fighter.move.kind == MoveData.Kind.TOSS:
				head = 0.35 * fresh
				shift.x = 14.0 * fresh
			else:
				lean = 0.18 * fresh
				arm = 0.35 * fresh
				arm_out = 26.0 * fresh
				shift.x = 44.0 * fresh
		Fighter.State.STUNNED:
			face = head_hurt
			snap = 40.0
			lean = -0.2
			shift = Vector2(-16.0, 0.0)
			head = -0.35
			arm = -0.9
		Fighter.State.KNOCKED_OUT:
			face = head_hurt
			snap = 9.0
			lean = -1.45
			shift = Vector2(-40.0, -46.0)
			head = -0.3
			arm = -1.2
			legs = 0.7
		Fighter.State.WON:
			face = head_attack
			shift.y = -absf(sin(_clock * 7.0)) * 34.0
			arm = -1.3 + sin(_clock * 14.0) * 0.3
			head = -0.15

	var ease := 1.0 - exp(-snap * delta)
	_parts.rotation = lerpf(_parts.rotation, lean, ease)
	_parts.position = _parts.position.lerp(shift, ease)
	_parts.scale = _parts.scale.lerp(Vector2(2.0 - squash, squash), ease)
	_head.rotation = lerpf(_head.rotation, head, ease)
	_arm.rotation = lerpf(_arm.rotation, arm, ease)
	_arm.position = _arm.position.lerp(_home[_arm] + Vector2(arm_out, 0.0), ease)
	_tail.rotation = sin(_clock * (9.0 if fighter.state == Fighter.State.WON else 3.5)) * 0.14
	for i in _legs.size():
		var swing := legs * (0.45 if i % 2 == 0 else -0.45)
		_legs[i].rotation = lerpf(_legs[i].rotation, swing, ease)
	if fighter.state == Fighter.State.READY and fighter.walking != 0.0:
		_arm.rotation = lerpf(_arm.rotation, -legs * 0.4, ease)
	_head.texture = face
	_height = fighter.y
	queue_redraw()

	_flash = maxf(0.0, _flash - delta * 6.0)
	_parts.modulate = Color.WHITE.lerp(Color(2.2, 2.0, 1.8), _flash)


## The shadow stays on the ground and shrinks as the pet rises.
func _draw() -> void:
	var ground := _height * STEP / absf(scale.y)
	draw_set_transform(Vector2(-10.0, ground), 0.0, Vector2(1.0, 0.09))
	draw_circle(Vector2.ZERO, 150.0 * (1.0 - _height * 0.02), Color(0, 0, 0, 0.22))
