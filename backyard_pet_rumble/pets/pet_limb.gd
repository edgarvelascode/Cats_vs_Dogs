class_name PetLimb
extends Node2D
## One painted leg. The picture bends along the leg so the paw reaches wherever
## the rig puts it. Positions are in drawing units, with (0, 0) on the ground
## under the pet, and pictures hold two pixels for each unit.

@export var hip := Vector2.ZERO
@export var rest := Vector2.ZERO
@export var upper := 54.0
@export var lower := 52.0
## 1 bends the knee forward, -1 bends it back.
@export var bend := 1.0
## Darkens the legs on the far side.
@export var tint := Color.WHITE
@export var leg: Texture2D
@export var paw: Texture2D
@export var paw_with_claws: Texture2D

## Where the hip, the bottom of the leg and the ankle are in the pictures.
const HIP := Vector2(88.4, 88.4)
const LEG_END := 288.0
const ANKLE := Vector2(61.2, 61.2)
const PIXELS := 2.0
const ROWS := 18

var claws_out := 0.0

var _from := Vector2.ZERO
var _knee := Vector2.ZERO
var _paw := Vector2.ZERO
var _paw_angle := 0.0


func reach_for(from: Vector2, to: Vector2, paw_angle: float) -> void:
	_from = from
	var line := to - from
	var longest := (upper + lower) * 1.45
	if line.length() > longest:
		line = line.normalized() * longest
	_paw = from + line
	# Stretch a little past full length, as cartoon legs do.
	var stretch := maxf(1.0, line.length() / (upper + lower - 1.0))
	var a := upper * stretch
	var b := lower * stretch
	var far := clampf(line.length(), absf(a - b) + 1.0, a + b)
	var corner := acos(clampf((a * a + far * far - b * b) / (2.0 * a * far), -1.0, 1.0))
	_knee = from + line.normalized().rotated(-corner * bend) * a
	_paw_angle = paw_angle
	queue_redraw()


func _draw() -> void:
	_draw_leg()
	draw_set_transform(_paw, _paw_angle, Vector2.ONE / PIXELS)
	draw_texture(paw_with_claws if claws_out > 0.3 else paw, -ANKLE, tint)


## Lays the picture on a strip of triangles that follows the bent leg.
func _draw_leg() -> void:
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var above := HIP.y / PIXELS
	var picture := leg.get_size()
	# The thigh leans with the leg, but only part of the way.
	var thigh := ((_knee - _from).normalized() + Vector2.DOWN * 0.8).normalized()
	for row in ROWS + 1:
		var y := picture.y * row / ROWS
		var place: Vector2
		var along: Vector2
		if y < HIP.y:
			place = _from - thigh * above * (1.0 - y / HIP.y)
			along = thigh
		else:
			var t := (y - HIP.y) / (LEG_END - HIP.y)
			place = _curve(t)
			along = (_curve(t + 0.12) - _curve(maxf(0.0, t - 0.12))).normalized()
			along = thigh.lerp(along, smoothstep(0.0, 0.4, t)).normalized()
		var across := Vector2(along.y, -along.x)
		for side in [0.0, picture.x]:
			points.append(place + across * (side - HIP.x) / PIXELS)
			uvs.append(Vector2(side, y) / picture)
			colors.append(tint)
		if row > 0:
			var i := row * 2
			indices.append_array([i - 2, i - 1, i, i - 1, i + 1, i])
	RenderingServer.canvas_item_add_triangle_array(
		get_canvas_item(), indices, points, colors, uvs, PackedInt32Array(), PackedFloat32Array(), leg.get_rid())


## The middle of the leg, from hip (0) to ankle (1). It is pulled towards the
## knee, which keeps the joint soft.
func _curve(t: float) -> Vector2:
	var bent := _from.lerp(_knee, t).lerp(_knee.lerp(_paw, t), t)
	var middle := _from.lerp(_knee, t * 2.0) if t < 0.5 else _knee.lerp(_paw, t * 2.0 - 1.0)
	return bent.lerp(middle, 0.45)
