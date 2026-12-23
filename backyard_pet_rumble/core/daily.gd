class_name Daily
extends RefCounted
## The challenge of the day: two pets, a place and a Twist. Everybody gets the
## same one on the same date.

const FILE := "user://daily.cfg"

var pet: PetData
var rival: PetData
var place := 0
var twist := Twist.Kind.NONE
var level := 0.0


## `day` counts days, see today(). Only pets that everybody has take part.
func _init(pets: Array[PetData], day: int) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = hash("daily %d" % day)
	random.randi() # The first number is much alike for days in a row.
	var first := random.randi_range(0, pets.size() - 1)
	pet = pets[first]
	rival = pets[(first + random.randi_range(1, pets.size() - 1)) % pets.size()]
	place = Location.home(rival)
	# Never the same twist two days in a row.
	twist = (day * 3 % (Twist.Kind.size() - 1) + 1) as Twist.Kind
	level = random.randf_range(0.7, 1.4)


## Days since 1970, by the clock on this device.
static func today() -> int:
	var now := Time.get_date_dict_from_system()
	now.merge({ "hour": 12, "minute": 0, "second": 0 })
	return Time.get_unix_time_from_datetime_dict(now) / 86400


static func is_done(day := today()) -> bool:
	return _saved().get_value("daily", "last", 0) == day


## Days won in a row, up to today or yesterday.
static func streak(day := today()) -> int:
	var saved := _saved()
	return saved.get_value("daily", "streak", 0) if day - saved.get_value("daily", "last", 0) in [0, 1] else 0


static func wins() -> int:
	return _saved().get_value("daily", "wins", 0)


## Winning again on the same day doesn't count twice.
static func win(day := today()) -> void:
	if is_done(day):
		return
	var saved := _saved()
	saved.set_value("daily", "streak", streak(day) + 1)
	saved.set_value("daily", "last", day)
	saved.set_value("daily", "wins", wins() + 1)
	saved.save(FILE)


static func _saved() -> ConfigFile:
	var saved := ConfigFile.new()
	saved.load(FILE)
	return saved
