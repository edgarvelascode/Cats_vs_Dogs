class_name Crypt
extends RefCounted
## The undead pets. Nobody hears of them: no card, no hint and no cup leads to
## them. On the character screen, they wait in an unseen row underneath one pet,
## where only the picture on the side shows who is there.

const PETS: Array[String] = ["Rattles", "Nine", "Bubbles", "Count Nibbles", "Patches"]
## The only card that leads down to them.
const DOOR := "Midas"


static func is_undead(id: String) -> bool:
	return id in PETS


## Whether the player has picked this one before. From then on, it counts as one
## of the gang, in Scenes and among the surprise rivals. Takes a pet's name or the
## last word of it.
static func is_found(id: String) -> bool:
	for pet in PETS:
		if pet.to_lower().ends_with(id.to_lower()):
			return Ladder.has_been("met", pet)
	return false


static func find(id: String) -> void:
	if is_undead(id):
		Ladder.remember_once("met", id)
