class_name Fight
extends RefCounted
## A best-of-three match between two pets, advanced one frame at a time.

## Something worth showing or hearing. `who` is the pet it happened to.
signal happened(what: String, who: Fighter, move: MoveData)
signal tosses_clashed(x: float, y: float)
signal round_started(number: int)
## `winner` is 0 or 1, or -1 for a draw.
signal round_ended(winner: int)
signal match_ended(winner: int)

enum Phase { INTRO, FIGHTING, ROUND_OVER, MATCH_OVER }

const ROUND_SECONDS := 60
const ROUNDS_TO_WIN := 2
const INTRO_FRAMES := 100
const ROUND_OVER_FRAMES := 170
const START_GAP := 40.0
const TOSS_HEIGHT := 11.0
## How close to the middle of a pet a toss has to be to hit it.
const TOSS_REACH := 8.5
## How far a pet's tucked paws can dip into a toss without being hit.
const CLEARANCE := 3.0


class Toss:
	var owner: Fighter
	var move: MoveData
	var x := 0.0
	var y := 0.0
	var fall := 0.0
	var direction := 1
	var spent := false


var pets: Array[Fighter] = []
var tosses: Array[Toss] = []
var wins: Array[int] = [0, 0]
var round_number := 0
var phase := Phase.INTRO
var frames_left := 0
## Both pets freeze for a moment when a hit lands, which gives it weight.
var freeze := 0

var _hits: Array[Dictionary] = []
var _phase_frames := 0


func _init(left: PetData, right: PetData) -> void:
	pets = [Fighter.new(left), Fighter.new(right)]


func start_round() -> void:
	round_number += 1
	phase = Phase.INTRO
	_phase_frames = INTRO_FRAMES
	frames_left = ROUND_SECONDS * 60
	freeze = 0
	tosses.clear()
	_hits.clear()
	var middle := (Fighter.YARD + Fighter.BODY) / 2.0
	var offset := (START_GAP + Fighter.BODY) / 2.0
	pets[0].start_round(middle - offset, 1)
	pets[1].start_round(middle + offset, -1)
	round_started.emit(round_number)


func seconds_left() -> int:
	return ceili(frames_left / 60.0)


func step(left: FightInput, right: FightInput) -> void:
	match phase:
		Phase.INTRO:
			_phase_frames -= 1
			if _phase_frames <= 0:
				phase = Phase.FIGHTING
		Phase.FIGHTING:
			_fight(left, right)
		Phase.ROUND_OVER:
			_phase_frames -= 1
			_step_pets(FightInput.new(), FightInput.new())
			if _phase_frames <= 0:
				if wins.max() >= ROUNDS_TO_WIN:
					phase = Phase.MATCH_OVER
					match_ended.emit(wins.find(wins.max()))
				else:
					start_round()


func _fight(left: FightInput, right: FightInput) -> void:
	pets[0].listen(left)
	pets[1].listen(right)
	if freeze > 0:
		freeze -= 1
		return
	frames_left -= 1
	_step_pets(left, right)
	_step_tosses()
	_apply_hits()
	if pets[0].life <= 0.0 or pets[1].life <= 0.0 or frames_left <= 0:
		_end_round()


func _step_pets(left: FightInput, right: FightInput) -> void:
	pets[0].step(left, pets[1], self)
	pets[1].step(right, pets[0], self)
	_keep_apart()


## Pets on the ground cannot stand inside each other.
func _keep_apart() -> void:
	var a := pets[0]
	var b := pets[1]
	if absf(a.y - b.y) >= Fighter.CLEAR_HEIGHT:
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


func add_toss(owner: Fighter, move: MoveData) -> void:
	var toss := Toss.new()
	toss.owner = owner
	toss.move = move
	toss.direction = owner.facing
	toss.x = owner.x + owner.facing * Fighter.BODY / 2.0
	toss.y = owner.y + TOSS_HEIGHT
	# Thrown from a hop, it drops towards the ground.
	toss.fall = 0.45 if owner.y > 2.0 else 0.0
	tosses.append(toss)


func _step_tosses() -> void:
	for toss in tosses:
		toss.x += toss.direction * toss.move.flight_speed
		toss.y -= toss.fall
		var foe := pets[1] if toss.owner == pets[0] else pets[0]
		if absf(foe.x - toss.x) < TOSS_REACH and toss.y > foe.y + CLEARANCE and toss.y < foe.y + Fighter.TALL:
			toss.spent = true
			connect_hit(toss.owner, foe, toss.move, toss.direction)
		elif toss.y < 0.0 or toss.x < -20.0 or toss.x > Fighter.YARD + Fighter.BODY + 20.0:
			toss.spent = true
	# Tosses that meet in the air knock each other down.
	for a in tosses:
		for b in tosses:
			if a.owner != b.owner and absf(a.x - b.x) < 4.0 and absf(a.y - b.y) < 5.0:
				a.spent = true
				b.spent = true
				tosses_clashed.emit((a.x + b.x) / 2.0, a.y)
	tosses = tosses.filter(func(toss: Toss) -> bool: return not toss.spent)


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
		var result := target.take_hit(hit.attacker, move, hit.direction)
		if result == "":
			continue
		if result == "blocked":
			freeze = maxi(freeze, 3)
		else:
			freeze = maxi(freeze, clampi(roundi(move.damage * 0.6), 4, 12))
		happened.emit(result, target, move)
	_hits.clear()


func report(what: String, who: Fighter) -> void:
	happened.emit(what, who, who.move)


func _end_round() -> void:
	var left := pets[0].life / pets[0].pet.life
	var right := pets[1].life / pets[1].pet.life
	var winner := -1
	if not is_equal_approx(left, right):
		winner = 0 if left > right else 1
		wins[winner] += 1
		pets[winner].state = Fighter.State.WON
	tosses.clear()
	phase = Phase.ROUND_OVER
	_phase_frames = ROUND_OVER_FRAMES
	round_ended.emit(winner)
