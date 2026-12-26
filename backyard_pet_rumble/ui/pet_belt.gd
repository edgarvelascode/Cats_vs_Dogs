class_name PetBelt
extends Sprite2D
## A champion belt. It sits on the body and moves with it, but hangs in front of
## everything, or the fists would hide it.

var body: Sprite2D
## Its middle and size, on the body.
var at := Transform2D.IDENTITY


func _ready() -> void:
	_process(0.0)


func _process(_delta: float) -> void:
	if body:
		transform = body.transform * at
