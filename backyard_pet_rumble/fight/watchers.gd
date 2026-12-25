class_name Watchers
extends Node2D
## Beaten pets, and those of other players in the cup, looking on from behind
## something. They bob about and jump when a good hit lands.

const FACE := 92.0
## Share of a face that stays behind the edge.
const CHIN := 0.13
## Room above a face, for hats and for jumping.
const ABOVE := FACE * 1.1

var pets: Array[PetData] = []
## What they wear and who plays them, if anybody. Both may be shorter than `pets`.
var looks: Array[Vector2i] = []
var names: Array[String] = []
var place := Location.YARD

var _faces: Array[TextureRect] = []
## Where each face rests, so that the edge covers its chin.
var _rests: Array[float] = []
var _clock := 0.0
var _cheer := 0.0


func _ready() -> void:
	var seats := Location.seats(place, pets.size())
	for i in pets.size():
		var seat := Vector2(Style.YARD_LEFT, Style.YARD_TOP) + seats[i] * 0.8
		# The window ends at the edge, which hides everything below the chin.
		var window := Control.new()
		window.clip_contents = true
		window.position = seat - Vector2(FACE * 0.7, FACE + ABOVE)
		window.size = Vector2(FACE * 1.4, FACE + ABOVE)
		window.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(window)
		var face := TextureRect.new()
		var look := looks[i] if i < looks.size() else Vector2i.ZERO
		face.texture = Wardrobe.picture(self, pets[i], look, pets[i].portrait, 0.6)
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		# A picture with a hat has empty space above and below the face.
		var plain := pets[i].portrait.get_size() * (1.0 if face.texture == pets[i].portrait else 0.6)
		var space := (face.texture.get_height() - plain.y) / 2.0 / plain.y * FACE
		face.size = Vector2(FACE, FACE + space * 2.0)
		face.pivot_offset = face.size / 2.0
		face.flip_h = i >= pets.size() / 2.0
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		window.add_child(face)
		_faces.append(face)
		var drawing := pets[i].portrait.get_image()
		var chin := drawing.get_used_rect().end.y / float(drawing.get_height())
		_rests.append(ABOVE + FACE * (1.0 + CHIN - chin) - space)
		if i < names.size() and names[i]:
			var tag := Style.label(names[i], 17, Style.PAPER, 8)
			tag.position = seat + Vector2(-FACE, 2)
			tag.size = Vector2(FACE * 2.0, 24)
			tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(tag)


func cheer(strength: float) -> void:
	_cheer = maxf(_cheer, strength)


func _process(delta: float) -> void:
	_clock += delta
	_cheer = move_toward(_cheer, 0.0, delta * 0.9)
	for i in _faces.size():
		var calm := sin(_clock * 1.7 + i * 1.9) * 5.0
		var jump := absf(sin(_clock * 11.0 + i * 0.8)) * 34.0 * _cheer
		_faces[i].position = Vector2(FACE * 0.2, _rests[i] + calm - jump)
		_faces[i].rotation = sin(_clock * 2.3 + i) * 0.05
