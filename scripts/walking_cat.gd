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
##
## A cat can also use its paws. `work = "sweep"` makes it get up on its hind legs with
## a broom; "" ends it. The works are in cat_works/ (see all.gd there for the list), and
## busy_cat.gd puts a whole cat with its work, its words and its place into the world.
## For things of your own there are reach(), hold() and carry().

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Critter := preload("res://scripts/critter.gd")
const Voices := preload("res://scripts/voices.gd")
const Shape := preload("res://scripts/cat_shape.gd")
const Coat := preload("res://scripts/cat_coat.gd")
const Poses := preload("res://scripts/cat_poses.gd")
const Gear := preload("res://scripts/cat_gear.gd")
const Works := preload("res://scripts/cat_works/all.gd")
const Work := preload("res://scripts/cat_works/work.gd")

const Bone := Shape.Bone
const K := Poses.K

## How long sitting down or standing up takes, in seconds.
const SIT_TIME := 0.5
## Nearer than this to the camera a cat moves in every picture, in metres.
const NEAR := 11.0
## How far the head can turn to either side, in radians.
const HEAD_TURN := 1.25
## The front paws, for reach() and hold().
const LEFT := 0
const RIGHT := 1
const BOTH := 2
## How fast a paw can turn, in radians per second.
const WRIST := 26.0
## How long a paw takes from where it rests to where it is needed, and back.
const FREE_TIME := 0.38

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

## What it does with its paws: one of the works in cat_works/all.gd, or "" for nothing.
## It gets up (or stays on its seat), takes its tool and goes on until this is changed.
var work := "":
	set(what):
		if what != work:
			work = what
			if is_node_ready():
				_take_up(what)
## Where it works: "" on the ground, "chair" on a bench or a chair (it stands on the seat,
## where it will sit), "back" on its back (a deck chair, a hammock, hay). Not every work can
## be done on every seat: then it stays on the ground.
var seat := ""
## How steep what it leans back on is, for "back": 0 lies flat, 1 is as upright as a deck chair.
var slope := 0.0:
	set(how):
		slope = how
		if is_node_ready():
			_poses["back"] = Poses.leaning(_poses, slope)
## The colours of its tool, for example {"mug": Pal.DENIM}. Set it before `work`.
var tool_colors := {}
## What it throws: "ball", "stick" or "stone".
var tool_kind := "ball"
## Where the pot it stirs in has the middle of its soup, seen from the cat, if there is one
## already: then it only brings a ladle. ZERO: it brings its own pot.
var tool_place := Vector3.ZERO
## Called when something it throws leaves its paw. While this is set it waits after each throw.
var on_throw := Callable()
## Music: seconds from one beat to the next. 0: the cat plays a tune of its own.
var beat := 0.0
## Called on each note, stroke or drum beat of a cat that makes music: func(which: int).
var on_beat := Callable()

## While somebody strokes it (stroking.gd): how much it gives itself to that (0 to 1), where the
## hand is (0 on its head, 1 at the root of its tail) and how much it presses.
var stroked := 0.0
var stroke_at := 0.0
## On which side of the cat the one who strokes it is: 1 is its right.
var stroke_side := 1.0
var stroke_press := 0.0
var _bliss := 0.0
## Its bones move also when nobody sees it (for tests).
var always := false
## In the middle of a jump: 1 (cat_way.gd).
var leaping := 0.0

# The bone of what hangs from its neck (cat_gear.gd): which one it is, how it hangs and swings.
var _hang := -1
var _hang_at := 0.0
var _hang_speed := 0.0

var _made: Dictionary
var _poses: Dictionary
var _bones: Skeleton3D
var _skin: MeshInstance3D
## The paint of this one cat: its coat, and what its face is doing.
var _paint: ShaderMaterial
## Things that sit on the head hang from this: its middle is the middle of the head.
var _head: Node3D
var _seen: VisibleOnScreenNotifier3D
var _close := true               # on the screen and near the camera
var _waited := 0.0               # seconds since _live() was last called
var _turn_of := randi() % 3      # so that not all of them have their turn in the same picture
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

# Paws that are used as hands.
var _doing: Work
var _leaving: Array[Work] = []   # those whose tools are just being put away
var _heed := 0.0                 # how much more it minds who it looks at than its work
var _free := [0.0, 0.0, 0.0, 0.0]        # how far each paw has come from its place in the pose to its goal
var _used_for := [0.0, 0.0, 0.0, 0.0]    # how long the goal still holds, in seconds
var _goal: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY, Transform3D.IDENTITY, Transform3D.IDENTITY]
var _bow: Array[Vector3] = [Vector3.BACK, Vector3.BACK, Vector3.FORWARD, Vector3.FORWARD]  # where the elbow or the knee points
var _heel := [1.0, 1.0]          # how flat the hind feet lie
var _rests := {}                 # how the long bones of the legs lie when it just stands
var _tail_low := 0.02
var _long := [1.0, 1.0]          # how far the arms are drawn out to reach something
var _hand_turns: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var _since_bend := 1.0           # seconds since the bones were last moved
var _held := {}                  # paw -> what it holds
var _in_mouth: Node3D
var _in_mouth_how := Transform3D.IDENTITY


func _ready() -> void:
	# Every cat starts at a different moment of its tail sway and its breathing.
	_time = randf() * 10.0
	_stride = randf()
	_handed = 1.0 if randf() < 0.5 else -1.0
	_next_blink = randf_range(1.0, 5.0)
	_next_twitch = randf_range(1.0, 6.0)

	_made = Shape.of(build)
	_poses = Poses.of(build, _made).duplicate()
	_poses["back"] = Poses.leaning(_poses, slope)
	_offsets = (_made["offsets"] as Array[Vector3]).duplicate()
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
	for first: int in [Bone.ARM_L, Bone.ARM_R, Bone.THIGH_L, Bone.THIGH_R]:
		for i: int in [first, first + 1]:
			var along := _offsets[i + 1].normalized()
			_rests[i] = Basis(Vector3.RIGHT, along, Vector3.RIGHT.cross(along)).transposed()
	_tail_low = lerpf(0.0215 * float(_made["numbers"]["brush"]), 0.036, _made["numbers"]["fluff"])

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
	# (Long words go on two or three rows.)
	_bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble.width = BUBBLE_LETTERS * 10.0
	_bubble.line_spacing = -BUBBLE_LETTERS * 0.12
	_bubble.extra_cull_margin = 3.0
	_bubble.visible = false
	add_child(_bubble)

	_resting = rest
	_sit = 1.0 if sitting else 0.0
	_now = (_poses[_resting if sitting else "stand"] as PackedFloat32Array).duplicate()
	_before = _now.duplicate()
	_was = global_transform
	if work != "":
		_take_up(work, true)
	_live(0.0)
	_bend()
	if work != "":
		_bend()  # now that the shoulders are where they belong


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
	if words == null and voice != "Kissa":  # (what any cat may say)
		words = Voices.find("Kissa", text)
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
	if stroked > 0.0 or _bliss > 0.0:
		_bliss = move_toward(_bliss, stroke_press * stroked, delta * 3.2)
	_time += delta
	# In a browser a cat that is far away or out of sight does its things every third picture only.
	_waited += delta
	_turn_of += 1
	if not Controls.light or _close or always or stroked > 0.0 or _turn_of % 3 == 0:
		_live(_waited)
		_waited = 0.0
	if _say_left > 0.0:
		_say_left -= delta
		if _say_left <= 0.0:
			_bubble.visible = false
	# Nobody sees how a cat behind the camera holds itself, and far away every
	# second or fourth picture is enough.
	if not _seen.is_on_screen() and not always and stroked <= 0.0:
		_close = false
		return
	_skipped += 1
	var camera := get_viewport().get_camera_3d()
	var far := camera.global_position.distance_squared_to(global_position) if camera != null else 0.0
	_close = far < NEAR * NEAR
	if _skipped > (0 if far < NEAR * NEAR else (1 if far < NEAR * NEAR * 5.0 else 3)):
		_skipped = 0
		_bend()


# ------------------------------------------------------------ what it is doing

## Moves everything on by `delta` seconds, without touching the bones.
func _live(delta: float) -> void:
	_since_bend += delta
	_walk(delta)
	if _doing != null:
		_doing.live(delta)
	_mind_paws(delta)

	# Sitting down and standing up: `_sit` glides from 0 (standing) to 1 (resting).
	var settled := _is_settled()
	var wanted := _doing.pose if _doing != null else rest
	_sit = move_toward(_sit, 1.0 if settled else 0.0, delta / SIT_TIME)
	if wanted != _resting:
		if _sit <= 0.0:
			_change = 1.0
			_resting = wanted
		elif settled:
			# From one way of resting to another.
			_before = _now.duplicate()
			_change = 0.0
			_resting = wanted
	_change = move_toward(_change, 1.0, delta / 0.9)
	var lying: PackedFloat32Array = _poses[_resting]
	if _change < 1.0:
		_blend(_before, lying, smoothstep(0.0, 1.0, _change))
		if not settled:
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
	var asleep := sitting and rest == "sleep" and _doing == null
	if watching and not asleep:
		var to := to_local(watch_point) - _places[Bone.HEAD] - Vector3(0.0, 0.03, 0.0)
		want.x = clampf(atan2(-to.x, -to.z), -HEAD_TURN, HEAD_TURN)
		want.y = clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.35, 0.6)
	elif _speed < 0.1 and absf(_turning) < 0.3 and not asleep and _resting != "wash" and (_doing == null or _doing.gazes):
		_gaze_left -= delta
		if _gaze_left <= 0.0:
			_gaze_left = randf_range(1.2, 3.8)
			_gaze = Vector2(randf_range(-0.9, 0.9), randf_range(-0.15, 0.2))
		want = _gaze
	_look = _look.lerp(want, 1.0 - exp(-5.5 * delta))


# ------------------------------------------------------------ using its paws

## Stops working for `seconds`: it holds its tool still and has time for somebody.
func pause(seconds: float) -> void:
	if _doing != null:
		_doing.pause(seconds)


## Says hello with a paw, slowly, whatever it is doing: a cat at work keeps its tool in the other
## paw and goes on afterwards.
func greet(seconds := 2.6) -> void:
	if _doing != null:
		_doing.hello(seconds)
	elif work == "":
		work = "wave"
		_doing.once(seconds)


## Throws `thing` (a node of yours that it takes into its paw) so that it comes to `to`, a place in
## the world, after `seconds` in the air. Then `done` is called, and the thing is yours again.
func throw_to(to: Vector3, thing: Node3D, seconds := 0.9, done := Callable()) -> void:
	if work != "throw":
		work = "throw"
	_doing.aims.append([to, thing, seconds, done])


## Its head comes up, its tail too, and its mouth opens for a small word: it is glad to be asked.
func glad() -> void:
	_meow = 1.0
	_happy_left = maxf(_happy_left, 3.0)


## A place on the cat's fur where a hand strokes it, in the world: y points away from the fur.
## 0 is on the crown, 0.35 between the shoulders, 1 at the root of the tail, more is up the tail.
func back_spot(s: float) -> Transform3D:
	var line: Array = _ridge()
	s = maxf(s, 0.0)
	var i := 0
	while i < line.size() - 2 and s > float(line[i + 1][0]):
		i += 1
	var a: Array = line[i]
	var b: Array = line[i + 1]
	var k := clampf((s - float(a[0])) / (float(b[0]) - float(a[0])), 0.0, 1.0)
	var at := (_places[a[1]] + _turns[a[1]] * (a[2] as Vector3)).lerp(_places[b[1]] + _turns[b[1]] * (b[2] as Vector3), k)
	var up := _turns[a[1]].y.lerp(_turns[b[1]].y, k).normalized()
	return global_transform * Transform3D(Basis(Vector3.RIGHT, up, Vector3.RIGHT.cross(up)).orthonormalized(), at)


## The line along the top of the cat, from the crown to the end of the tail: how far along it,
## which bone it moves with, and where it is on that bone. Measured once from the skin of each build.
func _ridge() -> Array:
	if _made.has("ridge"):
		return _made["ridge"]
	var joints: Array = _made["joints"]
	var skin: PackedVector3Array = (_made["mesh"] as Mesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var line := [[0.0, Bone.HEAD, Vector3(_made["head_at"]) - Vector3(joints[Bone.HEAD]) + Vector3(0.0, 0.094, 0.006) * _head.scale.x]]
	for part: Array in [[0.18, Bone.NECK, 0.012], [0.36, Bone.CHEST, 0.0], [0.53, Bone.WAIST, 0.0], [0.69, Bone.SPINE, 0.0], [0.85, Bone.HIPS, 0.0], [1.0, Bone.TAIL, -0.006]]:
		var joint: Vector3 = joints[part[1]]
		var z: float = joint.z + float(part[2])
		var top := joint.y
		for at in skin:
			if absf(at.x) < 0.030 and absf(at.z - z) < 0.016 and at.y < joint.y + 0.13:
				top = maxf(top, at.y)
		line.append([part[0], part[1], Vector3(0.0, top - joint.y, float(part[2]))])
	for i in range(2, Shape.TAIL_BONES):
		line.append([1.0 + 0.075 * i, Bone.TAIL + i, Vector3(0.0, 0.016 * float(_made["numbers"]["brush"]), 0.0)])
	_made["ridge"] = line
	return line


## How it holds itself under the hand that strokes it: the head pushes up into it, the back rises
## in a wave that goes along with it, and then the rump, with the tail straight up.
func _enjoy(from: PackedFloat32Array) -> PackedFloat32Array:
	var p := from.duplicate()
	var much := smoothstep(0.0, 1.0, stroked)
	var press := stroke_press * much
	var head := press * (1.0 - smoothstep(0.12, 0.36, stroke_at))
	p[K.NECK] += 0.16 * head
	p[K.HEAD] += 0.12 * much + 0.28 * head
	p[K.FACE_TIP] += (0.12 * much + 0.16 * head) * stroke_side
	p[K.FACE_X] -= 0.10 * much * stroke_side
	var hump := press * smoothstep(0.16, 0.42, stroke_at) * (1.0 - smoothstep(0.74, 1.0, stroke_at))
	p[K.HIP_Y] += 0.016 * hump * _leg
	p[K.HIP_PITCH] += 0.34 * hump
	p[K.SPINE] += 0.08 * hump
	p[K.WAIST] -= 0.30 * hump
	p[K.CHEST] -= 0.32 * hump
	p[K.NECK] += 0.16 * hump
	var rump := press * smoothstep(0.62, 0.95, stroke_at)
	p[K.HIP_Y] += 0.026 * rump * _leg
	p[K.HIP_PITCH] -= 0.24 * rump
	p[K.CHEST] += 0.18 * rump
	# It walks under the hand, a little to and fro, and leans against her.
	p[K.HIP_Z] -= 0.024 * smoothstep(0.1, 1.0, stroke_at) * press
	p[K.HIP_X] += 0.010 * much * stroke_side
	p[K.TAIL_UP] = lerpf(p[K.TAIL_UP], 1.12 + 0.34 * rump, much)
	p[K.TAIL_BEND] = lerpf(p[K.TAIL_BEND], 0.05 - 0.04 * rump, much)
	p[K.TAIL_HOOK] = lerpf(p[K.TAIL_HOOK], 0.36, much)
	p[K.TAIL_YAW] *= 1.0 - much
	p[K.TAIL_TURN] *= 1.0 - much
	# Its eyes close for as long as the hand is on it, and open a little when it is gone.
	var shut := much * smoothstep(0.05, 0.75, _bliss)
	p[K.LID] = lerpf(p[K.LID], 0.46, shut)
	p[K.LID_LOW] = lerpf(p[K.LID_LOW], 0.44, shut)
	p[K.EARS] += 0.22 * head
	return p


## Lets a front paw (LEFT or RIGHT) go to `where` in the world, with its sole toward `palm`
## (a direction in the world; it presses down if none is told). Call it in every frame for as
## long as the paw is wanted there: when the calls end, the paw goes back by itself.
func reach(paw: int, where: Vector3, palm := Vector3.ZERO) -> void:
	var at := to_local(where)
	var sole := (global_basis.inverse() * palm).normalized() if palm != Vector3.ZERO else Vector3.DOWN
	var from := _places[Bone.ARM_L + paw * 3]
	var fingers := at - from
	fingers = (fingers - sole * fingers.dot(sole))
	if fingers.length_squared() < 0.0004:
		fingers = Vector3.UP if absf(sole.y) < 0.8 else Vector3.FORWARD
	put_paw(paw, at, fingers, sole, Vector3.ZERO, 1.0)
	_used_for[paw] = 0.15


## Lets the cat hold `thing` in its LEFT or its RIGHT paw, or between BOTH. It stands there as it
## was made, upright and with its -z away from the cat; the place where it is held is its own middle.
## `how` moves, turns and scales it. A cat that does nothing else sits up and shows it (work "hold").
## What was held before is freed; hold(null) lets go.
func hold(thing: Node3D, paw := BOTH, how := Transform3D.IDENTITY) -> void:
	for which: int in _held.keys():
		if thing == null or which == paw or which == BOTH or paw == BOTH:
			var old: Node3D = _held[which][0]
			_held.erase(which)
			if is_instance_valid(old):
				old.queue_free()
	if thing != null:
		if thing.get_parent() != null:
			thing.get_parent().remove_child(thing)
		add_child(thing)
		_held[paw] = [thing, how, _size_of(thing, how)]
	if not _held.is_empty() and work == "":
		work = "hold"
	elif _held.is_empty() and work == "hold":
		work = ""


## How much room a thing takes, seen from where it is held.
func _size_of(thing: Node3D, how: Transform3D) -> AABB:
	var all := AABB()
	for one: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false) + ([thing] if thing is MeshInstance3D else []):
		if one.mesh != null:
			var at := Transform3D.IDENTITY
			var up: Node = one
			while up != thing and up is Node3D:
				at = (up as Node3D).transform * at
				up = up.get_parent()
			var box := (how * at) * one.mesh.get_aabb()
			all = box if all.size == Vector3.ZERO else all.merge(box)
	return all


## Lets the cat carry `thing` in its mouth: a basket by its handle, a letter, a fish that lies across.
## Its own middle comes between the teeth and the rest hangs down from it, with its -z ahead. `how`
## moves, turns and scales it. carry(null) puts it away.
func carry(thing: Node3D, how := Transform3D.IDENTITY) -> void:
	if _in_mouth != null:
		_in_mouth.queue_free()
		_in_mouth = null
	if thing == null:
		return
	if thing.get_parent() != null:
		thing.get_parent().remove_child(thing)
	add_child(thing)
	_in_mouth = thing
	_in_mouth_how = how


## Puts a front paw at `where`. All places and directions are seen from the cat: `fingers` is
## where its toes point, `palm` where its sole looks, `elbow` which way the elbow goes (out and
## down if none is told). `deep`: 0: `where` is the middle of the paw, as for something it
## holds; 1: it is the middle of the sole, as for something it leans on.
func put_paw(k: int, where: Vector3, fingers: Vector3, palm: Vector3, elbow := Vector3.ZERO, deep := 0.0) -> void:
	var z := -fingers.normalized()
	var x := (-palm).cross(z)
	x = x.normalized() if x.length_squared() > 0.000001 else Vector3.RIGHT
	var turned := Basis(x, z.cross(x), z)
	_goal[k] = Transform3D(turned, where - turned * Vector3(0.0, lerpf(-0.016, -0.034, deep), -0.014))
	if elbow == Vector3.ZERO:
		var chest := _turns[Bone.CHEST]
		elbow = chest * Vector3(-0.8 if k == 0 else 0.8, 0.35, 0.8)
	_bow[k] = elbow


## The same for a hind paw: `where` is under its toes, `knee` which way the knee goes, and
## `flat` how the foot is bent: 1 lies flat from the toes to the heel, 0 stands on its toes.
func put_foot(k: int, where: Vector3, toes: Vector3, sole: Vector3, knee: Vector3, flat := 1.0) -> void:
	var z := -toes.normalized()
	var x := (-sole).cross(z).normalized()
	_goal[2 + k] = Transform3D(Basis(x, z.cross(x), z), where)
	_bow[2 + k] = knee
	_heel[k] = flat


## The breast, seen from the cat: the origin is between its shoulders, y goes up along its
## back and -z is where its belly looks, however it sits, stands or lies.
func breast() -> Transform3D:
	var chest := _turns[Bone.CHEST]
	var shoulder := _offsets[Bone.ARM_L]
	return Transform3D(Basis(chest.x, -chest.z, chest.y), _places[Bone.CHEST] + chest * Vector3(0.0, shoulder.y, shoulder.z))


## The head, seen from the cat: the origin is its middle, -z is where its nose points.
func skull() -> Transform3D:
	return Transform3D(_turns[Bone.HEAD], _places[Bone.HEAD] + _turns[Bone.HEAD] * (Vector3(_made["head_at"]) - Vector3(_made["joints"][Bone.HEAD])))


## Where the middle of a front paw is now, seen from the cat, and how it is turned.
func paw_now(k: int) -> Transform3D:
	var hand := Bone.HAND_L + k * 3
	return Transform3D(_turns[hand], _places[hand] + _turns[hand] * Vector3(0.0, -0.016, -0.014))


func _is_settled() -> bool:
	return sitting or _doing != null


## Takes up another work, or none. `at_once`: it has been at it for long already.
func _take_up(what: String, at_once := false) -> void:
	if _doing != null:
		_leaving.append(_doing)
		_doing.leave()
		_doing = null
	if what == "":
		return
	_doing = Works.make(what)
	if _doing == null:
		push_error("no cat knows how to do '%s'" % what)
		return
	_doing.start(self, at_once)
	if at_once:
		_resting = _doing.pose
		_sit = 1.0
		_change = 1.0
		_now = (_poses[_resting] as PackedFloat32Array).duplicate()
		for k in 4:
			_free[k] = 1.0 if _doing.uses[k] else 0.0


## How far the paws have come from their place in the pose to where they are used.
func _mind_paws(delta: float) -> void:
	for k in 4:
		_used_for[k] = maxf(_used_for[k] - delta, 0.0)
		var used: bool = _used_for[k] > 0.0 or (_doing != null and _doing.uses[k])
		_free[k] = move_toward(_free[k], 1.0 if used else 0.0, delta / FREE_TIME)
	_heed = move_toward(_heed, 1.0 if watching and _doing != null else 0.0, delta * 2.6)


## What it holds and what it carries goes along with the paws and the mouth.
func _bring_things() -> void:
	for which: int in _held:
		var thing: Node3D = _held[which][0]
		var at := Transform3D.IDENTITY
		if which == BOTH:
			# Between the paws: x goes from the left one to the right one.
			var left := paw_now(0)
			var right := paw_now(1)
			var x := (right.origin - left.origin).normalized()
			var z := left.basis.z + right.basis.z
			z = (z - x * z.dot(x)).normalized()
			at = Transform3D(Basis(x, z.cross(x), z), (left.origin + right.origin) * 0.5)
		else:
			# In the hollow of the paw, whose toes go round it: its handle lies across the toes.
			var paw := paw_now(which)
			var up := paw.basis.x * (1.0 if which == 1 else -1.0)
			at = Transform3D(Basis(up.cross(paw.basis.y), up, paw.basis.y), paw * Vector3(0.0, -0.020, 0.0))
		thing.transform = at.orthonormalized() * (_held[which][1] as Transform3D)
	if _in_mouth != null:
		var head := skull()
		var big := _head.scale.x
		# It swings a little with each step.
		var swing := sin(_stride * TAU * 2.0) * 0.10 * _swing + sin(_time * 1.3) * 0.02
		_in_mouth.transform = Transform3D(Basis.from_euler(Vector3(swing, head.basis.get_euler().y, sin(_stride * TAU) * 0.08 * _swing)), head * (Vector3(0.0, -0.050, -0.106) * big)) * _in_mouth_how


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
	var walks := (going > 0.02 or absf(spin) > 0.05) and not _is_settled()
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
	if _doing != null:
		_doing.body(_now)
	var p := _now
	if stroked > 0.0:
		p = _enjoy(p)
	if leaping > 0.0:
		# Stretched out over the jump: the front paws ahead and the hind ones behind.
		p = p.duplicate()
		for k in 4:
			p[K.HAND_LZ + k * 4] += (-0.055 if k < 2 else 0.075) * leaping
			p[K.HAND_LY + k * 4] += (0.050 if k < 2 else 0.030) * leaping
			p[K.HAND_LT + k * 4] -= (0.5 if k < 2 else 0.9) * leaping
		p[K.TAIL_UP] += 0.35 * leaping
	var sit := smoothstep(0.0, 1.0, _sit)
	var stand := 1.0 - sit
	var step := _stride * TAU
	var walk := _swing * stand
	var asleep := sit if _resting == "sleep" else 0.0
	var breath := sin(_time * lerpf(2.6, 1.5, asleep))

	# The back, from the hips to the chest. It sways a little from step to step.
	var sway := sin(_time * 22.0) * 0.12 * _wiggle
	var curl := p[K.CURL] * _handed
	var spun := Basis(Vector3.UP, -p[K.TURN])
	_places[0] = spun * Vector3(sin(step) * 0.004 * walk + p[K.HIP_X], p[K.HIP_Y] + (cos(step * 2.0) * 0.0035 * walk + breath * 0.0012 * stand) * _leg, p[K.HIP_Z])
	_turns[0] = Basis.from_euler(Vector3(p[K.HIP_PITCH], sin(step) * 0.07 * walk + sway - curl * 1.5 - p[K.HIP_TURN] - p[K.TURN], p[K.HIP_ROLL] * _handed + cos(step) * 0.035 * walk))
	_bones.set_bone_pose_position(0, _places[0])
	_bones.set_bone_pose_rotation(0, _turns[0].get_rotation_quaternion())
	var long := 1.0 - p[K.SQUASH]
	for i: int in [1, 2, 3]:
		var turn := Basis.from_euler(Vector3(p[K.SPINE - 1 + i], curl - sin(step) * 0.045 * walk - sway * 0.6 - p[K.LEAN] / 3.0, p[K.TWIST] / 3.0))
		_places[i] = _places[i - 1] + _turns[i - 1] * _offsets[i] * (long if i > 1 else 1.0)
		_turns[i] = _turns[i - 1] * turn
		_bones.set_bone_pose_rotation(i, turn.get_rotation_quaternion())
	# Sitting, a cat is pear-shaped: the flanks spread where the weight is.
	var pear := 1.0 + p[K.SPREAD]
	var full := 1.0 + p[K.BELLY]
	var over := 1.0 + p[K.BELLY] * 0.45
	_bones.set_bone_pose_scale(Bone.SPINE, Vector3(pear, full, long))
	_bones.set_bone_pose_scale(Bone.WAIST, Vector3(lerpf(pear, 1.0, 0.45) / pear, over / full, 1.0) * (1.0 + breath * lerpf(0.006, 0.020, sit)))
	_bones.set_bone_pose_scale(Bone.CHEST, Vector3(1.0 / lerpf(pear, 1.0, 0.45), 1.0 / over, 1.0 / long))
	var ruff := 1.0 + p[K.RUFF]
	_bones.set_bone_pose_scale(Bone.NECK, Vector3(ruff, 1.0, ruff))
	_bones.set_bone_pose_scale(Bone.HEAD, Vector3(1.0 / ruff, 1.0, 1.0 / ruff))

	# The head. It stays level however the body is tipped, and looks about.
	var calling := sin(minf(_meow, 1.0) * PI)
	var chest := _heading()
	var washing := sit * _change if _resting == "wash" else 0.0
	var lick := maxf(0.0, sin(_time * 5.2)) * washing if fmod(_time, 6.5) < 5.0 else 0.0
	var looks := _look * (1.0 - washing * 0.9) * (1.0 - asleep)
	var own := 1.0 - smoothstep(0.0, 1.0, _heed)  # how much its head still follows its work
	chest *= own
	var side := p[K.HEAD_YAW] * _handed - p[K.FACE_X] * own
	var tip := p[K.HEAD_ROLL] * _handed - p[K.FACE_TIP]
	_turn_to(Bone.NECK, Basis.from_euler(Vector3(p[K.NECK] + looks.y * 0.3 + calling * 0.10 - lick * 0.10, chest + side * 0.5 + looks.x * 0.35, -p[K.FACE_TIP] * 0.35)))
	_turn_to(Bone.HEAD, Basis.from_euler(Vector3(p[K.HEAD] * own + looks.y * 0.75 + calling * 0.20 - lick * 0.22 + breath * 0.008,
			chest + side + looks.x, tip + sin(_time * 0.7) * 0.03 + sway * 0.5)))
	_bones.set_bone_pose_rotation(Bone.JAW, Quaternion(Vector3.RIGHT, -0.40 * maxf(calling, p[K.MOUTH]) - 0.12 * lick))
	if _doing != null:
		_doing.paws()

	# The legs. Lying down, the paws go where the pose says.
	for k in 4:
		var at := K.HAND_LX + k * 4
		var to := spun * Vector3(p[at], p[at + 1], p[at + 2])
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
		var free := smoothstep(0.0, 1.0, _free[k])
		if k < 2 and free > 0.0:
			_free_arm(k, to, p[at + 3] - _folded[k] * stand, free)
		elif k < 2:
			if _long[k] != 1.0:
				_draw_out(k, 1.0)
			_arm(k, to, p[at + 3] - _folded[k] * stand, walk)
		elif free > 0.0 or p[K.KNEES] != 0.0 or p[K.FEET_OUT] != 0.0 or p[K.TOES] != 0.0 or p[K.TURN] != 0.0:
			_free_hind(k - 2, to, p[at + 3] - _folded[k] * 0.55 * stand, p[K.TOES] - _folded[k] * 0.7 * stand, free)
		else:
			_hind(k - 2, to, p[at + 3] - _folded[k] * 0.55 * stand, _folded[k] * 0.7 * stand)

	if not _held.is_empty() or _in_mouth != null:
		_bring_things()
	_since_bend = 0.0
	_wag(p, sit, stand, walk)
	_show_mood(p, calling, asleep, washing)
	for i in _feelers.size():
		_feelers[i].rotation.x = sin(_time * 2.6 + i * 0.9) * 0.14 + calling * 0.5
	if _hang >= 0:
		Gear.swing(self, get_process_delta_time(), walk, ruff)
	_bubble.position = Vector3(0.0, _places[Bone.HEAD].y + (0.36 if feelers else 0.25) * _head.scale.x, _places[Bone.HEAD].z)


## Which way the chest looks, also when it is straight up or lies on its back.
func _heading() -> float:
	var p := _now
	var up := p[K.HIP_PITCH] + p[K.SPINE] + p[K.WAIST] + p[K.CHEST]
	var chest := _turns[Bone.CHEST]
	var back := chest.z * cos(up) + chest.y * sin(up)
	return atan2(back.x, back.z)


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
	_hand_turns[k] = turned.get_rotation_quaternion()


## A hind leg: the knee points forward and the heel back.
func _hind(k: int, at: Vector3, lift: float, toes: float) -> void:
	var first := Bone.THIGH_L + k * 4
	var turned := Basis(Vector3.RIGHT, lift)
	_limb(first, _offsets[first], at + Vector3(0.0, 0.015, 0.0) - turned * _offsets[first + 3], 1.0)
	_turn_to(first + 2, turned)
	_turn_to(first + 3, Basis(Vector3.RIGHT, -toes))


## A front leg that is used as an arm. `free`: 0 as _arm() would have it, 1 where `_goal` says.
func _free_arm(k: int, at: Vector3, fold: float, free: float) -> void:
	var first := Bone.ARM_L + k * 3
	var body := _turns[Bone.CHEST]
	var root := _places[Bone.CHEST] + body * _offsets[first]
	var goal := _goal[k].origin
	var turned := _goal[k].basis
	var way := (goal - root).normalized()
	var axis := (_bow[k] - way * _bow[k].dot(way)).cross(way).normalized()
	if free < 1.0:
		var resting := Basis(Vector3.RIGHT, fold)
		var from := at + resting * Vector3(0.0, 0.034, 0.0)
		var to := body.transposed() * (from - root)
		var roll := atan2(to.x, maxf(-to.y, 0.03))
		axis = (body * Vector3(cos(roll), sin(roll), 0.0)).lerp(axis, free)
		turned = Basis(resting.get_rotation_quaternion().slerp(turned.get_rotation_quaternion(), free))
		goal = from.lerp(goal, free)
	# No wrist turns quicker than this, whatever a work thinks of.
	var hand := turned.get_rotation_quaternion()
	var far := _hand_turns[k].angle_to(hand)
	if far > WRIST * _since_bend and _since_bend < 0.2 and _since_bend > 0.0:
		hand = _hand_turns[k].slerp(hand, WRIST * _since_bend / far)
		turned = Basis(hand)
	_hand_turns[k] = hand
	# What it holds must not slip out of the paws of a cat with short legs: they are drawn out
	# a little, as a cat's do that reaches for something.
	var arm := (_made["offsets"][first + 1] as Vector3).length() + (_made["offsets"][first + 2] as Vector3).length()
	_draw_out(k, clampf((root.distance_to(goal) - 0.020 * free * _leg) / (arm * 0.985), 1.0, 1.75))
	_bend_to(first, root, goal, axis, -1.0, 0.020 * free * _leg)
	# The forearm turns along with the paw, or the wrist would be wrung like a cloth.
	var fore := _turns[first + 1]
	var along := _offsets[first + 2].normalized()
	var wring := (fore.transposed() * turned).get_rotation_quaternion()
	var twist := wrapf(2.0 * atan2(wring.x * along.x + wring.y * along.y + wring.z * along.z, wring.w), -PI, PI)
	_turn_to(first + 1, fore * Basis(along, twist * 0.5))
	_turn_to(first + 2, turned)


## Makes the two bones of an arm so much longer.
func _draw_out(k: int, long: float) -> void:
	if is_equal_approx(long, _long[k]):
		return
	_long[k] = long
	for i: int in [Bone.FOREARM_L + k * 3, Bone.HAND_L + k * 3]:
		_offsets[i] = (_made["offsets"][i] as Vector3) * long
		_bones.set_bone_pose_position(i, _offsets[i])


## A hind leg with its knee and toes turned out (sitting up, standing), or free as an arm.
func _free_hind(k: int, at: Vector3, lift: float, toes: float, free: float) -> void:
	var p := _now
	var first := Bone.THIGH_L + k * 4
	var side := -1.0 if k == 0 else 1.0
	var foot := Basis(Vector3.UP, -side * p[K.FEET_OUT] - p[K.TURN])
	var turned := foot * Basis(Vector3.RIGHT, lift)
	var root := _places[0] + _turns[0] * _offsets[first]
	var goal := at + Vector3(0.0, 0.015, 0.0) - turned * _offsets[first + 3]
	var to := _turns[0].transposed() * (goal - root)
	var roll := atan2(to.x, maxf(-to.y, 0.03))
	var axis := _turns[0] * Vector3(cos(roll), sin(roll), 0.0)
	foot = foot * Basis(Vector3.RIGHT, toes)
	if p[K.KNEES] != 0.0:
		var way := (goal - root).normalized()
		var knee := axis.cross(way)
		var out := Basis(Vector3.UP, -p[K.TURN]) * Vector3(side, 0.0, 0.0)
		knee = knee * cos(p[K.KNEES]) + (out - way * out.dot(way)).normalized() * sin(p[K.KNEES])
		axis = way.cross(knee)
	if free > 0.0:
		var sole := _goal[2 + k]
		var heel := sole.basis * Basis(Vector3.RIGHT, _heel[k])
		var there := sole.origin + sole.basis.y * 0.015 - heel * _offsets[first + 3]
		var way := (there - root).normalized()
		axis = axis.lerp(way.cross(_bow[2 + k] - way * _bow[2 + k].dot(way)).normalized(), free)
		goal = goal.lerp(there, free)
		turned = Basis(turned.get_rotation_quaternion().slerp(heel.get_rotation_quaternion(), free))
		foot = Basis(foot.get_rotation_quaternion().slerp(sole.basis.get_rotation_quaternion(), free))
	_bend_to(first, root, goal, axis, 1.0, 0.0)
	_turn_to(first + 2, turned)
	_turn_to(first + 3, foot)


## Bends the two long bones of a leg so that its end comes to `goal`, whichever way that is.
## `axis` is the pin of the joint between them; `bends` is 1 for a knee and -1 for an elbow.
## The root may move `give` metres toward something that is far away.
func _bend_to(first: int, root: Vector3, goal: Vector3, axis: Vector3, bends: float, give: float) -> void:
	var from: int = Shape.PARENTS[first]
	var a := _offsets[first + 1].length()
	var c := _offsets[first + 2].length()
	var way := goal - root
	var far := maxf(way.length(), 0.001)
	way /= far
	var offset := _offsets[first]
	if give > 0.0:
		var more := clampf(far - (a + c) * 0.95, 0.0, give)
		offset += _turns[from].transposed() * way * more
		root += way * more
		far -= more
	_bones.set_bone_pose_position(first, offset)
	far = clampf(far, absf(a - c) + 0.004, (a + c) * 0.998)
	axis = (axis - way * axis.dot(way)).normalized()
	var near := clampf((a * a + far * far - c * c) / (2.0 * a * far), -1.0, 1.0)
	var upper := way * near - way.cross(axis) * bends * sqrt(1.0 - near * near)
	var lower := (way * far - upper * a).normalized()
	_places[first] = root
	_turns[first] = Basis(axis, upper, axis.cross(upper)) * (_rests[first] as Basis)
	_bones.set_bone_pose_rotation(first, (_turns[from].transposed() * _turns[first]).get_rotation_quaternion())
	_turn_to(first + 1, Basis(axis, lower, axis.cross(lower)) * (_rests[first + 1] as Basis))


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
func _wag(p: PackedFloat32Array, sit: float, stand: float, walk: float) -> void:
	var happy := _happy * stand * (1.0 - stroked)
	var up := lerpf(p[K.TAIL_UP] + 0.75 * walk, 1.30, happy)
	var bend := lerpf(p[K.TAIL_BEND] - 0.06 * walk, 0.02, happy)
	var hook := lerpf(p[K.TAIL_HOOK], 0.42, happy)
	var lazy := lerpf(0.10, 0.02, sit)
	var count := Shape.TAIL_BONES
	var heading := p[K.TAIL_YAW] * _handed - p[K.TURN]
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
		if p[K.FLOOR] > 0.0:
			# Where it comes to the ground it lies down on it.
			var high := (_places[0] + _turns[0] * _offsets[Bone.TAIL]).y if i == 0 else (_places[Bone.TAIL + i - 1] + _turns[Bone.TAIL + i - 1] * _offsets[Bone.TAIL + i]).y
			var least := asin(clampf((_tail_low - high) / _offsets[Bone.TAIL + 1].z, -1.0, 1.0))
			up = lerpf(up, maxf(up, least), p[K.FLOOR])
		_turn_to(Bone.TAIL + i, Basis.from_euler(Vector3(-up, heading, p[K.TAIL_ROLL])))


## The face and the ears.
func _show_mood(p: PackedFloat32Array, calling: float, asleep: float, washing: float) -> void:
	var open := minf(p[K.LID], lerpf(1.0, 0.40, sleepy))
	var low := maxf(p[K.LID_LOW], lerpf(-1.0, -0.72, sleepy))
	# Happy eyes close upward, sleeping ones downward.
	var bliss := maxf(smoothstep(0.35, 0.8, _wiggle), washing) * (1.0 - asleep)
	open = lerpf(open, 0.46, bliss)
	low = lerpf(low, 0.44, bliss)
	var shut := sin(minf(_shut * 1.2, 1.0) * PI) * (1.0 - asleep) * (1.0 - bliss) * smoothstep(0.15, 0.6, open - low)
	open = lerpf(open, -0.52, shut)
	low = lerpf(low, -0.58, shut)
	var mouth := maxf(calling, p[K.MOUTH])
	var face := Vector4(open, low, 0.35 * float(watching) + 0.4 * calling + 0.4 * sleepy, mouth if mouth > 0.05 else 0.0)
	var own := 1.0 - _heed
	var gaze := Vector2(clampf(-_look.x * 0.5 + p[K.EYE_X] * own, -1.0, 1.0), clampf(_look.y + p[K.EYE_Y] * own, -1.0, 1.0)) * (1.0 - asleep)
	if not face.is_equal_approx(_told_face):
		_told_face = face
		_paint.set_shader_parameter(&"face", face)
	var folded := smoothstep(0.5, 1.0, _sit) if _resting != "stretch" and _resting != "standing" else 0.0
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
