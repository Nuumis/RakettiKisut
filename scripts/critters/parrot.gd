extends "res://scripts/critters/bird_body.gd"
## Parrots. Variant: 0 the scarlet macaw, 1 the blue and golden one, 2 a green one, 3 a rose one.

const NAME := "papukaija"
const HABIT := ["ground", 0.45, 6.0]
const VOICE := "squawk"
const FOOD := ["berries", "bread", "greens"]
const FLIES := true

const COATS := [
	{},
	{"body": [Color("3a93cf"), Color("2566a0")], "mid": [Color("ffcf3f"), Color("d99c2c")], "far": [Color("2c6bb0"), Color("1f4b82")], "belly": [Color("ffcf3f"), Color("d99c2c")], "bill": [Color("4c4450"), Color("322c37")]},
	{"body": [Color("6cc061"), Color("3f8d4c")], "belly": [Color("93d56c"), Color("5da356")], "mid": [Color("e2483e"), Color("aa2f35")], "far": [Color("3f86c4"), Color("2a5f96")], "bill": [Color("f7b24a"), Color("cd812f")]},
	{"body": [Color("ffb0c2"), Color("d97f98")], "belly": [Color("ffd9dd"), Color("e6a6b3")], "mid": [Color("fff0e6"), Color("e0c3bd")], "far": [Color("e26d8d"), Color("ab4768")]},
]


func _init() -> void:
	model = "parrot"
	gait = "walk"
	step = 0.07
	step_high = 0.035
	waddle = 0.26
	quick = 0.75
	turns = 1.7
	one_eye = 0.6
	beats = 5.0
	bounds = false
	glides = true
	fly_pitch = -0.95
	bow = 0.85
	acts = {"look": 3.0, "peck": 2.0, "preen": 1.6, "dance": 2.5, "nibble": 2.0, "sing": 1.0, "flutter": 0.7, "stretch": 0.8, "shake": 1.0}
	lasts = {"dance": 3.2, "nibble": 2.6}


func build() -> void:
	paints = COATS[critter.variant % COATS.size()]
	super()


func _do(what: String, t: float, k: float) -> void:
	match what:
		"dance": _dance(t, k)
		"nibble": _nibble(t, k)
		_: super(what, t, k)


func _begin(what: String) -> void:
	if what in ["sing", "dance"]:
		sound("squawk", 10.0, -17.0, 8000)


## Up and down and from side to side, as if there were music.
func _dance(t: float, k: float) -> void:
	var on := swell(k, 0.1, 0.12)
	var beat := t * TAU * 1.5
	want[LOOK_YAW] *= 1.0 - on
	want[ROLL] += sin(beat * 0.5) * 0.26 * on
	want[ASIDE] += sin(beat * 0.5) * 0.02 * on
	want[UP] += -0.16 * _leg_long() * (0.5 + 0.5 * cos(beat)) * on
	want[LOOK_PITCH] = lerpf(want[LOOK_PITCH], 0.35 * sin(beat), on)
	want[LOOK_ROLL] += -sin(beat * 0.5) * 0.35 * on
	want[TAIL_SIDE] += -sin(beat * 0.5 - 0.7) * 0.35 * on
	want[OPEN_L] = 0.22 * on * maxf(0.0, sin(beat * 0.5))
	want[OPEN_R] = 0.22 * on * maxf(0.0, -sin(beat * 0.5))


## It lifts a foot to its bill, as if it held a nut there, and bites little pieces of it.
func _nibble(t: float, k: float) -> void:
	var on := swell(k, 0.2, 0.18)
	var side := 0 if act_side > 0.0 else 1
	var home := _foot_home(side)
	var bill := Vector3(-0.022 * act_side, 0.262, -0.118) * size
	_foot_now[side] = home.lerp(bill, on) + Vector3(0.0, sin(on * PI) * 0.01, 0.0)
	_foot_tip[side] = 0.9 * on
	_foot_taken[side] = true
	want[ASIDE] += -0.022 * act_side * on
	want[ROLL] += 0.06 * act_side * on
	want[LOOK_YAW] = lerpf(want[LOOK_YAW], 0.15 * act_side, on)
	want[LOOK_PITCH] = lerpf(want[LOOK_PITCH], -0.85, on)
	want[PITCH] += -0.22 * on
	plus[GAPE] += 0.35 * maxf(0.0, sin(t * 16.0)) * on
	plus[LOOK_PITCH] += 0.06 * sin(t * 16.0) * on


func joy() -> void:
	play("dance")
