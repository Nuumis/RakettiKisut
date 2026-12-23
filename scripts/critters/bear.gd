extends "res://scripts/critters/four_legs.gd"
## The bear cub: shy and curious. It stands up on its hind legs to see better, sits like a teddy bear, and when she
## pets it, it sits down and waves both its paws.

const NAME := "karhunpentu"
const HABIT := ["ground", 0.8, 9.0]
const VOICE := "bark"
const FOOD := ["berries", "apple", "fish", "honey"]

const COATS := [
	{},
	{"fur": [Color("7a503a"), Color("52352b")], "dark": [Color("573829"), Color("3b2620")], "collar": [Color("d9b68c"), Color("aa8866")]},
]


func build() -> void:
	model = "bear"
	colors = COATS[critter.variant % COATS.size()]
	look = {"eyes": [Color("7a4a30"), Color("39221a")], "fuzz": Vector2(0.11, 55.0)}
	numbers = {
		"gaits": ["walk", "trot", "run"], "changes": [0.70, 1.45], "bounce": 1.15,
		"graze": Vector2(1.25, 0.85), "dip": 0.42,
		"sit": {K.BOW: 0.75, K.KNEES: 0.75, K.SPREAD: 0.10}, "seat": 0.22, "sit_feet": 0.72, "sit_reach": 0.86, "sit_narrow": 0.60,
		"alert_up": 1.18, "alert": {K.HIP_Y: 0.30, K.HIP_Z: 0.10, K.NECK: 0.30, K.BOW: 0.10, K.KNEES: 0.15},
		"sleep": {K.CURL: 1.35, K.NECK: -0.75, K.HEAD: -0.20, K.HEAD_YAW: 1.1},
		"tail": [0.0, 1.0, 0.0], "ears": 0.4,
		"idle": ["sniff", "scratch", "shake", "yawn", "stretch"], "idle_sit": ["yawn", "scratch", "lick"],
	}
	happy = "wave"
	super()


func long_of(what: String) -> float:
	return 2.6 if what == "wave" else super(what)


func play_own(what: String, t: float, long: float) -> bool:
	if what != "wave":
		return false
	var down := hill(t, 0.0, 0.45, long - 0.5, long)
	mix_pose("sit", down)
	put_feet("sit", down, [2, 3])
	add(K.PITCH, 0.16 * down)
	add(K.ROLL, sin(t * 6.5) * 0.10 * down)
	add(K.HEAD_ROLL, sin(t * 6.5 + 0.6) * 0.16 * down)
	add(K.JAW, 0.22 * down)
	Poses.hold(rig, _now, _places, _turns)
	for k in 2:
		var side := -1.0 if k == 0 else 1.0
		var shoulder: Vector3 = _places[rig.parents[rig.legs[k][0]]] + _turns[rig.parents[rig.legs[k][0]]] * rig.offsets[rig.legs[k][0]]
		var wave := sin(t * 13.0 + k * 1.4)
		put(k, shoulder + Vector3(side * (0.09 + 0.035 * wave), 0.045 + 0.055 * wave, -0.22), down)
		mix(K.FEET + k * Poses.EACH + 3, 0.7 + 0.3 * wave, down)
	smile(hill(t, 0.2, 0.45, long - 0.4, long - 0.1))
	return true
