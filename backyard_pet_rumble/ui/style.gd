class_name Style
extends RefCounted
## Colours and widgets shared by every screen.

const INK := Color("2b2230")
const PAPER := Color("fff6e3")
const SUN := Color("f6b52c")
const QUICK := Color("2f8f5b")
const HEAVY := Color("c43d3a")
const SPECIAL := Color("3569c4")
const GUARD := Color("6d5a86")
const TOSS := Color("9c6b3f")
const BIG := Color("e08a12")

## Edges of the yard picture during a fight.
const YARD_TOP := -240
const YARD_BOTTOM := 840
const YARD_LEFT := -224
const YARD_RIGHT := 1504


static func box(fill: Color, radius := 18, border := 5) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = INK
	style.set_border_width_all(border)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 10
	style.content_margin_bottom = 12
	return style


static func button(text: String, fill := SUN, size := 32) -> Button:
	var result := Button.new()
	result.text = text
	result.add_theme_font_size_override("font_size", size)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		result.add_theme_color_override(state, INK if fill.get_luminance() > 0.4 else Color.WHITE)
	result.add_theme_stylebox_override("normal", box(fill))
	result.add_theme_stylebox_override("hover", box(fill.lightened(0.18)))
	result.add_theme_stylebox_override("pressed", box(fill.darkened(0.12)))
	var focus := box(Color.TRANSPARENT)
	focus.draw_center = false
	focus.border_color = Color.WHITE
	focus.set_expand_margin_all(4)
	result.add_theme_stylebox_override("focus", focus)
	return result


static func label(text: String, size := 28, color := INK, outline := 0) -> Label:
	var result := Label.new()
	result.text = text
	result.add_theme_font_size_override("font_size", size)
	result.add_theme_color_override("font_color", color)
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if outline:
		result.add_theme_constant_override("outline_size", outline)
		result.add_theme_color_override("font_outline_color", INK)
	return result


## The yard, placed so the pets' feet sit on the sandy path.
static func yard() -> Sprite2D:
	var result := Sprite2D.new()
	result.texture = preload("res://art/yard.jpg")
	result.centered = false
	result.position = Vector2(YARD_LEFT, YARD_TOP)
	result.scale = Vector2.ONE * 0.9
	return result
