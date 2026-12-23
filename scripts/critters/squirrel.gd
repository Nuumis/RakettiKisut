extends "res://scripts/critters/four_legs.gd"
## The squirrel. It never walks if it can bound, sits up to eat from its paws, and flicks its tail.
## On a tree trunk it runs just as on the ground: turn it so that its feet are against the bark.

const NAME := "orava"
const HABIT := ["ground", 1.5, 8.0]
const VOICE := "chirp"
const FOOD := ["berries", "apple", "pea", "cookie"]

const COATS := [
	{},
	# Greyer, as in winter.
	{"fur": [Color("a58d82"), Color("74625f")], "tail": [Color("927a72"), Color("655553")], "dark": [Color("6d5650"), Color("483a3a")]},
]


func build() -> void:
	model = "squirrel"
	colors = COATS[critter.variant % COATS.size()]
	look = {"eyes": [Color("5e3a28"), Color("2c1a16")], "fuzz": Vector2(0.09, 150.0), "ring": [Color("ffe9cf"), Color("dcb796")], "ring_wide": 0.22}
	numbers = {
		"gaits": ["bound"], "changes": [], "step": 1.05,
		"alert_up": 1.15, "alert": {K.NECK: 0.50, K.HEAD: 0.02, K.BOW: 0.60, K.TAIL_UP: 0.35},
		"eat_up": true, "eat": {K.BOW: 0.85, K.TAIL_UP: 0.45, K.TAIL_BEND: 0.05},
		"sit": {K.TAIL_UP: 0.35},
		"sleep": {K.CURL: 1.7, K.NECK: -0.8, K.HEAD: -0.3, K.TAIL_UP: -0.9, K.TAIL_BEND: -0.25, K.TAIL_YAW: -1.25, K.TAIL_TURN: -0.62},
		"tail": [0.05, 2.3, 0.10], "tail_run": Vector2(-0.95, -0.12), "loose": 1.4, "ears": 0.7,
		"idle": ["flick", "wash", "sniff", "flick", "scratch"], "idle_sit": ["wash", "flick"], "often": Vector2(2.5, 7.0),
		"slow": 0.7,
	}
	happy = "spin"
	super()


func long_of(what: String) -> float:
	return {"flick": 0.8, "spin": 1.5}.get(what, super(what))


func play_own(what: String, t: float, long: float) -> bool:
	match what:
		"flick":
			var e := hill(t, 0.0, 0.1, long - 0.2, long)
			add(K.TAIL_UP, sin(t * 26.0) * 0.28 * e)
			add(K.TAIL_BEND, sin(t * 26.0 - 1.0) * 0.12 * e)
			return true
		"spin":
			# Once round its own tail in three quick hops.
			var round_it := smoothstep(0.05, 1.05, t)
			add(K.SPIN, TAU * round_it * _act_side)
			for k in 3:
				_hop_up(t - 0.05 - k * 0.34, 0.27, rig.leg * 0.55)
			add(K.TAIL_UP, sin(t * 24.0) * 0.18)
			smile(hill(t, 0.1, 0.25, long - 0.2, long))
			return true
	return false
