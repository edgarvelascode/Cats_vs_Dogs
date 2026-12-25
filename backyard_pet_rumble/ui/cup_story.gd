class_name CupStory
extends Node2D
## The opening of a tournament: a few moving pictures with a line of story under
## each. They go on by themselves, a press goes on sooner, and Skip ends it.

signal finished

enum Scene { BREAKFAST, THIEF, QUARREL, CUP, REMATCH, UPROAR, FINALE, VISITORS, PARTY }

const GROUND := 610.0
const LETTERS_PER_SECOND := 34.0
## Seconds a finished line stays up.
const PAUSE := 2.6
const FADE := 0.35
const DARK := Color(0.05, 0.03, 0.12)
const RING: Texture2D = preload("res://art/start.jpg")
const BOWL_FULL: Texture2D = preload("res://art/story/bowl_full.png")
const BOWL_EMPTY: Texture2D = preload("res://art/story/bowl_empty.png")
const SACK: Texture2D = preload("res://art/story/sack.png")
const TROPHY: Texture2D = preload("res://art/modes/tournament.png")

## For each cup, every scene with its line.
const STORIES: Array[Array] = [
	[
		[Scene.BREAKFAST, "At eight in the morning, the people go to work. From then on, the backyard belongs to the pets."],
		[Scene.THIEF, "Then one night, somebody came over the fence with a very large sack."],
		[Scene.QUARREL, "By morning, every bowl on the street was empty. Biscuit blamed Marmalade. Marmalade blamed everybody."],
		[Scene.CUP, "So the pets made a rule. One ring, one cup, six fights. The winner guards the bowls and runs the yard."],
		[Scene.FINALE, "Now the fence is full, and the bell is ready. Who will rule the backyard?"],
	],
	[
		[Scene.CUP, "The Backyard Cup was meant to settle everything."],
		[Scene.REMATCH, "It did not. Everybody who lost wanted another go, and they wanted it loudly."],
		[Scene.UPROAR, "So this time, everybody fights everybody. Twelve fights, and no naps in between."],
		[Scene.FINALE, "Win them all, and nobody on this street will ever argue with you again. Probably."],
	],
	[
		[Scene.BREAKFAST, "It was the most wonderful time of the year. The bowls were full, and nobody had bitten anybody in days."],
		[Scene.VISITORS, "Then the visitors came. One had a cold. One was a cookie. None of them had been invited."],
		[Scene.QUARREL, "They ate the snacks. They slept on the good cushions. They sang."],
		[Scene.PARTY, "So there is one more cup this year. Beat the visitors, and they behave, stay for the holidays and fight on your side."],
	],
]

var cup := Ladder.Cup.BACKYARD
## The pets that everybody knows. Hidden ones have no business here.
var pets: Array[PetData] = []

var _index := -1
var _scene := Scene.BREAKFAST
var _age := 0.0
var _clock := 0.0
## Everything that belongs to the scene on show.
var _world: Node2D
var _camera: Camera2D
var _effects: Effects
var _actors: Array[Fighter] = []
var _rigs: Array[PetRig] = []
var _props: Array[Sprite2D] = []
var _watchers: Watchers
var _words: Label
var _title: Label
var _go: Button
var _shade: ColorRect
var _is_leaving := false


func _ready() -> void:
	_camera = Camera2D.new()
	add_child(_camera)
	var overlay := CanvasLayer.new()
	add_child(overlay)
	for is_bottom: bool in [false, true]:
		var bar := ColorRect.new()
		bar.color = Color("1a1024")
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE if is_bottom else Control.PRESET_TOP_WIDE)
		bar.offset_top = -146 if is_bottom else 0
		bar.offset_bottom = 0 if is_bottom else 56
		overlay.add_child(bar)
	_shade = ColorRect.new()
	_shade.color = Color("1a1024")
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(_shade)

	_words = Style.label("", 31, Style.PAPER)
	_words.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_words.offset_left = 220
	_words.offset_right = -220
	_words.offset_top = -138
	_words.offset_bottom = -12
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_words.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	overlay.add_child(_words)
	_title = Style.label(Ladder.NAMES[cup], 78 if cup == Ladder.Cup.HOLIDAY else 116, Style.SUN, 38 if cup != Ladder.Cup.HOLIDAY else 28)
	# Over the feet, so that every face can be seen.
	_title.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_title.offset_top = -332
	_title.offset_bottom = -192
	_title.visible = false
	overlay.add_child(_title)
	_go = Style.button("Let's rumble!", Style.HEAVY, 36)
	_go.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_go.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_go.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_go.offset_bottom = -126
	_go.visible = false
	_go.pressed.connect(_leave)
	overlay.add_child(_go)
	var skip := Style.button("Skip", Style.PAPER, 26)
	skip.focus_mode = Control.FOCUS_NONE
	skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	skip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	skip.offset_right = -24 - SafeArea.side(self)
	skip.offset_top = 12
	skip.pressed.connect(_leave)
	overlay.add_child(skip)
	_show_scene(0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_leave()
		return
	var pressed := event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton
	if pressed and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		_move_on()


## The phone's back button skips the story.
func go_back() -> void:
	_leave()


func _leave() -> void:
	if not _is_leaving:
		_is_leaving = true
		finished.emit()


func _is_last() -> bool:
	return _index == STORIES[cup].size() - 1


## Seconds until the whole line is there.
func _reading() -> float:
	return _words.text.length() / LETTERS_PER_SECOND


func _move_on() -> void:
	if _age < _reading():
		_age = _reading()
	elif not _is_last():
		_show_scene(_index + 1)
	else:
		_leave()


func _show_scene(index: int) -> void:
	_index = index
	_age = 0.0
	_scene = STORIES[cup][index][0]
	_words.text = tr(STORIES[cup][index][1])
	_words.visible_characters = 0
	if _world:
		_world.queue_free()
	_world = Node2D.new()
	add_child(_world)
	_actors.clear()
	_rigs.clear()
	_props.clear()
	_watchers = null
	_shade.color.a = 1.0
	create_tween().tween_property(_shade, "color:a", 0.0, FADE)
	match _scene:
		Scene.BREAKFAST:
			_world.add_child(Location.picture(Location.YARD))
			for i in 4:
				_add_pet([0, 1, 3, 11][i], [190.0, 480.0, 800.0, 1100.0][i], 1 if i < 2 else -1, 0.74)
				_add_prop(BOWL_FULL, Vector2([300.0, 590.0, 690.0, 990.0][i], GROUND + 2), 0.42)
		Scene.THIEF:
			_world.add_child(Location.picture(Location.NIGHT))
			for x: float in [300.0, 560.0, 820.0]:
				_add_prop(BOWL_FULL, Vector2(x, GROUND + 2), 0.46)
			_add_prop(SACK, Vector2.ZERO, 0.62)
			_add_pet(-1, 0.0, -1, 0.84)
			# Only a shape in the dark, whoever it is.
			_rigs[0].modulate = DARK
			_props[3].modulate = Color(0.3, 0.26, 0.42)
			Sound.play(preload("res://sounds/whoosh.wav"), 0.7, -6.0)
		Scene.QUARREL:
			_world.add_child(Location.picture(Location.PORCH))
			_watchers = _add_watchers(Location.PORCH, pets.slice(2, 8))
			for i in 2:
				_add_pet(i, 640.0 + (i * 2 - 1) * 170.0, 1 - i * 2, 0.98)
			for x: float in [150.0, 640.0, 1130.0]:
				_add_prop(BOWL_EMPTY, Vector2(x, GROUND + 6), 0.5)
			Sound.cry(pets[0], false, 0.8)
		Scene.CUP:
			_add_ring()
			_add_prop(TROPHY, Vector2(640, 0), 1.0)
			for i in 2:
				_add_pet([4, 9][i], 640.0 + (i * 2 - 1) * 290.0, 1 - i * 2, 0.84)
		Scene.REMATCH:
			_world.add_child(Location.picture(Location.YARD))
			for i in 4:
				_add_pet([5, 2, 8, 7][i], [230.0, 500.0, 780.0, 1050.0][i], 1 if i < 2 else -1, 0.8)
			Sound.cry(pets[5], false, 0.8)
		Scene.UPROAR:
			_world.add_child(Location.picture(Location.GARAGE))
			for i in 4:
				_add_pet([10, 6, 3, 9][i], [240.0, 500.0, 780.0, 1040.0][i], 1 if i % 2 == 0 else -1, 0.8)
		Scene.FINALE:
			_world.add_child(Location.picture(Location.NIGHT))
			_watchers = _add_watchers(Location.NIGHT, pets.slice(2))
			for i in 2:
				_add_pet(i, 0.0, 1 - i * 2, 0.98)
		Scene.VISITORS:
			_world.add_child(Location.picture(Location.SNIFFLES))
			for i in 5:
				_add_visitor(i, 160.0 + i * 240.0, 1 if i < 3 else -1, 0.76)
			Sound.cry(_actors[1].pet, false, 0.8)
		Scene.PARTY:
			var is_party := Season.look() == Season.Look.NEW_YEAR
			_world.add_child(Location.picture(Location.FIZZ if is_party else Location.NIP))
			_watchers = _add_watchers(Location.FIZZ if is_party else Location.NIP, pets.slice(1, 8))
			_add_pet(0, 0.0, 1, 0.98)
			_add_visitor(4 if is_party else 3, 0.0, -1, 0.98)
	_effects = Effects.new()
	_world.add_child(_effects)
	_title.visible = false
	_go.visible = false
	if _scene in [Scene.FINALE, Scene.PARTY]:
		_slam_title()
	_act(0.0)


func _add_ring() -> void:
	var ring := Sprite2D.new()
	ring.texture = RING
	ring.scale = Vector2.ONE * 1120.0 / RING.get_height()
	# The middle of the floor is this far down the picture.
	ring.position = Vector2(640, GROUND + 1120.0 * (0.5 - 0.665))
	_world.add_child(ring)


func _add_watchers(place: int, who: Array[PetData]) -> Watchers:
	var result := Watchers.new()
	result.place = place
	result.pets = who
	_world.add_child(result)
	return result


## -1 is whoever came over the fence.
func _add_pet(which: int, x: float, facing: int, size: float) -> void:
	_add_actor(preload("res://pets/bandit/bandit.tres") if which < 0 else pets[which], x, facing, size)


func _add_visitor(which: int, x: float, facing: int, size: float) -> void:
	var file: String = Location.FILES[Location.SNIFFLES + which]
	_add_actor(load("res://pets/%s/%s.tres" % [file, file]), x, facing, size)


func _add_actor(pet: PetData, x: float, facing: int, size: float) -> void:
	var actor := Fighter.new(pet)
	actor.facing = facing
	_actors.append(actor)
	var rig: PetRig = pet.rig.instantiate()
	rig.scale = Vector2(facing, 1) * size
	rig.position = Vector2(x, GROUND)
	_world.add_child(rig)
	_rigs.append(rig)


## Stands on the ground at `at`.
func _add_prop(texture: Texture2D, at: Vector2, size: float) -> void:
	var prop := Sprite2D.new()
	prop.texture = texture
	prop.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	prop.offset.y = -100
	prop.scale = Vector2.ONE * size
	prop.position = at
	_world.add_child(prop)
	_props.append(prop)


func _slam_title() -> void:
	var wait := 1.1
	var slam := create_tween()
	slam.tween_interval(wait)
	slam.tween_callback(func() -> void:
		_title.pivot_offset = _title.size / 2.0
		_title.scale = Vector2.ONE * 2.2
		_title.modulate.a = 0.0
		_title.visible = true)
	slam.tween_property(_title, "scale", Vector2.ONE, 0.22).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	slam.parallel().tween_property(_title, "modulate:a", 1.0, 0.15)
	slam.tween_callback(func() -> void:
		Sound.play(preload("res://sounds/bell.wav"), 1.0, -2.0)
		_watchers.cheer(1.0)
		for rig in _rigs:
			rig.bounce(2.5))


func _process(delta: float) -> void:
	_age += delta
	_clock += delta
	_words.visible_characters = mini(int(_age * LETTERS_PER_SECOND), _words.text.length())
	if _is_last():
		if not _go.visible and _age > maxf(_reading(), 1.6):
			_go.visible = true
			_go.grab_focus()
	elif _age > _reading() + PAUSE:
		_show_scene(_index + 1)
	_act(delta)


func _act(delta: float) -> void:
	# A slow push towards the pets keeps every picture moving.
	var near := minf(_age / 9.0, 1.0)
	_camera.zoom = Vector2.ONE * (lerpf(1.06, 1.2, near) if _scene not in [Scene.FINALE, Scene.PARTY] else lerpf(1.12, 1.04, near))
	_camera.position = Vector2(640.0 + lerpf(-26.0, 26.0, near) * (1 if _index % 2 == 0 else -1), GROUND - 150.0)
	match _scene:
		Scene.BREAKFAST:
			for i in _rigs.size():
				_actors[i].act_out(Fighter.State.READY)
				# Now and then somebody takes a happy hop.
				var hop := maxf(0.0, sin(_clock * 3.2 + i * 1.7) - 0.55) * 60.0
				_rigs[i].position.y = GROUND - hop
		Scene.THIEF:
			_sneak()
		Scene.QUARREL:
			_quarrel(delta, 2)
		Scene.REMATCH, Scene.UPROAR:
			_quarrel(delta, 4)
		Scene.VISITORS:
			_quarrel(delta, 5)
		Scene.CUP:
			var fall := clampf(_age / 1.1, 0.0, 1.0)
			_props[0].position.y = lerpf(-80.0, GROUND - 78.0, ease(fall, 0.35)) + sin(_clock * 2.0) * 8.0
			_props[0].rotation = sin(_clock * 1.4) * 0.05
			if randf() < delta * 9.0:
				_effects.add("star", _props[0].position + Vector2(randf_range(-110, 110), randf_range(-210, 10)), Style.SUN, 0.5, 0.5)
			for actor in _actors:
				actor.act_out(Fighter.State.WON if fall >= 1.0 and _age < 2.6 else Fighter.State.READY)
		Scene.FINALE, Scene.PARTY:
			var come := clampf(_age / 0.8, 0.0, 1.0)
			for i in 2:
				_rigs[i].position.x = 640.0 - _actors[i].facing * (190.0 + 620.0 * (1.0 - come))
				if come < 1.0:
					_actors[i].act_out(Fighter.State.DASH, MoveData.Motion.BITE, 0.0, 2.0 * _actors[i].facing)
				else:
					_actors[i].act_out(Fighter.State.READY)
	for i in _rigs.size():
		_rigs[i].show_fighter(_actors[i], _rigs[i].position.x / PetRig.STEP, 0.0, delta)


## The shape drops over the fence, empties one bowl after the other, and leaves.
func _sneak() -> void:
	const STOPS: Array[float] = [900.0, 640.0, 380.0]
	const LEG := 1.15 ## Seconds from one bowl to the next.
	var rig := _rigs[0]
	var drop := clampf(_age / 0.6, 0.0, 1.0)
	var walk := _age - 0.8
	var x := 1130.0
	var is_moving := false
	if walk > 0.0:
		var leg := int(walk / LEG)
		var share := clampf((walk - leg * LEG) / (LEG * 0.6), 0.0, 1.0)
		if leg < STOPS.size():
			x = lerpf(1130.0 if leg == 0 else STOPS[leg - 1], STOPS[leg], share)
			is_moving = share < 1.0
			if not is_moving and _props[2 - leg].texture == BOWL_FULL:
				_props[2 - leg].texture = BOWL_EMPTY
				_effects.add("ring", _props[2 - leg].position + Vector2(0, -40), Style.PAPER, 0.5, 0.3)
				Sound.play(preload("res://sounds/smack.wav"), 1.5, -8.0)
		else:
			x = STOPS[-1] - (walk - STOPS.size() * LEG) * 420.0
			is_moving = true
	_actors[0].act_out(Fighter.State.DASH if is_moving else Fighter.State.READY, MoveData.Motion.BITE, 0.0, -1.4)
	rig.position = Vector2(x, GROUND - 330.0 * (1.0 - drop * drop))
	# The sack fills up along the way.
	var full := clampf(walk / (LEG * 3.0), 0.0, 1.0)
	_props[3].position = rig.position + Vector2(92, -44 + sin(_age * 14.0) * (5.0 if is_moving else 0.0))
	_props[3].scale = Vector2.ONE * lerpf(0.42, 0.78, full)


## Everybody shouts at everybody, in turn.
func _quarrel(delta: float, count: int) -> void:
	for i in count:
		var actor := _actors[i]
		var turn := fposmod(_age - i * (2.4 / count), 2.4)
		if turn < 0.3:
			actor.act_out(Fighter.State.WINDUP, MoveData.Motion.ROAR)
			actor.move.windup = 20
			actor.frames = int(20.0 * (1.0 - turn / 0.3))
		elif turn < 0.95:
			if actor.state == Fighter.State.WINDUP:
				_effects.add_element(actor.pet.element, _rigs[i].position + Vector2(actor.facing * 95.0, -120.0), 0.9, 6)
				Sound.cry(actor.pet, false, 0.5, -3.0)
				if _watchers:
					_watchers.cheer(0.5)
			actor.act_out(Fighter.State.RECOVER, MoveData.Motion.ROAR)
			actor.move.recovery = 100
			actor.frames = 100
		else:
			actor.act_out(Fighter.State.READY)
	if randf() < delta * 3.0:
		var i := randi() % count
		_effects.add_element(_actors[i].pet.element, _rigs[i].spot_around_body(), 0.6)
