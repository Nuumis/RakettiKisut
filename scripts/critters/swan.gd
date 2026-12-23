extends "res://scripts/critters/bird_body.gd"
## The whooper swan, the national bird of Finland. Variant: 0 a swan alone, 1 a swan and its mate,
## 2 a grey cygnet, 3 a pair with three cygnets behind them, 4 a black swan (for a magic pond).

const Brood := preload("res://scripts/critters/brood.gd")

const NAME := "joutsen"
const HABIT := ["water", 0.5, 5.0]
const VOICE := "honk"
const FOOD := ["bread", "berries"]

const NIGHT := [Color("4a4458"), Color("2f2b40")]
const KINDS := [
	["swan", {}],
	["swan", {}],
	["cygnet", {}],
	["swan", {}],
	["swan", {"white": NIGHT, "soft": [Color("5d566e"), Color("3c3750")], "bill": [Color("e8503f"), Color("b0343a")], "black": [Color("fff4e2"), Color("dcc9b4")]}],
]

var _brood: Brood


func _init() -> void:
	gait = "walk"
	step = 0.17
	step_high = 0.05
	waddle = 0.12
	quick = 0.55
	turns = 1.5
	one_eye = 0.45
	beats = 3.4
	bounds = false
	glides = true
	fly_pitch = -0.05
	legs_trail = true
	draft = 0.238
	bow = 0.25
	floats = true
	acts = {"look": 4.0, "peck": 2.0, "preen": 2.0, "stretch": 1.0, "shake": 1.0, "flutter": 0.8, "wag": 1.0}
	acts_afloat = {"look": 4.0, "peck": 2.5, "preen": 2.5, "shake": 0.8, "flutter": 0.6, "wag": 1.0, "arch": 3.0}
	neck_shapes = {
		"down": [-74.0, -46.0, -26.0, -10.0, 4.0], "up": [14.0, 2.0, -8.0, -12.0, -2.0], "alert": [16.0, 4.0, -8.0, -14.0, -4.0],
		"swim": [4.0, 6.0, 4.0, -4.0, -6.0], "arch": [16.0, 18.0, 10.0, -16.0, -30.0], "preen": [22.0, 34.0, 32.0, 28.0, 20.0],
		"heart": [22.0, 20.0, -2.0, -34.0, -34.0],
		"sleep": [48.0, 62.0, 34.0, 4.0, -14.0], "fly": [-46.0, -24.0, -8.0, 4.0, 0.0]}
	lasts = {"heart": 8.0, "arch": 7.0, "preen": 6.5, "peck": 4.0}
	sleeps = Vector2(2.6, -0.4)


func build() -> void:
	var kind: Array = KINDS[critter.variant % KINDS.size()]
	model = kind[0]
	paints = kind[1]
	if model == "cygnet":
		size = 1.5
		step = 0.05
		step_high = 0.018
		quick = 0.9
		draft = 0.040
		stub_wide = 1.3
		shadow = false
		beats = 8.0
		neck_shapes = {}
		acts = {"look": 4.0, "peck": 3.0, "shake": 1.0, "wag": 2.0}
		acts_afloat = {"look": 4.0, "dabble": 1.0, "shake": 1.0, "wag": 2.0}
	super()
	if critter.variant in [1, 3]:
		_brood = Brood.new(self)
		_brood.add_mate("swan", 0, "heart")
		_brood.first = 0.62
		_brood.gap = 0.30
		_brood.bunch = 0.30
		for i in (3 if critter.variant == 3 else 0):
			_brood.add("swan", 2, [1.0, 0.92, 1.06][i])


func live(delta: float) -> void:
	super(delta)
	if _brood != null:
		_brood.lead(delta)


func _do(what: String, t: float, k: float) -> void:
	match what:
		"arch": _arch(k)
		"heart": _heart(t, k)
		_: super(what, t, k)


## Two swans face each other, and their necks bend until they make a heart.
func _heart(t: float, k: float) -> void:
	var on := swell(k, 0.25, 0.2)
	want[ARCH] = 0.8 * on
	want[LOOK_YAW] *= 1.0 - on
	want[LOOK_ROLL] *= 1.0 - on
	want[YAW] *= 1.0 - on
	want[LOOK_PITCH] = lerpf(want[LOOK_PITCH], -0.62 + 0.06 * sin(t * 1.7), on)
	want[LID_L] = 0.6 * on
	want[LID_R] = 0.6 * on
	neck("heart", on)


## Its wings rise like two sails and its neck bends as far as it goes.
func _arch(k: float) -> void:
	var on := swell(k, 0.22, 0.25)
	want[ARCH] = on
	want[LOOK_PITCH] = lerpf(want[LOOK_PITCH], -0.45, on)
	want[LOOK_YAW] *= 1.0 - 0.7 * on
	want[FLUFF] += 0.03 * on
	neck("arch", on)


func joy() -> void:
	if _brood != null and _brood.mate != null and _brood.mate.position.z < -0.5:
		play("heart")
		_brood.mate.own.play("heart")
		return
	if _brood != null:
		_brood.joy()
	play("hop_joy" if model == "cygnet" and not _afloat else ("flutter" if rng.randf() < 0.5 else "arch"))
