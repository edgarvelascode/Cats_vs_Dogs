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
	MIGHTY_SNEEZE, ## The first special blows everything out of the air.
	BLACK_ICE, ## A Heavy leaves something on the ground: see `leftover`.
	SWEET_TOOTH, ## Specials that land give some life back.
	NAUGHTY_LIST, ## Every third special hits half as hard again.
	COUNTDOWN, ## Every ten seconds, one hit does far more damage.
	FALLS_APART, ## A hard hit knocks this pet to pieces, which nothing can hit.
	WALKS_THROUGH, ## Dashes through the rival and through tosses.
	ALREADY_DEAD, ## Fights on for a moment after a knockout.
	THIRSTY, ## Specials that land drink life and some of the rival's Big Move.
	BORROWED_PARTS, ## Another Heavy every round: see `borrowed`.
}

## The power that shows in this pet's attacks. It changes looks, not damage.
enum Element {
	NONE, LIGHTNING, FIRE, STEEL, WIND, STONE, SOUND, SUNLIGHT, JUNGLE, SHADOW, SAND, WATER, POISON, RAINBOW, AMBER,
	GOLD, ICE, SUGAR, COAL, SPARKS, BONES, SPIRIT, BOG, JUICE, BUTTONS,
}

## How a pet comes into the yard before the first round.
enum Entrance { WALK, DASH, ROLL, HOP, FLY, DROP }
## What a pet does when it has won. PetRig knows the steps.
enum Dance { HOP, SNEEZE, SNOW_ANGEL, TWIRL, BELLY_LAUGH, SOMERSAULT, HEAD_TOSS, LOOP, BELLY_UP, BOW, WINDMILL }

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
## What a Heavy leaves behind, for pets with black ice.
@export var leftover: MoveData
## Heavies for the rounds after the first, for pets with borrowed parts.
@export var borrowed: Array[MoveData] = []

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
## Plays the recordings nearly as they are. These sound artificial when bent.
@export var plain_voice := false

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
@export var dance := Dance.HOP
## The comic last moves on a dizzy rival. Each fight picks one.
@export var finishers: Array[FinisherData] = []


## For small cards: "Nibbles", not "Count Nibbles".
func short_name() -> String:
	return name.get_slice(" ", name.get_slice_count(" ") - 1)
