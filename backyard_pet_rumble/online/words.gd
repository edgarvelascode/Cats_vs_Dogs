class_name Words
extends RefCounted
## Keeps the ugliest words out of usernames, in English and Spanish. A list like
## this never catches everything, so players can also block and report.

## Not nice to read, so they are written in ROT13. The first kind counts
## anywhere in a name, the second only as a word of its own, because it is also
## a part of harmless words and names.
const ANYWHERE := "nefrubyr nffubyr ovngpu ovgpu oybjwbo ohyyfuvg ohggubyr pntnqn puvatnq puvatne puvatba pbwbarf phyreb phag qvyqb snttbg shpx shx sipx unaqwbo uvwbchgn uvgyre wrexbss xvyylbhefrys znevpn znevpba znfgheong zvreqn zbgureshpx anmv avttn avttre betnfz cnabpun crqbsvy crqbcuvy craqrwb cravf cuhpx cvapur cbea chgnznqer encvfg ergneq fuvg fyhg fhvpvq genaal intvan ivbynqbe juber"
const ALONE := "nany nahf nff pntn puvatn puvax pbpx pbaub phyb phz qvpx qlxr snt tbbx ubr xvxr xxx xlf artengn cnxv crqb cvwn cvff cvffrq chffl chgn chgnf chgb chgbf encr encrq frk fcvp gvg gvgf genaal iretn"
## Digits and signs that stand in for letters.
const LOOKALIKES := { "0": "o", "1": "i", "3": "e", "4": "a", "5": "s", "7": "t", "8": "b", "$": "s", "@": "a", "!": "i" }
const ACCENTS := { "á": "a", "à": "a", "ä": "a", "â": "a", "é": "e", "è": "e", "ë": "e", "ê": "e", "í": "i", "ì": "i", "ï": "i", "î": "i", "ó": "o", "ò": "o", "ö": "o", "ô": "o", "ú": "u", "ù": "u", "ü": "u", "û": "u", "ñ": "n", "ç": "c" }

static var _lists := {}


static func is_ugly(name: String) -> bool:
	var plain := name.to_lower()
	for letter: String in ACCENTS:
		plain = plain.replace(letter, ACCENTS[letter])
	for reading in [plain, _spelled_out(plain)]:
		var words := _split(reading)
		if words.size() > 2 and "".join(words).length() < words.size() * 2:
			words.append("".join(words)) # Spelled out, letter by letter.
		for word in words:
			if word in _list(ALONE) or _without_repeats(word) in _list(ALONE):
				return true
			for ugly in _list(ANYWHERE):
				if ugly in word or ugly in _without_repeats(word):
					return true
	return false


static func _spelled_out(text: String) -> String:
	for sign: String in LOOKALIKES:
		text = text.replace(sign, LOOKALIKES[sign])
	return text


static func _split(text: String) -> PackedStringArray:
	return RegEx.create_from_string("[^a-z0-9]+").sub(text, " ", true).split(" ", false)


## "Fuuudge" and "fudge" are the same word.
static func _without_repeats(text: String) -> String:
	var result := ""
	for letter in text:
		if not result.ends_with(letter):
			result += letter
	return result


static func _list(from: String) -> PackedStringArray:
	if from not in _lists:
		var plain := ""
		for letter in from:
			plain += letter if letter == " " else char((letter.unicode_at(0) - 97 + 13) % 26 + 97)
		_lists[from] = plain.split(" ")
	return _lists[from]
