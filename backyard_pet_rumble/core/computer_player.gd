class_name ComputerPlayer
extends RefCounted
## Plays one pet. It presses the same buttons a person can, and sees attacks
## only after a reaction delay.

enum Level { EASY, NORMAL, HARD }

const REACTION := { Level.EASY: 20, Level.NORMAL: 13, Level.HARD: 8 }
const ALERTNESS := { Level.EASY: 0.25, Level.NORMAL: 0.5, Level.HARD: 0.75 }
const PAUSE := { Level.EASY: 34, Level.NORMAL: 18, Level.HARD: 9 }

var level: Level

var _me: Fighter
var _foe: Fighter
var _fight: Fight
var _random := RandomNumberGenerator.new()
var _pause := 0
var _guard_frames := 0
var _seen_frames := 0
var _answered := false
var _walk := 0.0
## Counts down through the two quick pushes that make a dash.
var _dash := 0


func _init(fight: Fight, side: int, difficulty: Level, seed_value := 0) -> void:
	_fight = fight
	_me = fight.pets[side]
	_foe = fight.pets[1 - side]
	level = difficulty
	if seed_value:
		_random.seed = seed_value


func read() -> FightInput:
	var input := FightInput.new()
	if _fight.phase != Fight.Phase.FIGHTING:
		return input
	_guard_frames -= 1
	_pause -= 1
	input.guard = _guard_frames > 0
	_react(input)
	if not _me.can_act() or input.guard or input.hop or input.quick:
		return input
	if _pause <= 0:
		_pause = _random.randi_range(PAUSE[level] / 2, PAUSE[level])
		_choose(input)
	if not input.special:
		input.move = _walk
	if _dash > 0:
		_dash -= 1
		input.move = _me.facing if _dash % 2 == 1 else 0
	return input


## Answers an attack once it has been visible for long enough.
func _react(input: FightInput) -> void:
	var gap := _me.gap_to(_foe)
	var threat := ""
	if _foe.state == Fighter.State.WINDUP or _foe.state == Fighter.State.LUNGE:
		if _foe.move.kind != MoveData.Kind.TOSS and gap <= _foe.move.reach + 4.0:
			threat = "heavy" if _foe.move.breaks_guard else "attack"
	for toss in _fight.tosses:
		if toss.owner == _foe and absf(toss.x - _me.x) < 34.0:
			threat = "toss"
	if threat == "":
		_seen_frames = 0
		_answered = false
		return
	_seen_frames += 1
	if _answered or _seen_frames < REACTION[level]:
		return
	_answered = true
	if _random.randf() > ALERTNESS[level]:
		return
	match threat:
		"toss":
			if _random.randf() < 0.5:
				input.hop = true
			else:
				_guard_frames = 24
		"heavy":
			if _foe.pet.specialty == PetData.Specialty.STUBBORN:
				input.hop = true # A Quick can't stop it.
			elif gap <= _me.pet.quick.reach:
				input.quick = true
			else:
				_walk = -_me.facing
				_pause = 20
		"attack":
			_guard_frames = 24
	input.guard = _guard_frames > 0


func _choose(input: FightInput) -> void:
	var pet := _me.pet
	var gap := _me.gap_to(_foe)
	var toward := float(_me.facing)
	_walk = toward if gap > pet.quick.reach - 1.0 else 0.0

	if _me.has_big_move() and gap < pet.big_move.reach and _random.randf() < 0.5:
		input.big_move = true
		return
	if _is_useful(pet.special_2, gap) and _random.randf() < 0.4:
		input.special = true
		input.move = toward
		return
	if _is_useful(pet.special_1, gap) and _random.randf() < 0.35:
		input.special = true
		return
	if gap > 18.0 and _me.tosses_left > 0 and _random.randf() < 0.3:
		input.toss = true
		return
	if gap > 26.0 and _random.randf() < 0.15:
		_dash = 4
		return
	if gap > pet.heavy.reach:
		# Now and then, back off or hop in instead of walking straight ahead.
		var mood := _random.randf()
		if mood < 0.12:
			_walk = -toward
		elif mood < 0.2:
			input.hop = true
		return

	var heavy_chance := 0.6 if _foe.state == Fighter.State.GUARD else 0.25
	var pick := _random.randf()
	if pick < heavy_chance:
		input.heavy = true
	elif pick < heavy_chance + 0.4 and gap <= pet.quick.reach:
		input.quick = true
	elif pick < 0.88:
		_guard_frames = _random.randi_range(14, 30)
	else:
		_walk = -toward


func _is_useful(special: MoveData, gap: float) -> bool:
	if _me.recharge[special] > 0:
		return false
	if special.kind == MoveData.Kind.TOSS:
		return gap > 14.0
	return gap <= special.reach
