extends "res://scripts/critters/four_legs.gd"
## The fox: red, or white in the arctic. It trots about with a goal of its own. When she pets it,
## it bows down and asks her to play.

const NAME := "kettu"
const HABIT := ["ground", 1.3, 10.0]
const VOICE := "bark"
const FOOD := ["berries", "sausage", "egg"]

const COATS := [
	{},
	{"fur": [Color("fbf6f0"), Color("cfc8da")], "white": [Color("fffdf8"), Color("ddd6e2")], "sock": [Color("e6e0ea"), Color("b8b0c8")], "ear": [Color("f6d9d2"), Color("d2aeb0")]},
]


func build() -> void:
	model = "fox"
	colors = COATS[critter.variant % COATS.size()]
	look = {"eyes": [Color("c98a2e"), Color("6e3d14")]} if critter.variant == 0 else {"eyes": [Color("8fb7d6"), Color("3f5a80")]}
	numbers = {
		"stand": {K.TAIL_UP: -0.08, K.TAIL_BEND: 0.02},
		"graze": Vector2(1.95, 1.15), "dip": 0.40,
		"sit": {K.TAIL_YAW: -1.2, K.TAIL_TURN: -0.55, K.BOW: 0.42}, "seat": 0.12, "sit_feet": 0.42,
		"lie": {K.TAIL_YAW: -0.5, K.TAIL_TURN: -0.35},
		"sleep": {K.CURL: 2.1, K.NECK: -0.95, K.NECK_YAW: 0.9, K.HEAD: -0.25, K.HEAD_YAW: 1.35, K.HEAD_ROLL: 0.15, K.TAIL_YAW: -0.45, K.TAIL_TURN: -0.80},
		"tail": [0.10, 1.6, 0.42], "loose": 1.3,
		"idle": ["sniff", "shake", "scratch", "yawn", "stretch", "lick"],
	}
	happy = "bow"
	super()
