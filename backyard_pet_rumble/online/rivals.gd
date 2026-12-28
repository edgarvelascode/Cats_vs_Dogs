class_name Rivals
extends RefCounted
## The username, and how the fights against others went. All of it
## stays on this device, except the name and a random id, which rivals get to
## see, and the rounds won, which the server counts for the leaderboard.

const FILE := "user://online.cfg"
const LONGEST_NAME := 12
## Days before a username can be changed again.
const KEEP_DAYS := 30


static func my_name(from := FILE) -> String:
	var name: String = _open(from).get_value("me", "name", "")
	return "" if Words.is_ugly(name) else name


static func call_me(what: String, from := FILE) -> void:
	var saved := _open(from)
	if clean(what) != saved.get_value("me", "name", ""):
		saved.set_value("me", "name", clean(what))
		saved.set_value("me", "named_at", Time.get_unix_time_from_system())
	saved.save(from)


## Days until the username can be changed, or 0.
static func days_to_keep(from := FILE) -> int:
	var saved := _open(from)
	if my_name(from) == "":
		return 0
	var age: float = (Time.get_unix_time_from_system() - saved.get_value("me", "named_at", 0.0)) / 86400.0
	return clampi(ceili(KEEP_DAYS - age), 0, KEEP_DAYS)


## Tells players with the same name apart. Made up the first time.
static func my_id(from := FILE) -> String:
	var saved := _open(from)
	var id: String = saved.get_value("me", "id", "")
	if id == "":
		id = Crypto.new().generate_random_bytes(8).hex_encode()
		saved.set_value("me", "id", id)
		saved.save(from)
	return id


## Goes with the id, and only the server gets to see it. So nobody can win or
## change a name on the leaderboard for somebody else.
static func my_proof(from := FILE) -> String:
	var saved := _open(from)
	var proof: String = saved.get_value("me", "proof", "")
	if proof == "":
		proof = Crypto.new().generate_random_bytes(8).hex_encode()
		saved.set_value("me", "proof", proof)
		saved.save(from)
	return proof


## Starts over with no name and a new id. The record against others and the
## blocked players stay, only on this device.
static func forget_name(from := FILE) -> void:
	var saved := _open(from)
	if saved.has_section("me"):
		saved.erase_section("me")
	saved.save(from)


## Letters, digits and a few signs, and not too many of them.
static func clean(what: String) -> String:
	var fine := RegEx.create_from_string("[^\\p{Latin}0-9 _.'-]").sub(what, "", true)
	return " ".join(fine.split(" ", false)).left(LONGEST_NAME).strip_edges()


## A name from the other side, made fit to show.
static func shown(what: String) -> String:
	var name := clean(what)
	return Style.say("Rival") if name == "" or Words.is_ugly(name) else name


static func is_blocked(id: String, from := FILE) -> bool:
	return id != "" and _open(from).has_section_key("blocked", id)


static func block(id: String, who: String, on := true, from := FILE) -> void:
	var saved := _open(from)
	if on:
		saved.set_value("blocked", id, who)
	elif saved.has_section_key("blocked", id):
		saved.erase_section_key("blocked", id)
	saved.save(from)


static func blocked(from := FILE) -> PackedStringArray:
	var saved := _open(from)
	return saved.get_section_keys("blocked") if saved.has_section("blocked") else PackedStringArray()


static func count(id: String, who: String, has_won: bool, from := FILE) -> void:
	if id == "":
		return
	var saved := _open(from)
	var past: Dictionary = saved.get_value("rivals", id, {})
	saved.set_value("rivals", id, {
		"name": who,
		"wins": past.get("wins", 0) + int(has_won),
		"losses": past.get("losses", 0) + int(not has_won),
		"last": Time.get_unix_time_from_system(),
	})
	saved.save(from)


## Wins and losses against one player.
static func against(id: String, from := FILE) -> Vector2i:
	var past: Dictionary = _open(from).get_value("rivals", id, {})
	return Vector2i(past.get("wins", 0), past.get("losses", 0))


## Wins and losses against everybody.
static func total(from := FILE) -> Vector2i:
	var result := Vector2i.ZERO
	for rival in everybody(from):
		result += Vector2i(rival.wins, rival.losses)
	return result


## Every rival so far, the latest one first.
static func everybody(from := FILE) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var saved := _open(from)
	if saved.has_section("rivals"):
		for id in saved.get_section_keys("rivals"):
			result.append(saved.get_value("rivals", id).merged({ "id": id }))
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.last > b.last)
	return result


static func in_words(score: Vector2i) -> String:
	return Style.say("1 win" if score.x == 1 else "%d wins").replace("%d", str(score.x)) + ", " + Style.say("1 loss" if score.y == 1 else "%d losses").replace("%d", str(score.y))


static func _open(from: String) -> ConfigFile:
	var saved := ConfigFile.new()
	saved.load(from)
	return saved
