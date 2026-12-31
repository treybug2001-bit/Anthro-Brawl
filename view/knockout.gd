extends RefCounted
## How big a knockout is, and which way its blast goes. The fire, the picture, the cards and the sounds all ask here,
## so that they agree. Decoration only.

## The usual kind, one by a really hard launch, and somebody's last stock.
const NORMAL := 0
const HARD := 1
const LAST := 2
## How fast a launch must still be at the line to count as hard, in game units per frame. Taken from real matches: it is
## about one in four of those over the sides and over the top. Whoever just falls has no launch left in him at all.
const HARD_SPEED := {"side": 3.3, "top": 5.5, "bottom": 1.5}


## The way in from the blast line nearest to this spot, in game units, where y grows upward.
static func inward(at: Vector2, blast: Dictionary) -> Vector2:
	var out := Vector2.RIGHT
	var nearest := INF
	for edge in [[at.x - blast.left, Vector2(1, 0)], [blast.right - at.x, Vector2(-1, 0)], [at.y - blast.bottom, Vector2(0, 1)], [blast.top - at.y, Vector2(0, -1)]]:
		if edge[0] < nearest:
			nearest = edge[0]
			out = edge[1]
	return out


static func size_of(e: Dictionary, blast: Dictionary) -> int:
	if e.get("last", false):
		return LAST
	var way := inward(Vector2(e.x, e.y), blast)
	var line := "side" if way.x != 0.0 else "bottom" if way.y > 0.0 else "top"
	return HARD if e.get("speed", 0.0) >= HARD_SPEED[line] else NORMAL
