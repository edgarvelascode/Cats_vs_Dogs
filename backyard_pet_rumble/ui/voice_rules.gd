class_name VoiceRules
extends CenterContainer
## What players agree to before they can talk to a friend. Shows only once, and
## not at all to somebody who never turns voice on.

signal answered(yes: bool)

const RULES: Array[String] = [
	"Voice is for you and a friend. You must be 13 or older.",
	"No insults, threats, hate or sexual talk. Whoever does that can be banned.",
	"Don't say your full name, address, school or passwords.",
	"Your voice travels live through a service called LiveKit. We don't record it.",
	"You can mute, turn voice off, block or report at any time.",
]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Style.box(Style.PAPER, 28, 7))
	add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	card.add_child(column)
	column.add_child(Style.label("Talk to your friend", 48))
	for rule in RULES:
		var line := Style.label(rule, 26)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size.x = 860
		column.add_child(line)
	var tip := Style.label("Headphones sound best. Leave voice off when you're in the same room.", 24, Style.SPECIAL)
	column.add_child(tip)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	column.add_child(row)
	var yes := Style.button("I agree", Style.HEAVY)
	yes.pressed.connect(_answer.bind(true))
	row.add_child(yes)
	var no := Style.button("Not now", Style.PAPER)
	no.pressed.connect(_answer.bind(false))
	row.add_child(no)
	no.grab_focus.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_answer(false)


func _answer(yes: bool) -> void:
	if yes:
		Sound.voice_rules = true
		Sound.save()
	answered.emit(yes)
	queue_free()


## Turns voice on or off for good, and asks about the rules first if need be.
## They show on top of `over`. `then` is called once that is settled.
static func set_voice(on: bool, over: Node, then: Callable) -> void:
	if not on or Sound.voice_rules:
		Sound.voice = on
		Sound.save()
		if on:
			VoiceChat.ask_permission()
		then.call()
		return
	var page := VoiceRules.new()
	page.answered.connect(func(yes: bool) -> void:
		if yes:
			set_voice(true, over, then)
		else:
			then.call())
	over.add_child(page)
