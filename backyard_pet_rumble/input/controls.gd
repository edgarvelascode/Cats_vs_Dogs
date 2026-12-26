extends Node
## Autoload. Sets up keyboard and gamepad controls and reads them each frame.
## Change a key here and every screen that names it follows.

const KEYS := [
	{
		"left": KEY_A, "right": KEY_D, "hop": KEY_W, "guard": KEY_S,
		"quick": KEY_F, "heavy": KEY_G, "special": KEY_H, "toss": KEY_T, "big_move": KEY_R, "swap": KEY_E,
	},
	{
		"left": KEY_LEFT, "right": KEY_RIGHT, "hop": KEY_UP, "guard": KEY_DOWN,
		"quick": KEY_COMMA, "heavy": KEY_PERIOD, "special": KEY_SLASH, "toss": KEY_K, "big_move": KEY_L, "swap": KEY_M,
	},
]

const PAD_BUTTONS := {
	"left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT, "hop": JOY_BUTTON_A,
	"guard": JOY_BUTTON_RIGHT_SHOULDER, "quick": JOY_BUTTON_X, "heavy": JOY_BUTTON_Y,
	"special": JOY_BUTTON_B, "toss": JOY_BUTTON_LEFT_SHOULDER,
}


## Whether the player last touched the screen, rather than a key or a gamepad.
var is_touching := false


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		is_touching = true
	elif event is InputEventKey or event is InputEventJoypadButton:
		is_touching = false


func _ready() -> void:
	is_touching = DisplayServer.is_touchscreen_available()
	for player in KEYS.size():
		for control in KEYS[player]:
			var action := _action(player, control)
			InputMap.add_action(action, 0.4)
			var key := InputEventKey.new()
			key.physical_keycode = KEYS[player][control]
			InputMap.action_add_event(action, key)
			if control in PAD_BUTTONS:
				var button := InputEventJoypadButton.new()
				button.device = player
				button.button_index = PAD_BUTTONS[control]
				InputMap.action_add_event(action, button)
		_add_axis(player, "left", JOY_AXIS_LEFT_X, -1.0)
		_add_axis(player, "right", JOY_AXIS_LEFT_X, 1.0)
		_add_axis(player, "big_move", JOY_AXIS_TRIGGER_RIGHT, 1.0)
		_add_axis(player, "swap", JOY_AXIS_TRIGGER_LEFT, 1.0)
		# Up on the stick or the D-pad hops, too.
		_add_axis(player, "hop", JOY_AXIS_LEFT_Y, -1.0)
		var up := InputEventJoypadButton.new()
		up.device = player
		up.button_index = JOY_BUTTON_DPAD_UP
		InputMap.action_add_event(_action(player, "hop"), up)


func read(player: int) -> FightInput:
	var input := FightInput.new()
	input.move = signf(Input.get_axis(_action(player, "left"), _action(player, "right")))
	input.guard = Input.is_action_pressed(_action(player, "guard"))
	for press in ["hop", "quick", "heavy", "toss", "special", "big_move", "swap"]:
		input.set(press, Input.is_action_just_pressed(_action(player, press)))
	return input


func key_name(player: int, control: String) -> String:
	match KEYS[player][control]:
		KEY_LEFT: return "←"
		KEY_RIGHT: return "→"
		KEY_UP: return "↑"
		KEY_DOWN: return "↓"
		KEY_COMMA: return ","
		KEY_PERIOD: return "."
		KEY_SLASH: return "/"
	return OS.get_keycode_string(KEYS[player][control])


func _action(player: int, control: String) -> String:
	return "p%d_%s" % [player + 1, control]


func _add_axis(player: int, control: String, axis: JoyAxis, direction: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = player
	event.axis = axis
	event.axis_value = direction
	InputMap.action_add_event(_action(player, control), event)
