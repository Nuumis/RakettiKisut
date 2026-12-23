extends "res://scripts/critters/four_legs.gd"
## The pig and the piglet. Tickled behind the ears, a pig falls over on its side with pleasure.

const NAME := {"pig": "possu", "piglet": "pikkupossu"}
const HABIT := ["ground", 0.7, 5.0]
const VOICE := "oink"
const FOOD := ["apple", "carrot", "berries", "bun"]

## Pink, pink with dark spots, and brown.
const COATS := [
	{},
	{},
	{"fur": [Color("b9785a"), Color("855040")], "snout": [Color("d98f82"), Color("a76259")], "ear": [Color("96604a"), Color("6b4236")], "spot": [Color("7d4f3d"), Color("58372d")]},
]


func build() -> void:
	var little: bool = critter.species == "piglet"
	model = "piglet" if little else "pig"
	var coat: int = critter.variant % COATS.size()
	colors = COATS[coat]
	look = {"eyes": [Color("6b4a4a"), Color("38242a")], "fuzz": Vector2(0.05, 30.0), "plain": coat == 0}
	numbers = {
		"gaits": ["walk", "trot", "run"], "changes": [0.66, 1.50],
		"graze": Vector2(0.95, 0.60), "dip": 0.40, "turn": 0.9, "high": 0.8,
		"sit_reach": 0.86, "hooves": false, "lie_paws": 0.70,
		"sleep": {K.CURL: 0.30, K.NECK: -0.35, K.HEAD: -0.10, K.HEAD_YAW: 0.3, K.NECK_YAW: 0.2, K.TAIL_YAW: 0.0, K.TAIL_TURN: 0.0, K.TAIL_UP: 0.0, K.EARS: 0.0},
		"tail": [0.10, 3.0, 0.7], "ears": 1.0,
		"idle": ["sniff", "sniff", "shake", "yawn"], "idle_sit": ["yawn", "sniff"], "idle_lie": ["yawn", "sniff"],
	}
	happy = "leap" if little else "flop"
	super()


func long_of(what: String) -> float:
	return 3.4 if what == "flop" else super(what)


func play_own(what: String, t: float, long: float) -> bool:
	if what != "flop":
		return false
	# It leans, falls over on its side and paddles with its legs.
	var over := hill(t, 0.15, 0.60, long - 0.55, long)
	var bump := sin(clampf((t - 0.60) / 0.25, 0.0, 1.0) * PI) * 0.06
	mix_pose("lie", over)
	add(K.ROLL, (1.15 - bump * 3.0) * _act_side * over)
	add(K.HIP_Y, rig.leg * 0.10 * over)
	add(K.HEAD_ROLL, 0.75 * _act_side * over)
	add(K.HEAD, 0.10 * over)
	Poses.hold(rig, _now, _places, _turns)
	for k in 4:
		var leg: Array[int] = rig.legs[k]
		var from := rig.parents[leg[0]]
		var paddle := sin(t * 13.0 + k * 1.7) * hill(t, 0.7, 0.9, long - 0.9, long - 0.6)
		var at: Vector3 = _places[from] + _turns[from] * (rig.offsets[leg[0]] + Vector3(0.0, -rig.reach[k] * 0.86, rig.leg * (0.22 * paddle + (-0.14 if k < 2 else 0.14))))
		at.y = maxf(at.y, 0.0)
		put(k, at, over)
	smile(hill(t, 0.3, 0.6, long - 0.5, long - 0.2))
	return true
