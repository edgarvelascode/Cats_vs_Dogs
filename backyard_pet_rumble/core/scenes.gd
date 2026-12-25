class_name Scenes
extends RefCounted
## Which scenes the player has seen, and may watch again whenever they like.

enum Part { INTRO, START, MIDDLE, ENDING, REVEAL, JOIN, FINISHER }

const TITLES: Array[String] = [
	"Introduction", "The story begins", "One fight to go", "Champion", "First meeting", "Joins the rumble",
]
## How to get to see the ones that are still locked.
const HINTS: Array[String] = [
	"Get %s to join the rumble.",
	"Start a tournament with %s.",
	"Reach the last fight of a tournament with %s.",
	"Win a tournament with %s.",
	"Meet %s in a tournament.",
	"Get %s to join the rumble.",
	"Finish off a dizzy rival with %s. Quick, Heavy and Special each do another one.",
]
## Where Ladder remembers that a part was seen.
const MARKS := { Part.START: "story_start", Part.MIDDLE: "story_middle", Part.REVEAL: "revealed", Part.JOIN: "met" }


## Every scene of this pet that is not a finisher, in the order of its story.
static func parts_of(pet: PetData) -> Array[Part]:
	var result: Array[Part] = []
	if pet.reveal_lines:
		result.append(Part.REVEAL)
	if pet.join_lines:
		result.append(Part.JOIN)
	result.append_array([Part.INTRO, Part.START, Part.MIDDLE, Part.ENDING])
	return result


## `number` tells the finishers apart.
static func is_seen(pet: PetData, part: Part, number := 0) -> bool:
	match part:
		Part.INTRO:
			return Ladder.has_joined(pet.name)
		Part.ENDING:
			return Ladder.has_collar(pet.name)
		Part.FINISHER:
			return Ladder.has_been("finisher", finisher_id(pet, number))
	return Ladder.has_been(MARKS[part], pet.name)


static func finisher_id(pet: PetData, number: int) -> String:
	return "%s %d" % [pet.name, number]


## The ones seen, and all there are, for these pets.
static func count(pets: Array[PetData]) -> Vector2i:
	var result := Vector2i.ZERO
	for pet in pets:
		for part in parts_of(pet):
			result += Vector2i(int(is_seen(pet, part)), 1)
		for i in pet.finishers.size():
			result += Vector2i(int(is_seen(pet, Part.FINISHER, i)), 1)
	return result


## A long text in pieces of two sentences, for a page each.
static func pages(text: String) -> Array[String]:
	var result: Array[String] = []
	var page := ""
	var sentences := 0
	for i in text.length():
		page += text[i]
		var is_end := text[i] in [".", "!", "?"] and (i + 1 == text.length() or text[i + 1] == " ")
		sentences += int(is_end)
		if is_end and sentences == 2 or i + 1 == text.length():
			if page.strip_edges():
				result.append(page.strip_edges())
			page = ""
			sentences = 0
	return result
