extends "res://scripts/critters/small_body.gd"
## Crested newts, small dragons. Variant: 0 the black and golden one, 1 a brown one with an orange belly,
## 2 a rosy one. It goes like a ribbon, waving from its nose to the tip of its tail, and warms one foot after the other.

const NAME := "salamanteri"
const HABIT := ["ground", 0.28, 3.0]
const VOICE := "squish"
const FOOD := []

const COATS := [
	{},
	{"skin": [Color("8a6a4c"), Color("5e4838")], "spot": [Color("6a4f3d"), Color("47362e")], "belly": [Color("ff8a4a"), Color("d8602f")], "fin": [Color("ff8a4a"), Color("d8602f")], "gold": [Color("ffd75a"), Color("e8a534")]},
	{"skin": [Color("f5b3b8"), Color("cf828e")], "spot": [Color("e58796"), Color("b75c71")], "belly": [Color("ffe6da"), Color("dfb9ae")], "fin": [Color("e0647f"), Color("b04a66")], "gold": [Color("ffe9a8"), Color("e6bd6a")]},
]

var _stride := 0.0


func _init() -> void:
	model = "newt"
	size = 1.15
	shadow = false
	turns = 0.7
	acts = {"look": 3.0, "lift": 3.0, "taste": 2.0, "wag": 2.0}
	calm_acts = ["look", "taste"]
	lasts = {"look": 2.0, "lift": 3.2, "taste": 1.6, "wag": 2.0, "round": 2.4}


func build() -> void:
	paints = COATS[critter.variant % COATS.size()]
	super()


func _pose(delta: float) -> void:
	var wet := s("wet", 1.0 if afloat else 0.0, 1.4, 1.0)
	var going := s("going", clampf(speed / 0.10, 0.0, 1.0), 2.5, 1.0)
	_stride += delta * clampf(speed / 0.12, 0.0, 4.0)
	var rest := s("rest", 1.0 if critter.mood in ["sit", "lie", "sleep"] else 0.0, 1.2, 1.0)
	var wave := _stride * TAU
	var much := 0.30 * going + 0.35 * wet
	if wet > 0.5:
		wave = time * (4.0 + 6.0 * speed)
	var wag := doing("wag") * sin(act_at * 9.0) * 0.5
	var chase := doing("round", 0.15, 0.2)      # it bends into a ring after its own tail
	var lift := doing("lift", 0.1, 0.1)
	var taste := doing("taste")
	shift("body", Vector3(0.0, -0.024 * rest - 0.044 * wet + 0.004 * lift, 0.0))
	turn("body", 0.10 * lift, sin(wave) * much * 0.55 + chase * act_at * 2.6 * act_side, 0.0)
	turn("head", gaze.y * 0.5 - 0.42 * rest + 0.25 * lift - 0.15 * taste + 0.10 * absf(sin(act_at * 10.0)) * taste, -sin(wave - 0.5) * much * 0.75 + gaze.x + chase * 0.6 * act_side, 0.2 * sin(time * 0.8) * (1.0 - going))
	turn("hip", 0.0, -sin(wave - 0.3) * much * 1.1 - chase * 0.75 * act_side, 0.0)
	turn("tail1", -0.14 * lift, -sin(wave - 1.1) * much * 1.2 + wag * 0.5 - chase * 0.8 * act_side - 0.45 * rest + 0.10 * sin(time * 0.9), 0.0)
	turn("tail2", -0.08 * going, -sin(wave - 1.9) * much * 1.4 + wag * 0.8 - chase * 0.8 * act_side - 0.55 * rest + 0.14 * sin(time * 0.9 - 0.7), 0.0)
	turn("tail3", -0.10 * going, -sin(wave - 2.7) * much * 1.6 + wag * 1.1 - chase * 0.7 * act_side - 0.6 * rest + 0.2 * sin(time * 0.9 - 1.4), 0.0)
	for n: String in ["l", "r"]:
		var side := -1.0 if n == "l" else 1.0
		for fore in [true, false]:
			var phase := _stride + (0.25 if (n == "l") == fore else 0.75)
			var on := stride(phase, 0.42)
			# It warms its feet: this one and the one across from it go up, then the other two.
			var pair := 1.0 if (n == "l") == fore else -1.0
			var warm := lift * maxf(0.0, sin(act_at * 3.4) * pair)
			var name: String = ("arm_" if fore else "leg_") + n
			turn(name, 0.0, side * (-on.x * 0.55 * going * (1.0 - wet) - 1.05 * wet * (1.0 if fore else 0.9)), side * (on.y * 0.40 * going * (1.0 - wet) + warm * 0.75 + 0.12 * rest))


func joy() -> void:
	play("round")
	sound("squish", 5.0, -15.0)
