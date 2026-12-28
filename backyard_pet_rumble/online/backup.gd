class_name Backup
extends RefCounted
## A copy of all progress on the online server, under a code that brings it back
## on another phone. Once there is a code, the copy keeps itself up to date.

const FILE := "user://backup.cfg"
const LENGTH := 12
const PROBLEMS := {
	"offline": "Can't reach the server. Are you online?",
	"unknown": "There is no backup with that code.",
	"slow": "Too many tries. Wait an hour and try again.",
}

static var _is_busy := false


static func code() -> String:
	return _saved().get_value("backup", "code", "")


## Four letters at a time are easier to read.
static func in_groups(plain: String) -> String:
	var groups: Array[String] = []
	for at in range(0, plain.length(), 4):
		groups.append(plain.substr(at, 4))
	return "-".join(groups)


## What somebody typed, without spaces and signs.
static func tidy(typed: String) -> String:
	return RegEx.create_from_string("[^A-Z0-9]").sub(typed.to_upper(), "", true).left(LENGTH)


## Saves the first copy. `then` gets what went wrong, or nothing.
static func start(owner: Node, then: Callable) -> void:
	var data := Progress.collect()
	Server.ask(owner, "backup", { "do": "new", "data": data }, func(said: Dictionary) -> void:
		if not said.has("error"):
			_keep(str(said.get("code", "")), int(said.get("rev", 0)), data)
		then.call(_problem(said)))


## Saves again if anything has changed. Call it now and then.
static func keep_up(owner: Node, then := Callable()) -> void:
	var data := Progress.collect()
	if code() == "" or _is_busy or not Progress.exists() or JSON.stringify(data).md5_text() == _saved().get_value("backup", "digest", ""):
		if then:
			then.call("")
		return
	_is_busy = true
	var rev: int = _saved().get_value("backup", "rev", 0)
	owner.tree_exiting.connect(func() -> void: _is_busy = false, CONNECT_ONE_SHOT)
	Server.ask(owner, "backup", { "do": "save", "code": code(), "rev": rev, "data": data }, func(said: Dictionary) -> void:
		_is_busy = false
		if not said.has("error"):
			_keep(code(), rev, data)
		elif said.error in ["moved", "unknown"]:
			# Another phone has taken over, or nobody used it for a year.
			forget()
		if then:
			then.call(_problem(said)))


## Fetches the copy with this code and replaces what is on this device.
static func take(owner: Node, from: String, then: Callable) -> void:
	Server.ask(owner, "backup", { "do": "take", "code": from }, func(said: Dictionary) -> void:
		var data: Variant = said.get("data")
		if not said.has("error") and data is Dictionary:
			Progress.restore(data)
			_keep(from, int(said.get("rev", 0)), Progress.collect())
		then.call(_problem(said)))


## The copy stays on the server, but this phone doesn't add to it anymore.
static func forget() -> void:
	DirAccess.remove_absolute(FILE)


## Has the server delete everything about this player, the copy too. `then` gets
## what went wrong, or nothing.
static func delete_everything(owner: Node, then: Callable) -> void:
	Server.ask(owner, "forget", { "me": Rivals.my_id(), "proof": Rivals.my_proof(), "code": code() }, func(said: Dictionary) -> void:
		if not said.has("error"):
			Rivals.forget_name()
			forget()
		then.call(_problem(said)))


static func _problem(said: Dictionary) -> String:
	return PROBLEMS.get(said.error, "That didn't work. Try again later.") if said.has("error") else ""


static func _keep(which: String, rev: int, data: Dictionary) -> void:
	var saved := ConfigFile.new()
	saved.set_value("backup", "code", which)
	saved.set_value("backup", "rev", rev)
	saved.set_value("backup", "digest", JSON.stringify(data).md5_text())
	saved.set_value("backup", "saved_at", Time.get_unix_time_from_system())
	saved.save(FILE)


static func _saved() -> ConfigFile:
	var saved := ConfigFile.new()
	saved.load(FILE)
	return saved
