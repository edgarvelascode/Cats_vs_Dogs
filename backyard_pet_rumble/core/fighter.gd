class_name Fighter
extends RefCounted
## The rules for one pet in a fight. It knows nothing about drawing or sound,
## so whole matches can be played in a test without opening a window.

enum State { READY, DASH, HOP, GUARD, WINDUP, LUNGE, RECOVER, STUNNED, KNOCKED_OUT, WON }

const YARD := 170.0
## Width of a pet's body. Distances between pets are measured from body to body.
const BODY := 20.0
const HOP_FRAMES := 27
const HOP_HEIGHT := 23.0
## Steps a frame while hopping forward or back. A full hop clears a pet and lands
## well past it.
const HOP_SPEED := 1.6
## Attacks miss when one pet is this much higher than the other.
const CLEAR_HEIGHT := 9.0
const LUNGE_SPEED := 2.4
## Walking pace compared with the speed in PetData.
const PACE := 1.45
## Share of the difference in speed made up each frame.
const GRIP := 0.3
const AIR_GRIP := 0.1
const FRICTION := 0.84
const DASH_FRAMES := 15
const DASH_SPEED := 2.7
## Two pushes in the same direction within this many frames make a dash.
const DOUBLE_TAP_FRAMES := 14
const MAX_TOSSES := 3
const TOSS_RELOAD_FRAMES := 75
## A pet's height in steps, for tosses that fly past.
const TALL := 18.0
## How early a button can be pressed and still count.
const EARLY_PRESS_FRAMES := 8
const FULL_METER := 60.0
const STALK_FRAMES := 120
const STALK_BONUS := 1.3
## Extra recovery after a blocked Quick, so Guard beats Quick.
const BLOCKED_QUICK_FRAMES := 10

var pet: PetData
var x := 0.0
var y := 0.0
var facing := 1
var life := 0.0
var meter := 0.0
var state := State.READY
var move: MoveData
## Frames left in the current state.
var frames := 0
var frames_since_hit := 0
var recharge := {} ## MoveData -> frames until it can be used again.
var tosses_left := MAX_TOSSES
## An attack made during a hop, and the frames left until it lands.
var air_move: MoveData
var air_frames := 0

var speed := 0.0 ## Steps a frame. Negative is left.

var _rise := 0.0
var _shove := 0.0
var _travelled := 0.0
var _pressed := ""
var _pressed_age := 0
var _reload := 0
var _dash_wanted := 0
var _last_push := 0
var _push_age := 100
var _was_pushing := 0


func _init(data: PetData) -> void:
	pet = data


func start_round(at: float, direction: int) -> void:
	x = at
	y = 0.0
	facing = direction
	life = pet.life
	state = State.READY
	move = null
	frames = 0
	frames_since_hit = 0
	speed = 0.0
	tosses_left = MAX_TOSSES
	air_move = null
	_reload = 0
	_dash_wanted = 0
	_rise = 0.0
	_shove = 0.0
	_pressed = ""
	# The meter carries over between rounds. Specials start half a second away.
	recharge = { pet.special_1: 30, pet.special_2: 30 }


func gap_to(foe: Fighter) -> float:
	return maxf(0.0, absf(foe.x - x) - BODY)


func is_stalking() -> bool:
	return pet.specialty == PetData.Specialty.STALK and frames_since_hit >= STALK_FRAMES


func has_big_move() -> bool:
	return meter >= FULL_METER


func can_act() -> bool:
	return state == State.READY or state == State.GUARD


## How fast the pet is rising. Below 0 it is falling.
func climb() -> float:
	return _rise


## 1 at the start of a leaping lunge, 0 at the top and -1 at the end.
func flight() -> float:
	return 1.0 - 2.0 * _travelled / maxf(1.0, move.reach)


## 0 when just used, 1 when ready.
func recharge_share(special: MoveData) -> float:
	var left: int = recharge.get(special, 0)
	return 1.0 if special.recharge <= 0.0 else 1.0 - clampf(left / (special.recharge * 60.0), 0.0, 1.0)


## Remembers a press for a few frames, so slightly early presses still count.
func listen(input: FightInput) -> void:
	_pressed_age += 1
	if _pressed_age > EARLY_PRESS_FRAMES:
		_pressed = ""
	for button in ["hop", "quick", "heavy", "toss", "special", "big_move"]:
		if input.get(button):
			_pressed = button
			_pressed_age = 0

	_push_age += 1
	var push := int(signf(input.move))
	if push != 0 and push != _was_pushing:
		if push == _last_push and _push_age <= DOUBLE_TAP_FRAMES:
			_dash_wanted = push
		_last_push = push
		_push_age = 0
	elif push == 0:
		_dash_wanted = 0
	_was_pushing = push


## Moves this pet forward by one frame. Attacks that connect go to the fight.
func step(input: FightInput, foe: Fighter, fight: Fight) -> void:
	frames_since_hit += 1
	for special in recharge:
		recharge[special] = maxi(0, recharge[special] - 1)
	_reload_tosses()
	_slide()
	frames -= 1

	match state:
		State.DASH:
			speed = signf(speed) * DASH_SPEED * clampf(frames / 9.0, 0.35, 1.0)
			x += speed
			# After the first few frames, a dash can turn into anything else.
			if frames <= 0 or (frames < DASH_FRAMES - 4 and (_pressed or input.guard)):
				state = State.READY
		State.WINDUP:
			_coast()
			if frames < 5 and gap_to(foe) > 1.0:
				x += facing * move.step_in / 5.0
			if frames <= 0:
				_release(foe, fight)
		State.LUNGE:
			_lunge(foe, fight)
		State.HOP:
			speed = lerpf(speed, input.move * HOP_SPEED, AIR_GRIP)
			x += speed
			_act_in_air(foe, fight)
			y += _rise
			_rise -= 8.0 * HOP_HEIGHT / (HOP_FRAMES * HOP_FRAMES)
			if y <= 0.0:
				y = 0.0
				state = State.READY
				air_move = null
				fight.report("land", self)
		State.RECOVER, State.STUNNED:
			_coast()
			y = maxf(0.0, y - 1.2)
			if frames <= 0:
				state = State.READY
		State.KNOCKED_OUT:
			y = maxf(0.0, y - 1.2)

	if can_act():
		_act(input, foe, fight)
	x = clampf(x, BODY / 2.0, YARD + BODY / 2.0)


func _act(input: FightInput, foe: Fighter, fight: Fight) -> void:
	y = 0.0
	if foe.x != x:
		facing = 1 if foe.x > x else -1

	var chosen: MoveData = null
	match _pressed:
		"hop":
			_pressed = ""
			state = State.HOP
			_rise = 4.0 * HOP_HEIGHT / HOP_FRAMES
			speed = input.move * maxf(absf(speed), HOP_SPEED)
			fight.report("hop", self)
			return
		"quick":
			chosen = pet.quick
		"heavy":
			chosen = pet.heavy
		"toss":
			if tosses_left > 0:
				chosen = pet.toss
				tosses_left -= 1
		"special":
			chosen = pet.special_2 if input.move * facing > 0.0 else pet.special_1
			if recharge[chosen] > 0:
				chosen = null
		"big_move":
			if has_big_move():
				chosen = pet.big_move
				meter = 0.0
	if chosen:
		_pressed = ""
		_start(chosen, fight)
		return

	state = State.GUARD if input.guard else State.READY
	if state == State.GUARD:
		_coast()
		return
	if _dash_wanted != 0:
		speed = _dash_wanted * DASH_SPEED
		state = State.DASH
		frames = DASH_FRAMES
		_dash_wanted = 0
		fight.report("dash", self)
		return
	var backing_off := input.move * facing < 0.0
	speed = lerpf(speed, input.move * _pace() * (0.85 if backing_off else 1.0), GRIP)
	if absf(speed) < 0.02:
		speed = 0.0
	x += speed


## Quick and Toss also work during a hop, once each time.
func _act_in_air(foe: Fighter, fight: Fight) -> void:
	if air_move == null:
		if _pressed == "quick":
			air_move = pet.quick
		elif _pressed == "toss" and tosses_left > 0:
			air_move = pet.toss
			tosses_left -= 1
		if air_move:
			_pressed = ""
			air_frames = air_move.windup
		return
	air_frames -= 1
	if air_frames != 0:
		return
	fight.report("air_attack", self)
	if air_move.kind == MoveData.Kind.TOSS:
		fight.add_toss(self, air_move)
	elif gap_to(foe) <= air_move.reach and absf(foe.y - y) < TALL and _is_ahead(foe):
		fight.connect_hit(self, foe, air_move)


func _pace() -> float:
	return pet.speed * PACE / 60.0


## Keeps some of the pet's momentum while it is busy with something else.
func _coast() -> void:
	speed *= FRICTION
	x += speed


func _reload_tosses() -> void:
	if tosses_left >= MAX_TOSSES:
		_reload = 0
		return
	_reload += 1
	if _reload >= TOSS_RELOAD_FRAMES:
		_reload = 0
		tosses_left += 1


func _start(chosen: MoveData, fight: Fight) -> void:
	move = chosen
	state = State.WINDUP
	frames = move.windup
	if move.recharge > 0.0:
		recharge[move] = roundi(move.recharge * 60.0)
	fight.report("windup", self)


func _release(foe: Fighter, fight: Fight) -> void:
	fight.report("attack", self)
	match move.kind:
		MoveData.Kind.STRIKE:
			if gap_to(foe) <= move.reach and absf(foe.y - y) < CLEAR_HEIGHT and _is_ahead(foe):
				fight.connect_hit(self, foe, move)
			_recover()
		MoveData.Kind.TOSS:
			fight.add_toss(self, move)
			_recover()
		MoveData.Kind.LUNGE:
			state = State.LUNGE
			_travelled = 0.0


func _lunge(foe: Fighter, fight: Fight) -> void:
	speed = facing * LUNGE_SPEED
	x += speed
	_travelled += LUNGE_SPEED
	y = move.leap * sin(PI * clampf(_travelled / move.reach, 0.0, 1.0))
	if gap_to(foe) <= 2.0 and absf(foe.y - y) < CLEAR_HEIGHT + move.leap and _is_ahead(foe):
		fight.connect_hit(self, foe, move)
		_recover()
	elif _travelled >= move.reach or x <= BODY / 2.0 or x >= YARD + BODY / 2.0:
		_recover()


func _recover() -> void:
	speed *= 0.4
	state = State.RECOVER
	frames = move.recovery


func _is_ahead(foe: Fighter) -> bool:
	return (foe.x - x) * facing >= -1.0


func _slide() -> void:
	x += _shove
	_shove *= 0.82
	if absf(_shove) < 0.02:
		_shove = 0.0


## Applies an attack that reached this pet. Returns what happened, for effects.
func take_hit(attacker: Fighter, hit: MoveData, direction: int) -> String:
	if state == State.KNOCKED_OUT:
		return ""
	var damage := hit.damage * pet.damage_taken
	if attacker.is_stalking():
		damage *= STALK_BONUS
	attacker.frames_since_hit = 0

	var result := "hit"
	if state == State.GUARD:
		result = "guard_broken" if hit.breaks_guard else "blocked"
	if result == "blocked":
		damage *= pet.guard_leak
		if attacker.state == State.RECOVER and attacker.move == hit and hit == attacker.pet.quick:
			attacker.frames += BLOCKED_QUICK_FRAMES

	life = maxf(0.0, life - damage)
	meter = minf(FULL_METER, meter + damage)
	if hit != attacker.pet.big_move:
		attacker.meter = minf(FULL_METER, attacker.meter + damage * 0.9)
	# Friction in _slide turns this into a total slide of about hit.push steps.
	_shove = direction * hit.push * (0.5 if result == "blocked" else 1.0) * 0.18

	if life <= 0.0:
		state = State.KNOCKED_OUT
		return "knockout"
	if result != "blocked" and not _shrugs_off(attacker, hit):
		state = State.STUNNED
		frames = hit.stun
		air_move = null
		speed = 0.0
		_dash_wanted = 0
		_pressed = ""
	return result


func _shrugs_off(attacker: Fighter, hit: MoveData) -> bool:
	return (
		pet.specialty == PetData.Specialty.STUBBORN
		and state == State.WINDUP
		and move == pet.heavy
		and hit != attacker.pet.heavy
		and hit != attacker.pet.big_move
	)
