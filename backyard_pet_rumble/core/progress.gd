class_name Progress
extends RefCounted
## Everything the player has won, taken out of its files and put back again.

## What belongs in the copy. Settings and buttons stay with their phone.
const PARTS: Array[String] = [
	"tournament.cfg", "grand_rumble.cfg", "rush.cfg", "daily.cfg", "wardrobe.cfg", "training.cfg", "online.cfg",
	"holiday_cup.cfg", "seasons.cfg", "friends_cup.cfg", "badges.cfg",
]


static func exists(folder := "user://") -> bool:
	return PARTS.any(func(part: String) -> bool: return part != "online.cfg" and FileAccess.file_exists(folder + part))


## Everything worth keeping, as something that fits into JSON.
static func collect(folder := "user://") -> Dictionary:
	var result := {}
	for part in PARTS:
		var file := ConfigFile.new()
		if file.load(folder + part) != OK:
			continue
		var sections := {}
		for section in file.get_sections():
			var values := {}
			for key in file.get_section_keys(section):
				values[key] = JSON.from_native(file.get_value(section, key))
			sections[section] = values
		result[part] = sections
	return result


## Replaces the progress on this device. Whatever isn't in the copy is gone.
static func restore(data: Dictionary, folder := "user://") -> void:
	for part in PARTS:
		DirAccess.remove_absolute(folder + part)
		var sections: Variant = data.get(part)
		if sections is not Dictionary:
			continue
		var file := ConfigFile.new()
		for section: String in sections:
			if sections[section] is not Dictionary:
				continue
			for key: String in sections[section]:
				# No objects, so a copy can't bring anything else along.
				var value: Variant = JSON.to_native(sections[section][key], false)
				if value != null:
					file.set_value(section, key, value)
		file.save(folder + part)
