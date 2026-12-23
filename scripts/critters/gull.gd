extends "res://scripts/critters/bird_body.gd"
## The seagull. It walks along the shore, floats, glides on still wings, and laughs with its head thrown back.

const NAME := "lokki"
const HABIT := ["ground", 0.6, 6.0]
const VOICE := "gull"
const FOOD := ["bread", "fish"]
const FLIES := true


func _init() -> void:
	bow = 0.88
	model = "gull"
	gait = "walk"
	step = 0.10
	step_high = 0.035
	waddle = 0.09
	quick = 0.8
	turns = 1.7
	one_eye = 0.6
	beats = 3.6
	bounds = false
	glides = true
	fly_pitch = -0.06
	legs_trail = true
	draft = 0.115
	acts = {"look": 4.0, "peck": 2.5, "laugh": 2.0, "preen": 1.6, "stretch": 1.2, "shake": 0.8, "patter": 1.6}
	acts_afloat = {"look": 4.0, "preen": 2.0, "laugh": 1.2, "flutter": 0.6, "shake": 1.0}
	neck_shapes = {"rest": [16.0, 6.0], "down": [-50.0, -54.0], "up": [-6.0, 4.0], "alert": [-8.0, -2.0], "sleep": [40.0, 30.0], "preen": [26.0, 6.0], "swim": [16.0, 4.0], "fly": [-34.0, -26.0], "low": [-46.0, -30.0]}
	lasts = {"laugh": 3.0, "patter": 2.6}


func _do(what: String, t: float, k: float) -> void:
	match what:
		"laugh": _laugh(t, k)
		"patter": _patter(t, k)
		_: super(what, t, k)


func _begin(what: String) -> void:
	if what == "laugh":
		sound("gull", 16.0, -17.0, 9000)


## First its head goes down to the ground, then up into the sky, and it laughs and laughs.
func _laugh(t: float, k: float) -> void:
	var low := swell(clampf(k / 0.34, 0.0, 1.0), 0.4, 0.35)
	var high := swell(clampf((k - 0.24) / 0.76, 0.0, 1.0), 0.16, 0.18)
	want[LOOK_YAW] *= 1.0 - maxf(low, high)
	want[LOOK_ROLL] *= 1.0 - maxf(low, high)
	want[LOOK_PITCH] = lerpf(lerpf(want[LOOK_PITCH], -0.5, low), 0.85, high)
	neck("low", low)
	neck("up", high)
	want[PITCH] += -0.16 * low + 0.14 * high
	plus[GAPE] += (0.3 * low + (0.7 + 0.3 * sin(t * 26.0)) * high)
	plus[LOOK_PITCH] += sin(t * 26.0) * 0.06 * high
	want[OPEN_L] = 0.10 * high
	want[OPEN_R] = 0.10 * high


## It treads on the spot so quickly that the worms think it is raining.
func _patter(t: float, k: float) -> void:
	var on := swell(k, 0.1, 0.1)
	want[LOOK_PITCH] = lerpf(want[LOOK_PITCH], -0.8, on)
	neck("low", 0.6 * on)
	for side in 2:
		var up := maxf(0.0, sin(t * 30.0 + PI * side)) * on
		_foot_now[side] = _foot_home(side) + Vector3(0.0, 0.022, 0.0) * up * size
		_foot_tip[side] = -0.3 * up
		_foot_taken[side] = true
	plus[ROLL] += sin(t * 30.0) * 0.03 * on


func joy() -> void:
	play("laugh")
