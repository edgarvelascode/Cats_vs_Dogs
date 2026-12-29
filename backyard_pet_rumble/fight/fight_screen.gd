class_name FightScreen
extends Node2D
## Shows a Fight: reads the players, advances the rules 60 times a second and
## turns what happens into movement, sound and effects.

signal menu_wanted
signal rematch_wanted
## A rematch, but first another pet.
signal other_pet_wanted
## Online, once: at the end, or when somebody leaves before that.
signal settled(has_won: bool)
## The player beat a tournament rival and wants to climb on.
signal climb_wanted
## The first lessons are over, and the player wants a real fight.
signal first_fight_wanted
## Sent as soon as the last round ends. The winner is 0 for the left pet.
signal match_won(winner: int)

const GROUND := 610.0
## How far below the middle of the screen the pets stand. The on-screen buttons
## need them higher up.
const FEET := 225.0
const FEET_WITH_BUTTONS := 122.0
## Further down when it is all over, to leave room for the card with the winner.
const FEET_AT_END := 290.0
## The camera pulls back as the pets move apart. Even up close they stay small
## against the yard.
const NEAR_ZOOM := 0.92
## How much closer it comes for a Big Move, and how dark the yard gets.
const BIG_ZOOM := 1.16
const BIG_DARK := Color(0.4, 0.34, 0.56)
const FAR_ZOOM := 0.72
const PET_SIZE := 0.8
## The finishers and their props are made for pets of this size. The camera moves
## closer during one, so nobody seems to shrink.
const FINISHER_SIZE := 0.66
## Heights over a pet's feet are written down for that size, too.
const GROWN := PET_SIZE / FINISHER_SIZE
## Seconds to wait for the other device before saying so, and before giving up.
const STALL_NOTE := 0.5
const STALL_LIMIT := 30.0
## A watched fight plays this many frames behind, so that it runs smoothly. When
## it falls back further than that, it hurries, and after a long time it skips.
const SHOW_BUFFER := 10
const SHOW_LATE := 28
const SHOW_VERY_LATE := 240
## Seconds until a fight in a cup goes back to the bracket by itself.
const LAST_LOOK := 7.0
## Seconds between the last blow and the words that ask for a finisher. The rules
## take no buttons that early either.
const LAST_BLOW_SHOWN := 0.45
const MIDDLE := (Fighter.YARD + Fighter.BODY) / 2.0

var left: PetData
var right: PetData
## Tag team: the second pet of the left and of the right side.
var partners: Array[PetData] = []
var partner_looks: Array[Vector2i] = [Vector2i.ZERO, Vector2i.ZERO]
## Tag team: which pets the computer plays, and who plays each one. In the order
## left, right, left partner, right partner.
var computer_run: Array[bool] = []
var member_names: Array[String] = []
## A ComputerPlayer level, or -1 for two people.
var computer_level := -1.0
## Which tournament fight this is, starting at 1. 0 outside a tournament.
var ladder_fight := 0
var is_ladder_final := false
## Buttons and words for the end of the match. Set by whoever runs a tournament
## between friends.
var next_button := ""
## How many the two players online have won and lost against each other.
var standing := ""
var place := Location.YARD
## Beaten pets that come to look on, and other players' pets. The looks and
## the names are only there for some of them.
var watchers: Array[PetData] = []
var watcher_looks: Array[Vector2i] = []
var watcher_names: Array[String] = []
## Two people on this device, the left one first, or the two online. Only for
## `computer_level` -1 and with `lockstep`.
var players: Array[String] = [tr("Player 1"), tr("Player 2")]
var is_practice := false
## Only the first few lessons, for somebody new.
var is_first_time := false
## An online fight that belongs to a cup. There is no rematch.
var is_cup_fight := false
## Off for rematches: the pets have met.
var has_introductions := true
var music := ""
## Color and things to wear, for the left and the right pet. See Wardrobe.
var looks: Array[Vector2i] = [Vector2i.ZERO, Vector2i.ZERO]
## Each side's frames for the name and the life bar.
var frames: Array[Vector2i] = [Vector2i.ZERO, Vector2i.ZERO]
var twist := Twist.Kind.NONE
var rounds_to_win := Fight.ROUNDS_TO_WIN
## Share of the left pet's life bar that is left from the fight before.
var life_left := 1.0
## The words at the end of the match and at the start of it, instead of the
## usual ones.
var end_titles: Array[String] = []
## New things to wear, for the panel at the end.
var prizes: Array[String] = []
## What the next wins will bring, for the same panel.
var goal := ""
## Offers other pets at the end.
var can_change_pets := false
var opening := ""
## Shown small near the top, for as long as it isn't empty.
var note := "":
	set(value):
		note = value
		if _note:
			_note.text = note
## Both only for a fight with somebody on another device.
var link: OnlineLink
var lockstep: Lockstep
## A tag team fight that several people play online. It has begun already.
var tag_line: TagLine
var lockstep_seed := 0
## Only for a fight between others in the cup, which this player looks at.
var watched: ShowWatcher
## Only for a fight against the computer that others in the cup look at.
var sender: ShowSender
## The cup has gone on without the fight that is shown here.
var is_outdated := false

var fight: Fight

var _rigs: Array[PetRig] = []
## Tag team: the rigs of the partners on the bench.
var _spare_rigs: Array[PetRig] = []
## Everything added before this one is drawn behind the pets.
var _first_rig: PetRig
## Tag team: the pets the computer plays, and a computer for each side.
var _computer_pets: Array[Fighter] = []
## Everyone in a tag team fight, in the order of the seats.
var _seated: Array[Fighter] = []
var _tag_frame := 0
var _helpers: Array[ComputerPlayer] = []
var _toss_sprites := {}
var _trap_sprites := {}
## Places one frame ago. Drawing between the two keeps motion smooth on
## screens that refresh faster or slower than 60 times a second.
var _last_places: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _computer: ComputerPlayer
var _entrances: Array[Entrance] = []
var _threads: Array[Line2D] = []
var _crowd: Watchers
var _show: FinisherShow
var _practice: Practice
var _is_waiting := false
var _camera: Camera2D
var _effects: Effects
## The same, but behind the pets.
var _behind: Effects
var _emotes: Emotes
var _note: Label
var _sign: ConnectionSign
## Holds a TouchControls for each person on this device.
var _touches: Control
var _pause_button: Button
var _overlay: CanvasLayer
var _hud: Hud
var _banner: Label
var _panel: Control
## Which button does which finisher, while the rival is dizzy.
var _choice: Control
var _shake := 0.0
## Where the camera keeps the pets now, between the three heights above.
var _feet := 0.0
var _last_blow: LastBlow
## Pixels between pets that stand nose to nose.
var _elbows := 0.0
## How much of the fall is left for a partner that drops in, on each side.
var _drop_in: Array[float] = [0.0, 0.0]
## The hardest hit of the winner so far, for each side.
var _best_hits: Array[MoveData] = [null, null]
## The latest knockout: the move, and what the clock said.
var _knockout := []
## Up to 1 while a pet winds up for its Big Move, and which side that is.
var _big := 0.0
var _big_left := 0.0
var _big_side := 0
## White over the whole screen, for a Big Move that lands.
var _glare: ColorRect
var _backdrop: Sprite2D
var _title: BigTitle
## 0 before a finisher and 1 during one. See FINISHER_SIZE.
var _closeness := 0.0
## Counts down to the next flicker of each pet's element.
var _flicker := 0.0
## Seconds spent waiting for the other device.
var _stalled := 0.0
var _is_over := false
var _is_asking_rules := false
var _is_settled := false
var _is_hurrying := false
var _is_buffering := true
## The last round whose winner the server knows.
var _told_round := 0


func _ready() -> void:
	fight = Fight.new(left, right)
	fight.is_practice = is_practice
	fight.twist = twist
	fight.rounds_to_win = rounds_to_win
	if watched:
		fight.has_surprises = watched.show.get("yard") == true
	else:
		fight.has_surprises = link.surprises if link and lockstep else Sound.surprises and not is_practice
	if tag_line:
		fight.has_surprises = tag_line.go.yard
	fight.surprise_seed = lockstep_seed if lockstep or watched or sender or tag_line else randi() % 1000000
	var is_late := watched and watched.waiting() > SHOW_VERY_LATE
	if is_late:
		_skip_ahead()
	fight.happened.connect(_on_happened)
	fight.tosses_clashed.connect(_on_tosses_clashed)
	fight.toss_landed.connect(_on_toss_landed)
	fight.round_started.connect(_on_round_started)
	fight.round_ended.connect(_on_round_ended)
	fight.match_ended.connect(_on_match_ended)
	fight.dizzy.connect(_on_dizzy)
	fight.finisher_started.connect(_on_finisher_started)
	fight.surprise_started.connect(_on_surprise_started)
	fight.swapped.connect(_on_swapped)
	if partners:
		fight.add_partners(partners[0], partners[1])
		_seated = fight.pets + fight.bench
		for i in computer_run.size():
			if computer_run[i]:
				_computer_pets.append(_seated[i])
		for side in 2:
			# Online, every device has to come up with the same moves.
			var seed_value: int = tag_line.go.seed * 4 + side + 1 if tag_line else 0
			_helpers.append(ComputerPlayer.new(fight, side, computer_level if computer_level >= 0.0 else float(PetSelect.chosen_level), seed_value))
	if computer_level >= 0.0:
		_computer = ComputerPlayer.new(fight, 1, computer_level)

	_backdrop = Location.picture(place)
	add_child(_backdrop)
	if watchers:
		_crowd = Watchers.new()
		_crowd.pets = watchers
		_crowd.looks = watcher_looks
		_crowd.names = watcher_names
		_crowd.place = place
		add_child(_crowd)
	_camera = Camera2D.new()
	_camera.position = Vector2(640, GROUND - FEET)
	_camera.zoom = Vector2.ONE * NEAR_ZOOM
	_camera.limit_left = Style.YARD_LEFT
	_camera.limit_right = Style.YARD_RIGHT
	_camera.limit_top = Style.YARD_TOP
	_camera.limit_bottom = Style.YARD_BOTTOM
	add_child(_camera)
	_behind = Effects.new()
	add_child(_behind)
	_behind.z_index = 0
	for fighter in fight.pets:
		var rig: PetRig = fighter.pet.rig.instantiate()
		rig.scale = Vector2.ONE * PET_SIZE * Twist.pet_size(twist)
		add_child(rig)
		rig.head_size = Twist.head_size(twist)
		Wardrobe.dress(rig, fighter.pet.name, looks[_rigs.size()])
		rig.add_rim()
		_rigs.append(rig)
		_entrances.append(Entrance.new(fighter))
		var thread := Line2D.new()
		thread.default_color = Color(1, 1, 1, 0.85)
		thread.width = 4.0
		add_child(thread)
		_threads.append(thread)
	if left.name == right.name or Ladder.TWIN in [left.name, right.name]:
		_rigs[1].modulate = Color(0.78, 0.86, 1.0) # Tells twins apart.
	_first_rig = _rigs[0]
	for side in 2 if fight.is_tag() else 0:
		var pet := fight.bench[side].pet
		var rig: PetRig = pet.rig.instantiate()
		rig.scale = Vector2.ONE * PET_SIZE * Twist.pet_size(twist)
		add_child(rig)
		rig.head_size = Twist.head_size(twist)
		Wardrobe.dress(rig, pet.name, partner_looks[side])
		rig.add_rim()
		rig.visible = false
		_spare_rigs.append(rig)
	# Tells twins apart, here too.
	if fight.is_tag():
		var lefts := [left.name, partners[0].name]
		_rigs[1].modulate = Color(0.78, 0.86, 1.0) if right.name in lefts else Color.WHITE
		_spare_rigs[1].modulate = Color(0.78, 0.86, 1.0) if partners[1].name in lefts else Color.WHITE
	var yard := SurpriseView.new()
	yard.fight = fight
	yard.place = place
	for pet in [left, right]:
		if Location.home(pet) == place:
			yard.owner_pet = pet
	add_child(yard)
	_effects = Effects.new()
	add_child(_effects)

	_overlay = CanvasLayer.new()
	add_child(_overlay)
	_glare = ColorRect.new()
	_glare.color = Color(1, 1, 1, 0)
	_glare.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_glare.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_glare)
	var wipe := RoundWipe.new()
	wipe.fight = fight
	_overlay.add_child(wipe)
	_hud = Hud.new()
	_hud.fight = fight
	if tag_line:
		_hud.mine = _my_side()
	if lockstep:
		_hud.mine = lockstep.side
		_hud.players = players
		link.message_came.connect(func(message: PackedByteArray) -> void:
			lockstep.receive(message)
			_send_out())
		link.line_back.connect(func() -> void:
			lockstep.catch_up()
			_send_out())
		link.emote_came.connect(func(index: int) -> void:
			if Sound.emotes:
				_emotes.say(1 - lockstep.side, index))
		link.lost.connect(end_online)
		link.rematch_asked.connect(_on_rematch_asked)
	_hud.frames = frames
	_overlay.add_child(_hud)
	_touches = Control.new()
	_touches.set_anchors_preset(Control.PRESET_FULL_RECT)
	_touches.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_touches)
	for i in 0 if watched else 2 if _is_shared() else 1:
		var touch := TouchControls.new()
		touch.fighter = fight.pets[_side_of_touch(i)]
		touch.has_partner = fight.is_tag()
		if _is_shared():
			touch.half = i
			touch.player = players[i]
		_touches.add_child(touch)
	if _is_shared() or watched or member_names:
		_hud.players = players.duplicate()
	_banner = Style.label("", 96, Style.SUN, 26)
	_banner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_banner.offset_bottom = -200
	_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_banner)
	_add_pause_button()
	_note = Style.label(note, 24, Style.PAPER, 10)
	_note.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_note.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_note.offset_top = 172
	_overlay.add_child(_note)
	if lockstep:
		_emotes = Emotes.new()
		_emotes.chosen.connect(func(index: int) -> void:
			_emotes.say(lockstep.side, index)
			link.send_emote(index))
		_overlay.add_child(_emotes)
		_sign = ConnectionSign.new()
		_sign.link = link
		_sign.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		_sign.offset_left = -112
		_sign.offset_top = 116
		_overlay.add_child(_sign)
		if link.voice:
			var microphone := VoiceSign.new()
			microphone.voice = link.voice
			microphone.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
			microphone.position = Vector2(-196, 112)
			microphone.size = VoiceSign.SIZE
			microphone.turn_on_wanted.connect(_set_voice.bind(true))
			_overlay.add_child(microphone)
	if is_practice:
		_practice = Practice.new()
		_practice.is_first_time = is_first_time
		_practice.finished.connect(func() -> void:
			_is_over = true
			_practice.visible = false
			_show_panel("You're ready!", "My first fight", first_fight_wanted.emit, Style.label("There are more lessons and combos in Training.", 26))
			# Above the pets.
			_panel.offset_top = 60
			_panel.offset_bottom = 60 + _panel.get_child(0).get_combined_minimum_size().y - size_of_screen().y)
		_practice.fight = fight
		_practice.uses_touch = _uses_touch()
		_overlay.add_child(_practice)
		for way: int in [-1, 1]:
			var turn := Style.button("Back" if way < 0 else "Skip", Style.PAPER, 26)
			turn.focus_mode = Control.FOCUS_NONE
			turn.pressed.connect(_practice.turn_page.bind(way))
			turn.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
			turn.grow_horizontal = Control.GROW_DIRECTION_END if way > 0 else Control.GROW_DIRECTION_BEGIN
			turn.custom_minimum_size = Vector2(116, 60)
			turn.offset_left = 50.0 * way
			turn.offset_right = 50.0 * way
			turn.offset_top = 110
			_overlay.add_child(turn)
	Sound.play_music(music if music else Location.MUSIC[place])
	if is_late:
		_step_in()
	elif has_introductions and Sound.introductions and not is_practice:
		_introduce()
	else:
		fight.start_round()


## Two people, one device.
func _is_shared() -> bool:
	return computer_level < 0.0 and lockstep == null and watched == null and tag_line == null


## The side of the player on this device, or -1 for somebody who just looks on.
func _my_side() -> int:
	return -1 if watched else lockstep.side if lockstep else tag_line.seat % 2 if tag_line else 0


## The side that the buttons number `index` play.
func _side_of_touch(index: int) -> int:
	return _my_side() if lockstep or tag_line else index


func _touch(index: int) -> TouchControls:
	return _touches.get_child(index)


func _uses_touch() -> bool:
	return _touches.get_children().any(func(touch: TouchControls) -> bool: return touch.visible)


func _input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and not (lockstep or sender or watched) and not event.is_action("ui_cancel") \
			and (event is InputEventScreenTouch or event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
		fight.hurry()
	if event is InputEventScreenTouch and event.pressed:
		# Buttons only follow the first finger, and a player's thumb may be down.
		var at: Vector2 = _pause_button.get_global_transform_with_canvas().affine_inverse() * event.position
		if Rect2(Vector2.ZERO, _pause_button.size).has_point(at):
			pause()
	elif event is InputEventJoypadButton and _is_shared() and event.device < 2 and not _touch(event.device).is_off:
		# Whoever picks up a gamepad leaves the whole screen to the other one.
		_touch(event.device).is_off = true
		_touch(1 - event.device).half = TouchControls.WHOLE


func _introduce() -> void:
	_is_waiting = true
	_hud.visible = false
	_touches.modulate.a = 0.0
	if _emotes:
		_emotes.visible = false
	var talk := Introductions.new()
	if _sign:
		_sign.z_index = 1
	talk.pets = [left, right]
	if lockstep or watched:
		talk.players = players
	for i in 2:
		talk.calm.append(Wardrobe.picture(self, talk.pets[i], looks[i], _rigs[i].head_calm))
		talk.fierce.append(Wardrobe.picture(self, talk.pets[i], looks[i], _rigs[i].head_attack))
		_rigs[i].visible = false
	talk.finished.connect(func() -> void:
		_is_waiting = false
		_hud.visible = true
		_touches.modulate.a = 1.0
		if _emotes:
			_emotes.visible = true
		for rig in _rigs:
			rig.visible = true
		fight.start_round())
	_overlay.add_child(talk)


func _physics_process(delta: float) -> void:
	if _is_waiting and watched and watched.waiting() > SHOW_VERY_LATE / 2:
		_end_introductions() # The players didn't listen to all of it.
	if _is_waiting or _is_over:
		return
	if watched:
		_step_watched(delta)
		return
	if lockstep:
		_step_online(delta)
		return
	if tag_line:
		_step_tagged(delta)
		return
	var inputs: Array[FightInput] = [Controls.read(0), Controls.read(1)]
	for i in _touches.get_child_count():
		_touch(i).add_to(inputs[i])
	_remember_places()
	if fight.is_tag():
		for side in 2:
			inputs[side] = _input_for(side, inputs[side])
	elif _computer:
		inputs[1] = _computer.read()
	if _practice:
		inputs[1] = _practice.step(inputs[0], delta)
	if sender:
		if fight.phase == Fight.Phase.MATCH_OVER:
			return
		if _panel:
			inputs[0] = FightInput.new() # The fight goes on behind the pause menu.
		inputs = sender.add(inputs)
	fight.step(inputs[0], inputs[1])
	_announce()


## A tag team fight online: play the next frame once everybody is known.
func _step_tagged(delta: float) -> void:
	if fight.phase == Fight.Phase.MATCH_OVER:
		return
	var input := Controls.read(0)
	if _touches.get_child_count():
		_touch(0).add_to(input)
	if _panel:
		input = FightInput.new() # The fight goes on behind the pause menu.
	tag_line.hear(input)
	_remember_places()
	if not tag_line.is_ready(_tag_frame):
		_stalled += delta
		if tag_line.is_closed or _stalled > STALL_LIMIT:
			end_online("The connection was lost.")
		elif _stalled > STALL_NOTE:
			_banner.text = "Waiting for the other players..."
			_banner.add_theme_font_size_override("font_size", 48)
		return
	if _stalled > STALL_NOTE:
		_banner.text = ""
		_banner.add_theme_font_size_override("font_size", 96)
	_stalled = 0.0
	var seats := tag_line.take(_tag_frame)
	var inputs: Array[FightInput] = [_seat_input(0, seats), _seat_input(1, seats)]
	if sender:
		inputs = sender.add(inputs)
	fight.step(inputs[0], inputs[1])
	_tag_frame += 1
	tag_line.compare(_tag_frame, fight)
	if tag_line.is_broken:
		end_online("The two games got out of step, so nobody wins this one.")
		return
	_announce()


## What this side does: its player whose pet is in, or the computer. Somebody
## who waits beside a computer's pet can call themselves in.
func _seat_input(side: int, seats: Array) -> FightInput:
	var active := _seated.find(fight.pets[side])
	var pressed: FightInput = seats[active]
	if pressed == null:
		pressed = _helpers[side].read()
		var waiting: FightInput = seats[(active + 2) % 4]
		if waiting:
			pressed.swap = pressed.swap or waiting.swap
	# Exactly what the sidelines get to see.
	return FightInput.unpack(pressed.pack())


## Tag team: a computer's pet is played by the computer. A person who is waiting
## on that side can still call themselves in.
func _input_for(side: int, pressed: FightInput) -> FightInput:
	if fight.pets[side] not in _computer_pets:
		return pressed
	var result := _helpers[side].read()
	if fight.bench[side] not in _computer_pets:
		result.swap = result.swap or pressed.swap
	return result


## Plays the next frame as soon as both players' buttons for it are known.
func _step_online(delta: float) -> void:
	if fight.phase == Fight.Phase.MATCH_OVER:
		return
	var input := Controls.read(0)
	_touch(0).add_to(input)
	if _panel:
		input = FightInput.new() # The fight goes on behind the pause menu.
	lockstep.hear(input)
	_remember_places()
	if not lockstep.is_ready():
		_stalled += delta
		if _stalled > STALL_LIMIT:
			end_online("The other player doesn't answer.")
		elif _stalled > STALL_NOTE:
			link.check_line()
			_banner.text = link.trouble if link.trouble else "Waiting for the other player..."
			_banner.add_theme_font_size_override("font_size", 48)
		return
	if _stalled > STALL_NOTE:
		_banner.text = ""
		_banner.add_theme_font_size_override("font_size", 96)
	_stalled = 0.0
	var inputs := lockstep.take()
	fight.step(inputs[0], inputs[1])
	lockstep.compare(fight)
	_send_out()
	if lockstep.is_broken:
		end_online("The two games got out of step, so nobody wins this one.")
		return
	_announce()


## Plays what the two players have done, a moment behind them.
func _step_watched(delta: float) -> void:
	if fight.phase == Fight.Phase.MATCH_OVER:
		return
	_remember_places()
	var waiting := watched.waiting()
	if waiting == 0 or _is_buffering and waiting < SHOW_BUFFER and not watched.is_closed:
		_is_buffering = true
		_stalled += delta
		if waiting == 0 and (watched.is_closed or is_outdated) and _stalled > STALL_NOTE or _stalled > STALL_LIMIT * 2.0:
			end_online("This fight ended early.")
		elif _stalled > STALL_NOTE * 2.0:
			_banner.text = "The fight is about to begin" if watched.frame == 0 else "Waiting for the players..."
			_banner.add_theme_font_size_override("font_size", 48)
		return
	if _stalled > 0.0:
		_banner.text = "" if _stalled > STALL_NOTE * 2.0 else _banner.text
		_banner.add_theme_font_size_override("font_size", 96)
	_stalled = 0.0
	_is_buffering = false
	_is_hurrying = waiting > (SHOW_BUFFER if _is_hurrying else SHOW_LATE)
	for i in 1 if not _is_hurrying else 2 if waiting < SHOW_VERY_LATE else 8:
		if watched.waiting() > 0 and fight.phase != Fight.Phase.MATCH_OVER:
			_remember_places()
			var inputs := watched.take()
			fight.step(inputs[0], inputs[1])
			_announce()


## Somebody who comes late doesn't have to see all of it.
func _skip_ahead() -> void:
	fight.start_round()
	while watched.waiting() > SHOW_BUFFER and fight.phase != Fight.Phase.MATCH_OVER:
		var inputs := watched.take()
		fight.step(inputs[0], inputs[1])


func _step_in() -> void:
	_remember_places()
	match fight.phase:
		Fight.Phase.DIZZY:
			_on_dizzy(1 - fight.last_winner)
		Fight.Phase.FINISHER:
			_on_finisher_started(fight.last_winner)
		Fight.Phase.MATCH_OVER:
			_on_match_ended(fight.last_winner)


func _end_introductions() -> void:
	for child in _overlay.get_children():
		if child is Introductions and not child.is_queued_for_deletion():
			(child as Introductions).finished.emit()
			child.queue_free()


func _send_out() -> void:
	for message in lockstep.outbox:
		link.send(message)
	lockstep.outbox.clear()


## Something went wrong with the other device, or its player left.
func end_online(reason: String) -> void:
	if _is_over:
		return
	_is_over = true
	_is_waiting = false
	if watched:
		watched.set_meta("skipped", true)
	if reason == OnlineLink.REASONS.left or reason == OnlineLink.REASONS.away:
		_settle(reason == OnlineLink.REASONS.left)
	for child in _overlay.get_children():
		if child is Introductions:
			child.queue_free()
	_hud.visible = true
	for rig in _rigs:
		rig.visible = true
	_banner.text = ""
	if _panel:
		_panel.queue_free()
	if is_cup_fight:
		_show_panel("Fight over", "Back to the cup", climb_wanted.emit, Style.label(reason, 26), false)
		_go_back_soon()
	else:
		_show_panel("Fight over", "Menu", menu_wanted.emit, Style.label(reason, 26), false)


func _settle(has_won: bool) -> void:
	if not _is_settled:
		_is_settled = true
		settled.emit(has_won)


func _on_rematch_asked() -> void:
	if fight.phase == Fight.Phase.MATCH_OVER and _panel:
		(_panel.find_child("Note", true, false) as Label).text = tr("%s wants a rematch!") % link.their_name


## Leaves the screen to whatever is shown on top of the fight.
func show_result(shown: bool) -> void:
	if _panel:
		_panel.visible = shown
		if shown:
			(_panel.find_child("Go", true, false) as Button).grab_focus()


func ask_for_rematch() -> void:
	var note := _panel.find_child("Note", true, false) as Label
	if not link.is_rival_ready():
		note.text = tr("Waiting for %s to say yes...") % link.their_name
	for which: String in ["Go", "Other"]:
		(_panel.find_child(which, true, false) as Button).visible = false
	rematch_wanted.emit()


func _announce() -> void:
	if fight.phase == Fight.Phase.FIGHTING and fight.frames_left > fight.round_frames() - 45:
		_banner.text = "" if is_practice else "Rumble!"
	elif fight.phase == Fight.Phase.FIGHTING:
		_banner.text = ""


func _process(delta: float) -> void:
	if _is_waiting:
		_follow(delta)
		return
	var blend := Engine.get_physics_interpolation_fraction()
	for i in 2:
		var fighter := fight.pets[i]
		var at := _last_places[i].lerp(Vector2(fighter.x, fighter.y), blend)
		if _show:
			fighter = _show.stand_in(_rigs[i])
		elif fight.round_number == 1 and fight.phase == Fight.Phase.INTRO and not is_practice:
			fighter = _enter(i)
			at += _entrances[i].offset
		_rigs[i].dances = fight.pets[i].state == Fighter.State.WON
		_rigs[i].tumble = 0.0
		if _last_blow and fight.phase >= Fight.Phase.ROUND_OVER:
			if i != fight.last_winner:
				at += _last_blow.offset()
				at.x = clampf(at.x, Fighter.BODY / 2.0, Fighter.YARD + Fighter.BODY / 2.0)
				_rigs[i].tumble = _last_blow.turn()
			else:
				at.x += _last_blow.step_back()
				if _last_blow.is_striking():
					fighter = _last_blow.striker
		if _drop_in[i] > 0.0:
			_drop_in[i] = maxf(0.0, _drop_in[i] - delta * 4.5)
			at.y += 20.0 * _drop_in[i] * _drop_in[i]
			if _drop_in[i] <= 0.0:
				_rigs[i].bounce(2.6)
		_rigs[i].position = to_screen(at.x, at.y) + Vector2(_elbow_room(i, delta) + _reach_in(i), 0)
		# Whoever is landing a blow is drawn in front, so their face is seen.
		if _reach_in(i) != 0.0 and _rigs[i].get_index() < _rigs[1 - i].get_index():
			move_child(_rigs[i], _rigs[1 - i].get_index())
		if fight.freeze > 0 and fighter.state == Fighter.State.STUNNED:
			_rigs[i].position.x += randf_range(-5.0, 5.0)
		# Hold the pose while a hit freezes the action. After the round, that
		# number stays where it was.
		var is_held := fight.freeze > 0 and fight.phase == Fight.Phase.FIGHTING
		_rigs[i].show_fighter(fighter, at.x, at.y, delta * (0.2 if is_held else 1.0) * (_last_blow.pace() if _last_blow else 1.0))
	if _last_blow and fight.phase == Fight.Phase.ROUND_OVER:
		var was_flying := not _last_blow.has_landed()
		_last_blow.pass_time(delta)
		if was_flying and _last_blow.has_landed():
			_land_the_loser()
	if _show:
		_closeness = move_toward(_closeness, 1.0, delta * 3.0)
		_rigs[fight.last_winner].scale = Vector2(signf(_rigs[fight.last_winner].scale.x), 1.0) * lerpf(PET_SIZE, FINISHER_SIZE, smoothstep(0.0, 1.0, _closeness)) * Twist.pet_size(twist)
		_show.play(fight.finisher_share() if fight.phase == Fight.Phase.FINISHER else 1.0, delta)
		_clear_the_stage(delta)
	_show_big_move(delta)
	_show_tosses(delta, blend)
	_show_traps()
	_show_elements(delta)
	_follow(delta)
	_fade_buttons()
	_shake = maxf(0.0, _shake - delta * 60.0)
	var shaken := _shake if Sound.shake else 0.0
	_camera.offset = Vector2(randf_range(-shaken, shaken), randf_range(-shaken, shaken))


## A finisher needs neither life bars nor buttons.
func _clear_the_stage(delta: float) -> void:
	var left := move_toward(_hud.modulate.a, 0.0, delta * 5.0)
	_hud.modulate.a = left
	_pause_button.modulate.a = left
	_note.modulate.a = left
	if _panel == null:
		_touches.modulate.a = minf(_touches.modulate.a, left)


## The yard goes dark and the camera comes closer, until the Big Move has landed.
func _show_big_move(delta: float) -> void:
	_big_left = maxf(0.0, _big_left - delta)
	_big = move_toward(_big, 1.0 if _big_left > 0.0 else 0.0, delta * (9.0 if _big_left > 0.0 else 6.0))
	if _big_left > 0.0 and _big_left < 0.12:
		_leave_title() # Gone when the blow lands.
	_backdrop.modulate = Color.WHITE.lerp(BIG_DARK, _big)
	if _crowd:
		_crowd.modulate = _backdrop.modulate
	_glare.color.a = move_toward(_glare.color.a, 0.0, delta * 1.6)


func _announce_big_move(who: Fighter, move: MoveData) -> void:
	_big_side = fight.pets.find(who)
	_big_left = move.windup / 60.0
	_leave_title()
	var title := BigTitle.new()
	_title = title
	title.title = tr("%s!") % tr(move.title)
	title.color = Effects.color_of(who.pet.element).darkened(0.12)
	title.way = who.facing
	_overlay.add_child(title)
	_overlay.move_child(title, _hud.get_index())
	Sound.duck(0.7)
	_play("whoosh.wav", 0.55, -3.0)


func _leave_title() -> void:
	if is_instance_valid(_title):
		_title.leave()


func _land_the_loser() -> void:
	var at := _rigs[1 - fight.last_winner].position
	_effects.add("dust", at, Color("f0d9a0"), 1.7, 0.5)
	_shake = maxf(_shake, 12.0)
	_play("thump.wav", 0.75, -2.0)


## The stand-in for a pet on its way into the yard.
func _enter(index: int) -> Fighter:
	var entrance := _entrances[index]
	entrance.play(fight.intro_share())
	var feet := to_screen(fight.pets[index].x, entrance.offset.y)
	_threads[index].points = PackedVector2Array([feet - Vector2(0, 150 * GROWN), Vector2(feet.x, -400)]) if entrance.hangs() else PackedVector2Array()
	return entrance.actor


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and fight.phase != Fight.Phase.MATCH_OVER and not _is_waiting:
		pause()


func _remember_places() -> void:
	for i in 2:
		_last_places[i] = Vector2(fight.pets[i].x, fight.pets[i].y)


## Tells the buttons where the pets are, so that none of them hides one.
func _fade_buttons() -> void:
	if _show:
		return
	var places: Array[Rect2] = []
	for rig in _rigs:
		var tall := 270.0 * absf(rig.scale.y)
		places.append(get_canvas_transform() * Rect2(rig.position - Vector2(tall * 0.3, tall), Vector2(tall * 0.6, tall)))
	var is_covering := places.any(func(pet: Rect2) -> bool: return pet.intersects(_pause_button.get_global_rect()))
	_pause_button.modulate.a = move_toward(_pause_button.modulate.a, 0.35 if is_covering else 1.0, 0.1)
	if not _uses_touch():
		return
	# The pets stand higher here, so the words have to as well.
	_banner.offset_bottom = -404 if _choice else -340
	for touch: TouchControls in _touches.get_children():
		touch.pets_at = places


## The camera follows the pets across the yard and keeps both in view.
func _follow(delta: float) -> void:
	var middle := (_rigs[0].position.x + _rigs[1].position.x) / 2.0
	var apart := absf(_rigs[0].position.x - _rigs[1].position.x)
	if _show:
		# Whoever gets thrown far away doesn't take the camera along.
		middle = _show.middle()
		apart = 340.0
	var zoom := clampf(get_viewport_rect().size.x / (apart + 900.0), FAR_ZOOM, NEAR_ZOOM)
	var rest := FEET_AT_END if fight.phase == Fight.Phase.MATCH_OVER else FEET_WITH_BUTTONS if _uses_touch() and not _show else FEET
	_feet = lerpf(_feet, rest, 1.0 - exp(-5.0 * delta)) if _feet > 0.0 else rest
	var feet := _feet
	if _big > 0.0:
		zoom *= lerpf(1.0, BIG_ZOOM, _big)
		middle = lerpf(middle, _rigs[_big_side].position.x, 0.25 * _big)
	var goal := Vector2(middle, GROUND - feet / zoom)
	var share := 1.0 - exp(-(9.0 if _big > 0.0 else 4.0) * delta)
	_camera.position = _camera.position.lerp(goal, share)
	_camera.zoom = _camera.zoom.lerp(Vector2.ONE * zoom, share)
	if _show:
		# Exactly as much closer as the pets get smaller.
		var near := PET_SIZE / lerpf(PET_SIZE, FINISHER_SIZE, smoothstep(0.0, 1.0, _closeness))
		_camera.zoom = Vector2.ONE * zoom * near
		_camera.position.y = GROUND - feet / _camera.zoom.y


## How far to draw an attacker towards its rival as a blow lands, so that the
## blow is seen to reach. Only the drawing moves.
func _reach_in(index: int) -> float:
	var me := fight.pets[index]
	if me.state != Fighter.State.RECOVER or me.move == null or me.move.damage <= 0.0:
		return 0.0
	if me.move.kind not in [MoveData.Kind.STRIKE, MoveData.Kind.LUNGE] or me.move.motion == MoveData.Motion.ROAR:
		return 0.0
	var foe := fight.pets[1 - index]
	var gap := me.gap_to(foe)
	if gap > me.move.reach + 2.0 or foe.state not in [Fighter.State.STUNNED, Fighter.State.GUARD,
			Fighter.State.DIZZY, Fighter.State.KNOCKED_OUT]:
		return 0.0 # A miss stays where it is.
	var left := float(me.frames) / maxf(1.0, me.move.recovery)
	return clampf(gap * PetRig.STEP * 0.6, 0.1, 45.0) * smoothstep(0.6, 0.85, left) * me.facing


static func to_screen(x: float, y: float) -> Vector2:
	return Vector2(640.0 + (x - MIDDLE) * PetRig.STEP, GROUND - y * PetRig.STEP)


## Each pet's element plays over it during its stronger attacks. Pets that are
## slowed, poisoned, healing or tucked in show that too.
func _show_elements(delta: float) -> void:
	_flicker -= delta
	if _flicker > 0.0 or fight.freeze > 0:
		return
	_flicker = 0.045
	for i in 2:
		var fighter := fight.pets[i]
		var pet := fighter.pet
		var spot := _rigs[i].spot_around_body()
		if fighter.poison_frames > 0 and randf() < 0.4:
			_effects.add_element(PetData.Element.POISON, spot, 0.6)
		if fighter.slow_frames > 0 and randf() < 0.3:
			_effects.add("puff", _rigs[i].position + Vector2(randf_range(-40, 40), -6), Color("cfc8e4"), 0.7, 0.4)
		if (fighter.is_regrowing() or fighter.tucked_frames > 0) and randf() < 0.25:
			_effects.add("words", spot, Color("8ee06a"), 1.0, 0.5, "+")
		if pet.element == PetData.Element.GOLD and fighter.state != Fighter.State.KNOCKED_OUT and randf() < 0.5:
			# Midas never quite stops burning.
			_effects.add_element(pet.element, spot, 0.9 if fighter.safe_frames else 0.45)
		if fighter.is_fuming() and randf() < 0.35:
			_effects.add_element(pet.element, _rigs[i].position + Vector2(randf_range(-45, 45), -150), 0.5)
		if fighter.state not in [Fighter.State.WINDUP, Fighter.State.LUNGE]:
			continue
		if fighter.move in [pet.quick, pet.toss]:
			continue
		var big := fighter.move == pet.big_move
		_effects.add_element(pet.element, spot, 1.3 if big else 0.85, 2 if big else 1)
	for toss in fight.tosses:
		var at := to_screen(toss.x, toss.y)
		if toss.owner.pet.element == PetData.Element.RAINBOW:
			_effects.add_rainbow(at, toss.direction * toss.move.flight_speed * PetRig.STEP * 60.0)
		_effects.add_element(toss.owner.pet.element, at, 0.5)
	for trap in fight.traps:
		if trap.move.is_cloud:
			for i in 3:
				_effects.add("puff", to_screen(trap.x + randf_range(-14, 14), randf_range(0, 9)), Color("a8dc4a"), 1.5, 0.5)


func _show_tosses(delta: float, blend: float) -> void:
	for toss in fight.tosses:
		if toss not in _toss_sprites:
			var sprite := Sprite2D.new()
			sprite.texture = toss.move.picture(toss.number)
			sprite.scale = Vector2.ONE * 0.34 * toss.move.size
			sprite.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			sprite.hframes = 2 if toss.move.has_wings else 1
			add_child(sprite)
			_toss_sprites[toss] = sprite
		var behind := toss.direction * toss.move.flight_speed * (1.0 - blend)
		_toss_sprites[toss].position = to_screen(toss.x - behind, toss.y)
		if toss.move.has_wings:
			_toss_sprites[toss].frame = (toss.age / 6 + toss.number) % 2
			_toss_sprites[toss].flip_h = toss.direction < 0
		elif toss.move.floats:
			_toss_sprites[toss].flip_h = toss.direction < 0
			_toss_sprites[toss].rotation = 0.16 * sin((toss.age + blend) * 0.3)
			_toss_sprites[toss].modulate.a = 0.88
		else:
			_toss_sprites[toss].rotation += delta * TAU * toss.move.spin * toss.direction
	for toss in _toss_sprites.keys():
		if toss not in fight.tosses:
			_toss_sprites[toss].queue_free()
			_toss_sprites.erase(toss)


## Bananas and webs lying in wait. They blink before they disappear.
func _show_traps() -> void:
	for trap in fight.traps:
		if trap.move.is_cloud:
			continue
		if trap not in _trap_sprites:
			var sprite := Sprite2D.new()
			sprite.texture = trap.move.texture
			sprite.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			sprite.scale = Vector2.ONE * (0.34 if trap.move.kind == MoveData.Kind.TOSS else 0.6)
			sprite.position = to_screen(trap.x, 0.0) + Vector2(0, -6)
			add_child(sprite)
			move_child(sprite, _first_rig.get_index())
			_trap_sprites[trap] = sprite
		var left_over: float = trap.move.lingers * 60.0 - trap.age
		_trap_sprites[trap].visible = left_over > 60.0 or int(left_over / 6.0) % 2 == 0
	for trap in _trap_sprites.keys():
		if trap not in fight.traps:
			_trap_sprites[trap].queue_free()
			_trap_sprites.erase(trap)


func _on_toss_landed(toss: Fight.Toss) -> void:
	var at := to_screen(toss.x, maxf(0.0, toss.y))
	_effects.add_element(toss.owner.pet.element, at, 0.7, 4)
	_play("thump.wav", 1.5, -14.0)


func _on_surprise_started(surprise: Surprise) -> void:
	if surprise.kind == Surprise.Kind.GUST:
		_effects.add("words", _camera.position - Vector2(0, 150), Color.WHITE, 1.2, 1.1, "Hold on tight!")
	_play("whoosh.wav", 0.6 if surprise.kind == Surprise.Kind.GUST else 0.85, -6.0)


## Pets that stand nose to nose are drawn a little further apart, or one head
## would hide the other. Returns the pixels for one of them.
func _elbow_room(side: int, delta: float) -> float:
	if side == 0:
		var calm := [Fighter.State.READY, Fighter.State.GUARD, Fighter.State.DASH]
		var is_calm := fight.phase == Fight.Phase.FIGHTING and fight.pets.all(func(pet: Fighter) -> bool: return pet.state in calm)
		var close := 1.0 - clampf(fight.pets[0].gap_to(fight.pets[1]) / 5.0, 0.0, 1.0)
		_elbows = move_toward(_elbows, 15.0 * close if is_calm else 0.0, delta * 110.0)
	return _elbows * signf(fight.pets[side].x - fight.pets[1 - side].x)


## The partner's picture takes the other one's place.
func _on_swapped(side: int) -> void:
	var leaving := _rigs[side]
	var coming := _spare_rigs[side]
	_rigs[side] = coming
	_spare_rigs[side] = leaving
	coming.position = leaving.position
	_drop_in[side] = 1.0
	coming.visible = true
	leaving.visible = false
	for i in _touches.get_child_count():
		_touch(i).fighter = fight.pets[_side_of_touch(i)]
	var fighter := fight.pets[side]
	if member_names:
		var now := member_names[_seated.find(fighter)]
		if _hud.players:
			_hud.players[side] = now
		for i in _touches.get_child_count():
			if _touch(i).half == side:
				_touch(i).player = now
	var feet := to_screen(fighter.x, 0.0)
	_last_places[side] = Vector2(fighter.x, fighter.y)
	_effects.add("puff", feet + Vector2(0, -60), Color.WHITE, 1.6, 0.35)
	_effects.add("ring", feet, Style.SUN, 0.5, 0.25)
	_play("whoosh.wav", 0.8, -8.0)
	Sound.cry(fighter.pet, false, 0.5)


## Lets the people on this device feel a hit, their own pets' most of all.
func _rumble(who: Fighter, strength: float) -> void:
	var is_mine := _is_shared() or _my_side() == fight.pets.find(who)
	Sound.rumble(strength if is_mine else strength * 0.45)


## Shows both pets in the middle of the blow, while the game stands still.
func _strike(who: Fighter, move: MoveData) -> void:
	var side := fight.pets.find(who)
	_rigs[side].snap()
	var foe := fight.pets[1 - side]
	var is_hard := move in [foe.heavy, foe.pet.big_move]
	_rigs[side].hurt = 1.0 if is_hard else clampf(remap(move.damage, 5.0, 19.0, 0.0, 1.0), 0.0, 1.0)
	if move.kind not in [MoveData.Kind.TOSS, MoveData.Kind.TRAP]:
		_rigs[1 - side].snap()


func _on_happened(what: String, who: Fighter, move: MoveData) -> void:
	var rig := _rigs[fight.pets.find(who)]
	var feet := to_screen(who.x, who.y)
	var chest := feet + Vector2(who.facing * 30.0, -95.0) * GROWN
	var sand := Color("f0d9a0")
	match what:
		"hop":
			_effects.add("dust", feet, sand, 0.8, 0.35)
			_play("whoosh.wav", 1.4, -16.0)
		"swing":
			_effects.add("ring", feet, Color.WHITE, 0.3, 0.2)
			_effects.add_element(who.pet.element, feet, 0.9, 4)
			_play("whoosh.wav", 1.6, -12.0)
		"land":
			# Heavy pets come down like it.
			var bulk := Manner.bulk(rig.manner)
			_effects.add("dust", feet, sand, lerpf(0.8, 1.6, bulk), lerpf(0.32, 0.45, bulk))
			rig.land()
			if bulk > 0.6:
				_play("thump.wav", 1.1, -14.0)
				_shake = maxf(_shake, 6.0)
		"dash":
			_effects.add("dust", feet, sand, 1.2, 0.4)
			_play("whoosh.wav", 1.25, -12.0)
		"air_attack":
			_play("whoosh.wav", 1.2, -9.0)
		"windup":
			if move == who.pet.big_move:
				_announce_big_move(who, move)
		"attack":
			_play("whoosh.wav", randf_range(0.9, 1.15), -8.0)
			if move not in [who.pet.quick, who.pet.heavy, who.pet.toss, who.pet.big_move]:
				_effects.add("words", feet + Vector2(0, -215) * GROWN, Color.WHITE, 1.0, 0.7, move.title)
			if move != who.pet.quick:
				Sound.cry(who.pet, false, _strength_of(who.pet, move))
			if move.motion in [MoveData.Motion.SWIPE, MoveData.Motion.SWAT]:
				_effects.add("slash", feet + Vector2(who.facing * 118.0, -84.0) * GROWN, Color("ffd9a0"),
					(1.25 if move.motion == MoveData.Motion.SWIPE else 0.8) * who.facing, 0.18)
			elif move.motion in [MoveData.Motion.HORN, MoveData.Motion.SHELL, MoveData.Motion.BELLY, MoveData.Motion.ROLL]:
				_effects.add("ring", feet + Vector2(who.facing * 100.0, -90.0) * GROWN, Color("ffd9a0"), 0.45, 0.22)
			elif move.motion == MoveData.Motion.POUNCE:
				_effects.add("slash", feet + Vector2(who.facing * 118.0, -96.0) * GROWN, Color("ffd9a0"), 1.2 * who.facing, 0.2)
			elif move.motion in [MoveData.Motion.WING, MoveData.Motion.WHIRL]:
				_effects.add("slash", feet + Vector2(who.facing * 118.0, -84.0) * GROWN, Color("ffd9a0"), 1.5 * who.facing, 0.2)
			if move.kind == MoveData.Kind.LUNGE:
				_effects.add("dust", feet, sand, 1.3, 0.45)
			elif move.motion == MoveData.Motion.ROAR:
				_effects.add("ring", feet + Vector2(who.facing * 70.0, -120.0) * GROWN, Color("ffb13c"), 1.0, 0.4)
				for i in ceili(move.reach / 7.0):
					_effects.add_element(who.pet.element, feet + Vector2(who.facing * (95.0 + i * 42.0), -105.0 * GROWN), 1.0 + i * 0.2, 4)
			elif move.motion in [MoveData.Motion.TAIL, MoveData.Motion.KICK, MoveData.Motion.POUNCE]:
				for i in ceili(move.reach / 7.0):
					_effects.add_element(who.pet.element, feet + Vector2(who.facing * (80.0 + i * 42.0), -70.0 * GROWN), 1.0, 3)
			elif move.kind == MoveData.Kind.TUCK:
				_effects.add("ring", feet + Vector2(0, -60) * GROWN, Color("8ee06a"), 0.6, 0.35)
		"bumped":
			_effects.add("star", feet + Vector2(0, -120) * GROWN, Style.SUN, 1.2, 0.28)
			_effects.add("dust", feet, sand, 1.3, 0.45)
			_play("smack.wav", 0.85, -2.0)
			_shake = maxf(_shake, 10.0)
			rig.flash()
			rig.snap()
			rig.hurt = 0.8
			Sound.cry(who.pet, true, 0.4)
			_rumble(who, 0.6)
			if _crowd:
				_crowd.cheer(0.5)
		"treat":
			_effects.add("words", feet + Vector2(0, -210) * GROWN, Color("8ee06a"), 1.0, 0.9, "Yum!")
			_effects.add("ring", chest, Color("8ee06a"), 0.6, 0.35)
			_play("bell.wav", 1.5, -10.0)
		"hit", "guard_broken", "tail_dropped", "knockout":
			_strike(who, move)
			if what == "knockout":
				_knockout = [move, fight.frames_left]
			var hitter := 1 - fight.pets.find(who)
			if _best_hits[hitter] == null or move.damage > _best_hits[hitter].damage:
				_best_hits[hitter] = move
			_rumble(who, 1.0 if what == "knockout" else clampf(move.damage / 18.0, 0.25, 0.9))
			var weight := clampf(move.damage / 12.0, 0.6, 1.8)
			var is_big := move == fight.pets[hitter].pet.big_move
			var spot := chest + Vector2(who.facing * 8.0, 35) * GROWN if move.motion == MoveData.Motion.BELLY else chest
			# A Big Move goes off behind the pets, so that the blow can be seen.
			(_behind if is_big else _effects).add("star", spot, Style.SUN if weight < 1.2 or is_big else Color("ff7a3c"), 2.4 if is_big else weight, 0.28)
			if move.damage >= 9.0:
				var rival := fight.pets[1 - fight.pets.find(who)]
				_effects.add_element(rival.pet.element, chest, weight, 7)
			HitSounds.play(move, what == "knockout")
			_shake = maxf(_shake, 9.0 * weight)
			if is_big:
				_big_left = minf(_big_left, 0.12)
				_glare.color.a = 0.16
				_shake = maxf(_shake, 30.0)
				_effects.add("ring", chest, Color.WHITE, 1.3, 0.35)
				_effects.add("ring", chest, Style.SUN, 2.3, 0.6)
				_effects.add("dust", feet, sand, 2.2, 0.6)
			if _crowd and move.damage >= 9.0:
				_crowd.cheer(weight * 0.6)
			rig.flash()
			# Small hits only get a yelp now and then.
			if what == "knockout":
				Sound.cry(who.pet, true, 1.0)
			elif move.damage >= 9.0 or randf() < 0.5:
				Sound.cry(who.pet, true, clampf((move.damage - 2.0) / 22.0, 0.0, 0.88))
			if move.lock > 0.0:
				_effects.add("words", feet + Vector2(0, -210) * GROWN, Color.WHITE, 1.0, 0.8, "Specials locked!")
			if what == "tail_dropped":
				_effects.add("words", feet + Vector2(0, -210) * GROWN, Color.WHITE, 1.0, 0.8, "Dropped the tail!")
			if what == "guard_broken":
				_effects.add("words", feet + Vector2(0, -210) * GROWN, Color.WHITE, 1.0, 0.8, "Guard broken!")
		"scattered":
			_strike(who, move)
			_effects.add_element(who.pet.element, chest, 1.6, 18)
			_effects.add("star", chest, Color.WHITE, 1.4, 0.3)
			_effects.add("words", feet + Vector2(0, -210) * GROWN, Color.WHITE, 1.0, 0.8, "Fell apart!")
			_shake = maxf(_shake, 12.0)
			_play("smack.wav", 1.3)
			Sound.cry(who.pet, true, 0.8)
			_rumble(who, 0.7)
		"undead":
			_strike(who, move)
			_effects.add("ring", chest, Color("a9d86a"), 1.8, 0.6)
			_effects.add_element(who.pet.element, chest, 1.8, 20)
			_effects.add("words", feet + Vector2(0, -230) * GROWN, Color("c8f08a"), 1.0, 1.2, "Already dead!")
			_shake = 18.0
			rig.flash()
			_play("smack.wav", 0.7)
			_play_stream(who.pet.attack_sound, 0.8)
			if _crowd:
				_crowd.cheer(0.8)
		"gave_out":
			_effects.add("star", chest, Color("a9d86a"), 1.2, 0.3)
			_effects.add("words", feet + Vector2(0, -210) * GROWN, Color.WHITE, 1.0, 1.0, "Oh. Right.")
			_play("thump.wav", 0.8)
			Sound.cry(who.pet, true, 1.0)
		"reborn":
			_effects.add("ring", chest, Color("ffd84a"), 2.2, 0.7)
			_effects.add("ring", chest, Color.WHITE, 1.3, 0.45)
			_effects.add("star", chest, Color("ffb02e"), 2.6, 0.45)
			_effects.add_element(who.pet.element, chest, 2.0, 26)
			_effects.add("words", feet + Vector2(0, -230) * GROWN, Style.SUN, 1.0, 1.4, "Reborn!")
			_shake = 24.0
			rig.flash()
			_play("smack.wav", 0.6)
			_play_stream(who.pet.attack_sound, 0.8)
			Sound.duck(1.4)
			if _crowd:
				_crowd.cheer(1.0)
		"boom":
			_effects.add("ring", chest, Color("ffd84a"), 1.6, 0.5)
			_effects.add("star", chest, Color("ff8ad0"), 2.2, 0.4)
			_effects.add_element(PetData.Element.SPARKS, chest, 1.8, 20)
			_effects.add("words", feet + Vector2(0, -230) * GROWN, Style.SUN, 1.0, 1.0, "BOOM!")
			_shake = 18.0
			_play("smack.wav", 0.65)
		"breathless":
			_effects.add("words", feet + Vector2(0, -210) * GROWN, Color.WHITE, 1.0, 0.8, "Phew!")
			_effects.add("puff", feet + Vector2(who.facing * 60.0, -100.0) * GROWN, Color.WHITE, 0.9, 0.5)
		"mirrored":
			_effects.add("ring", chest, Color.WHITE, 0.5, 0.25)
			_effects.add_element(who.pet.element, chest, 0.8, 5)
			_play("block.wav", 1.5, -2.0)
			_effects.add("words", feet + Vector2(0, -210) * GROWN, Color.WHITE, 1.0, 0.7, "Return to sender!")
		"blocked":
			_strike(who, move)
			_effects.add("ring", chest, Color.WHITE, 0.35, 0.2)
			_play("block.wav", randf_range(0.95, 1.1), -4.0)
			_rumble(who, 0.12)


## How loud a pet gets over its own attack, from 0 to 1.
func _strength_of(pet: PetData, move: MoveData) -> float:
	match move:
		pet.toss:
			return 0.1
		pet.heavy:
			return 0.45
		pet.big_move:
			return 1.0
	return 0.7


func _on_tosses_clashed(x: float, y: float) -> void:
	_effects.add("star", to_screen(x, y), Color.WHITE, 0.6, 0.22)
	_play("block.wav", 1.2, -4.0)


func _play(file: String, pitch: float, volume := 0.0) -> void:
	_play_stream(load("res://sounds/" + file), pitch, volume)


func _play_stream(stream: AudioStream, pitch: float, volume := 0.0) -> void:
	Sound.play(stream, pitch, volume)


## "Finish it!" The loser sways, with stars round its head.
func _on_dizzy(loser: int) -> void:
	_tell_round(1 - loser)
	_leave_title()
	_dizzy_stars(loser)
	# The blow that decided it all comes first.
	await get_tree().create_timer(LAST_BLOW_SHOWN, false).timeout
	if not is_inside_tree() or fight.phase != Fight.Phase.DIZZY:
		return
	_banner.text = "Finish the fight!"
	_banner.add_theme_font_size_override("font_size", 58)
	_banner.offset_bottom = -404
	_pause_button.visible = false
	_play("bell.wav", 0.7, -8.0)
	_show_choice(1 - loser)


## Tells whoever won on this device which button does what. A finisher that was
## never seen keeps its name to itself.
func _show_choice(winner: int) -> void:
	if watched or not _is_shared() and winner != _my_side():
		return
	var pet := fight.pets[winner].pet
	_choice = HBoxContainer.new()
	_choice.alignment = BoxContainer.ALIGNMENT_CENTER
	_choice.add_theme_constant_override("separation", 14)
	_choice.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_choice.offset_top = 194 # Below the banner, and over the heads.
	_choice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in pet.finishers.size():
		var button := Fight.FINISHER_BUTTONS[i]
		var card := PanelContainer.new()
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_theme_stylebox_override("panel", Style.box(TouchControls.BUTTONS[button][1], 16, 4))
		var key := tr(TouchControls.BUTTONS[button][0])
		if not _uses_touch():
			key += " (%s)" % Controls.key_name(winner if _is_shared() else 0, button)
		var title := tr(pet.finishers[i].title) if Scenes.is_seen(pet, Scenes.Part.FINISHER, i) else "???"
		card.add_child(Style.label("%s\n%s" % [key, title], 22, Color.WHITE, 8))
		_choice.add_child(card)
	_overlay.add_child(_choice)


func _hide_choice() -> void:
	if fight.phase != Fight.Phase.DIZZY:
		_banner.add_theme_font_size_override("font_size", 96)
		_banner.offset_bottom = -340 if _uses_touch() else -200
		_pause_button.visible = true
	if _choice:
		_choice.queue_free()
		_choice = null


func _dizzy_stars(loser: int) -> void:
	while fight.phase == Fight.Phase.DIZZY and is_inside_tree():
		var turn := Time.get_ticks_msec() / 180.0
		for i in 3:
			var at := Vector2.from_angle(turn + i * TAU / 3.0) * Vector2(58, 15)
			_effects.add("star", _rigs[loser].position + Vector2(0, -205 * GROWN) + at, Style.SUN, 0.24, 0.12)
		await get_tree().create_timer(0.05, false).timeout


func _on_finisher_started(winner: int) -> void:
	var pet := fight.pets[winner].pet
	var move := pet.finishers[fight.finisher]
	_hide_choice()
	if not lockstep and not watched or winner == _my_side():
		Ladder.remember_once("finisher", Scenes.finisher_id(pet, fight.finisher))
	_banner.text = ""
	_leave_title()
	var title := BigTitle.new()
	_title = title
	title.title = tr("%s!") % tr(move.title)
	title.color = Effects.color_of(pet.element).darkened(0.12)
	title.way = fight.pets[winner].facing
	_overlay.add_child(title)
	_show = FinisherShow.for_move(move)
	_show.effects = _effects
	add_child(_show)
	for rig in _rigs:
		rig.remove_rim()
	_show.start(move, _rigs[winner], _rigs[1 - winner], pet, fight.pets[1 - winner].pet, fight.pets[winner].facing)
	_show.boom.connect(_on_finisher_boom.bind(pet))
	Sound.duck(2.0)
	Sound.cry(pet, false, 1.0)


func _on_finisher_boom(at: Vector2, strength: float, is_main: bool, pet: PetData) -> void:
	_shake = maxf(_shake, 20.0 * strength)
	FinisherShow.burst(_effects, pet, at, strength, is_main)
	if not is_main:
		return
	Sound.rumble(1.0)
	Sound.cry(fight.pets[1 - fight.last_winner].pet, true, 0.88)
	if _crowd:
		_crowd.cheer(1.0)


func _on_round_started(number: int) -> void:
	_last_blow = null
	_knockout = []
	if number > 1:
		# Unseen, behind the wipe.
		_remember_places()
		_camera.position.x = to_screen(MIDDLE, 0.0).x
	fight.pets[0].life = fight.pets[0].pet.life * life_left
	if fight.is_tag():
		fight.bench[0].life = fight.bench[0].pet.life * life_left
	if opening and number == 1:
		_banner.text = opening
		_play("bell.wav", 1.0, -6.0)
		return
	if ladder_fight and number == 1:
		_banner.text = tr("Final fight") if is_ladder_final else tr("Fight %d") % ladder_fight
		_play("bell.wav", 1.0, -6.0)
		return
	if is_practice:
		return
	_banner.text = "Last round" if fight.wins == ([1, 1] as Array[int]) else tr("Round %d") % number
	_play("bell.wav", 1.0, -6.0)


func _on_round_ended(winner: int) -> void:
	_hide_choice()
	_leave_title()
	if winner < 0:
		_banner.text = "Draw!"
		return
	_tell_round(winner)
	var loser := fight.pets[1 - winner]
	if _show:
		# Under their feet, to leave the end of the show in view.
		_banner.text = tr("%s wins!") % fight.pets[winner].pet.name
		_banner.add_theme_font_size_override("font_size", 64)
		_banner.add_theme_color_override("font_color", Color.WHITE) # Some yards are yellow down there.
		_banner.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		_banner.offset_bottom = -14
	elif loser.life > 0.0:
		_banner.text = tr("Time! %s wins") % fight.pets[winner].pet.name
	else:
		_banner.text = "Knockout!"
		_shake = 22.0
		if _knockout and _knockout[1] == fight.frames_left:
			var way := 1 if loser.x >= fight.pets[winner].x else -1
			_last_blow = LastBlow.new(fight.pets[winner], _knockout[0], way)
			var wall := Fighter.YARD + Fighter.BODY / 2.0 if way > 0 else Fighter.BODY / 2.0
			_last_blow.missing = maxf(0.0, LastBlow.FAR - absf(wall - loser.x))


## Before the finisher, or a loser could leave just in time.
func _tell_round(winner: int) -> void:
	if lockstep and fight.round_number > _told_round:
		_told_round = fight.round_number
		link.tell_round(_told_round, winner)


func _on_match_ended(winner: int) -> void:
	_banner.text = ""
	match_won.emit(winner)
	if lockstep:
		_settle(winner == lockstep.side)
	if _panel:
		_panel.queue_free()
	var pet := fight.pets[winner].pet
	var words := Style.label("\"%s\"" % tr(pet.win_line), 26, Style.SPECIAL)
	if sender:
		sender.send_rest()
	if watched:
		var is_person: bool = int(watched.show.people[winner]) >= 0
		_show_panel(tr("%s wins!") % (players[winner] if is_person else pet.name), "Back to the cup", climb_wanted.emit, words, false)
	elif tag_line:
		var names := " & ".join([member_names[winner], member_names[winner + 2]])
		_show_panel(tr("You win!") if winner == _my_side() else tr("%s wins!") % names, "Back to the cup", climb_wanted.emit, words, false)
	elif is_cup_fight and lockstep:
		_show_panel(tr("You win!") if winner == lockstep.side else tr("%s wins!") % link.their_name, "Back to the cup", climb_wanted.emit, words, false)
	elif lockstep:
		words.name = "Note"
		_show_panel("You win!" if winner == lockstep.side else tr("%s wins!") % link.their_name, tr("Rematch with %s") % fight.pets[lockstep.side].pet.name, ask_for_rematch, words)
	elif end_titles:
		var action := climb_wanted.emit if winner == 0 else rematch_wanted.emit
		_show_panel(end_titles[winner], next_button if winner == 0 else "Try again", action, words)
	elif next_button:
		_show_panel(tr("%s wins!") % pet.name, next_button, climb_wanted.emit, words, false)
	elif ladder_fight == 0:
		_show_panel(tr("%s wins!") % pet.name, "Rematch", rematch_wanted.emit, words)
	elif winner == 0:
		_show_panel(tr("%s wins fight %d!") % [pet.name, ladder_fight], "Climb on", climb_wanted.emit, words)
	else:
		_show_panel(tr("%s wins this one.") % pet.name, "Try again", rematch_wanted.emit, words)
	# At the top, where the life bars were, to leave the winner in view.
	_hud.visible = false
	_pause_button.visible = false
	_note.visible = false
	_panel.offset_top = 14
	_panel.offset_bottom = _panel.offset_top + _panel.get_child(0).get_combined_minimum_size().y - size_of_screen().y
	if is_cup_fight:
		_go_back_soon()


## Everybody in the cup waits for the next fight, so nobody stays for long.
func _go_back_soon() -> void:
	var go := _panel.find_child("Go", true, false) as Button
	var words := go.text
	for left_over in range(int(LAST_LOOK), 0, -1):
		go.text = "%s (%d)" % [tr(words), left_over]
		await get_tree().create_timer(1.0).timeout
		if not is_instance_valid(go) or not is_inside_tree():
			return
	climb_wanted.emit()


func _add_pause_button() -> void:
	var button := Style.button("II", Style.PAPER, 26)
	button.focus_mode = Control.FOCUS_NONE
	button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	button.custom_minimum_size = Vector2(76, 60)
	button.offset_left = -38
	button.offset_right = 38
	button.offset_top = 110
	button.pressed.connect(pause)
	_pause_button = button
	_overlay.add_child(button)


## Also called when the player leaves for another app.
func pause() -> void:
	if _panel or _is_waiting or fight.phase == Fight.Phase.MATCH_OVER:
		return
	if watched:
		if not _is_over:
			_show_panel("You're watching", "Keep watching", _resume, null, false)
		return
	if lockstep or sender or tag_line:
		# The other player can't be made to wait.
		if not _is_over:
			_show_panel("The fight goes on!", "Keep fighting", _resume, _controls_help())
		return
	get_tree().paused = true
	_show_panel("Paused", "Keep fighting", _resume, _controls_help())


## Turns voice on or off, during a fight. Off is off for both players.
func _set_voice(on: bool) -> void:
	if _is_asking_rules:
		return
	_is_asking_rules = true
	VoiceRules.set_voice(on, _overlay, func() -> void:
		_is_asking_rules = false
		if is_instance_valid(link.voice) and link.voice.is_wanted != Sound.voice:
			link.voice.want(Sound.voice))


## Voice in the panel of a fight between friends: the switch and how it's going.
func _add_voice(column: Control) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	column.add_child(row)
	var button := Style.button("", Style.SUN, 24)
	row.add_child(button)
	var words := Style.label("", 24)
	row.add_child(words)
	var show := func() -> void:
		if is_instance_valid(link.voice):
			button.text = "Voice: on" if link.voice.is_wanted else "Voice: off"
			button.disabled = link.voice.is_barred
			words.text = link.voice.in_words()
	show.call()
	button.pressed.connect(func() -> void: _set_voice(not link.voice.is_wanted))
	var clock := Timer.new()
	clock.wait_time = 0.2
	clock.autostart = true
	clock.timeout.connect(show)
	row.add_child(clock)


func _resume() -> void:
	_panel.queue_free()
	_panel = null
	_touches.modulate.a = 1.0
	get_tree().paused = false


func _show_panel(title: String, main_button: String, action: Callable, help: Control = null, has_menu := true) -> void:
	_touches.modulate.a = 0.0
	_panel = CenterContainer.new()
	_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Style.box(Style.PAPER, 28, 7))
	_panel.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	card.add_child(column)
	var is_end := fight.phase == Fight.Phase.MATCH_OVER and not _is_over
	if is_end:
		column.add_theme_constant_override("separation", 8)
	column.add_child(Style.label(title, 48 if is_end else 56))
	if help:
		column.add_child(help)
	if standing:
		column.add_child(Style.label(standing, 24))
	if is_end:
		_add_facts(column)
		if prizes:
			column.add_child(_make_prizes())
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	column.add_child(buttons)
	var go := Style.button(main_button, Style.HEAVY)
	go.name = "Go"
	go.pressed.connect(action)
	buttons.add_child(go)
	if is_end and (can_change_pets or lockstep and not is_cup_fight):
		var other := Style.button("Change pet", Style.SUN)
		other.name = "Other"
		other.pressed.connect(other_pet_wanted.emit)
		buttons.add_child(other)
	if get_tree().paused:
		var settings := Style.button("Settings", Style.SUN)
		settings.pressed.connect(func() -> void:
			var page := SettingsPanel.new()
			page.closed.connect(settings.grab_focus)
			_overlay.add_child(page))
		buttons.add_child(settings)
	if watched and fight.phase != Fight.Phase.MATCH_OVER and not _is_over:
		var bracket := Style.button("See the bracket", Style.SUN)
		bracket.pressed.connect(func() -> void:
			watched.set_meta("skipped", true)
			climb_wanted.emit())
		buttons.add_child(bracket)
	if has_menu:
		var menu := Style.button("Leave" if lockstep or is_cup_fight else "Menu", Style.SUN)
		menu.pressed.connect(func() -> void:
			if lockstep and not _is_over:
				_settle(false) # Walking out is losing.
			menu_wanted.emit())
		buttons.add_child(menu)
	if lockstep and link.voice and not _is_over:
		_add_voice(column)
	# Whoever can be heard can be blocked right away.
	if lockstep and link.their_id and (_is_over or fight.phase == Fight.Phase.MATCH_OVER or link.voice):
		var more := Style.button("Block or report", Style.PAPER, 22)
		more.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		more.pressed.connect(func() -> void:
			var page := RivalCard.new()
			page.id = link.their_id
			page.who = link.their_name
			page.closed.connect(more.grab_focus)
			page.blocked.connect(func() -> void:
				if is_instance_valid(link.voice):
					link.voice.bar())
			_overlay.add_child(page))
		column.add_child(more)
	_overlay.add_child(_panel)
	if is_end and not is_practice:
		# Somebody may still be hammering a key to get here.
		get_tree().create_timer(0.6).timeout.connect(func() -> void:
			if is_instance_valid(go) and go.is_visible_in_tree() and get_viewport().gui_get_focus_owner() == null:
				go.grab_focus())
	else:
		go.grab_focus()


## How it was won, and what comes next.
func _add_facts(column: Control) -> void:
	var words: Array[String] = []
	var best := _best_hits[fight.last_winner] if fight.last_winner >= 0 else null
	if best:
		words.append(tr("Best hit: %s") % tr(best.title))
	if goal:
		words.append(goal)
	for i in words.size():
		column.add_child(Style.label(words[i], 23, Color("2f7a3a") if goal and i == words.size() - 1 else Style.HEAVY))


## New clothes and achievements side by side, each with its picture.
func _make_prizes() -> Control:
	const MOST := 3
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	# Things to wear first.
	var badge := tr("Achievement: %s").get_slice("%s", 0)
	var things := prizes.filter(func(what: String) -> bool: return not what.begins_with(badge))
	var sorted: Array = things + prizes.filter(func(what: String) -> bool: return what.begins_with(badge))
	for what: String in sorted.slice(0, MOST):
		var chip := PanelContainer.new()
		var is_badge := what.begins_with(badge)
		var paper := Style.box(Color("ffe9a8") if is_badge else Color("c9f0b8"), 14, 3)
		paper.content_margin_left = 12
		paper.content_margin_right = 14
		paper.content_margin_top = 4
		paper.content_margin_bottom = 4
		chip.add_theme_stylebox_override("panel", paper)
		var inside := HBoxContainer.new()
		inside.add_theme_constant_override("separation", 8)
		chip.add_child(inside)
		var texture := StartScreen.BADGES_PICTURE if is_badge else Wardrobe.picture_of(what)
		if texture == null:
			texture = StartScreen.WARDROBE_PICTURE
		var picture := TextureRect.new()
		picture.texture = texture
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		picture.custom_minimum_size = Vector2(52, 52)
		inside.add_child(picture)
		var title := Style.label("%s\n%s" % [tr("Achievement") if is_badge else tr("New to wear"), what.trim_prefix(badge)], 21)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		inside.add_child(title)
		row.add_child(chip)
	if sorted.size() > MOST:
		row.add_child(Style.label("+%d" % (sorted.size() - MOST), 28))
	return row


func size_of_screen() -> Vector2:
	return get_viewport_rect().size


func _controls_help() -> Control:
	var column := VBoxContainer.new()
	var shown: Array[PetData] = [left, right]
	if not _is_shared():
		shown = [fight.pets[lockstep.side if lockstep else 0].pet]
	column.add_child(MoveList.build(shown, _uses_touch(), fight.is_tag()))
	if lockstep and link.quality() >= 0:
		column.add_child(Style.label(ConnectionSign.in_words(link), 24, Style.HEAVY))
	return column
