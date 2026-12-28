class_name Hud
extends Control
## Life, meter, specials, round wins and the clock.

const BAR := Vector2(470, 34)
const METER := Vector2(270, 16)
## Behind the words and the lights, or bright places would swallow them.
const SHADE := Color(Style.INK, 0.5)
## Blue and orange look different to everybody, and stripes help on top of that.
const WELL := Color("43b4ff")
const LOW := Color("ff7a1f")
## Share of the life bar below which it counts as low.
const DANGER := 0.35

var fight: Fight
## Online, the pet that is played on this device, or -1.
var mine := -1
## Who plays the left and the right pet, when that needs saying.
var players: Array[String] = []
## Each side's frames: for the name, then for the life bar. See Frames.
var frames: Array[Vector2i] = [Vector2i.ZERO, Vector2i.ZERO]

## The pale part of a life bar, which trails behind the real one.
var _trail := [1.0, 1.0]
var _clock := 0.0
## Which pet each side showed last, so that a tag swap starts a fresh bar.
var _shown: Array[Fighter] = [null, null]
## How far the bars stay from the sides of the screen.
var _edge := 40.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_clock += delta
	for i in 2:
		var share := fight.pets[i].life / fight.pets[i].pet.life
		var is_new := _shown[i] != fight.pets[i]
		_shown[i] = fight.pets[i]
		_trail[i] = share if is_new or share > _trail[i] else move_toward(_trail[i], share, delta * 0.35)
	queue_redraw()


func _draw() -> void:
	_edge = maxf(40.0, SafeArea.side(self) + 10.0)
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
	var well := Rect2(Vector2(_edge if side == 0 else size.x - _edge - BAR.x, 32), BAR)
	_draw_shade(side, 190.0 if frames[side].x else 176.0)
	Frames.draw_bar(self, well, frames[side].y, side == 0)
	_bar(side, 32, BAR, _trail[side], Color("ffd9a8"), frames[side].y == 0)
	_bar(side, 32, BAR, share, WELL if share > DANGER else LOW, false)
	_mark_life(side, share)
	var glow := fighter.has_big_move() and fmod(_clock, 0.5) < 0.25
	_bar(side, 74, METER, fighter.meter / Fighter.FULL_METER, Color.WHITE if glow else Style.SUN, true)

	var align := 0.0 if side == 0 else 1.0
	var who := fighter.pet.name + (" (%s)" % players[side] if players else tr(" (you)") if side == mine else "")
	var inset := 0.0
	if frames[side].x:
		inset = 14.0
		var width := get_theme_default_font().get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x
		Frames.draw_name(self, Rect2(_at(side, 8) - (0.0 if side == 0 else width + 14.0), 104, width + 14.0, 28), frames[side].x)
	_words(Vector2(_at(side, inset), 126 if inset else 124), who, 27 if inset else 30, Style.SUN if side == mine else Color.WHITE, align, 10)
	if fighter.has_big_move():
		var shout := tr("BIG MOVE!")
		# Other languages need more room than there is before the round lights.
		var room := BAR.x - 14 - (fight.rounds_to_win - 1) * 34 - 13 - METER.x - 12 - 6
		var width := get_theme_default_font().get_string_size(shout, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		_words(Vector2(_at(side, METER.x + 12), 92), shout, floori(24 * minf(1.0, room / width)), Style.SUN, align, 8)
	else:
		var status := _status(fighter)
		_words(Vector2(_at(side, METER.x + 12), 92), status, 24 if status.length() < 10 else 20, Color.WHITE, align, 8)

	for i in fight.rounds_to_win:
		var at := Vector2(_at(side, BAR.x - 14 - i * 34), 86)
		draw_circle(at, 13, Style.INK)
		draw_circle(at, 9, Style.SUN if fight.wins[side] > i else Color("8d8794"))

	Frames.draw_bar_lights(self, well, frames[side].y, _clock, side == 0)
	var specials := [fighter.pet.special_1, fighter.pet.special_2]
	var row := 166.0 if frames[side].x else 152.0
	for i in 2:
		var at := Vector2(_at(side, 20 + i * 48), row)
		var ready := fighter.recharge_share(specials[i])
		if ready >= 1.0 and not fighter.can_use(specials[i], fight.pets[1 - side]):
			ready = 0.0 # Nothing to copy, or no seeds to spit.
		draw_circle(at, 20, Style.INK)
		draw_circle(at, 16, Style.SPECIAL if ready >= 1.0 else Color("5d5366"))
		if ready < 1.0:
			draw_arc(at, 8, -PI / 2, -PI / 2 + TAU * ready, 24, Color("8d8794"), 16)
		MoveIcon.draw(self, specials[i], at, 1.0 if side == 0 else -1.0, Color.WHITE if ready >= 1.0 else Color(1, 1, 1, 0.55))

	var toss: Texture2D = fighter.pet.toss.texture
	for i in Fighter.MAX_TOSSES:
		var tint := Color.WHITE if i < fighter.tosses_left else Color(0.1, 0.08, 0.12, 0.45)
		draw_set_transform(Vector2(_at(side, 126 + i * 46), row), -0.5, Vector2.ONE * 0.19)
		draw_texture(toss, -toss.get_size() / 2.0, tint)
	draw_set_transform(Vector2.ZERO)
	if fight.is_tag():
		_draw_partner(side, row + 44.0)


func _draw_shade(side: int, bottom: float) -> void:
	var shade := StyleBoxFlat.new()
	shade.bg_color = SHADE
	shade.set_corner_radius_all(14)
	# Narrower below, where there is only the name and what is left to throw.
	for part: Vector3 in [Vector3(23, 104, BAR.x + 18.0), Vector3(104, bottom, METER.x + 18.0)]:
		var is_low := part.x > 100.0
		shade.corner_radius_top_left = 0 if is_low else 14
		shade.corner_radius_top_right = shade.corner_radius_top_left
		shade.corner_radius_bottom_left = 0 if not is_low and side == 0 else 14
		shade.corner_radius_bottom_right = 0 if not is_low and side == 1 else 14
		draw_style_box(shade, Rect2(_edge - 9.0 if side == 0 else size.x - _edge + 9.0 - part.z, part.x, part.z, part.y - part.x))


## The pet that is waiting: its face and how much life it has left.
func _draw_partner(side: int, y: float) -> void:
	var waiting := fight.bench[side]
	var face := Vector2(_at(side, 22), y)
	draw_circle(face, 24, Style.INK)
	draw_circle(face, 20, waiting.pet.color.lightened(0.5))
	var picture: Texture2D = waiting.pet.portrait
	var shrink := 38.0 / maxf(picture.get_width(), picture.get_height())
	var area := Rect2(face - picture.get_size() * shrink / 2.0, picture.get_size() * shrink)
	draw_texture_rect(picture, area, false, Color(0.4, 0.38, 0.45) if waiting.life <= 0.0 else Color.WHITE)
	var share := clampf(waiting.life / waiting.pet.life, 0.0, 1.0)
	var left := _at(side, 52) if side == 0 else _at(side, 52) - 130.0
	draw_rect(Rect2(left - 4, y - 10, 138, 20), Style.INK)
	draw_rect(Rect2(left, y - 6, 130, 12), Color("5d5366"))
	draw_rect(Rect2(left if side == 0 else left + 130.0 * (1.0 - share), y - 6, 130.0 * share, 12), WELL if share > DANGER else LOW)


## Notches at every quarter, and moving stripes when it gets dangerous.
func _mark_life(side: int, share: float) -> void:
	var left := _edge if side == 0 else size.x - _edge - BAR.x
	for quarter in [0.25, 0.5, 0.75]:
		var x: float = left + BAR.x * quarter
		draw_line(Vector2(x, 32), Vector2(x, 32 + BAR.y), Color(Style.INK, 0.45), 3.0)
	if share > DANGER or share <= 0.0:
		return
	var width := BAR.x * share
	var from := left if side == 0 else left + BAR.x - width
	var shift := fmod(_clock * 24.0, 24.0)
	for i in range(-2, ceili(width / 24.0) + 1):
		var x := from + i * 24.0 + shift
		var stripe := PackedVector2Array([Vector2(x + 14, 32), Vector2(x + 26, 32), Vector2(x + 12, 32 + BAR.y), Vector2(x, 32 + BAR.y)])
		for corner in 4:
			stripe[corner].x = clampf(stripe[corner].x, from, from + width)
		draw_primitive(stripe, [Color(1, 1, 1, 0.4)], [])


## What is happening to this pet right now, in a word or two.
func _status(fighter: Fighter) -> String:
	if fighter.is_stalking():
		return tr("Stalking")
	if fighter.tucked_frames > 0:
		return tr("Tucked in")
	if fighter.poison_frames > 0:
		return tr("Stinky")
	if fighter.slow_frames > 0:
		return tr("Slowed")
	if fighter.is_regrowing():
		return tr("Healing")
	if fighter.is_undead():
		return tr("Dead in %d") % ceili(fighter.last_breath / 60.0)
	if fighter.pieces_frames > 0:
		return tr("In pieces")
	if fighter.pet.borrowed:
		return tr(fighter.heavy.title)
	if fighter.pet.specialty == PetData.Specialty.CHEEK_STASH:
		return tr("Seeds %d") % fighter.stash
	if fighter.is_lit():
		return tr("BOOM next!")
	if fighter.pet.specialty == PetData.Specialty.COUNTDOWN:
		return tr("Boom in %d") % ceili(fighter.fuse / 60.0)
	if fighter.pet.specialty == PetData.Specialty.NAUGHTY_LIST:
		return tr("Naughty %d/3") % ((fighter.specials + 2) % 3 + 1 if fighter.specials else 0)
	return ""


## Distance in from this side's edge of the screen.
func _at(side: int, inset: float) -> float:
	return _edge + inset if side == 0 else size.x - _edge - inset


func _bar(side: int, y: float, bar: Vector2, share: float, color: Color, frame: bool) -> void:
	var left := _edge if side == 0 else size.x - _edge - bar.x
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
