class_name PetSelect
extends CanvasLayer
## Who fights: one pet for a tournament, two for everything else.

## Everything on this screen is settled. `right` is null when the rival should
## be a surprise, and in a tournament.
signal picked(left: PetData, right: PetData, level: int)
signal back_wanted
signal dress_wanted(pet: PetData)

enum Mode { TOURNAMENT, SINGLE, DUEL, TRAINING, ONLINE, RUSH }

const LEVEL_NAMES := ["Easy", "Normal", "Hard"]
const TITLES: Array[String] = ["Pick your pet", "Pick your fighters", "Pick your fighters", "Pick who trains", "Pick your pet", "Boss Rush"]
const SURPRISE := -1
const CARD := Vector2(112, 112)
## For when there are visitors, too.
const SMALL_CARD := Vector2(98, 98)

## Remembered between visits. The first is player 1's pet.
static var chosen := [0, SURPRISE]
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

## Which of the two the next tap on a pet will change.
var _side := 0
var _slots: Array[Button] = []
var _cards: Array[Button] = []
var _levels: Array[Button] = []
var _about: Label
var _go: Button
## Tells how far along a tournament is.
var _progress: Label
## Everyone on the cards: `pets`, then `hidden`.
var _fighters: Array[PetData] = []
## Each pet's saved tournament, in the order of `_fighters`.
var _ladders: Array[Ladder] = []
## Keeps the pictures of dressed-up pets.
var _mirror: Node


func _ready() -> void:
	_fighters = pets + hidden
	_mirror = Node.new()
	add_child(_mirror)
	add_child(Style.backdrop(preload("res://art/yard.jpg")))
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	center.add_child(column)
	column.add_child(Style.label(Ladder.NAMES[cup] if mode == Mode.TOURNAMENT else TITLES[mode], 52, Style.SUN, 20))

	var picker := HBoxContainer.new()
	picker.alignment = BoxContainer.ALIGNMENT_CENTER
	picker.add_theme_constant_override("separation", 16)
	column.add_child(picker)
	picker.add_child(_make_slot(0))
	picker.add_child(_make_grid())
	picker.add_child(_make_cup_card() if mode in [Mode.TOURNAMENT, Mode.RUSH] else _make_stranger() if mode == Mode.ONLINE else _make_slot(1))

	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", Style.box(Style.PAPER, 14, 4))
	strip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_about = Style.label("", 23)
	strip.add_child(_about)
	column.add_child(strip)
	column.add_child(_make_buttons())
	for side in 2:
		if chosen[side] != SURPRISE and not Ladder.has_joined(_fighters[chosen[side]].name):
			chosen[side] = SURPRISE # All wins were thrown away.
	if chosen[0] == SURPRISE:
		chosen[0] = 0
	_choose_side(0)
	_choose_level(chosen_level)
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
	else:
		back_wanted.emit()


## There is nobody left to pick a pet for.
func leave(_reason: String) -> void:
	queue_free()


func _make_slot(side: int) -> Button:
	var slot := Style.card(Vector2(214, 354), 23)
	slot.pressed.connect(_choose_side.bind(side))
	_slots.append(slot)
	return slot


func _make_grid() -> GridContainer:
	var grid := GridContainer.new()
	var is_full := Season.has_visitors()
	var size := SMALL_CARD if is_full else CARD
	grid.columns = 7 if is_full else 6
	grid.add_theme_constant_override("h_separation", 9)
	grid.add_theme_constant_override("v_separation", 9)
	for i in _fighters.size():
		var card := Style.card(size, 18 if is_full else 20)
		_fill(card, _fighters[i], _fighters[i].name)
		if not Ladder.has_joined(_fighters[i].name):
			card.visible = false # Nothing gives away that somebody is missing.
		card.pressed.connect(_choose_pet.bind(i))
		grid.add_child(card)
		_cards.append(card)
		if mode != Mode.TOURNAMENT:
			continue
		var ladder := Ladder.new(_fighters[i], pets, boss, cup, hidden)
		ladder.load_progress()
		_ladders.append(ladder)
		if ladder.collar:
			var color := LadderScreen.GOLD if ladder.collar == Ladder.Collar.GOLD else LadderScreen.SILVER
			var badge := LadderScreen.make_collar(color, 17.0)
			badge.position = Vector2(size.x - 24, 14)
			card.add_child(badge)
	var surprise := Style.card(size, 18 if is_full else 20)
	_fill(surprise, null, "Surprise")
	(surprise.get_node("Question") as Label).add_theme_font_size_override("font_size", 60)
	surprise.pressed.connect(_choose_surprise)
	Style.mark(surprise, false, Style.PAPER)
	grid.add_child(surprise)
	return grid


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
	result.name = "Stranger"
	_fill(result, null, "Rival: online")
	result.disabled = true
	result.add_theme_stylebox_override("disabled", Style.box(Style.PAPER, 18, 4))
	return result


func show_rival_ready() -> void:
	((find_child("Stranger", true, false) as Button).get_node("Title") as Label).text = "Rival: ready!"


func _make_buttons() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	var back := Style.button("Back", Style.PAPER, 26)
	back.pressed.connect(go_back)
	row.add_child(back)
	var dress := Style.button("Wardrobe", Style.SUN, 26)
	dress.pressed.connect(func() -> void:
		if _pet_on(_side):
			dress_wanted.emit(_pet_on(_side)))
	row.add_child(dress)
	if mode in [Mode.TOURNAMENT, Mode.SINGLE]:
		row.add_child(_make_gap())
		for i in LEVEL_NAMES.size():
			var level := Style.button(LEVEL_NAMES[i], Style.PAPER, 26)
			level.pressed.connect(_choose_level.bind(i))
			row.add_child(level)
			_levels.append(level)
	row.add_child(_make_gap())
	_go = Style.button({ Mode.TOURNAMENT: "Go climb!", Mode.ONLINE: "Go online!", Mode.RUSH: "Bring them on!" }.get(mode, "Pick a map"), Style.HEAVY, 34)
	if go_text:
		_go.text = go_text
	_go.pressed.connect(func() -> void: picked.emit(_pet_on(0), _pet_on(1) if mode not in [Mode.TOURNAMENT, Mode.ONLINE, Mode.RUSH] else null, chosen_level))
	row.add_child(_go)
	return row


func _make_gap() -> Control:
	var gap := Control.new()
	gap.custom_minimum_size.x = 24
	return gap


func _pet_on(side: int) -> PetData:
	return null if chosen[side] == SURPRISE else _fighters[chosen[side]]


func _fill(card: Button, pet: PetData, title: String) -> void:
	(card.get_node("Picture") as TextureRect).texture = pet.portrait if pet else null
	(card.get_node("Title") as Label).text = title
	(card.get_node("Question") as Label).visible = pet == null


func _choose_side(side: int) -> void:
	# Tapping the rival's side again goes back to a surprise.
	if side == 1 and _side == 1:
		chosen[1] = SURPRISE
	_side = side
	refresh()


func _choose_surprise() -> void:
	chosen[_side] = SURPRISE if _side == 1 else randi() % pets.size()
	refresh()


func _choose_pet(index: int) -> void:
	chosen[_side] = index
	refresh()


func refresh() -> void:
	for page in _mirror.get_children():
		page.queue_free()
	for side in _slots.size():
		var pet := _pet_on(side)
		var who: String = ["You", "Player 2" if mode == Mode.DUEL else "Rival"][side]
		_fill(_slots[side], pet, "%s: %s" % [tr(who), pet.name if pet else tr("surprise!")])
		if pet and (side == 0 or mode == Mode.DUEL):
			# What this pet wears shows here.
			(_slots[side].get_node("Picture") as TextureRect).texture = Wardrobe.picture(_mirror, pet, Wardrobe.look_of(pet.name), pet.portrait, 0.6)
		Style.mark(_slots[side], side == _side, pet.color.lightened(0.45) if pet else Style.PAPER)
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


func _show_progress(ladder: Ladder) -> void:
	var has_started := ladder.step > 0 and not ladder.is_finished()
	_go.text = tr("Go on: fight %d") % (ladder.step + 1) if has_started else "Go climb!"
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


func _choose_level(index: int) -> void:
	chosen_level = index
	for i in _levels.size():
		Style.mark(_levels[i], i == index, Style.PAPER)
