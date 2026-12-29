class_name BadgesScreen
extends CanvasLayer
## The achievements: what has been done, how far along the rest is, and the
## hats that they open.

signal back_wanted

const ROW := Vector2(610, 62)
const DONE := Color("c9f0b8")


func _ready() -> void:
	add_child(Style.backdrop(preload("res://art/start.jpg"), Color(0.62, 0.58, 0.74)))
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var page := Control.new()
	page.custom_minimum_size = Vector2(1280, 720)
	center.add_child(page)
	var title := Style.label("Achievements", 54, Style.SUN, 20)
	title.position = Vector2(0, 8)
	title.size = Vector2(1280, 70)
	page.add_child(title)
	var earned := Badges.earned()
	Badges.look()
	var tally := Style.label(tr("Done: %d of %d") % [earned, Badges.LIST.size()], 26, Style.PAPER, 12)
	tally.position = Vector2(930, 28)
	tally.size = Vector2(310, 40)
	tally.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	page.add_child(tally)
	var back := Style.back_button(go_back)
	page.add_child(back)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.position = Vector2(24, 88)
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 7)
	page.add_child(grid)
	for i in Badges.LIST.size():
		grid.add_child(_make_row(i))
	_add_prizes(page, earned)
	back.grab_focus.call_deferred()


func _make_row(index: int) -> Control:
	var is_done := Badges.is_earned(index)
	var row := Panel.new()
	row.custom_minimum_size = ROW
	row.add_theme_stylebox_override("panel", Style.box(DONE if is_done else Style.PAPER, 14, 3))
	var name_tag := Style.label(Badges.LIST[index][0], 24)
	var medal := TextureRect.new()
	medal.texture = StartScreen.BADGES_PICTURE
	medal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	medal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	medal.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	medal.position = Vector2(10, 6)
	medal.size = Vector2(50, 50)
	medal.modulate = Color.WHITE if is_done else Color(0.25, 0.2, 0.3, 0.3)
	row.add_child(medal)
	name_tag.position = Vector2(68, 2)
	name_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.add_child(name_tag)
	var about := Style.label(Badges.LIST[index][1], 22)
	Style.fit(about, ROW.x - 200.0, 22)
	about.position = Vector2(68, 30)
	about.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.add_child(about)
	var count := Style.label("Done!" if is_done else "%d / %d" % [Badges.progress(index), Badges.LIST[index][2]], 24)
	count.position = Vector2(ROW.x - 138, 14)
	count.size = Vector2(120, 34)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(count)
	return row


## The hats and belts along the bottom, dim until enough is done.
func _add_prizes(page: Control, earned: int) -> void:
	var paper := PanelContainer.new()
	var box := Style.box(Style.PAPER, 14, 3)
	box.content_margin_top = 0
	box.content_margin_bottom = 0
	paper.add_theme_stylebox_override("panel", box)
	paper.position = Vector2(24, 646)
	paper.size = Vector2(1232, 68)
	page.add_child(paper)
	var strip := HBoxContainer.new()
	strip.alignment = BoxContainer.ALIGNMENT_CENTER
	strip.add_theme_constant_override("separation", 12)
	paper.add_child(strip)
	strip.add_child(Style.label("Prizes:", 26))
	for what: Array in Wardrobe.ITEMS + Wardrobe.BELTS:
		if what[2] != Wardrobe.By.BADGES:
			continue
		var picture := TextureRect.new()
		picture.texture = load("res://art/wear/%s.png" % what[1])
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		picture.custom_minimum_size = Vector2(62, 62)
		if earned < what[3]:
			picture.modulate = Color(0.25, 0.2, 0.3, 0.55)
		strip.add_child(picture)
		picture.tooltip_text = tr(what[0])
		strip.add_child(Style.label("(%d)" % what[3], 22))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()


func go_back() -> void:
	back_wanted.emit()
