class_name Fight
extends RefCounted
## A best-of-three match between two pets, advanced one frame at a time.

## Something worth showing or hearing. `who` is the pet it happened to.
signal happened(what: String, who: Fighter, move: MoveData)
signal tosses_clashed(x: float, y: float)
## A projectile broke or landed without hitting anyone.
signal toss_landed(toss: Toss)
signal round_started(number: int)
## `winner` is 0 or 1, or -1 for a draw.
signal round_ended(winner: int)
signal match_ended(winner: int)
## The match is decided and the loser is dizzy: time for one last move.
signal dizzy(loser: int)
signal finisher_started(winner: int)
## The yard joins in. See Surprise.
signal surprise_started(surprise: Surprise)
## Tag team: `side` has sent in its other pet.
signal swapped(side: int)

enum Phase { INTRO, FIGHTING, DIZZY, FINISHER, ROUND_OVER, MATCH_OVER }

const ROUND_SECONDS := 60
const ROUNDS_TO_WIN := 2
## A tag team match is one long round: a side is beaten when both pets are.
const TAG_SECONDS := 90
## Life the waiting partner gets back each second.
const BENCH_HEAL := 1.0
## Frames between two swaps, that nothing can touch the pet that comes in, and
## that a knocked out pet lies there before the partner takes over.
const SWAP_REST := 90
const SWAP_SAFE := 24
const DOWN_FRAMES := 60
const INTRO_FRAMES := 100
const ROUND_OVER_FRAMES := 170
## This much of it can't be skipped, so that nobody misses the last blow.
const HURRY_FRAMES := 60
## How long a dizzy rival stays up, and how long a finisher plays.
const DIZZY_FRAMES := 210
## Attacks don't count right after the knockout. Somebody who is still hammering
## a button gets to choose a finisher, too.
const DIZZY_DEAF := 30
## Which control does the first, the second and the third finisher of a pet. Toss
## and Big Move do the same as Special.
const FINISHER_BUTTONS: Array[String] = ["quick", "heavy", "special"]
const FINISHER_FRAMES := 170
const FINISHER_REACH := 42.0
const START_GAP := 40.0
const TOSS_HEIGHT := 11.0
## How close to the middle of a pet a toss has to be to hit it.
const TOSS_REACH := 8.5
## How far a pet's tucked paws can dip into a toss without being hit.
const CLEARANCE := 3.0
const GRAVITY := 0.032
const RETURN_FRAMES := 40
const FLOAT_FRAMES := 170
## How close a pet has to step to a trap to set it off.
const TRAP_REACH := 11.0
## How far a phoenix's return pushes the other pet.
const REBORN_PUSH := 34.0
const CLOUD_REACH := 17.0
## Frames before something on the ground becomes dangerous.
const TRAP_DELAY := 18


class Toss:
	var owner: Fighter
	var move: MoveData
	var x := 0.0
	var y := 0.0
	## The height it was thrown from, and how fast it is rising.
	var from_y := 0.0
	var rise := 0.0
	var direction := 1
	var age := 0
	var spent := false
	## Which throw it was, for moves with several pictures.
	var number := 0
	## Already hit someone on this leg of a boomerang's trip.
	var has_hit := false
	var slices_left := 0


## Something left on the ground.
class Trap:
	var owner: Fighter
	var move: MoveData
	var x := 0.0
	var age := 0
	var spent := false


var pets: Array[Fighter] = []
var tosses: Array[Toss] = []
var traps: Array[Trap] = []
var wins: Array[int] = [0, 0]
var round_number := 0
var phase := Phase.INTRO
var frames_left := 0
## Both pets freeze for a moment when a hit lands, which gives it weight.
var freeze := 0

## In practice, nobody loses and the clock stands still.
var is_practice := false
## Rounds that decide the match.
var rounds_to_win := ROUNDS_TO_WIN
## Set these before the first round. Every surprise follows from the seed, so
## two devices get the same ones.
var twist := Twist.Kind.NONE:
	set(value):
		twist = value
		for pet in pets:
			Twist.bend(twist, pet)
var has_surprises := false
var surprise_seed := 0
## What the yard is up to right now, or null.
var surprise: Surprise
## Who won the round that is being finished, or -1.
var last_winner := -1
## Which of the winner's finishers is played.
var finisher := 0
## For the achievements: rounds that each side won without a scratch, whether it
## ever guarded, and who did a finisher, if anybody did.
var flawless: Array[int] = [0, 0]
var has_guarded: Array[bool] = [false, false]
var finished_by := -1
## Tag team: each side's waiting partner, or nothing.
var bench: Array[Fighter] = [null, null]

var _hits: Array[Dictionary] = []
var _swap_wanted: Array[int] = [0, 0]
var _swap_rest: Array[int] = [0, 0]
var _down: Array[int] = [0, 0]
var _phase_frames := 0
var _random := RandomNumberGenerator.new()
var _until_surprise := 0


func _init(left: PetData, right: PetData) -> void:
	pets = [Fighter.new(left), Fighter.new(right)]


## Turns this into a tag team match. Call before the first round.
func add_partners(left: PetData, right: PetData) -> void:
	bench = [Fighter.new(left), Fighter.new(right)]
	rounds_to_win = 1
	for fighter in bench:
		Twist.bend(twist, fighter)


func is_tag() -> bool:
	return bench[0] != null


## How long a round is, in frames.
func round_frames() -> int:
	return (TAG_SECONDS if is_tag() else ROUND_SECONDS) * 60


func can_swap(side: int) -> bool:
	var fighter := pets[side]
	return (is_tag() and phase == Phase.FIGHTING and not bench[side].is_out() and _swap_rest[side] == 0
		and fighter.can_act() and fighter.y <= 0.0 and not fighter.is_undead())


## Whether every pet on this side is beaten.
func side_is_out(side: int) -> bool:
	return pets[side].is_out() and (bench[side] == null or bench[side].is_out())


## How much of its life this side has left, from 0 to 1.
func side_share(side: int) -> float:
	var life := pets[side].life
	var full := pets[side].pet.life
	if bench[side]:
		life += bench[side].life
		full += bench[side].pet.life
	return life / full


func start_round() -> void:
	round_number += 1
	phase = Phase.INTRO
	_phase_frames = INTRO_FRAMES
	frames_left = round_frames()
	freeze = 0
	tosses.clear()
	traps.clear()
	_hits.clear()
	surprise = null
	_random.seed = surprise_seed + round_number * 7919
	_until_surprise = _random.randi_range(Surprise.PAUSE.x, Surprise.PAUSE.y)
	var middle := (Fighter.YARD + Fighter.BODY) / 2.0
	var offset := (START_GAP + Fighter.BODY) / 2.0
	pets[0].start_round(middle - offset, 1)
	pets[1].start_round(middle + offset, -1)
	for side in 2:
		if bench[side]:
			bench[side].start_round(pets[side].x, pets[side].facing)
		_swap_wanted[side] = 0
		_swap_rest[side] = 0
		_down[side] = 0
	round_started.emit(round_number)


func seconds_left() -> int:
	return ceili(frames_left / 60.0)


func step(left: FightInput, right: FightInput) -> void:
	_play_frame(left, right)
	for pet in pets:
		pet.settle()
	if is_tag():
		for pet in bench:
			pet.settle()
	for toss in tosses:
		toss.x = rounded(toss.x)
		toss.y = rounded(toss.y)
		toss.from_y = rounded(toss.from_y)
		toss.rise = rounded(toss.rise)


## See Fighter.settle.
static func rounded(value: float) -> float:
	return roundf(value * 65536.0) / 65536.0


## Sums up the whole fight in one number. Two devices that play the same fight
## get the same one.
func digest() -> int:
	var facts := [phase, _phase_frames, frames_left, freeze, wins, round_number, tosses.size(), traps.size(), _until_surprise]
	for pet in pets:
		facts.append_array([pet.x, pet.y, pet.life, pet.meter, pet.state, pet.frames, pet.tosses_left, pet.facing, pet.fuse, pet.last_breath, pet.glue_frames])
	for toss in tosses:
		facts.append_array([toss.x, toss.y])
	if is_tag():
		for pet in bench:
			facts.append_array([pet.pet.name, pet.life, pet.meter])
	return hash(facts) & 0xffffffff


func _play_frame(left: FightInput, right: FightInput) -> void:
	match phase:
		Phase.INTRO:
			_phase_frames -= 1
			if _phase_frames <= 0:
				phase = Phase.FIGHTING
		Phase.FIGHTING:
			_fight(left, right)
		Phase.DIZZY:
			_wait_for_finisher(left if last_winner == 0 else right)
		Phase.FINISHER:
			_phase_frames -= 1
			if _phase_frames <= 0:
				_finish_round()
		Phase.ROUND_OVER:
			_phase_frames -= 1
			_step_pets(FightInput.new(), FightInput.new())
			if _phase_frames <= 0:
				if wins.max() >= rounds_to_win:
					phase = Phase.MATCH_OVER
					match_ended.emit(wins.find(wins.max()))
				else:
					start_round()


func _fight(left: FightInput, right: FightInput) -> void:
	has_guarded[0] = has_guarded[0] or left.guard
	has_guarded[1] = has_guarded[1] or right.guard
	pets[0].listen(left)
	pets[1].listen(right)
	for side in 2:
		if (left if side == 0 else right).swap:
			_swap_wanted[side] = Fighter.EARLY_PRESS_FRAMES + 1
	if freeze > 0:
		freeze -= 1
		return
	if is_practice:
		_keep_practising()
	else:
		frames_left -= 1
	if is_tag():
		_step_tag()
	_step_pets(left, right)
	_step_tosses()
	_step_traps()
	if has_surprises:
		_step_surprise()
	_apply_hits()
	if side_is_out(0) or side_is_out(1) or frames_left <= 0:
		_end_round()


func _step_tag() -> void:
	for side in 2:
		var waiting := bench[side]
		if waiting.life > 0.0:
			waiting.life = minf(waiting.pet.life, waiting.life + BENCH_HEAL / 60.0)
		_swap_rest[side] = maxi(0, _swap_rest[side] - 1)
		if pets[side].is_out():
			if not waiting.is_out():
				_down[side] += 1
				if _down[side] >= DOWN_FRAMES:
					_swap(side)
		elif _swap_wanted[side] > 0:
			_swap_wanted[side] -= 1
			if can_swap(side):
				_swap(side)


## The partner steps in where the other pet stood. What that one had thrown or
## left behind leaves with it.
func _swap(side: int) -> void:
	var leaving := pets[side]
	var coming := bench[side]
	coming.step_in(leaving)
	coming.safe_frames = SWAP_SAFE
	pets[side] = coming
	bench[side] = leaving
	tosses = tosses.filter(func(toss: Toss) -> bool: return toss.owner != leaving)
	traps = traps.filter(func(trap: Trap) -> bool: return trap.owner != leaving)
	_swap_wanted[side] = 0
	_swap_rest[side] = SWAP_REST
	_down[side] = 0
	_keep_apart()
	swapped.emit(side)


func _keep_practising() -> void:
	for pet in pets:
		pet.life = minf(pet.pet.life, maxf(pet.life, pet.pet.life * 0.3) + 0.25)
		if pet.state == Fighter.State.KNOCKED_OUT:
			pet.state = Fighter.State.READY


## How far the pause before a round has run, from 0 to 1.
func intro_share() -> float:
	return 1.0 - float(_phase_frames) / INTRO_FRAMES if phase == Phase.INTRO else 1.0


## Frames until this phase is over, for the ones that last a fixed time.
func phase_frames_left() -> int:
	return _phase_frames


## How far the finisher has played, from 0 to 1.
func finisher_share() -> float:
	return 1.0 - float(_phase_frames) / FINISHER_FRAMES if phase == Phase.FINISHER else 0.0


## The loser sways on the spot. Any attack from close by starts a
## finisher, and the button decides which one.
func _wait_for_finisher(input: FightInput) -> void:
	var winner := pets[last_winner]
	var loser := pets[1 - last_winner]
	_phase_frames -= 1
	freeze = 0
	var attacks := input.quick or input.heavy or input.special or input.big_move or input.toss
	var walk := FightInput.new()
	walk.move = input.move
	winner.step(walk, loser, self)
	loser.y = maxf(0.0, loser.y - 1.2)
	_keep_apart()
	if attacks and _phase_frames < DIZZY_FRAMES - DIZZY_DEAF and winner.can_act() and winner.gap_to(loser) <= FINISHER_REACH:
		phase = Phase.FINISHER
		_phase_frames = FINISHER_FRAMES
		winner.speed = 0.0
		winner.state = Fighter.State.READY
		finisher = _pick_finisher(input)
		finished_by = last_winner
		finisher_started.emit(last_winner)
	elif _phase_frames <= 0:
		_finish_round()


## Each kind of button has a finisher of its own. See FINISHER_BUTTONS.
func _pick_finisher(input: FightInput) -> int:
	var which := 2 if input.special or input.big_move or input.toss else 1 if input.heavy else 0
	return which % maxi(1, pets[last_winner].pet.finishers.size())


func _step_pets(left: FightInput, right: FightInput) -> void:
	pets[0].step(left, pets[1], self)
	pets[1].step(right, pets[0], self)
	_keep_apart()


## Pets on the ground cannot stand inside each other.
func _keep_apart() -> void:
	var a := pets[0]
	var b := pets[1]
	if absf(a.y - b.y) >= Fighter.CLEAR_HEIGHT or a.is_ghostly() or b.is_ghostly():
		return
	var overlap := Fighter.BODY - absf(b.x - a.x)
	if overlap <= 0.0:
		return
	var direction := signf(b.x - a.x)
	if direction == 0.0:
		direction = a.facing
	var low := Fighter.BODY / 2.0
	var high := Fighter.YARD + Fighter.BODY / 2.0
	a.x = clampf(a.x - direction * overlap / 2.0, low, high)
	b.x = clampf(a.x + direction * Fighter.BODY, low, high)
	a.x = clampf(b.x - direction * Fighter.BODY, low, high)


## Throws every shot in the move.
func throw(owner: Fighter, move: MoveData) -> void:
	var shots := owner.stash if move.uses_stash else move.shots
	for i in shots:
		var toss := Toss.new()
		toss.owner = owner
		toss.move = move
		toss.direction = owner.facing
		toss.slices_left = 1 if move.slices else 0
		toss.number = owner.throws
		owner.throws += 1
		var trail := 0.0 if move.spread > 0.0 and not move.has_wings else i * 7.0
		toss.x = owner.x + owner.facing * (Fighter.BODY / 2.0 - trail)
		toss.y = owner.y + TOSS_HEIGHT
		toss.from_y = toss.y
		toss.rise = (i - (shots - 1) / 2.0) * move.spread
		# Thrown from a hop, it drops towards the ground.
		if owner.y > 2.0:
			toss.rise -= 0.45
		elif move.path == MoveData.Path.ARC:
			toss.rise = 0.62
		tosses.append(toss)


func _step_tosses() -> void:
	for toss in tosses:
		_fly(toss)
		var foe := pets[1] if toss.owner == pets[0] else pets[0]
		var touches := absf(foe.x - toss.x) < TOSS_REACH and toss.y > foe.y + CLEARANCE and toss.y < foe.y + Fighter.TALL and not foe.is_ghostly()
		if touches and _is_mirrored(toss, foe):
			toss.owner = foe
			toss.direction *= -1
			happened.emit("mirrored", foe, toss.move)
		elif touches and not toss.has_hit:
			toss.has_hit = true
			toss.spent = toss.move.path != MoveData.Path.RETURN
			connect_hit(toss.owner, foe, toss.move, toss.direction)
		elif toss.y < 0.0:
			toss.spent = true
			if toss.move.lingers > 0.0:
				add_trap(toss.owner, toss.move, toss.x)
			toss_landed.emit(toss)
		elif toss.x < -20.0 or toss.x > Fighter.YARD + Fighter.BODY + 20.0:
			toss.spent = true
	# Tosses that meet in the air knock each other down.
	for a in tosses:
		for b in tosses:
			if a.spent or b.spent or a.owner != pets[0] or b.owner != pets[1]:
				continue
			if absf(a.x - b.x) < 4.0 and absf(a.y - b.y) < 5.0:
				for toss: Toss in [a, b]:
					toss.spent = toss.slices_left <= 0
					toss.slices_left -= 1
				tosses_clashed.emit((a.x + b.x) / 2.0, a.y)
	tosses = tosses.filter(func(toss: Toss) -> bool: return not toss.spent)


## A boomerang turns round by itself, so it can't be sent back.
func _is_mirrored(toss: Toss, foe: Fighter) -> bool:
	return (
		foe.pet.specialty == PetData.Specialty.MIRROR_HIDE
		and foe.state == Fighter.State.GUARD
		and toss.move.path != MoveData.Path.RETURN
	)


func _fly(toss: Toss) -> void:
	toss.age += 1
	var pace := toss.move.flight_speed
	match toss.move.path:
		MoveData.Path.ARC:
			toss.rise -= GRAVITY
		MoveData.Path.SKIM:
			toss.y = move_toward(toss.y, 5.5, 0.6)
		MoveData.Path.DRIFT:
			toss.from_y += toss.rise
			toss.y = toss.from_y + 4.0 * sin(toss.age * 0.2)
		MoveData.Path.RETURN:
			if toss.age == RETURN_FRAMES:
				toss.direction *= -1
				toss.has_hit = false
			pace *= clampf(absf(toss.age - RETURN_FRAMES) / 14.0, 0.1, 1.0)
			if toss.age > RETURN_FRAMES and (toss.owner.x - toss.x) * toss.direction <= 0.0:
				toss.spent = true
		MoveData.Path.FLOAT:
			pace *= clampf(1.0 - toss.age / 50.0, 0.12, 1.0)
			if toss.age > FLOAT_FRAMES:
				toss.spent = true
				toss_landed.emit(toss)
	toss.x += toss.direction * pace
	if toss.move.path != MoveData.Path.DRIFT:
		toss.y += toss.rise


## Puts something on the ground. A pet can have one of each kind out.
func add_trap(owner: Fighter, move: MoveData, at: float) -> void:
	traps = traps.filter(func(old: Trap) -> bool: return old.owner != owner or old.move != move)
	var trap := Trap.new()
	trap.owner = owner
	trap.move = move
	trap.x = clampf(at, 0.0, Fighter.YARD + Fighter.BODY)
	traps.append(trap)


## Blows away whatever flies towards `who` from in front.
func clear_air(who: Fighter, reach: float) -> void:
	for toss in tosses:
		var ahead := (toss.x - who.x) * who.facing
		if toss.owner != who and ahead > -Fighter.BODY and ahead < reach:
			toss.spent = true
			toss_landed.emit(toss)
	tosses = tosses.filter(func(toss: Toss) -> bool: return not toss.spent)


func _step_traps() -> void:
	for trap in traps:
		trap.age += 1
		var foe := pets[1] if trap.owner == pets[0] else pets[0]
		var reach := CLOUD_REACH if trap.move.is_cloud else TRAP_REACH
		if trap.age > TRAP_DELAY and absf(foe.x - trap.x) < reach and foe.y < CLEARANCE:
			if trap.move.is_cloud:
				foe.poison_frames = maxi(foe.poison_frames, 60)
			else:
				trap.spent = true
				connect_hit(trap.owner, foe, trap.move)
		if trap.age > trap.move.lingers * 60.0:
			trap.spent = true
	traps = traps.filter(func(trap: Trap) -> bool: return not trap.spent)


func _step_surprise() -> void:
	if surprise == null:
		_until_surprise -= 1
		if _until_surprise <= 0:
			surprise = Surprise.new()
			surprise.kind = [Surprise.Kind.DROP, Surprise.Kind.DROP, Surprise.Kind.TREAT, Surprise.Kind.TREAT, Surprise.Kind.GUST][_random.randi_range(0, 4)]
			surprise.x = _random.randi_range(25, int(Fighter.YARD + Fighter.BODY) - 25)
			if surprise.kind == Surprise.Kind.DROP:
				# Somewhere close to one of the pets.
				surprise.x = clampf(roundf(pets[_random.randi_range(0, 1)].x) + _random.randi_range(-8, 8), 12.0, Fighter.YARD + Fighter.BODY - 12.0)
			surprise.direction = 1 if _random.randi_range(0, 1) else -1
			surprise_started.emit(surprise)
		return
	var reached := surprise.step(pets)
	match surprise.kind:
		Surprise.Kind.DROP:
			for pet in reached:
				var away := 1 if pet.x >= surprise.x else -1
				var result := pet.bump(Surprise.DROP_DAMAGE, Surprise.DROP_STUN, away)
				if result:
					freeze = maxi(freeze, 5)
					happened.emit(result, pet, null)
		Surprise.Kind.TREAT:
			for pet in reached:
				pet.eat(Surprise.TREAT_HEAL)
				happened.emit("treat", pet, null)
		Surprise.Kind.GUST:
			for pet in reached:
				pet.x = clampf(pet.x + surprise.direction * Surprise.GUST_PUSH, Fighter.BODY / 2.0, Fighter.YARD + Fighter.BODY / 2.0)
	if surprise.is_over:
		surprise = null
		_until_surprise = _random.randi_range(Surprise.PAUSE.x, Surprise.PAUSE.y)


## Hits are applied after both pets have moved, so two that land on the same
## frame trade fairly.
func connect_hit(attacker: Fighter, target: Fighter, move: MoveData, direction := 0) -> void:
	_hits.append({
		"attacker": attacker,
		"target": target,
		"move": move,
		"direction": direction if direction != 0 else attacker.facing,
	})


func _apply_hits() -> void:
	for hit in _hits:
		var target: Fighter = hit.target
		var move: MoveData = hit.move
		var was_lit: bool = hit.attacker.is_lit()
		var result := target.take_hit(hit.attacker, move, hit.direction)
		if result == "":
			continue
		if result == "blocked":
			freeze = maxi(freeze, 3)
		elif result == "reborn":
			freeze = 14
			tosses.clear()
			hit.attacker.shove(signf(hit.attacker.x - target.x) * REBORN_PUSH)
		else:
			freeze = maxi(freeze, clampi(roundi(move.damage * 0.6), 4, 12))
		happened.emit(result, target, move)
		if was_lit and not hit.attacker.is_lit():
			happened.emit("boom", target, move)
	_hits.clear()


func report(what: String, who: Fighter) -> void:
	happened.emit(what, who, who.move)


func _end_round() -> void:
	# Whoever outlasts the other after dying gets to call it a win.
	for i in 2:
		if pets[i].is_undead() and side_is_out(1 - i):
			pets[i].life = 1.0
		pets[i].last_breath = 0
	# A side that is still in it doesn't finish with a pet on the floor.
	for i in 2:
		if is_tag() and pets[i].is_out() and not bench[i].is_out():
			_swap(i)
	var left := side_share(0)
	var right := side_share(1)
	last_winner = -1
	if not is_equal_approx(left, right):
		last_winner = 0 if left > right else 1
	tosses.clear()
	traps.clear()
	surprise = null
	if last_winner >= 0 and wins[last_winner] + 1 >= rounds_to_win and side_is_out(1 - last_winner):
		phase = Phase.DIZZY
		_phase_frames = DIZZY_FRAMES
		pets[1 - last_winner].state = Fighter.State.DIZZY
		dizzy.emit(1 - last_winner)
	else:
		_finish_round()


## For players who have seen enough of the winner. Only for a fight on one
## device, or the others would still be watching.
func hurry() -> void:
	if phase == Phase.ROUND_OVER and wins.max() >= rounds_to_win and _phase_frames < ROUND_OVER_FRAMES - HURRY_FRAMES:
		_phase_frames = 1


func _finish_round() -> void:
	if last_winner >= 0:
		wins[last_winner] += 1
		if side_share(last_winner) >= 1.0:
			flawless[last_winner] += 1
		pets[last_winner].state = Fighter.State.WON
		pets[last_winner].y = 0.0
		if pets[1 - last_winner].state == Fighter.State.DIZZY:
			pets[1 - last_winner].state = Fighter.State.KNOCKED_OUT
	phase = Phase.ROUND_OVER
	_phase_frames = ROUND_OVER_FRAMES
	round_ended.emit(last_winner)
