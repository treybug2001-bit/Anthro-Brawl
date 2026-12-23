extends RefCounted
## A meeting place on the internet, for two games that only share a code. It is a message service (ntfy, free to use and
## open source): whoever listens at a place hears everything that is said there, about a tenth of a second later. We ask
## it to keep nothing, so a message that nobody hears is gone.
##
## One connection listens all the time, and every message goes out over one of its own. A lost message is not sent
## again: net/finder.gd asks more than once anyway. Tests put a pretended place here, see tests/fake_net.gd.

## Gives up on a connection that does not come about, and on one that has gone silent. The service says something
## every 45 seconds.
const PATIENCE_MS := 8000
const SILENCE_MS := 110000
const LONGEST_WAIT_MS := 30000
const MOST_BYTES := 1 << 16

## "going", "open", or "shut" if it cannot be reached. It is tried again and again.
var state := "going"
## Messages that have arrived.
var heard: Array = []

var _host := ""
var _port := 443
var _secure := true
var _place := ""
var _ear: HTTPClient
var _has_asked := false
var _ear_at := 0
var _again_at := 0
var _tries := 0
var _line := PackedByteArray()
var _mouth: HTTPClient
var _has_said := false
var _mouth_at := 0
var _to_say: Array = []


## "https://ntfy.sh", or another server of this kind, also with a port.
func _init(address: String) -> void:
	_secure = not address.begins_with("http://")
	_host = address.trim_prefix("https://").trim_prefix("http://").trim_suffix("/")
	_port = 443 if _secure else 80
	if ":" in _host:
		_port = int(_host.get_slice(":", 1))
		_host = _host.get_slice(":", 0)


func open(place: String) -> void:
	_place = place


func say(text: String) -> void:
	if _to_say.size() < 8:
		_to_say.append(text)


func tick(now: int) -> void:
	_listen(now)
	_speak(now)


func close() -> void:
	if _ear:
		_ear.close()
	if _mouth:
		_mouth.close()
	_ear = null
	_mouth = null
	_to_say.clear()
	state = "shut"


func _connect() -> HTTPClient:
	var c := HTTPClient.new()
	c.connect_to_host(_host, _port, TLSOptions.client() if _secure else null)
	return c


# --- Listening ---

func _listen(now: int) -> void:
	if _ear == null:
		if now < _again_at:
			return
		_ear = _connect()
		_has_asked = false
		_ear_at = now
		_line.clear()
	_ear.poll()
	match _ear.get_status():
		HTTPClient.STATUS_RESOLVING, HTTPClient.STATUS_CONNECTING, HTTPClient.STATUS_REQUESTING:
			if now - _ear_at > PATIENCE_MS:
				_hang_up(now)
		HTTPClient.STATUS_CONNECTED:
			if _has_asked or _ear.request(HTTPClient.METHOD_GET, "/%s/json" % _place, []) != OK:
				# An answer that is over. This one should never end.
				_hang_up(now)
			_has_asked = true
		HTTPClient.STATUS_BODY:
			if _ear.get_response_code() != 200:
				_hang_up(now)
				return
			while _ear.get_status() == HTTPClient.STATUS_BODY:
				var more := _ear.read_response_body_chunk()
				if more.is_empty():
					break
				_ear_at = now
				_line.append_array(more)
				_read_lines()
			if _line.size() > MOST_BYTES or now - _ear_at > SILENCE_MS:
				_hang_up(now)
		_:
			_hang_up(now)


func _hang_up(now: int) -> void:
	_ear.close()
	_ear = null
	# A line that breaks is no trouble yet, one that cannot be made is.
	state = "going" if state == "open" else "shut"
	_again_at = now + mini(500 << mini(_tries, 6), LONGEST_WAIT_MS)
	_tries += 1


## One line for everything that happens there.
func _read_lines() -> void:
	while true:
		var end := _line.find(10)
		if end < 0:
			return
		var json := JSON.new()
		var is_fine := json.parse(_line.slice(0, end).get_string_from_utf8()) == OK
		_line = _line.slice(end + 1)
		if not is_fine or not json.data is Dictionary:
			continue
		match json.data.get("event"):
			"open":
				state = "open"
				_tries = 0
			"message":
				if json.data.get("message") is String and heard.size() < 32:
					heard.append(json.data.message)


# --- Speaking ---

func _speak(now: int) -> void:
	if _to_say.is_empty():
		return
	if _mouth == null:
		_mouth = _connect()
		_has_said = false
		_mouth_at = now
	_mouth.poll()
	match _mouth.get_status():
		HTTPClient.STATUS_RESOLVING, HTTPClient.STATUS_CONNECTING, HTTPClient.STATUS_REQUESTING:
			if now - _mouth_at > PATIENCE_MS:
				_fall_silent()
		HTTPClient.STATUS_CONNECTED:
			if _has_said or _mouth.request(HTTPClient.METHOD_POST, "/" + _place, ["Cache: no", "Firebase: no", "Content-Type: text/plain"], _to_say[0]) != OK:
				_fall_silent()
			_has_said = true
		_:
			# Answered, or gone wrong. Either way there is no more to do.
			_fall_silent()


func _fall_silent() -> void:
	_mouth.close()
	_mouth = null
	_to_say.pop_front()
