class_name IntroductionScene
extends CanvasLayer
## Two pets introduce themselves, without a fight after it.

signal finished

var pets: Array[PetData] = []


func _ready() -> void:
	add_child(Style.backdrop(Location.texture(Location.home(pets[0]))))
	var talk := Introductions.new()
	talk.pets = pets
	for pet in pets:
		var rig: PetRig = pet.rig.instantiate()
		var look := Wardrobe.look_of(pet.name)
		talk.calm.append(Wardrobe.picture(self, pet, look, rig.head_calm))
		talk.fierce.append(Wardrobe.picture(self, pet, look, rig.head_attack))
		rig.free()
	talk.finished.connect(finished.emit)
	add_child(talk)


## The phone's back button skips it.
func go_back() -> void:
	finished.emit()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()
