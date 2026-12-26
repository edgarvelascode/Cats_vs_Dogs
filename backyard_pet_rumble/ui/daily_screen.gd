class_name DailyScreen
extends CanvasLayer
## What today's challenge is, and how many days in a row were won.

signal fight_wanted
signal back_wanted

var daily: Daily


func _ready() -> void:
	add_child(Style.backdrop(Location.texture(daily.place), Color(0.66, 0.64, 0.76)))
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	center.add_child(column)
	column.add_child(Style.label(daily.title, 60, Style.SUN, 22))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	column.add_child(row)
	row.add_child(_make_card(daily.pet, tr("You: %s")))
	var middle := PanelContainer.new()
	middle.add_theme_stylebox_override("panel", Style.box(Style.PAPER, 26, 6))
	middle.custom_minimum_size = Vector2(430, 320)
	row.add_child(middle)
	var text := VBoxContainer.new()
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", 10)
	middle.add_child(text)
	text.add_child(Style.label("Today's twist", 24))
	text.add_child(Style.label(Twist.TITLES[daily.twist], 50, Style.HEAVY))
	_add_text(text, Twist.NOTES[daily.twist], 26)
	if daily.note:
		_add_text(text, daily.note, 24, Style.QUICK)
	var streak := Daily.streak()
	var note := "Win today to start a streak."
	if Daily.is_done():
		note = tr("Done for today! %s Come back tomorrow, or play it again for fun.") % days(streak)
	elif streak:
		note = "%s %s" % [days(streak), tr("Win today to keep it going!")]
	_add_text(text, note, 22, Style.SPECIAL)
	row.add_child(_make_card(daily.rival, tr("Rival: %s")))
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 18)
	column.add_child(buttons)
	var back := Style.button("Back", Style.PAPER, 28)
	back.pressed.connect(go_back)
	buttons.add_child(back)
	var tag := Style.button("Tag team: on" if PetSelect.is_tag else "Tag team: off", Style.SUN if PetSelect.is_tag else Style.PAPER, 28)
	tag.pressed.connect(func() -> void:
		PetSelect.is_tag = not PetSelect.is_tag
		tag.text = "Tag team: on" if PetSelect.is_tag else "Tag team: off"
		Style.mark(tag, false, Style.SUN if PetSelect.is_tag else Style.PAPER))
	buttons.add_child(tag)
	var go := Style.button("Again!" if Daily.is_done() else "Fight!", Style.HEAVY, 36)
	go.pressed.connect(fight_wanted.emit)
	buttons.add_child(go)
	go.grab_focus.call_deferred()
	Festive.hang_over(self, Festive.Amount.SKY)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()


func go_back() -> void:
	back_wanted.emit()


static func days(streak: int) -> String:
	return Style.say("1 day in a row." if streak == 1 else "%d days in a row.").replace("%d", str(streak))


func _make_card(pet: PetData, title: String) -> Button:
	var card := Style.card(Vector2(280, 320), 26)
	card.focus_mode = Control.FOCUS_NONE
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Style.mark(card, false, pet.color.lightened(0.45))
	(card.get_node("Picture") as TextureRect).texture = pet.portrait
	(card.get_node("Title") as Label).text = title % pet.name
	return card


func _add_text(to: Control, text: String, font_size: int, color := Style.INK) -> void:
	var label := Style.label(text, font_size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 370
	to.add_child(label)
