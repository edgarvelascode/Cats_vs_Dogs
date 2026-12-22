class_name Fighter
extends RefCounted
## The rules for one pet in a fight. It knows nothing about drawing or sound,
## so whole matches can be played in a test without opening a window.

enum State { READY, HOP, GUARD, WINDUP, LUNGE, RECOVER, STUNNED, KNOCKED_OUT, WON }

const YARD := 100.0
## Width of a pet's body. Distances between pets are measured from body to body.
const BODY := 17.0
const HOP_FRAMES := 36
const HOP_HEIGHT := 20.0
## Attacks miss when one pet is this much higher than the other.
const CLEAR_HEIGHT := 9.0
const LUNGE_SPEED := 2.4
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
var walking := 0.0

var _rise := 0.0
var _shove := 0.0
var _travelled := 0.0
var _pressed := ""
var _pressed_age := 0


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
	walking = 0.0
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


## 0 when just used, 1 when ready.
func recharge_share(special: MoveData) -> float:
	var left: int = recharge.get(special, 0)
	return 1.0 if special.recharge <= 0.0 else 1.0 - clampf(left / (special.recharge * 60.0), 0.0, 1.0)


## Remembers a press for a few frames, so slightly early presses still count.
func listen(input: FightInput) -> void:
	_pressed_age += 1
	if _pressed_age > EARLY_PRESS_FRAMES:
		_pressed = ""
	for button in ["hop", "quick", "heavy", "special", "big_move"]:
		if input.get(button):
			_pressed = button
			_pressed_age = 0


## Moves this pet forward by one frame. Attacks that connect go to the fight.
func step(input: FightInput, foe: Fighter, fight: Fight) -> void:
	frames_since_hit += 1
	for special in recharge:
		recharge[special] = maxi(0, recharge[special] - 1)
	_slide()
	walking = 0.0
	frames -= 1

	match state:
		State.WINDUP:
			if frames <= 0:
				_release(foe, fight)
		State.LUNGE:
			_lunge(foe, fight)
		State.HOP:
			x += input.move * pet.speed * 1.15 / 60.0
			y += _rise
			_rise -= 8.0 * HOP_HEIGHT / (HOP_FRAMES * HOP_FRAMES)
			if y <= 0.0:
				y = 0.0
				state = State.READY
				fight.report("land", self)
		State.RECOVER, State.STUNNED:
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
			fight.report("hop", self)
			return
		"quick":
			chosen = pet.quick
		"heavy":
			chosen = pet.heavy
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
	if state == State.READY and input.move != 0.0:
		walking = input.move
		var backing_off := input.move * facing < 0.0
		x += input.move * pet.speed * (0.8 if backing_off else 1.0) / 60.0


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
	x += facing * LUNGE_SPEED
	_travelled += LUNGE_SPEED
	y = move.leap * sin(PI * clampf(_travelled / move.reach, 0.0, 1.0))
	if gap_to(foe) <= 2.0 and absf(foe.y - y) < CLEAR_HEIGHT + move.leap and _is_ahead(foe):
		fight.connect_hit(self, foe, move)
		_recover()
	elif _travelled >= move.reach or x <= BODY / 2.0 or x >= YARD + BODY / 2.0:
		_recover()


func _recover() -> void:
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
		if attacker.state == State.RECOVER and hit == attacker.pet.quick:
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
