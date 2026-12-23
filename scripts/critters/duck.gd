extends "res://scripts/critters/bird_body.gd"
## Ducks. Variant: 0 a mallard drake, 1 its brown mate, 2 a white duck, 3 a duckling, 4 a brown
## mother with her ducklings behind her in a row, 5 the pink duck of the sakura planet.
##
## The ducklings swim where she swam: she remembers her way, and each of them has its place
## on it. When she stops they come close, and when she is petted they are glad too.

const Brood := preload("res://scripts/critters/brood.gd")

const NAME := "sorsa"
const HABIT := ["water", 0.55, 4.0]
const VOICE := "quack"
const FOOD := ["bread", "berries"]

const MOTHER := 4
const MANY_LITTLE := 5

const SNOW := [Color("fffdf0"), Color("ddd6c6")]
const PINK := [Color("ffd3dc"), Color("e0a3b4")]
const KINDS := [
	["duck", {}],
	["duck_hen", {}],
	["duck", {"head": SNOW, "white": SNOW, "breast": SNOW, "flank": SNOW, "back": [Color("fff6e4"), Color("d9cdb8")], "dark": [Color("f6ecd8"), Color("cdbfa8")], "bill": [Color("f79a45"), Color("d0702e")]}],
	["duckling", {}],
	["duck_hen", {}],
	["duck", {"head": [Color("e58aa2"), Color("b9607e")], "breast": PINK, "flank": SNOW, "back": [Color("f5b3c2"), Color("cf8499")], "dark": [Color("b9607e"), Color("8c455f")], "bill": [Color("f5b04c"), Color("cc8130")]}],
]

var _brood: Brood


func _init() -> void:
	gait = "walk"
	step = 0.09
	step_high = 0.03
	waddle = 0.16
	quick = 0.8
	turns = 1.5
	one_eye = 0.5
	beats = 6.0
	bounds = false
	fly_pitch = -0.1
	draft = 0.105
	floats = true
	acts = {"look": 4.0, "peck": 3.0, "preen": 2.0, "stretch": 1.0, "shake": 1.5, "wag": 2.0}
	acts_afloat = {"look": 4.0, "dabble": 2.5, "preen": 2.0, "shake": 1.2, "stretch": 0.8, "flutter": 0.5, "wag": 1.5}
	neck_shapes = {"down": [-48.0, -58.0], "under": [-62.0, -42.0], "up": [10.0, 6.0], "alert": [12.0, 8.0], "sleep": [44.0, 34.0], "preen": [26.0, 4.0],
			"swim": [6.0, -4.0], "fly": [-42.0, -28.0]}


func build() -> void:
	var kind: Array = KINDS[critter.variant % KINDS.size()]
	model = kind[0]
	paints = kind[1]
	if model == "duckling":
		_grow_small()
	super()
	if critter.variant == MOTHER:
		_hatch()


## What is different about a duckling.
func _grow_small() -> void:
	step = 0.05
	step_high = 0.018
	quick = 1.25
	draft = 0.040
	stub_wide = 1.3
	shadow = false
	beats = 9.0
	neck_shapes = {}
	acts = {"look": 4.0, "peck": 3.0, "shake": 1.0, "wag": 2.0}
	acts_afloat = {"look": 4.0, "dabble": 1.5, "shake": 1.0, "wag": 2.0}


func _hatch() -> void:
	_brood = Brood.new(self)
	for i in MANY_LITTLE:
		_brood.add("duck", 3, [0.92, 1.04, 0.98, 1.08, 0.88][i])


func live(delta: float) -> void:
	super(delta)
	if _brood != null:
		_brood.lead(delta)


func joy() -> void:
	if model == "duckling":
		play("hop_joy" if not _afloat else "flutter")
		return
	play("flutter" if _afloat or rng.randf() < 0.5 else "wag")
	if _brood != null:
		_brood.joy()
