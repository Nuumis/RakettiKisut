extends "res://scripts/critters/small_body.gd"
## The caterpillar. A wave goes through it from its tail to its head, and that is how it gets on. Variant: 0 green,
## 1 orange, 2 violet. When she pets it, it stands up and waves about like a flag.

const NAME := "toukka"
const HABIT := ["ground", 0.10, 2.0]
const VOICE := "squish"
const FOOD := ["greens", "berries"]

const COATS := [
	{},
	{"one": [Color("f2a14e"), Color("cb7535")], "two": [Color("ffcf7a"), Color("e0a34e")], "spot": [Color("fff0b8"), Color("e2c987")], "shoe": [Color("6c5a8c"), Color("4a3d66")]},
	{"one": [Color("a48bd6"), Color("7862ab")], "two": [Color("cdb8f0"), Color("a48dcd")], "spot": [Color("ffd96a"), Color("e3ae42")], "shoe": [Color("5c9e8c"), Color("3f7768")]},
]

var _stride := 0.0


func _init() -> void:
	model = "caterpillar"
	size = 1.1
	shadow = false
	turns = 0.8
	acts = {"look": 3.0, "rise": 2.5, "munch": 3.0, "wave": 1.0}
	calm_acts = ["look", "munch"]
	lasts = {"look": 2.0, "rise": 3.2, "munch": 2.8, "wave": 1.8, "glad": 3.0}


func build() -> void:
	paints = COATS[critter.variant % COATS.size()]
	super()


func _pose(delta: float) -> void:
	var going := s("going", clampf(speed / 0.05, 0.0, 1.0), 2.0, 1.0)
	_stride += delta * clampf(speed / 0.10, 0.0, 3.0)
	var rise := s("rise", maxf(doing("rise", 0.25, 0.25), doing("glad", 0.15, 0.2) * 1.2), 2.0, 0.6)
	var munch := doing("munch", 0.15, 0.15)
	var glad := doing("glad", 0.15, 0.2)
	var wave := doing("wave") + glad
	var bend := s("bend", clampf(spin * 0.3, -0.6, 0.6), 1.5, 1.0)
	shift("body", Vector3.ZERO)
	# From the head backward: the first three lift off the ground when it rises.
	for k in 6:
		var name := "part%d" % (k + 1)
		var hump := pow(maxf(0.0, sin(_stride * TAU + k * 1.05)), 2.0) * going
		var lifted := maxf(0.0, rise * (1.0 - k / 2.6))
		var aside := sin(act_at * 6.0 - k * 0.5) * 0.030 * wave * lifted + bend * 0.02 * (2.5 - k) * (k - 2.5) * 0.3
		var breath := 1.0 + 0.03 * sin(time * 2.4 - k * 0.8)
		shift(name, Vector3(aside, 0.034 * hump + 0.080 * lifted * lifted + 0.010 * lifted, 0.012 * sin(_stride * TAU + k * 1.05 + 0.8) * going + 0.030 * lifted))
		turn(name, 0.45 * lifted, bend * 0.2 * (2.5 - k), 0.0)
		grow(name, Vector3(breath, breath, 1.0 - 0.10 * hump))
	var nod := 0.5 + 0.5 * sin(act_at * 12.0)
	var head_hump := pow(maxf(0.0, sin(_stride * TAU - 1.0)), 2.0) * going
	shift("head", Vector3(sin(act_at * 6.0 + 0.5) * 0.045 * wave * minf(rise, 1.0), 0.118 * rise * rise + 0.016 * rise + 0.020 * head_hump - (0.018 + 0.008 * nod) * munch, 0.040 * rise - 0.008 * nod * munch))
	turn("head", gaze.y * 0.5 + 0.20 * rise - (0.35 + 0.15 * nod) * munch, gaze.x, 0.30 * sin(act_at * 6.0) * wave + 0.12 * sin(time * 0.9))
	for n: String in ["l", "r"]:
		var side := -1.0 if n == "l" else 1.0
		turn("feeler_" + n, s("feel" + n, 0.25 * sin(time * 2.2 + side) + 0.3 * nod * munch - 0.2 * going, 3.0, 0.35), 0.0, side * 0.12 * sin(time * 1.6) - 0.25 * sin(act_at * 6.0 - 0.6) * wave)


func joy() -> void:
	play("glad")
	sound("squish", 5.0, -16.0)
