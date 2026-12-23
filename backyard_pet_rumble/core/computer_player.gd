class_name ComputerPlayer
extends RefCounted
## Plays one pet. It presses the same buttons a person can, and sees attacks
## only after a reaction delay.

enum Level { EASY, NORMAL, HARD }

## Frames before it notices an attack.
const REACTION := { Level.EASY: 28, Level.NORMAL: 17, Level.HARD: 10 }
## How often it answers an attack it has noticed.
const ALERTNESS := { Level.EASY: 0.15, Level.NORMAL: 0.4, Level.HARD: 0.65 }
## Longest wait between two decisions, in frames.
const PAUSE := { Level.EASY: 56, Level.NORMAL: 28, Level.HARD: 15 }
## How often a decision is to attack instead of wandering about.
const BOLDNESS := { Level.EASY: 0.5, Level.NORMAL: 0.75, Level.HARD: 0.9 }
## How often it uses a full meter when the rival is close enough.
const BIG_MOVES := { Level.EASY: 0.1, Level.NORMAL: 0.35, Level.HARD: 0.6 }
## Rest after landing a hit, so the rival can get away or hit back.
const MERCY := { Level.EASY: 60, Level.NORMAL: 24, Level.HARD: 6 }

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
	if _me.frames_since_hit == 1 and _foe.state == Fighter.State.STUNNED:
		_pause = maxi(_pause, MERCY[level])
		_walk = 0.0
	input.guard = _guard_frames > 0
	_react(input)
	if not _me.can_act() or input.guard or input.hop or input.quick:
		return input
	if _pause <= 0:
		_pause = _random.randi_range(PAUSE[level] / 2, PAUSE[level])
		_choose(input)
	if not input.special:
		input.move = _walk
		_mind_traps(input)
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
	if _random.randf() > BOLDNESS[level]:
		_walk = [toward, 0.0, -toward][_random.randi_range(0, 2)]
		return

	if _me.has_big_move() and gap < pet.big_move.reach and _random.randf() < BIG_MOVES[level]:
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
	if pet.specialty == PetData.Specialty.SWING and _random.randf() < 0.15:
		input.hop = true
		_walk = toward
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
	if not _me.can_use(special, _foe):
		return false
	match special.kind:
		MoveData.Kind.COPY:
			return _suits(_foe.last_special, gap)
		MoveData.Kind.TOSS when special.uses_stash:
			return gap > 8.0 and _me.stash >= 2
	return _suits(special, gap)


func _suits(special: MoveData, gap: float) -> bool:
	match special.kind:
		MoveData.Kind.TOSS:
			return gap > 14.0
		MoveData.Kind.TRAP:
			return gap > 10.0 and gap < 60.0
		MoveData.Kind.TUCK:
			return _me.life < _me.pet.life * 0.8 and gap > 16.0
	return gap <= special.reach


## Hops over things on the ground, more often at harder levels.
func _mind_traps(input: FightInput) -> void:
	for trap in _fight.traps:
		var ahead := (trap.x - _me.x) * _walk
		if trap.owner == _foe and not trap.move.is_cloud and ahead > 10.0 and ahead < 14.0:
			if _random.randf() < ALERTNESS[level] * 0.5:
				input.hop = true
