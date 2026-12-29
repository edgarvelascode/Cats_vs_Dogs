extends Node
## Shows a few screens, one after the other, to see how they fit on a phone.
## .github/workflows/iphone.yml runs it in an iPhone simulator. At home:
##     godot --resolution 1560x720 res://tests/phone_tour.tscn -- cutout=110 shots=/tmp/tour

const HOLD := 20.0
## On an iPhone, print() goes to the system's log. So the lines are in this file too.
const NOTES := "user://tour.txt"


func _ready() -> void:
	var folder := ""
	FileAccess.open(NOTES, FileAccess.WRITE).close()
	for word in OS.get_cmdline_user_args():
		if word.begins_with("cutout="):
			SafeArea.pretend = word.trim_prefix("cutout=").to_float()
		if word.begins_with("shots="):
			folder = word.trim_prefix("shots=")
			DirAccess.make_dir_recursive_absolute(folder)
	Practice.remember("was_offered")
	var main: Node = load("res://main.gd").new()
	add_child(main)
	var tiger: PetData = main.PETS[1]
	var corgi: PetData = main.PETS[0]
	var steps := {
		"title": func() -> void: pass,
		"menu": func() -> void:
			StartScreen._has_started = true
			main.show_start(),
		"extras": func() -> void: main._screen._show_extras(),
		"badges": func() -> void: main._show_badges(),
		"pets": func() -> void: main._pick_pets(PetSelect.Mode.SINGLE),
		"places": func() -> void: main._pick_place(PetSelect.Mode.SINGLE, corgi, tiger, 1),
		"story": func() -> void: main._show_cup_story(0, func() -> void: pass),
		"fight": func() -> void:
			Sound.introductions = false
			main._start(corgi, tiger, 1, Location.home(tiger), true)
			main._screen._touches.get_child(0).visible = true,
		"pause": func() -> void: main._screen.pause(),
		"tag": func() -> void:
			get_tree().paused = false
			var screen := FightScreen.new()
			screen.left = corgi
			screen.right = tiger
			screen.partners = [main.PETS[2], main.PETS[3]]
			screen.place = Location.home(tiger)
			screen.has_introductions = false
			screen.computer_level = 1
			main._show(screen)
			screen._touches.get_child(0).visible = true,
	}
	for what: String in steps:
		steps[what].call()
		await get_tree().create_timer(3.5, true).timeout
		# Whoever takes the picture waits for this line.
		_tell("SHOT %s, screen %s, free %s, side %.1f, %d fps" % [what, DisplayServer.window_get_size(),
			DisplayServer.get_display_safe_area(), SafeArea.side(main._screen), Engine.get_frames_per_second()])
		if folder:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(folder.path_join(what + ".jpg"), 0.9)
		else:
			await get_tree().create_timer(HOLD, true).timeout
	_tell("TOUR DONE")
	get_tree().quit()


func _tell(line: String) -> void:
	print(line)
	var file := FileAccess.open(NOTES, FileAccess.READ_WRITE)
	file.seek_end()
	file.store_line(line)
	file.close()
