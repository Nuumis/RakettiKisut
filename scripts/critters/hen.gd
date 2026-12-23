extends "res://scripts/critters/fowl.gd"
## Hens. Variant: 0 a brown one, 1 a white one, 2 a dark one with a silver collar,
## 3 a brown one with her chicks, 4 a white one with her chicks.

const Brood := preload("res://scripts/critters/brood.gd")

const NAME := "kana"
const HABIT := ["ground", 0.5, 4.0]
const VOICE := "cluck"
const FOOD := ["bread", "berries"]

const SNOW := [Color("fffaee"), Color("dccfb8")]
const COATS := [
	{},
	{"body": SNOW, "neck": SNOW, "wing": [Color("f6ecd8"), Color("cfc0a6")], "tail": [Color("f6ecd8"), Color("cfc0a6")]},
	{"body": [Color("57535f"), Color("3b3845")], "neck": [Color("efe6d4"), Color("c2b6a4")], "wing": [Color("6f6a78"), Color("4c4857")], "tail": [Color("3a3743"), Color("262430")]},
	{},
	{"body": SNOW, "neck": SNOW, "wing": [Color("f6ecd8"), Color("cfc0a6")], "tail": [Color("f6ecd8"), Color("cfc0a6")]},
]

var _brood: Brood


func _init() -> void:
	super()
	model = "hen"
	acts = {"look": 3.0, "peck": 6.0, "scrape": 3.0, "preen": 1.2, "shake": 1.0, "stretch": 0.7, "wag": 0.5}


func build() -> void:
	paints = COATS[critter.variant % COATS.size()]
	super()
	if critter.variant % COATS.size() >= 3:
		_brood = Brood.new(self)
		_brood.first = 0.26
		_brood.gap = 0.15
		_brood.bunch = 0.24
		_brood.stroll = 0.11
		_brood.fastest = 1.2
		for i in 5:
			_brood.add("chick", [0, 0, 1, 0, 2][i], [0.95, 1.05, 0.9, 1.0, 1.08][i])


func live(delta: float) -> void:
	super(delta)
	if _brood != null:
		_brood.lead(delta)


func joy() -> void:
	play("flutter")
	sound("cluck", 12.0, -12.0)
	if _brood != null:
		_brood.joy()
