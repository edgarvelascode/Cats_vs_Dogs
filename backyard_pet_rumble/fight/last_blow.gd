class_name LastBlow
extends RefCounted
## The knockout that ends a round, as it is shown: the last blow in slow motion,
## then the loser flies off, turns over and bounces on its back. The rules know
## nothing about it.

## Seconds the blow is held, first almost still and then in slow motion.
const STILL := 0.05
const SLOW := 0.3
## Seconds until the winner starts to dance.
const HELD := 0.75
const FLIGHT := 0.6
const BOUNCE := 0.26
## Steps the loser flies away, and how high.
const FAR := 26.0
const HIGH := 17.0

## Strikes the pose of the blow. Null when something thrown did it.
var striker: Fighter
## Steps the loser cannot fly because of the wall.
var missing := 0.0
var _age := 0.0
## Seconds of flight so far. They pass more slowly at first.
var _flown := 0.0
var _way := 1


func _init(winner: Fighter, move: MoveData, way: int) -> void:
	_way = way
	if move.kind in [MoveData.Kind.TOSS, MoveData.Kind.TRAP]:
		return
	striker = Fighter.new(winner.pet)
	striker.facing = winner.facing
	striker.move = move
	striker.state = Fighter.State.RECOVER
	striker.frames = move.recovery


func pass_time(delta: float) -> void:
	_age += delta
	_flown += delta * pace()


## How fast things move right now. 1 is as usual.
func pace() -> float:
	return 0.05 if _age < STILL else 0.35 if _age < SLOW else 1.0


func is_striking() -> bool:
	return striker != null and _age < HELD


## Where the loser is, in steps from where it was hit.
func offset() -> Vector2:
	var t := clampf(_flown / FLIGHT, 0.0, 1.0)
	var up := HIGH * 4.0 * t * (1.0 - t)
	if t >= 1.0:
		up = 4.0 * sin(clampf((_flown - FLIGHT) / BOUNCE, 0.0, 1.0) * PI)
	return Vector2(_way * FAR * ease(t, 0.7), up)


## Steps the winner makes room when there is a wall behind the loser.
func step_back() -> float:
	return -_way * missing * smoothstep(0.1, 1.0, clampf(_flown / FLIGHT, 0.0, 1.0))


## One turn backwards through the air.
func turn() -> float:
	return -TAU * smoothstep(0.0, 1.0, clampf(_flown / FLIGHT, 0.0, 1.0))


func has_landed() -> bool:
	return _flown >= FLIGHT
