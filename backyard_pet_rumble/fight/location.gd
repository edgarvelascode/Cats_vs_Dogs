class_name Location
extends RefCounted
## The places to fight in. Every picture is 2800 x 1400 with the ground at the
## same height, so the rest of the game doesn't care which one is showing.

enum { YARD, PORCH, GARAGE, NIGHT }

const NAMES: Array[String] = ["Backyard", "Front porch", "Garage", "Night yard"]
const PICTURES: Array[String] = [
	"res://art/yard.jpg", "res://art/porch.jpg", "res://art/garage.jpg", "res://art/night.jpg",
]
const MUSIC: Array[String] = ["fight_1", "fight_2", "fight_2", "fight_3"]
## Where beaten pets can look over something, in picture pixels: the height of
## the edge, then where the row starts and ends.
const LEDGES: Array[Vector3] = [
	Vector3(562, 700, 2560), Vector3(764, 300, 2500), Vector3(700, 560, 2300), Vector3(562, 700, 2560),
]
## Where each fight of a tournament takes place.
const TOURNAMENT: Array[int] = [YARD, YARD, PORCH, PORCH, GARAGE, GARAGE, NIGHT, NIGHT]


## The picture, placed so the pets' feet are on the ground.
static func picture(place: int) -> Sprite2D:
	var result := Sprite2D.new()
	result.texture = load(PICTURES[place])
	result.centered = false
	result.position = Vector2(Style.YARD_LEFT, Style.YARD_TOP)
	result.scale = Vector2.ONE * 0.8
	return result
