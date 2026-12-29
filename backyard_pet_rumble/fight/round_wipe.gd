class_name RoundWipe
extends Control
## A band of paw prints that sweeps across the screen between two rounds, while
## the pets go back to their places.

const FRAMES := 16
const PAPER := Color("ffb52e")
const PRINT := Color("e8892b")
const SLANT := 150.0
const EDGE := 26.0

var fight: Fight


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


## Runs from 0 to 1 while it closes, and on to 2 while it opens again.
func _share() -> float:
	if fight.phase == Fight.Phase.ROUND_OVER and fight.wins.max() < fight.rounds_to_win:
		return clampf(1.0 - fight.phase_frames_left() / float(FRAMES), 0.0, 1.0)
	if fight.phase == Fight.Phase.INTRO and fight.round_number > 1:
		return 1.0 + clampf((Fight.INTRO_FRAMES - fight.phase_frames_left()) / float(FRAMES), 0.0, 1.0)
	return 0.0


func _draw() -> void:
	var share := _share()
	if share <= 0.0 or share >= 2.0:
		return
	var wide := size.x + SLANT * 2.0
	var from := -SLANT + wide * maxf(0.0, share - 1.0)
	var to := -SLANT + wide * minf(1.0, share)
	_draw_band(from - EDGE, to + EDGE, Style.INK)
	_draw_band(from, to, PAPER)
	for row in 5:
		for column in ceili(size.x / 200.0) + 1:
			var at := Vector2((column + 0.5 * (row % 2)) * 200.0, (row + 0.5) * size.y / 5.0)
			var slant := SLANT * (0.5 - at.y / size.y)
			if at.x - slant > from + 50.0 and at.x - slant < to - 50.0:
				_draw_paw(at)


func _draw_band(from: float, to: float, color: Color) -> void:
	var tilt := SLANT / 2.0
	draw_colored_polygon(PackedVector2Array([
		Vector2(from + tilt, 0), Vector2(to + tilt, 0), Vector2(to - tilt, size.y), Vector2(from - tilt, size.y)]), color)


func _draw_paw(at: Vector2) -> void:
	draw_circle(at + Vector2(0, 12), 24.0, PRINT)
	for i in 4:
		draw_circle(at + Vector2.from_angle(-PI + (i + 0.5) * PI / 4.0) * Vector2(36, 32) + Vector2(0, 8), 10.5, PRINT)
