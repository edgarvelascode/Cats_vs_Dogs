class_name UnlockScreen
extends Node2D
## A hidden pet at home, with the pet that climbed a tournament as its visitor.
## Before their fight, it answers from the dark and steps out. After the fight,
## it joins the game.

signal finished

const GROUND := 610.0
const ZOOM := 1.15
const PET_SIZE := 0.8
const APART := 215.0
const LETTERS_PER_SECOND := 36.0
## The newcomer answers from the dark the first time, and steps out for this line.
const REVEAL_LINE := 3
const DARK := Color(0.06, 0.03, 0.1)
const BUBBLE := Vector2(660, 150)

var newcomer: PetData
var winner: PetData
## Before the fight. Otherwise the newcomer is already known, and joins.
var is_reveal := false
## What the last press does, if it is not the usual thing.
var last_button := ""

var _actors: Array[Fighter] = []
var _rigs: Array[PetRig] = []
var _entrance: Entrance
var _effects: Effects
var _page: Control
var _bubble: Control
var _words: Label
## Which line is being said. Past the last one, the newcomer's card shows.
var _line := -1
var _age := 0.0
var _line_age := 0.0
var _is_revealed := false
var _lines: Array[String] = []


func _ready() -> void:
	add_child(Location.picture(Location.home(newcomer)))
	var camera := Camera2D.new()
	camera.position = Vector2(640, GROUND - 200.0)
	camera.zoom = Vector2.ONE * ZOOM
	camera.limit_left = Style.YARD_LEFT
	camera.limit_right = Style.YARD_RIGHT
	camera.limit_top = Style.YARD_TOP
	camera.limit_bottom = Style.YARD_BOTTOM
	add_child(camera)
	for i in 2:
		var pet: PetData = [winner, newcomer][i]
		var actor := Fighter.new(pet)
		actor.facing = 1 if i == 0 else -1
		_actors.append(actor)
		var rig: PetRig = pet.rig.instantiate()
		rig.scale = Vector2.ONE * PET_SIZE
		rig.dances = true
		add_child(rig)
		_rigs.append(rig)
	_lines = newcomer.reveal_lines if is_reveal else newcomer.join_lines
	_is_revealed = not is_reveal
	if is_reveal:
		_rigs[1].modulate = DARK
	_entrance = Entrance.new(_actors[0])
	_effects = Effects.new()
	add_child(_effects)

	var overlay := CanvasLayer.new()
	add_child(overlay)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)
	_page = Control.new()
	_page.custom_minimum_size = Vector2(1280, 720)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(_page)
	_pose(0.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()
		return
	var pressed := event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton
	if pressed and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		_move_on()


## Skips the talking, but not the newcomer. The phone's back button does this too.
func go_back() -> void:
	if _line < _lines.size():
		_show_card()
	else:
		finished.emit()


## The first press finishes the sentence, the next one moves on.
func _move_on() -> void:
	if _line < 0:
		_age = maxf(_age, 1.3)
	elif _line < _lines.size():
		if _words.visible_characters < _words.text.length():
			_line_age = 60.0
		else:
			_say(_line + 1)


func _process(delta: float) -> void:
	_age += delta
	_line_age += delta
	if _line < 0 and _age > 1.3:
		_say(0)
	if _words and _line < _lines.size():
		_words.visible_characters = mini(int(_line_age * LETTERS_PER_SECOND), _words.text.length())
	_pose(delta)
	if _is_revealed and randf() < delta * 9.0:
		_effects.add_element(newcomer.element, _rigs[1].spot_around_body(), 0.7)


func _pose(delta: float) -> void:
	_entrance.play(_age / 1.3 * Entrance.PART)
	for i in 2:
		var actor := _actors[i]
		var way := actor.facing
		var hop := 0.0
		if i == 0 and _line < 0:
			actor = _entrance.actor
		elif _line >= _lines.size() and not is_reveal:
			actor.act_out(Fighter.State.WON)
		else:
			actor.act_out(Fighter.State.READY)
			# Whoever talks bounces a little.
			if _line % 2 == i and _words and _words.visible_characters < _words.text.length():
				hop = absf(sin(_line_age * 9.0)) * 9.0
		var offset := _entrance.offset * 9.0 if i == 0 else Vector2.ZERO
		_rigs[i].position = Vector2(640.0 - way * APART + offset.x, GROUND - offset.y - hop)
		_rigs[i].show_fighter(actor, 0.0, 0.0, delta)


func _say(line: int) -> void:
	_line = line
	_line_age = 0.0
	if line >= _lines.size():
		_show_card()
		return
	if line == REVEAL_LINE:
		_reveal()
	var side := line % 2
	var pet: PetData = [winner, newcomer][side]
	if line == 0:
		Sound.cry(pet, false, 0.4)
	_make_bubble(side, pet.name if side == 0 or _is_revealed else "???", _lines[line])


func _reveal() -> void:
	if _is_revealed:
		return
	_is_revealed = true
	create_tween().tween_property(_rigs[1], "modulate", Color.WHITE, 0.35)
	Sound.cry(newcomer, false, 0.8)
	Sound.duck(1.2)
	var body := _rigs[1].position + Vector2(0, -110)
	_effects.add("ring", body, Style.SUN, 1.8, 0.6)
	_effects.add_element(newcomer.element, body, 1.3, 14)


func _make_bubble(side: int, who: String, line: String) -> void:
	if _bubble:
		_bubble.queue_free()
	_bubble = Control.new()
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.position = Vector2(90 if side == 0 else 1190 - BUBBLE.x, 70)
	_bubble.size = BUBBLE
	_page.add_child(_bubble)
	var tail_x := 330.0 if side == 0 else BUBBLE.x - 330.0
	_bubble.draw.connect(func() -> void:
		_bubble.draw_style_box(Style.box(Style.PAPER, 26, 6), Rect2(Vector2.ZERO, BUBBLE))
		var tail := PackedVector2Array([Vector2(tail_x - 24, BUBBLE.y - 7), Vector2(tail_x + (14 if side == 0 else -14), BUBBLE.y + 46), Vector2(tail_x + 24, BUBBLE.y - 7)])
		_bubble.draw_colored_polygon(tail, Style.PAPER)
		_bubble.draw_polyline(tail, Style.INK, 6.0, true))
	_words = Style.label(tr(line), 31)
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_words.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_words.visible_characters = 0
	_words.position = Vector2(30, 14)
	_words.size = BUBBLE - Vector2(60, 22)
	_bubble.add_child(_words)
	var tag := Style.label(who, 36, Style.SUN, 14)
	tag.position = Vector2(26, -30)
	_bubble.add_child(tag)
	var hint := Style.label("Tap or press to go on", 22, Style.PAPER, 10)
	hint.position = Vector2(0, 672) - _bubble.position
	hint.size = Vector2(1280, 32)
	_bubble.add_child(hint)


## Who the newcomer is and what it can do.
func _show_card() -> void:
	_line = _lines.size()
	_reveal()
	if _bubble:
		_bubble.queue_free()
		_bubble = null
	_words = null
	var title := Style.label(tr("%s wants to fight!" if is_reveal else "%s joins the rumble!") % newcomer.name, 66, Style.SUN, 24)
	title.position = Vector2(0, 14)
	title.size = Vector2(1280, 84)
	_page.add_child(title)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Style.box(Style.PAPER, 22, 5))
	card.position = Vector2(230, 112)
	card.custom_minimum_size = Vector2(820, 0)
	_page.add_child(card)
	var column := VBoxContainer.new()
	card.add_child(column)
	column.add_child(Style.label(tr("%s, the %s") % [tr(newcomer.nickname), tr(newcomer.species).to_lower()], 32, Style.HEAVY))
	var about := Style.label(tr("%s\nSpecials: %s, %s.  Big Move: %s.") % [
		tr(newcomer.about), tr(newcomer.special_1.title), tr(newcomer.special_2.title), tr(newcomer.big_move.title)], 22)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.custom_minimum_size.x = 760
	column.add_child(about)
	var go := Style.button(last_button if last_button else "Fight!" if is_reveal else tr("Welcome, %s!") % newcomer.name, Style.HEAVY, 34)
	_page.add_child(go)
	go.reset_size()
	go.position = Vector2(640.0 - go.size.x / 2.0, 632)
	go.pressed.connect(finished.emit)
	go.grab_focus.call_deferred()
	Sound.play(preload("res://sounds/bell.wav"), 1.0, -4.0)
	_effects.add("ring", _rigs[1].position + Vector2(0, -110), newcomer.color, 2.0, 0.6)
