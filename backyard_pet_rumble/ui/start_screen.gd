class_name StartScreen
extends CanvasLayer
## The first thing the player sees: two pets squaring up in the ring at
## sundown, then a tile for every way to play.

signal tournament_chosen(cup: Ladder.Cup)
signal cup_story_chosen(cup: Ladder.Cup)
signal single_chosen
signal duel_chosen
signal friends_chosen
signal training_chosen
signal online_chosen
signal rush_chosen
signal daily_chosen
signal scenes_chosen
signal wardrobe_chosen
signal badges_chosen
## The player taps the username, or doesn't have one yet.
signal name_wanted
signal backup_wanted
signal leaderboard_wanted
## Somebody new wants to learn the moves.
signal first_lesson_wanted

const CUP_PICTURES: Array[Texture2D] = [
	preload("res://art/modes/tournament.png"), preload("res://art/modes/grand.png"), preload("res://art/modes/holiday.png"),
]
const MODES: Array[Array] = [
	["tournament", "Tournament", "Climb to the top of the backyard", Color("ffb84a")],
	["fight", "Single fight", "You against one rival, wherever you like", Color("ff8a8a")],
	["duel", "2 players", "Two people, one screen", Color("8ab8ff")],
	["online", "Online", "Fight somebody on another phone or PC", Color("7fe0dc")],
	["friends", "Friends cup", "A knockout cup for up to eight", Color("8fdc9a")],
	["extras", "Extras", "Training, the daily challenge, scenes and wardrobes", Color("c4b4f4")],
	["settings", "Settings", "Music, sounds and credits", Color("c8d0e4")],
]
const RUSH_PICTURE: Texture2D = preload("res://art/modes/rush.png")
const SCENES_PICTURE: Texture2D = preload("res://art/modes/scenes.png")
const TRAINING_PICTURE: Texture2D = preload("res://art/modes/training.png")
const BADGES_PICTURE: Texture2D = preload("res://art/modes/badges.png")
const WARDROBE_PICTURE: Texture2D = preload("res://art/modes/wardrobe.png")
const DAILY_PICTURE: Texture2D = preload("res://art/modes/daily.png")
const HOLIDAY_DAILY_PICTURE: Texture2D = preload("res://art/modes/holiday_daily.png")
## Tiles get narrower when there are more of them.
const TILE := Vector2(188, 186)
const NARROW_TILE := Vector2(162, 186)
## Where the two pets stand, on a page of 1280 x 720.
const FEET := 474.0
const APART := 172.0
## Seconds before the next two pets step into the ring.
const SHOW_SECONDS := 7.0

## The title only waits for a tap once.
static var _has_started := false

## Pets that can turn up in the ring.
var pets: Array[PetData] = []
## Starts on the page with the tournaments.
var opens_cups := false
## Or on the Extras page.
var opens_extras := false

var _page: Control
var _title: Control
var _prompt: Label
var _hint: Label
var _tiles: Control
var _effects: Effects
var _actors: Array[Fighter] = []
var _rigs: Array[PetRig] = []
var _clock := 0.0
var _show_age := 0.0
var _is_picking_cup := false
var _is_in_extras := false


func _ready() -> void:
	add_child(Style.backdrop(preload("res://art/start.jpg")))
	Festive.hang_over(self, Festive.Amount.BACK)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_page = Control.new()
	_page.custom_minimum_size = Vector2(1280, 720)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(_page)
	_effects = Effects.new()
	_effects.z_index = 0 # Settings open on top.
	_page.add_child(_effects)
	_bring_on_pets()
	_title = _make_title()
	_page.add_child(_title)
	_hint = Style.label("", 24, Style.PAPER, 12)
	_hint.position = Vector2(0, 680)
	_hint.size = Vector2(1280, 36)
	_page.add_child(_hint)
	Festive.hang_over(self)
	if _has_started and opens_cups:
		_show_cups()
	elif _has_started and opens_extras:
		_show_extras()
	elif _has_started:
		_show_modes()
		_offer_lesson()
	else:
		_prompt = Style.label("Tap or press any key", 42, Style.PAPER, 16)
		_prompt.position = Vector2(0, 580)
		_prompt.size = Vector2(1280, 60)
		_page.add_child(_prompt)
		_drop_title()


func _input(event: InputEvent) -> void:
	if _has_started:
		return
	var pressed := event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton or event is InputEventScreenTouch
	if pressed and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		_start()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and (_is_picking_cup or _is_in_extras):
		get_viewport().set_input_as_handled()
		_show_modes()


## The phone's back button. Returns false when there is nowhere left to go.
func go_back() -> bool:
	if _is_picking_cup or _is_in_extras:
		_show_modes()
		return true
	return false


func _start() -> void:
	_has_started = true
	_prompt.queue_free()
	_prompt = null
	Sound.play(preload("res://sounds/bell.wav"), 1.0, -4.0)
	_rush()
	_show_modes()
	# Somebody new gets to fight first. The name can wait until the next visit.
	if Practice.is_offer_due():
		_offer_lesson()
	elif Rivals.my_name() == "" and OnlineLink.is_possible():
		name_wanted.emit()


## Asks a new player once.
func _offer_lesson() -> void:
	if not Practice.is_offer_due():
		return
	Practice.remember("was_offered")
	var shade := ColorRect.new()
	shade.color = Color(Style.INK, 0.6)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Style.box(Style.PAPER, 28, 7))
	center.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	card.add_child(column)
	column.add_child(Style.label("New here?", 56, Style.HEAVY))
	column.add_child(Style.label("Learn the most important moves in about a minute.", 28))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	column.add_child(row)
	var yes := Style.button("Show me!", Style.HEAVY, 36)
	yes.pressed.connect(first_lesson_wanted.emit)
	row.add_child(yes)
	var no := Style.button("I'll find out", Style.PAPER, 28)
	no.pressed.connect(func() -> void:
		shade.queue_free()
		(_tiles.get_child(0) as Button).grab_focus())
	row.add_child(no)
	yes.grab_focus.call_deferred()


func _process(delta: float) -> void:
	_clock += delta
	_show_age += delta
	if _prompt:
		_prompt.modulate.a = 0.65 + 0.35 * sin(_clock * 4.0)
	_title.rotation = sin(_clock * 1.3) * 0.008
	if _show_age > SHOW_SECONDS:
		_bring_on_pets()
	for i in 2:
		_act(i)
		_rigs[i].show_fighter(_actors[i], 0.0, 0.0, delta)
	# Whatever each pet is made of comes off it now and then.
	if randf() < delta * 7.0:
		var i := randi() % 2
		_effects.add_element(_actors[i].pet.element, _rigs[i].spot_around_body(), 0.6)


## Two pets walk on, glare at each other, and one of them shows off.
func _bring_on_pets() -> void:
	for rig in _rigs:
		rig.queue_free()
	_rigs.clear()
	_actors.clear()
	_show_age = 0.0
	var pair := pets.duplicate()
	pair.shuffle()
	for i in 2:
		var actor := Fighter.new(pair[i])
		actor.facing = 1 if i == 0 else -1
		_actors.append(actor)
		var rig: PetRig = pair[i].rig.instantiate()
		rig.scale = Vector2.ONE * 0.72
		_page.add_child(rig)
		_page.move_child(rig, 0)
		_rigs.append(rig)
		_act(i)


func _act(index: int) -> void:
	var actor := _actors[index]
	var way := actor.facing
	var come := clampf(_show_age / 0.9, 0.0, 1.0)
	var leave := clampf((_show_age - SHOW_SECONDS + 0.7) / 0.7, 0.0, 1.0)
	_rigs[index].position = Vector2(640.0 - way * (APART + 560.0 * (1.0 - come) + 560.0 * leave), FEET)
	_rigs[index].modulate.a = minf(come * 2.0, 2.0 - leave * 2.0)
	# They take turns, a little apart.
	var turn := _show_age - 2.0 - index * 1.9
	if come < 1.0:
		actor.act_out(Fighter.State.DASH, MoveData.Motion.BITE, 0.0, 2.0 * way)
	elif leave > 0.0:
		actor.act_out(Fighter.State.DASH, MoveData.Motion.BITE, 0.0, -2.0 * way)
	elif turn > 0.0 and turn < 0.35:
		actor.act_out(Fighter.State.WINDUP, actor.pet.special_1.motion)
		actor.move.windup = 20
		actor.frames = int(20.0 * (1.0 - turn / 0.35))
	elif turn > 0.35 and turn < 0.85:
		if actor.state == Fighter.State.WINDUP:
			_effects.add_element(actor.pet.element, _rigs[index].position + Vector2(way * 90.0, -90.0), 1.0, 7)
		actor.act_out(Fighter.State.RECOVER, actor.pet.special_1.motion)
		actor.move.recovery = 100
		actor.frames = 100
	else:
		actor.act_out(Fighter.State.READY)


func _rush() -> void:
	_show_age = maxf(_show_age, 1.95) if _show_age < 4.0 else _show_age
	_effects.add("ring", Vector2(640, 380), Style.SUN, 1.6, 0.5)


## The name of the game on a plank, with a paw print for good measure.
func _make_title() -> Control:
	var result := Control.new()
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.size = Vector2(1280, 220)
	result.pivot_offset = Vector2(640, 0)
	var top := Style.label("Backyard", 62, Style.PAPER, 22)
	top.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	top.position = Vector2(0, 6)
	top.size = Vector2(1280, 70)
	top.rotation = -0.03
	top.pivot_offset = Vector2(640, 35)
	var main := Style.label("Pet Rumble", 128, Style.SUN, 38)
	main.position = Vector2(0, 50)
	main.size = Vector2(1280, 140)
	main.add_theme_color_override("font_shadow_color", Style.HEAVY)
	main.add_theme_constant_override("shadow_offset_x", 0)
	main.add_theme_constant_override("shadow_offset_y", 11)
	main.add_theme_constant_override("shadow_outline_size", 38)
	result.add_child(main)
	result.add_child(top)
	if Season.is_on():
		var hat := Sprite2D.new()
		hat.name = "Hat"
		hat.texture = load("res://art/wear/%s.png" % ("midnight_26" if Season.look() == Season.Look.NEW_YEAR else "santa_26"))
		hat.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		hat.position = Vector2(338, 52)
		hat.rotation = -0.26
		hat.scale = Vector2.ONE * 0.52
		result.add_child(hat)
	return result


func _drop_title() -> void:
	_title.position.y = -260.0
	var drop := create_tween()
	drop.tween_property(_title, "position:y", 0.0, 0.9).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT).set_delay(0.2)


func _show_modes() -> void:
	_is_picking_cup = false
	_is_in_extras = false
	_clear_tiles()
	var actions: Array[Callable] = [
		_show_cups, single_chosen.emit, duel_chosen.emit, online_chosen.emit, friends_chosen.emit, _show_extras, _show_settings,
	]
	var shown := range(MODES.size())
	var tile := NARROW_TILE
	if not OnlineLink.is_possible():
		shown = shown.filter(func(i: int) -> bool: return MODES[i][0] != "online")
		tile = TILE
	for i in shown.size():
		var mode: Array = MODES[shown[i]]
		var x := 640.0 + (i - (shown.size() - 1) / 2.0) * (tile.x + 16.0) - tile.x / 2.0
		_add_tile(load("res://art/modes/%s.png" % mode[0]), mode[1], mode[2], mode[3], Rect2(x, 490, tile.x, tile.y), i, actions[shown[i]])
	var badge := Style.button(Rivals.my_name() if Rivals.my_name() else "Pick a username", Style.PAPER, 26)
	if Rivals.my_name():
		badge.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	badge.position = Vector2(28, 26)
	badge.pressed.connect(name_wanted.emit)
	var frame := Wardrobe.frames().x
	if frame and Rivals.my_name():
		# The frame takes the place of the button's own border.
		for state in ["normal", "hover", "pressed"]:
			badge.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		badge.position += Vector2(4, 4)
		badge.add_theme_color_override("font_color", Color.WHITE)
		badge.add_theme_color_override("font_hover_color", Style.SUN)
		badge.add_theme_color_override("font_focus_color", Color.WHITE)
		badge.custom_minimum_size.x = badge.get_theme_font("font").get_string_size(badge.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 48.0
		var border := Control.new()
		border.show_behind_parent = true
		border.mouse_filter = Control.MOUSE_FILTER_IGNORE
		border.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		border.draw.connect(func() -> void: Frames.draw_name(border, Rect2(Vector2.ZERO, border.size), frame))
		badge.add_child(border)
		if badge.has_node("Trim"):
			badge.get_node("Trim").queue_free()
	badge.visible = OnlineLink.is_possible() # Nobody else sees it otherwise.
	_tiles.add_child(badge)
	var board := Style.button("Leaderboard", Style.SUN, 24)
	board.position = Vector2(28, 98)
	board.visible = badge.visible
	board.pressed.connect(leaderboard_wanted.emit)
	_tiles.add_child(board)


func _show_extras() -> void:
	_is_in_extras = true
	_clear_tiles()
	var streak := Daily.streak()
	var note := "Two pets and one odd rule, new every day"
	if streak:
		note = "%s %s" % [DailyScreen.days(streak), tr("Done for today!" if Daily.is_done() else "Win today to keep it going!")]
	if Season.is_on() and not Daily.is_done():
		note = "A holiday challenge, new every day until January 6"
	var places: Array[Rect2] = []
	for i in 5:
		places.append(Rect2(640.0 + (i - 2.0) * (NARROW_TILE.x + 16.0) - NARROW_TILE.x / 2.0, 490, NARROW_TILE.x, NARROW_TILE.y))
	_add_tile(TRAINING_PICTURE, "Training", "Learn the moves with nothing to lose", Color("e0a8f0"), places[0], 0, training_chosen.emit)
	_add_tile(HOLIDAY_DAILY_PICTURE if Season.is_on() else DAILY_PICTURE, "Daily", note, Color("8fdc9a") if Daily.is_done() else Color("ffe07a"), places[1], 1, daily_chosen.emit)
	_add_tile(SCENES_PICTURE, "Scenes", "Stories and finishers you have seen, to watch again", Color("c4b4f4"), places[2], 2, scenes_chosen.emit)
	_add_tile(WARDROBE_PICTURE, "Wardrobe", "See how every pet is dressed, and change it", Color("8ab8ff"), places[3], 3, wardrobe_chosen.emit)
	_add_tile(BADGES_PICTURE, "Achievements", "Goals to reach, with hats as prizes", Color("ffd86a"), places[4], 4, badges_chosen.emit)
	var back := Style.button("Back", Style.PAPER, 28)
	back.position = Vector2(1112, 554)
	back.pressed.connect(_show_modes)
	_tiles.add_child(back)


func _show_cups() -> void:
	_is_picking_cup = true
	_clear_tiles()
	var notes: Array[String] = [
		"Five pets, and then the boss of the backyard.",
		"Everyone in the yard, one after the other.",
		"Beat the holiday visitors, and they join you until January 6.",
	]
	# The holiday cup comes first while it is there, and everything moves closer.
	var cups: Array[int] = [0, 1]
	var wide := 314.0
	if Season.is_on():
		cups = [2, 0, 1]
		wide = 246.0
	for i in cups:
		var climb := Ladder.open_climb(i, pets)
		if climb:
			notes[i] = tr("Go on with %s: fight %d of %d") % [climb.pet.name, climb.step + 1, climb.fights]
		var x := 56.0 + cups.find(i) * (wide + 16.0)
		_add_tile(CUP_PICTURES[i], Ladder.NAMES[i] if i == Ladder.Cup.HOLIDAY else tr("%s: %d fights") % [tr(Ladder.NAMES[i]), Ladder.FIGHTS[i]], notes[i],
			[Color("ffb84a"), Color("ffe07a"), Color("ff9a9a")][i], Rect2(x, 490, wide, TILE.y), cups.find(i), tournament_chosen.emit.bind(i))
		var story := Style.button("Story", Style.PAPER, 22)
		story.position = Vector2(x, 430)
		story.pressed.connect(cup_story_chosen.emit.bind(i))
		_tiles.add_child(story)
	var is_open := Rush.is_open()
	var rush_note := "Five tough ones in a row, on one life bar." if is_open else "Win the Backyard Cup with any pet to open Boss Rush."
	var run := Rush.open_run(pets) if is_open else null
	if run:
		rush_note = tr("Go on with %s: fight %d of %d") % [run.pet.name, run.step + 1, Rush.FIGHTS]
	_add_tile(RUSH_PICTURE, tr("Boss Rush: %d fights") % Rush.FIGHTS,
		rush_note,
		Color("ff9a8a"), Rect2(56.0 + cups.size() * (wide + 16.0), 490, wide, TILE.y), cups.size(), func() -> void:
			if is_open:
				rush_chosen.emit())
	if not is_open:
		(_tiles.get_child(-1).get_node("Picture") as TextureRect).modulate = Color(0.25, 0.2, 0.3, 0.6)
	var back := Style.button("Back", Style.PAPER, 28)
	back.position = Vector2(1070 if cups.size() == 2 else 1120, 554)
	back.pressed.connect(_show_modes)
	_tiles.add_child(back)


func _clear_tiles() -> void:
	if _tiles:
		_tiles.queue_free()
	_hint.text = ""
	_tiles = Control.new()
	_tiles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(_tiles)


## A big button that hops into place and grows a little when it is the one.
func _add_tile(picture: Texture2D, title: String, note: String, color: Color, area: Rect2, index: int, action: Callable) -> void:
	var tile := Style.card(area.size, 25 if area.size.x > NARROW_TILE.x else 23)
	Style.mark(tile, false, color)
	(tile.get_node("Picture") as TextureRect).texture = picture
	(tile.get_node("Title") as Label).text = title
	var width := (tile.get_theme_default_font()).get_string_size(tr(title), HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x
	if width > area.size.x - 18.0:
		(tile.get_node("Title") as Label).add_theme_font_size_override("font_size", int(23.0 * (area.size.x - 18.0) / width))
	tile.position = area.position
	tile.size = area.size
	tile.pivot_offset = area.size / 2.0
	_tiles.add_child(tile)
	tile.pressed.connect(func() -> void:
		Sound.play(preload("res://sounds/smack.wav"), 1.2, -4.0)
		action.call())
	tile.focus_entered.connect(func() -> void:
		_hint.text = note
		tile.z_index = 1
		create_tween().tween_property(tile, "scale", Vector2.ONE * 1.07, 0.1))
	tile.focus_exited.connect(func() -> void:
		tile.z_index = 0
		create_tween().tween_property(tile, "scale", Vector2.ONE, 0.1))
	tile.mouse_entered.connect(tile.grab_focus)
	tile.position.y += 300.0
	var hop := tile.create_tween()
	hop.tween_property(tile, "position:y", area.position.y, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(index * 0.05)
	if index == 0:
		tile.grab_focus()


func _show_settings() -> void:
	var page := SettingsPanel.new()
	page.can_reset = true
	page.backup_wanted.connect(backup_wanted.emit)
	page.closed.connect(func() -> void:
		# All wins may be gone, and the hidden pets with them.
		var left := pets.filter(func(pet: PetData) -> bool: return Ladder.has_joined(pet.name))
		if left.size() < pets.size():
			pets = left
			_bring_on_pets())
	page.closed.connect(_show_modes) # They may be in another language now.
	add_child(page)
