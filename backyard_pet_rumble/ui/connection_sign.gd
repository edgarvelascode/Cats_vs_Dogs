class_name ConnectionSign
extends Control
## Four bars, like on a phone, that show how good an online connection is.

const COLORS: Array[Color] = [Color("8d8794"), Color("ff7a2e"), Color("ffd23e"), Color("5cc8ff")]
const WORDS: Array[String] = ["No connection", "Slow connection", "Fair connection", "Good connection"]
const BARS := 4

var link: OnlineLink


## The quality in words, with the time a press needs to get there and back.
static func in_words(which: OnlineLink) -> String:
	var quality := which.quality()
	if quality < 0:
		return ""
	return Style.say(WORDS[quality]) + (" (%d ms)" % roundi(which.lag) if quality else "")


func _init() -> void:
	custom_minimum_size = Vector2(62, 46)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var quality := link.quality()
	if quality < 0:
		return
	draw_style_box(Style.box(Style.INK, 12, 0), Rect2(Vector2.ZERO, custom_minimum_size))
	var lit: int = [0, 1, 2, 4][quality]
	for i in BARS:
		var tall := 10.0 + i * 7.0
		draw_rect(Rect2(9 + i * 12, 39 - tall, 8, tall), COLORS[quality] if i < lit else Color("5d5366"))
	if quality == 0:
		draw_line(Vector2(12, 9), Vector2(50, 38), Color("ff7a2e"), 6.0, true)
