extends Node3D
## A cat that walks on four legs. Its body is in cat_shape.gd, its fur in
## cat_coat.gd and the ways it can hold itself in cat_poses.gd; this moves it.
## It sets its paws down one after another and keeps each where it stands until
## it lifts it again, sits down, makes itself into a loaf, curls up to sleep,
## washes itself, turns its head to look at someone, blinks, and can say a word
## in a speech bubble. It faces -Z and its paws stand on this node's position.
##
## This is only the cat's body. Where it goes and when it sits is decided by
## whoever owns it (see wander_cats.gd), which sets `pace`, `spin`, `sitting`,
## `watching` and `watch_point` while the game runs and calls say() to make it speak.
## `pace` is how fast the cat is moving, whichever way: it finds out itself if
## it is backing away from someone.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Critter := preload("res://scripts/critter.gd")
const Voices := preload("res://scripts/voices.gd")
const Shape := preload("res://scripts/cat_shape.gd")
const Coat := preload("res://scripts/cat_coat.gd")
const Poses := preload("res://scripts/cat_poses.gd")
const Gear := preload("res://scripts/cat_gear.gd")

const Bone := Shape.Bone
const K := Poses.K

## How long sitting down or standing up takes, in seconds.
const SIT_TIME := 0.5
## Nearer than this to the camera a cat moves in every picture, in metres.
const NEAR := 11.0
## How far the head can turn to either side, in radians.
const HEAD_TURN := 1.25

## When each paw lifts, as a part of one whole step: in a walk one after the
## other (hind left, front left, hind right, front right), in a trot two and two.
## The order here is front left, front right, hind left, hind right.
const WALK_BEATS := [0.75, 0.25, 1.0, 0.5]
const TROT_BEATS := [0.5, 0.0, 1.0, 0.5]

## The speech bubble: the size of its letters and of the cream edge round them
## (in font dots), and how big one font dot is. The bubble keeps the same size
## on the screen however far away the camera is, so it can always be read.
const BUBBLE_LETTERS := 64
const BUBBLE_EDGE := 48
const BUBBLE_DOT := 0.0012

# ---- The cat. Set these before adding it to the world. ----

## Which build it has: "cat", "slim", "round", "fluffy" or "kitten" (cat_shape.gd).
var build := "cat"
## What it wears, by name (cat_gear.gd), or "".
var gear := ""

# The coat. Each is a [lit, shade] colour pair from pal.gd. Leave one empty to use `fur`.

var fur: Array = Pal.GINGER
## Underside, chest and muzzle.
var belly: Array = Pal.CREAM
## The four paws, and how far up the legs they reach (0 to 1).
var socks: Array = []
var sock_height := 0.0
## The end of the tail, and how much of the tail it is.
var tail_tip: Array = []
var tip_length := 0.3
var ears: Array = []
## Bands across the back and round the legs, and an M on the forehead.
var stripes: Array = []
## True makes the stripes round spots along the back instead.
var freckles := false
## Big blotches, one colour pair for each (up to three).
var patches: Array = []
## A dark face.
var mask: Array = []
## How far up the sides the colour of the belly comes (0 to 1), and how wide
## its stripe up between the eyes is.
var bib := 0.0
var blaze := 0.0
## The colour of its eyes, as a pair. Empty: one that suits the fur.
var eyes: Array = []
## True gives golden eyes that shine in the dark (and show up on dark fur).
var eyes_shine := false
## 0: wide awake, 1: can hardly keep its eyes open.
var sleepy := 0.0
## Whose voice it has when it says something (voices.gd).
var voice := "Kissa"
## True for a martian kitty: two feelers with glowing tips, in the colour `feeler_glow`.
var feelers := false
var feeler_glow := Color("ffe98a")

const COAT := ["fur", "belly", "socks", "sock_height", "tail_tip", "tip_length", "ears", "stripes", "freckles", "patches",
	"mask", "bib", "blaze", "eyes", "eyes_shine"]
## Everything that makes two cats look the same (for magic copies).
const LOOKS := COAT + ["build", "gear", "sleepy", "feelers", "feeler_glow"]

# ---- Set these while the game runs. ----

## How fast the cat is walking, in metres per second. The legs step to match.
var pace := 0.0
## How fast it is turning on the spot, in radians per second.
var spin := 0.0
var sitting := false
## How it rests while `sitting`: "sit", "loaf", "sleep", "wash" or "stretch".
var rest := "sit"
## True makes the cat turn its head toward `watch_point` (a point in the world).
var watching := false
var watch_point := Vector3.ZERO

var _made: Dictionary
var _poses: Dictionary
var _bones: Skeleton3D
var _skin: MeshInstance3D
## The paint of this one cat: its coat, and what its face is doing.
var _paint: ShaderMaterial
## Things that sit on the head hang from this: its middle is the middle of the head.
var _head: Node3D
var _seen: VisibleOnScreenNotifier3D
var _feelers: Array[Node3D] = []
var _bubble: Label3D
var _pop: Tween
var _leg := 1.0  # how long its legs are, against an ordinary cat
var _handed := 1.0  # which side its tail goes round

var _time := 0.0
var _sit := 0.0
var _resting := "sit"  # the pose it is in (or coming out of)
var _change := 1.0     # 0 to 1: how far it has come from _before to _resting
var _before: PackedFloat32Array
var _now: PackedFloat32Array
var _happy := 0.0
var _happy_left := 0.0
var _wiggle := 0.0
var _meow := 0.0
var _say_left := 0.0
var _gaze := Vector2.ZERO
var _gaze_left := 1.0
var _look := Vector2.ZERO   # how far the head is turned: sideways, up
var _shut := 0.0            # how far a blink has come
var _next_blink := 2.5
var _next_twitch := 3.0
var _twitch := [0.0, 0.0]
var _told_face := Vector4.ZERO
var _told_gaze := Vector2.ZERO
var _told_folded := 0.0
var _skipped := 3

# Walking.
var _was := Transform3D.IDENTITY
var _stride := 0.0          # where in its step it is, 0 to 1 and round again
var _swing := 0.0           # 0: standing still, 1: walking
var _speed := 0.0
var _turning := 0.0
var _paws: Array[Vector3] = []   # where each paw is now, beside the cat
var _lifted: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _in_air := [false, false, false, false]
var _folded := [0.0, 0.0, 0.0, 0.0]

# Where the bones are, seen from the cat, while they are being bent.
var _offsets: Array[Vector3] = []
var _turns: Array[Basis] = []
var _places: Array[Vector3] = []


func _ready() -> void:
	# Every cat starts at a different moment of its tail sway and its breathing.
	_time = randf() * 10.0
	_stride = randf()
	_handed = 1.0 if randf() < 0.5 else -1.0
	_next_blink = randf_range(1.0, 5.0)
	_next_twitch = randf_range(1.0, 6.0)

	_made = Shape.of(build)
	_poses = Poses.of(build, _made)
	_offsets = _made["offsets"]
	_bones = Shape.skeleton(build)
	add_child(_bones)
	_skin = _bones.get_node("Skin")
	var coat := {}
	for part: String in COAT:
		coat[part] = get(part)
	_paint = Coat.paint(coat, build, _made).duplicate()
	_skin.material_override = _paint
	_leg = _made["numbers"]["leg"]
	_turns.resize(_bones.get_bone_count())
	_places.resize(_bones.get_bone_count())
	for k in 4:
		_paws.append(_home(k))

	# What it wears on its head, and its feelers, go where the head goes.
	_head = hang_on(Bone.HEAD)
	_head.position += Vector3(_made["head_at"])
	_head.scale = Vector3.ONE * float(_made["numbers"]["head"])
	if feelers:
		_feelers = Critter.feelers(_head, Vector3(0.0, 0.080, -0.020), 0.22, Mat.pair(fur), feeler_glow)
	if gear != "":
		Gear.put_on(self, gear)

	_seen = VisibleOnScreenNotifier3D.new()
	_seen.aabb = AABB(Vector3(-0.5, 0.0, -0.6), Vector3(1.0, 1.0, 1.3))
	add_child(_seen)

	# The speech bubble: dark letters with a fat cream edge, always turned to the camera
	# and drawn over everything else, so that nothing can hide what the cat says.
	_bubble = Label3D.new()
	_bubble.font_size = BUBBLE_LETTERS
	_bubble.outline_size = BUBBLE_EDGE
	_bubble.pixel_size = BUBBLE_DOT
	_bubble.modulate = Pal.COFFEE
	_bubble.outline_modulate = Pal.LEMON
	_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bubble.fixed_size = true
	_bubble.no_depth_test = true
	_bubble.render_priority = 4
	_bubble.outline_render_priority = 3
	_bubble.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_bubble.extra_cull_margin = 3.0
	_bubble.visible = false
	add_child(_bubble)

	_resting = rest
	_sit = 1.0 if sitting else 0.0
	_now = (_poses[_resting if sitting else "stand"] as PackedFloat32Array).duplicate()
	_before = _now.duplicate()
	_was = global_transform
	_live(0.0)
	_bend()


## A node that follows one of the bones. What is put on it is placed as on the
## cat that stands still.
func hang_on(bone: int) -> Node3D:
	var holder := BoneAttachment3D.new()
	_bones.add_child(holder)
	holder.bone_idx = bone
	return Build.pivot(holder, -Vector3(_made["joints"][bone]))


## Shows `text` in a speech bubble above the cat for `seconds`, with a little
## lift of the head and a happy tail. Saying something new replaces the bubble.
func say(text: String, seconds := 1.8) -> void:
	var words := Voices.find(voice, text)
	var camera := get_viewport().get_camera_3d()
	if words != null and camera != null:
		# Each has its own voice, a little higher or lower than the others.
		Sfx.call_out(self, words, camera.global_position.distance_to(global_position), Voices.pitch(voice) * (0.92 + 0.04 * (get_instance_id() / 64 % 5)))
	_bubble.text = text
	_bubble.visible = true
	_say_left = seconds
	_meow = 1.0
	_happy_left = seconds + 1.0
	# The bubble pops up: it starts small and springs to full size.
	if _pop != null:
		_pop.kill()
	_bubble.scale = Vector3.ONE * 0.5
	_pop = create_tween()
	_pop.tween_property(_bubble, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Takes the speech bubble away at once.
func hush() -> void:
	_say_left = 0.0
	_bubble.visible = false


## True while the speech bubble is showing.
func is_speaking() -> bool:
	return _say_left > 0.0


## A quick happy wiggle of the whole body.
func wiggle() -> void:
	_wiggle = 1.0
	_happy_left = maxf(_happy_left, 1.6)


## How far the cat is up on its four legs: 1 when standing, 0 when sitting,
## and in between while it is getting up or settling down.
func how_upright() -> float:
	return 1.0 - smoothstep(0.0, 1.0, _sit)


func _process(delta: float) -> void:
	_time += delta
	_live(delta)
	if _say_left > 0.0:
		_say_left -= delta
		if _say_left <= 0.0:
			_bubble.visible = false
	# Nobody sees how a cat behind the camera holds itself, and far away every
	# second or fourth picture is enough.
	if not _seen.is_on_screen():
		return
	_skipped += 1
	var camera := get_viewport().get_camera_3d()
	var far := camera.global_position.distance_squared_to(global_position) if camera != null else 0.0
	if _skipped > (0 if far < NEAR * NEAR else (1 if far < NEAR * NEAR * 5.0 else 3)):
		_skipped = 0
		_bend()


# ------------------------------------------------------------ what it is doing

## Moves everything on by `delta` seconds, without touching the bones.
func _live(delta: float) -> void:
	_walk(delta)

	# Sitting down and standing up: `_sit` glides from 0 (standing) to 1 (resting).
	_sit = move_toward(_sit, 1.0 if sitting else 0.0, delta / SIT_TIME)
	if rest != _resting:
		if _sit <= 0.0:
			_change = 1.0
			_resting = rest
		elif sitting:
			# From one way of resting to another.
			_before = _now.duplicate()
			_change = 0.0
			_resting = rest
	_change = move_toward(_change, 1.0, delta / 0.9)
	var lying: PackedFloat32Array = _poses[_resting]
	if _change < 1.0:
		_blend(_before, lying, smoothstep(0.0, 1.0, _change))
		if not sitting:
			# It has to get up in the middle of that.
			_blend(_poses["stand"], _now, smoothstep(0.0, 1.0, _sit))
	elif _sit > 0.0:
		_blend(_poses["stand"], lying, smoothstep(0.0, 1.0, _sit))
	else:
		_blend(_poses["stand"], lying, 0.0)

	_wiggle = move_toward(_wiggle, 0.0, delta * 1.4)
	_meow = move_toward(_meow, 0.0, delta * 2.0)
	_happy_left -= delta
	_happy = move_toward(_happy, 1.0 if _happy_left > 0.0 else 0.0, delta * 3.5)

	_look_about(delta)

	# Now and then a blink, and a twitch of one ear.
	_next_blink -= delta
	if _next_blink <= 0.0:
		_next_blink = randf_range(2.0, 5.5)
		_shut = 1.0
	_shut = move_toward(_shut, 0.0, delta * 5.0)
	_next_twitch -= delta
	if _next_twitch <= 0.0:
		_next_twitch = randf_range(2.5, 6.0)
		_twitch[randi() % 2] = 1.0
	for i in 2:
		_twitch[i] = move_toward(_twitch[i], 0.0, delta * 4.0)


func _blend(a: PackedFloat32Array, b: PackedFloat32Array, k: float) -> void:
	for i in K.COUNT:
		_now[i] = lerpf(a[i], b[i], k)


## Turns the head toward whoever is being watched; otherwise it looks ahead
## while walking and gazes about while resting.
func _look_about(delta: float) -> void:
	var want := Vector2.ZERO
	var asleep := sitting and rest == "sleep"
	if watching and not asleep:
		var to := to_local(watch_point) - _places[Bone.HEAD] - Vector3(0.0, 0.03, 0.0)
		want.x = clampf(atan2(-to.x, -to.z), -HEAD_TURN, HEAD_TURN)
		want.y = clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.35, 0.6)
	elif _speed < 0.1 and absf(_turning) < 0.3 and not asleep and _resting != "wash":
		_gaze_left -= delta
		if _gaze_left <= 0.0:
			_gaze_left = randf_range(1.2, 3.8)
			_gaze = Vector2(randf_range(-0.9, 0.9), randf_range(-0.15, 0.2))
		want = _gaze
	_look = _look.lerp(want, 1.0 - exp(-5.5 * delta))


# ------------------------------------------------------------ walking

## Where a paw stands when the cat just stands there. 0 and 1 are the front
## paws (left, right), 2 and 3 the hind ones.
func _home(k: int) -> Vector3:
	var at := K.HAND_LX + k * 4
	var pose: PackedFloat32Array = _poses["stand"]
	return Vector3(pose[at], 0.0, pose[at + 2])


## Steps. Each paw stays where it was set down while the cat moves on over it,
## and is then lifted and swung ahead to where it will be needed next.
func _walk(delta: float) -> void:
	var going := maxf(pace, 0.0)
	var walks := (going > 0.02 or absf(spin) > 0.05) and not sitting
	_speed = lerpf(_speed, going, 1.0 - exp(-9.0 * delta))
	_turning = lerpf(_turning, spin, 1.0 - exp(-9.0 * delta))
	_swing = move_toward(_swing, 1.0 if walks else 0.0, delta * 5.0)
	var now := global_transform
	if delta <= 0.0:
		_was = now
		return
	# How the ground has really moved under the cat since the last picture.
	var size := maxf(now.basis.get_scale().x, 0.001)
	var moved := now.affine_inverse() * _was
	_was = now
	if not walks:
		# Whatever it sits or stands on may be moving: a boat, a sled, a train.
		_settle_paws(delta)
		return
	var slid := Vector3(moved.origin.x, 0.0, moved.origin.z)
	var turned := atan2(moved.basis.z.x, moved.basis.z.z)
	if slid.length() * size > 0.4 or absf(turned) > 0.6:
		slid = Vector3(0.0, 0.0, going * delta / size)  # it was put somewhere else altogether
		turned = 0.0
	var ground := Transform3D(Basis(Vector3.UP, turned), slid)

	var way := slid.length() + absf(turned) * 0.13
	var speed := maxf(_speed / size, 0.05) / _leg
	var trot := smoothstep(0.65, 1.15, speed)
	var run := maxf(0.0, speed - 1.3)
	# The length of a whole step, and how much of it a paw stands.
	var length := (lerpf(0.19, 0.31, clampf(speed / 1.2, 0.0, 1.0)) + run * 0.13) * _leg
	var held := lerpf(0.66, 0.52, trot) - minf(run * 0.06, 0.14)
	var ahead := -slid.normalized() if slid.length() > 0.0001 else Vector3.ZERO
	var bend := -turned / maxf(way, 0.0001) * length * held * 0.5
	_stride = fposmod(_stride + way / length, 1.0)
	for k in 4:
		var t := fposmod(_stride + lerpf(WALK_BEATS[k], TROT_BEATS[k], trot), 1.0)
		if t < held:
			_in_air[k] = false
			_paws[k] = ground * Vector3(_paws[k].x, 0.0, _paws[k].z)
			_folded[k] = move_toward(_folded[k], 0.0, delta * 8.0)
			continue
		if not _in_air[k]:
			_in_air[k] = true
			_lifted[k] = Vector3(_paws[k].x, 0.0, _paws[k].z)
		_lifted[k] = ground * _lifted[k]
		var s := (t - held) / (1.0 - held)
		# It comes down as far ahead of its place as it will be behind it when lifted.
		var goal := _home(k).rotated(Vector3.UP, bend) + ahead * length * held * 0.5
		_paws[k] = _lifted[k].lerp(goal, smoothstep(0.0, 1.0, s))
		_paws[k].y = sin(PI * pow(s, 0.8)) * (0.030 + minf(run, 2.0) * 0.008) * _leg
		_folded[k] = sin(PI * minf(s * 1.25, 1.0)) * (0.9 + minf(run, 1.0) * 0.4)


## Standing still, the paws come home with a little step, one pair after the other.
func _settle_paws(delta: float) -> void:
	for k in 4:
		var to := _home(k) - _paws[k]
		to.y = 0.0
		var far := to.length()
		if far < 0.004 or _sit >= 1.0:
			_paws[k] = _home(k)
			_in_air[k] = false
		elif k == 0 or k == 3 or _swing < 0.4:
			_in_air[k] = true
			_paws[k] += to * minf(1.0, delta * 0.34 / maxf(far, 0.03))
			_paws[k].y = minf(far, 0.02) * 0.9
		_folded[k] = move_toward(_folded[k], 0.0, delta * 6.0)


# ------------------------------------------------------------ bending the bones

## Puts every bone where it belongs right now.
func _bend() -> void:
	var p := _now
	var sit := smoothstep(0.0, 1.0, _sit)
	var stand := 1.0 - sit
	var step := _stride * TAU
	var walk := _swing * stand
	var asleep := sit if _resting == "sleep" else 0.0
	var breath := sin(_time * lerpf(2.6, 1.5, asleep))

	# The back, from the hips to the chest. It sways a little from step to step.
	var sway := sin(_time * 22.0) * 0.12 * _wiggle
	var curl := p[K.CURL] * _handed
	_places[0] = Vector3(sin(step) * 0.004 * walk, p[K.HIP_Y] + (cos(step * 2.0) * 0.0035 * walk + breath * 0.0012 * stand) * _leg, p[K.HIP_Z])
	_turns[0] = Basis.from_euler(Vector3(p[K.HIP_PITCH], sin(step) * 0.07 * walk + sway - curl * 1.5, p[K.HIP_ROLL] * _handed + cos(step) * 0.035 * walk))
	_bones.set_bone_pose_position(0, _places[0])
	_bones.set_bone_pose_rotation(0, _turns[0].get_rotation_quaternion())
	for i: int in [1, 2, 3]:
		_turn(i, Basis.from_euler(Vector3(p[K.SPINE - 1 + i], curl - sin(step) * 0.045 * walk - sway * 0.6, 0.0)))
	# Sitting, a cat is pear-shaped: the flanks spread where the weight is.
	var pear := 1.0 + p[K.SPREAD]
	_bones.set_bone_pose_scale(Bone.SPINE, Vector3(pear, 1.0, 1.0))
	_bones.set_bone_pose_scale(Bone.WAIST, Vector3(lerpf(pear, 1.0, 0.45) / pear, 1.0, 1.0) * (1.0 + breath * lerpf(0.006, 0.020, sit)))
	_bones.set_bone_pose_scale(Bone.CHEST, Vector3(1.0 / lerpf(pear, 1.0, 0.45), 1.0, 1.0))

	# The head. It stays level however the body is tipped, and looks about.
	var calling := sin(minf(_meow, 1.0) * PI)
	var chest := _turns[Bone.CHEST].get_euler().y
	var washing := sit * _change if _resting == "wash" else 0.0
	var lick := maxf(0.0, sin(_time * 5.2)) * washing if fmod(_time, 6.5) < 5.0 else 0.0
	var looks := _look * (1.0 - washing * 0.9) * (1.0 - asleep)
	var side := p[K.HEAD_YAW] * _handed
	_turn_to(Bone.NECK, Basis.from_euler(Vector3(p[K.NECK] + looks.y * 0.3 + calling * 0.10 - lick * 0.10, chest + side * 0.5 + looks.x * 0.35, 0.0)))
	_turn_to(Bone.HEAD, Basis.from_euler(Vector3(p[K.HEAD] + looks.y * 0.75 + calling * 0.20 - lick * 0.22 + breath * 0.008,
			chest + side + looks.x, p[K.HEAD_ROLL] * _handed + sin(_time * 0.7) * 0.03 + sway * 0.5)))
	_bones.set_bone_pose_rotation(Bone.JAW, Quaternion(Vector3.RIGHT, -0.40 * calling - 0.12 * lick))

	# The legs. Lying down, the paws go where the pose says.
	for k in 4:
		var at := K.HAND_LX + k * 4
		var to := Vector3(p[at], p[at + 1], p[at + 2])
		if sit < 1.0:
			to = _paws[k] + (to - _home(k))
		if asleep > 0.0:
			# Curled up, the paws are tucked in wherever chest and hips have come to lie.
			var by := Bone.CHEST if k < 2 else Bone.HIPS
			var under := _places[by] + Basis(Vector3.UP, _turns[by].get_euler().y) * Vector3(0.026 if k % 2 else -0.026, 0.0, -0.070 if k < 2 else -0.045)
			to = to.lerp(Vector3(under.x, 0.0, under.z), asleep)
		if k == 0 and washing > 0.0:
			# The paw goes to the mouth.
			var mouth := _places[Bone.HEAD] + _turns[Bone.HEAD] * (Vector3(0.0, -0.034, -0.128) * _head.scale.x)
			to = to.lerp(mouth + Vector3(0.0, -0.016 + lick * 0.016, -0.004), washing)
		if k < 2:
			_arm(k, to, p[at + 3] - _folded[k] * stand, walk)
		else:
			_hind(k - 2, to, p[at + 3] - _folded[k] * 0.55 * stand, _folded[k] * 0.7 * stand)

	_wag(sit, stand, walk)
	_show_mood(calling, asleep, washing)
	for i in _feelers.size():
		_feelers[i].rotation.x = sin(_time * 2.6 + i * 0.9) * 0.14 + calling * 0.5
	_bubble.position = Vector3(0.0, _places[Bone.HEAD].y + (0.36 if feelers else 0.25) * _head.scale.x, _places[Bone.HEAD].z)


## Turns a bone by `turn` against the bone it grows from.
func _turn(bone: int, turn: Basis) -> void:
	var from: int = Shape.PARENTS[bone]
	_places[bone] = _places[from] + _turns[from] * _offsets[bone]
	_turns[bone] = _turns[from] * turn
	_bones.set_bone_pose_rotation(bone, turn.get_rotation_quaternion())


## Turns a bone so that it stands like `turn` seen from the cat, whatever the bones before it do.
func _turn_to(bone: int, turn: Basis) -> void:
	var from: int = Shape.PARENTS[bone]
	var before := _turns[from]
	_places[bone] = _places[from] + before * _offsets[bone]
	_turns[bone] = turn
	_bones.set_bone_pose_rotation(bone, (before.transposed() * turn).get_rotation_quaternion())


## A front leg: the elbow points back. `at` is where on the ground the paw is.
func _arm(k: int, at: Vector3, fold: float, walk: float) -> void:
	var first := Bone.ARM_L + k * 3
	var turned := Basis(Vector3.RIGHT, fold)
	# The shoulder blades rise in turn.
	var offset := _offsets[first] + Vector3(0.0, 0.007 * walk * (-0.6 if _in_air[k] else 1.0) * _leg, 0.0)
	_bones.set_bone_pose_position(first, offset)
	_limb(first, offset, at + turned * Vector3(0.0, 0.034, 0.0), -1.0)
	_turn_to(first + 2, turned)


## A hind leg: the knee points forward and the heel back.
func _hind(k: int, at: Vector3, lift: float, toes: float) -> void:
	var first := Bone.THIGH_L + k * 4
	var turned := Basis(Vector3.RIGHT, lift)
	_limb(first, _offsets[first], at + Vector3(0.0, 0.015, 0.0) - turned * _offsets[first + 3], 1.0)
	_turn_to(first + 2, turned)
	_turn_to(first + 3, Basis(Vector3.RIGHT, -toes))


## Bends the two long bones of a leg so that its end comes to `goal`.
func _limb(first: int, offset: Vector3, goal: Vector3, bends: float) -> void:
	var from: int = Shape.PARENTS[first]
	var root := _places[from] + _turns[from] * offset
	var to := _turns[from].transposed() * (goal - root)
	var upper := _offsets[first + 1]
	var lower := _offsets[first + 2]
	var a := upper.length()
	var c := lower.length()
	var roll := atan2(to.x, maxf(-to.y, 0.03))
	var flat := Vector2(to.z, -sqrt(to.x * to.x + to.y * to.y) if to.y < 0.0 else to.y)
	var far := clampf(flat.length(), absf(a - c) + 0.004, (a + c) * 0.998)
	# Angles are counted from straight down, forward is plus.
	var line := atan2(-flat.x, -flat.y)
	var knee := acos(clampf((a * a + far * far - c * c) / (2.0 * a * far), -1.0, 1.0))
	var up_angle := line + knee * bends
	var joint := Vector2(-sin(up_angle), -cos(up_angle)) * a
	var end := Vector2(-sin(line), -cos(line)) * far
	var low_angle := atan2(joint.x - end.x, joint.y - end.y)
	var up_turn := up_angle - atan2(-upper.z, -upper.y)
	var low_turn := low_angle - atan2(-lower.z, -lower.y)
	var turn := Basis(Vector3.BACK, roll) * Basis(Vector3.RIGHT, up_turn)
	_places[first] = root
	_turns[first] = _turns[from] * turn
	_bones.set_bone_pose_rotation(first, turn.get_rotation_quaternion())
	_turn(first + 1, Basis(Vector3.RIGHT, low_turn - up_turn))


## The tail: each bone goes on from the one before, so it makes one soft curve.
func _wag(sit: float, stand: float, walk: float) -> void:
	var p := _now
	var happy := _happy * stand
	var up := lerpf(p[K.TAIL_UP] + 0.75 * walk, 1.30, happy)
	var bend := lerpf(p[K.TAIL_BEND] - 0.06 * walk, 0.02, happy)
	var hook := lerpf(p[K.TAIL_HOOK], 0.42, happy)
	var lazy := lerpf(0.10, 0.02, sit)
	var count := Shape.TAIL_BONES
	var heading := p[K.TAIL_YAW] * _handed
	for i in count:
		var sway := sin(_time * 1.7 - i * 0.55) * lazy * (0.6 if i == 0 else 1.0)
		sway = lerpf(sway, sin(_time * 15.0 - i * 0.8) * 0.035, happy)
		if i >= count - 2:
			# When it rests, only the tip moves now and then.
			sway += sin(_time * 2.1 - i * 0.7) * 0.16 * sit * maxf(0.0, sin(_time * 0.37))
		sway -= _turning * 0.035 * stand
		heading += sway
		if i > 0:
			heading += p[K.TAIL_TURN] * _handed
			up += bend + (hook if i >= count - 2 else 0.0)
		_turn_to(Bone.TAIL + i, Basis.from_euler(Vector3(-up, heading, 0.0)))


## The face and the ears.
func _show_mood(calling: float, asleep: float, washing: float) -> void:
	var p := _now
	var open := minf(p[K.LID], lerpf(1.0, 0.40, sleepy))
	var low := maxf(p[K.LID_LOW], lerpf(-1.0, -0.72, sleepy))
	# Happy eyes close upward, sleeping ones downward.
	var bliss := maxf(smoothstep(0.35, 0.8, _wiggle), washing) * (1.0 - asleep)
	open = lerpf(open, 0.46, bliss)
	low = lerpf(low, 0.44, bliss)
	var shut := sin(minf(_shut * 1.2, 1.0) * PI) * (1.0 - asleep) * (1.0 - bliss)
	open = lerpf(open, -0.52, shut)
	low = lerpf(low, -0.58, shut)
	var face := Vector4(open, low, 0.35 * float(watching) + 0.4 * calling + 0.4 * sleepy, calling if calling > 0.05 else 0.0)
	var gaze := Vector2(clampf(-_look.x * 0.5, -1.0, 1.0), clampf(_look.y, -1.0, 1.0)) * (1.0 - asleep)
	if not face.is_equal_approx(_told_face):
		_told_face = face
		_paint.set_shader_parameter(&"face", face)
	var folded := smoothstep(0.5, 1.0, _sit) if _resting != "stretch" else 0.0
	if not is_equal_approx(folded, _told_folded):
		_told_folded = folded
		_paint.set_shader_parameter(&"folded", folded)
	if not gaze.is_equal_approx(_told_gaze):
		_told_gaze = gaze
		_paint.set_shader_parameter(&"gaze", gaze)
	var back := p[K.EARS] + 0.35 * calling
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var flick := sin(_twitch[i] * TAU) * 0.30
		_bones.set_bone_pose_rotation(Bone.EAR_L + i, Quaternion.from_euler(Vector3(back * 0.6 + flick, -back * 0.5 * side, (flick * 0.3 - back * 0.5) * side)))
