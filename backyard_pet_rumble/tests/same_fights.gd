extends Node
## Plays computer matches and prints what each fight looks like after every
## second. Online, both devices work out the fight by themselves, so this has
## to print the same everywhere: in a browser, on a PC and on a phone.
##     godot --headless res://tests/same_fights.tscn

const MATCHES := 56


func _ready() -> void:
	var main: Script = load("res://main.gd")
	var pets: Array = main.PETS + main.HIDDEN + main.VISITORS + main.UNDEAD
	var all := 0
	var frames := 0
	for i in MATCHES:
		var fight := Fight.new(pets[i % pets.size()], pets[(i * 7 + 3) % pets.size()])
		seed(i)
		var players := [ComputerPlayer.new(fight, 0, 2, i + 1), ComputerPlayer.new(fight, 1, 2, i + 1000)]
		fight.start_round()
		var sum := 0
		for frame in 60 * 90:
			fight.step(players[0].read(), players[1].read())
			frames += 1
			sum = hash([sum, fight.digest()])
			if fight.phase == Fight.Phase.MATCH_OVER:
				break
		all = hash([all, sum])
		print("FIGHT %d %d" % [i, sum])
	# The two places where devices could round differently.
	var waves := 0
	for i in 20000:
		waves = hash([waves, sin(i * 0.2), sin(PI * i / 20000.0)])
	print("SAME %d after %d frames, waves %d" % [all, frames, waves])
	if not OS.has_feature("web"):
		get_tree().quit()
