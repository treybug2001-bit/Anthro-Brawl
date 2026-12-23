extends RefCounted
## The code of a lobby: five letters and digits by chance, 33 million different ones. That is too short to hold an
## address, so both games work out the same three things from it: a meeting place where they find each other (see
## net/finder.gd), a lock for what they say there, and a key that has to be on the first packets between them.
##
## The lock keeps the addresses from whoever happens to look at the meeting place. It is no stronger than the code:
## somebody with a fast computer and enough interest could try all of them.

## No 0 and O, no 1 and I.
const LETTERS := "23456789ABCDEFGHJKLMNPQRSTUVWXYZ"
const LENGTH := 5
const ROUNDS := 2000


static func make() -> String:
	var out := ""
	for b in Crypto.new().generate_random_bytes(LENGTH):
		out += LETTERS[b & 31]
	return out


## {place, lock, key}, or empty if this is no code.
static func read(code: String) -> Dictionary:
	code = tidy(code)
	if code.length() != LENGTH:
		return {}
	# Many times over, so that trying every code takes a while.
	var seed_ := ("lobby " + code).to_utf8_buffer()
	for i in ROUNDS:
		seed_ = _hash(seed_)
	return {"place": _hash(seed_ + "place".to_utf8_buffer()).hex_encode().left(32), "lock": _hash(seed_ + "lock".to_utf8_buffer()), "key": _hash(seed_ + "key".to_utf8_buffer()).decode_u32(0)}


## Only what can be in a code, in capitals. Dashes and spaces between the letters do not matter.
static func tidy(text: String) -> String:
	var out := ""
	for letter in text.to_upper():
		if letter in LETTERS:
			out += letter
	return out.left(LENGTH)


## Makes a text unreadable for everybody without the code. The same text looks different every time.
static func seal(text: String, lock: PackedByteArray) -> String:
	var inside := text.to_utf8_buffer()
	inside = _hash(inside).slice(0, 8) + inside
	while inside.size() % 16 != 0:
		inside.append(0)
	var start := Crypto.new().generate_random_bytes(16)
	return (start + _aes(AESContext.MODE_CBC_ENCRYPT, inside, lock, start)).hex_encode()


## The text again, or "" if it was not sealed with this lock.
static func unseal(sealed: String, lock: PackedByteArray) -> String:
	if sealed.length() < 64 or sealed.length() > 1024 or sealed.length() % 32 != 0 or not sealed.is_valid_hex_number():
		return ""
	var b := sealed.hex_decode()
	var inside := _aes(AESContext.MODE_CBC_DECRYPT, b.slice(16), lock, b.slice(0, 16))
	var end := inside.size()
	while end > 8 and inside[end - 1] == 0:
		end -= 1
	var text := inside.slice(8, end)
	return text.get_string_from_utf8() if _hash(text).slice(0, 8) == inside.slice(0, 8) else ""


static func _aes(way: int, bytes: PackedByteArray, lock: PackedByteArray, start: PackedByteArray) -> PackedByteArray:
	var aes := AESContext.new()
	aes.start(way, lock, start)
	var out := aes.update(bytes)
	aes.finish()
	return out


static func _hash(bytes: PackedByteArray) -> PackedByteArray:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	if not bytes.is_empty():
		h.update(bytes)
	return h.finish()
