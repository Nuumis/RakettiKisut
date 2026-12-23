extends RefCounted
## Where everything is in the playground, in metres from its middle: x toward the east (the village),
## y toward the south. One picture: the arch stands on the road from the village, behind it lies the
## round court with the chalk drawings, and behind that the rocket with its slide; the swing is on its
## right hand, the sand on its left, the other toys behind it.
##
## playground.gd puts the things there, ground.gd paints the ground between them.

const ROCKET := Vector2(-2.5, -0.9)
const SWING := Vector2(1.7, -7.7)
const TRAMPOLINE := Vector2(-5.4, 6.7)
const SANDPIT := Vector2(0.1, 7.6)
const SEESAW := Vector2(-3.3, -6.9)
const MERRY := Vector2(-8.2, 2.2)
const DOME := Vector2(-7.9, -4.9)
const RIDERS: Array[Vector2] = [Vector2(5.9, -5.1), Vector2(7.45, -5.0), Vector2(6.55, -6.85)]
const DRINKING := Vector2(4.2, -4.2)
const PLAYHOUSE := Vector2(3.75, 7.95)
## The road from the village comes in here, the one to the farm goes out there, and one to the west.
const ARCH := Vector2(10.3, -1.62)
const FARM_GATE := Vector2(7.1, 8.1)
const WEST_GATE := Vector2(-10.6, -1.1)
## The court: how wide it is from its middle.
const COURT := Vector2(5.2, -1.5)
const COURT_WIDE := 2.0
## Hopscotch is drawn on it: the middle of each square, 0.4 m wide, from the first (toward the arch) on.
const HOPS: Array[Vector2] = [Vector2(6.62, -2.08), Vector2(6.20, -2.08), Vector2(5.78, -2.29), Vector2(5.78, -1.87),
		Vector2(5.36, -2.08), Vector2(4.94, -2.29), Vector2(4.94, -1.87), Vector2(4.52, -2.08)]
const HOP_WIDE := 0.4

const TYRE_TREE := Vector2(7.9, -8.3)
const TYRE := Vector2(6.73, -8.73)
const KITE_TREE := Vector2(-9.0, 7.0)
const STUMPS: Array[Vector2] = [Vector2(-5.75, -1.75), Vector2(-5.55, -2.5), Vector2(-5.15, -3.2), Vector2(-4.55, -3.75), Vector2(-3.8, -4.1)]

## The ground: [from, to, how wide from that line]. What lies later in the list lies on top.
const BARK := [
	[Vector2(-2.5, -0.9), Vector2(-2.3, 0.6), 3.75], [Vector2(0.2, -7.6), Vector2(3.2, -7.6), 2.65], [Vector2(-3.2, -4.6), Vector2(-3.3, -7.2), 1.75],
	[Vector2(-7.8, -5.0), Vector2(-7.0, -4.8), 2.35], [Vector2(6.5, -5.3), Vector2(6.75, -5.95), 1.75], [Vector2(-5.4, 6.7), Vector2(-5.2, 6.5), 2.45],
	[Vector2(-8.2, 2.2), Vector2(-8.0, 2.2), 1.95], [Vector2(-4.1, 3.9), Vector2(-4.3, 4.3), 0.75],
]
const PATHS := [
	[Vector2(10.9, -1.62), Vector2(7.0, -1.5), 0.95], [Vector2(3.6, -1.4), Vector2(1.4, -1.2), 0.75],
	[Vector2(7.1, 8.4), Vector2(7.7, 5.2), 0.75], [Vector2(7.7, 5.2), Vector2(6.6, 0.0), 0.75],
	[Vector2(-11.6, -1.2), Vector2(-5.6, -0.6), 0.7],
]
const SAND := [
	[SANDPIT, SANDPIT, 1.86],
	[Vector2(3.1, 2.9), Vector2(6.0, 3.3), 1.45], [Vector2(3.2, 3.9), Vector2(1.6, 5.6), 0.6],
]


## Where two pieces of the bark melt together there is bark outside both of them too: [middle, how wide].
const SEAMS := [[Vector2(-5.75, 2.75), 0.55], [Vector2(-5.1, 3.6), 0.4], [Vector2(-6.2, -2.3), 0.3], [Vector2(-6.2, 1.0), 0.3], [Vector2(-0.95, -4.75), 0.6], [Vector2(-0.5, -4.3), 0.3],
		[Vector2(4.5, -4.9), 0.4], [Vector2(3.4, -4.8), 0.3], [Vector2(8.35, -4.75), 0.4], [Vector2(-9.9, 3.5), 0.3]]


## The edges of the ground wander a little. (The same sum as in shaders/playground.gdshader.)
static func waves(p: Vector2) -> float:
	return 0.15 * sin(p.x * 1.31 + 0.9 * sin(p.y * 0.83 + 1.0)) + 0.13 * sin(p.y * 1.57 + 1.1 * sin(p.x * 0.71)) + 0.045 * sin(p.x * 3.7 + p.y * 2.9)


## How far `p` is from the edge of that kind of ground, in metres (below zero: on it).
static func edge(kind: Array, p: Vector2) -> float:
	var best := 50.0
	for piece: Array in kind:
		var a: Vector2 = piece[0]
		var along: Vector2 = piece[1] - a
		var t := clampf((p - a).dot(along) / maxf(along.length_squared(), 0.0001), 0.0, 1.0)
		best = _melt(best, p.distance_to(a + along * t) - float(piece[2]))
	return best + waves(p)


static func _melt(a: float, b: float) -> float:
	var h := maxf(0.9 - absf(a - b), 0.0) / 0.9
	return minf(a, b) - h * h * 0.225


## Is there something else than the lawn here?
static func is_bare(p: Vector2, more := 0.0) -> bool:
	return minf(minf(edge(BARK, p), edge(PATHS, p)), minf(edge(SAND, p), p.distance_to(COURT) - COURT_WIDE - 0.1)) < more


## The same as rings, [middle, how wide], for whoever plants the open country: the bark, the paths, the sand, the
## court and the floor of the playhouse. Nothing grows by itself there.
static func bare_rings() -> Array:
	var rings := [[COURT, COURT_WIDE + 0.25], [PLAYHOUSE, 1.25]] + SEAMS
	for piece: Array in BARK + PATHS + SAND:
		var a: Vector2 = piece[0]
		var b: Vector2 = piece[1]
		var wide := float(piece[2]) + 0.15
		var many := ceili(a.distance_to(b) / wide)
		for k in many + 1:
			rings.append([a.lerp(b, float(k) / maxf(many, 1.0)), wide])
	return rings
