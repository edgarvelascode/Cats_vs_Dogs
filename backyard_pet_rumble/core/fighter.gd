class_name Fighter
extends RefCounted
## The rules for one pet in a fight. It knows nothing about drawing or sound,
## so whole matches can be played in a test without opening a window.

enum State { READY, DASH, HOP, GUARD, WINDUP, LUNGE, RECOVER, STUNNED, DIZZY, KNOCKED_OUT, WON }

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
## A direction still counts for a hop when it comes this many frames after it, or
## was let go this many frames before. Thumbs rarely do both at once.
const LATE_AIM_FRAMES := 8
const EARLY_AIM_FRAMES := 4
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
## Below this share of its life, blows fill a pet's meter faster, so that a round
## can still turn around.
const COMEBACK_LIFE := 0.3
const COMEBACK_GAIN := 3.0
const STALK_FRAMES := 120
const STALK_BONUS := 1.3
const HOT_HEAD_BONUS := 1.25
## Share of its life a phoenix comes back with, and how long nothing can touch it.
const REBORN_LIFE := 0.3
const REBORN_FRAMES := 80
## Extra recovery after a blocked Quick, so Guard beats Quick.
const BLOCKED_QUICK_FRAMES := 10
## A pet is out of breath after this many Quicks or Heavies in a row, each
## started within so many frames of the one before.
const QUICKS_IN_A_ROW := 4
const QUICK_GAP := 42
const HEAVIES_IN_A_ROW := 3
const HEAVY_GAP := 70
const BREATH_FRAMES := 38
const SLOWED_PACE := 0.5
const MAX_STASH := 3
const STASH_FRAMES := 150
const COPY_STRENGTH := 0.8
const REGROW_DELAY := 120
## Life healed or lost each second.
const REGROW_RATE := 1.5
const POISON_RATE := 1.0
const POISON_FRAMES := 180
## Share of the damage a tucked-in pet still takes.
const TUCKED_DAMAGE := 0.4
## How far a mighty sneeze clears the air.
const SNEEZE_REACH := 70.0
const ICE_AT := 14.0
## Share of a special's damage that comes back as life.
const SWEET_SHARE := 0.25
const NAUGHTY_COUNT := 3
const NAUGHTY_BONUS := 1.5
const FUSE_FRAMES := 600
const FUSE_BONUS := 1.8
## A hit that stuns for this long knocks a skeleton to pieces. It takes the pieces
## a while to find each other, and then the glue has to dry.
const HARD_STUN := 24
const PIECES_FRAMES := 44
const GLUE_FRAMES := 480
## How long a dead pet keeps fighting.
const LAST_BREATH_FRAMES := 180
## Share of a special's damage that a thirsty pet drinks, and how much of the
## rival's meter goes with it.
const DRINK_SHARE := 0.2
const DRINK_METER := 6.0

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
## What a Copycat would repeat.
var last_special: MoveData
var slow_frames := 0
var poison_frames := 0
var tucked_frames := 0
## Seeds stored by a Cheek Stash.
var stash := 0
var unhurt_frames := 0
## How often this pet has thrown something.
var throws := 0
## Frames left in which nothing can hurt a pet that just came back.
var safe_frames := 0
## Specials used so far in this round.
var specials := 0
## Frames until the next hit goes off with a bang.
var fuse := FUSE_FRAMES
## This round's Heavy.
var heavy: MoveData
## Frames left in pieces, and until it can happen again.
var pieces_frames := 0
var glue_frames := 0
## Frames left to fight on without any life.
var last_breath := 0

## Quicks and Heavies in a row so far.
var quicks := 0
var heavies := 0

## A Twist changes these, for a whole fight. `softness` multiplies damage taken.
var softness := 1.0
var heavy_strength := 1.0
var meter_gain := 1.0
var haste := 1.0
var hop_height := HOP_HEIGHT
var hop_frames := HOP_FRAMES
var toss_reload := TOSS_RELOAD_FRAMES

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
var _stash_age := 0
var _can_swing := false
var _quick_age := 0
var _heavy_age := 0
## Which way the next hop goes, and the frames since that was last pushed.
var _hop_way := 0.0
var _way_age := 100
var _hop_age := 0
var _hop_pace := HOP_SPEED
var _tail_attached := true
var _has_risen := false
var _has_died := false
var _rounds := 0
var _copies := {}


func _init(data: PetData) -> void:
	pet = data
	heavy = pet.heavy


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
	last_special = null
	slow_frames = 0
	poison_frames = 0
	tucked_frames = 0
	stash = 1 if pet.specialty == PetData.Specialty.CHEEK_STASH else 0
	unhurt_frames = 0
	_stash_age = 0
	quicks = 0
	heavies = 0
	_hop_way = 0.0
	_way_age = 100
	_tail_attached = true
	safe_frames = 0
	specials = 0
	fuse = FUSE_FRAMES
	pieces_frames = 0
	glue_frames = 0
	last_breath = 0
	_has_died = false
	heavy = pet.heavy
	if pet.borrowed:
		var turn := _rounds % (pet.borrowed.size() + 1)
		heavy = pet.heavy if turn == 0 else pet.borrowed[turn - 1]
	_rounds += 1
	# The meter carries over between rounds. Specials start half a second away.
	recharge = { pet.special_1: 30, pet.special_2: 30 }


## Tag team: takes over from the partner, on the same spot.
func step_in(partner: Fighter) -> void:
	x = partner.x
	y = 0.0
	facing = partner.facing
	state = State.READY
	move = null
	frames = 0
	speed = 0.0
	air_move = null
	slow_frames = 0
	poison_frames = 0
	tucked_frames = 0
	quicks = 0
	heavies = 0
	_rise = 0.0
	_shove = 0.0
	_pressed = ""
	_dash_wanted = 0
	_hop_way = 0.0


## Strikes a pose without playing by the rules, for entrances and finishers.
func act_out(pose: State, motion := MoveData.Motion.BITE, rising := 0.0, pace := 0.0) -> void:
	state = pose
	speed = pace
	_rise = rising
	if move == null or move.motion != motion:
		move = MoveData.new()
		move.motion = motion


func gap_to(foe: Fighter) -> float:
	return maxf(0.0, absf(foe.x - x) - BODY)


func is_stalking() -> bool:
	return pet.specialty == PetData.Specialty.STALK and frames_since_hit >= STALK_FRAMES


func is_fuming() -> bool:
	return pet.specialty == PetData.Specialty.HOT_HEAD and life > 0.0 and life < pet.life / 3.0


## Whether the special in use is the one that hits harder.
func is_naughty() -> bool:
	return pet.specialty == PetData.Specialty.NAUGHTY_LIST and specials > 0 and specials % NAUGHTY_COUNT == 0


## Done counting down. The next hit that isn't blocked goes off.
func is_lit() -> bool:
	return pet.specialty == PetData.Specialty.COUNTDOWN and fuse <= 0


## Whether a knockout would only make this pet angry.
func can_rise() -> bool:
	return pet.specialty == PetData.Specialty.REBORN and not _has_risen


## Dashing right through things.
func is_ghostly() -> bool:
	return pet.specialty == PetData.Specialty.WALKS_THROUGH and state == State.DASH


## Without any life, but still fighting.
func is_undead() -> bool:
	return life <= 0.0 and last_breath > 0


## Beaten, once and for all.
func is_out() -> bool:
	return life <= 0.0 and last_breath <= 0


func has_big_move() -> bool:
	return meter >= FULL_METER


func is_regrowing() -> bool:
	return pet.specialty == PetData.Specialty.REGROW and unhurt_frames >= REGROW_DELAY and life < pet.life


## Whether pressing the button now would do anything.
func can_use(special: MoveData, foe: Fighter) -> bool:
	if recharge.get(special, 0) > 0:
		return false
	if special.kind == MoveData.Kind.COPY:
		return foe.last_special != null
	return not special.uses_stash or stash > 0


## Standing still after too many Quicks or Heavies in a row.
func is_breathless() -> bool:
	return state == State.RECOVER and (move == pet.quick and quicks == 0 or move == pet.heavy and heavies == 0)


## Out of the round, so nothing on the ground matters any more.
func is_down() -> bool:
	return state in [State.DIZZY, State.KNOCKED_OUT, State.WON]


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

	_way_age += 1
	if input.move != 0.0:
		_hop_way = signf(input.move)
		_way_age = 0
	elif _way_age > EARLY_AIM_FRAMES and _pressed != "hop":
		_hop_way = 0.0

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
	_quick_age += 1
	_heavy_age += 1
	for special in recharge:
		recharge[special] = maxi(0, recharge[special] - 1)
	_reload_tosses()
	if fight.phase == Fight.Phase.FIGHTING:
		_feel_effects()
		if last_breath > 0:
			last_breath = last_breath - 1 if life <= 0.0 else 0
			if is_out():
				state = State.KNOCKED_OUT
				fight.report("gave_out", self)
	_slide()
	frames -= 1

	match state:
		State.DASH:
			speed = signf(speed) * DASH_SPEED * haste * _slowdown() * clampf(frames / 9.0, 0.35, 1.0)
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
			_steer_hop(input.move)
			x += speed
			_swing(input, fight)
			_act_in_air(foe, fight)
			y += _rise
			_rise -= 8.0 * hop_height / (hop_frames * hop_frames)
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
			_rise = 4.0 * hop_height / hop_frames
			_can_swing = pet.specialty == PetData.Specialty.SWING
			speed = _hop_way * maxf(absf(speed), HOP_SPEED) * _slowdown()
			_hop_age = 0
			_hop_pace = HOP_SPEED
			fight.report("hop", self)
			return
		"quick":
			chosen = pet.quick
		"heavy":
			chosen = heavy
		"toss":
			if tosses_left > 0:
				chosen = pet.toss
				tosses_left -= 1
		"special":
			chosen = pet.special_2 if input.move * facing > 0.0 else pet.special_1
			if not can_use(chosen, foe):
				chosen = null
				_pressed = "" # Or it could come out as the other special.
			elif chosen.kind == MoveData.Kind.COPY:
				recharge[chosen] = roundi(chosen.recharge * 60.0)
				last_special = foe.last_special
				chosen = _copy_of(foe.last_special)
			else:
				last_special = chosen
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
		fight.throw(self, air_move)
	elif gap_to(foe) <= air_move.reach and absf(foe.y - y) < TALL and _is_ahead(foe):
		fight.connect_hit(self, foe, air_move)


## A hop keeps going the way it started, also when nothing is held any more. One
## that got its direction late is quicker, and lands where it should have.
func _steer_hop(way: float) -> void:
	_hop_age += 1
	if way == 0.0:
		return
	if _hop_age <= LATE_AIM_FRAMES and speed * way <= 0.0:
		_hop_pace = HOP_SPEED * hop_frames / (hop_frames - _hop_age + 1.0)
		speed = signf(way) * _hop_pace * _slowdown()
	elif speed * way < _hop_pace * _slowdown():
		speed = lerpf(speed, signf(way) * _hop_pace * _slowdown(), AIR_GRIP)
	else:
		speed = lerpf(speed, signf(way) * HOP_SPEED * _slowdown(), AIR_GRIP)


func _pace() -> float:
	return pet.speed * PACE * haste / 60.0 * _slowdown()


func _slowdown() -> float:
	return SLOWED_PACE if slow_frames > 0 else 1.0


## Things that happen to a pet over time, whatever else it is doing.
func _feel_effects() -> void:
	slow_frames = maxi(0, slow_frames - 1)
	tucked_frames = maxi(0, tucked_frames - 1)
	unhurt_frames += 1
	safe_frames = maxi(0, safe_frames - 1)
	fuse = maxi(0, fuse - 1)
	pieces_frames = maxi(0, pieces_frames - 1)
	glue_frames = maxi(0, glue_frames - 1)
	if state == State.KNOCKED_OUT:
		return
	if poison_frames > 0:
		poison_frames -= 1
		# Stink wears a pet down but never finishes it off.
		life = maxf(minf(life, 1.0), life - POISON_RATE / 60.0)
	if is_regrowing():
		life = minf(pet.life, life + REGROW_RATE / 60.0)
	if pet.specialty == PetData.Specialty.CHEEK_STASH and stash < MAX_STASH:
		_stash_age += 1
		if _stash_age >= STASH_FRAMES:
			_stash_age = 0
			stash += 1


## A second hop, once in each trip through the air.
func _swing(input: FightInput, fight: Fight) -> void:
	if not _can_swing or _pressed != "hop":
		return
	_pressed = ""
	_can_swing = false
	_rise = 3.4 * hop_height / hop_frames
	speed = _hop_way * HOP_SPEED * _slowdown()
	_hop_age = 0
	_hop_pace = HOP_SPEED
	fight.report("swing", self)


## A weaker version of someone else's move.
func _copy_of(original: MoveData) -> MoveData:
	if original not in _copies:
		var copy: MoveData = original.duplicate()
		copy.damage *= COPY_STRENGTH
		copy.recharge = 0.0
		# There is no stash to spit from, so throw a full one.
		if copy.uses_stash:
			copy.uses_stash = false
			copy.shots = MAX_STASH
		_copies[original] = copy
	return _copies[original]


## Keeps some of the pet's momentum while it is busy with something else.
func _coast() -> void:
	speed *= FRICTION
	x += speed


func _reload_tosses() -> void:
	if tosses_left >= MAX_TOSSES:
		_reload = 0
		return
	_reload += 1
	if _reload >= roundi(toss_reload * pet.toss.reload):
		_reload = 0
		tosses_left += 1


func _start(chosen: MoveData, fight: Fight) -> void:
	move = chosen
	quicks = (quicks if _quick_age <= QUICK_GAP else 0) + 1 if move == pet.quick else 0
	heavies = (heavies if _heavy_age <= HEAVY_GAP else 0) + 1 if move == pet.heavy else 0
	if quicks:
		_quick_age = 0
	if heavies:
		_heavy_age = 0
	if move in [pet.special_1, pet.special_2]:
		specials += 1
	state = State.WINDUP
	frames = move.windup
	if move.recharge > 0.0:
		recharge[move] = roundi(move.recharge * 60.0)
	fight.report("windup", self)


func _release(foe: Fighter, fight: Fight) -> void:
	fight.report("attack", self)
	if pet.specialty == PetData.Specialty.MIGHTY_SNEEZE and move == pet.special_1:
		fight.clear_air(self, SNEEZE_REACH)
	if pet.specialty == PetData.Specialty.BLACK_ICE and move == heavy:
		fight.add_trap(self, pet.leftover, x + facing * ICE_AT)
	match move.kind:
		MoveData.Kind.STRIKE:
			if gap_to(foe) <= move.reach and absf(foe.y - y) < CLEAR_HEIGHT and _is_ahead(foe):
				fight.connect_hit(self, foe, move)
			_recover()
			if quicks >= QUICKS_IN_A_ROW or heavies >= HEAVIES_IN_A_ROW:
				quicks = 0
				heavies = 0
				frames += BREATH_FRAMES
				fight.report("breathless", self)
		MoveData.Kind.TOSS:
			fight.throw(self, move)
			if move.uses_stash:
				stash = 0
			_recover()
		MoveData.Kind.TRAP:
			fight.add_trap(self, move, x + facing * minf(move.reach, gap_to(foe) + 8.0))
			_recover()
		MoveData.Kind.TUCK:
			life = minf(pet.life, life + move.heal)
			tucked_frames = move.recovery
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
	if pet.specialty == PetData.Specialty.ONE_TWO and move == pet.quick:
		frames = roundi(frames * 0.67)


## Up from the ashes.
func _rise_again() -> void:
	_has_risen = true
	life = pet.life * REBORN_LIFE
	poison_frames = 0
	slow_frames = 0
	safe_frames = REBORN_FRAMES
	state = State.STUNNED
	frames = REBORN_FRAMES / 2
	speed = 0.0
	_shove = 0.0
	air_move = null


## Blown away by something other than an attack.
func shove(steps: float) -> void:
	_shove = steps * 0.18


## Hit by something that belongs to nobody. It hurts, but never knocks out.
func bump(damage: float, stun: int, direction: int) -> String:
	if safe_frames > 0 or state == State.KNOCKED_OUT:
		return ""
	var is_guarding := state == State.GUARD
	life = maxf(minf(life, 1.0), life - damage * softness * (pet.guard_leak if is_guarding else 1.0))
	unhurt_frames = 0
	if is_guarding:
		return "blocked"
	_shove = direction * 1.1
	if tucked_frames == 0:
		state = State.STUNNED
		frames = stun
		air_move = null
		speed = 0.0
		_dash_wanted = 0
		_pressed = ""
	return "bumped"


func eat(heal: float) -> void:
	if life > 0.0:
		life = minf(pet.life, life + heal)
	meter = minf(FULL_METER, meter + heal)


func _is_ahead(foe: Fighter) -> bool:
	return (foe.x - x) * facing >= -1.0


func _slide() -> void:
	x += _shove
	_shove *= 0.82
	if absf(_shove) < 0.02:
		_shove = 0.0


## Rounds everything off a little. Different processors disagree about the very
## last digit, and two devices playing the same fight must never drift apart.
func settle() -> void:
	x = Fight.rounded(x)
	y = Fight.rounded(y)
	speed = Fight.rounded(speed)
	life = Fight.rounded(life)
	meter = Fight.rounded(meter)
	_rise = Fight.rounded(_rise)
	_shove = Fight.rounded(_shove)
	_travelled = Fight.rounded(_travelled)


## Applies an attack that reached this pet. Returns what happened, for effects.
func take_hit(attacker: Fighter, hit: MoveData, direction: int) -> String:
	if state == State.KNOCKED_OUT or safe_frames > 0:
		return ""
	var damage := hit.damage * pet.damage_taken * softness
	if attacker.is_stalking():
		damage *= STALK_BONUS
	if attacker.is_fuming():
		damage *= HOT_HEAD_BONUS
	var is_special := hit in [attacker.pet.special_1, attacker.pet.special_2]
	if is_special and attacker.is_naughty():
		damage *= NAUGHTY_BONUS
	attacker.frames_since_hit = 0
	unhurt_frames = 0
	var is_heavy := hit == attacker.heavy
	if tucked_frames > 0:
		damage *= TUCKED_DAMAGE
	if is_heavy:
		damage *= attacker.heavy_strength
	if is_heavy and pet.specialty == PetData.Specialty.EIGHT_LEGS:
		damage *= 1.2

	var result := "hit"
	if state == State.GUARD:
		result = "guard_broken" if hit.breaks_guard else "blocked"
	if result == "blocked":
		damage *= pet.guard_leak
		if attacker.state == State.RECOVER and attacker.move == hit and hit == attacker.pet.quick:
			attacker.frames += BLOCKED_QUICK_FRAMES

	elif is_heavy and _tail_attached and pet.specialty == PetData.Specialty.DROPPED_TAIL:
		damage *= 0.5
		_tail_attached = false
		result = "tail_dropped"
	elif result == "guard_broken" and pet.specialty == PetData.Specialty.HARD_SHELL:
		damage *= 0.5

	if result != "blocked":
		if attacker.is_lit():
			damage *= FUSE_BONUS
			attacker.fuse = FUSE_FRAMES
		if is_special and attacker.pet.specialty == PetData.Specialty.SWEET_TOOTH:
			attacker.life = minf(attacker.pet.life, attacker.life + damage * SWEET_SHARE)
		if is_special and attacker.pet.specialty == PetData.Specialty.THIRSTY and life > 0.0:
			attacker.life = minf(attacker.pet.life, attacker.life + damage * DRINK_SHARE)
			var sip := minf(meter, DRINK_METER)
			meter -= sip
			attacker.meter = minf(FULL_METER, attacker.meter + sip)
	life = maxf(0.0, life - damage)
	var need := COMEBACK_GAIN if life < pet.life * COMEBACK_LIFE else 1.0
	meter = minf(FULL_METER, meter + damage * meter_gain * need)
	if hit != attacker.pet.big_move:
		attacker.meter = minf(FULL_METER, attacker.meter + damage * 0.9 * attacker.meter_gain)
	# Friction in _slide turns this into a total slide of about hit.push steps.
	_shove = direction * hit.push * (0.5 if result == "blocked" else 1.0) * 0.18

	if life <= 0.0 and can_rise():
		_rise_again()
		return "reborn"
	if life <= 0.0 and pet.specialty == PetData.Specialty.ALREADY_DEAD and not _has_died:
		_has_died = true
		last_breath = LAST_BREATH_FRAMES
		result = "undead"
	if is_out():
		state = State.KNOCKED_OUT
		return "knockout"
	if result == "blocked":
		return result
	slow_frames = maxi(slow_frames, roundi(hit.slow * 60.0))
	if hit.lock > 0.0:
		for special in recharge:
			recharge[special] = maxi(recharge[special], roundi(hit.lock * 60.0))
	if attacker.pet.specialty == PetData.Specialty.LINGERING_STINK and is_special:
		poison_frames = POISON_FRAMES
	if _falls_apart(hit):
		pieces_frames = PIECES_FRAMES
		glue_frames = GLUE_FRAMES
		safe_frames = PIECES_FRAMES
		state = State.STUNNED
		frames = PIECES_FRAMES - 4
		air_move = null
		speed = 0.0
		_dash_wanted = 0
		_pressed = ""
		return "scattered"
	if tucked_frames == 0 and not _shrugs_off(attacker, hit):
		state = State.STUNNED
		frames = hit.stun
		if pet.specialty == PetData.Specialty.EIGHT_LEGS:
			frames = roundi(frames * 0.75)
		if result == "guard_broken" and pet.specialty == PetData.Specialty.HARD_SHELL:
			frames = roundi(frames * 0.5)
		air_move = null
		speed = 0.0
		_dash_wanted = 0
		_pressed = ""
	return result


func _falls_apart(hit: MoveData) -> bool:
	return pet.specialty == PetData.Specialty.FALLS_APART and glue_frames == 0 and hit.stun >= HARD_STUN


func _shrugs_off(attacker: Fighter, hit: MoveData) -> bool:
	if pet.specialty == PetData.Specialty.BIG_BONES and hit.kind == MoveData.Kind.TOSS:
		return true
	return (
		pet.specialty == PetData.Specialty.STUBBORN
		and state == State.WINDUP
		and move == heavy
		and hit != attacker.heavy
		and hit != attacker.pet.big_move
	)
