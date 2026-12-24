class_name DressScreen
extends CanvasLayer
## The wardrobe: a color and something to wear for one pet.

signal back_wanted

const TILE := Vector2(118, 112)

var pet: PetData

var _look: Vector2i
var _rig: PetRig
var _actor: Fighter
var _colors: Array[Button] = []
var _items: Array[Button] = []
var _hint: Label


func _ready() -> void:
	_look = Wardrobe.look_of(pet.name)
	add_child(Style.backdrop(Location.texture(Location.home(pet)), Color(0.8, 0.8, 0.88)))
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var page := Control.new()
	page.custom_minimum_size = Vector2(1280, 720)
	center.add_child(page)
	_actor = Fighter.new(pet)
	_rig = pet.rig.instantiate()
	_rig.scale = Vector2.ONE * 1.35
	_rig.position = Vector2(270, 620)
	page.add_child(_rig)
	var title := Style.label(tr("%s's wardrobe") % pet.name, 54, Style.SUN, 20)
	title.position = Vector2(0, 14)
	title.size = Vector2(1280, 70)
	page.add_child(title)

	var column := VBoxContainer.new()
	column.position = Vector2(494, 100)
	column.add_theme_constant_override("separation", 10)
	page.add_child(column)
	column.add_child(_make_heading("Color"))
	var colors := HBoxContainer.new()
	colors.add_theme_constant_override("separation", 10)
	column.add_child(colors)
	for i in Wardrobe.COLORS.size():
		var tile := _make_tile(Wardrobe.COLORS[i][0], Wardrobe.is_color_open(pet.name, i), Wardrobe.color_goal(pet.name, i))
		var face := tile.get_node("Picture") as TextureRect
		face.texture = pet.portrait
		face.material = Wardrobe.coat(i)
		tile.pressed.connect(_choose.bind(i, -1))
		colors.add_child(tile)
		_colors.append(tile)
	column.add_child(_make_heading("To wear"))
	var items := GridContainer.new()
	items.columns = 5
	items.add_theme_constant_override("h_separation", 10)
	items.add_theme_constant_override("v_separation", 10)
	column.add_child(items)
	for i in Wardrobe.ITEMS.size():
		var tile := _make_tile(Wardrobe.ITEMS[i][0], Wardrobe.is_item_open(i), Wardrobe.item_goal(i))
		if i:
			(tile.get_node("Picture") as TextureRect).texture = load("res://art/wear/%s.png" % Wardrobe.ITEMS[i][1])
		tile.pressed.connect(_choose.bind(-1, i))
		items.add_child(tile)
		_items.append(tile)
	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", Style.box(Style.PAPER, 14, 4))
	strip.custom_minimum_size = Vector2(700, 0)
	_hint = Style.label("Win fights to open more. Looks never change how a pet fights.", 24)
	strip.add_child(_hint)
	column.add_child(strip)
	var done := Style.button("Done", Style.HEAVY, 32)
	done.pressed.connect(go_back)
	done.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(done)
	_refresh()
	done.grab_focus.call_deferred()


func _process(delta: float) -> void:
	_rig.show_fighter(_actor, 0.0, 0.0, delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()


func go_back() -> void:
	Wardrobe.wear(pet.name, _look)
	back_wanted.emit()


func _make_heading(text: String) -> Label:
	var label := Style.label(text, 30, Style.PAPER, 12)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return label


func _make_tile(title: String, is_open: bool, goal: String) -> Button:
	var tile := Style.card(TILE, 20)
	(tile.get_node("Title") as Label).text = title
	tile.set_meta("goal", "" if is_open else goal)
	if not is_open:
		(tile.get_node("Picture") as TextureRect).modulate = Color(0.25, 0.2, 0.3, 0.55)
	var tell := func() -> void: _hint.text = "%s: %s" % [tr(title), goal] if not is_open else title
	tile.focus_entered.connect(tell)
	tile.mouse_entered.connect(tell)
	return tile


## Leave one of the two at -1 to keep it as it is.
func _choose(color: int, item: int) -> void:
	var tile := _colors[color] if color >= 0 else _items[item]
	if tile.get_meta("goal"):
		_hint.text = tile.get_meta("goal")
		return
	if color >= 0:
		_look.x = color
	else:
		_look.y = item
	Sound.play(preload("res://sounds/smack.wav"), 1.3, -8.0)
	_refresh()


func _refresh() -> void:
	Wardrobe.dress(_rig, pet.name, _look)
	for i in _colors.size():
		Style.mark(_colors[i], i == _look.x, Style.PAPER)
	for i in _items.size():
		Style.mark(_items[i], i == _look.y, Style.PAPER)
