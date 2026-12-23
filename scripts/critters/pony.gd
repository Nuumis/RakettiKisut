extends "res://scripts/critters/four_legs.gd"
## The pony of the farm: small and round, with a mane like a haystack. She can ride it: seat() is the place on its back.

const NAME := {"pony": "poni", "foal": "varsa"}
const HABIT := ["ground", 1.0, 7.0]
const VOICE := "neigh"
const FOOD := ["apple", "carrot"]

const COATS := [
	{},
	{"fur": [Color("d9d3cd"), Color("9d96a3")], "pale": [Color("f7f1e8"), Color("c9c0c4")], "mane": [Color("6e6470"), Color("4a4250")], "ear": [Color("efc3bb"), Color("bb8f94")],
			"white": [Color("f3eee6"), Color("c2bac0")], "nose": [Color("5c4c52"), Color("3d3238")]},
]


func build() -> void:
	var little: bool = critter.species == "foal"  # (maatila: models/farm_foal.py)
	model = "foal" if little else "pony"
	colors = COATS[critter.variant % COATS.size()]
	look = {"eyes": [Color("6b4230"), Color("34201a")], "fuzz": Vector2(0.08, 40.0)}
	numbers = {
		"gaits": ["walk", "trot", "canter", "run"], "changes": [0.66, 1.35, 2.70], "step": 1.08,
		"sleep": {K.CURL: 0.35, K.NECK: -1.35, K.NECK_YAW: 0.35, K.HEAD: -0.15, K.HEAD_YAW: 0.5, K.TAIL_YAW: 0.5, K.TAIL_TURN: 0.1, K.EARS: 0.3},
		"graze": Vector2(1.90, 0.75), "dip": 0.35,
		"hooves": true, "instead": {"sit": "lie"},
		"tail": [0.09, 1.5, 0.22], "ears": 0.6, "tail_run": Vector2(0.55, 0.0),
		"idle": ["sniff", "mane", "yawn", "stamp", "shake"], "idle_lie": ["yawn", "sniff"],
	}
	happy = "nuzzle"
	if little:
		happy = "pronk"
		numbers["gaits"] = ["walk", "trot", "leap", "run"]
		numbers["graze"] = Vector2(2.2, 0.9)
		numbers["idle"] = ["sniff", "stamp", "shake", "yawn", "stamp"]
	super()


func long_of(what: String) -> float:
	return {"mane": 1.5, "stamp": 1.4}.get(what, super(what))


func play_own(what: String, t: float, long: float) -> bool:
	match what:
		"mane":
			# Proudly, so that the mane flies.
			var e := hill(t, 0.0, 0.25, long - 0.35, long)
			add(K.NECK, (0.22 + sin(t * 13.0) * 0.16) * e)
			add(K.HEAD, sin(t * 13.0 + 0.7) * 0.20 * e)
			add(K.HEAD_ROLL, sin(t * 11.0) * 0.34 * e)
			smile(e * 0.9)
		"stamp":
			var up := hill(t, 0.1, 0.35, 0.40, 0.52) + hill(t, 0.62, 0.85, 0.90, 1.02)
			var k := 1 if _act_side > 0.0 else 0
			put(k, _feet[k] + Vector3(0.0, rig.leg * 0.34 * up, -rig.leg * 0.18 * up), minf(up * 3.0, 1.0))
			add(K.FEET + k * Poses.EACH + 4, -1.0 * up)
			add(K.FEET + k * Poses.EACH + 3, -0.8 * up)
			add(K.HEAD, -0.12 * up)
		_:
			return false
	return true


## How she sits on it, for player.girl.pose_as(own.rider): astride, her hands in the mane, up and down with the trot,
## leaning forward in the run and over a jump.
func rider(_seconds: float, _girl: Node3D) -> Dictionary:
	var trots := (1.0 - clampf(absf(_speed - 2.2) / 1.2, 0.0, 1.0)) * _swing
	var fast := smoothstep(3.0, 7.0, _speed) * _swing
	var post := maxf(0.0, sin(_stride * TAU * 2.0 + 0.6)) * trots
	var hop := 0.0
	if _act == "jump":
		hop = hill(_act_time, 0.0, _jump_long * 0.35, _jump_long * 0.6, _jump_long)
	var ahead := 0.10 + 0.24 * fast + 0.30 * hop + 0.08 * post
	var reins := sin(_stride * TAU) * 0.06 * _swing
	return {
		"pose": [0.95 + 0.10 * hop, 0.95 + 0.10 * hop, 1.10 - 0.35 * post, 1.10 - 0.35 * post, 0.95 - reins, 0.95 - reins, 0.10, 0.10, 0.50, 0.50, 0.62, ahead],
		"up": -0.275 + 0.055 * post + 0.05 * hop + 0.02 * fast,
		"head": Vector3(-ahead * 0.6, 0.0, 0.0), "tail": 0.3 + 0.7 * fast, "ears": 0.25 * trots + 0.6 * fast + 0.6 * hop,
	}
