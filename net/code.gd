extends RefCounted
## The code of a lobby. There is no server that keeps a list of lobbies: the code itself holds the address of the
## host's game, twelve letters for 60 bits. They are scrambled, so every lobby gets a code that looks entirely
## different, and a slip while typing is noticed. Scrambled is not secret: whoever has the code can find the address.
##
##   32 bits address, 16 bits port, 1 bit "this is a reply", 5 bits by chance, 6 bits to check the rest

## No 0 and O, no 1 and I.
const LETTERS := "23456789ABCDEFGHJKLMNPQRSTUVWXYZ"
const LENGTH := 12
const HALF := (1 << 30) - 1
const ROUNDS := 4


static func make(ip: String, port: int, reply: bool, chance: int) -> String:
	var v := (_number(ip) << 28) | (port << 12) | (int(reply) << 11) | ((chance & 31) << 6)
	v = _scramble(v | (_mix(v >> 6, 7) & 63))
	var out := ""
	for i in LENGTH:
		out = LETTERS[v & 31] + out
		v >>= 5
	return out


## {ip, port, reply, key}, or empty if this is no code. Both sides know the key, and only take packets that carry it.
static func read(code: String) -> Dictionary:
	code = tidy(code)
	if code.length() != LENGTH:
		return {}
	var v := 0
	for letter in code:
		v = (v << 5) | LETTERS.find(letter)
	v = _unscramble(v)
	if v & 63 != _mix(v >> 6, 7) & 63:
		return {}
	var n := v >> 28
	return {"ip": "%d.%d.%d.%d" % [n >> 24 & 255, n >> 16 & 255, n >> 8 & 255, n & 255], "port": v >> 12 & 0xFFFF, "reply": v >> 11 & 1 == 1, "key": _mix(v >> 30, _mix(v & HALF, 3))}


## Only what can be in a code, in capitals. Dashes and spaces between the letters do not matter.
static func tidy(text: String) -> String:
	var out := ""
	for letter in text.to_upper():
		if letter in LETTERS:
			out += letter
	return out.left(LENGTH)


## "ABCD-EFGH-JKLM"
static func pretty(code: String) -> String:
	return "%s-%s-%s" % [code.substr(0, 4), code.substr(4, 4), code.substr(8)]


static func _number(ip: String) -> int:
	var n := 0
	for part in ip.split("."):
		n = (n << 8) | (int(part) & 255)
	return n & 0xFFFFFFFF


static func _mix(v: int, salt: int) -> int:
	var h := ((v ^ (v >> 32)) & 0xFFFFFFFF) ^ ((salt * 0x9E3779B1) & 0xFFFFFFFF)
	for i in 3:
		h = (h * 0x45D9F3B) & 0xFFFFFFFF
		h ^= h >> 16
	return h


static func _scramble(v: int) -> int:
	var a := v >> 30
	var b := v & HALF
	for i in ROUNDS:
		var c := a ^ (_mix(b, i + 11) & HALF)
		a = b
		b = c
	return (a << 30) | b


static func _unscramble(v: int) -> int:
	var a := v >> 30
	var b := v & HALF
	for i in range(ROUNDS - 1, -1, -1):
		var c := b ^ (_mix(a, i + 11) & HALF)
		b = a
		a = c
	return (a << 30) | b
