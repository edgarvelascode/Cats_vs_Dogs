class_name FightScreen
extends Node2D
## Shows a Fight: reads the players, advances the rules 60 times a second and
## turns what happens into movement, sound and effects.

signal menu_wanted
signal rematch_wanted

const GROUND := 610.0
## How far below the middle of the screen the pets stand. The on-screen buttons
## need them higher up.
const FEET := 225.0
const FEET_WITH_BUTTONS := 140.0
## The camera pulls back as the pets move apart. Even up close they stay small
## against the yard.
const NEAR_ZOOM := 0.92
const FAR_ZOOM := 0.72
const PET_SIZE := 0.66
const MIDDLE := (Fighter.YARD + Fighter.BODY) / 2.0

var left: PetData
var right: PetData
## A ComputerPlayer.Level, or -1 for two people.
var computer_level := -1

var fight: Fight

var _rigs: Array[PetRig] = []
var _toss_sprites := {}
## Places one frame ago. Drawing between the two keeps motion smooth on
## screens that refresh faster or slower than 60 times a second.
var _last_places: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _computer: ComputerPlayer
var _camera: Camera2D
var _effects: Effects
var _touch: TouchControls
var _overlay: CanvasLayer
var _banner: Label
var _panel: Control
var _shake := 0.0
## Counts down to the next flicker of each pet's element.
var _flicker := 0.0


func _ready() -> void:
	fight = Fight.new(left, right)
	fight.happened.connect(_on_happened)
	fight.tosses_clashed.connect(_on_tosses_clashed)
	fight.round_started.connect(_on_round_started)
	fight.round_ended.connect(_on_round_ended)
	fight.match_ended.connect(_on_match_ended)
	if computer_level >= 0:
		_computer = ComputerPlayer.new(fight, 1, computer_level as ComputerPlayer.Level)

	add_child(Style.yard())
	_camera = Camera2D.new()
	_camera.position = Vector2(640, GROUND - FEET)
	_camera.zoom = Vector2.ONE * NEAR_ZOOM
	_camera.limit_left = Style.YARD_LEFT
	_camera.limit_right = Style.YARD_RIGHT
	_camera.limit_top = Style.YARD_TOP
	_camera.limit_bottom = Style.YARD_BOTTOM
	add_child(_camera)
	for fighter in fight.pets:
		var rig: PetRig = fighter.pet.rig.instantiate()
		rig.scale = Vector2.ONE * PET_SIZE
		add_child(rig)
		_rigs.append(rig)
	_effects = Effects.new()
	add_child(_effects)

	_overlay = CanvasLayer.new()
	add_child(_overlay)
	var hud := Hud.new()
	hud.fight = fight
	_overlay.add_child(hud)
	_touch = TouchControls.new()
	_touch.fighter = fight.pets[0]
	_overlay.add_child(_touch)
	_banner = Style.label("", 96, Style.SUN, 26)
	_banner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_banner.offset_bottom = -200
	_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_banner)
	_add_pause_button()

	fight.start_round()


func _physics_process(_delta: float) -> void:
	var inputs: Array[FightInput] = [Controls.read(0), Controls.read(1)]
	_touch.add_to(inputs[0])
	_remember_places()
	if _computer:
		inputs[1] = _computer.read()
	fight.step(inputs[0], inputs[1])
	if fight.phase == Fight.Phase.FIGHTING and fight.frames_left > Fight.ROUND_SECONDS * 60 - 45:
		_banner.text = "Rumble!"
	elif fight.phase == Fight.Phase.FIGHTING:
		_banner.text = ""


func _process(delta: float) -> void:
	var blend := Engine.get_physics_interpolation_fraction()
	for i in 2:
		var fighter := fight.pets[i]
		var place := _last_places[i].lerp(Vector2(fighter.x, fighter.y), blend)
		_rigs[i].position = _to_screen(place.x, place.y)
		if fight.freeze > 0 and fighter.state == Fighter.State.STUNNED:
			_rigs[i].position.x += randf_range(-5.0, 5.0)
		# Hold the pose while a hit freezes the action.
		_rigs[i].show_fighter(fighter, place.x, place.y, delta if fight.freeze == 0 else delta * 0.2)
	_show_tosses(delta, blend)
	_show_elements(delta)
	_follow(delta)
	_shake = maxf(0.0, _shake - delta * 60.0)
	_camera.offset = Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and fight.phase != Fight.Phase.MATCH_OVER:
		_pause()


func _remember_places() -> void:
	for i in 2:
		_last_places[i] = Vector2(fight.pets[i].x, fight.pets[i].y)


## The camera follows the pets across the yard and keeps both in view.
func _follow(delta: float) -> void:
	var middle := (_rigs[0].position.x + _rigs[1].position.x) / 2.0
	var apart := absf(_rigs[0].position.x - _rigs[1].position.x)
	var zoom := clampf(get_viewport_rect().size.x / (apart + 900.0), FAR_ZOOM, NEAR_ZOOM)
	var feet := FEET_WITH_BUTTONS if _touch.visible else FEET
	var goal := Vector2(middle, GROUND - feet / zoom)
	var share := 1.0 - exp(-4.0 * delta)
	_camera.position = _camera.position.lerp(goal, share)
	_camera.zoom = _camera.zoom.lerp(Vector2.ONE * zoom, share)


func _to_screen(x: float, y: float) -> Vector2:
	return Vector2(640.0 + (x - MIDDLE) * PetRig.STEP, GROUND - y * PetRig.STEP)


## Lightning or fire plays over a pet during its stronger attacks.
func _show_elements(delta: float) -> void:
	_flicker -= delta
	if _flicker > 0.0 or fight.freeze > 0:
		return
	_flicker = 0.045
	for i in 2:
		var fighter := fight.pets[i]
		var pet := fighter.pet
		if fighter.state not in [Fighter.State.WINDUP, Fighter.State.LUNGE]:
			continue
		if fighter.move in [pet.quick, pet.toss]:
			continue
		var big := fighter.move == pet.big_move
		_effects.add_element(pet.element, _rigs[i].spot_around_body(), 1.3 if big else 0.85, 2 if big else 1)
	for toss in fight.tosses:
		_effects.add_element(toss.owner.pet.element, _to_screen(toss.x, toss.y), 0.5)


func _show_tosses(delta: float, blend: float) -> void:
	for toss in fight.tosses:
		if toss not in _toss_sprites:
			var sprite := Sprite2D.new()
			sprite.texture = toss.move.texture
			sprite.scale = Vector2.ONE * 0.2 * toss.move.size
			add_child(sprite)
			_toss_sprites[toss] = sprite
		var behind := toss.direction * toss.move.flight_speed * (1.0 - blend)
		_toss_sprites[toss].position = _to_screen(toss.x - behind, toss.y)
		_toss_sprites[toss].rotation += delta * TAU * toss.move.spin * toss.direction
	for toss in _toss_sprites.keys():
		if toss not in fight.tosses:
			_toss_sprites[toss].queue_free()
			_toss_sprites.erase(toss)


func _on_happened(what: String, who: Fighter, move: MoveData) -> void:
	var rig := _rigs[fight.pets.find(who)]
	var feet := _to_screen(who.x, who.y)
	var chest := feet + Vector2(who.facing * 30.0, -95.0)
	var sand := Color("f0d9a0")
	match what:
		"hop":
			_effects.add("dust", feet, sand, 0.8, 0.35)
			_play("whoosh.wav", 1.4, -16.0)
		"land":
			_effects.add("dust", feet, sand, 0.9, 0.35)
			rig.bounce(2.6)
		"dash":
			_effects.add("dust", feet, sand, 1.2, 0.4)
			_play("whoosh.wav", 1.25, -12.0)
		"air_attack":
			_play("whoosh.wav", 1.2, -9.0)
		"attack":
			_play("whoosh.wav", randf_range(0.9, 1.15), -8.0)
			if move == who.pet.big_move:
				_effects.add("words", feet + Vector2(0, -230), Style.SUN, 1.0, 0.9, move.title + "!")
			if move != who.pet.quick:
				_play_stream(who.pet.attack_sound, 0.85 if move == who.pet.big_move else 1.0,
					-6.0 if move == who.pet.toss else 0.0)
			if move.motion in [MoveData.Motion.SWIPE, MoveData.Motion.SWAT]:
				_effects.add("slash", feet + Vector2(who.facing * 118.0, -84.0), Color("ffd9a0"),
					(1.25 if move.motion == MoveData.Motion.SWIPE else 0.8) * who.facing, 0.18)
			if move.kind == MoveData.Kind.LUNGE:
				_effects.add("dust", feet, sand, 1.3, 0.45)
			elif move.motion == MoveData.Motion.ROAR:
				_effects.add("ring", feet + Vector2(who.facing * 70.0, -120.0), Color("ffb13c"), 1.0, 0.4)
				for i in 3:
					_effects.add_element(who.pet.element, feet + Vector2(who.facing * (95.0 + i * 38.0), -105.0), 1.0 + i * 0.25, 4)
		"hit", "guard_broken", "knockout":
			var weight := clampf(move.damage / 12.0, 0.6, 1.8)
			_effects.add("star", chest, Style.SUN if weight < 1.2 else Color("ff7a3c"), weight, 0.28)
			if move.damage >= 9.0:
				var rival := fight.pets[1 - fight.pets.find(who)]
				_effects.add_element(rival.pet.element, chest, weight, 7)
			_play("smack.wav" if weight > 0.8 else "thump.wav", randf_range(0.92, 1.1), 0.0)
			_shake = maxf(_shake, 9.0 * weight)
			rig.flash()
			if move.damage >= 9.0 or what == "knockout":
				_play_stream(who.pet.hurt_sound, randf_range(0.95, 1.1))
			if what == "guard_broken":
				_effects.add("words", feet + Vector2(0, -210), Color.WHITE, 1.0, 0.8, "Guard broken!")
		"blocked":
			_effects.add("ring", chest, Color.WHITE, 0.35, 0.2)
			_play("block.wav", randf_range(0.95, 1.1), -4.0)


func _on_tosses_clashed(x: float, y: float) -> void:
	_effects.add("star", _to_screen(x, y), Color.WHITE, 0.6, 0.22)
	_play("block.wav", 1.2, -4.0)


func _play(file: String, pitch: float, volume := 0.0) -> void:
	_play_stream(load("res://sounds/" + file), pitch, volume)


func _play_stream(stream: AudioStream, pitch: float, volume := 0.0) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.pitch_scale = pitch
	player.volume_db = volume
	player.finished.connect(player.queue_free)
	add_child(player)
	player.play()


func _on_round_started(number: int) -> void:
	_banner.text = "Last round" if fight.wins == ([1, 1] as Array[int]) else "Round %d" % number
	_play("bell.wav", 1.0, -6.0)


func _on_round_ended(winner: int) -> void:
	if winner < 0:
		_banner.text = "Draw!"
		return
	var loser := fight.pets[1 - winner]
	if loser.life > 0.0:
		_banner.text = "Time! %s wins" % fight.pets[winner].pet.name
	else:
		_banner.text = "Knockout!"
		_shake = 22.0


func _on_match_ended(winner: int) -> void:
	_banner.text = ""
	_show_panel("%s wins the yard!" % fight.pets[winner].pet.name, "Rematch", rematch_wanted.emit)
	_panel.offset_bottom = -250 # Leave the winner in view.


func _add_pause_button() -> void:
	var button := Style.button("II", Style.PAPER, 22)
	button.focus_mode = Control.FOCUS_NONE
	button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	button.offset_left = -32
	button.offset_right = 32
	button.offset_top = 112
	button.pressed.connect(_pause)
	_overlay.add_child(button)


func _pause() -> void:
	if _panel:
		return
	get_tree().paused = true
	_show_panel("Paused", "Keep fighting", _resume, _controls_help())


func _resume() -> void:
	_panel.queue_free()
	_panel = null
	_touch.modulate.a = 1.0
	get_tree().paused = false


func _show_panel(title: String, main_button: String, action: Callable, help: Control = null) -> void:
	_touch.modulate.a = 0.0
	_panel = CenterContainer.new()
	_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Style.box(Style.PAPER, 28, 7))
	_panel.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	card.add_child(column)
	column.add_child(Style.label(title, 56))
	if help:
		column.add_child(help)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	column.add_child(buttons)
	var go := Style.button(main_button, Style.HEAVY)
	go.pressed.connect(action)
	buttons.add_child(go)
	var menu := Style.button("Menu", Style.SUN)
	menu.pressed.connect(menu_wanted.emit)
	buttons.add_child(menu)
	_overlay.add_child(_panel)
	go.grab_focus()


func _controls_help() -> Control:
	var grid := GridContainer.new()
	var two := _computer == null
	grid.columns = 3 if two else 2
	grid.add_theme_constant_override("h_separation", 36)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var rows := {
		"Move, tap twice to dash": ["left", "right"], "Hop": ["hop"], "Guard (hold)": ["guard"],
		"Toss, up to 3": ["toss"], "Quick": ["quick"], "Heavy, breaks Guard": ["heavy"],
	}
	for pair in [["Special", "special"], ["Toward + Special", "special"], ["Big Move, full meter", "big_move"]]:
		rows[pair[0]] = [pair[1]]
	for what in rows:
		var name_label := Style.label(what, 24)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		grid.add_child(name_label)
		for player in 2 if two else 1:
			var names: Array = rows[what].map(func(control: String) -> String:
				return Controls.key_name(player, control))
			grid.add_child(Style.label("  ".join(names), 24, Style.SPECIAL))
	return grid
