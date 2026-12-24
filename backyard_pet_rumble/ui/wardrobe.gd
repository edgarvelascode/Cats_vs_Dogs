class_name Wardrobe
extends RefCounted
## Colors and things to wear. They are earned by winning, and they change
## nothing but looks. A look is a Vector2i: the color, then what is worn.

const FILE := "user://wardrobe.cfg"
## Name, wins with that pet before it opens, then what the shader needs: hue
## shift, saturation, brightness, tint and how much of the tint.
const COLORS: Array[Array] = [
	["Own color", 0, 0.0, 1.0, 1.0, Color.WHITE, 0.0],
	["Berry", 2, 0.0, 1.0, 1.0, Color("e8588f"), 0.62],
	["Ocean", 5, 0.0, 1.0, 1.0, Color("3f9fe0"), 0.8],
	["Mint", 9, 0.0, 1.0, 1.0, Color("4cc79a"), 0.75],
	["Midnight", 14, 0.0, 0.8, 0.7, Color("5b4fa8"), 0.6],
	["Flipped", 20, 0.5, 1.0, 1.0, Color.WHITE, 0.0],
]
enum By { NOTHING, WINS, DAILY, RUSH }
## Name, picture, what opens it and how much of that. Glasses go on the eyes.
const ITEMS: Array[Array] = [
	["Nothing", "", By.NOTHING, 0],
	["Cap", "cap", By.WINS, 3],
	["Bow", "bow", By.WINS, 8],
	["Beanie", "beanie", By.WINS, 15],
	["Glasses", "specs", By.WINS, 25],
	["Party hat", "party", By.DAILY, 1],
	["Shades", "shades", By.DAILY, 5],
	["Cowboy hat", "cowboy", By.RUSH, 3],
	["Crown", "crown", By.RUSH, 5],
]
const ON_EYES: Array[String] = ["specs", "shades"]
## Where the head picture has the middle between the eyes and the top of the
## head, each with a size.
const PLACES := {
	"Axel": [Vector2(327, 229), 1.78, Vector2(315, 73), 1.15],
	"Bandit": [Vector2(285, 213), 1.58, Vector2(277, 47), 1.15],
	"Biscuit": [Vector2(284, 261), 1.59, Vector2(266, 99), 1.15],
	"Boulder": [Vector2(238, 163), 1.61, Vector2(204, 8), 1.01],
	"Cinder": [Vector2(300, 222), 1.72, Vector2(289, 67), 1.15],
	"Echo": [Vector2(234, 247), 1.68, Vector2(202, 88), 0.95],
	"Iggy": [Vector2(269, 217), 1.62, Vector2(243, 68), 1.10],
	"Marmalade": [Vector2(251, 193), 1.56, Vector2(221, 24), 1.00],
	"Matilda": [Vector2(252, 292), 1.52, Vector2(246, 146), 1.06],
	"Midas": [Vector2(339, 326), 1.83, Vector2(292, 164), 1.15],
	"Monty": [Vector2(235, 163), 1.65, Vector2(206, 8), 0.96],
	"Peanut": [Vector2(326, 180), 1.43, Vector2(300, 21), 1.15],
	"Petunia": [Vector2(244, 178), 1.61, Vector2(209, 8), 0.95],
	"Pocket": [Vector2(286, 221), 1.62, Vector2(258, 58), 1.15],
	"Tiny": [Vector2(246, 167), 1.58, Vector2(188, 9), 1.15],
	"Twinkle": [Vector2(325, 309), 1.52, Vector2(245, 155), 1.15],
	"Velvet": [Vector2(265, 207), 1.53, Vector2(253, 37), 1.14],
}
## Room for a hat above a head picture. The same goes below, so the middle
## stays the middle.
const MARGIN := 185


static func look_of(id: String) -> Vector2i:
	return checked(_saved().get_value("looks", id, Vector2i.ZERO))


## Anything unknown, say from a newer game on the other side, is left out.
static func checked(look: Variant) -> Vector2i:
	if look is not Vector2i:
		return Vector2i.ZERO
	return Vector2i(look.x if look.x in range(COLORS.size()) else 0, look.y if look.y in range(ITEMS.size()) else 0)


static func wear(id: String, look: Vector2i) -> void:
	var saved := _saved()
	saved.set_value("looks", id, look)
	saved.save(FILE)


static func wins(id: String) -> int:
	return _saved().get_value("wins", id, 0)


static func all_wins() -> int:
	var saved := _saved()
	var total := 0
	if saved.has_section("wins"):
		for id in saved.get_section_keys("wins"):
			total += saved.get_value("wins", id)
	return total


static func is_color_open(id: String, color: int) -> bool:
	return wins(id) >= COLORS[color][1]


static func is_item_open(item: int) -> bool:
	return _so_far(ITEMS[item][2]) >= ITEMS[item][3]


## What it takes to open this one, in a few words.
static func item_goal(item: int) -> String:
	var what: Array = ITEMS[item]
	match what[2]:
		By.WINS:
			return Style.say("Win %d fights (%d so far)") % [what[3], all_wins()]
		By.DAILY:
			return Style.say("Win a daily challenge") if what[3] == 1 else Style.say("Win %d daily challenges (%d so far)") % [what[3], Daily.wins()]
		By.RUSH:
			return Style.say("Beat %d in one Boss Rush (best: %d)") % [what[3], Rush.record()]
	return ""


static func color_goal(id: String, color: int) -> String:
	return Style.say("Win %d fights with %s (%d so far)") % [COLORS[color][1], id, wins(id)]


static func _so_far(by: By) -> int:
	match by:
		By.WINS:
			return all_wins()
		By.DAILY:
			return Daily.wins()
		By.RUSH:
			return Rush.record()
	return 0


## Everything that is open right now for this pet. Compare two of these to see
## what a win has opened.
static func open_names(id: String) -> Array[String]:
	var result: Array[String] = []
	for i in range(1, COLORS.size()):
		if is_color_open(id, i):
			result.append(Style.say("%s for %s") % [Style.say(COLORS[i][0]), id])
	for i in range(1, ITEMS.size()):
		if is_item_open(i):
			result.append(Style.say(ITEMS[i][0]))
	return result


static func count_win(id: String) -> void:
	var saved := _saved()
	saved.set_value("wins", id, wins(id) + 1)
	saved.save(FILE)


static func _saved() -> ConfigFile:
	var saved := ConfigFile.new()
	saved.load(FILE)
	return saved


## The new coat, or null for a pet's own.
static func coat(color: int) -> ShaderMaterial:
	if color == 0:
		return null
	var what: Array = COLORS[color]
	var result := ShaderMaterial.new()
	result.shader = preload("res://ui/recolor.gdshader")
	result.set_shader_parameter("shift", what[2])
	result.set_shader_parameter("saturation", what[3])
	result.set_shader_parameter("brightness", what[4])
	result.set_shader_parameter("tint", what[5])
	result.set_shader_parameter("tint_share", what[6])
	return result


## Call once the rig is in the tree. Doing it again changes the look.
static func dress(rig: PetRig, id: String, look: Vector2i) -> void:
	var material := coat(look.x)
	for part in rig.get_node("Parts").get_children():
		if part != rig._held:
			(part as CanvasItem).material = material
	var head: Sprite2D = rig.get_node("Parts/Head")
	if head.has_node("Worn"):
		var old := head.get_node("Worn")
		head.remove_child(old)
		old.queue_free()
	if look.y:
		var worn := _worn(id, look.y)
		worn.position += head.offset
		head.add_child(worn)


## Something to wear, placed for a head picture with its corner at (0, 0).
static func _worn(id: String, item: int) -> Sprite2D:
	var file: String = ITEMS[item][1]
	# Bandit's twin looks just like Bandit.
	var places: Array = PLACES.get(id, PLACES.Bandit)
	var result := Sprite2D.new()
	result.name = "Worn"
	result.texture = load("res://art/wear/%s.png" % file)
	result.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if file in ON_EYES:
		result.position = places[0]
		result.scale = Vector2.ONE * places[1]
	else:
		result.position = places[2]
		result.scale = Vector2.ONE * places[3]
		result.offset = Vector2(0, -32 if file == "bow" else -62)
	return result


## A head picture with the look on. `owner` keeps it alive.
static func picture(owner: Node, pet: PetData, look: Vector2i, face: Texture2D, size := 1.0) -> Texture2D:
	if look == Vector2i.ZERO:
		return face
	var page := SubViewport.new()
	page.size = Vector2i((face.get_size() + Vector2(0, MARGIN * 2)) * size)
	page.transparent_bg = true
	page.disable_3d = true
	page.render_target_update_mode = SubViewport.UPDATE_ONCE
	owner.add_child(page)
	var head := Sprite2D.new()
	head.texture = face
	head.centered = false
	head.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	head.material = coat(look.x)
	head.position = Vector2(0, MARGIN) * size
	head.scale = Vector2.ONE * size
	page.add_child(head)
	if look.y:
		head.add_child(_worn(pet.name, look.y))
	return page.get_texture()
