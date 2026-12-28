class_name MoveData
extends Resource
## One attack. Times are in frames (60 a second) and distances in "steps":
## the yard is Fighter.YARD steps wide.

enum Kind {
	STRIKE, ## Hits whatever is within reach when the wind-up ends.
	TOSS, ## Throws something across the yard.
	LUNGE, ## Carries the pet forward until it hits or runs out of reach.
	TRAP, ## Leaves something on the ground that goes off when stepped on.
	TUCK, ## Heals, and shrugs off most damage until the recovery ends.
	COPY, ## Repeats the rival's last special at 80% strength.
}

## How a projectile flies.
enum Path {
	STRAIGHT,
	ARC, ## Up, over and down to the ground.
	SKIM, ## Low along the grass.
	DRIFT, ## Weaves up and down.
	RETURN, ## Comes back, and can hit again on the way home.
	FLOAT, ## Slows down and hangs in the way until it pops.
}

## Which movement the pet makes. See PetRig.
enum Motion { BITE, HEADBUTT, SWAT, SWIPE, ROAR, THROW, CHARGE, POUNCE, FLURRY, KICK, ROLL, TAIL, FLOP, TUCK, SMASH, WING, UPPERCUT, WHIRL, BELLY, HORN, SHELL, CHOMP, SPIKES, JAB, STOMP, SHOVE, SCOOP, PECK }

@export var title := ""
@export var motion := Motion.BITE
@export var kind := Kind.STRIKE
@export var damage := 5.0
@export var windup := 8
@export var recovery := 12
@export var reach := 8.0
## How long the other pet is stunned when this lands.
@export var stun := 18
## How far the other pet is shoved when this lands.
@export var push := 2.0
## Seconds before the move can be used again. Only specials recharge.
@export var recharge := 0.0
## Steps the pet moves forward while striking, so blows carry some weight.
@export var step_in := 0.0
## Breaks through Guard.
@export var breaks_guard := false
## Height of the arc when a lunge leaps. A leap clears tosses.
@export var leap := 0.0

@export_group("After effects")
## Seconds the other pet is slowed.
@export var slow := 0.0
## Seconds the other pet's specials are locked.
@export var lock := 0.0
## Life given back by a tuck.
@export var heal := 0.0

@export_group("Projectile")
@export var texture: Texture2D
## Thrown in turn with the first picture.
@export var more_textures: Array[Texture2D] = []
## The pictures show it twice, side by side, with the wings up and down. It flies
## head first, in place of turning.
@export var has_wings := false
## Somebody is flying: head first and swaying, in place of turning.
@export var floats := false
## Steps flown each frame.
@export var flight_speed := 1.5
@export var size := 1.0
## Turns a second.
@export var spin := 2.0
@export var path := Path.STRAIGHT
## How many are thrown at once.
@export var shots := 1
## Tosses only: how much longer than usual one takes to come back.
@export var reload := 1.0
## Fans the shots out. At 0 they follow one another in a line.
@export var spread := 0.0
## Throws one for each stored seed instead of `shots`.
@export var uses_stash := false
## Slices through one other projectile.
@export var slices := false
## Seconds it stays on the ground, for traps and for arcs that land.
@export var lingers := 0.0
## On the ground it is a stink cloud, not something to trip on.
@export var is_cloud := false


## What the throw with this number looks like.
func picture(number: int) -> Texture2D:
	var turn := number % (more_textures.size() + 1)
	return texture if turn == 0 else more_textures[turn - 1]
