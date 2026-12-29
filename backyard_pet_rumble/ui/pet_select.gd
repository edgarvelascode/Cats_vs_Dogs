class_name PetSelect
extends CanvasLayer
## Who fights: one pet for a tournament, two for everything else. Each one is
## selected in turn, and then the whole choice is confirmed.

## Everything on this screen is settled. `right` is null when the rival should
## be a surprise, and in a tournament.
signal picked(left: PetData, right: PetData, level: int)
signal back_wanted
signal dress_wanted(pet: PetData)
signal lesson_wanted

enum Mode { TOURNAMENT, SINGLE, DUEL, TRAINING, ONLINE, RUSH }

const LEVEL_NAMES := ["Easy", "Normal", "Hard"]
## Modes in which the second pet is nobody's business.
const ALONE: Array[Mode] = [Mode.TOURNAMENT, Mode.ONLINE, Mode.RUSH]
const TITLES: Array[Array] = [
	["Pick your pet"], ["Pick your pet", "Pick your rival"], ["Player 1, pick your pet", "Player 2, pick your pet"],
	["Pick who trains", "Pick your rival"], ["Pick your pet"], ["Boss Rush"],
]
## With tag team on, each side also has a partner: places 2 and 3.
const PARTNER_TITLES: Array[Array] = [
	["Pick your partner"], ["Pick your partner", "Pick your rival's partner"], ["Player 1, pick your partner", "Player 2, pick your partner"],
	["Pick your partner", "Pick your rival's partner"], ["Pick your partner"], ["Pick your partner"],
]
const SURPRISE := -1
const CARD := Vector2(106, 130)
## For when there are visitors, too.
const SMALL_CARD := Vector2(98, 98)
## The cards scroll when they need more height than this.
const MOST_HEIGHT := 446.0

## Remembered between visits. The first is player 1's pet, the second the
## rival's, and then their partners.
static var chosen := [0, SURPRISE, SURPRISE, SURPRISE]
## Tag team: two pets on each side.
static var is_tag := false
static var chosen_level := 1

var mode := Mode.SINGLE
## Which tournament, in that mode.
var cup := Ladder.Cup.BACKYARD
var pets: Array[PetData] = []
## These join the others one by one as tournaments are won.
var hidden: Array[PetData] = []
var boss: PetData
## Replaces the words on the big button.
var go_text := ""
## Coming back from the maps: everybody has been selected before.
var is_settled := false
## What scrolls: the cards, and whatever goes below them.
var rows: VBoxContainer

## Which place the next tap on a pet will change, and who is selected.
var _side := 0
var _is_selected := [false, false, false, false]
var _title: Label
var _scroll: ScrollContainer
var _slots: Array[Button] = []
var _cards: Array[Button] = []
var _grid: GridContainer
var _crypt: CryptRow
var _about: Label
var _go: Button
var _tag_button: Button
## Tells how far along a tournament is.
var _progress: Label
## Everyone on the cards: `pets`, then `hidden`.
var _fighters: Array[PetData] = []
## Each pet's saved tournament, in the order of `_fighters`.
var _ladders: Array[Ladder] = []
## The pet that stands on each slot.
var _models: Array[PetModel] = [null, null, null, null]


func _ready() -> void:
	_fighters = pets + hidden
	add_child(Style.backdrop(preload("res://art/yard.jpg")))
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	center.add_child(column)
	_title = Style.label("", 52, Style.SUN, 20)
	column.add_child(_title)

	var picker := HBoxContainer.new()
	picker.alignment = BoxContainer.ALIGNMENT_CENTER
	picker.add_theme_constant_override("separation", 16)
	column.add_child(picker)
	_slots.resize(4)
	picker.add_child(_make_side(0))
	picker.add_child(_make_scroll())
	picker.add_child(_make_cup_card() if mode in [Mode.TOURNAMENT, Mode.RUSH] else _make_stranger() if mode == Mode.ONLINE else _make_side(1))

	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", Style.box(Style.PAPER, 14, 4))
	strip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_about = Style.label("", 23)
	strip.add_child(_about)
	column.add_child(strip)
	# Leaves room for the buttons below.
	var gap := Control.new()
	gap.custom_minimum_size.y = 66
	column.add_child(gap)
	_make_buttons()
	for side in 4:
		if chosen[side] != SURPRISE and (chosen[side] >= _fighters.size() or not Ladder.has_joined(_fighters[chosen[side]].name)):
			chosen[side] = SURPRISE # All wins were thrown away.
	if chosen[0] == SURPRISE:
		chosen[0] = 0
	_need_partner()
	if is_settled:
		for place in _order():
			_is_selected[place] = true
		_side = _order()[-1]
	refresh()
	_go.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()


func go_back() -> void:
	# In a rematch, the wardrobe opens on top.
	var dressing := get_node_or_null("Dressing") as DressScreen
	if dressing:
		dressing.back_wanted.emit()
	elif _undo():
		refresh()
	else:
		back_wanted.emit()


## Takes the last selection back. Returns false when there is none.
func _undo() -> bool:
	var order := _order()
	order.reverse()
	for side: int in order:
		if _is_selected[side]:
			_side = side
			_is_selected[side] = false
			return true
	return false


## There is nobody left to pick a pet for.
func leave(_reason: String) -> void:
	queue_free()


## The places to fill, in the order in which they are picked.
func _order() -> Array[int]:
	# One by one, because a list picked with "if" and "else" on one line has lost
	# its type, and this would stop right here.
	var order: Array[int] = [0]
	if is_tag:
		order.append(2)
	if mode not in ALONE:
		order.append(1)
		if is_tag:
			order.append(3)
	return order


## Your own partner is never a surprise.
func _need_partner() -> void:
	if is_tag and chosen[2] == SURPRISE:
		chosen[2] = (chosen[0] + 1 + randi() % (pets.size() - 1)) % pets.size()


## The partners of the left and the right pet, with null for a surprise.
func partners() -> Array[PetData]:
	return [_pet_on(2), null if mode in ALONE else _pet_on(3)]


func _toggle_tag() -> void:
	is_tag = not is_tag
	_need_partner()
	_is_selected = [false, false, false, false]
	_side = 0
	refresh()


## One side of the screen: its pet, and the partner below in tag team.
func _make_side(side: int) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	for place: int in [side, side + 2]:
		column.add_child(_make_slot(place))
	return column


func _make_slot(side: int) -> Button:
	var slot := Style.card(Vector2(214, 354), 23)
	Style.untrim(slot)
	slot.pressed.connect(_choose_side.bind(side))
	var stamp := Style.label("Ready!", 40, Color("8ee06a"), 16)
	stamp.name = "Stamp"
	stamp.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	stamp.offset_top = 14
	stamp.offset_bottom = 64
	stamp.pivot_offset = Vector2(107, 25)
	stamp.rotation = -0.12
	stamp.z_index = 2
	slot.add_child(stamp)
	_slots[side] = slot
	return slot


func _make_scroll() -> ScrollContainer:
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.follow_focus = true
	_scroll.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rows = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 9)
	_scroll.add_child(rows)
	var margin := MarginContainer.new() # For what hangs over the top cards.
	margin.add_theme_constant_override("margin_top", 8)
	margin.mouse_filter = Control.MOUSE_FILTER_PASS
	margin.add_child(_make_grid())
	rows.add_child(margin)
	rows.add_child(_make_crypt())
	var fit := func() -> void:
		var needed := rows.get_combined_minimum_size()
		_scroll.custom_minimum_size = Vector2(needed.x, minf(needed.y, MOST_HEIGHT))
	rows.minimum_size_changed.connect(fit)
	fit.call()
	return _scroll


## The card of this pet, or null.
func card_of(pet_name: String) -> Button:
	for i in _cards.size():
		if _fighters[i].name == pet_name:
			return _cards[i]
	return null


func _make_grid() -> GridContainer:
	var grid := GridContainer.new()
	_grid = grid
	var is_full := Season.has_visitors()
	var size := SMALL_CARD if is_full else CARD
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 9)
	grid.add_theme_constant_override("v_separation", 9)
	for i in _fighters.size():
		var card := Style.card(size, 22)
		Style.untrim(card)
		_fill(card, _fighters[i], _fighters[i].short_name())
		if not Ladder.has_joined(_fighters[i].name):
			card.visible = false # Nothing gives away that somebody is missing.
		card.pressed.connect(choose.bind(i))
		card.mouse_filter = Control.MOUSE_FILTER_PASS # Or a finger on it couldn't scroll.
		_cards.append(card)
		if mode != Mode.TOURNAMENT:
			continue
		var ladder := Ladder.new(_fighters[i], pets, boss, cup, hidden)
		ladder.load_progress()
		_ladders.append(ladder)
		if ladder.collar:
			var badge := LadderScreen.make_collar(PetCollar.number_of(cup, ladder.collar), 17.0)
			badge.position = Vector2(size.x - 24, 14)
			card.add_child(badge)
	var surprise := Style.card(size, 22)
	Style.untrim(surprise)
	_fill(surprise, null, "Surprise")
	(surprise.get_node("Question") as Label).add_theme_font_size_override("font_size", 60)
	# Visitors come before the legends, so there is never anybody below Midas.
	for is_visitor: bool in [true, false]:
		for i in _cards.size():
			if Crypt.is_undead(_fighters[i].name):
				continue
			if i >= pets.size() and Season.is_visitor(_fighters[i].name) == is_visitor or i < pets.size() and is_visitor:
				grid.add_child(_cards[i])
	surprise.pressed.connect(_choose_surprise)
	surprise.mouse_filter = Control.MOUSE_FILTER_PASS
	Style.mark(surprise, false, Style.PAPER)
	grid.add_child(surprise)
	return grid


## The undead pets, who have no place up there and give nothing away.
func _make_crypt() -> CryptRow:
	var cells: Array[Button] = []
	for i in _cards.size():
		if Crypt.is_undead(_fighters[i].name):
			cells.append(_cards[i])
	var door := card_of(Crypt.DOOR)
	var seen := _grid.get_children().filter(func(card: Control) -> bool: return card.visible)
	var at := 0
	if door and door.visible:
		if seen.find(door) % _grid.columns == _grid.columns - 1:
			# Or the surprise would sit below, in the way.
			_grid.move_child(seen[-1], door.get_index())
			at = 0
		else:
			at = seen.find(door) % _grid.columns
	else:
		door = null
	_crypt = CryptRow.new()
	_crypt.fill(cells, door, at, _grid.columns)
	return _crypt


## What this tournament is about, and what it unlocks.
func _make_cup_card() -> PanelContainer:
	var result := PanelContainer.new()
	result.add_theme_stylebox_override("panel", Style.box(Style.PAPER, 18, 5))
	result.custom_minimum_size = Vector2(214, 354)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 10)
	result.add_child(column)
	var picture := TextureRect.new()
	picture.texture = StartScreen.RUSH_PICTURE if mode == Mode.RUSH else StartScreen.CUP_PICTURES[cup]
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.custom_minimum_size = Vector2(150, 150)
	column.add_child(picture)
	column.add_child(Style.label(tr("%d fights") % (Rush.FIGHTS if mode == Mode.RUSH else Ladder.FIGHTS[cup]), 32, Style.HEAVY))
	_progress = Style.label("", 22)
	_progress.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_progress.custom_minimum_size.x = 160
	column.add_child(_progress)
	return result


## The rival online, who is still picking.
func _make_stranger() -> Button:
	var result := Style.card(Vector2(214, 354), 23)
	Style.untrim(result)
	result.name = "Stranger"
	_fill(result, null, "Rival: online")
	result.disabled = true
	result.add_theme_stylebox_override("disabled", Style.box(Style.PAPER, 18, 4))
	return result


func show_rival_ready() -> void:
	((find_child("Stranger", true, false) as Button).get_node("Title") as Label).text = "Rival: ready!"


func _make_buttons() -> void:
	var dress := Style.button("Wardrobe", Style.SUN, 26)
	dress.pressed.connect(func() -> void:
		if _pet_on(_side):
			dress_wanted.emit(_pet_on(_side)))
	_tag_button = Style.button("", Style.PAPER, 26)
	_tag_button.pressed.connect(_toggle_tag)
	_go = Style.button("Select", Style.HEAVY, 34)
	_go.custom_minimum_size.x = 260
	_go.pressed.connect(_press_go)
	var buttons: Array[Button] = [dress, _tag_button, _go]
	# For whoever said that they would find out, and hasn't yet.
	if mode in [Mode.SINGLE, Mode.TOURNAMENT] and not Practice.is_learned():
		var lesson := Style.button("How to play", Style.SPECIAL, 26)
		lesson.pressed.connect(lesson_wanted.emit)
		buttons.insert(0, lesson)
	Style.corners(self, go_back, buttons)


## Selects one pet after the other, and then confirms.
func _press_go() -> void:
	if _is_done():
		picked.emit(_pet_on(0), null if mode in ALONE else _pet_on(1), chosen_level)
		return
	_is_selected[_side] = true
	if _pet_on(_side):
		Crypt.find(_pet_on(_side).name)
		Sound.cry(_pet_on(_side), false, 0.7)
		_models[_side].strike()
	Sound.play(preload("res://sounds/smack.wav"), 1.2, -4.0)
	for place in _order():
		if not _is_selected[place]:
			_side = place
			break
	refresh()


func _is_done() -> bool:
	return _order().all(func(place: int) -> bool: return _is_selected[place])


func _words_to_go() -> String:
	if go_text:
		return go_text
	if mode == Mode.TOURNAMENT:
		var ladder := _ladders[chosen[0]]
		return tr("Go on: fight %d") % (ladder.step + 1) if ladder.step > 0 and not ladder.is_finished() else "Go climb!"
	return { Mode.ONLINE: "Go online!", Mode.RUSH: "Bring them on!" }.get(mode, "Pick a map")


func _pet_on(side: int) -> PetData:
	return null if chosen[side] == SURPRISE else _fighters[chosen[side]]


func _fill(card: Button, pet: PetData, title: String) -> void:
	(card.get_node("Picture") as TextureRect).texture = pet.portrait if pet else null
	var tag := card.get_node("Title") as Label
	tag.text = title
	if card in _slots:
		Style.fit(tag, card.custom_minimum_size.x - 14.0, 22)
	else:
		Style.fit_name(tag, card.custom_minimum_size.x - 12.0)
	(card.get_node("Question") as Label).visible = pet == null


func _choose_side(side: int) -> void:
	# Tapping the rival's side again goes back to a surprise.
	if side % 2 == 1 and _side == side and not _is_selected[side]:
		chosen[side] = SURPRISE
	_side = side
	_is_selected[side] = false
	refresh()


func _choose_surprise() -> void:
	_is_selected[_side] = false
	chosen[_side] = SURPRISE if _side % 2 == 1 else randi() % pets.size()
	refresh()


## Puts one of `_fighters` on the side that is being picked.
func choose(index: int) -> void:
	_is_selected[_side] = false
	chosen[_side] = index
	if not Crypt.is_undead(_fighters[index].name):
		_crypt.close()
	refresh()


func refresh() -> void:
	var is_done := _is_done()
	var titles: Array = PARTNER_TITLES[mode] if _side >= 2 else TITLES[mode]
	_title.text = "Ready to rumble?" if is_done else Ladder.NAMES[cup] if mode == Mode.TOURNAMENT and _side < 2 else titles[mini(_side % 2, titles.size() - 1)]
	_go.text = _words_to_go() if is_done else "Select"
	_tag_button.text = "Tag team: on" if is_tag else "Tag team: off"
	Style.mark(_tag_button, false, Style.SUN if is_tag else Style.PAPER)
	_scroll.modulate = Color(0.72, 0.7, 0.78) if is_done else Color.WHITE
	for side in _slots.size():
		var slot := _slots[side]
		if slot == null:
			continue
		slot.visible = side < 2 or is_tag
		slot.custom_minimum_size.y = 172 if is_tag else 354
		(slot.get_node("Question") as Label).add_theme_font_size_override("font_size", 80 if is_tag else 170)
		var pet := _pet_on(side)
		var who: String = ["You", "Player 2" if mode == Mode.DUEL else "Rival", "Partner", "Partner"][side]
		_fill(slot, pet, "%s: %s" % [tr(who), pet.name if pet else tr("surprise!")])
		(slot.get_node("Picture") as TextureRect).texture = null
		_stand(side, pet)
		(slot.get_node("Stamp") as Label).visible = _is_selected[side]
		Style.mark(slot, side == _side and not is_done, pet.color.lightened(0.45) if pet else Style.PAPER)
	for i in _cards.size():
		Style.mark(_cards[i], i == chosen[_side], _fighters[i].color.lightened(0.45))
	if mode == Mode.TOURNAMENT:
		_show_progress(_ladders[chosen[0]])
	elif mode == Mode.RUSH:
		var best := Rush.record(_pet_on(0).name)
		_progress.text = tr("One round each, one life bar, and a little rest in between.") + "\n" + (tr("%s's best: %d of %d") % [_pet_on(0).name, best, Rush.FIGHTS] if best else "")
	var shown := _pet_on(_side)
	_about.text = "Tap a pet to pick your rival,\nor leave it as a surprise."
	if shown:
		_about.text = tr("%s\nSpecials: %s, %s.  Big Move: %s.") % [
			tr(shown.about), tr(shown.special_1.title), tr(shown.special_2.title), tr(shown.big_move.title)]


## Puts this pet on its slot, in what it wears.
func _stand(side: int, pet: PetData) -> void:
	var old := _models[side]
	var is_dressed := side % 2 == 0 or mode == Mode.DUEL
	var look := Wardrobe.look_of(pet.name) if pet and is_dressed else Vector2i.ZERO
	if old == null or old.pet != pet or old.look != look:
		if old:
			old.queue_free()
			_models[side] = null
		if pet == null:
			return
		_models[side] = PetModel.new(pet, look, 1 if side % 2 == 0 else -1)
		_slots[side].add_child(_models[side])
		_slots[side].move_child(_models[side], 0)
	_models[side].position = Vector2(107, 128 if is_tag else 292)
	_models[side].scale = Vector2.ONE * (0.46 if is_tag else 0.84)


func _show_progress(ladder: Ladder) -> void:
	if ladder.collar == Ladder.Collar.GOLD:
		_progress.text = tr("%s owns the gold collar") % ladder.pet.name
	elif ladder.collar == Ladder.Collar.SILVER:
		_progress.text = "Win without a loss for the gold collar"
	elif cup == Ladder.Cup.HOLIDAY:
		_progress.text = "Every visitor you beat joins you until January 6"
	elif cup == Ladder.Cup.GRAND:
		_progress.text = "Everyone in the yard, one after the other"
	else:
		_progress.text = "Five pets, then the boss of the backyard"
