extends "res://scripts/critters/body.gd"
## Moves the animals with four legs. Their skins are sculpted beforehand (models/beasts.py) and
## painted by fur.gd, the ways they can hold themselves are in four_poses.gd; this lets them live:
## each foot is set down and stays where it stands until it is lifted again, in a walk, a trot,
## a run or a hop; the back bends into the turns, ears and tail follow late; they eat, drink, sit,
## lie down, sleep and watch out (`mood` in critter.gd), and now and then one of them sniffs,
## scratches itself, yawns, stretches or shakes its fur.
##
## A species is a small script that builds on this one: it sets `model`, `colors`, `look` and, in `numbers`,
## what is different from NUMBERS, and calls super() in build(). What it does when it is happy is `happy`
## (one of the things in _play()) or its own way of playing: override play_own().

const Fur := preload("res://scripts/critters/fur.gd")
const Poses := preload("res://scripts/critters/four_poses.gd")
const K := Poses.K

## Nearer than this to the camera it moves in every picture, in metres.
const NEAR := 11.0

const NUMBERS := {
	# What each pose has of its own (numbers of four_poses.gd). They are worked out first, and these come on top.
	"stand": {}, "eat": {}, "drink": {}, "sit": {}, "lie": {}, "sleep": {}, "alert": {},
	# How far neck and head can bend down to the grass, and the chest if that is not enough.
	"graze": Vector2(1.45, 0.95), "dip": 0.55,
	# Sitting: how far back the rump goes and how high it is, how straight and close together the front legs are, how far ahead the hind feet.
	"seat": 0.10, "rump": 0.95, "sit_reach": 0.96, "sit_narrow": 0.72, "sit_feet": 0.45,
	# Lying: hooves are folded under it; paws lie so far ahead of the elbows, and the hind feet so far ahead of the hips; how high the chest is.
	"hooves": false, "lie_paws": 0.80, "lie_feet": 0.36, "lie_chest": 1.12,
	# When it watches out: 0 on all four, or how far it rises on its hind legs.
	"alert_up": 0.0,
	# It sits up and eats from its paws.
	"eat_up": false,
	# Whether it keeps its face up when it eats from her hand (one with antlers).
	"nose_up": false,
	# What it does when somebody asks for something it cannot do, e.g. {"sit": "lie"}.
	"instead": {},
	# Its gaits, and the speeds at which it goes over to the next one (1 is about where a leg would rather run than walk).
	"gaits": ["walk", "trot", "run"], "changes": [0.62, 1.55],
	# How long its steps are, how much its body moves with them, how high the feet are lifted.
	"step": 1.0, "bounce": 1.0, "high": 1.0,
	# How far the head turns to the side, up and down.
	"turn": 1.25, "up": 0.55, "down": 0.45,
	# How loose ears and tail are, and how the tail moves by itself ([sideways, how often, wagging when happy]).
	"ears": 1.0, "loose": 1.0, "tail": [0.10, 1.7, 0.35],
	# How the tail is held when it runs: raised by so much, bent on up by so much at each joint.
	"tail_run": Vector2(0.12, 0.0),
	# What it does now and then when it stands, sits or lies.
	"idle": ["sniff", "shake", "scratch", "yawn", "stretch"], "idle_sit": ["yawn", "scratch", "sniff"], "idle_lie": ["yawn", "sniff"],
	"often": Vector2(5.0, 14.0),
	# How long it takes to change from one pose to another.
	"slow": 1.0,
}

## When each foot comes down (front left, front right, hind left, hind right) as a part of one whole step, how much of
## the step it carries (front, hind), how high it is lifted (front, hind; in legs). The body: "up" is how much it rises
## (in legs) and when it is highest, "tip" how much the chest rises (radians) and when, "bow" how much the back
## is rounded and when, "ahead" how far it is ahead of an even pace (in steps) and when; a 2 after the name: twice in each step.
const GAITS := {
	"walk": {"down": [0.25, 0.75, 0.0, 0.5], "held": [0.64, 0.64], "high": [0.15, 0.12], "step": 1.0,
			"up2": [0.014, 0.32], "tip2": [0.012, 0.07], "nod2": [0.045, 0.10], "sway": 0.06, "roll": 0.035},
	"trot": {"down": [0.5, 0.0, 0.0, 0.5], "held": [0.45, 0.45], "high": [0.24, 0.18], "step": 1.0,
			"up2": [0.045, 0.46], "tip2": [0.010, 0.10], "nod2": [0.02, 0.30], "sway": 0.045, "roll": 0.03, "low": 0.02},
	"run": {"down": [0.46, 0.58, 0.0, 0.11], "held": [0.27, 0.29], "high": [0.34, 0.28], "step": 1.05,
			"up": [0.07, 0.97], "tip": [0.10, 0.34], "bow": [0.36, 0.93], "ahead": [0.02, 0.20], "nod": [0.10, 0.80], "low": 0.05},
	"canter": {"down": [0.34, 0.60, 0.0, 0.32], "held": [0.40, 0.40], "high": [0.34, 0.26], "step": 1.10,
			"up": [0.055, 0.98], "tip": [0.095, 0.24], "bow": [0.16, 0.95], "ahead": [0.015, 0.20], "nod": [0.16, 0.74], "sway": 0.03, "low": 0.02},
	"leap": {"down": [0.50, 0.60, 0.0, 0.05], "held": [0.22, 0.24], "high": [0.42, 0.34], "step": 1.15,
			"up": [0.17, 0.40], "tip": [0.17, 0.26], "bow": [0.34, 0.93], "ahead": [0.03, 0.62], "nod": [0.14, 0.72], "low": 0.03},
	"hop": {"down": [0.0, 0.07, 0.43, 0.45], "held": [0.25, 0.37], "high": [0.30, 0.36], "step": 1.25,
			"up": [0.23, 0.92], "tip": [0.25, 0.67], "bow": [0.42, 0.38], "ahead": [0.05, 0.15], "nod": [0.06, 0.2]},
	"bound": {"down": [0.0, 0.08, 0.46, 0.50], "held": [0.27, 0.33], "high": [0.30, 0.30], "step": 1.15,
			"up": [0.15, 0.93], "tip": [0.18, 0.66], "bow": [0.45, 0.40], "ahead": [0.04, 0.15]},
}

## The numbers of a gait as a list: the waves as pairs that can be glided between.
enum G {HELD_F, HELD_H, HIGH_F, HIGH_H, STEP, SWAY, ROLL, LOW, UP, TIP = 12, BOW = 16, AHEAD = 20, NOD = 24, COUNT = 28}

## What is to the left in one animal is to the right in the next.
const SIDED := [K.CURL, K.ROLL, K.YAW, K.NECK_YAW, K.HEAD_YAW, K.HEAD_ROLL, K.TAIL_YAW, K.TAIL_TURN]

## How long each thing it does now and then takes, in seconds.
const LONG := {"sniff": 1.8, "shake": 1.1, "scratch": 2.0, "yawn": 1.9, "stretch": 2.4, "wash": 3.2, "lick": 2.8, "bow": 1.7, "leap": 1.0,
		"bliss": 2.8, "pronk": 1.3, "nuzzle": 1.6, "dance": 1.5, "wave": 1.9, "munch": 2.6, "petted": 3.7, "roll": 3.6}
## How long it takes to come into each pose.
const SETTLE := {"": 0.55, "eat": 0.7, "drink": 0.8, "sit": 0.6, "lie": 0.9, "sleep": 1.3, "alert": 0.22}

static var _gaits := {}

# ---- What a species sets. ----

var model := ""
var colors := {}
var look := {}
## What is different from NUMBERS.
var numbers := {}
## What it does when she pets it.
var happy := "leap"

# ---- For those who look closer. ----

var n: Dictionary
var rig: Poses.Rig
var bones: Skeleton3D
## True: somebody else calls step(delta), for example a ride in its _physics_process, just after it has moved the
## critter and before the rider is put on the seat. live() does nothing then.
var driven := false
## It moves its legs by `pace` even if nobody moves it (for pictures).
var treadmill := false

var _poses: Dictionary
## While she strokes its head ("petted"): where her hand is, from its brow (0) to behind its ears (1), and how much it is on it.
var stroked := 0.0
var stroke_press := 0.0
var _offered := PackedFloat32Array()   # the pose in which its mouth is where the food is held (reach_to)
var _paint: ShaderMaterial
var _seen: VisibleOnScreenNotifier3D
var _places: Array[Vector3] = []
var _turns: Array[Basis] = []
var _frames: Array[int] = []    # back, neck and head, from the hips on
var _bends: Array = []          # for each leg: which way it bends, and how it leans at rest

var _time := randf() * 20.0
var _owed := 0.0
var _skipped := 9
var _side := 1.0                # which side it curls up to

var _pose := ""
var _change := 1.0
var _before: PackedFloat32Array
var _base: PackedFloat32Array
var _now: PackedFloat32Array

var _was := Transform3D.IDENTITY
var _stride := randf()
var _swing := 0.0
var _speed := 0.0
var _turning := 0.0
var _gait := PackedFloat32Array()
var _downs := PackedFloat32Array([0.25, 0.75, 0.0, 0.5])
var _which := 0                 # the gait it is in
var _feet: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _lifted: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _in_air := [false, false, false, false]
var _phase := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _folded := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _own_feet := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])   # how far something it does has taken a foot over
var _own_places: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]

var _act := ""
var _act_time := 0.0
var _act_side := 1.0
var _next_act := randf_range(3.0, 12.0)
var _glad := 0.0                # how glad it still is, in seconds

var _look := Vector2.ZERO
var _gaze := Vector2.ZERO
var _gaze_left := 1.0
var _blink := 0.0
var _next_blink := randf_range(1.0, 5.0)
var _twitch := PackedFloat32Array([0.0, 0.0])
var _next_twitch := randf_range(1.0, 5.0)
var _chew := 0.0
var _lag := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])   # where the ears still are, and how fast they follow: root, tip
var _wave: Array[Vector2] = []  # the tail, joint by joint
var _told := Vector4(9.0, 0.0, 0.0, 0.0)
var _hair: Array = []           # the bones of a mane: [bone, what it hangs on, how far down the neck (0 to 1), whether it is the forelock]
var _hair_lag := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0])   # its height, how fast; how it is tipped, how fast; the wind
var _seat: Node3D
var _jump_long := 0.7
var _jump_high := 0.0


func build() -> void:
	n = NUMBERS.duplicate()
	n.merge(numbers, true)
	rig = Poses.rig(model)
	_poses = Poses.of(model, n)
	more_poses(_poses)
	bones = Fur.body(model, colors, look)
	add_child(bones)
	_paint = (bones.get_node("Skin") as MeshInstance3D).material_override
	_places.resize(rig.rest.size())
	_turns.resize(rig.rest.size())
	_frames.assign(rig.back + rig.neck + [rig.head])
	_wave.resize(rig.tail.size())
	for k in 4:
		var leg: Array[int] = rig.legs[k]
		var parts := _parts(k, 0.0)
		var whole: Vector3 = parts[0] + parts[1]
		_bends.append([signf(wrapf(_angle(parts[0]) - _angle(whole), -PI, PI)), atan2(rig.rest[leg[3] if leg[3] >= 0 else leg[2]].x - rig.rest[leg[0]].x, 1.0)])
	for i in rig.names.size():
		if rig.names[i].begins_with("mane") or rig.names[i] == "forelock":
			_hair.append([i, rig.parents[i], (_hair.size()) * 0.3, rig.names[i] == "forelock"])
	_side = 1.0 if randf() < 0.5 else -1.0
	_gait = _gait_list(n["gaits"][0]).duplicate()
	_seen = VisibleOnScreenNotifier3D.new()
	var box := (bones.get_node("Skin") as MeshInstance3D).mesh.get_aabb().grow(rig.leg * 0.4)
	_seen.aabb = box
	add_child(_seen)
	_pose = _pose_for(critter.mood)
	_base = (_poses[_pose] as PackedFloat32Array).duplicate()
	_before = _base.duplicate()
	_now = _base.duplicate()
	_restart()
	step(0.0)


## A species may add poses of its own here; a mood of that name takes it there.
func more_poses(_all: Dictionary) -> void:
	pass


func joy() -> void:
	_glad = 2.4
	begin(happy)


func top() -> float:
	return _places[rig.head].y + (rig.top.y - rig.rest[rig.head].y) + 0.10


## A node that follows one of the bones. What is put on it is placed as on the animal that stands still.
func hang_on(bone: String) -> Node3D:
	var holder := BoneAttachment3D.new()
	bones.add_child(holder)
	holder.bone_name = bone
	return Build.pivot(holder, -rig.rest[rig.at(bone)])


## The place on its back where somebody can sit (the mark "seat" of the model): player.board(own.seat()). It goes
## along with the back, but softly, so that a rider does not nod more than the animal.
func seat() -> Node3D:
	if _seat == null:
		_seat = Node3D.new()
		add_child(_seat)
		_move_seat()
	return _seat


func _move_seat() -> void:
	var bone := rig.back[rig.back.size() - 2]
	var turn := _turns[bone].get_rotation_quaternion().slerp(Quaternion.IDENTITY, 0.45)
	_seat.transform = Transform3D(Basis(turn), _places[bone] + _turns[bone] * (rig.seat - rig.rest[bone]))


## It jumps over something: `long` seconds in the air, `high` metres up. It is lifted by itself; whoever moves it
## goes on moving it along the ground. With high = 0 it only moves its legs, and somebody else lifts it.
func jump(long := 0.72, high := 0.55) -> void:
	_jump_long = long
	_jump_high = high
	begin("jump")


func is_jumping() -> bool:
	return _act == "jump"


## True while it stands on its feet and may walk off at once (not while it is still getting up).
func is_up() -> bool:
	return _pose in ["", "eat", "drink"] and (_change > 0.6 or not _before_was_down)


## Lets it do one of the things in _play(), or one of its own.
func begin(what: String) -> void:
	_act = what
	_act_time = 0.0
	_act_side = 1.0 if randf() < 0.5 else -1.0


## Something is held out to it `high` metres over the ground: "munch" takes the mouth there. Returns how far in front of
## its middle the mouth is then.
func reach_to(high: float) -> float:
	var found := Poses.mouth_at(rig, _poses, n, high)
	_offered = found[0]
	return -(found[1] as Vector3).z


## Where her hand is when it is `s` (0 to 1) of the way from its brow over its head, in the world.
func brow(s: float) -> Transform3D:
	var from := rig.mouth - rig.rest[rig.head]
	var to := rig.top - rig.rest[rig.head]
	var along := to - from
	var far := lerpf(0.45, 1.0, s) if not n["nose_up"] else lerpf(0.22, 0.60, s)
	var at := from + along * far + Vector3(0.0, absf(along.z), -absf(along.y)) * (0.20 * (1.0 - s * 0.7))
	return bones.global_transform * Transform3D(_turns[rig.head], _places[rig.head] + _turns[rig.head] * at)


func live(delta: float) -> void:
	if driven:
		return
	_owed += delta
	if not _seen.is_on_screen():
		return
	# Far away every second or fourth picture is enough.
	_skipped += 1
	var camera := get_viewport().get_camera_3d()
	var far := camera.global_position.distance_squared_to(global_position) if camera != null else 0.0
	if _skipped <= (0 if far < NEAR * NEAR else (1 if far < NEAR * NEAR * 5.0 else 3)):
		return
	step(_owed)


## Moves it on by `delta` seconds and bends its bones.
func step(delta: float) -> void:
	_owed = 0.0
	_skipped = 0
	if delta > 0.45:
		# It was out of sight for a while.
		_restart()
		delta = 0.05
	_time += delta
	_settle(delta)
	_walk(delta)
	_now = _base.duplicate()
	if _side < 0.0:
		_mirror()
	for k in 4:
		_own_feet[k] = 0.0
	_move_body(delta)
	_look_about(delta)
	_do_things(delta)
	_bend(delta)


## The mirror picture of the pose: what was to the left is to the right.
func _mirror() -> void:
	for i: int in SIDED:
		_now[i] = -_now[i]
	for k: int in [0, 2]:
		var left := K.FEET + k * Poses.EACH
		for i in Poses.EACH:
			var other := _now[left + i]
			var side := -1.0 if i == 0 else 1.0
			_now[left + i] = _now[left + Poses.EACH + i] * side
			_now[left + Poses.EACH + i] = other * side


func _restart() -> void:
	_was = global_transform if is_inside_tree() else Transform3D.IDENTITY
	for k in 4:
		_feet[k] = rig.soles[k]
		_in_air[k] = false
		_folded[k] = 0.0


# ------------------------------------------------------------ the pose

var _before_was_down := false


func _pose_for(mood: String) -> String:
	var want: String = (n["instead"] as Dictionary).get(mood, mood)
	return want if _poses.has(want) else ""


func _settle(delta: float) -> void:
	var want := _pose_for(critter.mood) if critter.pace < 0.02 else ""
	if want != _pose:
		_before = _base.duplicate()
		_before_was_down = _pose in ["sit", "lie", "sleep"] or (_pose == "alert" and n["alert_up"] > 0.0)
		_pose = want
		_change = 0.0
		if _act != "" and _act != happy:
			_act = ""
	if _change < 1.0:
		_change = minf(_change + delta / (float(SETTLE.get(_pose, 0.6)) * float(n["slow"])), 1.0)
		var s := smoothstep(0.0, 1.0, _change)
		var pose: PackedFloat32Array = _poses[_pose]
		for i in K.FEET:
			_base[i] = lerpf(_before[i], pose[i], s)
		# The feet follow with little steps, one after the other.
		for k in 4:
			var own := smoothstep(0.0, 1.0, clampf(_change * 1.7 - [0.0, 0.35, 0.45, 0.15][k], 0.0, 1.0))
			var first := K.FEET + k * Poses.EACH
			for i in Poses.EACH:
				_base[first + i] = lerpf(_before[first + i], pose[first + i], own)
			var way := Vector2(pose[first] - _before[first], pose[first + 2] - _before[first + 2]).length()
			_base[first + 1] += sin(own * PI) * minf(way * 0.45, rig.leg * 0.14)


# ------------------------------------------------------------ walking

static func _gait_list(gait: String) -> PackedFloat32Array:
	if not _gaits.has(gait):
		var from: Dictionary = GAITS[gait]
		var g := PackedFloat32Array()
		g.resize(G.COUNT)
		g[G.HELD_F] = from["held"][0]
		g[G.HELD_H] = from["held"][1]
		g[G.HIGH_F] = from["high"][0]
		g[G.HIGH_H] = from["high"][1]
		g[G.STEP] = from["step"]
		g[G.SWAY] = from.get("sway", 0.0)
		g[G.ROLL] = from.get("roll", 0.0)
		g[G.LOW] = from.get("low", 0.0)
		for wave: Array in [["up", G.UP], ["tip", G.TIP], ["bow", G.BOW], ["ahead", G.AHEAD], ["nod", G.NOD]]:
			var once: Array = from.get(wave[0], [0.0, 0.0])
			var twice: Array = from.get(wave[0] + "2", [0.0, 0.0])
			g[wave[1]] = once[0] * cos(TAU * once[1])
			g[wave[1] + 1] = once[0] * sin(TAU * once[1])
			g[wave[1] + 2] = twice[0] * cos(TAU * 2.0 * twice[1])
			g[wave[1] + 3] = twice[0] * sin(TAU * 2.0 * twice[1])
		_gaits[gait] = g
	return _gaits[gait]


## How high one of the body's waves is right now.
func _wave_of(which: int) -> float:
	var a := _stride * TAU
	return _gait[which] * cos(a) + _gait[which + 1] * sin(a) + _gait[which + 2] * cos(a * 2.0) + _gait[which + 3] * sin(a * 2.0)


func _walk(delta: float) -> void:
	var now := global_transform
	if delta <= 0.0:
		_was = now
		return
	# How the ground has really moved under it since the last picture.
	var moved := now.affine_inverse() * _was
	_was = now
	var slid := Vector3(moved.origin.x, 0.0, moved.origin.z)
	var turned := atan2(moved.basis.z.x, moved.basis.z.z)
	var size := maxf(now.basis.get_scale().x, 0.001)
	if treadmill:
		slid = Vector3(0.0, 0.0, critter.pace * delta)
	elif slid.length() > maxf(rig.leg * 2.0, critter.pace / size * delta * 3.0) or absf(turned) > 0.9:
		slid = Vector3(0.0, 0.0, critter.pace * delta / size)  # it was put somewhere else altogether
		turned = 0.0
	var walks: bool = critter.pace > 0.02 or (absf(turned) / delta > 0.25 and _pose in ["", "eat", "alert"])
	_speed = lerpf(_speed, slid.length() / delta if walks else 0.0, 1.0 - exp(-7.0 * delta))
	_turning = lerpf(_turning, -turned / delta, 1.0 - exp(-7.0 * delta))
	_swing = move_toward(_swing, 1.0 if walks else 0.0, delta * 4.5)
	if not walks:
		_settle_feet(delta)
		return
	var ground := Transform3D(Basis(Vector3.UP, turned), slid)
	var way := slid.length() + absf(turned) * rig.leg * 0.45

	# Which gait. It changes over a little late, so that it does not go to and fro.
	var v := maxf(_speed, 0.03) / sqrt(9.81 * rig.leg)
	var gaits: Array = n["gaits"]
	var changes: Array = n["changes"]
	while _which < gaits.size() - 1 and v > changes[_which] * 1.08:
		_which += 1
	while _which > 0 and v < changes[_which - 1] * 0.92:
		_which -= 1
	var g := _gait_list(gaits[_which])
	var soon := 1.0 - exp(-8.0 * delta)
	for i in G.COUNT:
		_gait[i] = lerpf(_gait[i], g[i], soon)
	var down: Array = GAITS[gaits[_which]]["down"]
	for k in 4:
		_downs[k] = fposmod(_downs[k] + wrapf(down[k] - _downs[k], -0.5, 0.5) * soon, 1.0)

	# How long a whole step is: the faster, the longer, but never more than the legs can reach.
	var length := rig.leg * 1.75 * pow(v, 0.6) * _gait[G.STEP] * float(n["step"])
	length = maxf(length, rig.leg * 0.45)
	for pair in 2:
		var span := sqrt(maxf(pow(rig.reach[pair * 2], 2.0) - pow(rig.leg * (0.96 - _gait[G.LOW]), 2.0), 0.0001))
		length = minf(length, 2.0 * maxf(span, rig.leg * 0.35) * 0.98 / _gait[G.HELD_F + pair])
	var ahead := -slid.normalized() if slid.length() > 0.00001 else Vector3.ZERO
	_stride = fposmod(_stride + way / length, 1.0)
	for k in 4:
		var held := _gait[G.HELD_F if k < 2 else G.HELD_H]
		var t := fposmod(_stride - _downs[k], 1.0)
		var around := t < _phase[k] - 0.5
		_phase[k] = t
		# It comes down as far ahead of its place as it will be behind it when lifted.
		var bend := -turned / maxf(way, 0.0001) * length * held * 0.5
		var goal := rig.soles[k].rotated(Vector3.UP, bend) + ahead * length * held * 0.5
		if t < held:
			# (It came down a moment ago, between two pictures: the ground has carried it back since.)
			_feet[k] = ground * Vector3(_feet[k].x, 0.0, _feet[k].z) if not _in_air[k] else goal - ahead * length * t
			_in_air[k] = false
			_folded[k] = move_toward(_folded[k], 0.0, delta * 9.0)
			continue
		if not _in_air[k] or around:
			# (The same if it stood and was lifted again between two pictures.)
			_lifted[k] = Vector3(_feet[k].x, 0.0, _feet[k].z) if not _in_air[k] else rig.soles[k] - ahead * length * held * 0.5
			_in_air[k] = true
		var s := (t - held) / (1.0 - held)
		# (It leaves the ground as fast as that goes by, but then it is pulled along: no leg trails far behind.)
		_lifted[k] = _lifted[k].lerp(ground * _lifted[k], pow(1.0 - s, 2.0))
		_feet[k] = _lifted[k].lerp(goal, smoothstep(0.0, 0.92, s))
		var hasty := clampf(_speed / (rig.leg * 2.0), 0.35, 1.0)
		_feet[k].y = sin(PI * pow(s, 0.8)) * _gait[G.HIGH_F if k < 2 else G.HIGH_H] * rig.leg * float(n["high"]) * hasty
		_folded[k] = sin(PI * minf(s * 1.2, 1.0)) * hasty


## Standing still, the feet come home with little steps, two and two.
func _settle_feet(delta: float) -> void:
	for k in 4:
		var to := rig.soles[k] - _feet[k]
		to.y = 0.0
		var far := to.length()
		_folded[k] = move_toward(_folded[k], 0.0, delta * 6.0)
		if far < rig.leg * 0.012:
			_feet[k] = rig.soles[k]
			_in_air[k] = false
		elif k == 0 or k == 3 or _swing < 0.4:
			_in_air[k] = true
			_feet[k] += to * minf(1.0, delta * rig.leg * 2.2 / maxf(far, rig.leg * 0.2))
			_feet[k].y = minf(far * 0.6, rig.leg * 0.08)


## What the body does with the steps, the turns and the breath.
func _move_body(_delta: float) -> void:
	var walk := smoothstep(0.0, 1.0, _swing)
	var hasty := clampf(_speed / sqrt(9.81 * rig.leg) * 2.2, 0.25, 1.0) * float(n["bounce"]) * walk
	var step_angle := _stride * TAU
	var back := rig.rest[rig.back[0]].distance_to(rig.rest[rig.back[rig.back.size() - 1]])
	var tip := _wave_of(G.TIP) * hasty
	var bow := _wave_of(G.BOW) * hasty
	_now[K.HIP_Y] += (_wave_of(G.UP) * hasty - _gait[G.LOW] * walk) * rig.leg - sin(tip) * back * 0.5
	_now[K.HIP_Z] -= _wave_of(G.AHEAD) * hasty * rig.leg * 2.0
	_now[K.PITCH] += tip
	_now[K.BOW] += bow
	_now[K.NECK] += _wave_of(G.NOD) * hasty + bow * 0.15
	_now[K.HEAD] += _wave_of(G.NOD) * hasty * 0.25
	_now[K.YAW] += sin(step_angle) * _gait[G.SWAY] * walk
	_now[K.CURL] += sin(step_angle) * _gait[G.SWAY] * 1.6 * walk
	_now[K.ROLL] += cos(step_angle) * _gait[G.ROLL] * walk
	# It bends into the turn and leans, and the head goes first.
	var turn := clampf(_turning, -3.0, 3.0) * walk
	_now[K.CURL] += turn * 0.16
	_now[K.ROLL] += clampf(turn * _speed * 0.05, -0.22, 0.22)
	_now[K.HEAD_YAW] += turn * 0.12
	_now[K.NECK_YAW] += turn * 0.08
	_now[K.TAIL_YAW] -= turn * 0.14
	var runs := walk * clampf(_speed / sqrt(9.81 * rig.leg) * 0.8, 0.0, 1.0)
	_now[K.TAIL_UP] += float(n["tail_run"].x) * runs
	_now[K.TAIL_BEND] += float(n["tail_run"].y) * runs
	_now[K.EARS] += clampf(_speed / (rig.leg * 12.0), 0.0, 0.45) * walk
	var asleep := _pose == "sleep"
	_now[K.BREATH] += (0.5 + 0.5 * sin(_time * (1.5 if asleep else 2.6))) * (0.045 if asleep else 0.018)


# ------------------------------------------------------------ looking about, blinking

func _look_about(delta: float) -> void:
	var want := Vector2.ZERO
	var level := Vector2(_now[K.HEAD_YAW], _now[K.HEAD])
	var asleep := _pose == "sleep"
	var busy := _pose in ["eat", "drink"]
	var free := 0.0 if asleep else 1.0
	if critter.watching and not asleep and not (busy and _glad <= 0.0):
		var to := to_local(critter.watch_point) - _places[rig.head]
		want.x = wrapf(atan2(-to.x, -to.z), -PI, PI)
		# What is behind it cannot be watched for long.
		if absf(want.x) > float(n["turn"]) + 0.7:
			want.x = 0.0
		want.x = clampf(want.x, -float(n["turn"]), float(n["turn"]))
		want.y = clampf(atan2(to.y, Vector2(to.x, to.z).length()), -float(n["down"]), float(n["up"]))
	elif _swing < 0.3 and not asleep and not busy:
		_gaze_left -= delta
		if _gaze_left <= 0.0:
			_gaze_left = randf_range(1.2, 4.2) if _pose != "alert" else randf_range(0.5, 1.6)
			_gaze = Vector2(randf_range(-0.85, 0.85), randf_range(-0.12, 0.18))
		want = _gaze
	_look = _look.lerp(want * free, 1.0 - exp(-(9.0 if _pose == "alert" else 5.0) * delta))
	_now[K.HEAD_YAW] = level.x * (1.0 if asleep else 0.6) + _look.x
	_now[K.NECK_YAW] += _look.x * 0.5
	_now[K.HEAD] += _look.y * 0.85
	_now[K.NECK] += _look.y * 0.35
	_now[K.HEAD_ROLL] += _look.x * 0.06 + sin(_time * 0.7) * 0.025 * free
	_now[K.GAZE_X] = clampf(-_look.x * 0.6, -1.0, 1.0)
	_now[K.GAZE_Y] = clampf(_look.y, -1.0, 1.0)

	# The mouth goes while it eats, and now and then it looks up and chews on.
	if busy:
		_chew += delta
		var beat := fposmod(_chew, 7.0)
		var up := smoothstep(4.6, 5.2, beat) * (1.0 - smoothstep(6.4, 7.0, beat)) if _pose == "eat" and not n["eat_up"] else 0.0
		var stand: PackedFloat32Array = _poses[""]
		_now[K.NECK] = lerpf(_now[K.NECK], stand[K.NECK] - 0.25, up)
		_now[K.HEAD] = lerpf(_now[K.HEAD], stand[K.HEAD] - 0.05, up) + sin(_time * 11.0) * 0.025
		_now[K.PITCH] = lerpf(_now[K.PITCH], stand[K.PITCH], up)
		_now[K.JAW] += maxf(0.0, sin(_time * 11.0)) * 0.16
		_now[K.NECK_YAW] += sin(_time * 0.8) * 0.12 * (1.0 - up)

	# Now and then a blink, and a twitch of one ear.
	_next_blink -= delta
	if _next_blink <= 0.0:
		_next_blink = randf_range(1.8, 5.5)
		_blink = 1.0
	_blink = move_toward(_blink, 0.0, delta * 5.0)
	_next_twitch -= delta
	if _next_twitch <= 0.0:
		_next_twitch = randf_range(2.0, 6.0) * (2.0 if asleep else 1.0)
		_twitch[randi() % 2] = 1.0
	for i in 2:
		_twitch[i] = move_toward(_twitch[i], 0.0, delta * 4.0)
	if not asleep:
		var shut := sin(minf(_blink * 1.2, 1.0) * PI)
		_now[K.LID] = lerpf(_now[K.LID], -0.50, shut)
		_now[K.LID_LOW] = lerpf(_now[K.LID_LOW], -0.58, shut)


# ------------------------------------------------------------ things it does

func _do_things(delta: float) -> void:
	_glad = maxf(_glad - delta, 0.0)
	if _act == "":
		if _swing > 0.05 or _change < 1.0 or critter.watching:
			return
		_next_act -= delta
		if _next_act > 0.0:
			return
		_next_act = randf_range(n["often"].x, n["often"].y)
		var list: Array = n["idle"] if _pose == "" else (n["idle_sit"] if _pose == "sit" else (n["idle_lie"] if _pose == "lie" else []))
		if not list.is_empty():
			begin(list.pick_random())
		return
	_act_time += delta
	var long: float = long_of(_act) if _act != "jump" else _jump_long + 0.22
	if _act_time >= long or (_swing > 0.6 and critter.pace > 0.02 and _act != happy and _act != "jump"):
		_act = ""
		return
	if not play_own(_act, _act_time, long):
		_play(_act, _act_time, long)


## How long something takes, in seconds. A species that has things of its own adds them here.
func long_of(what: String) -> float:
	return LONG.get(what, 1.5)


## For a species that does something its own way: change `_now` with add(), mix() and put(), and give back true.
func play_own(_what: String, _t: float, _long: float) -> bool:
	return false


func add(what: int, much: float) -> void:
	_now[what] += much


func mix(what: int, value: float, much: float) -> void:
	_now[what] = lerpf(_now[what], value, much)


## Mixes in a whole pose (its body, not its feet).
func mix_pose(pose: String, much: float) -> void:
	var p: PackedFloat32Array = _poses[pose]
	for i in K.FEET:
		if i < K.LID or i > K.GAZE_Y:
			_now[i] = lerpf(_now[i], p[i], much)


## Takes foot `k` to a place of its own (seen from the animal).
func put(k: int, at: Vector3, much: float) -> void:
	_own_places[k] = at
	_own_feet[k] = maxf(_own_feet[k], much)


## Takes the feet where a pose has them.
func put_feet(pose: String, much: float, which := [0, 1, 2, 3]) -> void:
	var p: PackedFloat32Array = _poses[pose]
	for k: int in which:
		var first := K.FEET + k * Poses.EACH
		put(k, Vector3(p[first], p[first + 1], p[first + 2]), much)
		for i in range(3, Poses.EACH):
			_now[first + i] = lerpf(_now[first + i], p[first + i], much)


## Rises from 0 to 1 between a and b, and falls again between c and d.
static func hill(t: float, a: float, b: float, c: float, d: float) -> float:
	return smoothstep(a, b, t) * (1.0 - smoothstep(c, d, t))


func smile(much: float) -> void:
	mix(K.LID, 0.46, much)
	mix(K.LID_LOW, 0.44, much)


func _play(what: String, t: float, long: float) -> void:
	var e := hill(t, 0.0, long * 0.22, long * 0.78, long)
	match what:
		"sniff":
			add(K.NECK, -0.30 * e)
			add(K.HEAD, -0.10 * e + sin(t * 13.0) * 0.045 * e)
			mix(K.HEAD_YAW, sin(t * 2.4) * 0.35 * _act_side, e)
			add(K.EARS, -0.05 * e)
		"shake":
			# It runs through the body from the nose to the tail.
			var turn := t * 34.0
			mix(K.HEAD_YAW, 0.0, e)
			add(K.HEAD_ROLL, sin(turn) * 0.42 * hill(t, 0.0, 0.10, 0.55, 0.80))
			add(K.ROLL, sin(turn - 1.2) * 0.17 * hill(t, 0.12, 0.28, 0.72, 0.95))
			add(K.TAIL_YAW, sin(turn - 2.6) * 0.45 * hill(t, 0.30, 0.45, 0.85, long))
			add(K.SPLAY, 0.55 * hill(t, 0.0, 0.10, 0.6, 0.85))
			add(K.NECK, -0.15 * e)
			mix(K.LID, -0.50, hill(t, 0.0, 0.1, 0.7, 0.9))
			mix(K.LID_LOW, -0.58, hill(t, 0.0, 0.1, 0.7, 0.9))
		"yawn":
			var wide := hill(t, 0.25, 0.75, 1.15, 1.6)
			add(K.JAW, 0.62 * wide)
			add(K.HEAD, 0.30 * wide)
			add(K.NECK, 0.10 * wide)
			add(K.EARS, 0.35 * wide)
			mix(K.LID, -0.40, wide)
			mix(K.LID_LOW, -0.50, wide)
		"stretch":
			var far := hill(t, 0.0, 0.7, 1.5, long)
			add(K.PITCH, -0.36 * far)
			add(K.BOW, -0.35 * far)
			add(K.HIP_Y, rig.leg * 0.04 * far)
			add(K.NECK, 0.25 * far)
			add(K.HEAD, 0.18 * far)
			add(K.TAIL_UP, 0.55 * far)
			add(K.JAW, 0.40 * hill(t, 0.6, 1.0, 1.4, 1.8))
			mix(K.LID, 0.10, far)
			for k in 2:
				put(k, _feet[k] + Vector3(0.0, 0.0, -rig.leg * 0.34), far)
				add(K.FEET + k * Poses.EACH + 4, -0.10 * far)
		"scratch":
			_scratch(t, long)
		"wash":
			# Up on its hind legs, both paws over the nose and the ears.
			var up := hill(t, 0.0, 0.45, long - 0.45, long)
			var low := "alert" if n["alert_up"] > 0.0 else "sit"
			mix_pose(low, up)
			put_feet(low, up, [2, 3])
			var rub := sin(t * 11.0)
			mix(K.HEAD, -0.42 + rub * 0.10, up)
			mix(K.HEAD_YAW, sin(t * 2.6) * 0.25, up)
			add(K.HEAD_ROLL, sin(t * 2.6) * 0.18 * up)
			add(K.EARS, (0.20 + 0.18 * sin(t * 2.2)) * up)
			mix(K.LID, 0.20, up)
			for k in 2:
				var at := face_point(Vector3((0.45 if k else -0.45) * _face_wide(), -0.10 + 0.55 * (0.5 + 0.5 * rub), -0.2))
				put(k, at, up)
				mix(K.FEET + k * Poses.EACH + 3, -1.5, up)
		"lick":
			var up := hill(t, 0.0, 0.5, long - 0.5, long)
			var k := 1 if _act_side > 0.0 else 0
			var lick := sin(t * 7.0)
			mix(K.HEAD, -0.55 + lick * 0.09, up)
			add(K.NECK, -0.30 * up)
			mix(K.HEAD_YAW, -0.25 * _act_side, up)
			mix(K.LID, 0.35, up)
			add(K.JAW, maxf(0.0, lick) * 0.14 * up)
			put(k, face_point(Vector3(0.0, -1.05, -0.9)), up)
			mix(K.FEET + k * Poses.EACH + 3, -1.1, up)
		"bow":
			# "Come and play!"
			var down := hill(t, 0.0, 0.25, 1.15, 1.45)
			add(K.PITCH, -0.42 * down)
			add(K.BOW, -0.30 * down)
			add(K.NECK, 0.42 * down)
			add(K.HEAD, 0.20 * down)
			add(K.TAIL_UP, 0.80 * down)
			add(K.HEAD_ROLL, sin(t * 5.0) * 0.16 * down)
			add(K.JAW, 0.26 * down)
			add(K.HIP_X, sin(t * 17.0) * rig.leg * 0.035 * down)
			for k in 2:
				put(k, _feet[k] + Vector3(0.0, 0.0, -rig.leg * 0.30), down)
				add(K.ELBOWS, 0.25 * down)
			smile(hill(t, 0.2, 0.4, 1.2, 1.5))
			_hop_up(t - 1.32, 0.34, rig.leg * 0.30)
		"munch":
			# From her hand: the head goes out to it, the lips take it, and it chews with its eyes closed.
			var down := hill(t, 0.0, 0.5, 1.25, 1.8)
			if _offered.is_empty():
				reach_to(rig.mouth.y * 0.7)
			for k: int in [K.NECK, K.HEAD, K.PITCH, K.ELBOWS]:
				mix(k, _offered[k], down)
			mix(K.HEAD_YAW, 0.0, down)
			mix(K.NECK_YAW, 0.0, down)
			add(K.EARS, -0.12 * down)
			var chews := hill(t, 0.7, 0.95, long - 0.2, long)
			add(K.JAW, maxf(0.0, sin(t * 13.0)) * 0.20 * chews)
			add(K.HEAD_ROLL, sin(t * 6.5) * 0.05 * chews)
			smile(hill(t, 1.2, 1.5, long - 0.2, long))
		"petted":
			# Her hand goes over its forehead (stroked: 0 at the brow, 1 behind the ears): it pushes its head into it.
			var near := hill(t, 0.0, 0.5, long - 0.5, long)
			if not _offered.is_empty():
				for k: int in [K.NECK, K.HEAD, K.PITCH, K.ELBOWS]:
					mix(k, _offered[k], near)
			mix(K.HEAD_YAW, 0.0, near)
			mix(K.NECK_YAW, 0.0, near)
			mix(K.HEAD_ROLL, sin(t * 2.2) * 0.10 * _act_side, near)
			add(K.HEAD, 0.13 * stroke_press * (1.0 - stroked * 0.5))
			add(K.HIP_Z, -rig.leg * 0.05 * stroke_press)
			add(K.EARS, 0.55 * stroke_press * smoothstep(0.25, 0.8, stroked))
			add(K.TAIL_UP, 0.25 * near)
			smile(hill(t, 0.55, 0.85, long - 0.35, long))
		"jump":
			_jump_over(t)
		"leap":
			_hop_up(t, 0.42, rig.leg * 0.8)
			_hop_up(t - 0.50, 0.36, rig.leg * 0.5)
			smile(hill(t, 0.1, 0.25, long - 0.2, long))
		"pronk":
			# All four feet at once, with stiff legs.
			_hop_up(t, 0.44, rig.leg * 0.85)
			_hop_up(t - 0.55, 0.40, rig.leg * 0.6)
			add(K.TAIL_UP, 1.1 * e)
			add(K.HEAD_ROLL, sin(t * 7.0) * 0.12 * e)
			smile(hill(t, 0.1, 0.3, long - 0.2, long))
		"nuzzle":
			# The head comes down to her and rubs.
			add(K.NECK, -0.45 * e)
			add(K.HEAD, -0.10 * e)
			add(K.HEAD_ROLL, sin(t * 6.0) * 0.22 * e)
			add(K.HEAD_YAW, sin(t * 6.0 + 0.8) * 0.14 * e)
			add(K.SPLAY, 0.18 * e)
			add(K.TAIL_UP, 0.6 * e)
			smile(e)
		"bliss":
			add(K.HEAD, 0.20 * e + sin(t * 2.4) * 0.03 * e)
			add(K.NECK, 0.12 * e)
			add(K.SPLAY, sin(t * 21.0) * 0.10 * hill(t, 0.3, 0.5, 1.0, 1.4))
			smile(e)
		"roll":
			_roll_over(t, long)
		"dance":
			add(K.HIP_X, sin(t * 12.0) * rig.leg * 0.10 * e)
			add(K.ROLL, sin(t * 12.0) * 0.14 * e)
			add(K.YAW, cos(t * 12.0) * 0.12 * e)
			add(K.HEAD_ROLL, -sin(t * 12.0) * 0.16 * e)
			for k in 4:
				var up := maxf(0.0, sin(t * 12.0 + (0.0 if k in [0, 2] else PI))) * e
				_feet[k].y = maxf(_feet[k].y, up * rig.leg * 0.18)
			smile(e)


## Over a fence: the chest goes up first, the front legs fold under it, the hind legs push, trail and fold in their turn.
func _jump_over(t: float) -> void:
	var land := hill(t, _jump_long - 0.04, _jump_long + 0.05, _jump_long + 0.08, _jump_long + 0.22)
	add(K.HIP_Y, -rig.leg * 0.13 * land)
	add(K.NECK, 0.10 * land)
	if t >= _jump_long:
		return
	var s := t / _jump_long
	var up := 4.0 * s * (1.0 - s)
	add(K.LIFT, _jump_high * up)
	add(K.PITCH, cos(s * PI) * 0.42 * smoothstep(0.0, 0.16, s) * (1.0 - smoothstep(0.90, 1.0, s) * 0.6))
	add(K.BOW, 0.30 * sin(s * PI))
	add(K.NECK, -0.38 * sin(s * PI) + 0.10)
	add(K.HEAD, -0.10 * sin(s * PI))
	add(K.TAIL_UP, 0.45 * sin(s * PI))
	var full := smoothstep(0.0, 0.10, s) * (1.0 - smoothstep(0.90, 1.0, s))
	Poses.hold(rig, _now, _places, _turns)
	for k in 4:
		var first := K.FEET + k * Poses.EACH
		var leg: Array[int] = rig.legs[k]
		var from := rig.parents[leg[0]]
		var root := _places[from] + _turns[from] * rig.offsets[leg[0]]
		var tuck := hill(s, 0.02, 0.26, 0.60, 0.92) if k < 2 else hill(s, 0.20, 0.55, 0.78, 0.97)
		var at := root + Vector3(rig.soles[k].x - rig.rest[leg[0]].x, -rig.reach[k] * lerpf(0.97, 0.60 if k < 2 else 0.70, tuck), 0.0)
		at.z += rig.leg * (lerpf(-0.34, -0.30, tuck) if k < 2 else lerpf(lerpf(0.55, -0.20, smoothstep(0.6, 1.0, s)), 0.42, tuck))
		put(k, at, full)
		add(first + 3, -1.5 * tuck * (1.0 if k < 2 else 0.8))
		if k < 2:
			add(first + 4, -1.45 * tuck)


## Down on its side and over on its back, the belly toward her, and there it wriggles with its paws in the air.
func _roll_over(t: float, long: float) -> void:
	if t < 0.03 and critter.watching:
		_act_side = 1.0 if to_local(critter.watch_point).x > 0.0 else -1.0
	var low := hill(t, 0.0, 0.35, long - 0.45, long)
	var over := smoothstep(0.22, 0.78, t) * (1.0 - smoothstep(long - 0.95, long - 0.30, t))
	over += 0.07 * sin(clampf((t - 0.62) / 0.4, 0.0, 1.0) * PI)
	var wriggle := hill(t, 0.85, 1.1, long - 1.25, long - 0.9)
	mix(K.HIP_Y, rig.under_hips * (0.95 + 0.10 * sin(over * PI)), low)
	mix(K.PITCH, 0.0, low)
	mix(K.BOW, 0.30, low)
	add(K.HIP_X, -rig.under_hips * 0.9 * over * _act_side)
	add(K.ROLL, (2.35 * over + sin(t * 11.0) * 0.10 * wriggle) * _act_side)
	add(K.CURL, sin(t * 11.0 + 1.0) * 0.26 * wriggle)
	mix(K.NECK, -0.12, over)
	mix(K.NECK_YAW, 0.30 * _act_side, over)
	mix(K.HEAD, 0.02, over)
	mix(K.HEAD_YAW, 0.50 * _act_side, over)
	mix(K.HEAD_ROLL, (1.75 + sin(t * 5.5) * 0.16) * _act_side, over)
	add(K.JAW, 0.26 * wriggle)
	smile(hill(t, 0.7, 1.0, long - 0.7, long - 0.3))
	Poses.hold(rig, _now, _places, _turns)
	for k in 4:
		var leg: Array[int] = rig.legs[k]
		var from := rig.parents[leg[0]]
		var root := _places[from] + _turns[from] * rig.offsets[leg[0]]
		var ahead := k < 2
		var paddle := sin(t * 9.0 + k * 1.9) * wriggle
		var hang := Vector3(rig.soles[k].x * 0.25, -rig.reach[k] * (0.72 + 0.10 * paddle), rig.reach[k] * ((-0.22 if ahead else 0.10) + 0.16 * paddle))
		put(k, root + _turns[from] * hang, smoothstep(0.15, 0.55, over))
		var first := K.FEET + k * Poses.EACH
		add(first + 3, (-0.9 if ahead else -0.3) * over)


## One jump on the spot that takes `long` seconds from the crouch to the landing, `high` metres.
func _hop_up(t: float, long: float, high: float) -> void:
	if t < -0.12 or t > long + 0.20:
		return
	var crouch := hill(t, -0.12, 0.0, 0.0, 0.07) + hill(t, long - 0.03, long + 0.05, long + 0.07, long + 0.20)
	add(K.HIP_Y, -rig.leg * 0.18 * crouch)
	add(K.BOW, 0.18 * crouch)
	if t > 0.0 and t < long:
		var s := t / long
		var up := 4.0 * s * (1.0 - s)
		add(K.LIFT, high * up)
		add(K.PITCH, cos(s * PI) * 0.20)
		add(K.EARS, (0.5 - s) * 0.5)
		for k in 4:
			var hang := sin(s * PI)
			put(k, _feet[k] + Vector3(0.0, high * up * (0.96 if k < 2 else 0.90), (-0.10 if k < 2 else 0.16) * rig.leg * hang), 1.0)
			add(K.FEET + k * Poses.EACH + 3, -0.6 * hang)


## A hind foot behind the ear, very quickly.
func _scratch(t: float, long: float) -> void:
	var up := hill(t, 0.0, 0.45, long - 0.4, long)
	var k := 3 if _act_side > 0.0 else 2
	if _pose != "sit":
		mix_pose("sit", up * 0.95)
		put_feet("sit", up, [0, 1, 5 - k])
	add(K.ROLL, 0.16 * _act_side * up)
	mix(K.HEAD_YAW, -0.55 * _act_side, up)
	mix(K.HEAD_ROLL, -0.42 * _act_side, up)
	mix(K.HEAD, -0.12, up)
	mix(K.LID, 0.30, up)
	mix(K.LID_LOW, -0.10, up)
	var quick := sin(t * 32.0) * hill(t, 0.35, 0.5, long - 0.5, long - 0.3)
	add(K.HEAD_ROLL, quick * 0.05)
	put(k, face_point(Vector3(0.95 * _act_side * _face_wide(), -0.10 + quick * 0.28, 0.95)), up)
	var first := K.FEET + k * Poses.EACH
	mix(first + 3, -0.9, up)
	mix(first + 5, 0.0, up)


func _face_wide() -> float:
	return 1.0


## A place on the head, in heads: x to its right, y up, z back from its middle. As it is held in this picture.
func face_point(at: Vector3) -> Vector3:
	Poses.hold(rig, _now, _places, _turns)
	var big := (rig.top - rig.rest[rig.head]).length()
	var middle := Vector3(0.0, (rig.top.y + rig.mouth.y) * 0.5, rig.top.z) - rig.rest[rig.head]
	return _places[rig.head] + _turns[rig.head] * (middle + at * big * 0.62) - Vector3(0.0, _now[K.LIFT], 0.0)


# ------------------------------------------------------------ bending the bones

func _bend(delta: float) -> void:
	Poses.hold(rig, _now, _places, _turns)
	bones.rotation.y = _now[K.SPIN]
	for bone in _frames:
		var from := rig.parents[bone]
		if from < 0:
			bones.set_bone_pose_position(bone, _places[bone])
			bones.set_bone_pose_rotation(bone, _turns[bone].get_rotation_quaternion())
		else:
			bones.set_bone_pose_rotation(bone, (_turns[from].transposed() * _turns[bone]).get_rotation_quaternion())
	# The flanks: wider when it sits on them, and the breath.
	var wide := 1.0 + _now[K.SPREAD]
	var deep := 1.0 + _now[K.BREATH]
	bones.set_bone_pose_scale(rig.back[1], Vector3(wide * deep, deep, 1.0))
	if rig.back.size() > 2:
		bones.set_bone_pose_scale(rig.back[2], Vector3(1.0 / (wide * deep), 1.0 / deep, 1.0))
	if rig.jaw >= 0:
		bones.set_bone_pose_rotation(rig.jaw, Quaternion(Vector3.RIGHT, -_now[K.JAW]))
	for k in 4:
		var first := K.FEET + k * Poses.EACH
		var at := _feet[k] + Vector3(_now[first], _now[first + 1], _now[first + 2]) - rig.soles[k]
		at = at.lerp(_own_places[k], _own_feet[k])
		at.y += _now[K.LIFT] * (1.0 - _own_feet[k])
		var fold := _folded[k] * (1.0 - _own_feet[k])
		_leg(k, at, _now[first + 3] - fold * (1.0 if k < 2 else 0.8), _now[first + 4] - (fold * 1.15 if k < 2 else 0.0), _now[first + 5])
	_move_ears(delta)
	_move_tail(delta)
	if not _hair.is_empty():
		_move_mane(delta)
	if _seat != null:
		_move_seat()
	_show_face()


## The two stiff parts a leg is reckoned as: the upper arm and all below it, or (hind) the thigh together with
## the heel bone, which turn alike, and the shin.
func _parts(k: int, fold: float) -> Array[Vector3]:
	var leg: Array[int] = rig.legs[k]
	var upper := rig.offsets[leg[1]]
	var lower := rig.offsets[leg[2]]
	if leg[3] >= 0:
		var last := Basis(Vector3.RIGHT, fold) * rig.offsets[leg[3]]
		if k < 2:
			lower += last
		else:
			upper += last
	return [upper, lower]


static func _angle(v: Vector3) -> float:
	return atan2(v.z, v.y)


## Turns two stiff parts about x so that together they reach `to` (in their own plane). Gives back both angles.
static func _reach(upper: Vector3, lower: Vector3, to: Vector2, bends: float) -> Vector2:
	var a := Vector2(upper.y, upper.z).length()
	var c := Vector2(lower.y, lower.z).length()
	var far := clampf(to.length(), absf(a - c) + 0.002, (a + c) * 0.9995)
	var line := atan2(to.y, to.x)
	var first := line + acos(clampf((a * a + far * far - c * c) / (2.0 * a * far), -1.0, 1.0)) * bends
	var end := Vector2(cos(line), sin(line)) * far - Vector2(cos(first), sin(first)) * a
	return Vector2(first - _angle(upper), atan2(end.y, end.x) - _angle(lower))


## Brings foot `k` to `at` (its sole, seen from the animal).
func _leg(k: int, at: Vector3, tip: float, fold: float, flat: float) -> void:
	var leg: Array[int] = rig.legs[k]
	var from := rig.parents[leg[0]]
	var frame := _turns[from]
	var root := _places[from] + frame * rig.offsets[leg[0]]
	var toed := leg[3] >= 0
	var last := leg[3] if toed else leg[2]
	var rises := rig.rest[last] - rig.soles[k]
	if not toed:
		# A leg stretched far behind rolls over its toes.
		var far := (at + rises - root).length() / (rig.reach[k] - rises.y)
		tip -= clampf((far - 0.95) * 6.0, 0.0, 0.9) if at.z > root.z else 0.0
	# (On its back the paws point where the legs do, and no heel can go into the ground.)
	var tipped := absf(_now[K.ROLL]) > 1.15
	var heading := frame.get_euler().y
	var paw := Basis.from_euler(Vector3(tip, heading, 0.0)) if not tipped else frame * Basis(Vector3.RIGHT, tip)
	var goal := at + paw * rises
	var parts := _parts(k, fold)
	var side := -1.0 if k % 2 == 0 else 1.0
	var out: float = _now[K.ELBOWS if k < 2 else K.KNEES] * side * (-1.0 if k < 2 else 1.0)
	var bends: float = _bends[k][0]

	var turn := _limb(k, frame.transposed() * (goal - root), parts[0], parts[1], bends, out)
	var upper: Basis = frame * turn[0]
	var lower: Basis = frame * turn[1]
	var hand: Basis
	if not toed:
		hand = paw
	elif k < 2:
		hand = lower * Basis(Vector3.RIGHT, fold)
	else:
		# The heel must not go into the ground, and lies on it when the animal sits.
		var bone := rig.offsets[leg[3]]
		hand = upper * Basis(Vector3.RIGHT, fold)
		var heel := goal - hand * bone
		var floor_y := at.y + rig.pads[k] * 0.75
		if not tipped and (flat > 0.0 or heel.y < floor_y):
			var level := goal + Vector3(0.0, floor_y - goal.y, sqrt(maxf(bone.length_squared() - pow(floor_y - goal.y, 2.0), 0.0))).rotated(Vector3.UP, heading)
			heel = heel.lerp(level, flat)
			heel.y = maxf(heel.y, floor_y)
			heel = goal + (heel - goal).normalized() * bone.length()
			hand = Basis(Quaternion(bone.normalized(), (goal - heel).normalized()))
			turn = _limb(k, frame.transposed() * (heel - root), rig.offsets[leg[1]], rig.offsets[leg[2]], bends, out)
			upper = frame * turn[0]
			lower = frame * turn[1]
	bones.set_bone_pose_rotation(leg[0], turn[0].get_rotation_quaternion())
	bones.set_bone_pose_rotation(leg[1], (upper.transposed() * lower).get_rotation_quaternion())
	bones.set_bone_pose_rotation(leg[2], (lower.transposed() * hand).get_rotation_quaternion())
	if toed:
		bones.set_bone_pose_rotation(leg[3], (hand.transposed() * paw).get_rotation_quaternion())


## Both long parts of a leg, turned so that they reach `to`; seen from the bone they hang on.
func _limb(k: int, to: Vector3, upper: Vector3, lower: Vector3, bends: float, out: float) -> Array[Basis]:
	if to.y > 0.0:
		# An arm held up, higher than its shoulder: bent straight ahead first, and then turned the shortest way there.
		var ahead := Vector2(to.y, to.z).normalized() * to.length()
		var both := _reach(upper, lower, ahead, bends)
		var aside := Basis(Quaternion(Vector3(0.0, ahead.x, ahead.y).normalized(), to.normalized()))
		return [aside * Basis(Vector3.RIGHT, both.x), aside * Basis(Vector3.RIGHT, both.y)]
	var roll := atan2(to.x, maxf(-to.y, to.length() * 0.3))
	var whole := upper + lower
	roll -= atan2(whole.x, -whole.y)
	var down := -sqrt(to.x * to.x + to.y * to.y) if to.y < 0.0 else to.y
	var angles := _reach(upper, lower, Vector2(down, to.z), bends)
	var lean := Basis(Vector3.BACK, roll)
	if absf(out) > 0.001:
		lean = Basis(to.normalized(), out) * lean
	return [lean * Basis(Vector3.RIGHT, angles.x), lean * Basis(Vector3.RIGHT, angles.y)]


## Ears: laid back, hanging out, twitching, and swinging after the head.
func _move_ears(delta: float) -> void:
	if rig.ears.is_empty():
		return
	# Where the head is, felt through two soft springs: the root of the ear and its tip.
	var high := _places[rig.head].y
	if delta <= 0.0 or absf(_lag[0] - high) > rig.leg * 2.0:
		_lag[0] = high
		_lag[1] = 0.0
		_lag[2] = high
		_lag[3] = 0.0
	var part := minf(delta, 0.05) * 0.5
	for i in 2:
		_lag[1] += ((high - _lag[0]) * 420.0 - _lag[1] * 22.0) * part
		_lag[0] += _lag[1] * part
		_lag[3] += ((_lag[0] - _lag[2]) * 300.0 - _lag[3] * 15.0) * part
		_lag[2] += _lag[3] * part
	var loose: float = float(n["ears"]) / rig.leg
	var late := clampf((high - _lag[0]) * loose * 1.6, -0.6, 0.8)
	var later := clampf((_lag[0] - _lag[2]) * loose * 2.2, -0.7, 0.9)
	var back := _now[K.EARS] + late
	for i in rig.ears.size():
		var side := -1.0 if i == 0 else 1.0
		var flick := sin(_twitch[i] * TAU) * 0.28
		# (Turned outward a little; laid right back they part.)
		var aside := maxf(_now[K.EARS] - 0.5, 0.0) * 1.3 - _now[K.EARS] * 0.5
		bones.set_bone_pose_rotation(rig.ears[i], Quaternion.from_euler(Vector3(back + flick, aside * side, (-_now[K.SPLAY] - flick * 0.3) * side)))
	for i in rig.tips.size():
		var side := -1.0 if i == 0 else 1.0
		bones.set_bone_pose_rotation(rig.tips[i], Quaternion.from_euler(Vector3(_now[K.EARS] * 0.6 + later + sin(_twitch[i] * TAU) * 0.2, 0.0, -_now[K.SPLAY] * 0.7 * side)))


## The mane: it hangs down whichever way the neck is held, flies up a little when the body falls, streams back in a
## run and swings after the head.
func _move_mane(delta: float) -> void:
	var high := _places[rig.head].y
	var tipped := _now[K.HEAD_ROLL] + _now[K.ROLL] * 0.6
	if delta <= 0.0 or absf(_hair_lag[0] - high) > rig.leg * 2.0:
		_hair_lag[0] = high
		_hair_lag[1] = 0.0
		_hair_lag[2] = tipped
		_hair_lag[3] = 0.0
	var part := minf(delta, 0.05) * 0.5
	for i in 2:
		_hair_lag[1] += ((high - _hair_lag[0]) * 260.0 - _hair_lag[1] * 13.0) * part
		_hair_lag[0] += _hair_lag[1] * part
		_hair_lag[3] += ((tipped - _hair_lag[2]) * 240.0 - _hair_lag[3] * 11.0) * part
		_hair_lag[2] += _hair_lag[3] * part
	_hair_lag[4] = lerpf(_hair_lag[4], clampf(_speed / 8.0, 0.0, 1.0) * _swing, 1.0 - exp(-5.0 * delta))
	var flies := clampf((_hair_lag[0] - high) / rig.leg, -0.10, 0.22)
	var swings := clampf(_hair_lag[2] - tipped, -0.7, 0.7)
	var wind := _hair_lag[4]
	for hair: Array in _hair:
		var bone: int = hair[0]
		var on: int = hair[1]
		var ripple := sin(_time * (3.0 + wind * 9.0) - float(hair[2]) * 5.0) * (0.02 + 0.10 * wind)
		var neck := _turns[on].get_euler().x
		if hair[3]:
			bones.set_bone_pose_rotation(bone, Quaternion.from_euler(Vector3(maxf(flies, 0.0) * 2.2 + wind * 0.25 + maxf(ripple, 0.0) * 0.8, 0.0, swings * 0.9)))
			continue
		var hangs := -clampf(neck, -1.4, 0.6) * 0.55
		bones.set_bone_pose_rotation(bone, Quaternion.from_euler(Vector3(hangs - wind * 0.55 + ripple, ripple * 0.6, swings * 0.8)))
		bones.set_bone_pose_position(bone, rig.offsets[bone] + Vector3(0.0, maxf(flies, 0.0) * rig.leg * 0.28, 0.0))


## The tail: each joint goes on from the one before, and follows it a little later.
func _move_tail(delta: float) -> void:
	if rig.tail.is_empty():
		return
	var own: Array = n["tail"]
	var glad := smoothstep(0.0, 0.5, _glad)
	var asleep := 0.0 if _pose != "sleep" else 1.0
	var first := Vector2(sin(_time * float(own[1])) * float(own[0]) * (1.0 - asleep) + sin(_time * 15.0) * float(own[2]) * glad - _turning * 0.10 * _swing,
			-_wave_of(G.UP) * _swing * 1.2 - _now[K.LIFT] / rig.leg * 0.6)
	var soon := 1.0 - exp(-13.0 / float(n["loose"]) * delta) if delta > 0.0 else 1.0
	var from := rig.parents[rig.tail[0]]
	var before := _turns[from]
	var up := _now[K.TAIL_UP] - before.get_euler().x * 0.5
	var heading := before.get_euler().y + _now[K.TAIL_YAW]
	var at := _places[from] + before * rig.offsets[rig.tail[0]]
	var many := rig.tail.size()
	for i in many:
		_wave[i] = _wave[i].lerp(first if i == 0 else _wave[i - 1], soon)
		if i > 0:
			up += _now[K.TAIL_BEND]
			heading += _now[K.TAIL_TURN]
		heading += _wave[i].x * (0.5 if i == 0 else 0.8)
		var lean := -up - _wave[i].y * (0.3 + 0.25 * i)
		# It lies on the ground rather than going into it.
		var piece := rig.offsets[rig.tail[i + 1]] if i < many - 1 else rig.offsets[rig.tail[i]]
		var long := piece.length()
		var room := clampf((rig.fat[i + 1] * 0.92 + _now[K.LIFT] - at.y) / long, -1.0, 1.0)
		var falls := atan2(piece.y, piece.z)
		if sin(falls - lean) < room:
			lean = falls - asin(room)
		var turn := Basis.from_euler(Vector3(lean, heading, 0.0))
		bones.set_bone_pose_rotation(rig.tail[i], (before.transposed() * turn).get_rotation_quaternion())
		at += turn * piece
		before = turn


func _show_face() -> void:
	var face := Vector4(_now[K.LID], _now[K.LID_LOW], _now[K.GAZE_X], _now[K.GAZE_Y])
	if not face.is_equal_approx(_told):
		_told = face
		_paint.set_shader_parameter(&"face", face)
