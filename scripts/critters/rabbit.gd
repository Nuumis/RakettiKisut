extends "res://scripts/critters/four_legs.gd"
## The rabbit: brown, grey, white or white with brown spots. It hops, sits up on its hind legs when it
## watches out, and washes its ears. When she pets it, it jumps up and twists in the air.

const BROWN := [Color("c8a27c"), Color("9a7656")]
const GREY := [Color("a9a7b0"), Color("7b7989")]
const WHITE := [Color("fffaf2"), Color("d6cdd2")]
const NAME := "pupu"
const HABIT := ["ground", 1.5, 7.0]
const VOICE := "blip"
const FOOD := ["carrot", "pea", "apple"]

const COATS := [
	{"fur": BROWN, "patch": BROWN}, {"fur": GREY, "patch": GREY}, {"fur": WHITE, "patch": WHITE}, {"fur": WHITE, "patch": [Color("b98a5e"), Color("8a6142")]},
]


func build() -> void:
	model = "rabbit"
	colors = COATS[critter.variant % COATS.size()]
	look = {"eyes": [Color("9a5f38"), Color("4a281c")], "fuzz": Vector2(0.10, 120.0)}
	numbers = {
		"gaits": ["hop"], "changes": [],
		"graze": Vector2(1.6, 0.9), "dip": 0.35,
		"alert_up": 1.12, "alert": {K.NECK: 0.55, K.HEAD: 0.05, K.BOW: 0.45},
		"sleep": {K.CURL: 0.35, K.NECK: -0.45, K.HEAD: -0.28, K.HEAD_YAW: 0.2, K.NECK_YAW: 0.2, K.EARS: 1.25, K.TAIL_YAW: 0.0, K.TAIL_TURN: 0.0},
		"idle": ["sniff", "wash", "wash", "scratch", "shake", "yawn"], "idle_sit": ["wash", "scratch", "sniff"],
		"ears": 1.2, "tail": [0.0, 1.0, 0.15], "turn": 1.0,
	}
	happy = "binky"
	super()


func long_of(what: String) -> float:
	return 1.35 if what == "binky" else super(what)


## High up with a twist, hind legs flung out to the side; then a small hop.
func play_own(what: String, t: float, _long: float) -> bool:
	if what != "binky":
		return false
	_hop_up(t - 0.10, 0.52, rig.leg * 2.4)
	_hop_up(t - 0.82, 0.32, rig.leg * 0.8)
	var twist := sin(clampf((t - 0.12) / 0.48, 0.0, 1.0) * PI)
	add(K.YAW, 0.85 * twist * _act_side)
	add(K.ROLL, 0.55 * twist * _act_side)
	add(K.CURL, -1.0 * twist * _act_side)
	add(K.SPLAY, 0.5 * twist)
	for k in [2, 3]:
		put(k, _own_places[k] + Vector3(0.35 * _act_side, 0.25, 0.75) * rig.leg * twist, 1.0 if twist > 0.0 else 0.0)
	smile(hill(t, 0.15, 0.3, 1.1, 1.3))
	return true
