extends Node3D
## A cat that walks on four legs, built from simple shapes and moved in code.
## It steps as it walks, sways its tail, sits down and stands up, turns its
## head to look at someone, blinks, and can say a word in a speech bubble.
## It faces -Z and its paws stand on this node's position.
##
## This is only the cat's body. Where it goes and when it sits is decided by
## whoever owns it (see wander_cats.gd), which sets `pace`, `spin`, `sitting`,
## `watching` and `watch_point` while the game runs and calls say() to make it speak.
## `pace` is how fast the cat is moving, whichever way: the legs step just the
## same when it backs away from someone.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Critter := preload("res://scripts/critter.gd")
const Voices := preload("res://scripts/voices.gd")

## How far the cat walks during one full swing of its legs, in metres.
const STRIDE := 0.36
## How far its legs swing at a full walk, in radians.
const LEG_SWING := 0.5
## From the top of a leg down to the sole of its paw, in metres.
const LEG_LENGTH := 0.16
## Where the hips are when standing: this high, and this far behind the middle of the cat.
const HIP_HEIGHT := 0.2
const HIP_BACK := 0.15
## Where a front leg joins the body, measured from the hips (the left one; the right is mirrored).
const SHOULDER := Vector3(-0.058, -0.04, -0.285)
## How high the hips are when sitting, and how far the body then tips up, in radians.
const SIT_HIP_HEIGHT := 0.105
const SIT_TILT := 0.75
## How far forward the hind legs fold when sitting, in radians.
const SIT_FOLD := 1.45
## How long sitting down or standing up takes, in seconds.
const SIT_TIME := 0.45
## How far the head can turn to either side, in radians.
const HEAD_TURN := 1.25
## The head is drawn a little larger than life, so that a cat still reads as a cat from far off.
const HEAD_SIZE := 1.12

## The tail is three pieces, each hinged on the one before. These are the bends
## of the three hinges (turns in radians) for each way of carrying the tail:
## trailing behind with the tip turned up, curled round the feet, and straight
## up with a hooked tip (a happy cat).
const TAIL_WALKING: Array[Vector3] = [Vector3(1.75, 0.0, 0.0), Vector3(-0.35, 0.0, 0.0), Vector3(-0.5, 0.0, 0.0)]
const TAIL_SITTING: Array[Vector3] = [Vector3(1.5, 1.1, 0.0), Vector3(0.0, 0.0, -1.0), Vector3(0.0, 0.0, -0.9)]
const TAIL_HAPPY: Array[Vector3] = [Vector3(0.1, 0.0, 0.0), Vector3(-0.05, 0.0, 0.0), Vector3(-0.6, 0.0, 0.0)]

## The speech bubble: the size of its letters and of the cream edge round them
## (in font dots), and how big one font dot is. The bubble keeps the same size
## on the screen however far away the camera is, so it can always be read.
const BUBBLE_LETTERS := 64
const BUBBLE_EDGE := 48
const BUBBLE_DOT := 0.0012

# ---- The coat. Set these before adding the cat to the world. ----
# Each is a [lit, shade] colour pair from pal.gd. Leave one empty to use `fur`.

var fur: Array = Pal.GINGER
## Underside, chest and cheeks.
var belly: Array = Pal.CREAM
## The four paws.
var socks: Array = []
## The last third of the tail.
var tail_tip: Array = []
var ears: Array = []
## Bands across the back, for a tabby.
var stripes: Array = []
## Big blotches on the back, one colour pair for each (up to three).
var patches: Array = []
## Whose voice it has when it says something (voices.gd).
var voice := "Kissa"
## True gives golden eyes that shine in the dark (and show up on dark fur);
## false gives plain dark eyes.
var eyes_shine := false
## True for a martian kitty: two feelers with glowing tips, in the colour `feeler_glow`.
var feelers := false
var feeler_glow := Color("ffe98a")

# ---- Set these while the game runs. ----

## How fast the cat is walking, in metres per second. The legs step to match.
var pace := 0.0
## How fast it is turning on the spot, in radians per second.
var spin := 0.0
var sitting := false
## True makes the cat turn its head toward `watch_point` (a point in the world).
var watching := false
var watch_point := Vector3.ZERO

var _hips: Node3D
var _torso: Node3D
var _neck: Node3D
var _head: Node3D
var _front_legs: Array[Node3D] = []
var _hind_legs: Array[Node3D] = []
var _tail: Array[Node3D] = []
var _eyes: Array[Node3D] = []
var _ears: Array[Node3D] = []
var _feelers: Array[Node3D] = []
var _mouth: Node3D
var _bubble: Label3D
var _pop: Tween

var _time := 0.0
var _stride := 0.0
var _swing := 0.0
var _sit := 0.0
var _sit_reach := 1.0
var _happy := 0.0
var _happy_left := 0.0
var _wiggle := 0.0
var _meow := 0.0
var _say_left := 0.0
var _gaze := 0.0
var _gaze_left := 1.0
var _next_blink := 2.5
var _next_twitch := 3.0


func _ready() -> void:
	var coat := Mat.pair(fur)
	var pale := Mat.pair(belly)
	var paw := coat if socks.is_empty() else Mat.pair(socks)
	var tip := coat if tail_tip.is_empty() else Mat.pair(tail_tip)
	var ear_fur := coat if ears.is_empty() else Mat.pair(ears)
	var pink := Mat.pair(Pal.PINK)
	var eye := Mat.glow(Pal.GOLD if eyes_shine else Pal.COFFEE)
	# Every cat starts at a different moment of its tail sway and its stride.
	_time = randf() * 10.0
	_stride = randf() * TAU
	_next_blink = randf_range(1.0, 5.0)
	_next_twitch = randf_range(1.0, 6.0)

	# The hips carry everything else. They sink toward the ground when the cat sits.
	_hips = Build.pivot(self, Vector3(0.0, HIP_HEIGHT, HIP_BACK))
	for side in [-1.0, 1.0]:
		Build.sphere(_hips, 0.085, coat, Vector3(0.05 * side, -0.005, 0.01), Vector3(0.85, 1.05, 1.2), 10)

	# The long body, hinged at the hips so that sitting tips its front end up.
	_torso = Build.pivot(_hips)
	Build.capsule(_torso, 0.095, 0.44, coat, Vector3(0.0, 0.01, -0.15), Vector3(90.0, 0.0, 0.0))
	Build.capsule(_torso, 0.076, 0.36, pale, Vector3(0.0, -0.018, -0.16), Vector3(90.0, 0.0, 0.0))
	Build.sphere(_torso, 0.074, pale, Vector3(0.0, -0.012, -0.325), Vector3(1.0, 1.0, 0.9), 10)
	if not stripes.is_empty():
		for z in [-0.27, -0.165, -0.06]:
			Build.sphere(_torso, 0.093, Mat.pair(stripes), Vector3(0.0, 0.02, z), Vector3(1.0, 1.0, 0.17), 10)
	var blotches := [Vector3(0.035, 0.05, -0.25), Vector3(-0.04, 0.045, -0.1), Vector3(0.03, 0.05, 0.02)]
	for i in mini(patches.size(), blotches.size()):
		Build.sphere(_torso, 0.066, Mat.pair(patches[i]), blotches[i], Vector3(1.0, 1.0, 1.25), 10)

	# Four short legs. The front pair hangs from the body, the hind pair from the hips.
	for side in [1.0, -1.0]:
		_front_legs.append(_leg(_torso, Vector3(SHOULDER.x * side, SHOULDER.y, SHOULDER.z), coat, paw))
		_hind_legs.append(_leg(_hips, Vector3(-0.064 * side, -0.04, 0.0), coat, paw))
	# Sitting lifts the shoulders, so the front legs must reach further to the ground.
	_sit_reach = (SIT_HIP_HEIGHT + SHOULDER.y * cos(SIT_TILT) - SHOULDER.z * sin(SIT_TILT)) / LEG_LENGTH

	# Head, on a neck that keeps it level when the body tips up.
	_neck = Build.pivot(_torso, Vector3(0.0, 0.1, -0.33))
	_head = Build.pivot(_neck)
	_head.scale = Vector3.ONE * HEAD_SIZE
	Build.sphere(_head, 0.105, coat, Vector3(0.0, 0.02, -0.07), Vector3(1.06, 0.95, 1.0), 12)
	Build.sphere(_head, 0.016, pink, Vector3(0.0, 0.006, -0.178), Vector3(1.3, 0.9, 0.7), 8)
	_mouth = Build.sphere(_head, 0.016, Mat.glow(Pal.COFFEE), Vector3(0.0, -0.03, -0.168), Vector3.ONE, 8)
	for side in [-1.0, 1.0]:
		Build.sphere(_head, 0.042, pale, Vector3(0.03 * side, -0.012, -0.148), Vector3(1.1, 0.8, 0.75), 8)
		_eyes.append(Build.sphere(_head, 0.022, eye, Vector3(0.048 * side, 0.05, -0.157), Vector3(1.0, 1.25, 0.5), 8))
		var ear := Build.pivot(_head, Vector3(0.062 * side, 0.095, -0.055), Vector3(0.0, 0.0, -20.0 * side))
		Build.cylinder(ear, 0.0, 0.046, 0.1, ear_fur, Vector3(0.0, 0.04, 0.0), Vector3.ZERO, 8)
		Build.cylinder(ear, 0.0, 0.028, 0.066, pink, Vector3(0.0, 0.03, -0.018), Vector3.ZERO, 8)
		_ears.append(ear)
	if feelers:
		_feelers = Critter.feelers(_head, Vector3(0.0, 0.105, -0.085), 0.21, coat, feeler_glow)

	# Tail: three pieces in a chain, so that it can curve and sway.
	var joint := Build.pivot(_hips, Vector3(0.0, 0.06, 0.08))
	for i in 3:
		_tail.append(joint)
		Build.capsule(joint, 0.027, 0.17, tip if i == 2 else coat, Vector3(0.0, 0.06, 0.0))
		if i == 2:
			Build.sphere(joint, 0.033, tip, Vector3(0.0, 0.135, 0.0), Vector3.ONE, 8)
		else:
			joint = Build.pivot(joint, Vector3(0.0, 0.12, 0.0))

	# The small parts of the face are not worth a shadow each.
	for small in _eyes:
		Build.no_shadows(small)
	Build.no_shadows(_mouth)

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

	_sit = 1.0 if sitting else 0.0
	_pose(0.0)


## One leg: a short limb with a round paw, hanging from a hinge at `at`.
func _leg(parent: Node3D, at: Vector3, coat: Material, paw: Material) -> Node3D:
	var hinge := Build.pivot(parent, at)
	Build.capsule(hinge, 0.03, 0.15, coat, Vector3(0.0, -0.06, 0.0))
	Build.sphere(hinge, 0.04, paw, Vector3(0.0, -0.122, -0.008), Vector3(1.0, 0.95, 1.2), 8)
	return hinge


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


## How far the cat is up on its four legs: 1 when standing, 0 when sitting,
## and in between while it is getting up or settling down.
func how_upright() -> float:
	return 1.0 - smoothstep(0.0, 1.0, _sit)


func _process(delta: float) -> void:
	_time += delta
	_pose(delta)

	if _say_left > 0.0:
		_say_left -= delta
		if _say_left <= 0.0:
			_bubble.visible = false

	# Now and then a blink, and a twitch of one ear.
	_next_blink -= delta
	if _next_blink <= 0.0:
		_next_blink = randf_range(2.0, 5.5)
		for eye in _eyes:
			var blink := create_tween()
			blink.tween_property(eye, "scale:y", 0.12, 0.06)
			blink.tween_property(eye, "scale:y", 1.25, 0.1)
	_next_twitch -= delta
	if _next_twitch <= 0.0:
		_next_twitch = randf_range(2.5, 6.0)
		var ear: Node3D = _ears.pick_random()
		var twitch := create_tween()
		twitch.tween_property(ear, "rotation:x", 0.4, 0.07)
		twitch.tween_property(ear, "rotation:x", 0.0, 0.16)


## Moves every part of the body to where it belongs right now.
func _pose(delta: float) -> void:
	var quick := 1.0 - exp(-10.0 * delta)

	# Sitting down and standing up: `sit` glides from 0 (standing) to 1 (sitting).
	_sit = move_toward(_sit, 1.0 if sitting else 0.0, delta / SIT_TIME)
	var sit := smoothstep(0.0, 1.0, _sit)
	var stand := 1.0 - sit

	# Stepping. The legs swing further the faster the cat goes, and also take
	# little steps when it turns on the spot.
	var going := maxf(pace, 0.0) + absf(spin) * 0.11
	_swing = lerpf(_swing, clampf(going / 0.8, 0.0, 1.0), quick)
	_stride += delta * TAU * going / STRIDE
	var step := sin(_stride) * LEG_SWING * _swing * stand

	# Legs move in diagonal pairs: front left with hind right, front right with hind left.
	# A leg is drawn up a little while it swings forward, as if lifted. Sitting,
	# the front legs stay straight down from the raised shoulders and the hind
	# legs fold forward along the ground.
	for i in 2:
		var swing := step if i == 0 else -step
		var lifted := 1.0 - 0.12 * maxf(0.0, cos(_stride + PI * i)) * _swing * stand
		_front_legs[i].rotation.x = swing - SIT_TILT * sit
		_front_legs[i].scale.y = lerpf(1.0, _sit_reach, sit) * lifted
		_hind_legs[1 - i].rotation.x = lerpf(swing, SIT_FOLD, sit)
		_hind_legs[1 - i].scale.y = lifted

	# Body: a small bob while walking, a wiggle when pleased, tipped up when sitting.
	_wiggle = move_toward(_wiggle, 0.0, delta * 1.8)
	_hips.position.y = lerpf(HIP_HEIGHT, SIT_HIP_HEIGHT, sit) + absf(sin(_stride)) * 0.012 * _swing * stand
	_hips.rotation.y = sin(_time * 24.0) * 0.16 * _wiggle
	_torso.rotation.x = SIT_TILT * sit

	# Tail: blend between the three ways of carrying it, then add a slow sway
	# (a quick quiver when happy).
	_happy_left -= delta
	_happy = move_toward(_happy, 1.0 if _happy_left > 0.0 else 0.0, delta * 5.0)
	var happy := _happy * stand
	for i in 3:
		var bend := TAIL_WALKING[i].lerp(TAIL_SITTING[i], sit).lerp(TAIL_HAPPY[i], happy)
		var sway := sin(_time * 1.9 - i * 0.9) * lerpf(0.24, 0.1, sit) * (0.5 if i == 0 else 1.0)
		sway = lerpf(sway, sin(_time * 17.0 + i) * 0.07 * i, happy)
		_tail[i].rotation = bend + Vector3(0.0, 0.0, sway)
	_tail[0].position.y = lerpf(0.06, -0.055, sit)

	# Head: look at whoever is being watched; otherwise look ahead while walking
	# and gaze about while resting.
	var yaw := 0.0
	var pitch := 0.0
	if watching:
		var to := to_local(watch_point) - Vector3(0.0, lerpf(0.33, 0.43, sit), lerpf(-0.2, -0.08, sit))
		yaw = clampf(atan2(-to.x, -to.z), -HEAD_TURN, HEAD_TURN)
		pitch = clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.3, 0.55)
	elif going < 0.1:
		_gaze_left -= delta
		if _gaze_left <= 0.0:
			_gaze_left = randf_range(1.2, 3.4)
			_gaze = randf_range(-1.0, 1.0)
		yaw = _gaze
	# Saying something lifts the chin and opens the mouth for a moment.
	_meow = move_toward(_meow, 0.0, delta * 2.2)
	var calling := sin(minf(_meow, 1.0) * PI)
	var gentle := 1.0 - exp(-6.0 * delta)
	_head.rotation.y = lerp_angle(_head.rotation.y, yaw, gentle)
	_head.rotation.x = lerpf(_head.rotation.x, pitch + calling * 0.3, quick)
	_head.rotation.z = sin(_time * 0.7) * 0.04
	_neck.rotation.x = -SIT_TILT * sit
	_neck.position.y = 0.1 + sin(_stride * 2.0) * 0.004 * _swing * stand
	_mouth.visible = calling > 0.05
	_mouth.scale = Vector3.ONE * maxf(calling, 0.05)

	for i in _feelers.size():
		_feelers[i].rotation.x = sin(_time * 2.6 + i * 0.9) * 0.14 + calling * 0.5
	_bubble.position = Vector3(0.0, lerpf(0.56, 0.7, sit) + (0.12 if feelers else 0.0), lerpf(-0.2, -0.08, sit))
