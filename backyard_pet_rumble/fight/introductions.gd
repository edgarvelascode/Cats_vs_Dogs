class_name Introductions
extends Control
## The close-ups before a match: each pet slides in and says a line, then both
## face each other. Any press moves on to the next part.

signal finished

const TALK_SECONDS := 3.4
const VERSUS_SECONDS := 1.5
const LETTERS_PER_SECOND := 34.0

var pets: Array[PetData] = []
## Who plays them, in online fights.
var players: Array[String] = []
## The calm and the fierce face of each pet.
var calm: Array[Texture2D] = []
var fierce: Array[Texture2D] = []

var _lines: Array[String] = ["", ""]
## 0 and 1 are the pets, 2 is the two of them together.
var _part := 0
var _age := 0.0
var _has_spoken := false


## What a pet says when it meets this rival.
static func line_for(pet: PetData, rival: PetData) -> String:
	if pet.name == rival.name:
		return "Wait. Is that a mirror?"
	if Ladder.RIVALS.get(pet.name) == rival.name or Ladder.TWIN in [pet.name, rival.name]:
		return pet.rival_line
	if pet.name in Ladder.LEGENDS and rival.name in Ladder.LEGENDS:
		return pet.rival_line
	return pet.intro_lines[randi() % pet.intro_lines.size()]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	for i in 2:
		_lines[i] = line_for(pets[i], pets[1 - i])
	# Bandit's description says what was stolen, and from whom.
	if pets[1].name == "Bandit" and pets[1].about.begins_with("Stole"):
		_lines[1] = pets[1].about.replace("Stole", "Guess what I found? I stole").replace("from", "from poor old").trim_suffix("!") + ". Finders keepers!"


func _unhandled_input(event: InputEvent) -> void:
	var pressed := event is InputEventKey or event is InputEventJoypadButton
	if pressed and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		_move_on()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		accept_event()
		_move_on()


func _move_on() -> void:
	if _age < 0.12:
		return # Part of the press before.
	_part += 1
	_age = 0.0
	_has_spoken = false
	if _part > 2:
		finished.emit()
		queue_free()


func _process(delta: float) -> void:
	_age += delta
	if not _has_spoken and _age > 0.35:
		_has_spoken = true
		if _part < 2:
			Sound.cry(pets[_part], false, 0.6)
			Sound.duck(1.2)
		else:
			Sound.play(preload("res://sounds/smack.wav"), 0.8)
	if _age > (TALK_SECONDS if _part < 2 else VERSUS_SECONDS):
		_move_on()
	queue_redraw()


func _draw() -> void:
	if _part > 2:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(Style.INK, 0.55))
	if _part < 2:
		_draw_close_up(_part)
	else:
		_draw_versus()


## Shoots past the end a little and comes back.
func _arrive(t: float) -> float:
	var x := clampf(t, 0.0, 1.0) - 1.0
	return 1.0 + 2.2 * x * x * x + 1.2 * x * x


func _draw_close_up(side: int) -> void:
	var pet := pets[side]
	var come := _arrive(_age / 0.45)
	var way := 1.0 if side == 0 else -1.0
	var edge := 0.0 if side == 0 else size.x
	var middle := size.y * 0.5
	# A slanted band in the pet's colour, with speed lines.
	var band := PackedVector2Array([
		Vector2(0, middle - 210), Vector2(size.x, middle - 250),
		Vector2(size.x, middle + 210), Vector2(0, middle + 250)])
	draw_colored_polygon(band, pet.color.lerp(Style.INK, 0.12))
	for i in 14:
		var y := middle - 225 + i * 34.0
		var x := fposmod(i * 397.0 + _age * 1500.0 * way, size.x + 500.0) - 300.0
		draw_line(Vector2(x, y), Vector2(x + 210 + i % 4 * 50, y - 4), Color(1, 1, 1, 0.16), 5.0)
	draw_line(band[0], band[1], Style.INK, 12.0, true)
	draw_line(band[3], band[2], Style.INK, 12.0, true)

	var fierce_now := _age > 0.35 and _age < 1.5
	_draw_face(fierce[side] if fierce_now else calm[side],
		Vector2(edge + way * lerpf(-300.0, 290.0, come), middle + 40), 520.0, way)

	var words_x := 590.0 if side == 0 else size.x - 590.0 - 610.0
	var slide := (1.0 - _arrive((_age - 0.12) / 0.45)) * 700.0 * way
	_words(Vector2(words_x + slide, middle - 118), pet.name, 92, Style.SUN, 22)
	_words(Vector2(words_x + slide, middle - 68), "%s, the %s" % [pet.nickname, pet.species.to_lower()], 32, Color.WHITE, 12)
	if players:
		_words(Vector2(words_x + slide, middle + 172), "Played by %s" % players[side], 40, Style.SUN, 14)

	if _age > 0.35:
		var pop := _arrive((_age - 0.35) / 0.25)
		var box := Rect2(words_x, middle - 34, 610, 150)
		box = Rect2(box.get_center() - box.size * pop / 2.0, box.size * pop)
		var tail_x := box.position.x if side == 0 else box.end.x
		var tail := PackedVector2Array([Vector2(tail_x - way * 44, middle + 62), Vector2(tail_x + way * 12, middle + 16), Vector2(tail_x + way * 12, middle + 62)])
		draw_style_box(Style.box(Style.PAPER, 26, 6), box)
		draw_colored_polygon(tail, Style.PAPER)
		draw_polyline(PackedVector2Array([tail[1] - Vector2(way * 9, 0), tail[0], tail[2] - Vector2(way * 9, 0)]), Style.INK, 6.0, true)
		var shown := int((_age - 0.5) * LETTERS_PER_SECOND)
		if shown > 0:
			draw_multiline_string(get_theme_default_font(), Vector2(words_x + 28, middle + 12),
				_wrapped(_lines[side], shown), HORIZONTAL_ALIGNMENT_LEFT, 560, 30, -1, Style.INK)
	_words(Vector2(size.x / 2.0 - 90, size.y - 26), "Press to skip", 22, Color(1, 1, 1, 0.75), 8)


## Breaks lines before typing them out, so words don't jump to the next line.
func _wrapped(line: String, letters: int) -> String:
	var font := get_theme_default_font()
	var result := ""
	var row := ""
	for word in line.split(" "):
		if row and font.get_string_size(row + " " + word, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x > 555.0:
			result += row + "\n"
			row = word
		else:
			row = row + " " + word if row else word
	return (result + row).left(letters)


func _draw_versus() -> void:
	var come := _arrive(_age / 0.3)
	var lean := 90.0
	var middle := size.x / 2.0
	var left := PackedVector2Array([Vector2.ZERO, Vector2(middle + lean, 0), Vector2(middle - lean, size.y), Vector2(0, size.y)])
	var right := PackedVector2Array([Vector2(middle + lean, 0), Vector2(size.x, 0), size, Vector2(middle - lean, size.y)])
	var apart := (1.0 - come) * middle
	for side in 2:
		var half: PackedVector2Array = [left, right][side]
		var way := 1.0 if side == 0 else -1.0
		draw_set_transform(Vector2(-apart * way, 0))
		draw_colored_polygon(half, pets[side].color.lerp(Style.INK, 0.12))
		_draw_face(fierce[side], Vector2(middle - way * (middle * 0.52), size.y * 0.5), 480.0, way)
		var font := get_theme_default_font()
		var wide := font.get_string_size(pets[side].name, HORIZONTAL_ALIGNMENT_LEFT, -1, 72).x
		draw_set_transform(Vector2(-apart * way, 0))
		_words(Vector2(middle - way * (middle * 0.52) - wide / 2.0, size.y * 0.9), pets[side].name, 72, Color.WHITE, 20)
		if players:
			wide = font.get_string_size(players[side], HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x
			_words(Vector2(middle - way * (middle * 0.52) - wide / 2.0, size.y * 0.13), players[side], 44, Style.SUN, 16)
	draw_set_transform(Vector2.ZERO)
	draw_line(Vector2(middle + lean, 0), Vector2(middle - lean, size.y), Style.INK, 16.0, true)
	draw_line(Vector2(middle + lean, 0), Vector2(middle - lean, size.y), Style.SUN, 7.0, true)
	var pop := 1.0 + maxf(0.0, 0.5 - _age) * 2.4
	draw_set_transform(Vector2(middle, size.y * 0.5), -0.08, Vector2.ONE * pop)
	_words(Vector2(-92, 56), "VS", 160, Style.SUN, 40)
	draw_set_transform(Vector2.ZERO)


## `way` is -1 to face left.
func _draw_face(face: Texture2D, at: Vector2, wide: float, way: float) -> void:
	var big := face.get_size() * wide / face.get_width()
	draw_texture_rect(face, Rect2(at - big / 2.0, Vector2(big.x * way, big.y)), false)


func _words(at: Vector2, words: String, font_size: int, color: Color, outline: int) -> void:
	var font := get_theme_default_font()
	draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline, Style.INK)
	draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
