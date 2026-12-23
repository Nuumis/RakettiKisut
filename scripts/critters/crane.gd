extends "res://scripts/critters/bird_body.gd"
## The crane. Variant: 0 the white one of the sakura planet, 1 the grey one of Finland's bogs,
## 2 two white ones and 3 two grey ones that dance together.

const Brood := preload("res://scripts/critters/brood.gd")

const NAME := "kurki"
const HABIT := ["ground", 0.6, 6.0]
const VOICE := "trumpet"
const FOOD := ["berries", "bread"]

const GREY := {"white": [Color("a9adb6"), Color("7b8190")], "soft": [Color("8f95a2"), Color("666d7d")], "dark": [Color("45434f"), Color("2c2a35")]}

var _brood: Brood


func _init() -> void:
	model = "crane"
	gait = "walk"
	step = 0.25
	step_high = 0.10
	waddle = 0.03
	nod = 0.9
	quick = 0.6
	turns = 1.6
	one_eye = 0.6
	beats = 2.8
	bounds = false
	glides = true
	fly_pitch = -0.12
	legs_trail = true
	one_leg = true
	bow = 0.78
	acts = {"look": 4.0, "peck": 3.0, "preen": 2.0, "stretch": 1.0, "shake": 1.0, "dance": 1.2, "call": 0.5}
	neck_shapes = {
		"rest": [3.0, 9.0, 6.0, -6.0, -10.0], "down": [-92.0, -34.0, -14.0, -6.0, 0.0], "up": [10.0, 2.0, -4.0, -6.0, 0.0], "alert": [10.0, 2.0, -4.0, -8.0, -2.0],
		"preen": [22.0, 40.0, 40.0, 30.0, 14.0], "sleep": [38.0, 58.0, 48.0, 22.0, 0.0], "fly": [-58.0, -22.0, -4.0, 6.0, 8.0], "back": [26.0, 22.0, 14.0, 4.0, 0.0]}
	lasts = {"dance": 8.0, "call": 4.0, "peck": 3.6, "preen": 6.0, "stretch": 4.0}
	sleeps = Vector2(2.5, -0.5)


func build() -> void:
	paints = GREY if critter.variant % 2 == 1 else {}
	super()
	if critter.variant % 4 >= 2:
		_brood = Brood.new(self)
		_brood.beside = Vector3(0.75, 0.0, 0.3)
		_brood.apart = 1.25
		_brood.add_mate("crane", critter.variant % 2, "dance")


func live(delta: float) -> void:
	super(delta)
	if _brood != null:
		_brood.lead(delta)


func _do(what: String, t: float, k: float) -> void:
	match what:
		"dance": _dance(t, k)
		"call": _call(k)
		_: super(what, t, k)


## It bows, leaps with open wings and dangling legs, turns, leaps again, and calls with its bill to the sky.
func _dance(t: float, k: float) -> void:
	var on := swell(k, 0.08, 0.1)
	var bow_1 := swell(clampf(k / 0.2, 0.0, 1.0), 0.4, 0.3)
	var leap_1 := clampf((k - 0.19) / 0.15, 0.0, 1.0)
	var bow_2 := swell(clampf((k - 0.36) / 0.2, 0.0, 1.0), 0.4, 0.3)
	var leap_2 := clampf((k - 0.55) / 0.15, 0.0, 1.0)
	var high := swell(clampf((k - 0.7) / 0.3, 0.0, 1.0), 0.25, 0.3)
	var down := maxf(bow_1, bow_2)
	var up := 4.0 * (leap_1 * (1.0 - leap_1) + leap_2 * (1.0 - leap_2))
	var press := swell(clampf((k - 0.14) / 0.06, 0.0, 1.0), 0.6, 0.3) + swell(clampf((k - 0.5) / 0.06, 0.0, 1.0), 0.6, 0.3)
	want[YAW] += (0.75 * smoothstep(0.2, 0.36, k) - 1.5 * smoothstep(0.56, 0.72, k) + 0.75 * smoothstep(0.86, 1.0, k)) * act_side
	want[LOOK_YAW] = want[YAW] + act_side * 0.15 * on
	want[LOOK_ROLL] *= 1.0 - on
	want[LOOK_PITCH] = lerpf(lerpf(0.1, -1.1, down), 1.15, high) * on
	want[PITCH] += (-0.35 * down + 0.28 * high + 0.2 * up) * on
	want[OPEN_L] = clampf(0.55 * down + 1.2 * up + high * 0.9 + 0.35 * on, 0.0, 1.0) * on
	want[OPEN_R] = want[OPEN_L]
	want[WING_L] = 0.5 * on
	want[WING_R] = 0.5 * on
	want[TAIL_FAN] = on
	for side in 2:
		plus[WING_L + side] = -sin(clampf(leap_1 if leap_1 < 1.0 else leap_2, 0.0, 1.0) * TAU) * 0.8 * (1.0 if up > 0.01 else 0.0)
	plus[UP] += (up * 0.7 - 0.13 * press) * _leg_long()
	plus[GAPE] += high * maxf(0.0, sin(t * 9.0)) * 0.7
	neck("rest", 1.0 - on)
	neck("down", down * 0.62)
	neck("up", maxf(high, minf(up, 1.0)))
	if up > 0.0:
		for side in _legs.size():
			var home := _foot_home(side)
			var kick := sin(t * 7.0 + PI * side) * 0.12
			_foot_now[side] = home + Vector3(0.0, up * 0.7 - 0.06 * sin(minf(up, 1.0) * PI), kick * up) * _leg_long() * size
			_foot_tip[side] = -1.0 * minf(up * 1.5, 1.0)
			_foot_taken[side] = true


func _call(k: float) -> void:
	var on := swell(k, 0.2, 0.2)
	want[LOOK_PITCH] = lerpf(want[LOOK_PITCH], 1.05, on)
	want[LOOK_YAW] *= 1.0 - on
	want[LOOK_ROLL] *= 1.0 - on
	want[ARCH] = 0.4 * on
	plus[GAPE] += on * (0.5 + 0.4 * sin(act_at * 11.0))
	neck("up", on)
	neck("back", 0.35 * on)


func joy() -> void:
	play("dance")
	if _brood != null:
		_brood.mate.own.play("dance", -act_side)
