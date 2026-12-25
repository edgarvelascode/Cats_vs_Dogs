class_name DifficultySelect
extends CanvasLayer
## How tough the computer should be. Comes before picking pets.

## The choice is in PetSelect.chosen_level.
signal picked
signal back_wanted

## Who stands for each level, what to expect, and a color.
const LEVELS: Array[Array] = [
	[preload("res://pets/peanut/peanut.tres"), "Slow to react. Good for a first fight.", Color("8fdc9a")],
	[preload("res://pets/biscuit/biscuit.tres"), "Guards, dodges and hits back.", Color("ffe07a")],
	[preload("res://pets/bandit/bandit.tres"), "Punishes every mistake.", Color("ff8a8a")],
]


func _ready() -> void:
	add_child(Style.backdrop(preload("res://art/yard.jpg"), Color(0.75, 0.72, 0.84)))
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 22)
	center.add_child(column)
	column.add_child(Style.label("Pick a difficulty", 60, Style.SUN, 22))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	column.add_child(row)
	var hint := Style.label("", 28, Style.PAPER, 12)
	for i in LEVELS.size():
		var card := Style.card(Vector2(320, 330), 38)
		(card.get_node("Picture") as TextureRect).texture = (LEVELS[i][0] as PetData).portrait
		(card.get_node("Title") as Label).text = PetSelect.LEVEL_NAMES[i]
		Style.mark(card, false, LEVELS[i][2])
		card.focus_entered.connect(func() -> void: hint.text = LEVELS[i][1])
		card.mouse_entered.connect(card.grab_focus)
		card.pressed.connect(func() -> void:
			PetSelect.chosen_level = i
			Sound.play(preload("res://sounds/smack.wav"), 1.2, -4.0)
			picked.emit())
		row.add_child(card)
		if i == PetSelect.chosen_level:
			card.grab_focus.call_deferred()
	column.add_child(hint)
	var back := Style.button("Back", Style.PAPER, 28)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(go_back)
	column.add_child(back)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()


func go_back() -> void:
	back_wanted.emit()
