extends "res://scripts/critters/four_legs.gd"
## The mouse: tiny, all ears. It scurries, stops, sits up and washes its whiskers.

const NAME := "hiiri"
const HABIT := ["ground", 0.55, 3.5]
const VOICE := "squeak"
const FOOD := ["berries", "bread", "cookie", "pea"]

const COATS := [
	{},
	{"fur": [Color("a7a3ad"), Color("76727f")]},
	{"fur": [Color("fff8f0"), Color("d8cdd0")]},
]


func build() -> void:
	model = "mouse"
	colors = COATS[critter.variant % COATS.size()]
	look = {"eyes": [Color("5a3a30"), Color("2a1a18")], "fuzz": Vector2(0.08, 260.0)}
	numbers = {
		"gaits": ["trot", "bound"], "changes": [1.35], "step": 1.35,
		"alert_up": 1.05, "alert": {K.NECK: 0.45, K.BOW: 0.55}, "eat_up": true, "eat": {K.BOW: 0.75},
		"sleep": {K.CURL: 1.9, K.TAIL_YAW: -0.7, K.TAIL_TURN: -0.6},
		"tail": [0.16, 1.4, 0.25], "ears": 0.35, "slow": 0.6,
		"idle": ["wash", "sniff", "wash", "scratch"], "idle_sit": ["wash", "sniff"], "often": Vector2(2.0, 6.0),
	}
	happy = "leap"
	super()
