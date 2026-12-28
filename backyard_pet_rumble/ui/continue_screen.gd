class_name ContinueScreen
extends CanvasLayer
## Something was left in the middle: a climb, a Boss Rush or a Friends cup. Goes
## on with it, or starts another one.

signal go_on_wanted
signal new_one_wanted
signal back_wanted

var title := ""
## Who is waiting, one or two of them.
var pets: Array[PetData] = []
## How far it got.
var about := ""
## The words on the button for starting another one.
var other := ""


func _ready() -> void:
	add_child(Style.backdrop(Location.texture(Location.PORCH), Color(0.8, 0.8, 0.9)))
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 22)
	center.add_child(column)
	column.add_child(Style.label(title, 60, Style.SUN, 22))
	var faces := HBoxContainer.new()
	faces.alignment = BoxContainer.ALIGNMENT_CENTER
	faces.add_theme_constant_override("separation", 40)
	column.add_child(faces)
	for pet in pets:
		var card := Style.card(Vector2(320, 330), 32)
		card.focus_mode = Control.FOCUS_NONE
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		(card.get_node("Title") as Label).text = pet.name
		Style.mark(card, false, pet.color.lightened(0.45))
		PetModel.on_card(card, pet, Wardrobe.look_of(pet.name) if pets.size() == 1 else Vector2i.ZERO, 1 if pet == pets[0] else -1)
		faces.add_child(card)
	column.add_child(Style.label(about, 30, Style.PAPER, 12))
	var go := Style.button("Go on", Style.HEAVY, 36)
	go.pressed.connect(go_on_wanted.emit)
	var another := Style.button(other, Style.SUN, 28)
	another.pressed.connect(new_one_wanted.emit)
	Style.corners(self, go_back, [another, go])
	go.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()


func go_back() -> void:
	back_wanted.emit()
