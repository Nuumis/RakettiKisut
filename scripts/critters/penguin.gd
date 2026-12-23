extends "res://scripts/critters/bird_body.gd"
## Penguins. Variant: 0 and 1 grown ones (1 a little bluer), 2 a grey chick.
##
## They waddle as if their feet were tied together, throw out their flippers when they hurry, and now and then
## one lets itself fall on its belly and slides instead.
##
## Its head has a node called "Head": what is hung there (a helmet, a cap, a scarf) fits a head of 13 cm with its
## middle 6 cm above the node, as the old model had it (sled_factory.gd, race_quest.gd).

const NAME := "pingviini"
const HABIT := ["ground", 0.55, 6.0]
const VOICE := "penguin"
const FOOD := ["fish"]

const BLUE := {"back": [Color("4f6286"), Color("324061")], "gold": [Color("ffd873"), Color("e5a844")]}

var _slide := 0.0
var _slides := false
var _mode_left := 4.0
var _little := false


func _init() -> void:
	model = "penguin"
	gait = "walk"
	step = 0.085
	step_high = 0.045
	waddle = 0.24
	quick = 0.8
	turns = 1.5
	one_eye = 0.0
	beats = 3.0
	stub_wide = 1.1
	bow = 0.5
	sleeps = Vector2(0.5, -0.55)
	acts = {"look": 4.0, "flap": 2.0, "preen": 1.5, "shake": 1.5, "sing": 1.6, "bow": 1.5, "wag": 1.0}
	acts_afloat = {"look": 3.0, "shake": 1.0}
	lasts = {"bow": 2.6, "flap": 1.7, "slip": 2.6}


func build() -> void:
	_little = critter.variant % 3 == 2
	if _little:
		model = "penguin_chick"
		step = 0.05
		step_high = 0.026
		quick = 1.1
		sleeps = Vector2(0.4, -0.5)
	elif critter.variant % 3 == 1:
		paints = BLUE
	super()
	var held := BoneAttachment3D.new()
	held.bone_name = "head"
	bones.add_child(held)
	var on := Node3D.new()
	on.name = "Head"
	# (the bone is at the neck; the old head had its joint 6 cm under the middle of a ball of 13.5 cm)
	var much := 0.62 if _little else 0.84
	on.scale = Vector3.ONE * much
	var middle := Vector3(0.0, 0.308, -0.010) if _little else Vector3(0.0, 0.507, -0.010)
	on.position = middle - (_rest["head"] as Vector3) - Vector3(0.0, 0.06 * much, 0.0)
	# (a little higher and tipped back, so the brim of a helmet leaves its eyes free)
	on.position.y += 0.026 * much
	on.rotation.x = 0.16
	held.add_child(on)


func _go(delta: float) -> void:
	_mode_left -= delta
	if _mode_left <= 0.0:
		_slides = not _slides and not _little and speed > 0.3
		_mode_left = rng.randf_range(2.5, 4.0) if _slides else rng.randf_range(6.0, 14.0)
	_slide = move_toward(_slide, 1.0 if _slides else 0.0, delta * 1.9)
	if _slide < 0.5:
		_walk(delta)
		# It holds its flippers out for balance, more on the side it leans to.
		var out := clampf(0.25 + speed * 0.35, 0.0, 0.9) * _walking
		want[OPEN_L] = out
		want[OPEN_R] = out
		plus[WING_L] += sin(_stride * TAU) * 0.35 * _walking
		plus[WING_R] -= sin(_stride * TAU) * 0.35 * _walking
	if _slide > 0.0:
		_on_belly(_slide, delta)


func _stand(delta: float) -> void:
	if _slide > 0.0:
		_slides = false
		_slide = move_toward(_slide, 0.0, delta * 1.6)
		_on_belly(_slide, delta)
	super(delta)


## Lies on its belly, its head up and its feet in the air behind it: `much` of the way down.
func _on_belly(much: float, _delta: float) -> void:
	var down := smoothstep(0.0, 1.0, much)
	var body: Vector3 = _rest["body"]
	want[PITCH] = lerpf(want[PITCH], -1.42, down)
	want[UP] = lerpf(want[UP], 0.125 - body.y, down) if not _little else 0.0
	want[LOOK_PITCH] = lerpf(want[LOOK_PITCH], 0.12, down)
	want[RAISE] += 0.03 * down
	var push := sin(time * 5.0)
	for side in 2:
		want[OPEN_L + side] = lerpf(want[OPEN_L + side], 0.75 + 0.3 * push, down)
		var kick := sin(time * 5.0 + PI * side) * 0.02
		var home := _foot_home(side)
		_foot_now[side] = (_foot_now[side] if _foot_taken[side] else home).lerp(Vector3(home.x, 0.13 + kick, body.y * 0.95) * size, down)
		_foot_tip[side] = lerpf(_foot_tip[side], -1.7, down)
		_foot_taken[side] = true
		_foot_at[side] = _here * home
		_foot_t[side] = 1.0


func _do(what: String, t: float, k: float) -> void:
	match what:
		"flap": _flap(t, k)
		"bow": _greet(t, k)
		"slip": _slip(t, k)
		_: super(what, t, k)


func _begin(what: String) -> void:
	if what in ["sing", "slip"]:
		sound("penguin", 9.0, -15.0, 7000 if what == "sing" else 0)


## Beats its flippers, standing on its toes.
func _flap(t: float, k: float) -> void:
	var on := swell(k, 0.14, 0.2)
	want[OPEN_L] = on * (0.75 + 0.5 * sin(t * 19.0))
	want[OPEN_R] = on * (0.75 + 0.5 * sin(t * 19.0))
	want[LOOK_PITCH] += 0.3 * on
	want[UP] += 0.10 * _leg_long() * on
	want[PITCH] += 0.10 * on


## Bows low, and swings its head up with its bill in the air: that is how penguins say hello.
func _greet(_t: float, k: float) -> void:
	var low := swell(clampf(k / 0.5, 0.0, 1.0), 0.4, 0.4)
	var high := swell(clampf((k - 0.42) / 0.58, 0.0, 1.0), 0.3, 0.3)
	want[PITCH] += -0.42 * low + 0.1 * high
	want[LOOK_PITCH] = lerpf(want[LOOK_PITCH] - 0.95 * low, 0.75, high)
	want[LOOK_YAW] *= 1.0 - maxf(low, high)
	want[OPEN_L] = 0.7 * high + 0.25 * low
	want[OPEN_R] = 0.7 * high + 0.25 * low


## She pets it: it is so happy that it falls flat on its belly, wriggles there and gets up again.
func _slip(t: float, k: float) -> void:
	var flap := swell(clampf(k / 0.34, 0.0, 1.0), 0.2, 0.2)
	var down := smoothstep(0.24, 0.36, k) * (1.0 - smoothstep(0.76, 0.96, k))
	want[OPEN_L] = flap * (0.7 + 0.5 * sin(t * 22.0))
	want[OPEN_R] = want[OPEN_L]
	want[LOOK_YAW] *= 0.3
	if down > 0.0:
		_on_belly(down, 0.0)
		plus[AHEAD] += 0.16 * smoothstep(0.26, 0.5, k) * (1.0 - smoothstep(0.76, 0.96, k))
		plus[ROLL] += sin(t * 12.0) * 0.14 * down
		want[LID_L] = 0.8 * down
		want[LID_R] = 0.8 * down


func _sit_depth() -> float:
	return _leg_long() * 0.45


func joy() -> void:
	play("flap" if _little else "slip")
