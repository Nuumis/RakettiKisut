extends "res://scripts/critters/small_body.gd"
## Dolphins. The water planet lets them leap in long arcs (wildlife.gd); their bodies bend with the arc, and their
## tails beat up and down. Variant: 0 blue, 1 the rosy one of the jungle river.

const NAME := "delfiini"
const HABIT := ["leap", 4.2, 0.0]
const VOICE := "clicks"
const FOOD := ["fish"]

const ROSE := {"back": [Color("f0a3b0"), Color("c97888")], "side": [Color("f8c6c8"), Color("d89aa4")], "belly": [Color("fff2e8"), Color("e2c8c2")]}


func _init() -> void:
	model = "dolphin"
	acts = {}


func build() -> void:
	paints = ROSE if critter.variant % 2 == 1 else {}
	super()


func _live_idle(_delta_now: float) -> void:
	pass


func _pose(_delta_now: float) -> void:
	# Going up its back is hollow, at the top it is a bow, and it dives in after its nose.
	var fall := clampf(climb / 5.0, -1.0, 1.0)
	var flying: bool = absf(climb) > 0.6
	var bow := s("bow", (0.30 - 0.12 * fall) if flying else 0.0, 2.2, 0.8)
	var beat := time * (9.0 if fall > 0.2 else 4.5)
	var much := 0.16 if not flying else 0.24
	turn("body", sin(beat + 1.4) * 0.03)
	turn("head", -bow * 0.75 - sin(beat + 1.0) * 0.05, 0.10 * sin(time * 0.9))
	turn("tail1", bow * 0.65 + sin(beat) * much * 0.55)
	turn("tail2", bow * 0.80 + sin(beat - 0.8) * much)
	turn("fluke", bow * 0.40 + sin(beat - 1.7) * much * 1.9)
	for n: String in ["l", "r"]:
		var side := -1.0 if n == "l" else 1.0
		turn("arm_" + n, 0.0, side * -0.25 * bow, side * (0.35 * bow + 0.08 * sin(beat * 0.5)))
