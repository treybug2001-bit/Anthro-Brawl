extends RefCounted
## Asks the router at home to let the other player in (UPnP), so that the code alone is enough. Many routers do it, some
## have it switched off. The opening is closed again with the lobby, and closes by itself after a while in any case.
## A router can take seconds to answer, so all of this happens on the side.

## "off", "asking", "open" or "closed".
var state := "off"
## What the router thinks our address is.
var outside_ip := ""

var _thread: Thread
var _port := 0
var _upnp: UPNP


func open(port: int, seconds: int) -> void:
	state = "asking"
	_port = port
	_thread = Thread.new()
	_thread.start(_ask.bind(port, seconds))


func tick() -> void:
	if _thread and not _thread.is_alive():
		var got: Array = _thread.wait_to_finish()
		_thread = null
		if state == "asking":
			_upnp = got[0]
			outside_ip = got[1]
			state = "open" if got[2] else "closed"


static func _ask(port: int, seconds: int) -> Array:
	var upnp := UPNP.new()
	if upnp.discover(1500) != UPNP.UPNP_RESULT_SUCCESS or upnp.get_gateway() == null or not upnp.get_gateway().is_valid_gateway():
		return [null, "", false]
	var said := upnp.add_port_mapping(port, port, "Anthro Brawl", "UDP", seconds)
	if said == UPNP.UPNP_RESULT_ONLY_PERMANENT_LEASE_SUPPORTED:
		said = upnp.add_port_mapping(port, port, "Anthro Brawl", "UDP", 0)
	return [upnp, upnp.query_external_address(), said == UPNP.UPNP_RESULT_SUCCESS]


## Waits for the router, as it would stay open otherwise. Only the host ever has to.
func close() -> void:
	if _thread:
		var got: Array = _thread.wait_to_finish()
		_thread = null
		_upnp = got[0]
		state = "open" if got[2] else "closed"
	if state == "open" and _upnp:
		_upnp.delete_port_mapping(_port, "UDP")
	_upnp = null
	state = "off"
