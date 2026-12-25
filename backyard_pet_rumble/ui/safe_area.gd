class_name SafeArea
extends RefCounted
## Room to leave free at the left and right of an iPhone's screen, for the
## camera cutout and the round corners. Pictures may go there, buttons may not.

## Sets the room by hand, to try it out where there is no iPhone.
static var pretend := -1.0


## In drawing units of `node`, the same on both sides, so that a fight stays
## symmetrical whichever way the phone is turned. 0 on everything but iOS: other
## phones keep the game out of there by themselves.
static func side(node: Node) -> float:
	if pretend >= 0.0:
		return pretend
	if not OS.has_feature("ios"):
		return 0.0
	var screen := DisplayServer.window_get_size()
	var free := DisplayServer.get_display_safe_area()
	return units(screen, free, node.get_viewport().get_visible_rect().size.x)


static func units(screen: Vector2i, free: Rect2i, width: float) -> float:
	if screen.x <= 0 or free.size.x <= 0:
		return 0.0
	var room := maxi(free.position.x, screen.x - free.end.x)
	return clampf(room * width / screen.x, 0.0, width * 0.12)
