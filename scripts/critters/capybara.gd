extends "res://scripts/critters/four_legs.gd"
## The capybara: it has a mandarin on its head and nothing in the world can worry it.
## When she pets it, it just closes its eyes.

const NAME := "kapybara"
const HABIT := ["ground", 0.5, 5.0]
const VOICE := "gulp"
const FOOD := ["apple", "carrot", "berries"]


func build() -> void:
	model = "capybara"
	look = {"eyes": [Color("7a4c30"), Color("3a231a")], "fuzz": Vector2(0.09, 60.0), "pupil": Vector3(0.62, 0.70, 1.5)}
	var drowsy := {K.LID: 0.40, K.LID_LOW: -0.80}
	numbers = {
		"stand": drowsy, "sit": drowsy, "alert": {K.LID: 0.75, K.NECK: 0.10},
		"gaits": ["walk", "trot"], "changes": [0.75], "step": 0.95, "bounce": 0.8,
		"graze": Vector2(1.05, 0.75), "dip": 0.42,
		"seat": 0.18, "sit_reach": 0.93,
		"lie": {K.LID: 0.30, K.LID_LOW: -0.75, K.NECK: -0.10},
		"sleep": {K.CURL: 0.25, K.NECK: -0.62, K.HEAD: -0.02, K.NECK_YAW: 0.10, K.HEAD_YAW: 0.15, K.EARS: 0.1},
		"turn": 1.0, "up": 0.35, "ears": 0.4, "slow": 1.5,
		"idle": ["bliss", "yawn", "sniff"], "idle_sit": ["bliss", "yawn"], "idle_lie": ["bliss", "yawn"],
		"often": Vector2(6.0, 15.0),
	}
	happy = "bliss"
	super()
