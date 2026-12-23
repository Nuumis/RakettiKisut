extends "res://scripts/critters/bird_body.gd"
## A hen's chick, a ball of down. Variant: 0 yellow, 1 brown, 2 cream.

const NAME := "tipu"
const HABIT := ["ground", 0.5, 2.0]
const VOICE := "peep"
const FOOD := ["bread"]

const COATS := [
	{},
	{"down": [Color("d79c5c"), Color("a26c40")], "soft": [Color("f3d6a2"), Color("cda672")]},
	{"down": [Color("fff1c4"), Color("dfc795")], "soft": [Color("fffaea"), Color("e6d9b8")]},
]


func _init() -> void:
	model = "chick"
	gait = "walk"
	step = 0.045
	step_high = 0.018
	waddle = 0.14
	nod = 0.5
	quick = 1.3
	turns = 1.5
	one_eye = 0.6
	beats = 9.0
	stub_wide = 1.3
	shadow = false
	acts = {"look": 4.0, "peck": 6.0, "shake": 1.0, "wag": 0.6, "flap": 0.8}
	lasts = {"flap": 0.9}


func build() -> void:
	paints = COATS[critter.variant % COATS.size()]
	super()


func _do(what: String, t: float, k: float) -> void:
	if what == "flap":
		_flutter(t, k)
	else:
		super(what, t, k)


func _begin(what: String) -> void:
	super(what)
	if what in ["peck", "flap"]:
		sound("peep", 5.0, -20.0, 1600)
