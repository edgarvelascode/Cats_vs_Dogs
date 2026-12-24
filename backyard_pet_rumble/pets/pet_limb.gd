class_name PetLimb
extends Node2D
## One arm or leg. The picture bends along the limb so the hand or foot reaches
## wherever the rig puts it. Positions are in drawing units, with (0, 0) on the
## ground under the pet, and pictures hold two pixels for each unit.

## The shoulder or hip.
@export var joint := Vector2.ZERO
@export var rest := Vector2.ZERO
## Length of the whole limb when straight.
@export var length := 50.0
## How many times its length the limb can stretch to. Arms stretch in a punch.
@export var most_stretch := 1.5
## 1 bends the knee forward, -1 bends it back.
@export var bend := 1.0
## Darkens the limbs on the far side.
@export var tint := Color.WHITE
@export var limb: Texture2D
## Where the joint and the end of the limb are in the picture.
@export var limb_joint := Vector2.ZERO
@export var limb_end := 100.0
## Left empty when something else is drawn at the end.
@export var hand: Texture2D
@export var hand_middle := Vector2.ZERO
## Shown while striking. Feet leave this empty.
@export var open_hand: Texture2D
@export var open_hand_middle := Vector2.ZERO

const PIXELS := 2.0
const ROWS := 18

var open := false
## Draws a sleeve over the limb. Empty when nothing is worn.
var sleeve: Node2D
var hand_size := 1.0

var _from := Vector2.ZERO
var _knee := Vector2.ZERO
var _hand := Vector2.ZERO
var _hand_angle := 0.0


func reach_for(from: Vector2, to: Vector2, hand_angle: float) -> void:
	_from = from
	var line := (to - from).limit_length(length * most_stretch)
	_hand = from + line
	# Past full length, both halves stretch evenly.
	var half := length / 2.0 * maxf(1.0, line.length() / (length - 1.0))
	var corner := acos(clampf(line.length() / (2.0 * half), -1.0, 1.0))
	_knee = from + line.normalized().rotated(-corner * bend) * half
	_hand_angle = hand_angle
	queue_redraw()
	if sleeve:
		sleeve.queue_redraw()


func hand_place() -> Vector2:
	return _hand


func _draw() -> void:
	_draw_limb(get_canvas_item())
	if hand == null:
		return
	var striking := open and open_hand != null
	draw_set_transform(_hand, _hand_angle, Vector2.ONE * hand_size / PIXELS)
	draw_texture(open_hand if striking else hand, -(open_hand_middle if striking else hand_middle), tint)


## Puts on a sleeve or a trouser leg, or takes it off.
func dress(cloth: ShaderMaterial) -> void:
	if sleeve:
		sleeve.queue_free()
		sleeve = null
	if cloth == null:
		return
	sleeve = Node2D.new()
	sleeve.material = cloth
	add_child(sleeve)
	sleeve.draw.connect(func() -> void: _draw_limb(sleeve.get_canvas_item()))


## Lays the picture on a strip of triangles that follows the bent limb.
func _draw_limb(on: RID) -> void:
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var picture := limb.get_size()
	var start := (_curve(0.12) - _curve(0.0)).normalized()
	for row in ROWS + 1:
		var y := picture.y * row / ROWS
		var t := (y - limb_joint.y) / (limb_end - limb_joint.y)
		var place: Vector2
		var along := start
		if t < 0.0:
			place = _from + start * (y - limb_joint.y) / PIXELS
		elif t > 1.0:
			along = (_curve(1.0) - _curve(0.88)).normalized()
			place = _hand + along * (y - limb_end) / PIXELS
		else:
			place = _curve(t)
			along = (_curve(minf(1.0, t + 0.12)) - _curve(maxf(0.0, t - 0.12))).normalized()
		var across := Vector2(along.y, -along.x)
		for side in [0.0, picture.x]:
			points.append(place + across * (side - limb_joint.x) / PIXELS)
			uvs.append(Vector2(side, y) / picture)
			colors.append(tint)
		if row > 0:
			var i := row * 2
			indices.append_array([i - 2, i - 1, i, i - 1, i + 1, i])
	RenderingServer.canvas_item_add_triangle_array(
		on, indices, points, colors, uvs, PackedInt32Array(), PackedFloat32Array(), limb.get_rid())


## The middle of the limb, from joint (0) to hand (1). It is pulled towards
## the knee, which keeps the bend soft.
func _curve(t: float) -> Vector2:
	var bent := _from.lerp(_knee, t).lerp(_knee.lerp(_hand, t), t)
	var middle := _from.lerp(_knee, t * 2.0) if t < 0.5 else _knee.lerp(_hand, t * 2.0 - 1.0)
	return bent.lerp(middle, 0.3)
