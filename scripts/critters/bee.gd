extends "res://scripts/critters/small_body.gd"
## The bee, a small ball of fur that is always busy. The bumblebee (bumblebee.gd) is the same, only rounder and slower.
## They go from flower to flower with flower_guests.gd.

const NAME := {"bee": "mehiläinen", "bumblebee": "kimalainen"}
const HABIT := ["air", 0.9, 4.0]
const FLOAT := [0.4, 1.1]
const VOICE := "buzz"
const FOOD := []

## How heavy it is in the air (it sways and drops the more), and how fast its wings go.
var heavy := 0.6


func _init() -> void:
	model = "bee"
	shadow = false
	acts = {"look": 1.0}
	lasts = {"look": 1.5}
	turns = 0.5


func _pose(_delta_now: float) -> void:
	var sits := s("sits", 1.0 if critter.mood in ["sit", "sleep"] else 0.0, 3.0, 0.9)
	var fly := 1.0 - sits
	var sway := sin(time * 3.1) * 0.05 + sin(time * 5.3) * 0.025
	shift("body", Vector3(sway * heavy, (sin(time * 4.3) * 0.030 + sin(time * 2.1) * 0.03) * heavy, 0.0) * fly + Vector3(0.0, -0.020 * sits + 0.003 * sin(time * 17.0) * sits, 0.0))
	turn("body", (0.16 + 0.10 * sin(time * 4.3 + 0.7)) * fly - 0.30 * sits + 0.07 * sin(time * 11.0) * sits, sway * 2.0 * fly + 0.5 * sin(time * 1.3) * sits, -sway * 4.0 * fly)
	# On a flower its tail goes up and down while it drinks.
	turn("tail", 0.28 * fly + 0.10 * sin(time * 4.3 - 1.0) * fly + (0.10 + 0.14 * sin(time * 9.0)) * sits)
	turn("head", gaze.y * 0.4 - 0.25 * sits + 0.12 * sin(time * 9.0) * sits, gaze.x)
	for n: String in ["l", "r"]:
		var side := -1.0 if n == "l" else 1.0
		var beat := sin(time * 61.0) * 0.85 * fly
		turn("wing_" + n, 0.0, side * (-0.95 * sits), side * (0.35 * fly + beat - 0.05 * sits))


func joy() -> void:
	sound("buzz", 6.0, -18.0)


func top() -> float:
	return 0.22
