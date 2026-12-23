extends "res://scripts/critters/four_legs.gd"
## The goat kid: springs for legs. When it is happy, it jumps sideways and butts the air.

const NAME := "kili"
const HABIT := ["ground", 1.2, 7.0]
const VOICE := "bleat"
const FOOD := ["apple", "carrot", "berries", "bun"]

const COATS := [
	{},
	{"fur": [Color("c08a5c"), Color("8a5b3e")], "patch": [Color("4e3d3a"), Color("352929")]},
]


func build() -> void:
	model = "goat"
	colors = COATS[critter.variant % COATS.size()]
	look = {"eyes": [Color("d9a441"), Color("7a4b25")], "fuzz": Vector2(0.09, 50.0)}
	numbers = {
		"gaits": ["walk", "trot", "leap"], "changes": [0.60, 1.30], "bounce": 1.25,
		"graze": Vector2(2.45, 1.15), "dip": 0.35,
		"hooves": true, "instead": {"sit": "lie"},
		"sleep": {K.CURL: 0.55, K.NECK: -0.95, K.NECK_YAW: 1.2, K.HEAD: -0.30, K.HEAD_YAW: 1.4, K.TAIL_YAW: 0.0, K.TAIL_TURN: 0.0, K.EARS: 0.2},
		"tail": [0.12, 5.0, 0.6], "ears": 0.9,
		"idle": ["sniff", "shake", "spring", "yawn"], "idle_lie": ["yawn", "sniff"], "often": Vector2(3.5, 10.0),
	}
	happy = "spring"
	super()


func long_of(what: String) -> float:
	return 1.7 if what == "spring" else super(what)


func play_own(what: String, t: float, long: float) -> bool:
	if what != "spring":
		return false
	# Twice into the air, twisted one way and then the other, and a little butt at the end.
	_hop_up(t, 0.42, rig.leg * 0.75)
	_hop_up(t - 0.52, 0.42, rig.leg * 0.60)
	var one := hill(t, 0.0, 0.18, 0.28, 0.44) - hill(t, 0.52, 0.70, 0.80, 0.96)
	add(K.CURL, 0.75 * one * _act_side)
	add(K.ROLL, 0.22 * one * _act_side)
	add(K.HEAD_ROLL, -0.35 * one * _act_side)
	var butt := hill(t, 1.05, 1.22, 1.30, 1.55)
	add(K.NECK, -0.55 * butt)
	add(K.HEAD, -0.65 * butt)
	add(K.HIP_Z, -rig.leg * 0.10 * butt)
	smile(hill(t, 0.1, 0.25, 0.95, 1.1))
	return true
