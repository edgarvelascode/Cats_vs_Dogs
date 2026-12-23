class_name Practice
extends PanelContainer
## Teaches the moves one at a time, and then the combos. The rival stands
## still, or does the one thing the lesson is about.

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
	["free", FREE, "That's everything! Try things out, or pause to leave.", []],
]

var fight: Fight
var uses_touch := false

var _lesson := 0
var _count := 0
var _done := 0.0
var _clock := 0
var _combo: Combos
## A row of chips, one for each hit of a combo.
var _chips: HBoxContainer
var _title: Label
var _text: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", Style.box(Style.PAPER, 20, 5))
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	_title = Style.label("", 30)
	_text = Style.label("", 24)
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
	var saved := ConfigFile.new()
	if saved.load(FILE) == OK and saved.get_value("training", "knows_moves", false):
		_lesson = LESSONS.size() - 1
	_show_lesson()


## The ten moves come first, then the combos, then free practice.
func lesson() -> String:
	if _lesson < LESSONS.size() - 1:
		return LESSONS[_lesson][0]
	return "combo" if _lesson < LESSONS.size() - 1 + Combos.LIST.size() else "free"


## Goes to the next lesson, or back to the one before.
func turn_page(way: int) -> void:
	_lesson = clampi(_lesson + way, 0, LESSONS.size() - 1 + Combos.LIST.size())
	_count = 0
	_done = 0.0
	if lesson() == "combo":
		var saved := ConfigFile.new()
		saved.set_value("training", "knows_moves", true)
		saved.save(FILE)
	_show_lesson()


func _show_lesson() -> void:
	for chip in _chips.get_children():
		_chips.remove_child(chip)
		chip.queue_free()
	_combo = null
	if lesson() == "combo":
		_show_combo(_lesson - LESSONS.size() + 1)
		return
	var what: Array = LESSONS[-1] if lesson() == "free" else LESSONS[_lesson]
	_title.text = what[1] if what[0] == "free" else "%d of %d: %s" % [_lesson + 1, LESSONS.size() - 1, what[1]]
	var how: String = what[2]
	if "%s" in how:
		how = how % _buttons(what[3])
	_text.text = how
	reset_size()


func _show_combo(which: int) -> void:
	_combo = Combos.new(fight.pets[0].pet, which)
	_title.text = "Combo %d of %d" % [which + 1, Combos.LIST.size()]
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
			return "Quick in a hop (%s, %s)" % [_buttons(["hop"]), _buttons(["quick"])] if not uses_touch else "Quick in a hop"
		"special":
			var pet := fight.pets[0].pet
			return "%s%s" % ["" if Combos.special_of(pet) == pet.special_1 else "Toward + ", _buttons(["special"])]
	return (step as String).capitalize() if uses_touch else "%s (%s)" % [step.capitalize(), _buttons([step])]


func _buttons(controls: Array) -> String:
	if uses_touch:
		match controls[0]:
			"left": return "the thumb stick"
			"hop": return "the stick pushed up"
			"special": return "Special"
			"big_move": return "BIG"
		return (controls[0] as String).capitalize()
	return " and ".join(controls.map(func(control: String) -> String: return Controls.key_name(0, control)))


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
	match lesson():
		"walk":
			_count += 1 if absf(input.move) > 0.0 else 0
			if _count > 50:
				_pass()
		"guard":
			rival.move = foe.facing if foe.gap_to(me) > 6.0 else 0
			rival.quick = _clock % 80 == 0 and foe.gap_to(me) <= 9.0
		"heavy":
			rival.guard = true
		"special_1", "special_2":
			# A Copycat needs something to copy.
			if foe.last_special == null:
				foe.last_special = foe.pet.special_1
		"big_move":
			me.meter = Fighter.FULL_METER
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
		"dash", "hop":
			if mine and what == lesson():
				_pass()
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
		"toss", "big_move":
			if mine and what == "attack" and move == pet.get(lesson()):
				_pass()
		"special_1", "special_2":
			if mine and what in ["attack", "windup"] and fight.pets[0].recharge.get(pet.get(lesson()), 0) > 0 and fight.pets[0].last_special != null:
				if move == pet.get(lesson()) or pet.get(lesson()).kind == MoveData.Kind.COPY:
					_pass()


func _pass() -> void:
	_done = DONE_SECONDS
	_title.text = ["Nice!", "That's it!", "Good one!", "Perfect!"].pick_random()
	Sound.play(preload("res://sounds/bell.wav"), 1.6, -10.0)
