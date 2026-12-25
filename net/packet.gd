extends RefCounted
## What every packet between two games begins with: a mark, its kind, and whose it is. The first four kinds
## carry the key of the lobby, all others the number of the talk they belong to.

const MAGIC := 0xAB
const HEAD := 6
enum {HELLO, WELCOME, BUSY, KNOCK, PING, PONG, MESSAGE, ACK, CAST, BYE}


static func word(v: int) -> PackedByteArray:
	var b := PackedByteArray([0, 0, 0, 0])
	b.encode_u32(0, v & 0xFFFFFFFF)
	return b


static func make(kind: int, tag: int, more := PackedByteArray()) -> PackedByteArray:
	var b := PackedByteArray([MAGIC, kind])
	b.append_array(word(tag))
	b.append_array(more)
	return b
