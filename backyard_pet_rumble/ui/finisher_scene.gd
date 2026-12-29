class_name FinisherScene
extends Node2D
## Plays one finisher outside of a fight, as often as the player likes.

signal finished

const GROUND := 610.0
const APART := 125.0
## The same pace as in a fight.
const SECONDS := Fight.FINISHER_FRAMES / 60.0
## Seconds before the winner strikes.
const WAIT := 0.5

var pet: PetData
var victim: PetData
var look := Vector2i.ZERO
var which := 0

var _stage: Node2D
var _rigs: Array[PetRig] = []
var _places: Array[Vector2] = []
var _waiting: Array[Fighter] = []
var _show: FinisherShow
var _effects: Effects
var _camera: Camera2D
var _age := 0.0
var _shake := 0.0


func _ready() -> void:
	add_child(Location.picture(Location.home(pet)))
	_camera = Camera2D.new()
	_camera.position = Vector2(640, GROUND - 200.0)
	_camera.zoom = Vector2.ONE * 1.1
	_camera.limit_left = Style.YARD_LEFT
	_camera.limit_right = Style.YARD_RIGHT
	_camera.limit_top = Style.YARD_TOP
	_camera.limit_bottom = Style.YARD_BOTTOM
	add_child(_camera)

	var overlay := CanvasLayer.new()
	add_child(overlay)
	var name_tag := Style.label(tr("%s!") % tr(pet.finishers[which].title), 64, Style.SUN, 22)
	name_tag.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	name_tag.offset_top = 18
	name_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(name_tag)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	row.offset_bottom = -20
	overlay.add_child(row)
	var back := Style.button("Back", Style.PAPER, 28)
	back.pressed.connect(finished.emit)
	row.add_child(back)
	var again := Style.button("Again!", Style.HEAVY, 34)
	again.pressed.connect(_begin)
	row.add_child(again)
	again.grab_focus.call_deferred()
	_begin()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()


func go_back() -> void:
	finished.emit()


func _begin() -> void:
	if _stage:
		_stage.queue_free()
	_stage = Node2D.new()
	add_child(_stage)
	_rigs.clear()
	_places.clear()
	_waiting.clear()
	_age = 0.0
	for i in 2:
		var who: PetData = [pet, victim][i]
		var rig: PetRig = who.rig.instantiate()
		rig.scale = Vector2.ONE * FightScreen.FINISHER_SIZE
		_stage.add_child(rig)
		_rigs.append(rig)
		_places.append(Vector2(640.0 + (i * 2 - 1) * APART, GROUND))
		var actor := Fighter.new(who)
		actor.facing = 1 - i * 2
		actor.act_out(Fighter.State.READY if i == 0 else Fighter.State.DIZZY)
		_waiting.append(actor)
	Wardrobe.dress(_rigs[0], pet.name, look)
	_effects = Effects.new()
	_stage.add_child(_effects)
	_show = FinisherShow.for_move(pet.finishers[which])
	_show.effects = _effects
	_stage.add_child(_show)
	_show.start(pet.finishers[which], _rigs[0], _rigs[1], pet, victim, 1)
	_show.boom.connect(_on_boom)
	Sound.cry(pet, false, 1.0)


func _process(delta: float) -> void:
	_age += delta
	var share := clampf((_age - WAIT) / SECONDS, 0.0, 1.0)
	for i in 2:
		_rigs[i].position = _places[i]
		var actor := _show.stand_in(_rigs[i]) if share > 0.0 else _waiting[i]
		_rigs[i].show_fighter(actor, _places[i].x / PetRig.STEP, 0.0, delta)
	if share > 0.0:
		_show.play(share, delta)
	_shake = maxf(0.0, _shake - delta * 60.0)
	var shaken := _shake if Sound.shake else 0.0
	_camera.offset = Vector2(randf_range(-shaken, shaken), randf_range(-shaken, shaken))


func _on_boom(at: Vector2, strength: float, is_main: bool) -> void:
	_shake = maxf(_shake, 20.0 * strength)
	FinisherShow.burst(_effects, pet, at, strength, is_main)
	if is_main:
		Sound.cry(victim, true, 0.88)
