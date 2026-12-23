extends "res://scripts/critters/small_body.gd"
## Snails. Variant: 0 a honey shell, 1 a rose one, 2 a turquoise one. Their shells are bright, for the dusk of the mushroom planet.
## A snail flows along on a wave, and looks round corners with one eye at a time.

const NAME := "etana"
const HABIT := ["ground", 0.09, 4.0]
const VOICE := "squish"
const FOOD := ["greens", "berries"]

const COATS := [
	{"shell": [Color("ffce62"), Color("f0ab48")], "stripe": [Color("ff9c4c"), Color("e08040")]},
	{"shell": [Color("ff9dbb"), Color("e9789f")], "stripe": [Color("ec5f8c"), Color("c84a78")]},
	{"shell": [Color("7fe0dc"), Color("55bcc4")], "stripe": [Color("3fa9bd"), Color("2f88a4")]},
]


func _init() -> void:
	model = "snail"
	shadow = false
	quick = 0.55
	turns = 0.8
	acts = {"look": 4.0, "reach": 2.0, "shy": 1.5, "munch": 1.2, "sway": 1.5}
	calm_acts = ["look", "reach", "sway"]
	lasts = {"look": 3.0, "reach": 3.6, "shy": 3.4, "munch": 2.6, "sway": 3.4, "glad": 2.8, "hide": 4.0}


func build() -> void:
	paints = COATS[critter.variant % COATS.size()]
	super()


func _pose(_delta_now: float) -> void:
	var going := s("going", clampf(speed / 0.06, 0.0, 1.0), 1.0, 1.0)
	var wave := time * 3.2
	var reach := doing("reach", 0.3, 0.3)
	var munch := doing("munch", 0.25, 0.25)
	var glad := doing("glad", 0.12, 0.2)
	var sway := doing("sway", 0.2, 0.25)
	var asleep: bool = critter.mood == "sleep"
	# It draws itself in: only its shell is left.
	var k := part()
	var gone := s("gone", 1.0 if asleep else (smoothstep(0.0, 0.08, k) * (1.0 - smoothstep(0.5, 0.95, k)) if act == "hide" else 0.0), 3.0, 0.9)
	# It grows long and short again as it flows along.
	var flow := sin(wave) * 0.07 * going
	shift("body", Vector3(0.0, 0.0, 0.05 * flow))
	grow("body", Vector3(1.0 - flow * 0.3, 1.0, 1.0 + flow))
	grow("tail", Vector3(1.0, 1.0, (1.0 - flow * 1.6) * lerpf(1.0, 0.35, gone)))
	turn("tail", 0.0, s("tail", -spin * 0.4, 1.0, 1.0))
	shift("neck", Vector3(0.0, 0.0, 0.10 * gone))
	turn("neck", s("lift", reach * 0.42 - munch * 0.25 + glad * 0.15 + 0.03 * sin(wave) * going - 0.2 * gone, 1.6, 0.8), gaze.x * 0.35 + 0.25 * sin(act_at * 2.6) * sway)
	grow("neck", Vector3.ONE * lerpf(1.0, 0.45, gone))
	turn("head", -reach * 0.25 - munch * (0.5 + 0.1 * sin(time * 7.0)) + gaze.y * 0.4, gaze.x * 0.5 + 0.2 * sin(act_at * 2.6 - 0.6) * sway, glad * 0.22 * sin(act_at * 8.0))
	# The shell comes along a little later than the rest, and rocks.
	turn("shell", s("rock", -flow * 1.2 + reach * 0.08 - munch * 0.04, 1.1, 0.35), 0.0, glad * 0.16 * sin(act_at * 8.0 - 0.8) + 0.03 * sin(wave * 0.5) * going)
	var shy := swell(clampf(k / 0.7, 0.0, 1.0), 0.08, 0.6) if act == "shy" else 0.0
	for n: String in ["l", "r"]:
		var side := -1.0 if n == "l" else 1.0
		var mine := 1.0 if side == act_side else 0.0
		# One eye goes in, and comes out again when nothing has happened.
		var short := maxf(shy * mine, maxf(gone, 0.55 * (1.0 if _blink < 1.0 else 0.0) * sin(_blink * PI)))
		var long := s("long" + n, lerpf(1.0, 0.16, short) + 0.28 * reach + 0.16 * glad, 3.0, 0.6)
		grow("stalk_" + n, Vector3(lerpf(1.0, 1.15, short), long, lerpf(1.0, 1.15, short)))
		var over := s("over" + n, gaze.x * 0.35 + 0.10 * sin(time * 1.3 + side), 1.6, 0.5)
		turn("stalk_" + n, -0.5 * munch + 0.35 * gaze.y - 0.25 * glad * sin(act_at * 8.0), 0.0, over * 0.6 - 0.12 * side * reach + glad * 0.35 * sin(act_at * 8.0 - 1.4))
		grow("eye_" + n, Vector3(1.0 / lerpf(1.0, 1.15, short), 1.0 / long, 1.0 / lerpf(1.0, 1.15, short)))
		turn("feeler_" + n, 0.3 * sin(time * 2.3 + side) - 0.4 * munch, 0.2 * side * sin(time * 1.7))


func joy() -> void:
	play("glad")
	sound("squish", 6.0, -14.0)


func top() -> float:
	return 0.48 * size
