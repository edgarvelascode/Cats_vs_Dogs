class_name HitSounds
extends RefCounted
## What a hit sounds like: three takes each for light, heavy and huge ones, with
## claws or teeth on top.

const LIGHT: Array[AudioStream] = [
	preload("res://sounds/hit_light.wav"), preload("res://sounds/hit_light_2.wav"), preload("res://sounds/hit_light_3.wav")]
const HEAVY: Array[AudioStream] = [
	preload("res://sounds/hit_heavy.wav"), preload("res://sounds/hit_heavy_2.wav"), preload("res://sounds/hit_heavy_3.wav")]
const HUGE: Array[AudioStream] = [
	preload("res://sounds/hit_huge.wav"), preload("res://sounds/hit_huge_2.wav"), preload("res://sounds/hit_huge_3.wav")]
const CLAW: AudioStream = preload("res://sounds/claw.wav")
const TEETH: AudioStream = preload("res://sounds/bite.wav")
## Damage from which a hit is no longer light, and from which it is huge.
const HEAVY_FROM := 9.0
const HUGE_FROM := 21.0

static var _last: AudioStream


static func play(move: MoveData, is_knockout: bool) -> void:
	var takes := HUGE if is_knockout or move.damage >= HUGE_FROM else HEAVY if move.damage >= HEAVY_FROM else LIGHT
	# Never the same one twice in a row.
	_last = takes.filter(func(take: AudioStream) -> bool: return take != _last).pick_random()
	Sound.play(_last, randf_range(0.93, 1.08))
	match move.motion:
		MoveData.Motion.SWIPE, MoveData.Motion.POUNCE, MoveData.Motion.WHIRL, MoveData.Motion.SPIKES:
			Sound.play(CLAW, randf_range(0.9, 1.15))
		MoveData.Motion.BITE, MoveData.Motion.CHOMP:
			Sound.play(TEETH, randf_range(0.9, 1.1))
