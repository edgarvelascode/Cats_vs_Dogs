class_name Entrance
extends RefCounted
## How one pet comes into the yard while the first round is being announced.
## `actor` is a stand-in that strikes the poses. The real one waits in its place.

## Share of the announcement that the entrance takes.
const PART := 0.74
## Steps away from its place that the pet starts.
const AWAY := 84.0

var actor: Fighter
## Where to draw the pet, in steps from its place in the yard.
var offset := Vector2.ZERO


func _init(fighter: Fighter) -> void:
	actor = Fighter.new(fighter.pet)
	actor.facing = fighter.facing


func play(share: float) -> void:
	var t := clampf(share / PART, 0.0, 1.0)
	if t >= 1.0:
		offset = Vector2.ZERO
		actor.act_out(Fighter.State.READY)
		return
	var way := actor.facing
	var behind := -way * AWAY
	match actor.pet.entrance:
		PetData.Entrance.WALK:
			offset = Vector2(behind * 0.6 * (1.0 - t), 0)
			actor.act_out(Fighter.State.READY, MoveData.Motion.BITE, 0.0, 0.6 * way)
		PetData.Entrance.DASH:
			offset = Vector2(behind * (1.0 - ease(t, 0.5)), 0)
			actor.act_out(Fighter.State.DASH, MoveData.Motion.BITE, 0.0, 2.0 * way)
		PetData.Entrance.ROLL:
			offset = Vector2(behind * (1.0 - t), 0)
			actor.act_out(Fighter.State.LUNGE, MoveData.Motion.ROLL)
		PetData.Entrance.HOP:
			var hops := t * 3.0
			offset = Vector2(behind * (1.0 - t), 17.0 * absf(sin(hops * PI)))
			actor.act_out(Fighter.State.HOP, MoveData.Motion.BITE, 2.2 * cos(fmod(hops, 1.0) * PI))
		PetData.Entrance.FLY:
			offset = Vector2(behind * (1.0 - t), 58.0 * pow(1.0 - t, 1.6) + 3.0 * absf(sin(t * TAU * 2.0)) * (1.0 - t))
			actor.act_out(Fighter.State.HOP, MoveData.Motion.BITE, 1.6 * sin(t * 38.0))
		PetData.Entrance.DROP:
			offset = Vector2(0, 80.0 * (1.0 - smoothstep(0.0, 1.0, t)))
			actor.act_out(Fighter.State.HOP, MoveData.Motion.BITE, 0.0)


## A pet that comes down from above hangs on a thread.
func hangs() -> bool:
	return actor.pet.entrance == PetData.Entrance.DROP and offset.y > 0.5
