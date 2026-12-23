extends "res://scripts/critters/bird_body.gd"
## The small birds. Variant: 0 a great tit, 1 a bullfinch, 2 a robin, 3 a blue tit,
## 4 a long-tailed tit (all white), 5 the pink finch of the sakura planet, 6 a bullfinch's wife.

const NAME := "lintu"
const HABIT := ["ground", 0.8, 6.0]
const VOICE := "chirp"
const FOOD := ["berries", "bread"]
const FLIES := true

const BLUE := [Color("5b93c9"), Color("3c6da3")]
const DARK_BLUE := [Color("36507c"), Color("263a5e")]
const SNOW := [Color("fffdf0"), Color("dcd8c6")]

## The model and the paints of each kind.
const KINDS := [
	["bird_tit", {}],
	["bird_finch", {}],
	["bird_robin", {}],
	["bird_tit", {"cap": BLUE, "brow": SNOW, "stripe": DARK_BLUE, "belly": [Color("f8dc5e"), Color("d6ab3a")], "wing": BLUE, "back": [Color("9db978"), Color("6f8d58")]}],
	["bird_longtail", {}],
	["bird_finch", {"cap": [Color("d86f8d"), Color("a84a6c")], "breast": [Color("ffb3c6"), Color("e0879f")], "back": [Color("9a7566"), Color("70503f")], "white": [Color("fff4f2"), Color("ecd2d4")]}],
	["bird_finch", {"breast": [Color("c9a596"), Color("9b7a72")]}],
]


func _init() -> void:
	shadow = false


func build() -> void:
	var kind: Array = KINDS[critter.variant % KINDS.size()]
	model = kind[0]
	paints = kind[1]
	if model == "bird_robin":
		stance = 0.12
	super()
