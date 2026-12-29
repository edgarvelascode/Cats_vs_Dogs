class_name Location
extends RefCounted
## The places to fight in. Every picture is 2800 x 1400 with the ground at the
## same height, so the rest of the game doesn't care which one is showing.
## Every pet has a home, and the rest belongs to nobody.

enum {
	BISCUIT, MARMALADE, MONTY, PEANUT, BOULDER, ECHO, IGGY, POCKET, VELVET, MATILDA, AXEL, PETUNIA, BANDIT,
	TWINKLE, CINDER, TINY, MIDAS,
	SNIFFLES, FLURRY, CRUMBS, NIP, FIZZ,
	RATTLES, NINE, BUBBLES, NIBBLES, PATCHES,
	YARD, PORCH, GARAGE, NIGHT,
}
## How much a place pales behind the pets. More where the color is that of the
## pet who lives there.
const HAZE := 0.5
const THICK_HAZE := { MARMALADE: 0.7, VELVET: 0.8, IGGY: 0.62, MONTY: 0.62, CINDER: 0.7, TINY: 0.7, MIDAS: 0.7, BANDIT: 0.66, NIBBLES: 0.7 }
## Stands for the home of the pet on the right.
const RIVALS_HOME := -1

const NAMES: Array[String] = [
	"Bone yard", "Cat palace", "Heat tank", "Big cage", "Turtle pond", "Golden aviary", "Sun house",
	"Treehouse", "Web shed", "Outback gym", "Deep end", "Stink garden", "Back alley",
	"Star stable", "Dragon den", "Dino dig", "Golden roost",
	"Sneezy woods", "Ice rink", "Cookie lane", "Chimney row", "Fuse square",
	"Graveyard", "Eight portraits", "Bathroom", "Juice castle", "Parts shed",
	"Backyard", "Front porch", "Garage", "Night yard",
]
const FILES: Array[String] = [
	"biscuit", "marmalade", "monty", "peanut", "boulder", "echo", "iggy", "pocket", "velvet", "matilda",
	"axel", "petunia", "bandit", "twinkle", "cinder", "tiny", "midas",
	"sniffles", "flurry", "crumbs", "nip", "fizz",
	"rattles", "nine", "bubbles", "nibbles", "patches", "yard", "porch", "garage", "night",
]
const MUSIC: Array[String] = [
	"fight_1", "fight_2", "fight_3", "fight_1", "fight_2", "fight_1", "fight_2", "fight_1", "fight_3",
	"fight_2", "fight_1", "fight_3", "fight_3", "fight_1", "fight_3", "fight_2", "phoenix",
	"fight_1", "fight_2", "fight_1", "fight_3", "fight_2",
	"fight_3", "fight_1", "fight_2", "fight_3", "fight_1",
	"fight_1", "fight_2", "fight_2", "fight_3",
]
## Where beaten pets can look over something, in picture pixels: the height of
## each edge, then where it starts and ends.
const LEDGES: Array[Array] = [
	[Vector3(562, 880, 1150), Vector3(562, 1560, 2160)],
	[Vector3(562, 1330, 1540), Vector3(562, 1900, 2340)],
	[Vector3(806, 700, 2100)],
	[Vector3(850, 660, 1780)],
	[Vector3(566, 640, 1540), Vector3(566, 2120, 2300)],
	[Vector3(634, 660, 2140)],
	[Vector3(740, 760, 2060)],
	[Vector3(480, 800, 1050), Vector3(556, 1220, 1620), Vector3(470, 1690, 1800)],
	[Vector3(726, 890, 1030), Vector3(552, 1120, 1680), Vector3(726, 1740, 1870)],
	[Vector3(530, 930, 1440), Vector3(530, 1600, 2110)],
	[Vector3(800, 660, 2140)],
	[Vector3(545, 1260, 1800), Vector3(562, 1950, 2300)],
	[Vector3(606, 1000, 1170), Vector3(556, 1240, 1780), Vector3(620, 1870, 2030)],
	[Vector3(562, 560, 1000), Vector3(562, 1990, 2440)],
	[Vector3(562, 470, 830), Vector3(562, 2080, 2480)],
	[Vector3(505, 660, 1000), Vector3(480, 1010, 1660), Vector3(502, 1670, 1960)],
	[Vector3(708, 1012, 1232), Vector3(708, 1568, 1788)],
	[Vector3(562, 560, 1000), Vector3(562, 1820, 2620)],
	[Vector3(588, 500, 1300), Vector3(588, 1900, 2500)],
	[Vector3(562, 500, 1000), Vector3(562, 1800, 2500)],
	[Vector3(590, 500, 2400)],
	[Vector3(600, 500, 2400)],
	[Vector3(590, 500, 1130), Vector3(590, 1670, 2300)],
	[Vector3(584, 500, 1090), Vector3(584, 1980, 2440)],
	[Vector3(470, 660, 920), Vector3(620, 1680, 2280)],
	[Vector3(700, 480, 1240), Vector3(700, 1560, 2300)],
	[Vector3(700, 1180, 1620)],
	[Vector3(562, 700, 2560)], [Vector3(764, 300, 2500)], [Vector3(700, 560, 2300)], [Vector3(562, 700, 2560)],
]


## Where this pet lives. The boss's twin lives with the boss.
static func home(pet: PetData) -> int:
	if pet.name == Ladder.TWIN:
		return BANDIT
	return maxi(FILES.find(pet.name.to_lower().get_slice(" ", pet.name.count(" "))), 0)


## The home of a legend that nobody has unlocked yet, or of a visitor who isn't
## around at this time of the year.
static func is_secret(place: int) -> bool:
	if place >= SNIFFLES and place <= FIZZ:
		return not Season.has_visitors()
	if place >= RATTLES and place <= PATCHES:
		return not Crypt.is_found(FILES[place])
	if place not in [TWINKLE, CINDER, TINY, MIDAS]:
		return false
	return Ladder.wins_missing(FILES[place].capitalize()) > 0


static func texture(place: int) -> Texture2D:
	return load("res://art/%s%s.jpg" % ["homes/" if place < YARD else "", FILES[place]])


## A little picture for cards and buttons.
static func thumbnail(place: int) -> Texture2D:
	return load("res://art/thumbnails/%s.jpg" % FILES[place])


## The picture, placed so the pets' feet are on the ground.
static func picture(place: int) -> Sprite2D:
	var result := Sprite2D.new()
	result.texture = texture(place)
	result.centered = false
	result.position = Vector2(Style.YARD_LEFT, Style.YARD_TOP)
	result.scale = Vector2.ONE * 0.8
	var haze := ShaderMaterial.new()
	haze.shader = preload("res://fight/haze.gdshader")
	haze.set_shader_parameter("strength", THICK_HAZE.get(place, HAZE))
	haze.set_shader_parameter("place", result.texture)
	result.material = haze
	return result


## Spreads `count` pets over the edges of a place, in picture pixels.
static func seats(place: int, count: int) -> Array[Vector2]:
	var length := 0.0
	for ledge: Vector3 in LEDGES[place]:
		length += ledge.z - ledge.y
	var result: Array[Vector2] = []
	for i in count:
		var along := length * (i + 0.5) / count
		for ledge: Vector3 in LEDGES[place]:
			if along <= ledge.z - ledge.y:
				result.append(Vector2(ledge.y + along, ledge.x))
				break
			along -= ledge.z - ledge.y
	return result
