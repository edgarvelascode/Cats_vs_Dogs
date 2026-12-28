class_name PetModel
extends Node2D
## A whole pet on a card, which breathes, blinks and shows its Heavy.

const WINDUP := 0.3
const HOLD := 0.75

var pet: PetData
var look := Vector2i.ZERO

var _rig: PetRig
var _actor: Fighter
## Seconds into the blow, or negative when it isn't striking.
var _blow := -1.0


func _init(who: PetData, wears: Vector2i, facing: int) -> void:
	pet = who
	look = wears
	_actor = Fighter.new(pet)
	_actor.facing = facing
	_rig = pet.rig.instantiate()
	add_child(_rig)


func _ready() -> void:
	Wardrobe.dress(_rig, pet.name, look)


func strike() -> void:
	_blow = 0.0
	z_index = 1 # Hits right out of the card.


func _process(delta: float) -> void:
	if _blow >= 0.0:
		_blow += delta
		var is_down := _blow >= WINDUP
		_actor.act_out(Fighter.State.RECOVER if is_down else Fighter.State.WINDUP, pet.heavy.motion)
		_actor.frames = roundi(_actor.move.recovery * clampf((HOLD - _blow) / (HOLD - WINDUP), 0.0, 1.0)) if is_down else roundi(_actor.move.windup * (1.0 - _blow / WINDUP))
		if _blow > HOLD:
			_blow = -1.0
			z_index = 0
	if _blow < 0.0:
		_actor.act_out(Fighter.State.READY)
	_rig.show_fighter(_actor, 0.0, 0.0, delta)
