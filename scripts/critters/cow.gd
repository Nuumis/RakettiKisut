extends "res://scripts/critters/four_legs.gd"
## The cow with a bell and her calf. She is slow and kind, and when she is petted, she stretches her neck out and
## licks the air.

const NAME := {"cow": "lehmä", "calf": "vasikka"}
const HABIT := ["ground", 0.65, 6.0]
const VOICE := "moo"
const FOOD := ["apple", "carrot"]

const COATS := [
	{},
	{"fur": [Color("5b4a47"), Color("3c3032")]},
]


func build() -> void:
	var little: bool = critter.species == "calf"
	model = "calf" if little else "cow"
	colors = COATS[critter.variant % COATS.size()]
	look = {"eyes": [Color("6b4230"), Color("34201a")], "fuzz": Vector2(0.10, 26.0 if not little else 36.0), "pupil": Vector3(0.62, 0.62, 1.5)}
	numbers = {
		"gaits": ["walk", "trot", "leap" if little else "run"], "changes": [0.62, 1.40],
		"graze": Vector2(2.15, 1.05), "dip": 0.30, "turn": 1.0,
		"hooves": true, "instead": {"sit": "lie"},
		"sleep": {K.CURL: 0.40, K.NECK: -0.95, K.NECK_YAW: 0.9, K.HEAD: -0.30, K.HEAD_YAW: 0.9, K.TAIL_YAW: 0.4, K.TAIL_TURN: 0.1, K.EARS: 0.2},
		"tail": [0.22, 1.1, 0.35], "ears": 0.7, "slow": 1.0 if little else 1.35,
		"idle": ["sniff", "tail", "yawn", "tail", "shake"], "idle_lie": ["yawn", "sniff"], "often": Vector2(4.0, 11.0),
	}
	happy = "pronk" if little else "reach"
	super()


func _bend(delta: float) -> void:
	super(delta)
	var udder := rig.at("udder")
	if udder >= 0:
		var low := 1.0 - smoothstep(rig.rest[rig.back[0]].y * 0.62, rig.rest[rig.back[0]].y * 0.92, _now[K.HIP_Y])
		bones.set_bone_pose_scale(udder, Vector3(1.0 + 0.1 * low, 1.0 - 0.8 * low, 1.0))


func long_of(what: String) -> float:
	return {"reach": 2.6, "tail": 1.8}.get(what, super(what))


func play_own(what: String, t: float, long: float) -> bool:
	match what:
		"tail":
			# A swish at the flies.
			var e := hill(t, 0.0, 0.2, long - 0.4, long)
			add(K.TAIL_YAW, sin(t * 7.0) * 0.75 * e)
			add(K.TAIL_UP, 0.45 * absf(sin(t * 7.0)) * e)
			add(K.HEAD_ROLL, sin(t * 3.5) * 0.06 * e)
		"reach":
			var e := hill(t, 0.0, 0.5, long - 0.5, long)
			add(K.NECK, -0.42 * e)
			add(K.HEAD, 0.42 * e)
			add(K.JAW, maxf(0.0, sin(t * 7.0)) * 0.16 * e)
			add(K.HEAD_ROLL, sin(t * 3.0) * 0.12 * e)
			add(K.SPLAY, 0.22 * e)
			smile(e)
		_:
			return false
	return true
