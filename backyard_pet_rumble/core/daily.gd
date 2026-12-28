class_name Daily
extends RefCounted
## The challenge of the day: two pets, a place and a Twist. Everybody gets the
## same one on the same date. During the holidays, a visitor is always in it, and
## the big days have a challenge of their own.

const FILE := "user://daily.cfg"
## Month and day, then the title, what it is about, your pet, the rival, the
## twist and the level.
const SPECIAL_DAYS := {
	Vector2i(12, 24): ["The Night Before Brawlmas", "Not a creature was stirring. Then somebody sneezed.", "Sniffles", "Saint Nip", Twist.Kind.TURBO, 0.9],
	Vector2i(12, 25): ["Merry Brawlmas!", "Unwrap this one. It bites.", "Saint Nip", "Crumbs", Twist.Kind.METER, 0.9],
	Vector2i(12, 26): ["Boxing Day", "Finally, a holiday that gets it.", "Matilda", "Flurry", Twist.Kind.HEADS, 1.0],
	Vector2i(12, 27): ["The Leftovers", "Everybody ate too much. Look at them.", "Biscuit", "Crumbs", Twist.Kind.GIANTS, 1.0],
	Vector2i(12, 28): ["No Returns", "He won't take the presents back, so throw them.", "Peanut", "Saint Nip", Twist.Kind.TOSSES, 1.1],
	Vector2i(12, 29): ["Thin Ice", "One wrong step and it's over.", "Flurry", "Axel", Twist.Kind.GLASS, 1.0],
	Vector2i(12, 30): ["Test Launch", "One day to go. What could go wrong?", "Fizz", "Sniffles", Twist.Kind.MOON, 1.1],
	Vector2i(12, 31): ["Ten, Nine, Fight!", "Last grudge of the year. Make it count.", "Marmalade", "Fizz", Twist.Kind.METER, 1.2],
	Vector2i(1, 1): ["New Year, Same Grudge", "They promised to be nicer this year. It's been a day.", "Fizz", "Marmalade", Twist.Kind.TURBO, 1.1],
}

var pet: PetData
var rival: PetData
var place := 0
var twist := Twist.Kind.NONE
var level := 0.0
var title := "Daily challenge"
## Only on special days.
var note := ""


## `day` counts days, see today(). Only pets that everybody has take part, and
## the holiday visitors, when there are any.
func _init(pets: Array[PetData], day: int, visitors: Array[PetData] = []) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = hash("daily %d" % day)
	random.randi() # The first number is much alike for days in a row.
	var first := random.randi_range(0, pets.size() - 1)
	pet = pets[first]
	rival = pets[(first + random.randi_range(1, pets.size() - 1)) % pets.size()]
	# Never the same twist two days in a row.
	twist = (day * 3 % (Twist.Kind.size() - 1) + 1) as Twist.Kind
	level = random.randf_range(0.7, 1.4)
	if visitors:
		_celebrate(pets + visitors, visitors, day)
	place = Location.home(rival)


func _celebrate(everyone: Array[PetData], visitors: Array[PetData], day: int) -> void:
	title = "Holiday challenge"
	rival = visitors[day % visitors.size()]
	var date := Time.get_date_dict_from_unix_time(day * 86400)
	var special: Array = SPECIAL_DAYS.get(Vector2i(date.month, date.day), [])
	if special.is_empty():
		return
	title = special[0]
	note = special[1]
	for other in everyone:
		if other.name == special[2]:
			pet = other
		elif other.name == special[3]:
			rival = other
	twist = special[4]
	level = special[5]


## The one to play now. The visitors only take part during the holidays.
static func for_today(pets: Array[PetData], visitors: Array[PetData]) -> Daily:
	var guests: Array[PetData] = []
	if Season.is_on():
		guests = visitors
	return Daily.new(pets, today(), guests)


## Days since 1970, by the clock on this device.
static func today() -> int:
	var now := Season.date().duplicate()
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
	if day == today():
		Season.add("challenges")
	var saved := _saved()
	saved.set_value("daily", "streak", streak(day) + 1)
	saved.set_value("daily", "last", day)
	saved.set_value("daily", "wins", wins() + 1)
	saved.save(FILE)


static func _saved() -> ConfigFile:
	var saved := ConfigFile.new()
	saved.load(FILE)
	return saved
