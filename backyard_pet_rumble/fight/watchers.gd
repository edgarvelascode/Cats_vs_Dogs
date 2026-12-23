class_name Watchers
extends Node2D
## Beaten pets looking on from behind the fence. They bob about and jump when a
## good hit lands.

const FACE := 92.0

var pets: Array[PetData] = []
var place := Location.YARD

var _faces: Array[TextureRect] = []
var _clock := 0.0
var _cheer := 0.0


func _ready() -> void:
	var ledge: Vector3 = Location.LEDGES[place]
	var top := Style.YARD_TOP + ledge.x * 0.8
	for i in pets.size():
		var x := Style.YARD_LEFT + 0.8 * lerpf(ledge.y, ledge.z, (i + 0.5) / pets.size())
		# The window ends at the edge, which hides everything below the chin.
		var window := Control.new()
		window.clip_contents = true
		window.position = Vector2(x - FACE * 0.7, top - FACE * 1.5)
		window.size = Vector2(FACE * 1.4, FACE * 1.5)
		window.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(window)
		var face := TextureRect.new()
		face.texture = pets[i].portrait
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		face.size = Vector2.ONE * FACE
		face.pivot_offset = face.size / 2.0
		face.flip_h = i >= pets.size() / 2.0
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		window.add_child(face)
		_faces.append(face)


func cheer(strength: float) -> void:
	_cheer = maxf(_cheer, strength)


func _process(delta: float) -> void:
	_clock += delta
	_cheer = move_toward(_cheer, 0.0, delta * 0.9)
	for i in _faces.size():
		var calm := sin(_clock * 1.7 + i * 1.9) * 5.0
		var jump := absf(sin(_clock * 11.0 + i * 0.8)) * 34.0 * _cheer
		_faces[i].position = Vector2(FACE * 0.2, FACE * 0.62 + calm - jump)
		_faces[i].rotation = sin(_clock * 2.3 + i) * 0.05
