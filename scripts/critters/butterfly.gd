extends "res://scripts/critters/small_body.gd"
## Butterflies with wings like church windows. Variant: 0 a golden one, 1 a rose one, 2 a blue swallowtail,
## 3 a pale pink one, 4 a turquoise swallowtail that shines a little in the dusk, 5 a lemon one.
##
## They do not fly straight: a few beats up, a moment's fall, a tumble to the side. When one sits (critter.mood "sit",
## see flower_guests.gd) it opens and folds its wings slowly.

const NAME := "perhonen"
const HABIT := ["air", 0.8, 5.0]
const FLOAT := [0.7, 1.7]
const VOICE := "blip"
const FOOD := []

const KINDS := [
	["butterfly", {}],
	["butterfly", {"one": [Color("f0708c"), Color("cf4d6e")], "two": [Color("ffb0b8"), Color("e98596")], "three": [Color("ffd968"), Color("eeb23e")]}],
	["swallowtail", {}],
	["butterfly", {"one": [Color("ffd0e4"), Color("eea6c4")], "two": [Color("fff4f6"), Color("f0ced8")], "three": [Color("f19ab8"), Color("d5708f")], "ink": [Color("8a5a72"), Color("654056")]}],
	["swallowtail", {"one": [Color("74ead8"), Color("4fcfc2")], "two": [Color("c4fff0"), Color("93e6d4")], "three": [Color("4bb9c6"), Color("3897ab")], "ink": [Color("33506a"), Color("263c52")]}],
	["swallowtail", {"one": [Color("fff08a"), Color("e9c94f")], "two": [Color("fffbd0"), Color("ecdf96")], "three": [Color("ffb648"), Color("e08e30")], "dot": [Color("ee5f4c"), Color("c04438")]}],
]

var _beat := 0.0
var _rate := 7.0
var _gust := 0.0
var _drop := 0.0


func _init() -> void:
	shadow = false
	acts = {}
	turns = 0.2


func build() -> void:
	var kind: Array = KINDS[critter.variant % KINDS.size()]
	model = kind[0]
	paints = kind[1]
	super()


func _live_idle(_delta_now: float) -> void:
	pass


func _pose(delta: float) -> void:
	var sits := s("sits", 1.0 if critter.mood in ["sit", "sleep"] else 0.0, 2.4, 0.9)
	# Every now and then it stops beating for a moment and falls a little.
	_gust -= delta
	if _gust <= 0.0:
		_gust = rng.randf_range(0.25, 0.9)
		_rate = 0.0 if _rate > 1.0 and rng.randf() < 0.45 else rng.randf_range(6.0, 9.5)
	_beat += delta * TAU * lerpf(_rate, 0.0, sits)
	var beating := s("beating", (1.0 if _rate > 1.0 else 0.0) * (1.0 - sits), 3.0, 1.0)
	_drop = s("drop", (0.05 if beating > 0.5 else -0.07) * (1.0 - sits), 0.8, 0.55)
	var wing := (0.12 + 0.95 * sin(_beat)) * beating + 0.42 * (1.0 - beating) * (1.0 - sits)
	# Sitting: up together, slowly apart, together again.
	var fan := 0.5 + 0.5 * sin(time * 1.5) * (0.6 + 0.4 * sin(time * 0.37))
	wing = lerpf(wing, lerpf(1.42, 0.25, fan), sits)
	var side_way := sin(time * 2.3) * 0.05 + sin(time * 3.9 + 1.0) * 0.03
	shift("body", Vector3(side_way * (1.0 - sits), _drop - 0.028 * sin(_beat - 0.5) * beating + sin(time * 1.3) * 0.05 * (1.0 - sits) + 0.012 * sits, 0.0))
	turn("body", (0.30 + 0.10 * sin(_beat)) * (1.0 - sits) + 0.10 * sits, side_way * 2.0, -side_way * 5.0 * (1.0 - sits))
	turn("tail", 0.25 - 0.22 * sits + 0.12 * sin(_beat - 1.0) * beating)
	turn("head", 0.0, gaze.x)
	for n: String in ["l", "r"]:
		var side := -1.0 if n == "l" else 1.0
		turn("wing_" + n, 0.0, side * 0.12 * cos(_beat) * beating, side * wing)
		turn("hind_" + n, 0.0, 0.0, side * (-0.16 * cos(_beat) * beating))


func top() -> float:
	return 0.25


func joy() -> void:
	_gust = 0.0
