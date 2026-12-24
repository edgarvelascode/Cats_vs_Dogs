class_name PetData
extends Resource
## Everything that makes one pet different from another.
## Edit the .tres files in res://pets to tune a pet.

enum Specialty {
	NONE,
	STUBBORN, ## Only a Heavy or a Big Move can interrupt this pet's Heavy.
	STALK, ## After 2 seconds without landing a hit, the next one does 30% more.
	CONSTRICT, ## The grab goes straight through Guard. The move itself does this.
	CHEEK_STASH, ## Stores a seed every 2.5 seconds and spits them all at once.
	HARD_SHELL, ## A Heavy only half breaks this pet's Guard.
	COPYCAT, ## Repeats the rival's last special.
	DROPPED_TAIL, ## The first Heavy that lands each round does half damage.
	SWING, ## A second hop in mid-air.
	EIGHT_LEGS, ## Recovers from hits 25% sooner, but Heavies hurt 20% more.
	ONE_TWO, ## Recovers from each Quick a third sooner.
	REGROW, ## Heals after 2 seconds without being hit.
	LINGERING_STINK, ## Specials keep hurting for 3 seconds.
	MIRROR_HIDE, ## Guarding sends tosses back where they came from.
	HOT_HEAD, ## Hits 25% harder with less than a third of its life left.
	BIG_BONES, ## Tosses hurt, but never stun.
	REBORN, ## Once a match, the first knockout doesn't count.
}

## The power that shows in this pet's attacks. It changes looks, not damage.
enum Element {
	NONE, LIGHTNING, FIRE, STEEL, WIND, STONE, SOUND, SUNLIGHT, JUNGLE, SHADOW, SAND, WATER, POISON, RAINBOW, AMBER,
	GOLD,
}

## How a pet comes into the yard before the first round.
enum Entrance { WALK, DASH, ROLL, HOP, FLY, DROP }

## The comic last move on a dizzy rival.
enum Finisher {
	DROP, ## Something big lands on the rival and flattens it.
	DROP_IN, ## Something hollow lands, and the rival ends up sitting in it.
	LAUNCH, ## The rival flies off into the sky.
	WRAP_STAY, ## The rival ends up packed inside something.
	WRAP_ROLL, ## The same, and it rolls away.
	WRAP_FLOAT, ## The same, and it floats away.
	GILD, ## The rival turns to gold and ends up on a pedestal.
}

@export var name := ""
@export var species := ""
@export_multiline var about := ""
@export var specialty := Specialty.NONE

@export_group("Numbers")
@export var life := 100.0
## Steps walked in one second.
@export var speed := 27.0
## Multiplies all damage this pet takes. 0.95 means 5% less.
@export var damage_taken := 1.0
## Share of the damage that gets through Guard.
@export var guard_leak := 0.2

@export_group("Attacks")
@export var quick: MoveData
@export var heavy: MoveData
## The pet's own projectile. Up to three can be thrown before reloading.
@export var toss: MoveData
@export var special_1: MoveData
@export var special_2: MoveData
@export var big_move: MoveData

@export_group("Looks and sounds")
@export var color := Color.WHITE
@export var element := Element.NONE
@export var rig: PackedScene
@export var portrait: Texture2D
@export var attack_sound: AudioStream
@export var hurt_sound: AudioStream
## Other takes, so a pet doesn't repeat itself.
@export var more_attack_sounds: Array[AudioStream] = []
@export var more_hurt_sounds: Array[AudioStream] = []

@export_group("Character")
@export var nickname := ""
## One of these is picked for each introduction.
## Whom the loot was taken from, for the boss who steals a special.
var robbed := ""
@export var intro_lines: Array[String] = []
## Said instead when meeting the pet's set rival.
@export var rival_line := ""
@export var win_line := ""
## Only for hidden pets: the talk before the fight with one, and the talk after
## it, when it joins. The visitor speaks first, then they take turns.
@export var reveal_lines: Array[String] = []
@export var join_lines: Array[String] = []
## Told once, when this pet starts its first climb and before the last fight.
@export var story_start: Array[String] = []
@export var story_middle: Array[String] = []
## What happens after this pet wins the tournament.
@export_multiline var ending := ""
@export var entrance := Entrance.WALK
@export var finisher := Finisher.DROP
@export var finisher_title := ""
## Drawn very large. A launch can do without.
@export var finisher_prop: Texture2D
