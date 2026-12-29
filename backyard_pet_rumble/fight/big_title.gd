class_name BigTitle
extends Control
## The name of a Big Move on a slanted band across the screen, for as long as the
## pet takes to wind up for it.

const LASTS := 0.95
const HIGH := 86.0
const FONT_SIZE := 64

var title := ""
var color := Style.HEAVY
## Comes in from the side of the pet: 1 from the left.
var way := 1

var _age := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	offset_top = 168
	offset_bottom = 168 + HIGH
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Out of the way of whatever comes next.
func leave() -> void:
	_age = maxf(_age, LASTS - 0.16)


func _process(delta: float) -> void:
	_age += delta
	if _age >= LASTS:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var come := ease(clampf(_age / 0.14, 0.0, 1.0), 0.4)
	var gone := clampf((_age - LASTS + 0.16) / 0.16, 0.0, 1.0)
	var middle := HIGH / 2.0
	var high := middle * (1.0 - gone)
	for band: Array in [[high + 7.0, Style.INK], [high, color]]:
		var from := 0.0 if way > 0 else size.x
		var to := from + way * size.x * come
		draw_colored_polygon(PackedVector2Array([
			Vector2(from, middle - band[0] - 12.0), Vector2(to, middle - band[0] + 12.0),
			Vector2(to, middle + band[0] + 12.0), Vector2(from, middle + band[0] - 12.0)]), band[1])
	if gone > 0.0:
		return
	var font := get_theme_default_font()
	var wide := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	# Rushes in, and then drifts on slowly.
	var x := size.x / 2.0 - wide / 2.0 + way * (-size.x * 0.7 * (1.0 - come) + 50.0 * (_age - 0.4))
	var at := Vector2(x, middle + FONT_SIZE * 0.35)
	draw_string_outline(font, at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, 24, Style.INK)
	draw_string(font, at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color.WHITE)
