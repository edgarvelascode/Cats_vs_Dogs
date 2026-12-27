class_name VoiceSign
extends Control
## A microphone next to the clock in fights between friends. Shows whether voice
## is on and who is talking. A tap, or V, mutes and unmutes.

signal turn_on_wanted

const SIZE := Vector2(76, 52)

var voice: VoiceChat


func _init() -> void:
	custom_minimum_size = SIZE
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


## Buttons only follow the first finger, so touches are looked up here.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not is_instance_valid(voice):
		return
	if event is InputEventKey and event.pressed and not event.is_echo() and (event as InputEventKey).physical_keycode == KEY_V:
		press()
	elif event is InputEventScreenTouch and event.pressed or event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
		var at: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if Rect2(Vector2.ZERO, size).has_point(at):
			press()
			get_viewport().set_input_as_handled()


func press() -> void:
	if voice.state == VoiceChat.State.TALKING:
		voice.mute(not voice.is_muted)
	elif not voice.is_wanted:
		turn_on_wanted.emit()


func _draw() -> void:
	if not is_instance_valid(voice):
		return
	var is_live := voice.state == VoiceChat.State.TALKING
	var fill := Style.PAPER
	if voice.am_i_talking():
		fill = Color("8fdc9a")
	elif not is_live:
		fill = Color("b9b2bd")
	draw_style_box(Style.box(fill, 18, 5), Rect2(Vector2.ZERO, size))
	var middle := Vector2(size.x / 2.0 - 8.0, size.y / 2.0)
	draw_line(middle + Vector2(0, -8), middle + Vector2(0, 2), Style.INK, 12.0)
	draw_circle(middle + Vector2(0, -8), 6.0, Style.INK, true, -1.0, true)
	draw_circle(middle + Vector2(0, 2), 6.0, Style.INK, true, -1.0, true)
	draw_arc(middle + Vector2(0, 1), 11.0, 0.0, PI, 16, Style.INK, 3.0, true)
	draw_line(middle + Vector2(0, 12), middle + Vector2(0, 17), Style.INK, 3.0)
	if not is_live and voice.is_wanted and voice.state != VoiceChat.State.BROKEN:
		# On its way.
		var lit := Time.get_ticks_msec() / 350 % 3
		for i in 3:
			draw_circle(Vector2(size.x - 16.0, 14.0 + i * 12.0), 3.5, Style.INK if i == lit else Color(Style.INK, 0.35), true, -1.0, true)
	elif not is_live or voice.is_muted:
		draw_line(middle + Vector2(-15, -15), middle + Vector2(15, 16), Style.HEAVY, 5.0, true)
	if is_live:
		# The friend's voice.
		var color := Style.SPECIAL if voice.is_friend_talking() else Color(Style.INK, 0.25)
		for i in 2:
			draw_arc(Vector2(size.x - 27.0, size.y / 2.0), 7.0 + i * 7.0, -0.8, 0.8, 10, color, 4.0, true)
