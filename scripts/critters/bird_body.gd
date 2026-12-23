extends "res://scripts/critters/body.gd"
## What all birds share: they hop, walk, waddle, swim and fly, look about with quick
## small turns of the head (one eye first, then the other), peck, preen, stretch, shake
## themselves, sing and sleep. A species (tit.gd, swan.gd ...) builds on this: it says in
## _init() which model it wears (models/birds.py) and how it moves, and may add acts of its own.
##
## The model is one skin over bones; which bones a bird has is told in models/birds.py.
## What the bird wants to do is written into `want` in every picture, one number for each
## way it can hold itself (see the names below), and the bird follows like something with a
## weight: it starts, swings a little too far and settles. `now` is where it is. What must
## be exact (a hop, a wing beat, a step) is added into `plus`.
##
## Angles are in radians and lengths in metres for a bird of its own size. + is up, ahead,
## to its left, open.

enum {UP, AHEAD, ASIDE, PITCH, YAW, ROLL, LOOK_YAW, LOOK_PITCH, LOOK_ROLL, REACH, RAISE, TAIL_UP, TAIL_SIDE, TAIL_FAN,
	OPEN_L, OPEN_R, WING_L, WING_R, GAPE, LID_L, LID_R, FLUFF, SIT, ARCH, NECK, MANY = NECK + 6}

## How quickly each of those follows (swings a second), and how soon it comes to rest
## (1: at once, less: it swings over).
const QUICK := [5.0, 5.0, 5.0, 4.5, 5.0, 5.0, 8.0, 8.0, 7.0, 8.0, 7.0, 5.0, 6.0, 6.0,
	5.5, 5.5, 6.0, 6.0, 10.0, 12.0, 12.0, 4.0, 2.4, 1.6, 3.0, 3.0, 3.0, 3.0, 3.0, 3.0]
const CALM := [0.6, 0.8, 0.8, 0.65, 0.8, 0.55, 0.75, 0.75, 0.65, 0.8, 0.8, 0.4, 0.35, 0.5,
	0.7, 0.7, 0.55, 0.55, 0.9, 1.0, 1.0, 0.45, 0.85, 0.8, 0.8, 0.8, 0.75, 0.75, 0.7, 0.7]

# ------------------------------------------------------------ what a species says about itself, in _init()

## The model it wears and its paints, and how big it is beside the model.
var model := ""
var paints := {}
var size := 1.0
## It likes to stand on one leg.
var one_leg := false
## Which way it goes on the ground: "hop" or "walk".
var gait := "hop"
## How long one hop or one step is, and how high it lifts itself or its foot.
var step := 0.15
var step_high := 0.05
## How much it rocks from side to side as it walks, and how much its head nods with every step (0 to 1).
var waddle := 0.0
var nod := 0.0
## Everything happens this much quicker (small birds) or slower (big ones).
var quick := 1.0
## How it holds itself on the ground: its body tipped up, its head.
var stance := 0.0
## How far to a side it can turn its head.
var turns := 1.9
## How far it turns its head away from what it looks at, to see it with one eye. 0: it looks straight.
var one_eye := 0.8
## Wing beats a second, and how far up and down they go.
var beats := 11.0
var beat_wide := 1.0
## How far from its side a wing without feathers (of a chick or a penguin) goes when it is "open".
var stub_wide := 1.0
## Between the beats it folds its wings for a moment (small birds) or glides (big ones).
var bounds := true
var glides := false
## How its body lies in the air, and where its legs are then: tucked up or stretched out behind.
var fly_pitch := -0.35
var legs_trail := false
## How deep it lies in the water, and how it lies there.
var draft := 0.05
var swim_pitch := 0.0
## It lives on the water: until somebody says otherwise it swims.
var floats := false
## What it does by itself while it stands, sits or swims, and how often each: a name of an act -> a number.
var acts := {"look": 5.0, "peck": 4.0, "preen": 2.0, "stretch": 1.0, "shake": 1.0, "sing": 0.8, "scratch": 0.7}
var acts_afloat := {"look": 5.0, "preen": 2.0, "shake": 1.0, "stretch": 1.0}
## How much of its bending down to the ground its body does (a long neck does it alone).
var bow := 1.0
## Where its head goes when it sleeps: how far round it is turned, and how far up (radians).
var sleeps := Vector2(1.9, -0.25)
## Shapes a long neck can take: a name -> how much each of its bones is bent, in degrees, from the first to the last.
var neck_shapes := {}
## How long each act lasts, in seconds, when it is not as usual (LASTS, which also depends on `quick`).
var lasts := {}
## Its shadow is worth drawing.
var shadow := true

const LASTS := {"look": 1.6, "peck": 1.5, "preen": 2.8, "stretch": 2.2, "shake": 0.9, "sing": 1.8, "scratch": 1.4, "flutter": 1.0, "drink": 2.6, "hop_joy": 1.1, "dabble": 3.6, "wag": 0.9}

# ------------------------------------------------------------ what it is doing

var want := PackedFloat32Array()
var now := PackedFloat32Array()
var plus := PackedFloat32Array()
var act := ""
var act_at := 0.0
var act_long := 1.0
## -1 or 1: the side an act is done on.
var act_side := 1.0
var time := 0.0
## How fast it really moves (metres a second), and how fast it turns to the left.
var speed := 0.0
var spin := 0.0
## How fast it rises or falls.
var climb := 0.0
## Sits on something, or holds on to a trunk: it does not walk, whatever its pace.
var perched := false
## Set on a little one that hangs on the node of its mother: she moves about, and it counts its steps in the space she moves in.
var carrier: Node3D

var bones: Skeleton3D
var skin: MeshInstance3D
var rng := RandomNumberGenerator.new()

var _joint := {}      # the name of a bone -> its number
var _rest := {}       # the name of a bone -> where it is in the model
var _neck: Array[int] = []
var _neck_now: Array[float] = []
var _wing: Array = [[], []]    # for each side: fold, wing, hand
var _tail: Array = []
var _lids: Array = [-1, -1]
var _lid_axis: Array[Vector3] = [Vector3.RIGHT, Vector3.RIGHT]
var _jaw := -1
var _head := -1
var _body := -1
var _wake: Array = [-1, -1, -1]

var _speeds := PackedFloat32Array()  # how fast each number of `now` is changing
var _k1 := PackedFloat32Array()
var _k2 := PackedFloat32Array()

## Legs: for each side the bones, where hip, ankle and foot are, how long the two parts are.
var _legs: Array = []
## Where each foot stands (in the space its critter stands in), where it left from, and how far its step has come (1: it stands).
var _foot_at: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _foot_from: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _foot_t: Array[float] = [1.0, 1.0]
## This picture's foot, in the critter's own space, how it is tipped, and whether the act has taken it.
var _foot_now: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _foot_tip: Array[float] = [0.0, 0.0]
var _foot_taken: Array[bool] = [false, false]
var _tuck := 0.0
## The leg it has drawn up (0 or 1), how far it is up, and how long the bird has stood still.
var _up_leg := 0
var _leg_up := 0.0
var _still := 0.0

var _was := Transform3D.IDENTITY
var _here := Transform3D.IDENTITY
var _stride := 0.0
var _walking := 0.0
var _hop := 0.0
var _hopping := false
var _afloat := false
var _wet := 0.0
var _air := 0.0        # 0 on the ground, 1 in the air
var _air_time := 0.0
var _high := 0.0       # how high above the place where it took off
var _landing := 0.0
var _beat := 0.0
var _next_act := 1.0
var _last_act := ""
var _glance := 0.0
var _eye := 1.0
var _gaze := Vector2.ZERO
var _tilt := 0.0
var _next_blink := 2.0
var _blink := 1.0
var _slow_eye := 0.0
var _due := 0.0
var _sleep_side := 1.0
var _far := 1
var _count := 0
var _peck := Vector2(-0.8, -1.2)
var _stood := false

static var _pecks := {}
static var _last_song := -100000


# ------------------------------------------------------------ making it

func build() -> void:
	rng.seed = hash([critter.get_instance_id(), Time.get_ticks_usec()])
	bones = Clay.body(model, paints)
	bones.scale = Vector3.ONE * size
	add_child(bones)
	skin = bones.get_node("Skin")
	if not shadow:
		skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for entry: Array in Clay.mesh(model).get_meta("bones"):
		_joint[entry[0]] = bones.find_bone(entry[0])
		_rest[entry[0]] = Vector3(entry[2][0], entry[2][1], entry[2][2])
	_body = _joint["body"]
	_head = _joint["head"]
	_jaw = _joint.get("jaw", -1)
	for i in range(1, 7):
		if _joint.has("neck%d" % i):
			_neck.append(_joint["neck%d" % i])
			_neck_now.append(0.0)
	for side in 2:
		var n: String = ["_l", "_r"][side]
		_wing[side] = [_joint.get("fold" + n, -1), _joint.get("wing" + n, -1), _joint.get("hand" + n, -1)]
		_lids[side] = _joint.get("lid" + n, -1)
		var look := Clay.mark(model, "look" + n)
		_lid_axis[side] = look.cross(Vector3.UP).normalized() if look != Vector3.ZERO else Vector3.RIGHT
		if _joint.has("leg" + n):
			var hip: Vector3 = _rest["leg" + n]
			var ankle: Vector3 = _rest["shin" + n]
			var foot: Vector3 = _rest["foot" + n]
			_legs.append({"leg": _joint["leg" + n], "shin": _joint["shin" + n], "foot": _joint["foot" + n], "hip": hip, "ankle": ankle, "at": foot,
					"l1": hip.distance_to(ankle), "l2": ankle.distance_to(foot), "rest1": _frame(hip, ankle), "rest2": _frame(ankle, foot)})
	for n: String in ["tail", "tail_l1", "tail_l2", "tail_r1", "tail_r2"]:
		_tail.append(_joint.get(n, -1))
	_wake = [_joint.get("wake", -1), _joint.get("wake_l", -1), _joint.get("wake_r", -1)]
	want.resize(MANY)
	now.resize(MANY)
	plus.resize(MANY)
	_speeds.resize(MANY)
	_k1.resize(MANY)
	_k2.resize(MANY)
	quick *= rng.randf_range(0.93, 1.08)
	for i in MANY:
		var w: float = TAU * QUICK[i] * quick
		_k1[i] = w * w
		_k2[i] = 2.0 * CALM[i] * w
	time = rng.randf() * 20.0
	_beat = rng.randf() * TAU
	_next_act = rng.randf_range(0.3, 3.0)
	_eye = 1.0 if rng.randf() < 0.5 else -1.0
	_sleep_side = _eye
	if floats:
		critter.swimming = true
	if not _pecks.has(model):
		_pecks[model] = _find_peck()
	_peck = _pecks[model]
	settle()


## Puts it straight into the pose it has when it stands (or swims) here and does nothing.
func settle() -> void:
	_stood = false
	_feel(0.016)
	want.fill(0.0)
	plus.fill(0.0)
	_choose_state(0.0)
	for i in MANY:
		now[i] = want[i]
		_speeds[i] = 0.0
	_place_bones()


## The directions of a bone from `a` to `b`: how it bends (about x), along it, and across.
static func _frame(a: Vector3, b: Vector3, bend := Vector3.RIGHT) -> Basis:
	var along := (b - a).normalized()
	var x := (bend - along * bend.dot(along)).normalized()
	return Basis(x, along, x.cross(along))


## How far the body and the head must tip for the bill to touch the ground.
func _find_peck() -> Vector2:
	var tip := Clay.mark(model, "bill")
	var body: Vector3 = _rest["body"]
	var head: Vector3 = _rest["head"]
	for i in 40:
		var p := -0.05 * i
		var h := p - 0.35
		var y := body.y + (Basis(Vector3.RIGHT, p) * (head - body)).y + (Basis(Vector3.RIGHT, h) * (tip - head)).y
		if y < 0.006:
			return Vector2(p, h)
	return Vector2(-1.5, -1.8)


## How high its head is.
func top() -> float:
	return (Clay.mark(model, "top").y + 0.12) * size


# ------------------------------------------------------------ living

func live(delta: float) -> void:
	time += delta
	# Those far from the camera move their bones less often.
	_count += 1
	if _count % 16 == 0:
		var camera := get_viewport().get_camera_3d()
		var away := camera.global_position.distance_to(global_position) / maxf(size, 0.3) if camera != null else 0.0
		_far = (1 if away < 14.0 else (2 if away < 26.0 else 4)) * (2 if Controls.light and away > 7.0 else 1)
	_due += delta
	if _count % _far != 0:
		return
	delta = minf(_due, 0.1)
	_due = 0.0
	_feel(delta)
	want.fill(0.0)
	plus.fill(0.0)
	_foot_taken[0] = false
	_foot_taken[1] = false
	_choose_state(delta)
	# Each number follows what is wanted, with a little weight.
	for i in MANY:
		var v := (_speeds[i] + _k1[i] * (want[i] - now[i]) * delta) / (1.0 + _k2[i] * delta + _k1[i] * delta * delta)
		_speeds[i] = v
		now[i] += v * delta
	_place_bones()


## Finds out how it is being moved.
func _feel(delta: float) -> void:
	_here = critter.transform if carrier == null else carrier.transform * critter.transform
	if not _stood:
		_was = _here
		_stood = true
		for side in _legs.size():
			_foot_at[side] = _here * _foot_home(side)
			_foot_t[side] = 1.0
	var moved := _here.origin - _was.origin
	var scale_now := maxf(_here.basis.x.length(), 0.001) * size
	if moved.length() > 1.2 * scale_now + 12.0 * delta:
		moved = Vector3.ZERO  # it was put somewhere else
		for side in _legs.size():
			_foot_at[side] = _here * _foot_home(side)
	var frame := _here.basis.orthonormalized()
	var over := frame.transposed() * moved / maxf(delta, 0.001)
	var flat := Vector2(over.x, over.z).length() / scale_now
	speed = lerpf(speed, flat, 1.0 - exp(-18.0 * delta))
	if speed < 0.02:
		speed = 0.0
	climb = lerpf(climb, over.y, 1.0 - exp(-14.0 * delta))
	var turned := (_was.basis.orthonormalized().z).signed_angle_to(frame.z, frame.y)
	spin = lerpf(spin, turned / maxf(delta, 0.001), 1.0 - exp(-10.0 * delta))
	_was = _here


## What to do now: fly, swim, rest, go or stand about.
func _choose_state(delta: float) -> void:
	_afloat = critter.swimming and not critter.flying
	_wet = move_toward(_wet, 1.0 if _afloat else 0.0, delta * 3.0)
	if delta == 0.0:
		_wet = 1.0 if _afloat else 0.0
	want[PITCH] = stance
	var in_air: bool = critter.flying
	if in_air and _air_time == 0.0:
		_high = 0.0
		_start_flight()
	if in_air:
		_air_time += delta
		_high += climb * delta
	else:
		_air_time = 0.0
	_air = move_toward(_air, 1.0 if in_air else 0.0, delta * 7.0)
	if in_air:
		act = ""
		_fly(delta)
	else:
		var resting: bool = critter.mood in ["sit", "lie", "sleep"]
		if _afloat:
			_swim(delta)
		elif _moves():
			_go(delta)
		else:
			_stand(delta)
		if resting and not _afloat and not (one_leg and critter.mood == "sleep"):
			want[SIT] = 1.0
		_live_idle(delta, resting)
	_blink_now(delta)


func _moves() -> bool:
	return not perched and (speed > 0.06 or _hop > 0.0)


# ------------------------------------------------------------ on the ground

## Where this foot stands when it stands still, in the critter's space.
func _foot_home(side: int) -> Vector3:
	return (_legs[side]["at"] as Vector3) * size


func _go(delta: float) -> void:
	if one_leg:
		_still = 0.0
		_draw_up(delta * 3.0)
	if gait == "hop":
		_hop_along(delta)
	else:
		_walk(delta)


## One hop after another: it sits down into its legs, pushes off, flies, lands on both feet
## and stands still for a moment, while its critter moves on evenly.
func _hop_along(delta: float) -> void:
	var long := step * size
	var fast := speed * size
	var rate := clampf(fast / long, 2.6, 9.0)
	var before := _hop
	_hop += delta * rate
	if _hop >= 1.0:
		_hop = fposmod(_hop, 1.0) if speed > 0.06 else 0.0
	const PUSH := 0.36
	var p := _hop
	var q := clampf((p - PUSH) / (1.0 - PUSH), 0.0, 1.0)
	var done := q * q * (3.0 - 2.0 * q)
	# While it stands it stays where it is, though its critter goes on, and then it catches up.
	var behind := (done - p) * long if speed > 0.06 else (done - p) * long * 0.4
	plus[AHEAD] = behind / size
	if q > 0.0:
		plus[UP] = 4.0 * step_high * q * (1.0 - q)
		plus[PITCH] = lerpf(0.22, -0.16, q)
		want[TAIL_UP] = 0.25
		want[OPEN_L] = 0.0
		var swing := lerpf(-0.2, 0.32, smoothstep(0.1, 0.85, q)) * step
		for side in _legs.size():
			var home := _foot_home(side)
			_foot_now[side] = home + Vector3(0.0, plus[UP] * size * (0.75 + 0.45 * sin(q * PI)), -(plus[AHEAD] + swing * (1.0 - smoothstep(0.75, 1.0, q))) * size)
			_foot_tip[side] = lerpf(-0.9, 0.0, smoothstep(0.1, 0.8, q))
			_foot_taken[side] = true
			_foot_at[side] = _here * Vector3(home.x, home.y, home.z - plus[AHEAD] * size)
	else:
		var press := sin(clampf(p / PUSH, 0.0, 1.0) * PI)
		plus[UP] = -0.10 * press * _leg_long()
		plus[PITCH] = -0.12 * press
		if before > p or before == 0.0:
			for side in _legs.size():
				_foot_at[side] = _here * (_foot_home(side) - Vector3(0.0, 0.0, plus[AHEAD] * size))
	want[LOOK_PITCH] = 0.05


func _leg_long() -> float:
	return float(_legs[0]["l1"]) + float(_legs[0]["l2"]) if not _legs.is_empty() else 0.1


## One foot after the other. A foot that carries it stays where it was set down.
func _walk(delta: float) -> void:
	var long := step * size
	var rate := speed * size / (long * 2.0)
	_walking = minf(_walking + delta * 5.0, 1.0)
	if _walking < 0.3 and _stride == 0.0:
		_stride = 0.0 if rng.randf() < 0.5 else 0.5
	_stride = fposmod(_stride + delta * clampf(rate, 0.35, 6.0), 1.0)
	const SWING := 0.4
	for side in _legs.size():
		var phase := fposmod(_stride - 0.5 * side, 1.0)
		if phase < SWING:
			if _foot_t[side] >= 1.0:
				_foot_from[side] = _foot_at[side]
			_foot_t[side] = phase / SWING
			_swing_foot(side, long * (1.0 - SWING))
		elif _foot_t[side] < 1.0:
			_foot_t[side] = 1.0
			_set_foot(side, long * (1.0 - SWING))
	# Its weight goes over the foot it stands on; its head stays still and then catches up.
	var turn := _stride * TAU
	plus[ROLL] += sin(turn - 0.6) * waddle * _walking
	plus[ASIDE] += sin(turn - 0.6) * waddle * 0.05 * _walking
	plus[YAW] += cos(turn - 0.6) * waddle * 0.6 * _walking
	plus[UP] += (absf(sin(turn + 0.5)) - 0.6) * step_high * 0.22 * _walking
	want[TAIL_SIDE] -= sin(turn - 1.2) * waddle * 0.8
	if nod > 0.0:
		var half := fposmod(_stride * 2.0 + 0.1, 1.0)
		var held := smoothstep(0.0, 0.34, half) * 2.0 - 1.0 - 2.0 * maxf(0.0, half - 0.34) / 0.66
		plus[REACH] += held * step * 0.33 * nod * _walking


func _swing_foot(side: int, reach: float) -> void:
	var t: float = _foot_t[side]
	var from: Vector3 = _here.affine_inverse() * _foot_from[side]
	var to := _foot_home(side) + Vector3(0.0, 0.0, -reach)
	var ease_t := t * t * (3.0 - 2.0 * t)
	_foot_now[side] = from.lerp(to, ease_t) + Vector3.UP * sin(pow(t, 0.8) * PI) * step_high * size
	_foot_tip[side] = -sin(clampf(t * 1.25, 0.0, 1.0) * PI) * 1.0
	_foot_taken[side] = true


func _set_foot(side: int, reach: float) -> void:
	_foot_at[side] = _here * (_foot_home(side) + Vector3(0.0, 0.0, -reach))


## Stands still. A foot that is left behind (because it has stopped or turned) takes a small step home.
func _stand(delta: float) -> void:
	_walking = maxf(_walking - delta * 5.0, 0.0)
	neck("rest", 1.0)
	if _legs.size() < 2 or perched:
		return
	if one_leg:
		_still += delta
		_draw_up(delta)
	for side in 2:
		var home := _foot_home(side)
		if _foot_t[side] < 1.0:
			_foot_t[side] = minf(_foot_t[side] + delta * 6.0 * quick, 1.0)
			_swing_foot(side, 0.0)
			if _foot_t[side] >= 1.0:
				_set_foot(side, 0.0)
		elif _foot_t[1 - side] >= 1.0 and (_here.affine_inverse() * _foot_at[side]).distance_to(home) > step * size * 0.16:
			_foot_from[side] = _foot_at[side]
			_foot_t[side] = 0.0
			_swing_foot(side, 0.0)


## Draws one leg up under its feathers and brings its weight over the other, or lets it down again.
func _draw_up(delta: float) -> void:
	if _still < 0.1 and _leg_up <= 0.0:
		_up_leg = 0 if rng.randf() < 0.5 else 1
	var up: bool = _still > 2.5 and (act in ["", "look", "preen", "sing"]) and critter.mood in ["", "sleep"]
	_leg_up = move_toward(_leg_up, 1.0 if up else 0.0, delta * (0.9 if up else 1.6))
	if _leg_up <= 0.0:
		return
	var much := smoothstep(0.0, 1.0, _leg_up)
	var home := _foot_home(_up_leg)
	var hip: Vector3 = _legs[_up_leg]["hip"]
	var tucked := Vector3(hip.x * 0.55, hip.y - _leg_long() * 0.36, hip.z - _leg_long() * 0.05) * size
	_foot_now[_up_leg] = home.lerp(tucked, much) + Vector3(0.0, 0.0, -0.16 * _leg_long() * size * sin(much * PI))
	_foot_tip[_up_leg] = -1.45 * much
	_foot_taken[_up_leg] = true
	_foot_t[_up_leg] = 1.0
	_foot_at[_up_leg] = _here * home
	want[ASIDE] += (-1.0 if _up_leg == 0 else 1.0) * absf(hip.x) * 0.8 * much


# ------------------------------------------------------------ on the water

func _swim(delta: float) -> void:
	_walking = 0.0
	want[UP] = -draft
	neck("swim", 1.0)
	want[PITCH] = swim_pitch + clampf(speed * 0.06, 0.0, 0.08)
	plus[UP] += sin(time * 2.1) * 0.05 * draft
	plus[ROLL] += sin(time * 1.6 + 1.0) * 0.02
	want[YAW] += clampf(spin * 0.12, -0.2, 0.2)
	want[TAIL_SIDE] += sin(time * 5.0) * 0.12 * clampf(speed * 2.0, 0.0, 1.0)
	_beat += delta * TAU * (0.5 + speed * 1.2)
	# Its feet paddle in turn, under the water.
	for side in _legs.size():
		var push := sin(_beat + PI * side)
		_foot_now[side] = _foot_home(side) + Vector3(0.0, 0.0, push * 0.35) * _leg_long() * size
		_foot_now[side].y = -draft * size + _foot_home(side).y
		_foot_taken[side] = true
		_foot_at[side] = _here * _foot_home(side)
		_foot_t[side] = 1.0


# ------------------------------------------------------------ in the air

func _start_flight() -> void:
	_landing = 0.0
	_beat = PI * 0.5
	_hop = 0.0
	_speeds[UP] += 0.6
	for side in 2:
		now[OPEN_L + side] = maxf(now[OPEN_L + side], 0.4)


## It pushes off with beating wings, folds or spreads them on the way, and brakes with its legs ahead of it.
func _fly(delta: float) -> void:
	var falling := clampf(-climb / 1.5, 0.0, 1.0)
	# How soon it will be down, as far as it can tell.
	var left := maxf(_high, 0.0) / maxf(-climb, 0.01) if climb < -0.2 else 10.0
	if left < 0.42 and _air_time > 0.3 or _high < 0.35 and _air_time > 0.5 and climb < 0.0:
		_landing = minf(_landing + delta * 5.0, 1.0)
	elif climb > 0.3:
		_landing = maxf(_landing - delta * 5.0, 0.0)
	var start := 1.0 - smoothstep(0.1, 0.45, _air_time)
	var work := clampf(0.45 + climb * 0.25, 0.0, 1.0)
	work = maxf(maxf(work, start), _landing * 0.9)
	var spread := 1.0
	if bounds:
		# A few beats, and a moment like a little arrow with its wings folded.
		var round_t := fposmod(_air_time * 2.4, 1.0)
		if climb < 1.2 and _landing < 0.2 and start < 0.1 and round_t > 0.62:
			spread = 0.12
			work = 0.0
	elif glides and climb < 0.4 and _landing < 0.2:
		work *= smoothstep(-0.2, 0.4, climb)
	_beat += delta * TAU * beats * quick * lerpf(0.8, 1.25, maxf(start, _landing))
	want[PITCH] = lerpf(fly_pitch + clampf(climb * 0.1, -0.25, 0.4), 0.75, maxf(_landing, start * 0.6))
	want[ROLL] = clampf(spin * 0.22, -0.7, 0.7)
	neck("fly", 1.0)
	want[TAIL_FAN] = maxf(_landing, start * 0.7)
	want[TAIL_UP] = -0.5 * _landing - 0.2 * start
	want[LOOK_PITCH] = -0.12 * falling
	for side in 2:
		want[OPEN_L + side] = spread
		want[WING_L + side] = 0.18 if work < 0.1 else 0.05
		plus[WING_L + side] = sin(_beat) * beat_wide * work * spread
	plus[UP] += -cos(_beat) * 0.06 * _leg_long() * work
	_tuck = lerpf(_tuck, 0.0 if _landing > 0.05 or start > 0.6 else 1.0, 1.0 - exp(-12.0 * delta))
	for side in _legs.size():
		var home := _foot_home(side)
		var hip: Vector3 = (_legs[side]["hip"] as Vector3) * size
		var long := _leg_long() * size
		var tucked := hip + (Vector3(0.0, -0.18, 0.98) * long if legs_trail else Vector3(0.0, -0.36, 0.2) * long)
		var ahead := home + Vector3(0.0, long * 0.12, -long * 0.55 * _landing)
		if start > 0.5:
			ahead = home + Vector3(0.0, long * 0.05, long * 0.5 * (1.0 - start))
		_foot_now[side] = ahead.lerp(tucked, _tuck)
		_foot_tip[side] = lerpf(0.5 * _landing, -1.2, _tuck)
		_foot_taken[side] = true
		_foot_at[side] = _here * home
		_foot_t[side] = 1.0


# ------------------------------------------------------------ what it does by itself

func _live_idle(delta: float, resting: bool) -> void:
	_look(delta)
	if critter.mood == "alert":
		act = ""
		want[UP] += 0.05 * _leg_long()
		want[FLUFF] = -0.05
		want[TAIL_UP] += 0.15
		neck("alert", 1.0)
		return
	if act != "":
		act_at += delta
		if act_at >= act_long:
			act = ""
			_next_act = rng.randf_range(0.4, 3.4) / quick
		else:
			_do(act, act_at, clampf(act_at / act_long, 0.0, 1.0))
			return
	if critter.mood == "sleep":
		_sleep()
		return
	if _moves() or (_afloat and speed > 0.1 and critter.mood == ""):
		return
	if critter.mood in ["eat", "drink"]:
		_next_act = minf(_next_act, 0.5)
	if critter.watching:
		_next_act = maxf(_next_act, 0.6)
	_next_act -= delta
	if _next_act <= 0.0:
		play(_pick_act(resting))


func _pick_act(resting: bool) -> String:
	if critter.mood == "eat":
		return "peck" if not _afloat else "dabble" if acts_afloat.has("dabble") else "peck"
	if critter.mood == "drink":
		return "drink"
	var list := acts_afloat if _afloat else acts
	var all := 0.0
	for name: String in list:
		if name != _last_act and not (resting and name in ["peck", "stretch", "scratch", "flutter"]):
			all += list[name]
	var pick := rng.randf() * all
	for name: String in list:
		if name != _last_act and not (resting and name in ["peck", "stretch", "scratch", "flutter"]):
			pick -= list[name]
			if pick <= 0.0:
				return name
	return "look"


## Starts an act by its name.
func play(what: String, side := 0.0) -> void:
	act = what
	_last_act = what
	act_at = 0.0
	act_long = float(lasts[what]) * rng.randf_range(0.9, 1.1) if lasts.has(what) else float(LASTS.get(what, 1.6)) / quick
	act_side = side if side != 0.0 else (1.0 if rng.randf() < 0.5 else -1.0)
	_begin(what)


## Called once when an act begins, for sounds.
func _begin(what: String) -> void:
	if what == "sing":
		sound("chirp", 9.0, -15.0, 11000)


## A sound of its own, if she is near enough; `rest`: how long all birds keep quiet after it (thousandths of a second).
func sound(name: String, near: float, volume := -12.0, rest := 0) -> void:
	var clock := Time.get_ticks_msec()
	if rest > 0 and clock - _last_song < rest:
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_to(global_position) > near + 5.0:
		return
	if rest > 0:
		_last_song = clock
	Sfx.play(name, volume, randf_range(0.9, 1.15) / sqrt(maxf(size, 0.4)))


## Holds `t` of an act up: comes in during its first part and goes out during its last.
static func swell(k: float, come := 0.18, go := 0.2) -> float:
	return smoothstep(0.0, come, k) * (1.0 - smoothstep(1.0 - go, 1.0, k))


## One moment of an act: `t` seconds after it began, `k` of it done (0 to 1).
func _do(what: String, t: float, k: float) -> void:
	match what:
		"peck": _peck_at(t, k)
		"drink": _drink(t, k)
		"preen": _preen(t, k)
		"stretch": _stretch(t, k)
		"shake": _shake(t, k)
		"sing": _sing(t, k)
		"scratch": _scratch(t, k)
		"flutter": _flutter(t, k)
		"hop_joy": _hop_for_joy(t, k)
		"dabble": _dabble(t, k)
		"wag": _wag(t, k)


func _peck_at(t: float, k: float) -> void:
	var on := swell(k, 0.12, 0.14)
	var stab := pow(maxf(0.0, sin(t * TAU * 2.6 * quick - 0.6)), 2.0)
	want[PITCH] = lerpf(want[PITCH], _peck.x * 0.72 * bow, on)
	want[LOOK_PITCH] = lerpf(want[LOOK_PITCH], _peck.y * 0.8, on)
	want[LOOK_YAW] *= 1.0 - on
	want[LOOK_ROLL] *= 1.0 - on
	plus[PITCH] += _peck.x * 0.28 * stab * on * bow
	plus[LOOK_PITCH] += _peck.y * 0.2 * stab * on
	plus[GAPE] += 0.3 * maxf(0.0, sin(t * TAU * 2.6 * quick - 1.6)) * on
	want[TAIL_UP] += 0.2 * on
	neck("down", on * (0.86 + 0.14 * stab))


## It fills its bill, and lifts it high to let the water run down.
func _drink(t: float, k: float) -> void:
	var down := swell(clampf(k / 0.45, 0.0, 1.0), 0.3, 0.3)
	var high := swell(clampf((k - 0.45) / 0.55, 0.0, 1.0), 0.25, 0.25)
	want[PITCH] = want[PITCH] + _peck.x * 0.95 * down * bow + 0.2 * high * bow
	want[LOOK_PITCH] = _peck.y * down + 0.9 * high
	want[LOOK_YAW] *= 1.0 - maxf(down, high)
	plus[GAPE] = 0.18 * maxf(0.0, sin(t * 22.0)) * high
	neck("down", down)


func _preen(t: float, k: float) -> void:
	var on := swell(k, 0.14, 0.16)
	var nibble := sin(t * 26.0) * 0.07 * on
	want[FLUFF] += 0.05 * on
	if act_side > 0.0 or k > 0.55:
		# Under a wing that it lifts a little.
		want[LOOK_YAW] = lerpf(want[LOOK_YAW], turns * 0.95 * act_side, on)
		want[LOOK_PITCH] = lerpf(want[LOOK_PITCH], -0.75, on)
		want[ROLL] += 0.12 * act_side * on
		want[TAIL_SIDE] += 0.4 * act_side * on
	else:
		# Its breast.
		want[LOOK_YAW] = lerpf(want[LOOK_YAW], 0.5 * act_side, on)
		want[LOOK_PITCH] = lerpf(want[LOOK_PITCH], -1.25, on)
		want[PITCH] += 0.16 * on
	plus[LOOK_PITCH] += nibble
	plus[LOOK_YAW] += cos(t * 21.0) * 0.05 * on
	want[LID_L] = 0.45 * on
	want[LID_R] = 0.45 * on
	neck("preen", on)


## A wing and the leg on the same side go out behind it, slowly, and tremble at the end.
func _stretch(t: float, k: float) -> void:
	var on := swell(k, 0.35, 0.22)
	var side := 0 if act_side > 0.0 else 1
	want[OPEN_L + side] = on
	want[WING_L + side] = -0.35 * on + 0.03 * sin(t * 30.0) * on
	want[ROLL] += -0.22 * act_side * on
	want[PITCH] += -0.15 * on
	want[TAIL_FAN] = on * 0.8
	want[TAIL_SIDE] += 0.4 * act_side * on
	want[LOOK_PITCH] += 0.12 * on
	want[LID_L] = 0.5 * on
	want[LID_R] = 0.5 * on
	if not _legs.is_empty() and not _afloat:
		var home := _foot_home(side)
		_foot_now[side] = home.lerp(home + Vector3(0.0, _leg_long() * 0.32, _leg_long() * 0.62) * size, on)
		_foot_tip[side] = -1.3 * on
		_foot_taken[side] = true
	neck("up", on * 0.5)


func _shake(t: float, k: float) -> void:
	var on := swell(k, 0.15, 0.35)
	want[FLUFF] += 0.13 * on
	plus[ROLL] += sin(t * 46.0 * quick) * 0.16 * on
	plus[LOOK_ROLL] += sin(t * 46.0 * quick - 1.2) * 0.3 * on
	plus[TAIL_SIDE] += sin(t * 46.0 * quick - 2.0) * 0.4 * on
	want[LID_L] = on
	want[LID_R] = on
	want[UP] += 0.04 * _leg_long() * on


func _sing(t: float, k: float) -> void:
	var on := swell(k, 0.12, 0.15)
	want[LOOK_PITCH] = lerpf(want[LOOK_PITCH], 0.55, on)
	want[LOOK_YAW] *= 1.0 - 0.6 * on
	want[PITCH] += 0.14 * on
	want[FLUFF] += 0.04 * on
	want[TAIL_UP] += -0.15 * on
	plus[GAPE] += (0.45 + 0.4 * sin(t * 30.0)) * on
	plus[TAIL_UP] += sin(t * 30.0) * 0.06 * on
	neck("up", on)


## Scratches its cheek with a foot, very quickly.
func _scratch(t: float, k: float) -> void:
	var on := swell(k, 0.2, 0.2)
	var side := 0 if act_side > 0.0 else 1
	want[ROLL] += -0.2 * act_side * on
	want[LOOK_YAW] = lerpf(want[LOOK_YAW], 0.7 * act_side, on)
	want[LOOK_PITCH] = lerpf(want[LOOK_PITCH], -0.5, on)
	want[LOOK_ROLL] += 0.5 * act_side * on
	want[LID_L + side] = on
	if not _legs.is_empty():
		var home := _foot_home(side)
		var cheek: Vector3 = (_rest["head"] as Vector3) * size + Vector3(-0.8 * act_side, -0.1, -0.35) * _leg_long() * size
		_foot_now[side] = home.lerp(cheek, on * 0.62) + Vector3(0.0, sin(t * 50.0) * 0.1, cos(t * 50.0) * 0.1) * _leg_long() * size * on
		_foot_tip[side] = 0.4 * on
		_foot_taken[side] = true


## Beats its wings on the spot, standing tall.
func _flutter(t: float, k: float) -> void:
	var on := swell(k, 0.12, 0.2)
	want[OPEN_L] = on
	want[OPEN_R] = on
	want[PITCH] += 0.4 * on
	want[TAIL_FAN] = on
	want[LOOK_PITCH] += 0.1 * on
	for side in 2:
		plus[WING_L + side] = sin(t * TAU * beats * 0.75 * quick) * beat_wide * 0.9 * on
	neck("up", on)


## Its head goes down into the water and its tail up into the air, while its feet keep it there.
func _dabble(t: float, k: float) -> void:
	var on := swell(k, 0.2, 0.16)
	var dip := swell(k, 0.09, 0.09)
	want[PITCH] = lerpf(want[PITCH], -1.25, on)
	want[UP] += 0.25 * draft * on
	want[LOOK_YAW] *= 1.0 - dip
	want[LOOK_ROLL] *= 1.0 - dip
	want[LOOK_PITCH] = lerpf(want[LOOK_PITCH], -1.3, dip)
	neck("under", dip)
	plus[PITCH] += sin(t * 5.0) * 0.06 * on
	plus[ROLL] += sin(t * 3.7) * 0.06 * on
	want[TAIL_UP] += 0.35 * on
	plus[TAIL_SIDE] += sin(t * 24.0) * 0.4 * on * maxf(0.0, sin(t * 2.6))
	var frame := Basis(Vector3.RIGHT, now[PITCH] + plus[PITCH])
	for side in _legs.size():
		var home: Vector3 = _legs[side]["at"] - _rest["body"]
		var kick := sin(t * 9.0 + PI * side)
		var up := (_rest["body"] as Vector3) + Vector3(0.0, now[UP], 0.0) + frame * (home + Vector3(0.0, 0.1, 0.45 + kick * 0.35) * _leg_long())
		_foot_now[side] = _foot_now[side].lerp(up * size, on) if _foot_taken[side] else up * size
		_foot_tip[side] = (now[PITCH] - 0.5 - 0.5 * kick) * on
		_foot_taken[side] = true


## Its tail goes quickly from side to side.
func _wag(t: float, k: float) -> void:
	var on := swell(k, 0.1, 0.25)
	plus[TAIL_SIDE] += sin(t * 34.0) * 0.55 * on
	plus[YAW] += sin(t * 34.0 - 0.8) * 0.05 * on
	want[TAIL_UP] += 0.2 * on


## Two little hops on the spot with whirring wings.
func _hop_for_joy(t: float, k: float) -> void:
	var on := swell(k, 0.08, 0.2)
	var hop := fposmod(k * 2.999, 1.0)
	var high := 4.0 * hop * (1.0 - hop)
	want[OPEN_L] = 0.9 * on
	want[OPEN_R] = 0.9 * on
	for side in 2:
		plus[WING_L + side] = sin(t * TAU * beats * quick) * beat_wide * 0.8 * on
	plus[UP] += high * _leg_long() * 0.9
	plus[PITCH] += (0.5 - hop) * 0.3
	want[PITCH] += 0.2 * on
	want[LOOK_PITCH] += 0.25 * on
	want[TAIL_FAN] = on
	want[LID_L] = 0.75 * on
	want[LID_R] = 0.75 * on
	plus[GAPE] += (0.3 + 0.3 * sin(t * 40.0)) * on
	for side in _legs.size():
		var home := _foot_home(side)
		_foot_now[side] = home + Vector3(0.0, maxf(0.0, high * 0.9 - 0.06) * _leg_long() * 0.9 * size, 0.0)
		_foot_tip[side] = -0.8 * high
		_foot_taken[side] = true
	neck("up", on)


func _sleep() -> void:
	want[LOOK_YAW] = sleeps.x * (1.0 if _sleep_side > 0.0 else -1.0)
	want[LOOK_PITCH] = sleeps.y
	want[LOOK_ROLL] = 0.0
	want[LID_L] = 1.0
	want[LID_R] = 1.0
	want[FLUFF] = 0.06 + sin(time * 1.5) * 0.025
	want[TAIL_UP] += -0.1
	neck("sleep", 1.0)


## She pets it.
func joy() -> void:
	play("hop_joy")


# ------------------------------------------------------------ eyes and head

func _look(delta: float) -> void:
	_glance -= delta
	var yaw := 0.0
	var pitch := 0.0
	if critter.watching:
		var at := critter.to_local(critter.watch_point) as Vector3
		at -= (_rest["head"] as Vector3) * size
		var side := atan2(-at.x, -at.z)
		pitch = clampf(atan2(at.y, Vector2(at.x, at.z).length()), -0.9, 0.9)
		if _glance <= 0.0:
			_glance = rng.randf_range(0.7, 2.2) / quick
			# One eye, the other eye, or straight on with its head on one side.
			var pick := rng.randf()
			_eye = -_eye if pick < 0.6 else (0.0 if pick < 0.8 else _eye)
			if _eye == 0.0 and one_eye > 0.0:
				_tilt = rng.randf_range(0.25, 0.5) * (1.0 if rng.randf() < 0.5 else -1.0)
			else:
				_tilt = _eye * 0.16
		yaw = side + _eye * one_eye
		if absf(yaw) > turns:
			yaw = side - _eye * one_eye
		# What the neck cannot do the whole bird does.
		want[YAW] += clampf(side * 0.25, -0.35, 0.35)
	else:
		if _glance <= 0.0:
			_glance = rng.randf_range(0.35, 2.4) / quick
			_gaze = Vector2(rng.randf_range(-1.0, 1.0) * turns * 0.62, rng.randf_range(-0.3, 0.25))
			_tilt = rng.randf_range(-0.3, 0.3) if rng.randf() < 0.35 else 0.0
			if _eye == 0.0:
				_eye = 1.0
		var calm := 0.3 if _moves() or _afloat and speed > 0.1 else 1.0
		yaw = _gaze.x * calm
		pitch = _gaze.y * calm
	want[LOOK_YAW] += clampf(yaw, -turns, turns)
	want[LOOK_PITCH] += pitch
	want[LOOK_ROLL] += _tilt


func _blink_now(delta: float) -> void:
	_next_blink -= delta
	if _next_blink <= 0.0:
		_next_blink = rng.randf_range(1.6, 6.0)
		_blink = 0.0
	if _blink < 1.0:
		_blink = minf(_blink + delta * 6.5, 1.0)
		var shut := sin(_blink * PI)
		plus[LID_L] = maxf(plus[LID_L], shut)
		plus[LID_R] = maxf(plus[LID_R], shut)


## Bends a long neck toward one of the shapes in `neck_shapes`, this much of the way.
func neck(shape: String, much: float) -> void:
	if not neck_shapes.has(shape):
		return
	var bends: Array = neck_shapes[shape]
	for i in mini(bends.size(), 6):
		want[NECK + i] = lerpf(want[NECK + i], deg_to_rad(bends[i]), much)


# ------------------------------------------------------------ the bones

func _place_bones() -> void:
	var sit := clampf(now[SIT], 0.0, 1.1)
	var frame := Basis.from_euler(Vector3(now[PITCH] + plus[PITCH], now[YAW] + plus[YAW], now[ROLL] + plus[ROLL]))
	var home: Vector3 = _rest["body"]
	var at := home + Vector3(-(now[ASIDE] + plus[ASIDE]), now[UP] + plus[UP] - sit * _sit_depth(), -(now[AHEAD] + plus[AHEAD]))
	bones.set_bone_pose_position(_body, at)
	bones.set_bone_pose_rotation(_body, frame.get_rotation_quaternion())
	var puff := 1.0 + now[FLUFF] + plus[FLUFF]
	bones.set_bone_pose_scale(_body, Vector3(puff, 1.0 + (puff - 1.0) * 0.6, 1.0 + (puff - 1.0) * 0.3))
	_place_head(frame)
	for side in _legs.size():
		_place_leg(side, frame, at, sit)
	for side in 2:
		_place_wing(side)
	_place_tail()
	if _wake[0] >= 0:
		_place_wake()


## The foam round a bird that swims: a ring that breathes, and two streaks behind it that grow with its speed.
func _place_wake() -> void:
	var on := maxf(smoothstep(0.5, 1.0, _wet), 0.001)
	var breath := 1.0 + 0.035 * sin(time * 2.1)
	var tipped := 1.0 - 0.4 * smoothstep(0.4, 1.1, -now[PITCH] - plus[PITCH])
	bones.set_bone_pose_scale(_wake[0], Vector3(on * breath, 1.0, on * (2.0 - breath) * tipped))
	var fast := maxf(on * smoothstep(0.08, 0.5, speed), 0.001)
	for k in [1, 2]:
		bones.set_bone_pose_scale(_wake[k], Vector3(fast, 1.0, fast * (1.0 + 0.12 * sin(time * 3.0 + k))))


## How far its belly sinks when it sits down.
func _sit_depth() -> float:
	return _leg_long() * 0.62


func _place_head(frame: Basis) -> void:
	# (which way the head looks does not depend on how the body is tipped)
	var look := Basis.from_euler(Vector3(now[LOOK_PITCH] + plus[LOOK_PITCH], now[LOOK_YAW] + plus[LOOK_YAW], now[LOOK_ROLL] + plus[LOOK_ROLL]))
	var reach := now[REACH] + plus[REACH]
	var rise := now[RAISE] + plus[RAISE]
	var under := frame
	if _neck.is_empty():
		var parent_at: Vector3 = _rest["head"] - _rest["body"]
		bones.set_bone_pose_position(_head, parent_at + frame.transposed() * Vector3(0.0, rise, -reach))
	else:
		under = _place_neck(frame, reach)
	bones.set_bone_pose_rotation(_head, (under.transposed() * look).orthonormalized().get_rotation_quaternion())
	if _jaw >= 0:
		bones.set_bone_pose_rotation(_jaw, Quaternion(Vector3.RIGHT, -clampf(now[GAPE] + plus[GAPE], 0.0, 1.0) * 0.55))
	for side in 2:
		if _lids[side] >= 0:
			var shut := clampf(now[LID_L + side] + plus[LID_L + side], 0.0, 1.0)
			bones.set_bone_pose_rotation(_lids[side], Quaternion(_lid_axis[side], -shut * 2.85))


## Bends the neck; gives back which way its last bone is turned, in the critter's space.
func _place_neck(frame: Basis, reach: float) -> Basis:
	var under := frame
	var many := _neck.size()
	var yaw := (now[LOOK_YAW] + plus[LOOK_YAW]) * 0.55 / many
	# Reaching ahead and drawing back: the lower half tips one way and the upper half the other.
	var lean := reach / maxf((_rest["head"] as Vector3).distance_to(_rest["neck1"]), 0.02)
	for i in many:
		var bend := now[NECK + i] + plus[NECK + i]
		if i == 0:
			bend -= lean
		var turn := Basis.from_euler(Vector3(bend, yaw, 0.0))
		bones.set_bone_pose_rotation(_neck[i], turn.get_rotation_quaternion())
		under = under * turn
	return under


## Bends a leg so that its foot is where it should be, with the joint that shows bent backward.
func _place_leg(side: int, frame: Basis, at: Vector3, sit: float) -> void:
	var leg: Dictionary = _legs[side]
	var target: Vector3
	var tip := 0.0
	if _foot_taken[side]:
		target = _foot_now[side] / size
		tip = _foot_tip[side]
	else:
		target = _here.affine_inverse() * _foot_at[side] / size
	var inside := frame.transposed()
	var hip: Vector3 = leg["hip"] - _rest["body"]
	var to := inside * (target - at) - hip
	var l1: float = leg["l1"]
	var l2: float = leg["l2"]
	var far := clampf(to.length(), absf(l1 - l2) + 0.0005, (l1 + l2) * 0.9995)
	var way := to.normalized() if to.length() > 0.0001 else Vector3.DOWN
	var back := (inside * Vector3.BACK).lerp(Vector3.BACK, 0.5)
	var bend := back.cross(way)
	bend = bend.normalized() if bend.length() > 0.01 else Vector3.RIGHT
	var open := acos(clampf((l1 * l1 + far * far - l2 * l2) / (2.0 * l1 * far), -1.0, 1.0))
	var knee := way.rotated(bend, -open) * l1
	var turn1 := _frame(Vector3.ZERO, knee, bend) * (leg["rest1"] as Basis).transposed()
	var turn2 := _frame(knee, way * far, bend) * (leg["rest2"] as Basis).transposed()
	if not legs_trail:
		bones.set_bone_pose_scale(leg["leg"], Vector3.ONE * (1.0 - 0.62 * _tuck * _air))
	bones.set_bone_pose_rotation(leg["leg"], turn1.orthonormalized().get_rotation_quaternion())
	bones.set_bone_pose_rotation(leg["shin"], (turn1.transposed() * turn2).orthonormalized().get_rotation_quaternion())
	var sole := inside * Basis(Vector3.RIGHT, tip)
	bones.set_bone_pose_rotation(leg["foot"], (turn2.transposed() * sole).orthonormalized().get_rotation_quaternion())


## The folded wing shrinks into the shoulder while the open one comes out of it.
func _place_wing(side: int) -> void:
	var parts: Array = _wing[side]
	var open := clampf(now[OPEN_L + side] + plus[OPEN_L + side], 0.0, 1.1)
	var s := 1.0 if side == 1 else -1.0
	if parts[1] < 0:
		if parts[0] >= 0:  # a chick's little wing, or a flipper: it only has one, and lifts it
			var lift := now[WING_L + side] + plus[WING_L + side]
			bones.set_bone_pose_rotation(parts[0], Quaternion.from_euler(Vector3(0.0, 0.0, s * open * (stub_wide + lift * 0.7))))
		return
	var out := smoothstep(0.05, 0.5, open)
	bones.set_bone_pose_scale(parts[1], Vector3.ONE * maxf(out, 0.001))
	if parts[0] >= 0:
		bones.set_bone_pose_scale(parts[0], Vector3.ONE * maxf(1.0 - smoothstep(0.08, 0.36, open), 0.001))
		# A swan that arches its folded wings like two sails.
		var arch := now[ARCH] + plus[ARCH]
		if absf(arch) > 0.002:
			bones.set_bone_pose_rotation(parts[0], Quaternion.from_euler(Vector3(-arch * 0.34, s * arch * 0.2, -s * arch * 0.22)))
	if out <= 0.001:
		return
	var raised := now[WING_L + side] + plus[WING_L + side]
	var late := raised - _speeds[WING_L + side] * 0.02
	var beat_late := sin(_beat - 0.9) * (beat_wide * 0.55 if absf(plus[WING_L + side]) > 0.001 else 0.0)
	var closed := 1.0 - clampf(open, 0.0, 1.0)
	bones.set_bone_pose_rotation(parts[1], Quaternion.from_euler(Vector3(cos(_beat) * 0.22 * clampf(absf(plus[WING_L + side]) * 3.0, 0.0, 1.0), -s * closed * 1.25, s * raised)))
	bones.set_bone_pose_rotation(parts[2], Quaternion.from_euler(Vector3(0.0, -s * closed * 1.9, s * (beat_late * 0.6 + late * 0.12))))


func _place_tail() -> void:
	if _tail[0] < 0:
		return
	bones.set_bone_pose_rotation(_tail[0], Quaternion.from_euler(Vector3(-(now[TAIL_UP] + plus[TAIL_UP]), now[TAIL_SIDE] + plus[TAIL_SIDE], 0.0)))
	var fan := clampf(now[TAIL_FAN] + plus[TAIL_FAN], -0.1, 1.2) * 0.3
	for k in range(1, 5):
		if _tail[k] >= 0:
			bones.set_bone_pose_rotation(_tail[k], Quaternion(Vector3.UP, fan * (1.0 if k >= 3 else -1.0)))
