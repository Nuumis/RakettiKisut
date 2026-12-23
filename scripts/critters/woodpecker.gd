extends "res://scripts/critters/bird_body.gd"
## The great spotted woodpecker. It clings to a trunk, taps, listens and hops higher: critters/perch.gd puts it
## there, and for its own body the trunk is simply the ground: it stands on it, with its head upward.

const NAME := "tikka"
const HABIT := ["ground", 0.6, 3.0]
const VOICE := "chirp"
const FOOD := ["berries"]
const FLIES := true

var _knocked := false


func _init() -> void:
	model = "woodpecker"
	step = 0.12
	step_high = 0.035
	quick = 1.0
	turns = 1.7
	one_eye = 0.7
	beats = 8.0
	acts = {"drum": 6.0, "look": 3.0, "listen": 2.5, "preen": 1.0, "shake": 0.8, "sing": 0.5}
	lasts = {"drum": 1.7, "listen": 1.9}
	stance = 0.18


func _do(what: String, t: float, k: float) -> void:
	match what:
		"drum": _drum(t, k)
		"listen": _listen(k)
		_: super(what, t, k)


func _begin(what: String) -> void:
	super(what)
	_knocked = false


## It leans back, and then its head is a hammer: a roll of quick knocks, and a look at what came of it.
func _drum(t: float, k: float) -> void:
	var on := swell(k, 0.12, 0.12)
	var hit := smoothstep(0.24, 0.28, k) * (1.0 - smoothstep(0.70, 0.74, k))
	want[PITCH] += (0.20 - 0.06 * hit) * on
	want[LOOK_YAW] *= 1.0 - on
	want[LOOK_ROLL] *= 1.0 - on
	want[LOOK_PITCH] = lerpf(want[LOOK_PITCH], -0.95, on)
	var beat := 0.5 + 0.5 * sin(t * 52.0)
	plus[LOOK_PITCH] += -0.42 * beat * hit
	plus[REACH] += 0.020 * beat * hit
	plus[PITCH] += -0.05 * beat * hit
	want[LID_L] = 0.8 * hit
	want[LID_R] = 0.8 * hit
	want[TAIL_UP] += -0.22 * on
	if hit > 0.5 and not _knocked:
		_knocked = true
		sound("knock", 13.0, -16.0)


## One ear against the wood.
func _listen(k: float) -> void:
	var on := swell(k, 0.18, 0.18)
	want[LOOK_YAW] = lerpf(want[LOOK_YAW], 1.35 * act_side, on)
	want[LOOK_PITCH] = lerpf(want[LOOK_PITCH], -0.45, on)
	want[LOOK_ROLL] = lerpf(want[LOOK_ROLL], 0.35 * act_side, on)
	want[PITCH] += -0.22 * on
