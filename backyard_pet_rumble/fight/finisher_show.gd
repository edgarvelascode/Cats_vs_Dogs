class_name FinisherShow
extends Node2D
## Plays the winner's comic last move. FightScreen places both pets as usual,
## then this moves the loser about and adds the big prop.

signal boom(at: Vector2, strength: float)

## Moments in the show, as shares of its length.
const STRIKE := 0.2
const LANDED := 0.36
const GOLD: Shader = preload("res://fight/gold.gdshader")

var winner: PetRig
var loser: PetRig
var pet: PetData
## Stand-ins that strike the poses, for the winner and the loser.
var acting: Fighter
var suffering: Fighter
var way := 1

var _prop: Sprite2D
var _has_landed := false
var _bottom := 0.0
var _clock := 0.0
var _gold: ShaderMaterial


func start(fight: Fight, rigs: Array[PetRig]) -> void:
	var index := fight.last_winner
	winner = rigs[index]
	loser = rigs[1 - index]
	pet = fight.pets[index].pet
	way = fight.pets[index].facing
	acting = Fighter.new(pet)
	acting.facing = way
	suffering = Fighter.new(fight.pets[1 - index].pet)
	suffering.facing = -way
	suffering.act_out(Fighter.State.DIZZY)
	if pet.finisher_prop:
		_prop = Sprite2D.new()
		_prop.texture = pet.finisher_prop
		_prop.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_prop.visible = false
		if pet.finisher == PetData.Finisher.WRAP_FLOAT:
			_prop.modulate.a = 0.75 # Shows who is inside.
		add_child(_prop)


func stand_in(rig: PetRig) -> Fighter:
	return acting if rig == winner else suffering


## Call every frame after the pets are in place. `share` goes from 0 to 1.
func play(share: float, delta: float) -> void:
	_clock += delta
	_pose_winner(share)
	loser.modulate.a = 1.0
	loser.rotation = 0.0
	loser.scale = Vector2(signf(loser.scale.x), 1.0) * absf(winner.scale.y)
	var ground := loser.position
	var fall := clampf((share - STRIKE) / (LANDED - STRIKE), 0.0, 1.0)
	if share >= LANDED and not _has_landed:
		_has_landed = true
		boom.emit(ground, 1.0)
	match pet.finisher:
		PetData.Finisher.DROP, PetData.Finisher.DROP_IN:
			_drop(ground, fall, share)
		PetData.Finisher.LAUNCH:
			_launch(ground, share)
		PetData.Finisher.GILD:
			_gild(ground, fall, share)
		_:
			_wrap(ground, fall, share)


func _pose_winner(share: float) -> void:
	var motion := MoveData.Motion.ROAR
	match pet.finisher:
		PetData.Finisher.LAUNCH:
			motion = pet.heavy.motion if pet.finisher_prop == null else MoveData.Motion.THROW
		PetData.Finisher.DROP, PetData.Finisher.DROP_IN:
			motion = MoveData.Motion.THROW
	if share < STRIKE:
		acting.act_out(Fighter.State.WINDUP, motion)
		acting.move.windup = 100
		acting.frames = int(100.0 * (1.0 - share / STRIKE))
	elif share < LANDED + 0.1:
		acting.act_out(Fighter.State.RECOVER, motion)
		acting.move.recovery = 100
		acting.frames = 100
	else:
		acting.act_out(Fighter.State.WON)


## The prop falls out of the sky and stays.
func _drop(ground: Vector2, fall: float, share: float) -> void:
	var into := pet.finisher == PetData.Finisher.DROP_IN
	var big := 1.12 if into else 1.35
	_prop.visible = fall > 0.0
	_prop.scale = Vector2.ONE * big
	var bounce := 0.0
	if share > LANDED:
		var since := (share - LANDED) * 9.0
		bounce = absf(sin(since * 3.0)) * 34.0 * exp(-since * 1.6)
	var bottom := _bottom_of_prop() * big
	var rest := ground + Vector2(0, -bottom + 8 - bounce - (0.0 if into else 26.0))
	_prop.position = rest - Vector2(0, (1.0 - fall * fall) * 760.0)
	_prop.rotation = 0.0 if into else 0.06 * way
	if fall < 1.0:
		return
	var tall := absf(loser.scale.y)
	if into:
		# Peeks over the rim, up and down.
		loser.scale = Vector2(signf(loser.scale.x) * tall * 0.86, tall * 0.86)
		loser.position = ground + Vector2(0, -100.0 + 8.0 * sin(_clock * 4.0) - bounce)
	else:
		loser.scale = Vector2(signf(loser.scale.x) * tall * 1.3, tall * 0.3)


## Off into the sky, ending in a twinkle.
func _launch(ground: Vector2, share: float) -> void:
	if _prop:
		_prop.visible = share < LANDED + 0.12
		_prop.scale = Vector2.ONE * 0.5
		var slide := clampf(share / LANDED, 0.0, 1.0)
		_prop.position = winner.position.lerp(ground, slide) + Vector2(0, -14.0 - sin(slide * PI) * 90.0)
	var gone := clampf((share - LANDED) / 0.34, 0.0, 1.0)
	if gone <= 0.0:
		return
	loser.position = ground + Vector2(way * 340.0 * gone, -440.0 * ease(gone, 0.6))
	loser.rotation = way * gone * 14.0
	loser.scale *= 1.0 - 0.94 * gone
	loser.modulate.a = 1.0 if gone < 1.0 else 0.0
	queue_redraw()


## Packed inside the prop, which then stays, rolls away or floats off.
func _wrap(ground: Vector2, grow: float, share: float) -> void:
	var middle := ground + Vector2(0, -78)
	var big := 1.02
	_prop.visible = grow > 0.0
	_prop.scale = Vector2.ONE * big * maxf(0.01, ease(grow, 0.4))
	_prop.position = middle
	_prop.rotation = 0.0
	if grow <= 0.0:
		return
	loser.scale *= lerpf(1.0, 0.7, grow)
	loser.position = middle + Vector2(0, 58.0 * grow + 78.0 * (1.0 - grow))
	var leave := clampf((share - LANDED - 0.14) / 0.42, 0.0, 1.0)
	match pet.finisher:
		PetData.Finisher.WRAP_STAY:
			var wriggle := sin(_clock * 26.0) * 0.07 * maxf(0.0, sin(_clock * 3.0))
			_prop.rotation = wriggle
			var bottom := _bottom_of_prop() * big
			_prop.position = ground + Vector2(0, 6 - bottom)
		PetData.Finisher.WRAP_ROLL:
			var distance := way * 1300.0 * leave * leave
			_prop.position += Vector2(distance, 0)
			_prop.rotation = distance / 120.0
			loser.position = _prop.position + Vector2(0, 58).rotated(_prop.rotation)
			loser.rotation = _prop.rotation
		PetData.Finisher.WRAP_FLOAT:
			var up := Vector2(sin(_clock * 2.0) * 26.0 * leave, -820.0 * leave * leave)
			_prop.position += up
			loser.position += up


## A golden light runs up the rival, which freezes, and a pedestal pushes it up.
func _gild(ground: Vector2, fall: float, share: float) -> void:
	if _gold == null:
		_gold = ShaderMaterial.new()
		_gold.shader = GOLD
		var parts := loser.get_node("Parts") as Node2D
		parts.material = _gold
		_paint(parts)
	var rise := smoothstep(LANDED + 0.06, LANDED + 0.22, share)
	var tall := absf(loser.scale.y)
	_gold.set_shader_parameter("line", lerpf(ground.y + 20.0, ground.y - 420.0 * tall, fall))
	if fall > 0.0:
		suffering.act_out(Fighter.State.WON) # Beaten, but what a pose.
	if fall >= 1.0:
		_gold.set_shader_parameter("line", -10000.0) # Gold all over, wherever it goes.
		loser.is_frozen = true
	var high := 146.0 * rise
	_prop.visible = rise > 0.0
	_prop.scale = Vector2.ONE * 1.1
	_prop.position = ground + Vector2(0, 6.0 - _bottom_of_prop() * 1.1 + 150.0 * (1.0 - rise))
	_prop.region_enabled = true
	# Only the part above the grass shows while it comes up.
	var shown := _prop.texture.get_height() / 2.0 + _bottom_of_prop() - 136.0 * (1.0 - rise)
	_prop.region_rect = Rect2(0, 0, _prop.texture.get_width(), shown)
	_prop.offset.y = (shown - _prop.texture.get_height()) / 2.0
	loser.position = ground + Vector2(0, -high)


func _paint(node: Node) -> void:
	for child in node.get_children():
		if child is CanvasItem:
			(child as CanvasItem).use_parent_material = true
		_paint(child)


## Distance from the middle of the prop's picture down to where it ends.
func _bottom_of_prop() -> float:
	if _bottom == 0.0:
		var picture := _prop.texture.get_image()
		if picture.is_compressed():
			picture.decompress()
		_bottom = picture.get_used_rect().end.y - picture.get_height() / 2.0
	return _bottom


func _draw() -> void:
	if loser == null or loser.modulate.a > 0.0:
		return
	# The twinkle where the loser went.
	var at := loser.position
	for i in 4:
		var arm := Vector2.from_angle(i * PI / 2.0 + _clock) * 34.0
		draw_line(at - arm * 0.2, at + arm, Color.WHITE, 7.0, true)
	draw_circle(at, 9.0, Style.SUN)
