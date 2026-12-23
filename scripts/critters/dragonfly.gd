extends "res://scripts/critters/small_body.gd"
## Dragonflies over the water. They stand still in the air, and are suddenly somewhere else. Variant: 0 turquoise, 1 blue, 2 red.

const NAME := "sudenkorento"
const HABIT := ["air", 1.3, 5.0]
const FLOAT := [0.4, 1.0]
const VOICE := "buzz"
const FOOD := []

const COATS := [
	{},
	{"coat": [Color("4f7fe0"), Color("3457ac")], "band": [Color("28407c"), Color("1c2d5a")], "eye": [Color("56d0c4"), Color("35a09c")]},
	{"coat": [Color("e8584a"), Color("b83a3c")], "band": [Color("8c2f3a"), Color("64222e")], "eye": [Color("f2b84a"), Color("c98a34")]},
]

var _dart := Vector3.ZERO
var _next := 0.0


func _init() -> void:
	model = "dragonfly"
	shadow = false
	acts = {}
	turns = 0.8


func build() -> void:
	paints = COATS[critter.variant % COATS.size()]
	super()


func _live_idle(_delta_now: float) -> void:
	pass


func _pose(delta: float) -> void:
	var sits := s("sits", 1.0 if critter.mood in ["sit", "sleep"] else 0.0, 3.0, 0.9)
	var fly := 1.0 - sits
	_next -= delta
	if _next <= 0.0:
		_next = rng.randf_range(0.5, 2.2)
		_dart = Vector3(rng.randf_range(-0.35, 0.35), rng.randf_range(-0.12, 0.25), rng.randf_range(-0.45, 0.35))
	var x := s("x", _dart.x * fly, 2.6, 0.75)
	var y := s("y", _dart.y * fly, 2.6, 0.75)
	var z := s("z", _dart.z * fly, 2.6, 0.75)
	var tilt := s("tilt", (_dart.x * fly - x) * 2.4, 5.0, 0.7)
	var nose := s("nose", (_dart.z * fly - z) * 1.4, 5.0, 0.7)
	shift("body", Vector3(x, y + 0.008 * sin(time * 7.0) * fly + 0.010 * sits, z))
	turn("body", clampf(nose, -0.5, 0.5), clampf(-tilt * 0.6, -0.8, 0.8), clampf(-tilt, -0.7, 0.7))
	turn("head", gaze.y * 0.5, gaze.x, 0.25 * sin(time * 1.1))
	turn("tail1", 0.10 * sin(time * 2.0) - 0.10 * sits, 0.12 * sin(time * 1.6))
	turn("tail2", 0.16 * sin(time * 2.0 - 0.7) - 0.12 * sits, 0.12 * sin(time * 1.6 - 0.7))
	for n: String in ["l", "r"]:
		var side := -1.0 if n == "l" else 1.0
		# The front pair and the back pair beat against each other; at rest all four lie out flat.
		turn("wing_" + n, 0.0, 0.10 * side * sin(time * 40.0) * fly, side * (0.12 + 0.42 * sin(time * 53.0) * fly))
		turn("hind_" + n, 0.0, 0.10 * side * sin(time * 40.0 + 2.0) * fly, side * (0.08 - 0.42 * sin(time * 53.0) * fly))


func top() -> float:
	return 0.2


func joy() -> void:
	_next = 0.0
