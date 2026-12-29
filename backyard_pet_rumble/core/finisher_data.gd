class_name FinisherData
extends Resource
## One of the comic last moves of a pet. FinisherShow plays it.

enum Kind {
	## Something falls on the rival, or the rival ends up sitting in it.
	DROP, DROP_IN,
	## Hit into the sky.
	LAUNCH,
	## Packed in something that stays, rolls away or floats off.
	WRAP_STAY, WRAP_ROLL, WRAP_FLOAT,
	## Turned into a golden statue.
	GILD,
	## Carried off by something fast, or on the back of something slow.
	DRIVE, RIDE,
	## Out of a box on a spring.
	SPRING,
	## Slips on something and lands flat.
	SLIP,
	## Round and round and down the drain.
	SWIRL,
	## A puff of smoke, and somebody else stands there.
	SWAP,
	## Something to wear, on the body or on the head.
	WEAR, WIG,
	## A shower of small things that pile up.
	RAIN,
	## Hit right into the screen.
	SPLAT,
	## Pushed off a shelf, little by little.
	NUDGE,
	## Flattened. Twice.
	STOMP,
	## Running in a wheel.
	WHEEL,
	## Blown away by a very loud noise.
	BLAST,
	## Left too long in the sun or in the fire.
	COOK,
	## Sprayed until it falls over.
	SPRAY,
	## Hit into the sky, and comes back head first.
	FETCH,
	## A spinning shell that slides off with the rival in it.
	SPIN,
	## Behind bars.
	CAGE,
	## Tucked into the winner's pouch.
	POUCH,
	## Up and down on a thread.
	YOYO,
	## Stuck to a web, upside down.
	STUCK,
	## Nobody else does this one. See `act`.
	OWN,
}

## What a dropped thing does once it lies on the rival.
enum After { REST, BOUNCE, BURY, ROLL, OOZE, SCREECH }

@export var title := ""
@export var kind := Kind.DROP
## For OWN: the function in VisitorShow or UndeadShow that plays it.
@export var act := &""
## Drawn very large. Some moves can do without.
@export var prop: Texture2D
## For DROP.
@export var after := After.REST
## You can see who is inside or under it, even where the drawing doesn't say so.
@export var is_see_through := false
## Other props that fall along with it, for a finisher with many pieces.
@export var more_props: Array[Texture2D] = []
