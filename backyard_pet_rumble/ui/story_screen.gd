class_name StoryScreen
extends Node2D
## A page from a pet's own story: the pet at home, and a few sentences.

signal finished

const GROUND := 610.0
const LETTERS_PER_SECOND := 42.0
const CARD := Rect2(500, 90, 730, 250)

var pet: PetData
var look := Vector2i.ZERO
var lines: Array[String] = []
var title := ""
## What the last press does.
var last_button := "Climb!"

var _rig: PetRig
var _actor: Fighter
var _words: Label
var _go: Button
var _line := 0
var _age := 0.0


func _ready() -> void:
	add_child(Location.picture(Location.home(pet)))
	var camera := Camera2D.new()
	camera.position = Vector2(640, GROUND - 200.0)
	camera.zoom = Vector2.ONE * 1.15
	camera.limit_left = Style.YARD_LEFT
	camera.limit_right = Style.YARD_RIGHT
	camera.limit_top = Style.YARD_TOP
	camera.limit_bottom = Style.YARD_BOTTOM
	add_child(camera)
	_actor = Fighter.new(pet)
	_rig = pet.rig.instantiate()
	_rig.scale = Vector2.ONE * 1.02
	_rig.position = Vector2(330, GROUND)
	add_child(_rig)
	Wardrobe.dress(_rig, pet.name, look)

	var overlay := CanvasLayer.new()
	add_child(overlay)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)
	var page := Control.new()
	page.custom_minimum_size = Vector2(1280, 720)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(page)
	var card := Panel.new()
	card.add_theme_stylebox_override("panel", Style.box(Style.PAPER, 28, 7))
	card.position = CARD.position
	card.size = CARD.size
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(card)
	var name_tag := Style.label(title, 44, Style.SUN, 16)
	name_tag.position = CARD.position + Vector2(28, -40)
	page.add_child(name_tag)
	_words = Style.label("", 32)
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_words.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_words.position = CARD.position + Vector2(36, 16)
	_words.size = CARD.size - Vector2(72, 32)
	page.add_child(_words)
	_go = Style.button("", Style.HEAVY, 30)
	_go.focus_mode = Control.FOCUS_NONE
	_go.mouse_filter = Control.MOUSE_FILTER_IGNORE # A press anywhere will do.
	page.add_child(_go)
	_say(0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()
		return
	var pressed := event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton
	if pressed and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		if _words.visible_characters < _words.text.length():
			_age = 60.0
		elif _line + 1 < lines.size():
			_say(_line + 1)
		else:
			finished.emit()


## Skips the rest. The phone's back button does this too.
func go_back() -> void:
	finished.emit()


func _say(line: int) -> void:
	_line = line
	_age = 0.0
	_words.text = tr(lines[line])
	_words.visible_characters = 0
	_go.text = last_button if line == lines.size() - 1 else "Go on"
	_go.reset_size()
	_go.position = Vector2(CARD.end.x - _go.size.x - 24, CARD.end.y - 26)
	if line == 0:
		Sound.cry(pet, false, 0.4)


func _process(delta: float) -> void:
	_age += delta
	_words.visible_characters = mini(int(_age * LETTERS_PER_SECOND), _words.text.length())
	_actor.act_out(Fighter.State.WON if _line == lines.size() - 1 and _age < 1.6 and last_button != "Climb!" else Fighter.State.READY)
	_rig.show_fighter(_actor, 0.0, 0.0, delta)
