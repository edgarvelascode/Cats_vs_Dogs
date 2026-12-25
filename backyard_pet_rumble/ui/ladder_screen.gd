class_name LadderScreen
extends CanvasLayer
## The climb between two tournament fights: posts along the backyard fence, each
## with the rival waiting on it. Long tournaments show eight posts at a time.
## After the last fight it shows the champion instead.

signal fight_wanted
signal menu_wanted
signal new_climb_wanted

const GOLD := Color("ffc93c")
const SILVER := Color("cfd6e6")
const WOOD := Color("c98d55")
const GRASS := Color("4f8f3a")
const FACE := 98.0
const POSTS := 8

var ladder: Ladder
## True right after a win, so the pet hops up from the post before.
var just_won := false

## The first fight on this stretch of the fence, and how many there are.
var _first := 0
var _posts := POSTS

var _scene: Control
var _faces: Array[TextureRect] = []
var _climber: TextureRect
## The champion's dance.
var _rig: PetRig
var _dancer: Fighter


func _ready() -> void:
	_first = mini(ladder.step, ladder.fights() - 1) / POSTS * POSTS
	_posts = mini(POSTS, ladder.fights() - _first)
	# The Grand Rumble goes on after dark.
	var place := Location.YARD if ladder.cup == Ladder.Cup.BACKYARD else Location.NIGHT
	if ladder.cup == Ladder.Cup.HOLIDAY:
		place = Location.NIP if Season.look() != Season.Look.NEW_YEAR else Location.FIZZ
	add_child(Style.backdrop(Location.texture(place), Color(0.82, 0.82, 0.92)))
	# Everything is laid out on a 1280 x 720 page in the middle of the screen.
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_scene = Control.new()
	_scene.custom_minimum_size = Vector2(1280, 720)
	center.add_child(_scene)
	if ladder.is_finished():
		_show_champion()
	else:
		_show_climb()
	Festive.hang_over(self, Festive.Amount.SKY)


func _process(delta: float) -> void:
	if _rig:
		_rig.show_fighter(_dancer, 0.0, 0.0, delta)


func _show_climb() -> void:
	var rival := ladder.rival()
	_scene.draw.connect(_draw_fence)
	_add_label("%s: %s" % [tr(Ladder.NAMES[ladder.cup]), ladder.pet.name], 54, Style.SUN, Rect2(0, 14, 1280, 70), 18)
	for i in range(_first, _first + _posts):
		var face := _add_face(ladder.rivals[i], _on_post(i), FACE)
		_faces.append(face)
		if i < ladder.step:
			face.modulate = Color(0.55, 0.55, 0.62, 0.85)
		elif i > ladder.step:
			# Who comes later stays a secret.
			face.modulate = Color(0.12, 0.08, 0.16, 0.9)
		if Ladder.is_secret(ladder.rivals[i].name):
			# A hidden pet doesn't even show its shape.
			face.texture = null
			_add_label("?", 84, Style.SUN, Rect2(_on_post(i).x - 50, _on_post(i).y - 104, 100, 100), 24)
		_add_label(str(i + 1), 28, Style.PAPER, Rect2(_post(i).x - 40, _post(i).y + 22, 80, 40), 12)

	_climber = _add_face(ladder.pet, _beside(ladder.step), FACE)
	if just_won and ladder.step > _first:
		_hop_up(ladder.step)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Style.box(Style.PAPER, 20, 5))
	card.position = Vector2(40, 104)
	card.custom_minimum_size = Vector2(500, 0)
	_scene.add_child(card)
	var column := VBoxContainer.new()
	card.add_child(column)
	var is_secret := Ladder.is_secret(rival.name)
	column.add_child(Style.label(tr("Fight %d of %d: %s") % [
		ladder.step + 1, ladder.fights(), "???" if is_secret else rival.name], 34))
	var about := Style.label("%s. %s" % [ladder.note(), tr(rival.about)], 23)
	if is_secret:
		about.text = "Somebody has been watching this climb. There's a light on over there, and something is moving."
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.custom_minimum_size.x = 450
	column.add_child(about)
	var place := Location.home(rival)
	var where := HBoxContainer.new()
	where.visible = not is_secret
	where.add_theme_constant_override("separation", 14)
	column.add_child(where)
	var view := TextureRect.new()
	view.texture = Location.thumbnail(place)
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.custom_minimum_size = Vector2(156, 78)
	where.add_child(view)
	where.add_child(Style.label(tr("At %s's place:\n%s") % [rival.name, tr(Location.NAMES[place])], 22))

	var go := Style.button("Go and see!" if is_secret else tr("Fight %s!") % rival.name, Style.HEAVY, 36)
	go.pressed.connect(fight_wanted.emit)
	var menu := Style.button("Menu", Style.PAPER, 26)
	menu.pressed.connect(menu_wanted.emit)
	var buttons: Array[Button] = [go, menu]
	if ladder.step > 0:
		var again := Style.button("Start over", Style.PAPER, 26)
		again.pressed.connect(_ask_to_start_over.bind(again))
		buttons.append(again)
	_add_buttons(buttons)
	go.grab_focus()


## The first press asks, the second one does it.
func _ask_to_start_over(button: Button) -> void:
	if button.text == "Start over":
		button.text = "Lose this climb?"
	else:
		new_climb_wanted.emit()


func _show_champion() -> void:
	var gold := ladder.losses == 0
	_add_label(tr(["%s rules the backyard!", "%s beat everyone!", "%s is the brawliest of the season!"][ladder.cup]) % ladder.pet.name, 66, Style.SUN, Rect2(0, 26, 1280, 90), 22)
	var apart := minf(132.0, 1160.0 / ladder.fights())
	for i in ladder.fights():
		var x := 640.0 + (i - (ladder.fights() - 1) / 2.0) * apart
		var face := _add_face(ladder.rivals[i], Vector2(x, 590), minf(96.0, apart * 1.1))
		face.modulate = Color(0.75, 0.75, 0.82)
	var story := Style.label(ladder.pet.ending, 24)
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	story.custom_minimum_size.x = 500
	var page := PanelContainer.new()
	page.add_theme_stylebox_override("panel", Style.box(Style.PAPER, 22, 5))
	page.add_child(story)
	var column := VBoxContainer.new()
	column.position = Vector2(620, 176)
	column.add_theme_constant_override("separation", 12)
	column.add_child(page)
	_scene.add_child(column)
	_dancer = Fighter.new(ladder.pet)
	_dancer.act_out(Fighter.State.WON)
	_rig.dances = true
	_rig = ladder.pet.rig.instantiate()
	_rig.scale = Vector2.ONE * 0.98
	_rig.position = Vector2(330, 480)
	_scene.add_child(_rig)
	var collar := make_collar(GOLD if gold else SILVER, 46.0)
	collar.position = Vector2(560, 190)
	_scene.add_child(collar)
	_add_label(tr("All %d beaten without a loss. That earns the gold collar!" if gold else
		"All %d beaten! Do it without a loss for the gold collar.") % ladder.fights(),
		26, Style.PAPER, Rect2(0, 118, 1280, 40), 12)
	var again := Style.button("Climb again", Style.HEAVY, 36)
	again.pressed.connect(new_climb_wanted.emit)
	var menu := Style.button("Menu", Style.PAPER, 26)
	menu.pressed.connect(menu_wanted.emit)
	_add_buttons([again, menu])
	again.grab_focus()


## Top of a post. The fence climbs from the lower left to the upper right.
func _post(index: int) -> Vector2:
	var along := (index - _first) * 7.0 / (_posts - 1)
	return Vector2(166.0 + along * 142.0, 566.0 - along * 38.0)


func _on_post(index: int) -> Vector2:
	return _post(index) + Vector2(0, 8)


## Where the climbing pet stands: on the rail, just before the next rival.
func _beside(index: int) -> Vector2:
	return _post(index) + Vector2(-74, 46)


func _hop_up(index: int) -> void:
	var from := _beside(index - 1)
	var to := _beside(index)
	var place := func(t: float) -> void:
		var at := from.lerp(to, t) - Vector2(0, sin(t * PI) * 130.0)
		_climber.position = at - Vector2(FACE / 2.0, FACE)
	place.call(0.0)
	var hop := create_tween()
	hop.tween_interval(0.35)
	hop.tween_method(place, 0.0, 1.0, 0.6)


func _draw_fence() -> void:
	var first := _post(_first) - Vector2(420, -112)
	var last := _post(_first + _posts - 1) + Vector2(420, -112)
	for drop: float in [44.0, 104.0]:
		var rail := PackedVector2Array([first + Vector2(0, drop), last + Vector2(0, drop),
			last + Vector2(0, drop + 24), first + Vector2(0, drop + 24)])
		_scene.draw_colored_polygon(rail, WOOD.darkened(0.12))
		rail.append(rail[0])
		_scene.draw_polyline(rail, Style.INK, 5.0, true)
	for i in range(_first, _first + _posts):
		var top := _post(i)
		var fill := WOOD
		if i < ladder.step:
			fill = GRASS.lightened(0.2)
		elif i == ladder.step:
			fill = Style.SUN
		var post := PackedVector2Array([top + Vector2(-30, 14), top + Vector2(-16, 0), top + Vector2(16, 0),
			top + Vector2(30, 14), top + Vector2(30, 190), top + Vector2(-30, 190)])
		_scene.draw_colored_polygon(post, fill)
		post.append(post[0])
		_scene.draw_polyline(post, Style.INK, 6.0, true)


## A collar with a tag, also used on the menu's pet cards. It is twice `half`
## wide, and its position is the middle of its top edge.
static func make_collar(color: Color, half: float) -> Control:
	var result := Control.new()
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.draw.connect(func() -> void:
		var points := PackedVector2Array()
		for i in 13:
			var t := i / 12.0 * 2.0 - 1.0
			points.append(Vector2(t * half, (1.0 - t * t) * half * 0.36))
		result.draw_polyline(points, Style.INK, half * 0.42, true)
		result.draw_polyline(points, color, half * 0.24, true)
		var tag := Vector2(0, half * 0.62)
		result.draw_circle(tag, half * 0.27, Style.INK, true, -1.0, true)
		result.draw_circle(tag, half * 0.18, color.lightened(0.25), true, -1.0, true))
	return result


## A pet's face, `size` pixels wide, resting on `feet`.
func _add_face(pet: PetData, feet: Vector2, size: float) -> TextureRect:
	var face := TextureRect.new()
	face.texture = pet.portrait
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	face.position = feet - Vector2(size / 2.0, size)
	face.size = Vector2.ONE * size
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scene.add_child(face)
	return face


func _add_label(text: String, size: int, color: Color, area: Rect2, outline: int) -> void:
	var label := Style.label(text, size, color, outline)
	label.position = area.position
	label.size = area.size
	_scene.add_child(label)


func _add_buttons(buttons: Array[Button]) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	row.position = Vector2(0, 622)
	row.size = Vector2(1280, 80)
	_scene.add_child(row)
	for button in buttons:
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(button)
