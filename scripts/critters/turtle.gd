extends "res://scripts/critters/small_body.gd"
## Turtles. Variant: 0 green with a golden shell, 1 a sandy one with a dark shell, 2 a blue one of the sea.
## Slow, and in no hurry about it. When she pets one it is so shy that it draws everything in, and then peeps out.

const NAME := "kilpikonna"
const HABIT := ["ground", 0.17, 5.0]
const VOICE := "blip"
const FOOD := ["greens", "berries"]

const COATS := [
	{},
	{"skin": [Color("dcc08a"), Color("a98a5e")], "shell": [Color("5b4a3a"), Color("3c3029")], "field": [Color("a9814f"), Color("7a5a38")]},
	{"skin": [Color("7fb8c4"), Color("52899c")], "shell": [Color("35607c"), Color("244560")], "field": [Color("5fa5a8"), Color("3f7c86")], "rim": [Color("d9ecd8"), Color("a5c4b4")]},
]

var _stride := 0.0


func _init() -> void:
	model = "turtle"
	turns = 0.8
	quick = 0.6
	acts = {"look": 4.0, "peek": 1.4, "stretch": 2.0, "munch": 1.5, "wag": 1.0}
	calm_acts = ["look", "stretch", "wag"]
	lasts = {"look": 3.0, "peek": 4.6, "stretch": 3.6, "munch": 2.6, "wag": 1.4, "hide": 4.2}


func build() -> void:
	paints = COATS[critter.variant % COATS.size()]
	super()


func _pose(delta: float) -> void:
	var going := s("going", 1.0 if speed > 0.02 or absf(spin) > 0.4 else 0.0, 1.6, 1.0)
	_stride = fposmod(_stride + delta * (clampf(speed / 0.17, 0.0, 6.0) + absf(spin) * 0.5), 1.0)
	# In: at once. Out: one eye first, slowly.
	var k := part()
	var gone := 0.0
	if act == "hide":
		gone = smoothstep(0.0, 0.07, k) * (1.0 - 0.55 * smoothstep(0.42, 0.56, k) - 0.45 * smoothstep(0.76, 1.0, k))
	elif act == "peek":
		gone = smoothstep(0.05, 0.3, k) * (1.0 - smoothstep(0.62, 0.95, k)) * 0.8
	var asleep: bool = critter.mood == "sleep"
	gone = s("gone", 0.86 if asleep else gone, 5.0 if act == "hide" and k < 0.2 else 2.0, 0.9)
	var long := doing("stretch", 0.35, 0.3)
	var munch := doing("munch", 0.2, 0.2)
	var rest := s("rest", 1.0 if critter.mood in ["sit", "lie", "sleep"] else 0.0, 1.0, 1.0)
	var bob := sin(_stride * TAU * 2.0) * going
	var swim := s("swim", 1.0 if afloat else 0.0, 1.0, 1.0)
	shift("body", Vector3(0.0, -0.030 * maxf(gone, rest) + 0.006 * bob - 0.055 * swim + 0.008 * long, 0.0))
	turn("body", 0.05 * long + 0.02 * bob, sin(_stride * TAU) * 0.05 * going, sin(_stride * TAU + 0.8) * 0.055 * going)
	# Its neck comes out like a drawer.
	shift("neck", Vector3(0.0, -0.030 * gone, 0.150 * gone - 0.030 * long - 0.010 * bob))
	grow("neck", Vector3(1.0, 1.0, lerpf(1.0, 0.55, gone) + 0.22 * long))
	turn("neck", -0.10 * gone + 0.18 * long - munch * 0.45 + gaze.y * 0.3 * (1.0 - gone), gaze.x * 0.45 * (1.0 - gone))
	grow("head", Vector3(1.0, 1.0, 1.0 / (lerpf(1.0, 0.55, gone) + 0.22 * long)) * lerpf(1.0, 0.88, gone))
	turn("head", gaze.y * 0.5 * (1.0 - gone) + 0.10 * long - munch * (0.35 + 0.12 * sin(time * 9.0)), gaze.x * 0.6 * (1.0 - gone), 0.16 * sin(time * 0.6) * (1.0 - gone))
	if act == "hide" and k < 0.44:
		shut = 1.0
	shut = maxf(shut, 0.55 * long)
	for n: String in ["l", "r"]:
		var side := -1.0 if n == "l" else 1.0
		for fore in [true, false]:
			var phase := _stride + (0.0 if (n == "l") == fore else 0.5)
			var on := stride(phase, 0.4)
			var paddle := sin(time * 2.6 + (0.0 if fore else 1.6))
			var name: String = ("arm_" if fore else "leg_") + n
			var reach := on.x * 0.42 * going * (1.0 - swim) + paddle * 0.55 * swim
			turn(name, 0.0, -side * reach + (0.3 if fore else -0.3) * side * swim, side * (on.y * 0.36 * going * (1.0 - swim) + 0.25 * swim * paddle))
			shift(name, Vector3(-0.075 * side, 0.010, 0.085 if fore else -0.085) * gone + Vector3(0.0, 0.026 * rest, 0.0))
			grow(name, Vector3.ONE * lerpf(1.0, 0.66, gone))
	turn("tail", 0.0, sin(time * 9.0) * 0.5 * doing("wag") + sin(_stride * TAU) * 0.2 * going)
	grow("tail", Vector3.ONE * lerpf(1.0, 0.5, gone))


func joy() -> void:
	play("hide")
	sound("pop", 6.0, -18.0)
