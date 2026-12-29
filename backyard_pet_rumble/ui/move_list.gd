class_name MoveList
extends RefCounted
## The table in the pause menu: every control, and what this pet does with it.

const ROWS: Array[Array] = [
	["Move, tap twice to dash", ["left", "right"]],
	["Hop", ["hop"]],
	["Guard (hold)", ["guard"]],
]
## Only in fights where there is a partner.
const SWAP: Array = ["Swap partner (tag team)", ["swap"]]
## How to do each of a pet's moves, and which control that takes.
const MOVES := {
	"quick": ["Quick", "quick"], "heavy": ["Heavy", "heavy"], "toss": ["Toss, up to 3", "toss"],
	"special_1": ["Special", "special"], "special_2": ["Toward + Special", "special"],
	"big_move": ["Big Move, full meter", "big_move"],
}


## `pets` holds one pet, or two for two people on one device.
static func build(pets: Array[PetData], by_touch: bool, is_tag := false) -> Control:
	var grid := GridContainer.new()
	var two := pets.size() == 2
	var has_keys := not (two and by_touch)
	grid.columns = (5 if has_keys else 3) if two else 4
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 2)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if two:
		_add(grid, "")
		for pet in pets:
			if has_keys:
				_add(grid, "")
			_add(grid, pet.name, Style.HEAVY)
	for row: Array in ROWS + ([SWAP] if is_tag else []):
		_add(grid, row[0])
		for player in pets.size():
			if has_keys:
				_add(grid, _keys(row[1], player, by_touch), Style.SPECIAL)
			_add(grid, "")
			if not two:
				_add(grid, "")
	for id: String in MOVES:
		_add(grid, MOVES[id][0])
		for player in pets.size():
			var move: MoveData = pets[player].get(id)
			if has_keys:
				_add(grid, _keys([MOVES[id][1]], player, by_touch), Style.SPECIAL)
			_add(grid, move.title, Style.HEAVY)
			if not two:
				_add(grid, effect(move, pets[player]), Style.GUARD)
	return grid


## What a move does, in a few words.
static func effect(move: MoveData, pet: PetData) -> String:
	var first := ""
	match move.kind:
		MoveData.Kind.STRIKE:
			first = "Hits from a step away" if move.reach >= 18.0 else "Hits up close"
		MoveData.Kind.TOSS:
			first = "Flies across the yard"
			if move.path == MoveData.Path.RETURN:
				first = "Comes back for a second hit"
			elif move.uses_stash:
				first = "Spits out every saved seed"
			elif move.shots > 1:
				first = Style.say("Throws %d at once") % move.shots
		MoveData.Kind.LUNGE:
			first = "Leaps over tosses" if move.leap > 0.0 else "Charges at your rival"
		MoveData.Kind.TRAP:
			first = "Leaves a stink cloud" if move.is_cloud else "Leaves a trap on the ground"
		MoveData.Kind.TUCK:
			first = "Heals you and softens hits"
		MoveData.Kind.COPY:
			first = "Repeats your rival's last special"
	var also := ""
	if move.breaks_guard or move == pet.big_move and move.breaks_guard:
		also = "Breaks Guard"
	elif move.lock > 0.0:
		also = "Locks specials"
	elif move.slow > 0.0:
		also = "Slows"
	return Style.say(first) + (". " + Style.say(also) if also else "")


static func _keys(controls: Array, player: int, by_touch: bool) -> String:
	return "  ".join(controls.map(func(control: String) -> String:
		return Style.say(TouchControls.HOW[control]) if by_touch else Controls.key_name(player, control)))


static func _add(grid: Control, text: String, color := Style.INK) -> void:
	var label := Style.label(text, 23, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	grid.add_child(label)
