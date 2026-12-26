class_name ClosetScreen
extends CanvasLayer
## Every pet in the game side by side, dressed the way it was left. Picking one
## opens its wardrobe.

signal back_wanted
signal pet_chosen(pet: PetData)

const TILE := Vector2(128, 182)
const SPACE := 9
const COLUMNS := 9

## The page is still at the same pet after its wardrobe.
static var _open_at := ""

## Only the ones that can be played. Nothing gives away that others exist.
var pets: Array[PetData] = []

var _rigs: Array[PetRig] = []
var _actors: Array[Fighter] = []


func _ready() -> void:
	add_child(Style.backdrop(preload("res://art/start.jpg"), Color(0.62, 0.58, 0.74)))
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var page := Control.new()
	page.custom_minimum_size = Vector2(1280, 720)
	center.add_child(page)
	var title := Style.label("Wardrobe", 60, Style.SUN, 22)
	title.position = Vector2(0, 8)
	title.size = Vector2(1280, 76)
	page.add_child(title)
	var back := Style.button("Back", Style.PAPER, 28)
	back.position = Vector2(40, 20)
	back.pressed.connect(go_back)
	page.add_child(back)

	var area := CenterContainer.new()
	area.position = Vector2(0, 96)
	area.size = Vector2(1280, 580)
	page.add_child(area)
	var grid := GridContainer.new()
	grid.columns = mini(COLUMNS, pets.size())
	grid.add_theme_constant_override("h_separation", SPACE)
	grid.add_theme_constant_override("v_separation", SPACE)
	area.add_child(grid)
	var first: Button
	for pet in pets:
		var tile := Style.card(TILE, 18)
		var name_tag := tile.get_node("Title") as Label
		name_tag.text = pet.name
		name_tag.z_index = 1 # Tails and feathers pass behind the name.
		var rig: PetRig = pet.rig.instantiate()
		rig.scale = Vector2.ONE * 0.5
		rig.position = Vector2(TILE.x / 2.0, TILE.y - 36.0)
		tile.add_child(rig)
		Wardrobe.dress(rig, pet.name, Wardrobe.look_of(pet.name))
		_rigs.append(rig)
		_actors.append(Fighter.new(pet))
		tile.pressed.connect(_choose.bind(pet))
		grid.add_child(tile)
		if not first or pet.name == _open_at:
			first = tile
	var hint := Style.label("Pick a pet to change what it wears.", 24, Style.PAPER, 12)
	hint.position = Vector2(0, 678)
	hint.size = Vector2(1280, 36)
	page.add_child(hint)
	first.grab_focus.call_deferred()


func _process(delta: float) -> void:
	for i in _rigs.size():
		_rigs[i].show_fighter(_actors[i], 0.0, 0.0, delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()


func go_back() -> void:
	_open_at = ""
	back_wanted.emit()


func _choose(pet: PetData) -> void:
	_open_at = pet.name
	Sound.play(preload("res://sounds/smack.wav"), 1.2, -4.0)
	pet_chosen.emit(pet)
