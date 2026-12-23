extends "res://scripts/critters/small_body.gd"
## Jellyfish that float in the air of Mars and over the mushrooms: a lamp that breathes. Its bell closes and pushes,
## it rises a little, and its arms come after. Variant: 0 rose, 1 honey, 2 turquoise.

const NAME := "meduusa"
const HABIT := ["air", 0.35, 9.0]
const FLOAT := [2.6, 7.5]
const VOICE := "blip"
const FOOD := []

const COATS := [
	{},
	{"bell": [Color("ffd061"), Color("f5b545")], "pale": [Color("ffeab0"), Color("fad389")], "glow": [Color("fffbe0"), Color("fff0b8")], "pink": [Color("ff9a5c"), Color("ee7f45")]},
	{"bell": [Color("63d6de"), Color("45bccb")], "pale": [Color("c0f6f0"), Color("94e4e2")], "glow": [Color("f2ffe6"), Color("d8f8cc")], "pink": [Color("ff9ab0"), Color("ee7d97")]},
]
const LIGHTS := [Color("ef6f9a"), Color("ffd166"), Color("4fc8d8")]

var _beat := 0.0


func _init() -> void:
	model = "jelly"
	shadow = false
	acts = {}
	turns = 0.3


func build() -> void:
	paints = COATS[critter.variant % COATS.size()]
	super()
	critter.halo(self, LIGHTS[critter.variant % 3], Vector3(0.0, 0.05, 0.0), 1.9)
	_beat = rng.randf()


func _live_idle(_delta_now: float) -> void:
	pass


func _pose(delta: float) -> void:
	# A quick push, and a long slow opening.
	_beat = fposmod(_beat + delta * 0.36 * quick, 1.0)
	var push := smoothstep(0.0, 0.16, _beat) * (1.0 - smoothstep(0.20, 0.95, _beat))
	var rise := s("rise", 0.24 * smoothstep(0.02, 0.35, _beat) * (1.0 - smoothstep(0.4, 1.0, _beat)), 0.9, 0.9)
	shift("body", Vector3(0.0, rise, 0.0))
	turn("body", 0.10 * sin(time * 0.7) - 0.10, 0.12 * sin(time * 0.31), 0.10 * sin(time * 0.53))
	grow("body", Vector3(1.0 - 0.17 * push, 1.0 + 0.16 * push, 1.0 - 0.17 * push))
	for k in 6:
		var a := (k + 0.5) / 6.0 * TAU
		# Each part of an arm follows the one above it a little later.
		for i in 3:
			var name: String = "arm%d%s" % [k + 1, ["a", "b", "c"][i]]
			var late := fposmod(_beat - 0.10 - 0.11 * i, 1.0)
			var out := smoothstep(0.0, 0.2, late) * (1.0 - smoothstep(0.25, 0.95, late))
			var swing := (0.30 - 0.52 * out) * (0.55 + 0.3 * i) + 0.12 * sin(time * 1.1 + k * 1.7 - i * 0.9)
			# (outward: away from the middle, about the hem's tangent)
			turn(name, -cos(a) * swing, 0.0, sin(a) * swing)


func top() -> float:
	return 0.6


func joy() -> void:
	_beat = 0.0
