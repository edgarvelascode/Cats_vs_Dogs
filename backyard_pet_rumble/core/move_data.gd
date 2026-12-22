class_name MoveData
extends Resource
## One attack. Times are in frames (60 a second) and distances in "steps":
## the yard is 100 steps wide, so a reach of 8 covers 8% of it.

enum Kind {
	STRIKE, ## Hits whatever is within reach when the wind-up ends.
	TOSS, ## Throws something across the yard.
	LUNGE, ## Carries the pet forward until it hits or runs out of reach.
}

## Which movement the pet makes. See PetRig.
enum Motion { BITE, HEADBUTT, SWAT, SWIPE, ROAR, THROW, CHARGE, POUNCE, FLURRY }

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

@export_group("Projectile")
@export var texture: Texture2D
## Steps flown each frame.
@export var flight_speed := 1.5
@export var size := 1.0
## Turns a second.
@export var spin := 2.0
