class_name Invite
extends RefCounted
## A link that opens the game in a friend's room. On Android the phone hands it
## to the game (tools/add_invite_links.py puts that in the app). Anywhere else, it
## opens a small page with the code, which can also start the browser version.

const TEXT := "Fight me in Backyard Pet Rumble! Tap to join my room: %s\nOr pick Online, then Join a room, and type in %s."
const CUP_TEXT := "Join my cup in Backyard Pet Rumble! Tap here: %s\nOr pick Friends cup, then Join a cup, and type in %s."
## Set by Android when an old app is brought back with the link from last time.
const FROM_HISTORY := 0x00100000


static func link(code: String, server: String) -> String:
	return "%s/i/%s" % [server.replace("wss://", "https://").replace("ws://", "http://"), code]


## Opens the phone's own list of apps to send it with. Returns false where there
## is no such thing. Then the invitation is ready to be pasted.
static func share(code: String, server: String) -> bool:
	var text := Style.say(CUP_TEXT if code.begins_with("c") else TEXT) % [link(code, server), code.trim_prefix("c")]
	if OS.has_feature("web"):
		# Phones have a list of apps for this. Computers get it copied.
		return JavaScriptBridge.eval("window.petRumbleShare ? window.petRumbleShare(%s) : false" % JSON.stringify(text), true) == true
	DisplayServer.clipboard_set(text)
	var activity := _activity()
	if activity == null:
		return false
	var intents := JavaClassWrapper.wrap("android.content.Intent")
	var send: JavaObject = intents.Intent()
	send.setAction("android.intent.action.SEND")
	send.setType("text/plain")
	send.putExtra("android.intent.extra.TEXT", text)
	activity.startActivity(intents.createChooser(send, Style.say("Invite a friend")))
	return true


## The code from the link that opened the game, once, or nothing.
static func take() -> String:
	if OS.has_feature("web"):
		var asked: Variant = JavaScriptBridge.eval("window.petRumbleInvite ? window.petRumbleInvite() : ''", true)
		return code_in(asked) if asked is String else ""
	var activity := _activity()
	if activity == null:
		return ""
	var intent: JavaObject = activity.getIntent()
	if intent == null or intent.hasExtra("taken") or intent.getFlags() & FROM_HISTORY:
		return ""
	var address: Variant = intent.getDataString()
	if address is not String:
		return ""
	intent.putExtra("taken", "yes")
	return code_in(address)


## Links end in /i/12345 or, from the page, in join/12345. A "c" before the
## digits stands for a Friends cup.
static func code_in(address: String) -> String:
	var found := RegEx.create_from_string("(?:/i|join)/(c?\\d{5})(?:[?#].*)?$").search(address)
	return found.get_string(1) if found else ""


static func _activity() -> JavaObject:
	if not Engine.has_singleton("AndroidRuntime"):
		return null
	return Engine.get_singleton("AndroidRuntime").getActivity()
