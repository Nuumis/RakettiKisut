extends "res://scripts/critters/bird_body.gd"
## What the hen and the rooster share: how they walk, nodding at every step, and how they scratch the ground.


func _init() -> void:
	gait = "walk"
	step = 0.11
	step_high = 0.045
	waddle = 0.05
	nod = 1.0
	quick = 0.85
	bow = 0.67
	turns = 1.7
	one_eye = 0.85
	beats = 8.0
	bounds = false
	fly_pitch = 0.1
	neck_shapes = {"down": [-34.0, -30.0], "up": [8.0, 6.0], "alert": [10.0, 8.0], "preen": [30.0, 30.0], "sleep": [26.0, 12.0], "fly": [-16.0, -8.0]}
	lasts = {"scrape": 3.4}


func _do(what: String, t: float, k: float) -> void:
	if what == "scrape":
		_scrape(t, k)
	else:
		super(what, t, k)


## It scratches the ground with one foot and then the other, steps back and looks what there is.
func _scrape(t: float, k: float) -> void:
	var on := swell(k, 0.08, 0.1)
	var kick := clampf(k / 0.62, 0.0, 1.0) * 5.0
	var which := (int(kick) + (0 if act_side > 0.0 else 1)) % 2
	var part := kick - floorf(kick)
	var digging := on * (1.0 - smoothstep(0.6, 0.66, k))
	want[PITCH] += -0.24 * on
	want[LOOK_PITCH] = lerpf(want[LOOK_PITCH], -0.55, on)
	want[LOOK_YAW] = lerpf(want[LOOK_YAW], 0.35 * act_side * sin(t * 2.0), on)
	want[TAIL_UP] += 0.2 * on
	want[ASIDE] += (-0.018 if which == 0 else 0.018) * digging
	if digging > 0.02 and _legs.size() == 2:
		var home := _foot_home(which)
		# Forward and up, then a quick stroke back along the ground.
		var ahead := smoothstep(0.0, 0.42, part) - 2.0 * smoothstep(0.45, 0.68, part) + smoothstep(0.72, 1.0, part)
		_foot_now[which] = home + Vector3(0.0, 0.30 * sin(clampf(part / 0.45, 0.0, 1.0) * PI) + 0.16 * sin(clampf((part - 0.66) / 0.34, 0.0, 1.0) * PI), -0.34 * ahead) * _leg_long() * size * digging
		_foot_tip[which] = -0.7 * absf(ahead) * digging
		_foot_taken[which] = true
	if k > 0.66:
		var look := swell((k - 0.66) / 0.34, 0.2, 0.2)
		want[PITCH] += -0.25 * look
		want[LOOK_PITCH] = lerpf(want[LOOK_PITCH], -1.1, look)
		want[LOOK_ROLL] += 0.5 * act_side * look
		plus[LOOK_PITCH] += -0.25 * pow(maxf(0.0, sin(t * 15.0)), 2.0) * look
		neck("down", look)
