extends "res://scripts/critters/small_body.gd"
## Ladybugs, as big as a cushion. Variant: 0 red, 1 yellow, 2 rose, 3 blue. When she pets one it opens its shell,
## whirrs up into the air for a moment and comes down again, a little dizzy.

const NAME := "leppäkerttu"
const HABIT := ["ground", 0.35, 5.0]
const VOICE := "buzz"
const FOOD := ["greens", "berries"]

const COATS := [
	{},
	{"shell": [Color("ffc94a"), Color("dd9a2e")]},
	{"shell": [Color("f58aa0"), Color("cc5f7c")]},
	{"shell": [Color("5f9fdc"), Color("3c74b0")]},
]

var _stride := 0.0


func _init() -> void:
	model = "ladybug"
	shadow = false
	turns = 0.6
	acts = {"look": 3.0, "wash": 2.0, "whirr": 2.0, "munch": 1.5, "wiggle": 1.5}
	calm_acts = ["look", "wash"]
	lasts = {"look": 1.8, "wash": 2.2, "whirr": 1.7, "munch": 2.0, "wiggle": 1.2, "loop": 2.8}


func build() -> void:
	paints = COATS[critter.variant % COATS.size()]
	super()


func _begin(what: String) -> void:
	if what in ["loop", "whirr"]:
		sound("buzz", 6.0, -18.0 if what == "loop" else -24.0)


func _pose(delta: float) -> void:
	var going := s("going", clampf(speed / 0.1, 0.0, 1.0), 3.0, 1.0)
	_stride += delta * clampf(speed / 0.16, 0.0, 5.0)
	var loop := swell(part(), 0.16, 0.12) if act == "loop" else 0.0
	var whirr := doing("whirr", 0.25, 0.25)
	var wash := doing("wash")
	var munch := doing("munch")
	var wiggle := doing("wiggle") * sin(act_at * 16.0)
	var rest := s("rest", 1.0 if critter.mood in ["sit", "lie", "sleep"] else 0.0, 1.4, 1.0)
	var open := s("open", clampf(maxf(loop * 1.6, whirr * 0.7), 0.0, 1.0), 3.4, 0.6)
	var air := loop * loop
	var turned := smoothstep(0.2, 0.8, part()) * TAU if act == "loop" else 0.0
	shift("body", Vector3(0.05 * sin(turned) * air, 0.34 * air + 0.012 * sin(time * 30.0) * air + 0.006 * sin(_stride * TAU * 2.0) * going - 0.030 * rest + 0.012 * whirr, 0.05 * (cos(turned) - 1.0) * air))
	turn("body", 0.32 * air + 0.05 * whirr - 0.10 * munch, turned * act_side + 0.10 * wiggle, 0.04 * sin(_stride * TAU) * going + 0.10 * sin(time * 9.0) * air)
	turn("head", gaze.y * 0.4 - 0.30 * munch - 0.10 * absf(sin(act_at * 9.0)) * munch - 0.2 * rest, gaze.x * 0.7, 0.18 * sin(time * 0.8) + 0.14 * wiggle)
	for n: String in ["l", "r"]:
		var side := -1.0 if n == "l" else 1.0
		# The shell halves go up and apart like the doors of a sports car.
		turn("shell_" + n, -0.80 * open, side * 0.55 * open, side * 0.45 * open)
		grow("wing_" + n, Vector3.ONE * maxf(open, 0.001))
		turn("wing_" + n, 0.0, 0.25 * side * sin(time * 47.0), side * (0.25 + 0.75 * sin(time * 71.0)) * open)
		var scrub := wash if side == act_side else 0.0
		turn("feeler_" + n, s("feel" + n, 0.25 * sin(time * 2.1 + side) - 0.6 * scrub * (0.5 + 0.5 * sin(act_at * 9.0)) - 0.3 * going, 3.0, 0.4), 0.2 * side * sin(time * 1.4))
		for leg in 3:
			var on := stride(_stride + 0.5 * float((leg + (0 if n == "l" else 1)) % 2), 0.45)
			var up := on.y * 0.40 * going + 0.45 * air + (scrub * (0.75 + 0.15 * sin(act_at * 18.0)) if leg == 0 else 0.0) + 0.16 * rest
			turn("leg_%s%d" % [n, leg + 1], 0.0, side * (-on.x * 0.32 * going + (0.65 * scrub if leg == 0 else 0.0)) + 0.25 * sin(time * 12.0 + leg) * air, side * up)


func joy() -> void:
	play("loop")
