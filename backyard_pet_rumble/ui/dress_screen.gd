class_name DressScreen
extends CanvasLayer
## The wardrobe: a color, a hat, a collar, a belt and a suit for one pet, and the
## player's frames.

signal back_wanted

const TILE := Vector2(86, 90)

var pet: PetData

var _look: Vector2i
var _rig: PetRig
var _actor: Fighter
var _frames: Vector2i
## Tile -> whether it is the chosen one, as something to call.
var _tiles := {}
var _hint: Label


func _ready() -> void:
	_look = Wardrobe.look_of(pet.name)
	_frames = Wardrobe.frames()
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
	column.position = Vector2(494, 84)
	column.add_theme_constant_override("separation", 7)
	page.add_child(column)
	column.add_child(_make_heading("Color and belt"))
	var colors := _make_row(column)
	for i in Wardrobe.COLORS.size():
		var tile := _make_tile(Wardrobe.COLORS[i][0], Wardrobe.is_color_open(pet.name, i), Wardrobe.color_goal(pet.name, i))
		var face := tile.get_node("Picture") as TextureRect
		face.texture = pet.portrait
		face.material = Wardrobe.coat(i)
		tile.pressed.connect(_choose.bind(tile, func() -> void: _look.x = Wardrobe.outfit(i, Wardrobe.suit_of(_look))))
		colors.add_child(tile)
		_tiles[tile] = func() -> bool: return Wardrobe.color_of(_look) == i
	_add_belt(colors)
	column.add_child(_make_heading("To wear"))
	var items := _make_row(column)
	for i in Wardrobe.ITEMS.size():
		var tile := _add_thing(items, Wardrobe.ITEMS[i], func() -> void: _look = Wardrobe.with_item(_look, i), func() -> bool: return Wardrobe.item_of(_look) == i)
		if i and tile:
			(tile.get_node("Picture") as TextureRect).texture = load("res://art/wear/%s.png" % Wardrobe.ITEMS[i][1])
	_add_last_row(column)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 14)
	column.add_child(foot)
	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", Style.box(Style.PAPER, 14, 4))
	strip.custom_minimum_size = Vector2(590, 0)
	_hint = Style.label("Win fights to open more. Looks never change how a pet fights.", 24)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	strip.add_child(_hint)
	foot.add_child(strip)
	var done := Style.button("Done", Style.HEAVY, 30)
	done.pressed.connect(go_back)
	foot.add_child(done)
	_refresh()
	done.grab_focus.call_deferred()


## One tile for the belts. Tapping it goes through those that are won.
func _add_belt(row: Control) -> void:
	var won := range(1, Wardrobe.BELTS.size()).filter(func(i: int) -> bool: return Wardrobe.is_open(Wardrobe.BELTS[i]))
	var tile := _make_tile("Belt", not won.is_empty(), Wardrobe.goal(Wardrobe.BELTS[1]))
	var picture := tile.get_node("Picture") as TextureRect
	var show_it := func() -> void:
		var belt := Wardrobe.belt_of(_look)
		var shown: int = belt if belt else won[-1] if won else 1
		picture.texture = load("res://art/wear/%s.png" % Wardrobe.BELTS[shown][1])
		if won:
			tile.set_meta("about", "%s. %s" % [tr(Wardrobe.BELTS[shown][0]), tr("Tap again for the next one.")])
	show_it.call()
	tile.pressed.connect(_choose.bind(tile, func() -> void:
		var steps := [0] + won
		_look = Wardrobe.with_belt(_look, steps[(steps.find(Wardrobe.belt_of(_look)) + 1) % steps.size()])
		show_it.call()))
	row.add_child(tile)
	_tiles[tile] = func() -> bool: return Wardrobe.belt_of(_look) > 0


## Collars, then suits and frames for the name and the life bar. Those only show
## up for players who have some of them, or can still get them.
func _add_last_row(column: VBoxContainer) -> void:
	var shown := func(list: Array[Array]) -> Array:
		return range(1, list.size()).filter(func(i: int) -> bool: return Wardrobe.is_on_offer(list[i]))
	var lists: Array[Array] = [Wardrobe.SUITS, Wardrobe.NAME_FRAMES, Wardrobe.BAR_FRAMES]
	var has_more := lists.any(func(list: Array) -> bool: return not shown.call(list).is_empty())
	column.add_child(_make_heading("Collars, suits and frames" if has_more else "Collars"))
	var row := _make_row(column)
	for cup: Ladder.Cup in Ladder.Cup.values():
		_add_collar(row, cup)
	if not has_more:
		return
	for i in Wardrobe.SUITS.size():
		var tile := _add_thing(row, Wardrobe.SUITS[i], func() -> void: _look.x = Wardrobe.outfit(Wardrobe.color_of(_look), i),
			func() -> bool: return Wardrobe.suit_of(_look) == i)
		if i and tile:
			(tile.get_node("Picture") as TextureRect).texture = load("res://art/suits/%s.png" % Wardrobe.SUITS[i][1])
	# Tapping a frame again takes it off.
	for i: int in shown.call(Wardrobe.NAME_FRAMES):
		var tile := _add_thing(row, Wardrobe.NAME_FRAMES[i], func() -> void: _frames.x = 0 if _frames.x == i else i, func() -> bool: return _frames.x == i)
		_draw_on(tile, func(on: Control) -> void: Frames.draw_name(on, Rect2(on.size.x / 2.0 - 27, on.size.y / 2.0 - 8, 54, 18), i))
	for i: int in shown.call(Wardrobe.BAR_FRAMES):
		var tile := _add_thing(row, Wardrobe.BAR_FRAMES[i], func() -> void: _frames.y = 0 if _frames.y == i else i, func() -> bool: return _frames.y == i)
		_draw_on(tile, func(on: Control) -> void:
			var well := Rect2(on.size.x / 2.0 - 27, on.size.y / 2.0 - 6, 54, 14)
			Frames.draw_bar(on, well, i, true)
			on.draw_rect(well, Hud.WELL)
			Frames.draw_bar_lights(on, well, i, 0.0, true))


## The best collar this pet has won in one tournament. Tapping it again takes
## it off.
func _add_collar(row: Control, cup: Ladder.Cup) -> void:
	var best := PetCollar.best(pet.name, cup)
	if cup == Ladder.Cup.HOLIDAY and not best and not Season.is_on():
		return
	var tile := _make_tile(PetCollar.TITLES[cup], best > 0, tr(PetCollar.GOALS[cup]) % pet.name)
	if best:
		tile.set_meta("about", PetCollar.title(best) if PetCollar.is_gold(best) else
			tr("%s. Win without a loss for the gold one.") % PetCollar.title(best))
	tile.pressed.connect(_choose.bind(tile, func() -> void:
		_look = Wardrobe.with_collar(_look, 0 if Wardrobe.collar_of(_look) == best else best)))
	row.add_child(tile)
	_tiles[tile] = func() -> bool: return best > 0 and Wardrobe.collar_of(_look) == best
	_draw_on(tile, func(on: Control) -> void:
		PetCollar.paint(on, Vector2(on.size.x / 2.0, on.size.y / 2.0 - 16), 28, best if best else PetCollar.number_of(cup, Ladder.Collar.SILVER)))


func _draw_on(tile: Button, how: Callable) -> void:
	var picture := tile.get_node("Picture") as TextureRect
	picture.draw.connect(how.bind(picture))


func _make_row(column: VBoxContainer) -> GridContainer:
	var row := GridContainer.new()
	row.columns = 8
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 8)
	column.add_child(row)
	return row


## Adds a tile for one row of a list in Wardrobe, unless its season is over.
func _add_thing(to: Control, what: Array, put_on: Callable, is_on: Callable) -> Button:
	if not Wardrobe.is_on_offer(what):
		return null
	var tile := _make_tile(what[0], Wardrobe.is_open(what), Wardrobe.goal(what))
	if what[2] == Wardrobe.By.NOTHING:
		var word := tile.get_node("Title") as Label
		word.visible = true
		word.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tile.pressed.connect(_choose.bind(tile, put_on))
	to.add_child(tile)
	_tiles[tile] = is_on
	return tile


func _process(delta: float) -> void:
	_rig.show_fighter(_actor, 0.0, 0.0, delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()


func go_back() -> void:
	Wardrobe.wear(pet.name, _look)
	Wardrobe.hang(_frames)
	back_wanted.emit()


func _make_heading(text: String) -> Label:
	var label := Style.label(text, 24, Style.PAPER, 12)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return label


func _make_tile(title: String, is_open: bool, goal: String) -> Button:
	var tile := Style.card(TILE, 16)
	var name_tag := tile.get_node("Title") as Label
	name_tag.text = title
	# The box below tells the name.
	name_tag.visible = false
	(tile.get_node("Picture") as TextureRect).offset_bottom = -8
	tile.set_meta("goal", "" if is_open else goal)
	if not is_open:
		(tile.get_node("Picture") as TextureRect).modulate = Color(0.25, 0.2, 0.3, 0.55)
	var tell := func() -> void: _hint.text = "%s: %s" % [tr(title), goal] if not is_open else tile.get_meta("about", title)
	tile.pressed.connect(tell)
	tile.focus_entered.connect(tell)
	tile.mouse_entered.connect(tell)
	return tile


## `put_on` changes the look, if this is something the player has.
func _choose(tile: Button, put_on: Callable) -> void:
	if tile.get_meta("goal"):
		return
	put_on.call()
	Sound.play(preload("res://sounds/smack.wav"), 1.3, -8.0)
	_refresh()


func _refresh() -> void:
	Wardrobe.dress(_rig, pet.name, _look)
	for tile: Button in _tiles:
		Style.mark(tile, _tiles[tile].call(), Style.PAPER)
