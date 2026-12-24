class_name Season
extends RefCounted
## The holidays: when they are, who visits, and what the player did meanwhile.
## They go by the date on this device and come back every year.
##
## For a new year, only add rows with that year to the lists in Wardrobe. Things
## from an old year stay with whoever earned them, and nobody else sees them.

enum Look { NONE, CHRISTMAS, NEW_YEAR }

const FILE := "user://seasons.cfg"
## The visitors, in the order of the holiday cup. The last two swap places once
## Christmas is over.
const PETS: Array[String] = ["Crumbs", "Sniffles", "Flurry", "Fizz", "Saint Nip"]
## Set this to true to let everybody keep the visitors they have won.
const KEEP_PETS_AFTERWARDS := false

## Stands in for today's date, for tests and pictures: year, month and day.
static var pretend := {}


static func date() -> Dictionary:
	return pretend if pretend else Time.get_date_dict_from_system()


## December 1 to January 6.
static func is_on() -> bool:
	return look() != Look.NONE


static func look() -> Look:
	var now := date()
	if now.month == 12:
		return Look.CHRISTMAS if now.day <= 25 else Look.NEW_YEAR
	return Look.NEW_YEAR if now.month == 1 and now.day <= 6 else Look.NONE


## The year the season began in, so January still counts as the year before.
static func year() -> int:
	return date().year - (1 if date().month == 1 else 0)


static func is_visitor(id: String) -> bool:
	return id in PETS


static func has_visitors() -> bool:
	return is_on() or KEEP_PETS_AFTERWARDS


## The rivals in the holiday cup, first to last.
static func order() -> Array[String]:
	var result := PETS.duplicate()
	if look() == Look.NEW_YEAR:
		result[3] = PETS[4]
		result[4] = PETS[3]
	return result


## How often something happened in one season: "fights", "climbs" (fights won in
## the holiday cup), "cups", "challenges" or "parties" (fights after Christmas).
static func count(what: String, which := year()) -> int:
	return _saved().get_value(str(which), what, 0)


## Only counts during the season.
static func add(what: String) -> void:
	if not is_on():
		return
	var saved := _saved()
	saved.set_value(str(year()), what, count(what) + 1)
	saved.save(FILE)


## Call this after every fight, won or lost.
static func played() -> void:
	add("fights")
	if look() == Look.NEW_YEAR:
		add("parties")


static func _saved() -> ConfigFile:
	var saved := ConfigFile.new()
	saved.load(FILE)
	return saved
