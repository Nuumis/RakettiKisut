extends "res://scripts/critters/small_body.gd"
## The seal. On land it throws itself forward on its belly like a caterpillar, lies like a banana with its head and
## its tail in the air, scratches itself, and claps its hands when somebody is nice to it. In the water it
## stands upright and looks about, with only its head showing. Variant: 0 grey, 1 a white pup, 2 a dark one.

const NAME := "norppa"
const HABIT := ["ground", 0.3, 3.0]
const VOICE := "arf"
const FOOD := ["fish"]

const COATS := [
	{},
	{"fur": [Color("f8f4e8"), Color("cfcdc8")], "pale": [Color("fffdf6"), Color("e0ddd4")], "spot": [Color("e4dfd2"), Color("bcb8b0")]},
	{"fur": [Color("6d7788"), Color("4b5466")], "pale": [Color("c3c8cc"), Color("959da8")], "spot": [Color("4f586b"), Color("373e50")]},
]

var _stride := 0.0
var _claps := 0


func _init() -> void:
	model = "seal"
	quick = 0.75
	turns = 0.9
	acts = {"look": 3.0, "banana": 2.5, "scratch": 2.0, "clap": 1.5, "roll": 1.5, "arf": 1.0}
	calm_acts = ["look", "banana", "scratch"]
	lasts = {"look": 2.4, "banana": 4.0, "scratch": 3.2, "clap": 2.4, "roll": 4.4, "arf": 1.6, "munch": 1.8}


func build() -> void:
	paints = COATS[critter.variant % COATS.size()]
	if critter.variant % COATS.size() == 1:
		size = 0.72
		quick = 1.0
	super()


func _may(name: String) -> bool:
	return not afloat or name in ["look", "arf", "clap"]


func _begin(what: String) -> void:
	_claps = 0
	if what == "arf":
		sound("arf", 12.0, -14.0, 5000)


func _pose(delta: float) -> void:
	var wet := s("wet", 1.0 if afloat else 0.0, 1.0, 1.0)
	var going := s("going", clampf(speed / 0.10, 0.0, 1.0), 2.0, 1.0) * (1.0 - wet)
	_stride += delta * clampf(speed / 0.26, 0.0, 3.0)
	var rest := s("rest", 1.0 if critter.mood in ["lie", "sleep"] else 0.0, 1.0, 1.0)
	var beat := _stride * TAU
	# Up with its chest, forward, down; and the wave runs on through its belly into its tail.
	var chest := maxf(0.0, sin(beat)) * going
	var belly := maxf(0.0, sin(beat - 1.5)) * going
	var tail := maxf(0.0, sin(beat - 2.6)) * going
	var banana := doing("banana", 0.2, 0.25)
	var scratch := doing("scratch", 0.18, 0.18)
	var clap := doing("clap", 0.12, 0.14)
	var roll := doing("roll", 0.24, 0.24)
	var arf := doing("arf", 0.1, 0.1)
	var munch := doing("munch", 0.15, 0.2)
	var cry := pow(maxf(0.0, sin(act_at * 14.0)), 2.0) * (arf + 0.6 * clap)
	var over := (0.95 * scratch + (2.5 + 0.25 * sin(act_at * 5.0)) * roll) * act_side + 0.35 * rest
	var tilt := s("over", over, 1.4, 0.75)
	var flipped := (1.0 - cos(tilt)) * 0.5  # on its back: it looks at the world the wrong way up, and lifts its head to do it
	shift("body", Vector3(0.0, 0.05 * flipped + 0.035 * belly + 0.012 * absf(sin(act_at * 9.0)) * clap - 0.20 * wet + 0.012 * sin(time * 1.6) * wet + 0.010 * absf(tilt), -0.07 * sin(beat - 0.7) * going))
	turn("body", 0.10 * chest - 0.10 * belly + 0.10 * clap + 0.85 * wet, 0.0, tilt)
	# (What points backward goes up when it is turned the other way.)
	turn("tail1", -(-0.22 * belly + 0.28 * tail + 0.36 * banana - 0.55 * wet + 0.2 * roll), 0.10 * sin(time * 1.2) + 0.25 * sin(act_at * 4.0) * roll - spin * 0.15, 0.0)
	turn("tail2", -(0.35 * tail + 0.72 * banana - 0.15 * wet), 0.14 * sin(time * 1.2 - 0.6) + 0.35 * sin(act_at * 4.0 - 0.6) * roll + 0.3 * sin(time * 3.0) * wet, 0.0)
	turn("chest", 0.30 * chest - 0.12 * belly + 0.22 * banana + 0.16 * clap + 0.14 * arf - 0.18 * rest - 0.45 * munch - 0.30 * wet - 0.55 * flipped, gaze.x * 0.30, 0.0)
	grow("chest", Vector3(1.0 + 0.015 * sin(time * 1.9), 1.0 + 0.015 * sin(time * 1.9), 1.0))
	turn("head", -0.32 * chest - 0.10 * banana + 0.30 * cry + gaze.y * 0.6 - 0.25 * rest - 0.35 * munch - 0.40 * wet - 0.75 * flipped, gaze.x * 0.75 + 0.25 * sin(act_at * 3.0) * roll, 0.22 * sin(act_at * 9.0) * clap + 0.10 * sin(time * 0.7) - tilt * 0.45)
	if (act == "clap" or act == "arf") and floorf(act_at * 2.9) > _claps and act_at < act_long - 0.4:
		_claps = int(act_at * 2.9)
		if act == "clap":
			sound("slap", 8.0, -22.0)
	shut = maxf(shut, 0.75 * maxf(banana, maxf(roll, scratch * 0.8)))
	for n: String in ["l", "r"]:
		var side := -1.0 if n == "l" else 1.0
		var above := 1.0 if side == -act_side else 0.0
		var hit := 0.5 + 0.5 * cos(act_at * TAU * 2.9)
		# Pushing itself along, clapping before its chest, scratching the flank that is up, paddling.
		var press := sin(beat + 0.6) * going
		var paddle := sin(time * 2.2 + (0.0 if n == "l" else 1.0)) * wet
		turn("arm_" + n, 0.35 * press + clap * 0.75 + 0.2 * paddle, side * (clap * (1.25 - 0.75 * hit) - 0.3 * press - 0.9 * scratch * above),
				side * (0.10 * chest + clap * 0.35 + 0.7 * banana * 0.2 + scratch * above * (-0.9 + 0.25 * sin(act_at * 16.0)) + roll * 0.3 + 0.35 * wet + 0.25 * paddle))
		turn("hand_" + n, 0.0, side * (0.45 * clap + 0.2 * press), side * (0.30 * press - 0.4 * scratch * above + 0.3 * paddle))
		turn("foot_" + n, -(0.25 * tail + 0.30 * banana), side * (0.22 + 0.30 * banana + 0.25 * sin(time * 2.0) * banana - 0.15 * going + 0.35 * roll * sin(act_at * 6.0)), 0.0)


func joy() -> void:
	play("clap")
	sound("arf", 12.0, -13.0)


## Room for the talk of a seal with a name: how high its head is.
func top() -> float:
	return 0.62 * size
