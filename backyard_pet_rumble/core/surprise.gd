class_name Surprise
extends RefCounted
## Something the yard itself does during a fight. It always gives a warning
## first, and it never knocks anybody out.

enum Kind {
	DROP, ## Something falls out of the sky. Its shadow shows where.
	TREAT, ## A snack for whoever gets there first.
	GUST, ## Wind that pushes everyone. Guarding holds a pet in place.
}

## Frames between two surprises, at least and at most.
const PAUSE := Vector2i(480, 780)
const DROP_WARNING := 80
const DROP_FALL := 20
const DROP_REACH := 13.0
const DROP_DAMAGE := 7.0
const DROP_STUN := 26
const TREAT_FALL := 70
const TREAT_STAYS := 330
const TREAT_REACH := 11.0
const TREAT_HEAL := 8.0
const GUST_WARNING := 45
const GUST_FRAMES := 110
const GUST_PUSH := 0.34

var kind := Kind.DROP
var x := 0.0
var direction := 1
var age := 0
var is_over := false


## From 0, when a drop or a treat appears high up, to 1 on the ground.
func fallen() -> float:
	if kind == Kind.TREAT:
		return clampf(age / float(TREAT_FALL), 0.0, 1.0)
	return clampf((age - DROP_WARNING) / float(DROP_FALL), 0.0, 1.0)


func is_blowing() -> bool:
	return kind == Kind.GUST and age > GUST_WARNING


## Moves on by one frame. Returns the pets it reached, if any.
func step(pets: Array[Fighter]) -> Array[Fighter]:
	age += 1
	var reached: Array[Fighter] = []
	match kind:
		Kind.DROP:
			if age >= DROP_WARNING + DROP_FALL:
				is_over = true
				for pet in pets:
					if absf(pet.x - x) < DROP_REACH and pet.y < Fighter.CLEAR_HEIGHT and not pet.is_down():
						reached.append(pet)
		Kind.TREAT:
			is_over = age > TREAT_FALL + TREAT_STAYS
			if age >= TREAT_FALL:
				for pet in pets:
					if absf(pet.x - x) < TREAT_REACH and pet.y < Fighter.CLEAR_HEIGHT and not pet.is_down():
						reached.append(pet)
				if reached:
					is_over = true
					# Two mouths at once: the closer one wins.
					if reached.size() == 2:
						reached.remove_at(0 if absf(pets[1].x - x) < absf(pets[0].x - x) else 1)
		Kind.GUST:
			is_over = age > GUST_WARNING + GUST_FRAMES
			if is_blowing():
				for pet in pets:
					if pet.state != Fighter.State.GUARD:
						reached.append(pet)
	return reached
