class_name ComputerPlayer
extends RefCounted
## Plays one pet. It presses the same buttons a person can, and sees attacks
## only after a reaction delay.

## `level` can also lie between two of these, for a tournament that gets a
## little harder with each fight.
enum Level { EASY, NORMAL, HARD }

# Each list below holds one value for each level.
## Frames before it notices an attack.
const REACTION: Array[float] = [28, 17, 10]
## How often it answers an attack it has noticed.
const ALERTNESS: Array[float] = [0.15, 0.48, 0.65]
## How often it sees through a rival that does one Quick or Heavy after another.
const WARINESS: Array[float] = [0.15, 0.66, 0.78]
## Longest wait between two decisions, in frames.
const PAUSE: Array[float] = [56, 28, 15]
## How often a decision is to attack instead of wandering about.
const BOLDNESS: Array[float] = [0.5, 0.75, 0.9]
## How often it uses a full meter when the rival is close enough.
const BIG_MOVES: Array[float] = [0.1, 0.35, 0.6]
## Frames it goes after a rival who keeps throwing things from far away.
const HUNT_FRAMES := 720
## Rest after landing a hit, so the rival can get away or hit back.
const MERCY: Array[float] = [60, 24, 6]
## A rival who has started this many Quicks, Heavies and hops lately, without a
## break, is storming. The computer then stops being polite about it.
const STORM := 2.6
## How often it then strikes first, for each frame in which it could.
const NERVE: Array[float] = [0.0, 0.07, 0.09]

var level: float

var _me: Fighter
var _foe: Fighter
var _side := 0
var _fight: Fight
var _random := RandomNumberGenerator.new()
var _pause := 0
var _guard_frames := 0
var _seen_frames := 0
var _answered := false
var _walk := 0.0
## Counts down through the two quick pushes that make a dash.
var _dash := 0
var _dizzy_wait := 0
## How many of the rival's Quicks and Heavies in a row it has thought about.
var _quicks_seen := 0
var _heavies_seen := 0
var _punishes := false
## The Quicks, Heavies and hops the rival started lately, which it forgets again.
var _storm := 0.0
var _foe_was: Fighter.State
var _last_threat := ""
## Whether it has seen through this storm.
var _braces := false
## About to hit a rival who is open for a moment.
var _catches := false
var _was_stunned := false
## Keeps its guard up until the rival has landed.
var _guards_hop := false
## Tosses it has seen lately, which it forgets again, and the frames left of
## going after whoever threw them.
var _throws_seen := 0
var _grudge := 0.0
var _hunt := 0
## The surprise it last thought about, and whether it noticed.
var _surprise: Surprise
var _notices := false


func _init(fight: Fight, side: int, difficulty: float, seed_value := 0) -> void:
	_fight = fight
	_side = side
	_me = fight.pets[side]
	_foe = fight.pets[1 - side]
	level = difficulty
	if seed_value:
		_random.seed = seed_value


func read() -> FightInput:
	var input := FightInput.new()
	_look_again()
	if _fight.phase == Fight.Phase.DIZZY and _fight.pets[_fight.last_winner] == _me:
		_finish_off(input)
	if _fight.phase != Fight.Phase.FIGHTING:
		return input
	_guard_frames -= 1
	_pause -= 1
	if _me.frames_since_hit == 1 and _foe.state == Fighter.State.STUNNED:
		_pause = maxi(_pause, roundi(_at_level(MERCY) * (0.3 if _braces else 1.0)))
		_walk = 0.0
	_expect_quicks()
	_mind_storm()
	_mind_throws()
	input.guard = _guard_frames > 0
	if _punishes and _me.can_act() and _foe.is_breathless():
		_guard_frames = 0
		input.guard = false
		input.heavy = _me.gap_to(_foe) <= _me.heavy.reach
		input.move = _me.facing
		return input
	if _hunt > 0 and _corner(input):
		return input
	if _braces and _strike_first(input):
		return input
	_react(input)
	if not _me.can_act() or input.guard or input.hop or input.quick:
		return input
	if _pause <= 0:
		var longest := roundi(_at_level(PAUSE))
		_pause = _random.randi_range(longest / 2, longest)
		_choose(input)
	if not input.special:
		input.move = _walk
		_mind_traps(input)
		_mind_surprise(input)
	if _dash > 0:
		_dash -= 1
		input.move = _me.facing if _dash % 2 == 1 else 0
	return input


## In a tag team, either pet may have changed. What it saw of the old one no
## longer counts.
func _look_again() -> void:
	if _me == _fight.pets[_side] and _foe == _fight.pets[1 - _side]:
		return
	_me = _fight.pets[_side]
	_foe = _fight.pets[1 - _side]
	_punishes = false
	_quicks_seen = 0
	_heavies_seen = 0
	_throws_seen = _foe.throws
	_grudge = 0.0
	_hunt = 0
	_storm = 0.0
	_braces = false
	_guards_hop = false
	_catches = false
	_last_threat = ""
	_seen_frames = 0
	_answered = false
	_dash = 0


## A tired pet makes room for a partner that is in better shape.
func _wants_to_swap() -> bool:
	if not _fight.can_swap(_side):
		return false
	var partner := _fight.bench[_side]
	var mine := _me.life / _me.pet.life
	return mine < 0.45 and partner.life / partner.pet.life > mine + 0.2 and _random.randf() < _at_level(BOLDNESS) * 0.5


## Walks up to a dizzy rival and does the finisher.
func _finish_off(input: FightInput) -> void:
	if _me.gap_to(_foe) > Fight.FINISHER_REACH - 12.0:
		input.move = _me.facing
	else:
		_dizzy_wait += 1
		if _dizzy_wait > 25:
			input.set(Fight.FINISHER_BUTTONS[_random.randi() % 3], true)


## From the third Quick in a row on, it may keep its guard up, and then hit back
## while the rival is out of breath.
func _expect_quicks() -> void:
	if _foe.is_breathless():
		return
	if _foe.quicks < _quicks_seen or _foe.heavies < _heavies_seen:
		_punishes = false
	if _foe.quicks > _quicks_seen and _foe.quicks >= 2 and _random.randf() < _at_level(WARINESS):
		_guard_frames = 34
		_punishes = true
	# No guard helps against a Heavy, but the end of the third is worth waiting for.
	if _foe.heavies > _heavies_seen and _foe.heavies >= 2 and _random.randf() < _at_level(WARINESS):
		_punishes = true
	_quicks_seen = _foe.quicks
	_heavies_seen = _foe.heavies


## Whoever attacks without a break can be seen through. It takes a few attacks,
## and the computer calms down again once the rival does.
func _mind_storm() -> void:
	_storm = maxf(0.0, _storm - 1.0 / 75.0)
	var is_new := _foe.state != _foe_was
	var was_hit := _was_stunned and _me.state != Fighter.State.STUNNED
	_was_stunned = _me.state == Fighter.State.STUNNED
	_foe_was = _foe.state
	if _guards_hop:
		_guards_hop = _foe.state == Fighter.State.HOP
		_guard_frames = 8
		# On its way down, a hopper can't do anything about a well-timed Quick.
		var quick := _me.pet.quick
		if _braces and _foe.climb() < 0.0 and _foe.y + _foe.climb() * quick.windup < 2.0:
			_guards_hop = false
			_catches = _me.gap_to(_foe) < quick.reach and _random.randf() < _at_level(WARINESS)
	# The next blow is on its way. Against a slow one a Quick is right, against a
	# fast one Guard, so it has to guess.
	elif _braces and was_hit and _me.gap_to(_foe) < _me.pet.quick.reach:
		if _random.randf() < _at_level(WARINESS):
			_catches = _random.randf() < 0.35
			_guard_frames = 0 if _catches else 16
	elif is_new:
		_catches = false
	if is_new and _me.gap_to(_foe) < 24.0:
		var is_attack := _foe.state == Fighter.State.WINDUP and _foe.move.kind in [MoveData.Kind.STRIKE, MoveData.Kind.LUNGE]
		if is_attack or _foe.state == Fighter.State.HOP:
			_storm = minf(_storm + 1.0, STORM + 1.5)
			if _storm > STORM and not _braces:
				_braces = _random.randf() < _at_level(WARINESS)
	if _storm < 1.0:
		_braces = false


## In a storm, a Quick of its own gets in before the next blow.
func _strike_first(input: FightInput) -> bool:
	if not _me.can_act() or _foe.state == Fighter.State.GUARD or _foe.state == Fighter.State.HOP and not _catches:
		return false
	if _me.gap_to(_foe) > _me.pet.quick.reach or _me.quicks >= Fighter.QUICKS_IN_A_ROW - 1:
		return false
	if not _catches and (_pause > 0 or _random.randf() > _at_level(NERVE)):
		return false
	_catches = false
	_guard_frames = 0
	input.quick = true
	input.move = _me.facing
	return true


## A rival who throws one thing after another from far away gets a visit.
func _mind_throws() -> void:
	_hunt -= 1
	_grudge = maxf(0.0, _grudge - 1.0 / 400.0)
	if _foe.throws > _throws_seen and _me.gap_to(_foe) > 16.0:
		_grudge += 1.0
		if _grudge > 1.1 and _random.randf() < _at_level(WARINESS):
			_hunt = HUNT_FRAMES
			_pause = mini(_pause, 4)
	_throws_seen = _foe.throws


## Gets close to the thrower behind its guard, and strikes when a Quick has just
## bounced off. Returns whether it is busy with that.
func _corner(input: FightInput) -> bool:
	var gap := _me.gap_to(_foe)
	if not _me.can_act() and _me.state != Fighter.State.GUARD or gap > 17.0:
		return false
	if _foe.state == Fighter.State.RECOVER and _foe.frames > 9:
		input.heavy = gap <= _me.heavy.reach and _foe.frames > _me.heavy.windup - 4
		input.quick = not input.heavy and gap <= _me.pet.quick.reach
		input.move = _me.facing
		_guard_frames = 0
		return true
	if _guard_frames <= 0 and _pause <= 0 and _random.randf() < _at_level(ALERTNESS):
		_guard_frames = _random.randi_range(10, 26)
		_pause = _guard_frames + _random.randi_range(6, 16)
		_walk = _me.facing
	return false


## Answers an attack once it has been visible for long enough.
func _react(input: FightInput) -> void:
	var gap := _me.gap_to(_foe)
	var threat := ""
	if _foe.state == Fighter.State.WINDUP or _foe.state == Fighter.State.LUNGE:
		if _foe.move.kind != MoveData.Kind.TOSS and gap <= _foe.move.reach + 4.0:
			threat = "heavy" if _foe.move.breaks_guard else "attack"
	if _foe.state == Fighter.State.HOP and gap < 20.0 and _foe.climb() < 0.6 and absf(_foe.speed) > 0.3:
		threat = "hop"
	for toss in _fight.tosses:
		if toss.owner == _foe and absf(toss.x - _me.x) < 34.0:
			threat = "toss"
	if threat == "":
		_seen_frames = 0
		_answered = false
		_last_threat = ""
		return
	# A hop that ends in a Heavy is something new.
	if threat != _last_threat:
		_seen_frames = 0
		_answered = false
	_last_threat = threat
	_seen_frames += 1
	if _answered or _seen_frames < _at_level(REACTION) * (0.6 if _braces else 1.0):
		return
	_answered = true
	# Once it knows what to expect, it is ready for it.
	var is_ready := _hunt > 0 and threat == "toss" and _random.randf() < 0.5
	if not is_ready and _random.randf() > _at_level(WARINESS if _braces else ALERTNESS):
		return
	match threat:
		"toss":
			if _hunt > 0 or _random.randf() < 0.5:
				input.hop = true
				if _hunt > 0:
					input.move = _me.facing # Over it, and closer.
			else:
				_guard_frames = 24
		"heavy":
			_guard_frames = 0
			if _foe.pet.specialty == PetData.Specialty.STUBBORN:
				input.hop = true # A Quick can't stop it.
			elif gap <= _me.pet.quick.reach:
				input.quick = true
			else:
				_walk = -_me.facing
				_pause = 20
		"attack":
			_guard_frames = 24
		"hop":
			# Waits for it to come down, and then it is out of tricks.
			_guards_hop = true
			_guard_frames = 8
			_punishes = true
	input.guard = _guard_frames > 0


func _choose(input: FightInput) -> void:
	var pet := _me.pet
	var gap := _me.gap_to(_foe)
	var toward := float(_me.facing)
	if _wants_to_swap():
		input.swap = true
		return
	if _hunt > 0 and gap > 14.0:
		_walk = toward
		_pause = mini(_pause, 12)
		if gap > 24.0 and not _fight.tosses.any(func(toss: Fight.Toss) -> bool: return toss.owner == _foe):
			_dash = 4
		return
	_walk = toward if gap > pet.quick.reach - 1.0 else 0.0
	if _random.randf() > _at_level(BOLDNESS):
		_walk = [toward, 0.0, -toward][_random.randi_range(0, 2)]
		return

	if _me.has_big_move() and gap < pet.big_move.reach and _random.randf() < _at_level(BIG_MOVES):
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
	if gap > _me.heavy.reach:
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
			if _random.randf() < _at_level(ALERTNESS) * 0.5:
				input.hop = true


## Steps out from under a falling thing, and goes for a treat.
func _mind_surprise(input: FightInput) -> void:
	var now := _fight.surprise
	if now != _surprise:
		_surprise = now
		_notices = _random.randf() < _at_level(ALERTNESS) + 0.15
	if now == null or not _notices or now.kind == Surprise.Kind.GUST:
		return
	var way := signf(now.x - _me.x)
	if now.kind == Surprise.Kind.TREAT:
		if _me.life < _me.pet.life * 0.85 and absf(now.x - _me.x) > 4.0:
			input.move = way
	elif now.age > _at_level(REACTION) and absf(now.x - _me.x) < Surprise.DROP_REACH + 3.0:
		input.move = -way if way else 1.0


func _at_level(values: Array[float]) -> float:
	var below := clampi(floori(level), 0, values.size() - 2)
	return lerpf(values[below], values[below + 1], level - below)
