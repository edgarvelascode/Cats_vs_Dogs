class_name PetHeadphones
extends Node2D
## Headphones, drawn to fit the head they are on: a cup on each side of it and a
## band over the crown.

const BAND := Color("5b4a7a")
const CUP := Color("e2474f")

## The two sides of the head, the top of it and how wide the skull is.
var left := Vector2.ZERO
var right := Vector2.ZERO
var crown := Vector2.ZERO
var skull := 360.0


func _draw() -> void:
	var points := PackedVector2Array()
	# Up from one cup, over the crown and down to the other.
	var over := crown.y - skull * 0.04
	for i in 25:
		var t := i / 24.0 * 2.0 - 1.0
		var x := lerpf(left.x, right.x, (t + 1.0) / 2.0)
		var side := left.y if t < 0.0 else right.y
		points.append(Vector2(x, lerpf(over, side, 1.0 - sqrt(1.0 - pow(absf(t), 2.4)))))
	draw_polyline(points, Style.INK, skull * 0.075, true)
	draw_polyline(points, BAND, skull * 0.04, true)
	for cup: Vector2 in [left, right]:
		_oval(cup, Vector2(0.085, 0.13) * skull, Style.INK)
		_oval(cup, Vector2(0.063, 0.108) * skull, CUP)
		_oval(cup + Vector2(-0.018, -0.052) * skull, Vector2(0.022, 0.03) * skull, CUP.lightened(0.6))


func _oval(at: Vector2, size: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 32:
		points.append(at + Vector2.from_angle(i * TAU / 32.0) * size)
	draw_colored_polygon(points, color)
