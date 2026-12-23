extends "res://scripts/critters/four_legs.gd"
## The sheep, a cloud on four legs, and the lamb. "shorn_sheep" is a sheep whose wool has just been cut.

const NAME := {"sheep": "lammas", "lamb": "karitsa", "shorn_sheep": "lammas"}
const HABIT := ["ground", 0.7, 6.0]
const VOICE := "bleat"
const FOOD := ["apple", "carrot", "berries"]

const COATS := [
	{},
	{"wool": [Color("a98b76"), Color("7a6158")], "face": [Color("4a3a37"), Color("322726")]},
	{"face": [Color("f3dcc6"), Color("c9a893")], "ear": [Color("f2b9ac"), Color("c58a82")]},
]


func build() -> void:
	var little: bool = critter.species == "lamb"
	var bare: bool = critter.species == "shorn_sheep"
	model = "lamb" if little else ("shorn" if bare else "sheep")
	colors = (COATS[critter.variant % COATS.size()] as Dictionary).duplicate()
	if bare:
		colors["wool"] = [Color("f9cfc0"), Color("d29c92")]
	var pale_face: bool = critter.variant % COATS.size() == 2
	look = {"eyes": [Color("c98a3e"), Color("6d3f24")], "fuzz": Vector2(0.06, 50.0), "ink": Color("7a4c44") if pale_face else Color("241a1a")}
	if not pale_face:
		look["ring"] = [Color("8a6f64"), Color("5d4842")]
		look["ring_wide"] = 0.22
	numbers = {
		"gaits": ["walk", "trot", "leap" if little else "run"], "changes": [0.62, 1.45], "bounce": 1.2 if little else 1.0,
		"graze": Vector2(2.10, 1.05), "dip": 0.40, "turn": 1.0,
		"hooves": true, "instead": {"sit": "lie"},
		"sleep": {K.CURL: 0.45, K.NECK: -0.85, K.NECK_YAW: 0.8, K.HEAD: -0.25, K.HEAD_YAW: 0.9, K.TAIL_YAW: 0.0, K.TAIL_TURN: 0.0, K.EARS: 0.2},
		"tail": [0.05, 1.8, 0.55 if little else 0.3], "ears": 0.6,
		"idle": ["sniff", "shake", "yawn", "sniff"], "idle_lie": ["yawn", "sniff"],
	}
	happy = "pronk"
	super()
