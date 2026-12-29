class_name Wardrobe
extends RefCounted
## Colors and things to wear. They are earned by winning, and they change
## nothing but looks. A look is a Vector2i: the color and the suit in one number,
## see outfit() and with_belt(), then what is worn on the head and around the
## neck, see neat().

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
enum By { NOTHING, WINS, DAILY, RUSH, SEASON, BADGES }
## Name, picture, what opens it and how much of that. Glasses go on the eyes.
## Things from a season also have its year and what to count, see Season.count().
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
	["Santa hat '26", "santa_26", By.SEASON, 1, 2026, "fights"],
	["Antlers '26", "antlers_26", By.SEASON, 1, 2026, "challenges"],
	["Midnight hat '26", "midnight_26", By.SEASON, 1, 2026, "parties"],
	["Headphones", "headphones", By.BADGES, 3],
	["Flower crown", "flowers", By.BADGES, 6],
	["Pirate hat", "pirate", By.BADGES, 10],
	["Halo", "halo", By.BADGES, 14],
]
## Champion belts, worn around the middle. Every achievement counts.
const BELTS: Array[Array] = [
	["No belt", "", By.NOTHING, 0],
	["Bronze belt", "belt_bronze", By.BADGES, 5],
	["Silver belt", "belt_silver", By.BADGES, 11],
	["Gold belt", "belt_gold", By.BADGES, 16],
]
## The same for suits, then the colors of the sleeves and the cuffs. There can be
## nine of them, because the online server only passes on numbers up to 99.
const SUITS: Array[Array] = [
	["No suit", "", By.NOTHING, 0],
	["Santa suit '26", "santa_suit_26", By.SEASON, 3, 2026, "climbs", Color("e23338"), Color("fffdf6")],
	["Midnight suit '26", "midnight_suit_26", By.SEASON, 3, 2026, "challenges", Color("3f3a8c"), Color("ffcf3a")],
]
## Frames for the username and for the life bar. Frames draws them.
const NAME_FRAMES: Array[Array] = [
	["No frame", "", By.NOTHING, 0],
	["Name frame '26", "", By.SEASON, 1, 2026, "climbs"],
]
const BAR_FRAMES: Array[Array] = [
	["No frame", "", By.NOTHING, 0],
	["Life bar frame '26", "", By.SEASON, 1, 2026, "cups"],
]
const SEASON_GOALS := {
	"fights": "Finish a fight during the holidays",
	"parties": "Finish a fight between December 26 and January 6",
	"challenges": "Win a holiday challenge",
	"climbs": "Win a fight in the holiday cup",
	"cups": "Win the holiday cup",
}
## For more than one of them.
const SEASON_COUNTS := {
	"challenges": "Win %d holiday challenges (%d so far)",
	"climbs": "Win %d fights in the holiday cup (%d so far)",
}
## The parts of a rig that wear the suit.
const TORSOS: Array[String] = ["Body", "Coils"]
const ON_EYES: Array[String] = ["specs", "shades"]
## How each head picture is shaped: the middle and the height of the crown, how
## wide the skull is there, the two eyes, the two sides of the head and how high
## up headphones sit on them, then how far a hat leans.
const FITS := {
	"Axel": [305, 72, 400, Vector2(232, 230), Vector2(425, 226), 95, 515, 225, 0.0],
	"Bandit": [270, 47, 360, Vector2(195, 213), Vector2(365, 210), 60, 455, 215, 0.0],
	"Biscuit": [255, 97, 390, Vector2(190, 262), Vector2(362, 257), 52, 457, 255, 0.0],
	"Boulder": [208, 6, 390, Vector2(140, 168), Vector2(320, 165), 36, 399, 170, 0.0],
	"Cinder": [275, 63, 330, Vector2(205, 224), Vector2(384, 222), 72, 486, 225, 0.0],
	"Crumbs": [220, 55, 370, Vector2(155, 214), Vector2(322, 210), 34, 397, 215, 0.0],
	"Echo": [200, 88, 350, Vector2(135, 248), Vector2(324, 244), 32, 365, 240, 0.0],
	"Fizz": [245, 168, 290, Vector2(282, 270), Vector2(450, 265), 165, 570, 270, -0.3],
	"Flurry": [265, 40, 380, Vector2(200, 200), Vector2(374, 195), 40, 495, 205, 0.0],
	"Iggy": [245, 66, 380, Vector2(180, 220), Vector2(358, 218), 46, 436, 232, 0.0],
	"Marmalade": [225, 22, 360, Vector2(160, 195), Vector2(335, 192), 40, 395, 195, 0.0],
	"Matilda": [228, 146, 310, Vector2(168, 295), Vector2(330, 292), 45, 429, 300, 0.0],
	"Midas": [300, 162, 340, Vector2(235, 325), Vector2(432, 320), 102, 474, 325, 0.0],
	"Monty": [205, 6, 370, Vector2(140, 168), Vector2(328, 163), 34, 378, 165, 0.0],
	"Peanut": [312, 16, 360, Vector2(246, 182), Vector2(412, 178), 105, 520, 185, 0.0],
	"Petunia": [205, 6, 370, Vector2(140, 178), Vector2(315, 175), 34, 372, 180, 0.0],
	"Pocket": [258, 46, 360, Vector2(195, 222), Vector2(358, 220), 35, 482, 212, 0.0],
	"Rattles": [305, 97, 340, Vector2(253, 255), Vector2(417, 250), 90, 535, 240, 0.0],
	"Nine": [245, 118, 370, Vector2(180, 272), Vector2(348, 270), 48, 442, 270, 0.0],
	"Bubbles": [255, 6, 370, Vector2(195, 272), Vector2(340, 268), 34, 474, 235, 0.0],
	"Count Nibbles": [282, 110, 320, Vector2(205, 280), Vector2(366, 277), 78, 482, 280, 0.0],
	"Patches": [285, 150, 350, Vector2(216, 318), Vector2(394, 314), 94, 474, 320, 0.0],
	"Saint Nip": [262, 72, 330, Vector2(175, 265), Vector2(330, 260), 45, 468, 270, 0.0],
	"Sniffles": [268, 143, 290, Vector2(198, 300), Vector2(348, 298), 76, 494, 300, 0.0],
	"Tiny": [200, 6, 340, Vector2(158, 168), Vector2(325, 163), 31, 420, 165, 0.0],
	"Twinkle": [232, 146, 290, Vector2(238, 312), Vector2(405, 306), 102, 496, 312, -0.25],
	"Velvet": [250, 22, 360, Vector2(175, 205), Vector2(342, 200), 33, 457, 200, 0.0],
}
## For each hat: the point of its picture that rests on the head, how wide it is
## in the picture, how wide it is on a head as a share of the skull, and how far
## below the crown it comes down, as a share of the same.
const HATS := {
	"cap": [Vector2(112, 208), 165.0, 0.64, 0.11],
	"beanie": [Vector2(119, 208), 186.0, 0.68, 0.14],
	"cowboy": [Vector2(119, 203), 228.0, 0.9, 0.13],
	"crown": [Vector2(120, 210), 196.0, 0.48, 0.07],
	"party": [Vector2(121, 205), 116.0, 0.3, 0.05],
	"santa_26": [Vector2(112, 210), 185.0, 0.66, 0.13],
	"antlers_26": [Vector2(125, 205), 180.0, 0.66, 0.11],
	"midnight_26": [Vector2(119, 208), 232.0, 0.64, 0.09],
	"flowers": [Vector2(120, 196), 212.0, 0.76, 0.12],
	"pirate": [Vector2(119, 196), 220.0, 0.84, 0.13],
	"halo": [Vector2(120, 182), 186.0, 0.58, -0.05],
	"bow": [Vector2(119, 150), 204.0, 0.34, 0.09],
}
## Where a head picture sits on the neck.
const NECKS := {
	"Axel": Vector2(302, 338),
	"Bandit": Vector2(254, 319),
	"Biscuit": Vector2(253, 368),
	"Boulder": Vector2(203, 274),
	"Cinder": Vector2(267, 334),
	"Crumbs": Vector2(217, 323),
	"Echo": Vector2(197, 361),
	"Fizz": Vector2(344, 371),
	"Flurry": Vector2(260, 311),
	"Iggy": Vector2(238, 333),
	"Marmalade": Vector2(224, 299),
	"Matilda": Vector2(226, 403),
	"Midas": Vector2(297, 435),
	"Monty": Vector2(197, 277),
	"Peanut": Vector2(307, 291),
	"Petunia": Vector2(206, 282),
	"Pocket": Vector2(255, 322),
	"Rattles": Vector2(311, 366),
	"Nine": Vector2(241, 382),
	"Bubbles": Vector2(250, 375),
	"Count Nibbles": Vector2(274, 387),
	"Patches": Vector2(282, 425),
	"Saint Nip": Vector2(248, 372),
	"Sniffles": Vector2(264, 409),
	"Tiny": Vector2(224, 288),
	"Twinkle": Vector2(291, 417),
	"Velvet": Vector2(238, 317),
}
## Room for a hat above a head picture. The same goes below, so the middle
## stays the middle.
const MARGIN := 185

## Body picture -> the part of it that isn't empty.
static var _areas := {}


static func look_of(id: String) -> Vector2i:
	var look := checked(_saved().get_value("looks", id, Vector2i.ZERO))
	var collar := collar_of(look)
	if collar:
		# Silver turns into gold once that is won, and a lost one comes off.
		look = with_collar(look, PetCollar.best(id, PetCollar.cup_of(collar)))
	return look


## Anything unknown, say from a newer game on the other side, is left out.
static func checked(look: Variant) -> Vector2i:
	if look is not Vector2i:
		return Vector2i.ZERO
	var color := color_of(look)
	var suit := suit_of(look)
	var belt := belt_of(look)
	if look.x < 0 or color >= COLORS.size() or suit >= SUITS.size() or belt >= BELTS.size():
		color = 0
		suit = 0
		belt = 0
	var item := item_of(look)
	var collar := collar_of(look)
	if look.y < 0 or item >= ITEMS.size() or collar >= PetCollar.COUNT:
		item = 0
		collar = 0
	return Vector2i(outfit(color, suit) + belt * 100, neat(item, collar))


## The color and the suit in one number. Older versions of the game only knew
## the color, and the online server knows no third number.
static func outfit(color: int, suit: int) -> int:
	return color + suit * 10


static func color_of(look: Vector2i) -> int:
	return look.x % 10


static func suit_of(look: Vector2i) -> int:
	return look.x / 10 % 10


static func belt_of(look: Vector2i) -> int:
	return look.x / 100


static func with_belt(look: Vector2i, belt: int) -> Vector2i:
	return Vector2i(look.x % 100 + belt * 100, look.y)


## What is on the head and the collar in one number.
static func neat(item: int, collar: int) -> int:
	return item + collar * 100


static func item_of(look: Vector2i) -> int:
	return look.y % 100


## Which collar is worn, see PetCollar.
static func collar_of(look: Vector2i) -> int:
	return look.y / 100


static func with_item(look: Vector2i, item: int) -> Vector2i:
	return Vector2i(look.x, neat(item, collar_of(look)))


static func with_collar(look: Vector2i, collar: int) -> Vector2i:
	return Vector2i(look.x, neat(item_of(look), collar))


## The frames that are in use: for the name, then for the life bar.
static func frames() -> Vector2i:
	return checked_frames(_saved().get_value("frames", "mine", Vector2i.ZERO))


static func checked_frames(what: Variant) -> Vector2i:
	if what is not Vector2i:
		return Vector2i.ZERO
	return Vector2i(what.x if what.x in range(NAME_FRAMES.size()) else 0, what.y if what.y in range(BAR_FRAMES.size()) else 0)


static func hang(what: Vector2i) -> void:
	var saved := _saved()
	saved.set_value("frames", "mine", what)
	saved.save(FILE)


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
	return is_open(ITEMS[item])


## Whether a row from one of the lists has been earned.
static func is_open(what: Array) -> bool:
	return _so_far(what) >= what[3]


## Things from a season that is over only show up for those who have them.
static func is_on_offer(what: Array) -> bool:
	return what[2] != By.SEASON or is_open(what) or Season.is_on() and Season.year() == what[4]


static func item_goal(item: int) -> String:
	return goal(ITEMS[item])


## What it takes to open this one, in a few words.
static func goal(what: Array) -> String:
	match what[2]:
		By.SEASON:
			return Style.say(SEASON_GOALS[what[5]]) if what[3] == 1 else Style.say(SEASON_COUNTS[what[5]]) % [what[3], _so_far(what)]
		By.WINS:
			return Style.say("Win %d fights (%d so far)") % [what[3], all_wins()]
		By.DAILY:
			return Style.say("Win a daily challenge") if what[3] == 1 else Style.say("Win %d daily challenges (%d so far)") % [what[3], Daily.wins()]
		By.RUSH:
			return Style.say("Beat %d in one Boss Rush (best: %d)") % [what[3], Rush.record()]
		By.BADGES:
			return Style.say("Earn %d achievements (%d so far)") % [what[3], Badges.earned()]
	return ""


static func color_goal(id: String, color: int) -> String:
	return Style.say("Win %d fights with %s (%d so far)") % [COLORS[color][1], id, wins(id)]


static func _so_far(what: Array) -> int:
	match what[2]:
		By.SEASON:
			return Season.count(what[5], what[4])
		By.WINS:
			return all_wins()
		By.DAILY:
			return Daily.wins()
		By.RUSH:
			return Rush.record()
		By.BADGES:
			return Badges.earned()
	return 0


## Everything that is open right now for this pet. Compare two of these to see
## what a win has opened.
static func open_names(id: String) -> Array[String]:
	var result: Array[String] = []
	for i in range(1, COLORS.size()):
		if is_color_open(id, i):
			result.append(Style.say("%s for %s") % [Style.say(COLORS[i][0]), id])
	for list: Array[Array] in [ITEMS, BELTS, SUITS, NAME_FRAMES, BAR_FRAMES]:
		for what in list.slice(1):
			if is_open(what):
				result.append(Style.say(what[0]))
	for cup: Ladder.Cup in Ladder.Cup.values():
		var collar := PetCollar.best(id, cup)
		if collar:
			result.append(PetCollar.title(collar))
	for i in Badges.LIST.size():
		if Badges.is_earned(i):
			result.append(Style.say("Achievement: %s") % Style.say(Badges.LIST[i][0]))
	return result


## What a few more wins with this pet open next, in words. Empty when everything
## that takes wins is open.
static func next_prize(id: String) -> String:
	var least := 0
	var prize := ""
	for color in COLORS:
		var missing: int = color[1] - wins(id)
		if missing > 0 and (prize == "" or missing < least):
			least = missing
			prize = Style.say("%s color for %s") % [Style.say(color[0]), id]
	for what in ITEMS:
		var missing: int = what[3] - all_wins() if what[2] == By.WINS else 0
		if missing > 0 and (prize == "" or missing < least):
			least = missing
			prize = Style.say(what[0])
	if prize == "":
		return ""
	return Style.say("1 more win opens: %s" if least == 1 else "%d more wins open: %s").replace("%d", str(least)).replace("%s", prize)


## The picture of something that open_names() tells, or null.
static func picture_of(prize: String) -> Texture2D:
	for list: Array[Array] in [ITEMS, BELTS, SUITS]:
		for what in list:
			if what[1] and Style.say(what[0]) == prize:
				return load("res://art/%s/%s.png" % ["suits" if list == SUITS else "wear", what[1]])
	return null


## Wins of every pet that has any.
static func wins_by_pet() -> Array:
	var saved := _saved()
	if not saved.has_section("wins"):
		return []
	return Array(saved.get_section_keys("wins")).map(func(id: String) -> int: return saved.get_value("wins", id))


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


## Cloth for a body picture, which it fills from edge to edge.
static func cloth(suit: Array, body: Texture2D) -> ShaderMaterial:
	var result := ShaderMaterial.new()
	result.shader = preload("res://ui/suit.gdshader")
	result.set_shader_parameter("cloth", load("res://art/suits/%s.png" % suit[1]))
	var used := _used(body)
	result.set_shader_parameter("area", Vector4(used.position.x, used.position.y, used.end.x, used.end.y) / Vector4(body.get_width(), body.get_height(), body.get_width(), body.get_height()))
	return result


static func _sleeve(suit: Array, limb: PetLimb) -> ShaderMaterial:
	var result := ShaderMaterial.new()
	result.shader = preload("res://ui/suit.gdshader")
	result.set_shader_parameter("is_sleeve", true)
	result.set_shader_parameter("sleeve", suit[6])
	result.set_shader_parameter("cuff", suit[7])
	var end := limb.limb_end / limb.limb.get_height()
	result.set_shader_parameter("ends", Vector2(end * 0.79, end * 0.97))
	return result


## Puts on one of SUITS, or something else that is described like one.
static func put_on(rig: PetRig, suit: Array) -> void:
	for part in rig.get_node("Parts").get_children():
		if part is PetLimb:
			# A snake's neck and tail stay bare.
			(part as PetLimb).dress(_sleeve(suit, part) if suit[1] and rig is UprightRig else null)
		if part.name not in TORSOS:
			continue
		var body := part as Sprite2D
		if body.has_node("Suit"):
			var old := body.get_node("Suit")
			body.remove_child(old)
			old.queue_free()
		if suit[1]:
			var worn := Sprite2D.new()
			worn.name = "Suit"
			worn.texture = body.texture
			worn.centered = body.centered
			worn.offset = body.offset
			worn.material = cloth(suit, body.texture)
			body.add_child(worn)


## Call once the rig is in the tree. Doing it again changes the look.
static func dress(rig: PetRig, id: String, look: Vector2i) -> void:
	var material := coat(color_of(look))
	if rig.has_node("Parts/Collar"):
		var old := rig.get_node("Parts/Collar")
		old.get_parent().remove_child(old)
		old.queue_free()
	put_on(rig, SUITS[suit_of(look)])
	for part in rig.get_node("Parts").get_children():
		if part != rig._held:
			(part as CanvasItem).material = material
	_buckle(rig, belt_of(look))
	var head: Sprite2D = rig.get_node("Parts/Head")
	if head.has_node("Worn"):
		var old := head.get_node("Worn")
		head.remove_child(old)
		old.queue_free()
	if item_of(look):
		var worn := _worn(id, item_of(look))
		worn.position += head.offset
		head.add_child(worn)
	if collar_of(look):
		var collar := PetCollar.worn(id, collar_of(look))
		collar.head = head
		# Close under the chin with the tag to one side, clear of the raised hand.
		collar.aside = -0.5
		collar.size = 70.0
		collar.drop -= 6.0
		rig.get_node("Parts").add_child(collar)


## A belt goes around the lower part of the body.
static func _buckle(rig: PetRig, belt: int) -> void:
	var parts := rig.get_node("Parts")
	if parts.has_node("Belt"):
		var old := parts.get_node("Belt")
		parts.remove_child(old)
		old.queue_free()
	if not belt:
		return
	for name: String in TORSOS:
		if not parts.has_node(name):
			continue
		var body := parts.get_node(name) as Sprite2D
		var used := _used(body.texture)
		var worn := PetBelt.new()
		worn.name = "Belt"
		worn.body = body
		worn.texture = load("res://art/wear/%s.png" % BELTS[belt][1])
		worn.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var corner := body.offset - (body.texture.get_size() / 2.0 if body.centered else Vector2.ZERO)
		# Low on the waist, under the head and behind the hand in front.
		var wide := minf(used.size.x * 0.82, 172.0) / worn.texture.get_width()
		worn.at = Transform2D(0.0, Vector2(wide, wide * 0.82), 0.0, corner + used.position + used.size * Vector2(0.5, 0.82))
		parts.add_child(worn)
		parts.move_child(worn, parts.get_node("Head").get_index())
		return


## The part of a picture that isn't empty.
static func _used(body: Texture2D) -> Rect2:
	if body not in _areas:
		var picture := body.get_image()
		if picture.is_compressed():
			picture.decompress()
		_areas[body] = Rect2(picture.get_used_rect())
	return _areas[body]


## Something to wear, placed for a head picture with its corner at (0, 0).
static func _worn(id: String, item: int) -> Node2D:
	var file: String = ITEMS[item][1]
	# Bandit's twin looks just like Bandit.
	var fit: Array = FITS.get(id, FITS.Bandit)
	var middle: float = fit[0]
	var crown: float = fit[1]
	var skull: float = fit[2]
	var left_eye: Vector2 = fit[3]
	var right_eye: Vector2 = fit[4]
	if file == "headphones":
		var phones := PetHeadphones.new()
		phones.name = "Worn"
		phones.left = Vector2(fit[5], fit[7])
		phones.right = Vector2(fit[6], fit[7])
		phones.crown = Vector2(middle, crown)
		phones.skull = skull
		return phones
	var result := Sprite2D.new()
	result.name = "Worn"
	result.texture = load("res://art/wear/%s.png" % file)
	result.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if file in ON_EYES:
		# The middle of each glass goes over the middle of an eye.
		var apart := right_eye - left_eye
		result.position = (left_eye + right_eye) / 2.0
		result.scale = Vector2.ONE * (apart.length() / 110.0)
		result.rotation = apart.angle()
		result.offset = Vector2(0, 0)
		return result
	var hat: Array = HATS[file]
	var rest: Vector2 = hat[0]
	# A hat rests on the crown and stays clear of the eyes.
	var down := minf(crown + skull * hat[3], minf(left_eye.y, right_eye.y) - 66.0)
	result.position = Vector2(middle, down)
	result.scale = Vector2.ONE * (skull * hat[2] / hat[1])
	result.offset = result.texture.get_size() / 2.0 - rest
	result.rotation = fit[8]
	if file == "bow":
		# A bow is tied to one side.
		result.position.x -= skull * 0.24
		result.rotation = -0.3
	return result


## Puts one of ITEMS on for a show, on top of whatever is there. Returns it.
static func lend(rig: PetRig, id: String, file: String) -> Node2D:
	var head: Sprite2D = rig.get_node("Parts/Head")
	var worn := _worn(id, ITEMS.find_custom(func(item: Array) -> bool: return item[1] == file))
	worn.name = "Lent"
	worn.position += head.offset
	head.add_child(worn)
	return worn


## Where the two eyes are in a head picture.
static func eyes_of(id: String) -> Array[Vector2]:
	var fit: Array = FITS.get(id, FITS.Bandit)
	return [fit[3], fit[4]]


## A head picture with the look on. `owner` keeps it alive.
static func picture(owner: Node, pet: PetData, look: Vector2i, face: Texture2D, size := 1.0) -> Texture2D:
	if color_of(look) == 0 and look.y == 0:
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
	head.material = coat(color_of(look))
	head.position = Vector2(0, MARGIN) * size
	head.scale = Vector2.ONE * size
	page.add_child(head)
	if item_of(look):
		head.add_child(_worn(pet.name, item_of(look)))
	if collar_of(look):
		var collar := PetCollar.worn(pet.name, collar_of(look))
		collar.position = NECKS.get(pet.name, NECKS.Bandit)
		head.add_child(collar)
	return page.get_texture()
