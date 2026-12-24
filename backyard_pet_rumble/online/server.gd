class_name Server
extends RefCounted
## Asks the online server for something that needs no open line.

const SECONDS := 12.0


## `then` gets the answer, with an "error" in it when something went wrong. Not
## called anymore once `owner` is gone.
static func ask(owner: Node, what: String, body: Dictionary, then: Callable) -> void:
	var request := HTTPRequest.new()
	request.process_mode = Node.PROCESS_MODE_ALWAYS
	request.timeout = SECONDS
	owner.add_child(request)
	request.request_completed.connect(func(result: int, _code: int, _headers: PackedStringArray, bytes: PackedByteArray) -> void:
		request.queue_free()
		var said: Variant = JSON.parse_string(bytes.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS else null
		then.call(said if said is Dictionary else { "error": "offline" }))
	var address := OnlineLink.server().replace("wss://", "https://").replace("ws://", "http://")
	if request.request("%s/%s" % [address, what], ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(body)) != OK:
		request.queue_free()
		then.call({ "error": "offline" })
