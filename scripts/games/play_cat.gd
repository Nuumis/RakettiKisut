extends "res://scripts/walking_cat.gd"
## A cat that plays games: besides all that other cats do it can stand up on its hind legs,
## guard a goal, dive after a ball, hit it with a paw, throw, cheer and wave.
##
##   cat.play("guard")            glides into it, and stays in it until play("") or another
##   cat.play("bat", 0.06)        ...in this many seconds
##   cat.give(node)               puts something in its right paw (give(null): takes it away)
##
## Where it goes, and how it flies through the air, is up to its owner, as with all cats: the
## owner moves this node. `side` (-1 left, 1 right) tells some of the
## plays where the ball is, and `drawn` (0 to 1) how far a throwing arm is drawn back.

## How long those last that end by themselves, in seconds.
const LASTS := {"bat": 0.46, "throw": 0.62, "roll": 0.75, "cheer": 1.5, "peek": 1.7, "leap": 0.75, "duck": 1.05, "wave": 1.6, "shake": 0.7, "swing": 0.70}

var playing := ""
var play_time := 0.0
var side := 1.0
var drawn := 0.5
## For pictures: 0 or more keeps every play at this moment.
var still_at := -1.0

var _part := 0.0       # how far it has gone over to the play from its usual ways
var _mix := 1.0        # ...and to this play from the one before it
var _quick := 7.0
var _old := PackedFloat32Array()
var _up := PackedFloat32Array()     # standing on its hind legs
var _up_part := 0.0                 # how far it stands up
var _thing: Node3D
var _hand_r: Node3D


func _ready() -> void:
	super()
	_hand_r = hang_on(Bone.HAND_R)


func _learn_to_stand() -> void:
	var s: Dictionary = _made["numbers"]
	var leg: float = s["leg"]
	var long: float = s["long"]
	_up = (_poses["stand"] as PackedFloat32Array).duplicate()
	Poses._fill(_up, {K.HIP_Y: 0.205 * leg, K.HIP_Z: 0.030 * long, K.HIP_PITCH: 1.18, K.SPINE: 0.02, K.WAIST: -0.02, K.CHEST: -0.06, K.NECK: 0.32, K.HEAD: 0.0,
			K.TAIL_UP: 0.02, K.TAIL_BEND: 0.17, K.TAIL_HOOK: 0.18, K.SPREAD: 0.10, K.EARS: 0.0})
	for k in 2:
		var x := -0.062 if k == 0 else 0.062
		_put(_up, 2 + k, Vector3(x * lerpf(1.0, float(s["fat"]), 0.7), 0.0, -0.030 * leg), 0.0)
		_put(_up, k, Vector3(x * 1.2, _shoulder_y() - 0.13 * leg, -0.125), 0.9)


## About how high its shoulders are when it stands on its hind legs.
func _shoulder_y() -> float:
	var s: Dictionary = _made["numbers"]
	return 0.205 * float(s["leg"]) + 0.205 * float(s["long"])


func _put(pose: PackedFloat32Array, k: int, at: Vector3, tip: float) -> void:
	var first := K.HAND_LX + k * 4
	pose[first] = at.x
	pose[first + 1] = at.y
	pose[first + 2] = at.z
	pose[first + 3] = tip


func play(what: String, seconds := 0.16) -> void:
	_quick = 1.0 / maxf(seconds, 0.01)
	_old = _now.duplicate()
	_mix = 0.0
	playing = what
	play_time = 0.0


## True while a play that ends by itself still goes on.
func is_busy() -> bool:
	return LASTS.has(playing)


## How upright it stands: for those who place a hat, a ball or a speech bubble.
func stands_up() -> float:
	return _up_part


func give(thing: Node3D) -> void:
	if is_instance_valid(_thing):
		_thing.queue_free()
	_thing = thing
	if thing != null:
		_hand_r.add_child(thing)
		thing.position += Vector3(_made["joints"][Bone.HAND_R]) + Vector3(0.0, 0.0, -0.012)


## Where its right paw is, in the world.
func hand() -> Vector3:
	return global_transform * _places[Bone.HAND_R]


func _live(delta: float) -> void:
	super(delta)
	if _up.is_empty():
		_learn_to_stand()
	play_time += delta
	if LASTS.has(playing) and play_time >= float(LASTS[playing]) and still_at < 0.0:
		play("guard" if playing in ["throw", "roll", "peek", "leap", "duck", "swing"] else "", 0.2)
	_mix = minf(1.0, _mix + delta * _quick)
	_part = move_toward(_part, 1.0 if playing != "" else 0.0, delta * _quick)
	var t := play_time if still_at < 0.0 else still_at
	if still_at >= 0.0:
		_part = 1.0
		_mix = 1.0
	if playing != "":
		var pose := _shape(playing, t)
		for i in K.COUNT:
			_now[i] = pose[i]
	if _mix < 1.0 and _old.size() == K.COUNT:
		var k := smoothstep(0.0, 1.0, _mix)
		for i in K.COUNT:
			_now[i] = lerpf(_old[i], _now[i], k)
	var raised := 1.0 if playing in UPRIGHT else 0.0
	_up_part = move_toward(_up_part, raised, delta * 6.0) if still_at < 0.0 else raised
	if _up_part > 0.0 or playing in ["bat", "wave", "dive"]:
		# The front paws are free: they take no steps.
		for k in 2:
			_paws[k] = _home(k)
			_folded[k] = 0.0
			_in_air[k] = false


## A front leg that is free of the ground reaches anywhere: over the head, out to the side.
## The elbow points back while it walks, and down and out when it stands up.
func _arm(k: int, at: Vector3, fold: float, walk: float) -> void:
	if _up_part <= 0.0 and playing != "dive":
		super(k, at, fold, walk)
		return
	var first := Bone.ARM_L + k * 3
	var turned := Basis(Vector3.RIGHT, fold)
	var x := -1.0 if k == 0 else 1.0
	var chest := _turns[Bone.CHEST]
	_bones.set_bone_pose_position(first, _offsets[first])
	var root := _places[Bone.CHEST] + chest * _offsets[first]
	var to := at + turned * Vector3(0.0, 0.034, 0.0) - root
	var upper := _offsets[first + 1]
	var lower := _offsets[first + 2]
	var a := upper.length()
	var c := lower.length()
	var far := clampf(to.length(), absf(a - c) + 0.004, (a + c) * 0.998)
	var way := to.normalized()
	var elbow := Vector3(0.0, -0.15, 1.0).lerp(Vector3(x * 0.9, -0.8, 0.45), _up_part)
	elbow = (elbow - way * elbow.dot(way)).normalized()
	var bent := acos(clampf((a * a + far * far - c * c) / (2.0 * a * far), -1.0, 1.0))
	var joint := way * cos(bent) * a + elbow * sin(bent) * a
	var one := Basis(Quaternion((chest * upper).normalized(), joint.normalized())) * chest
	var two := Basis(Quaternion((one * lower).normalized(), (way * far - joint).normalized())) * one
	_places[first] = root
	_turns[first] = one
	_bones.set_bone_pose_rotation(first, (chest.transposed() * one).get_rotation_quaternion())
	_turn_to(first + 1, two)
	_turn_to(first + 2, turned)
	_hand_turns[k] = turned.get_rotation_quaternion()


const UPRIGHT := ["guard", "hold", "throw", "roll", "cheer", "peek", "leap", "duck", "stand_up", "aim", "swing", "point", "clap"]


static func _ease(t: float, from: float, to: float) -> float:
	return smoothstep(0.0, 1.0, clampf((t - from) / maxf(to - from, 0.001), 0.0, 1.0))


## The numbers of a play `t` seconds after it began.
func _shape(what: String, t: float) -> PackedFloat32Array:
	var s: Dictionary = _made["numbers"]
	var leg: float = s["leg"]
	var high := _shoulder_y()
	var arm := 0.178 * lerpf(1.0, leg, 0.8)
	var p := _up.duplicate()
	match what:
		"stand_up":
			p[K.HIP_Y] += sin(_time * 2.4) * 0.004
		"guard":
			# Knees bent, paws out, always on the move from one foot to the other.
			var beat := sin(_time * 5.2)
			var bob := absf(sin(_time * 5.2))
			p[K.HIP_Y] = (0.168 + 0.016 * bob) * leg
			p[K.HIP_PITCH] = 1.02
			p[K.HIP_ROLL] = beat * 0.09 * _handed
			p[K.HEAD] = 0.05
			for k in 2:
				var x := -1.0 if k == 0 else 1.0
				_put(p, k, Vector3(x * arm * 0.88, high + 0.015 + 0.030 * sin(_time * 5.2 + x * 1.1), -0.110), 1.35)
				_put(p, 2 + k, Vector3(x * 0.098 * lerpf(1.0, float(s["fat"]), 0.6), maxf(0.0, -beat * x) * 0.016, -0.020 * leg), 0.0)
			p[K.TAIL_UP] = 0.25
			p[K.TAIL_YAW] = beat * 0.3
		"dive":
			# Stretched out: paws over the head, legs behind. (The owner tips it over on its side.)
			var gather := 1.0 - _ease(t, 0.0, 0.10)
			var land := _ease(t, 0.46, 0.62)
			p[K.HIP_Y] = lerpf(0.235, 0.150, gather) * leg
			p[K.HIP_PITCH] = lerpf(1.42, 1.0, gather) - 0.25 * land
			p[K.CHEST] = lerpf(0.10, -0.1, gather)
			p[K.NECK] = 0.30
			p[K.HEAD] = 0.24 - 0.15 * land
			for k in 2:
				var x := -1.0 if k == 0 else 1.0
				# The arm nearer to the ball goes furthest.
				var far := 1.0 if x == side else 0.86
				var up_there := Vector3(x * 0.088, high + arm * 1.02 * far, -0.070)
				_put(p, k, up_there.lerp(Vector3(x * 0.13, high - 0.05, -0.12), gather * 0.8 + land * 0.35), 1.9)
				_put(p, 2 + k, Vector3(x * 0.050, -0.030 * (1.0 - gather) + 0.075 * land * (1.0 if x == side else 0.4), 0.055 * (1.0 - gather)), -0.9 * (1.0 - gather))
			p[K.TAIL_UP] = -0.75
			p[K.TAIL_BEND] = 0.06
			p[K.EARS] = 0.7
			p[K.LID_LOW] = lerpf(-1.0, 0.1, land)
		"hold":
			# Both paws round the ball, and very proud.
			p[K.HIP_Y] = 0.212 * leg
			p[K.HIP_PITCH] = 1.30 + 0.02 * sin(_time * 3.0)
			p[K.NECK] = 0.42
			p[K.HEAD] = 0.16
			p[K.LID] = 0.50
			p[K.LID_LOW] = 0.35
			for k in 2:
				var x := -1.0 if k == 0 else 1.0
				_put(p, k, Vector3(x * 0.118, high - 0.085, -0.150), 1.0)
			p[K.TAIL_UP] = 0.95
			p[K.TAIL_BEND] = 0.05
			p[K.TAIL_HOOK] = 0.4
		"throw":
			# Over the head with both paws.
			var back := _ease(t, 0.0, 0.20) * (1.0 - _ease(t, 0.22, 0.34))
			var done := _ease(t, 0.22, 0.36)
			p[K.HIP_PITCH] = 1.18 + 0.30 * back - 0.42 * done * (1.0 - _ease(t, 0.42, 0.62))
			p[K.HIP_Y] = (0.200 + 0.02 * done - 0.02 * back) * leg
			for k in 2:
				var x := -1.0 if k == 0 else 1.0
				var over := Vector3(x * 0.095, high + arm * 0.86, 0.02)
				var out := Vector3(x * 0.075, high - 0.02, -0.11 - arm)
				_put(p, k, Vector3(x * 0.12, high - 0.06, -0.15).lerp(over, _ease(t, 0.0, 0.16)).lerp(out, done), 1.5)
		"roll":
			# Bends down and rolls it along the ground.
			var down := _ease(t, 0.0, 0.26) * (1.0 - _ease(t, 0.48, 0.75))
			var push := _ease(t, 0.28, 0.40)
			p[K.HIP_Y] = lerpf(0.205, 0.150, down) * leg
			p[K.HIP_PITCH] = lerpf(1.18, 0.30, down)
			p[K.HIP_Z] = lerpf(0.030, 0.075, down)
			p[K.HEAD] = 0.1 * down
			for k in 2:
				var x := -1.0 if k == 0 else 1.0
				_put(p, k, Vector3(x * 0.11, high - 0.08, -0.15).lerp(Vector3(x * 0.085, 0.09 + 0.02 * push, -0.17 - 0.10 * push), down), 1.0)
		"cheer":
			# Paws up, two hops.
			var hop := absf(sin(t * TAU / 0.75))
			var there := _ease(t, 0.0, 0.10) * (1.0 - _ease(t, 1.30, 1.5))
			p[K.HIP_Y] = (0.185 + 0.050 * hop * there) * leg
			p[K.HIP_PITCH] = 1.28
			p[K.HEAD] = 0.22
			p[K.NECK] = 0.40
			for k in 2:
				var x := -1.0 if k == 0 else 1.0
				_put(p, k, Vector3(x * 0.09, high - 0.08, -0.12).lerp(Vector3(x * (0.125 + 0.03 * sin(t * 17.0)), high + arm * 0.84, -0.045), there), 1.5)
				_put(p, 2 + k, Vector3(x * 0.066, 0.045 * hop * there, -0.030 * leg), -0.5 * hop * there)
			p[K.TAIL_UP] = 0.95
			p[K.TAIL_BEND] = 0.05
			p[K.TAIL_HOOK] = 0.45
			p[K.LID] = 0.46
			p[K.LID_LOW] = 0.44
		"clap":
			var beat := absf(sin(_time * 9.0))
			p[K.HIP_PITCH] = 1.24
			for k in 2:
				var x := -1.0 if k == 0 else 1.0
				_put(p, k, Vector3(x * (0.025 + 0.075 * beat), high - 0.02, -0.165), 1.3)
			p[K.LID] = 0.55
			p[K.LID_LOW] = 0.30
			p[K.TAIL_UP] = 0.8
		"peek":
			# It has gone between its legs! It bends down to look.
			# (It comes down on all fours for that, with its legs wide apart.)
			var down := _ease(t, 0.05, 0.34) * (1.0 - _ease(t, 1.25, 1.7))
			var stand: PackedFloat32Array = _poses["stand"]
			for i in K.COUNT:
				p[i] = lerpf(p[i], stand[i], down)
			p[K.HIP_Y] += 0.020 * down * leg
			p[K.HIP_PITCH] += 0.10 * down
			p[K.SPINE] -= 0.16 * down
			p[K.WAIST] -= 0.14 * down
			p[K.CHEST] += 0.02 * down
			p[K.NECK] = lerpf(0.32, -2.10, down)
			p[K.HEAD] = lerpf(0.0, -2.55 + 0.05 * sin(_time * 5.0), down)
			for k in 4:
				var x := -1.0 if k % 2 == 0 else 1.0
				var first := K.HAND_LX + k * 4
				p[first] += x * 0.045 * down
			p[K.TAIL_UP] = lerpf(0.02, 1.15, down)
			p[K.TAIL_BEND] = lerpf(0.17, 0.04, down)
		"duck":
			# Down, and both paws over the head: that one was too hard for it.
			var down := _ease(t, 0.0, 0.09) * (1.0 - _ease(t, 0.75, 1.05))
			p[K.HIP_Y] = lerpf(0.190, 0.112, down) * leg
			p[K.HIP_PITCH] = lerpf(1.18, 0.86, down)
			p[K.NECK] = lerpf(0.32, -0.30, down)
			p[K.HEAD] = lerpf(0.0, -0.52, down)
			p[K.EARS] = 1.0 * down
			p[K.LID] = lerpf(1.0, 0.0, down)
			p[K.TAIL_YAW] = 0.9 * down
			var low := lerpf(0.0, -0.095, down) * leg
			for k in 2:
				var x := -1.0 if k == 0 else 1.0
				_put(p, k, Vector3(x * 0.12, high - 0.05, -0.12).lerp(Vector3(x * 0.066, high + 0.115 + low, -0.125), down), lerpf(0.9, 2.1, down))
				_put(p, 2 + k, Vector3(x * 0.082, 0.0, -0.030 * leg), 0.0)
		"leap":
			# Straight up, as high as it can. (The owner lifts it.)
			var crouch := 1.0 - _ease(t, 0.0, 0.10)
			var over := _ease(t, 0.50, 0.75)
			p[K.HIP_Y] = lerpf(0.235, 0.150, maxf(crouch, over * 0.7)) * leg
			p[K.HIP_PITCH] = 1.36
			p[K.HEAD] = 0.38
			for k in 2:
				var x := -1.0 if k == 0 else 1.0
				_put(p, k, Vector3(x * 0.055, high + arm * 0.95, -0.040).lerp(Vector3(x * 0.13, high - 0.04, -0.12), maxf(crouch, over)), 1.9)
				_put(p, 2 + k, Vector3(x * 0.060, -0.030 * (1.0 - maxf(crouch, over)), 0.045 * (1.0 - maxf(crouch, over))), -0.9 * (1.0 - maxf(crouch, over)))
		"bat":
			# On all fours: it sits back, and one front paw swings at the ball.
			p = (_poses["stand"] as PackedFloat32Array).duplicate()
			var wind := _ease(t, 0.0, 0.13) * (1.0 - _ease(t, 0.15, 0.24))
			var hit := _ease(t, 0.14, 0.22) * (1.0 - _ease(t, 0.28, 0.46))
			var up_now := maxf(wind, hit)
			p[K.HIP_Y] -= 0.026 * up_now * leg
			p[K.HIP_PITCH] = 0.30 * wind + 0.16 * hit
			p[K.HIP_ROLL] = 0.10 * up_now * _handed * -side
			p[K.HEAD] = -0.10 * up_now
			var k := 0 if side < 0.0 else 1
			var home := _home(k)
			_put(p, k, home + Vector3(side * 0.055, 0.130 * leg, 0.035) * wind + Vector3(-side * 0.028, 0.060, -0.135 * leg) * hit, 1.1 * wind + 0.5 * hit)
			p[K.TAIL_UP] = -0.1
		"wave":
			p = (_poses["sit"] as PackedFloat32Array).duplicate()
			var there := _ease(t, 0.0, 0.2) * (1.0 - _ease(t, 1.35, 1.6))
			var k := 1
			var first := K.HAND_LX + k * 4
			var home := Vector3(p[first], p[first + 1], p[first + 2])
			_put(p, k, home.lerp(Vector3(0.105 + 0.045 * sin(t * 12.0), high * 0.98, home.z - 0.055), there), 1.5 * there)
			p[K.HEAD_ROLL] = 0.16 * there
			p[K.LID] = lerpf(1.0, 0.55, there)
			p[K.LID_LOW] = lerpf(-1.0, 0.30, there)
		"glum":
			p = (_poses["sit"] as PackedFloat32Array).duplicate()
			p[K.NECK] = -0.35
			p[K.HEAD] = -0.42
			p[K.EARS] = 0.9
			p[K.LID] = 0.35
			p[K.TAIL_YAW] = 1.2
		"shake":
			p = (_poses["stand"] as PackedFloat32Array).duplicate()
			var k := sin(t * 42.0) * (1.0 - _ease(t, 0.45, 0.7))
			p[K.HIP_ROLL] = 0.28 * k
			p[K.HEAD_ROLL] = -0.45 * sin(t * 42.0 + 1.0) * (1.0 - _ease(t, 0.45, 0.7))
			p[K.EARS] = 0.5
			p[K.LID] = -0.4
			p[K.LID_LOW] = -0.5
		"aim":
			# A stick in the right paw: the arm goes back as far as `drawn` says.
			var back := drawn
			p[K.HIP_Y] = lerpf(0.200, 0.178, back) * leg
			p[K.HIP_PITCH] = lerpf(1.16, 0.94, back)
			p[K.HIP_ROLL] = -0.06 * back * _handed
			p[K.HEAD] = 0.06
			_put(p, 0, Vector3(-0.115, high - 0.06, -0.150), 0.9)
			_put(p, 1, Vector3(0.080, high - arm * 0.95, -0.04).lerp(Vector3(0.092, high - arm * 0.55, 0.150), back), lerpf(0.2, -0.9, back))
			_put(p, 2, Vector3(-0.064, 0.0, -0.085 * leg), 0.0)
			_put(p, 3, Vector3(0.064, 0.0, 0.030 * leg), 0.0)
		"swing":
			# ...and swings through under the arm: it lets go at 0.16 s.
			var through := _ease(t, 0.0, 0.17)
			var after := _ease(t, 0.17, 0.36)
			var home := _ease(t, 0.45, 0.70)
			p[K.HIP_Y] = lerpf(lerpf(0.178, 0.196, through), 0.205, home) * leg
			p[K.HIP_PITCH] = lerpf(lerpf(0.94, 0.86, through), 1.24, after)
			p[K.HEAD] = 0.10
			_put(p, 0, Vector3(-0.115, high - 0.06, -0.150).lerp(Vector3(-0.130, high - 0.02, 0.02), through), 0.9)
			var a := lerpf(-2.4, 0.9, through) + 1.5 * after
			_put(p, 1, Vector3(0.080, high - cos(a * 0.8) * arm * 0.95, -sin(a * 0.8) * arm * 0.95 - 0.02).lerp(Vector3(0.075, high - 0.13, -0.125), home), lerpf(-0.6, 1.4, maxf(through, after)))
			_put(p, 2, Vector3(-0.064, 0.0, -0.085 * leg), 0.0)
			_put(p, 3, Vector3(0.064, 0.020 * after * (1.0 - home), lerpf(0.030, 0.052, after) * leg), 0.5 * after * (1.0 - home))
		"point":
			var there := _ease(t, 0.0, 0.2)
			p[K.HEAD] = 0.08
			_put(p, 1, Vector3(0.075, high - 0.12, -0.12).lerp(Vector3(0.060, high + 0.01, -0.06 - arm), there), 1.0)
	return p


## For the studio: gd.sh studio pelit NAME --make=res://scripts/games/play_cat.gd:sample --with=guard:0,dive:0.3
static func sample(a := "", b := "", c := "", d := "", e := "", f := "", g := "", h := "") -> Dictionary:
	var all := {}
	for word: String in [a, b, c, d, e, f, g, h]:
		if word == "":
			continue
		var cat: Node3D = load("res://scripts/games/play_cat.gd").new()
		var parts := word.split(":")
		cat.playing = parts[0]
		cat.still_at = float(parts[1]) if parts.size() > 1 else 0.0
		if parts[0] == "aim":
			cat.drawn = cat.still_at
		load("res://scripts/cat_cast.gd").dress(cat, load("res://scripts/cat_cast.gd").NAMED[parts[2] if parts.size() > 2 else "Koppari"])
		all[word] = cat
	return all
