extends "res://scripts/critters/four_legs.gd"
## The badger: low and broad, it waddles along with its nose to the ground, very busy with something.
## Petted, it rolls over on its back and wants to have its belly rubbed.

const NAME := "mäyrä"
const HABIT := ["ground", 0.7, 8.0]
const VOICE := "bark"
const FOOD := ["berries", "carrot", "apple"]


func build() -> void:
	model = "badger"
	look = {"eyes": [Color("c08a5a"), Color("5e3a28")], "fuzz": Vector2(0.13, 60.0), "ring": [Color("fff8ea"), Color("d5cabf")], "ring_wide": 0.14}
	numbers = {
		"stand": {K.NECK: -0.12, K.TAIL_UP: -0.10},
		"gaits": ["walk", "trot", "run"], "changes": [0.70, 1.6], "bounce": 1.2,
		"graze": Vector2(1.0, 0.6), "dip": 0.35,
		"sit": {K.BOW: 0.55},
		"sleep": {K.CURL: 1.8, K.NECK: -0.8, K.HEAD: -0.2},
		"tail": [0.08, 1.8, 0.35], "ears": 0.3,
		"idle": ["sniff", "sniff", "shake", "scratch", "yawn"],
	}
	happy = "roll"
	super()


func _move_body(delta: float) -> void:
	super(delta)
	# It rocks from side to side as it goes.
	_now[K.ROLL] += cos(_stride * TAU) * 0.07 * _swing
	_now[K.HEAD_ROLL] -= cos(_stride * TAU) * 0.04 * _swing
