extends "res://scripts/critters/bird_body.gd"
## Owls. Variant: 0 brown, 1 white as snow, 2 the violet one of the magic forest with turquoise eyes.
##
## An owl sits. It cannot turn its eyes, so it turns its head: slowly, very far, and now and then all the way
## round. It closes one eye and then the other. It is at home on a branch or a post: critters/perch.gd.

const NAME := "pöllö"
const HABIT := ["ground", 0.3, 2.0]
const VOICE := "hoot"
const FOOD := []
const FLIES := true

const COATS := [
	{},
	{"back": [Color("fffdf4"), Color("d3d6dc")], "wing": [Color("b9bcc8"), Color("8a8ea0")], "belly": [Color("fffef8"), Color("dcdde0")], "disc": [Color("fffef8"), Color("dedfe2")]},
	{"back": [Color("8b7bc0"), Color("5d4f92")], "wing": [Color("5a4c94"), Color("3c3169")], "belly": [Color("d9c9ee"), Color("a996cd")], "disc": [Color("efe4fa"), Color("beaeda")], "gold": [Color("7ff0dc"), Color("3cbcb4")], "bill": [Color("4c4274"), Color("332b54")]},
]

var _wink := 0.0
var _wink_side := 0


func _init() -> void:
	model = "owl"
	gait = "walk"
	step = 0.06
	step_high = 0.03
	waddle = 0.2
	quick = 0.55
	turns = 2.7
	one_eye = 0.0
	beats = 3.2
	beat_wide = 0.8
	bounds = false
	glides = true
	fly_pitch = -0.95
	bow = 0.4
	sleeps = Vector2(0.0, -0.18)
	acts = {"look": 3.0, "around": 2.0, "bob": 2.0, "wink": 2.5, "preen": 1.0, "shake": 1.0, "hoot": 1.5, "stretch": 0.8}
	lasts = {"around": 5.6, "bob": 2.4, "wink": 2.0, "hoot": 2.6, "look": 2.6}


func build() -> void:
	paints = COATS[critter.variant % COATS.size()]
	super()


func _do(what: String, t: float, k: float) -> void:
	match what:
		"around": _around(k)
		"bob": _bob(t, k)
		"wink": _wink_at(k)
		"hoot": _hoot(t, k)
		_: super(what, t, k)


func _begin(what: String) -> void:
	super(what)
	if what == "hoot":
		sound("hoot", 14.0, -14.0, 9000)
	elif what == "around":
		now[LOOK_YAW] = wrapf(now[LOOK_YAW], -PI, PI)


## Its head goes all the way round, and arrives where it began.
func _around(k: float) -> void:
	var on := swell(k, 0.08, 0.06)
	var far := smoothstep(0.10, 0.46, k) * 0.62 + smoothstep(0.54, 0.88, k) * 0.38
	want[LOOK_YAW] = far * TAU * act_side
	want[LOOK_PITCH] *= 1.0 - on
	want[LOOK_ROLL] *= 1.0 - on
	if k >= 0.985:
		# A full turn is none at all.
		now[LOOK_YAW] -= TAU * act_side
		want[LOOK_YAW] = 0.0
		act = ""
		_next_act = 1.5


## It moves its head in a circle, up and down and from side to side, to see how far away a thing is.
func _bob(t: float, k: float) -> void:
	var on := swell(k, 0.2, 0.2)
	want[RAISE] += (0.012 * sin(t * 5.2) - 0.004) * on
	want[LOOK_ROLL] += 0.42 * sin(t * 2.6) * on
	want[ASIDE] += 0.016 * cos(t * 5.2) * on
	want[LOOK_YAW] *= 1.0 - 0.7 * on


func _wink_at(k: float) -> void:
	var side := 0 if act_side > 0.0 else 1
	want[LID_L + side] = swell(clampf(k / 0.55, 0.0, 1.0), 0.3, 0.3)
	want[LID_L + 1 - side] = swell(clampf((k - 0.42) / 0.58, 0.0, 1.0), 0.3, 0.3)


func _hoot(t: float, k: float) -> void:
	var on := swell(k, 0.1, 0.15)
	var call := maxf(0.0, sin(clampf(k * 2.0, 0.0, 2.0) * PI)) * on
	want[LOOK_PITCH] = lerpf(want[LOOK_PITCH], -0.18, on)
	want[LOOK_YAW] *= 1.0 - 0.6 * on
	want[FLUFF] += 0.11 * call
	plus[GAPE] += 0.12 * call
	want[LID_L] = 0.55 * on
	want[LID_R] = 0.55 * on


func _sleep() -> void:
	super()
	want[LOOK_ROLL] = 0.10 * sin(time * 0.4)


## A slow blink, now with one eye and now with the other.
func _blink_now(delta: float) -> void:
	_next_blink -= delta
	if _next_blink <= 0.0:
		_next_blink = rng.randf_range(2.0, 5.5)
		_wink = 1.0
		_wink_side = 1 - _wink_side
	if _wink > 0.0:
		_wink = maxf(_wink - delta * 1.7, 0.0)
		plus[LID_L + _wink_side] = maxf(plus[LID_L + _wink_side], sin(_wink * PI))


## She pets it: it closes its eyes, fluffs itself up to a ball and rocks.
func joy() -> void:
	play("around" if rng.randf() < 0.45 else "hoot")
