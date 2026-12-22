class_name PetLimb
extends Node2D
## One leg. It bends at the knee so the paw reaches wherever the rig puts it.
## Positions are in drawing units, with (0, 0) on the ground under the pet.

@export var hip := Vector2.ZERO
@export var rest := Vector2.ZERO
@export var upper := 44.0
@export var lower := 40.0
## 1 bends the knee forward, -1 bends it back.
@export var bend := 1.0
@export var width := 30.0
@export var color := Color.WHITE
@export var paw_color := Color.WHITE
@export var paw_size := Vector2(24, 13)
@export var stripe := Color.TRANSPARENT
@export var has_claws := false

const INK := Color("2b2230")

var claws_out := 0.0

var _from := Vector2.ZERO
var _knee := Vector2.ZERO
var _paw := Vector2.ZERO
var _paw_angle := 0.0


func reach_for(from: Vector2, paw: Vector2, paw_angle: float) -> void:
	_from = from
	var line := paw - from
	var longest := (upper + lower) * 1.25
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
	var points := PackedVector2Array()
	for i in 9:
		var t := i / 8.0
		# A curve pulled towards the knee, which keeps the joint soft.
		var bent := _from.lerp(_knee, t).lerp(_knee.lerp(_paw, t), t)
		var middle := _from.lerp(_knee, t * 2.0) if t < 0.5 else _knee.lerp(_paw, t * 2.0 - 1.0)
		points.append(bent.lerp(middle, 0.45))
	_tube(points, width + 11.0, INK)
	_tube(points, width, color)
	if stripe.a > 0.0:
		for i in [3, 5]:
			var across := (points[i + 1] - points[i - 1]).normalized().orthogonal() * width * 0.5
			draw_line(points[i] - across, points[i] + across * 0.1, stripe, 7.0, true)

	draw_set_transform(_paw, _paw_angle)
	if has_claws and claws_out > 0.05:
		for i in 3:
			var at := Vector2(paw_size.x * 0.75, (i - 1) * 9.0)
			var tip := at + Vector2(22.0 * claws_out, (i - 1) * 4.0 + 3.0)
			var claw := PackedVector2Array([at + Vector2(0, -6), tip, at + Vector2(0, 6)])
			draw_colored_polygon(claw, Color.WHITE)
			draw_polyline(claw, INK, 4.0, true)
	draw_set_transform(_paw, _paw_angle, Vector2(1.0, paw_size.y / paw_size.x))
	draw_circle(Vector2.ZERO, paw_size.x + 3.0, INK)
	draw_set_transform(_paw, _paw_angle, Vector2(1.0, (paw_size.y - 3.0) / (paw_size.x - 3.0)))
	draw_circle(Vector2.ZERO, paw_size.x - 3.0, paw_color)


func _tube(points: PackedVector2Array, thickness: float, fill: Color) -> void:
	draw_polyline(points, fill, thickness, true)
	for point in points:
		draw_circle(point, thickness / 2.0, fill)
