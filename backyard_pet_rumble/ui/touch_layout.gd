class_name TouchLayout
extends RefCounted
## Where the player wants the on-screen buttons, how big and how clear.

const FILE := "user://touch.cfg"
const SIZES := Vector2(0.7, 1.4)
const FADES := Vector2(0.2, 1.0)
## Distance from the bottom right corner, or from the bottom left one for the
## stick. A left-handed layout swaps the two.
const HOME := {
	"toss": Vector2(424, 88), "quick": Vector2(286, 92), "heavy": Vector2(142, 92),
	"special": Vector2(212, 216), "guard": Vector2(78, 224), "big_move": Vector2(344, 220),
	"swap": Vector2(452, 204),
	"stick": Vector2(170, 160),
}

static var spots := HOME.duplicate()
static var size := 1.0
static var fade := 0.8
static var is_left_handed := false
static var _is_loaded := false


static func ensure_loaded() -> void:
	if _is_loaded:
		return
	_is_loaded = true
	var saved := ConfigFile.new()
	if saved.load(FILE) != OK:
		return
	size = clampf(saved.get_value("buttons", "size", size), SIZES.x, SIZES.y)
	fade = clampf(saved.get_value("buttons", "fade", fade), FADES.x, FADES.y)
	is_left_handed = saved.get_value("buttons", "left_handed", false)
	for what: String in HOME:
		spots[what] = saved.get_value("spots", what, HOME[what])


static func save() -> void:
	var saved := ConfigFile.new()
	saved.set_value("buttons", "size", size)
	saved.set_value("buttons", "fade", fade)
	saved.set_value("buttons", "left_handed", is_left_handed)
	for what: String in spots:
		saved.set_value("spots", what, spots[what])
	saved.save(FILE)


static func reset() -> void:
	spots = HOME.duplicate()
	size = 1.0
	fade = 0.8
	is_left_handed = false
