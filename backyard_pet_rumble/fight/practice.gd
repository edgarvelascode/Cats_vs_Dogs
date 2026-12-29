class_name Practice
extends PanelContainer
## Teaches the moves one at a time, and then the combos. The rival stands
## still, or does the one thing the lesson is about.

## Only for the first lessons, after the last one.
signal finished

const DONE_SECONDS := 1.3
const FREE := "Free practice"
const FILE := "user://training.cfg"

## What to do, how to do it, and the button. "%s" is the key or button.
const LESSONS := [
	["walk", "Walk", "Move left and right with %s.", ["left", "right"]],
	["dash", "Dash", "Push the same way twice, quickly.", ["left", "right"]],
	["hop", "Hop", "Press %s. Hold a direction to hop that way.", ["hop"]],
	["quick", "Quick", "Get close and land a Quick with %s. It beats a slow Heavy.", ["quick"]],
	["guard", "Guard", "Hold %s and block two attacks.", ["guard"]],
	["heavy", "Heavy", "Your rival is guarding. Break through with a Heavy: %s.", ["heavy"]],
	["toss", "Toss", "Throw something from far away with %s. You carry three.", ["toss"]],
	["special_1", "First special", "Press %s without moving.", ["special"]],
	["special_2", "Second special", "Hold towards your rival and press %s.", ["special"]],
	["big_move", "Big Move", "Your meter is full. Press %s!", ["big_move"]],
	["spammer", "Beat the spammer", "Hold %s against four Quicks. Your rival is out of breath then, so hit back!", ["guard"]],
	["free", FREE, "That's everything! Try things out, or pause to leave.", []],
]

## The lessons for somebody who has never played.
const FIRST: Array[String] = ["walk", "quick", "guard", "hop", "heavy", "special_1", "big_move"]
## Frames in which a hit still counts as punishing a rival who is out of breath.
const CHANCE := 80

var fight: Fight
var is_first_time := false
var uses_touch := false

var _lessons: Array = LESSONS
var _lesson := 0
var _count := 0
var _done := 0.0
var _clock := 0
var _has_cleared := false
var _combo: Combos
## A row of chips, one for each hit of a combo.
var _chips: HBoxContainer
var _title: Label
var _text: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	_title = Style.label("", 30)
	_text = Style.label("", 26)
	column.add_child(_title)
	column.add_child(_text)
	_chips = HBoxContainer.new()
	_chips.alignment = BoxContainer.ALIGNMENT_CENTER
	_chips.add_theme_constant_override("separation", 10)
	column.add_child(_chips)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	offset_top = 176
	fight.happened.connect(_on_happened)
	# Whoever knows the moves goes straight to the combos.
	if is_first_time:
		_lessons = LESSONS.filter(func(what: Array) -> bool: return what[0] in FIRST)
	elif _saved().get_value("training", "knows_moves", false):
		_lesson = LESSONS.size() - 1
	_show_lesson()


static func _saved() -> ConfigFile:
	var saved := ConfigFile.new()
	saved.load(FILE)
	return saved


## Whether to ask a new player to learn the moves. That happens once.
static func is_offer_due() -> bool:
	return not _saved().get_value("training", "was_offered", false) and Wardrobe.all_wins() == 0 and not _saved().get_value("training", "knows_moves", false)


## Whoever has been through the first lessons once.
static func is_learned() -> bool:
	return _saved().get_value("training", "knows_moves", false)


static func remember(what: String) -> void:
	var saved := _saved()
	saved.set_value("training", what, true)
	saved.save(FILE)


## The moves come first, then the combos, then free practice.
func lesson() -> String:
	if is_first_time:
		return _lessons[_lesson][0] if _lesson < _lessons.size() else "free"
	if _lesson < LESSONS.size() - 1:
		return LESSONS[_lesson][0]
	return "combo" if _lesson < LESSONS.size() - 1 + Combos.LIST.size() else "free"


## Goes to the next lesson, or back to the one before.
func turn_page(way: int) -> void:
	_lesson = clampi(_lesson + way, 0, _lessons.size() if is_first_time else LESSONS.size() - 1 + Combos.LIST.size())
	_count = 0
	_done = 0.0
	if is_first_time and lesson() == "free":
		finished.emit()
		return
	if lesson() == "combo":
		remember("knows_moves")
	_show_lesson()


func _show_lesson() -> void:
	for chip in _chips.get_children():
		_chips.remove_child(chip)
		chip.queue_free()
	_combo = null
	_text.visible = true
	add_theme_stylebox_override("panel", Style.box(Style.PAPER, 20, 5))
	if lesson() == "combo":
		_show_combo(_lesson - LESSONS.size() + 1)
		return
	var what: Array = LESSONS[-1] if lesson() == "free" else _lessons[_lesson]
	_title.text = what[1] if what[0] == "free" else tr("%d of %d: %s") % [_lesson + 1, _lessons.size() if is_first_time else LESSONS.size() - 1, tr(what[1])]
	var how := tr("Hop over what your rival throws with %s." if _is_dodging() else what[2])
	if "%s" in how:
		how = how % _buttons(what[3])
	_text.text = how
	reset_size()


func _show_combo(which: int) -> void:
	_combo = Combos.new(fight.pets[0].pet, which)
	_title.text = tr("Combo %d of %d") % [which + 1, Combos.LIST.size()]
	_text.text = "Land these one right after the other."
	for step: String in _combo.steps:
		var chip := PanelContainer.new()
		chip.add_child(Style.label(_name_of(step), 24))
		_chips.add_child(chip)
	_mark_chips()


func _mark_chips() -> void:
	for i in _chips.get_child_count():
		var fill := Color("8fdc9a") if i < _combo.done else Style.SUN if i == _combo.done else Color.WHITE
		(_chips.get_child(i) as Control).add_theme_stylebox_override("panel", Style.box(fill, 14, 4))
	reset_size()


func _name_of(step: String) -> String:
	match step:
		"hop_quick":
			return tr("Quick in a hop (%s, %s)") % [_buttons(["hop"]), _buttons(["quick"])] if not uses_touch else tr("Quick in a hop")
		"special":
			var pet := fight.pets[0].pet
			return "%s%s" % ["" if Combos.special_of(pet) == pet.special_1 else tr("Toward + "), _buttons(["special"])]
	var title := tr(TouchControls.BUTTONS[step][0]) if step != "big_move" else tr("Big Move")
	return title if uses_touch else "%s (%s)" % [title, _buttons([step])]


func _buttons(controls: Array) -> String:
	if uses_touch:
		match controls[0]:
			"left": return tr("the thumb stick")
			"hop": return tr("the stick pushed up")
		return tr(TouchControls.BUTTONS[controls[0]][0])
	return tr(" and ").join(controls.map(func(control: String) -> String: return Controls.key_name(0, control)))


## Call once a frame. Returns what the rival does.
func step(input: FightInput, delta: float) -> FightInput:
	var me := fight.pets[0]
	var foe := fight.pets[1]
	_clock += 1
	if _done > 0.0:
		_done -= delta
		if _done <= 0.0:
			turn_page(1)
		return FightInput.new()
	var rival := FightInput.new()
	if me.state == Fighter.State.HOP:
		for toss in fight.tosses:
			_has_cleared = _has_cleared or toss.owner == foe and absf(toss.x - me.x) < 5.0
	match lesson():
		"walk":
			_count += 1 if absf(input.move) > 0.0 else 0
			if _count > 50:
				_pass()
		"guard":
			rival.move = foe.facing if foe.gap_to(me) > 6.0 else 0
			rival.quick = _clock % 80 == 0 and foe.gap_to(me) <= 9.0
		"hop":
			if _is_dodging():
				foe.tosses_left = Fighter.MAX_TOSSES
				rival.toss = _clock % 110 == 0 and foe.gap_to(me) > 24.0
				rival.move = -foe.facing if foe.gap_to(me) <= 45.0 else 0
		"heavy":
			rival.guard = true
		"spammer":
			# Quick after quick, and then a break to catch some breath.
			var is_tired := _count > 0 and _clock - _count < CHANCE
			if not is_tired and foe.state != Fighter.State.STUNNED:
				rival.move = foe.facing if foe.gap_to(me) > 6.0 else 0
				rival.quick = _clock % 6 == 0 and foe.gap_to(me) <= 9.0
		"special_1", "special_2":
			# A Copycat needs something to copy.
			if foe.last_special == null:
				foe.last_special = foe.pet.special_1
		"big_move":
			if _count == 0:
				# Not during the wind-up, or there would be a second one.
				if me.can_act():
					me.meter = Fighter.FULL_METER
			elif _clock - _count > 70:
				_pass()
		"combo":
			if _combo.is_late(_clock):
				_combo.done = 0
				_mark_chips()
			if _combo.done == 0 and me.can_act():
				# Everything is ready for the next try.
				me.meter = Fighter.FULL_METER
				me.tosses_left = Fighter.MAX_TOSSES
				me.stash = Fighter.MAX_STASH
				me.recharge.clear()
			if foe.last_special == null:
				foe.last_special = foe.pet.special_1
	return rival


func _on_happened(what: String, who: Fighter, move: MoveData) -> void:
	if _done > 0.0:
		return
	var mine := who == fight.pets[0]
	var pet := fight.pets[0].pet
	match lesson():
		"combo":
			if not mine and move and what in ["hit", "tail_dropped", "guard_broken"]:
				_combo.hit(move, fight.pets[0].state == Fighter.State.HOP, _clock)
				_mark_chips()
				if _combo.is_done():
					_pass()
		"dash":
			if mine and what == "dash":
				_pass()
		"hop":
			# At first, any hop will do. Afterwards it has to clear something.
			if mine and what == "land" and (not _is_dodging() or _has_cleared):
				_pass()
			elif mine and what == "hop":
				_has_cleared = false
		"quick":
			if not mine and move == pet.quick and what in ["hit", "tail_dropped"]:
				_pass()
		"guard":
			if mine and what == "blocked":
				_count += 1
				if _count >= 2:
					_pass()
		"heavy":
			if not mine and what == "guard_broken":
				_pass()
		"spammer":
			if not mine and what == "breathless":
				_count = _clock
			elif not mine and _count > 0 and _clock - _count < CHANCE and what in ["hit", "tail_dropped"]:
				_pass()
		"big_move":
			# Not before it has landed, or it would never be seen.
			if mine and what == "attack" and move == pet.big_move:
				_count = _clock
			elif not mine and move == pet.big_move and what in ["hit", "guard_broken", "tail_dropped", "blocked"]:
				_pass()
		"toss":
			if mine and what == "attack" and move == pet.get(lesson()):
				_pass()
		"special_1", "special_2":
			if mine and what in ["attack", "windup"] and fight.pets[0].recharge.get(pet.get(lesson()), 0) > 0 and fight.pets[0].last_special != null:
				if move == pet.get(lesson()) or pet.get(lesson()).kind == MoveData.Kind.COPY:
					_pass()


## In the first lessons, there is something to hop over.
func _is_dodging() -> bool:
	return is_first_time and lesson() == "hop"


func _pass() -> void:
	_done = DONE_SECONDS
	add_theme_stylebox_override("panel", Style.box(Color("8fdc9a"), 20, 5))
	_text.visible = false
	_title.text = ["Nice!", "That's it!", "Good one!", "Perfect!"].pick_random()
	reset_size()
	Sound.play(preload("res://sounds/bell.wav"), 1.6, -10.0)
