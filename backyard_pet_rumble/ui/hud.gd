class_name Hud
extends Control
## Life, meter, specials, round wins and the clock.

const EDGE := 40.0
const BAR := Vector2(470, 34)
const METER := Vector2(270, 16)

var fight: Fight
## Online, the pet that is played on this device, or -1.
var mine := -1
## Who plays the left and the right pet, when that needs saying.
var players: Array[String] = []

## The pale part of a life bar, which trails behind the real one.
var _trail := [1.0, 1.0]
var _clock := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_clock += delta
	for i in 2:
		var share := fight.pets[i].life / fight.pets[i].pet.life
		_trail[i] = share if share > _trail[i] else move_toward(_trail[i], share, delta * 0.35)
	queue_redraw()


func _draw() -> void:
	for side in 2:
		_draw_side(side)
	var middle := Vector2(size.x / 2.0, 58)
	draw_circle(middle, 44, Style.INK)
	draw_circle(middle, 38, Color.WHITE)
	var hurry := fight.seconds_left() <= 10
	_words(middle + Vector2(0, 13), str(fight.seconds_left()), 38, Style.HEAVY if hurry else Style.INK, 0.5)


func _draw_side(side: int) -> void:
	var fighter := fight.pets[side]
	var share := fighter.life / fighter.pet.life
	_bar(side, 32, BAR, _trail[side], Color("ffd9a8"), true)
	_bar(side, 32, BAR, share, Color("4caf50") if share > 0.35 else Color("e5533f"), false)
	var glow := fighter.has_big_move() and fmod(_clock, 0.5) < 0.25
	_bar(side, 74, METER, fighter.meter / Fighter.FULL_METER, Color.WHITE if glow else Style.SUN, true)

	var align := 0.0 if side == 0 else 1.0
	_words(Vector2(_at(side, 0), 124), fighter.pet.name + (" (you)" if side == mine else " (%s)" % players[side] if players else ""), 30, Style.SUN if side == mine else Color.WHITE, align, 10)
	if fighter.has_big_move():
		_words(Vector2(_at(side, METER.x + 12), 92), "BIG MOVE!", 19, Style.SUN, align, 8)
	else:
		_words(Vector2(_at(side, METER.x + 12), 92), _status(fighter), 20, Color.WHITE, align, 8)

	for i in Fight.ROUNDS_TO_WIN:
		var at := Vector2(_at(side, BAR.x - 14 - i * 34), 86)
		draw_circle(at, 13, Style.INK)
		draw_circle(at, 9, Style.SUN if fight.wins[side] > i else Color("8d8794"))

	var specials := [fighter.pet.special_1, fighter.pet.special_2]
	for i in 2:
		var at := Vector2(_at(side, 18 + i * 44), 152)
		var ready := fighter.recharge_share(specials[i])
		if ready >= 1.0 and not fighter.can_use(specials[i], fight.pets[1 - side]):
			ready = 0.0 # Nothing to copy, or no seeds to spit.
		draw_circle(at, 17, Style.INK)
		draw_arc(at, 8, -PI / 2, -PI / 2 + TAU * ready, 24,
			Style.SPECIAL.lightened(0.35) if ready >= 1.0 else Color("8d8794"), 12)
		_words(at + Vector2(0, 6), str(i + 1), 17, Color.WHITE, 0.5, 5)

	var toss: Texture2D = fighter.pet.toss.texture
	for i in Fighter.MAX_TOSSES:
		var tint := Color.WHITE if i < fighter.tosses_left else Color(0.1, 0.08, 0.12, 0.45)
		draw_set_transform(Vector2(_at(side, 118 + i * 46), 152), -0.5, Vector2.ONE * 0.19)
		draw_texture(toss, -toss.get_size() / 2.0, tint)
	draw_set_transform(Vector2.ZERO)


## What is happening to this pet right now, in a word or two.
func _status(fighter: Fighter) -> String:
	if fighter.is_stalking():
		return "Stalking"
	if fighter.tucked_frames > 0:
		return "Tucked in"
	if fighter.poison_frames > 0:
		return "Stinky"
	if fighter.slow_frames > 0:
		return "Slowed"
	if fighter.is_regrowing():
		return "Healing"
	if fighter.pet.specialty == PetData.Specialty.CHEEK_STASH:
		return "Seeds %d" % fighter.stash
	return ""


## Distance in from this side's edge of the screen.
func _at(side: int, inset: float) -> float:
	return EDGE + inset if side == 0 else size.x - EDGE - inset


func _bar(side: int, y: float, bar: Vector2, share: float, color: Color, frame: bool) -> void:
	var left := EDGE if side == 0 else size.x - EDGE - bar.x
	if frame:
		draw_rect(Rect2(left - 5, y - 5, bar.x + 10, bar.y + 10), Style.INK)
		draw_rect(Rect2(left, y, bar.x, bar.y), Color("5d5366"))
	var width := bar.x * clampf(share, 0.0, 1.0)
	# Bars empty towards the outside edge, so both read from the middle.
	draw_rect(Rect2(left if side == 0 else left + bar.x - width, y, width, bar.y), color)


func _words(at: Vector2, words: String, font_size: int, color: Color, align: float, outline := 0) -> void:
	var font := get_theme_default_font()
	var width := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	at.x -= width * align
	if outline:
		draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline, Style.INK)
	draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
