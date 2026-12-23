class_name Twist
extends RefCounted
## One rule bent for a whole fight, for both pets alike. Used by the daily
## challenge.

enum Kind { NONE, GIANTS, MOON, TOSSES, GLASS, METER, TURBO, HEADS }

const TITLES: Array[String] = [
	"", "Giant pets", "Moon hops", "Toss storm", "Glass jaws", "Big Move party", "Turbo", "Big heads",
]
const NOTES: Array[String] = [
	"",
	"Everyone is huge, and hits do 40% less.",
	"Hops go higher and take much longer.",
	"Tosses reload three times as fast.",
	"Every hit does more than double damage.",
	"The meter fills three times as fast.",
	"Everyone walks and dashes a third faster.",
	"Heavies do half as much damage again.",
]


## Changes a pet's numbers. Its PetData stays as it is.
static func bend(kind: Kind, fighter: Fighter) -> void:
	match kind:
		Kind.GIANTS:
			fighter.softness = 0.6
		Kind.MOON:
			fighter.hop_height = Fighter.HOP_HEIGHT * 1.5
			fighter.hop_frames = roundi(Fighter.HOP_FRAMES * 1.7)
		Kind.TOSSES:
			fighter.toss_reload = Fighter.TOSS_RELOAD_FRAMES / 3
		Kind.GLASS:
			fighter.softness = 2.4
		Kind.METER:
			fighter.meter_gain = 3.0
		Kind.TURBO:
			fighter.haste = 1.35
		Kind.HEADS:
			fighter.heavy_strength = 1.5


## How large the pets are drawn, and how large their heads are on top of that.
static func pet_size(kind: Kind) -> float:
	return 1.4 if kind == Kind.GIANTS else 1.0


static func head_size(kind: Kind) -> float:
	return 1.45 if kind == Kind.HEADS else 1.0
