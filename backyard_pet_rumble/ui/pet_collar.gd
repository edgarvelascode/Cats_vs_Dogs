class_name PetCollar
extends Node2D
## The collars from the tournaments. Every tournament hangs something else on
## its own: a round tag, a star or a bell. A collar is one number: 0 for none,
## then silver and gold for each tournament.

const GOLD := Color("ffc93c")
const SILVER := Color("cfd6e6")
const COUNT := 7
## What each tournament is called on its collar, and what it takes to win it.
const TITLES: Array[String] = ["Backyard collar", "Rumble collar", "Holiday collar"]
const GOALS: Array[String] = ["Win the Backyard Cup with %s", "Win the Grand Rumble with %s", "Win the holiday cup with %s"]
## Where the chin is below the neck in a head picture, for heads that hang
## lower than the others.
const CHINS := { "Bubbles": 82, "Saint Nip": 100, "Monty": 36, "Velvet": 36, "Tiny": 4, "Matilda": 10 }
const CHIN := 20

var number := 0
## Where it hangs below the neck.
var drop := 0.0
## The head it moves with, if it isn't a part of it.
var head: Sprite2D
## How far the tag hangs to one side, from -1 to 1. A raised hand would hide one
## in the middle.
var aside := 0.0
## Half its width.
var size := 86.0


func _process(_delta: float) -> void:
	if head:
		transform = head.transform


func _draw() -> void:
	paint(self, Vector2(0, drop), size, number, 0.18, 0.18, aside)


static func number_of(cup: Ladder.Cup, metal: Ladder.Collar) -> int:
	return 0 if metal == Ladder.Collar.NONE else cup * 2 + metal


static func cup_of(collar: int) -> Ladder.Cup:
	return (collar - 1) / 2 as Ladder.Cup


static func is_gold(collar: int) -> bool:
	return collar > 0 and collar % 2 == 0


## The best collar this pet has won in one tournament, or 0.
static func best(id: String, cup: Ladder.Cup) -> int:
	return number_of(cup, Ladder.collar_of(id, cup))


static func title(collar: int) -> String:
	return Style.say("%s in gold" if is_gold(collar) else "%s in silver") % Style.say(TITLES[cup_of(collar)])


## With its middle at the neck.
static func worn(id: String, collar: int) -> PetCollar:
	var result := PetCollar.new()
	result.name = "Collar"
	result.number = collar
	result.drop = CHINS.get(id, CHIN) - 8
	return result


## `at` is the middle of the top edge. The band is `thick` and hangs down by
## `sag`, both as a share of half the width.
static func paint(on: CanvasItem, at: Vector2, half_width: float, collar: int, thick := 0.24, sag := 0.36, aside := 0.0) -> void:
	var color := GOLD if is_gold(collar) else SILVER
	var points := PackedVector2Array()
	for i in 13:
		var t := i / 12.0 * 2.0 - 1.0
		points.append(at + Vector2(t * half_width, (1.0 - t * t) * half_width * sag))
	on.draw_polyline(points, Style.INK, half_width * (thick + 0.13 + thick * 0.2), true)
	on.draw_polyline(points, color, half_width * thick, true)
	var tag := at + Vector2(aside * half_width, half_width * ((1.0 - aside * aside) * sag + 0.26))
	var size := half_width * 0.27
	var bright := color.lightened(0.25)
	match cup_of(collar):
		Ladder.Cup.GRAND:
			_star(on, tag, size * 1.45, Style.INK)
			_star(on, tag, size * 0.95, bright)
		Ladder.Cup.HOLIDAY:
			_bell(on, tag, size, bright)
		_:
			on.draw_circle(tag, size, Style.INK, true, -1.0, true)
			on.draw_circle(tag, size * 0.67, bright, true, -1.0, true)


static func _star(on: CanvasItem, at: Vector2, size: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 10:
		points.append(at + Vector2.from_angle(i * TAU / 10.0 - PI / 2.0) * size * (1.0 if i % 2 == 0 else 0.55))
	on.draw_colored_polygon(points, color)


static func _bell(on: CanvasItem, at: Vector2, size: float, color: Color) -> void:
	for layer: Array in [[size * 1.12, Style.INK], [size * 0.78, color]]:
		var wide: float = layer[0]
		var points := PackedVector2Array()
		for i in 9:
			points.append(at + Vector2.from_angle(PI + i * PI / 8.0) * Vector2(wide * 0.8, wide))
		points.append(at + Vector2(wide * 1.1, wide * 0.75))
		points.append(at + Vector2(-wide * 1.1, wide * 0.75))
		on.draw_colored_polygon(points, layer[1])
	on.draw_circle(at + Vector2(0, size * 0.95), size * 0.3, Style.INK, true, -1.0, true)
