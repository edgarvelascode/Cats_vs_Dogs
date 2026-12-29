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
const YARD_TOP := -190
const YARD_BOTTOM := 930
const YARD_LEFT := -480
const YARD_RIGHT := 1760


## A text in the player's language. Labels and buttons translate fixed texts by
## themselves. This is for texts with something filled in, and for drawn ones.
static func say(text: String) -> String:
	return String(TranslationServer.translate(text))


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
	if Season.is_on():
		result.add_child(Festive.trim_for(text.length()))
	return result


## Takes the holiday trim off a card, where it would hang over the pictures.
static func untrim(button: Button) -> void:
	var trim := button.get_node_or_null("Trim")
	if trim:
		trim.free()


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


## Paper and ink for a field to type in.
static func dress_field(field: LineEdit) -> void:
	field.add_theme_font_size_override("font_size", 44)
	field.add_theme_color_override("font_color", INK)
	field.add_theme_color_override("font_placeholder_color", Color(INK, 0.4))
	field.add_theme_color_override("caret_color", HEAVY)
	field.add_theme_color_override("font_uneditable_color", INK)
	for state in ["normal", "focus", "read_only"]:
		field.add_theme_stylebox_override(state, box(PAPER))


## A button with room for a picture and a name under it.
static func card(size: Vector2, font_size: int) -> Button:
	var result := button("", PAPER)
	result.custom_minimum_size = size
	var picture := TextureRect.new()
	picture.name = "Picture"
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	picture.offset_bottom = -font_size * 1.6
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.add_child(picture)
	var title := label("", font_size)
	title.name = "Title"
	title.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	title.offset_top = -font_size * 1.6
	title.offset_bottom = -6
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	result.add_child(title)
	var question := label("?", 170, SUN, 24)
	question.name = "Question"
	question.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	question.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	question.offset_bottom = -font_size * 1.4
	question.visible = false
	result.add_child(question)
	return result


## Gives a card a colour, and a thick border when it is the chosen one.
static func mark(on: Button, picked: bool, fill: Color) -> void:
	var style := box(SUN if picked else fill, 18, 8 if picked else 4)
	on.add_theme_stylebox_override("normal", style)
	on.add_theme_stylebox_override("hover", style)


## For the names of pets on small cards. They are all equally big, and a long one
## is written narrower.
static func fit_name(on: Label, width: float) -> void:
	const SIZE := 21
	var font := on.get_theme_default_font()
	var wide := font.get_string_size(say(on.text), HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
	var share := width / wide
	on.add_theme_font_size_override("font_size", SIZE)
	if share < 1.0:
		var narrow := FontVariation.new()
		narrow.base_font = font
		narrow.variation_transform = Transform2D(Vector2(share, 0), Vector2(0, 1), Vector2.ZERO)
		# The letters shrink, but not the steps between them.
		narrow.spacing_glyph = -ceili((wide - width) / say(on.text).length())
		narrow.spacing_space = 5 # Two words have to stay two words.
		on.add_theme_font_override("font", narrow)
	else:
		on.remove_theme_font_override("font")


## Makes a text smaller until it fits into `width`.
static func fit(on: Label, width: float, most: int) -> void:
	var wide := on.get_theme_default_font().get_string_size(say(on.text), HORIZONTAL_ALIGNMENT_LEFT, -1, most).x
	on.add_theme_font_size_override("font_size", mini(most, floori(most * width / maxf(wide, 1.0))))


## The same corners on every screen: the way back at the top left, and at the
## bottom right, under the thumb, what the screen is for. `buttons` go from left
## to right, so the main one comes last. Returns the button that leads back.
static func corners(screen: Node, go_back: Callable, buttons: Array[Button] = []) -> Button:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(center)
	var page := Control.new()
	page.custom_minimum_size = Vector2(1280, 720)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(page)
	var back := back_button(go_back)
	page.add_child(back)
	page.add_child(foot(buttons))
	return back


static func back_button(go_back: Callable, text := "Back") -> Button:
	var back := button(text, PAPER, 28)
	back.name = "Back"
	back.position = Vector2(40, 20)
	back.custom_minimum_size = Vector2(120, 62)
	back.pressed.connect(go_back)
	return back


## A row of buttons that ends at the bottom right of a page of 1280 x 720.
static func foot(buttons: Array[Button]) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 16)
	row.position = Vector2(40, 622)
	row.size = Vector2(1200, 76)
	for one in buttons:
		one.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(one)
	return row


## Two pets in the ring of the start screen's picture, for pages that would
## leave it empty.
static func stand_in_ring(screen: Node) -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(center)
	var page := Control.new()
	page.custom_minimum_size = Vector2(1280, 720)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(page)
	var pair: Array[PetData] = [load("res://pets/biscuit/biscuit.tres"), load("res://pets/marmalade/marmalade.tres")]
	for i in 2:
		var model := PetModel.new(pair[i], Wardrobe.look_of(pair[i].name), 1 - i * 2)
		model.position = Vector2(490 + i * 300, 640)
		model.scale = Vector2.ONE * 1.1
		page.add_child(model)


## A picture that covers the whole screen, whatever its shape.
static func backdrop(texture: Texture2D, tint := Color.WHITE) -> TextureRect:
	var result := TextureRect.new()
	result.texture = texture
	result.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	result.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	result.set_anchors_preset(Control.PRESET_FULL_RECT)
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.modulate = tint
	return result
