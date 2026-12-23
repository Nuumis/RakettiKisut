extends "res://scripts/critters/bird_body.gd"
## The grey heron: it stands on one leg in the reeds for ages, and then strikes like lightning.

const NAME := "haikara"
const HABIT := ["ground", 0.4, 3.0]
const VOICE := "croak"
const FOOD := []


func _init() -> void:
	model = "heron"
	gait = "walk"
	step = 0.23
	step_high = 0.11
	waddle = 0.02
	nod = 0.8
	quick = 0.5
	turns = 1.6
	one_eye = 0.4
	beats = 2.4
	bounds = false
	glides = true
	fly_pitch = -0.28
	legs_trail = true
	one_leg = true
	bow = 0.8
	acts = {"look": 6.0, "strike": 2.0, "preen": 1.6, "stretch": 0.8, "shake": 0.8}
	neck_shapes = {
		"rest": [6.0, 22.0, 16.0, -14.0, -26.0], "down": [-88.0, -52.0, -30.0, 10.0, 30.0], "up": [2.0, -10.0, -14.0, 6.0, 14.0], "alert": [0.0, -12.0, -16.0, 6.0, 16.0],
		"preen": [22.0, 36.0, 34.0, 30.0, 18.0], "sleep": [16.0, 48.0, 34.0, -28.0, -48.0], "fly": [4.0, 34.0, 26.0, -26.0, -44.0], "cocked": [4.0, 34.0, 24.0, -34.0, -46.0]}
	lasts = {"strike": 5.5, "preen": 7.0, "look": 4.0, "stretch": 5.0, "peck": 4.0}
	sleeps = Vector2(2.0, -0.6)


func _do(what: String, t: float, k: float) -> void:
	if what == "strike":
		_strike(k)
	else:
		super(what, t, k)


## It leans over the water, draws its neck back, waits ... and has a fish.
func _strike(k: float) -> void:
	var aim := smoothstep(0.0, 0.3, k) * (1.0 - smoothstep(0.52, 0.56, k))
	var stab := smoothstep(0.52, 0.55, k) * (1.0 - smoothstep(0.58, 0.68, k))
	var gulp := swell(clampf((k - 0.66) / 0.34, 0.0, 1.0), 0.25, 0.3)
	want[PITCH] += -0.42 * aim - 0.55 * stab
	want[LOOK_YAW] *= 1.0 - maxf(maxf(aim, stab), gulp)
	want[LOOK_ROLL] *= 1.0 - maxf(maxf(aim, stab), gulp)
	want[LOOK_PITCH] = lerpf(lerpf(lerpf(want[LOOK_PITCH], -0.62, aim), -1.35, stab), 0.95, gulp)
	neck("cocked", aim)
	neck("down", stab)
	neck("up", gulp)
	plus[GAPE] += 0.5 * stab + 0.35 * maxf(0.0, sin(act_at * 15.0)) * gulp
	if stab > 0.5:
		# So quickly that nothing swings.
		for i in 5:
			_speeds[NECK + i] += (want[NECK + i] - now[NECK + i]) * 6.0
		if act_side != 0.0:
			act_side = 0.0
			sound("plop", 8.0, -16.0)


func joy() -> void:
	play("shake")
