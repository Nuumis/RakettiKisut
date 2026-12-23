extends "res://scripts/critters/fowl.gd"
## The rooster. He crows, of course. Variant: 0 the green and golden one, 1 a white one.

const NAME := "kukko"
const HABIT := ["ground", 0.55, 4.0]
const VOICE := "crow"
const FOOD := ["bread", "berries"]

const SNOW := [Color("fffaee"), Color("dccfb8")]
const WHITE := {"body": SNOW, "neck": [Color("ffe9b8"), Color("e0bd7e")], "wing": [Color("f6ecd8"), Color("cfc0a6")], "tail": [Color("4a4756"), Color("302e3c")]}

var _crowed := false


func _init() -> void:
	super()
	model = "rooster"
	step = 0.14
	step_high = 0.06
	quick = 0.75
	acts = {"look": 4.0, "peck": 3.0, "scrape": 1.5, "preen": 1.0, "shake": 1.0, "crow": 1.6, "stretch": 0.5}
	lasts = {"scrape": 3.8, "crow": 3.4}


func build() -> void:
	paints = WHITE if critter.variant % 2 == 1 else {}
	super()


func _do(what: String, t: float, k: float) -> void:
	if what == "crow":
		_crow(t, k)
	else:
		super(what, t, k)


func _begin(what: String) -> void:
	super(what)
	if what == "crow":
		_crowed = false


## He claps his wings, stretches as tall as he can, and tells everybody that it is morning.
func _crow(t: float, k: float) -> void:
	var clap := swell(clampf(k / 0.3, 0.0, 1.0), 0.2, 0.25)
	var call := swell(clampf((k - 0.24) / 0.7, 0.0, 1.0), 0.14, 0.2)
	want[OPEN_L] = clap
	want[OPEN_R] = clap
	for side in 2:
		plus[WING_L + side] = sin(t * TAU * 5.0) * 0.8 * clap
	want[PITCH] += 0.3 * maxf(clap, call)
	want[UP] += 0.10 * _leg_long() * call
	want[LOOK_YAW] *= 1.0 - call
	want[LOOK_ROLL] *= 1.0 - call
	want[LOOK_PITCH] = lerpf(want[LOOK_PITCH], 0.62, call)
	want[LID_L] = 0.8 * call
	want[LID_R] = 0.8 * call
	want[TAIL_UP] += -0.25 * call
	want[FLUFF] += 0.05 * call
	plus[GAPE] += call * (0.85 + 0.15 * sin(t * 24.0))
	neck("up", call)
	if call > 0.6 and not _crowed:
		_crowed = true
		sound("crow", 16.0, -14.0, 9000)


func joy() -> void:
	play("crow")
