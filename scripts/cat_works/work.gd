extends RefCounted
## One thing a cat does with its paws: the part that all works share. walking_cat.gd moves the
## body; a work tells it how to hold itself, where the paws go and where the tool is.
##
## A work is made of short acts with names: a stroke of the broom, a look round, a scratch.
## Those in `main` are done one after the other, again and again; after some rounds comes one
## of the `breaks`. From one act to the next everything glides over by itself, so an act may
## begin and end where it likes. To make a new work, write a class that extends this one:
##
##   func _init():   pose, lengths, main, rounds, breaks, still, loud things like that
##   func begin():   take_tool("cat_broom", {...}), once
##   func move(p):   change the numbers of the pose (K in cat_poses.gd) for this moment
##   func hands():   paw(LEFT, ...), paw(RIGHT, ...), put(PART, ...): the body is in its place by now
##   func happen():  sounds and other things that happen once: if at(0.4): sound("sweep")
##   func began():   an act has just begun: choose what it will do this time; appears(PART, where)
##                   for something that was elsewhere a moment ago and must not fly over
##
## In all of them `act` is the name of the act, `t` the seconds since it began, `long` how many
## it lasts and `u` how much of it is over (0 to 1). keys() and its friends turn time into
## movement: wind up, go, a little too far, settle.
##
## Places are seen from the cat: x is to its right, y up, -z ahead. `f` is the breast (y along
## the back, -z where the belly looks), so that what is held before the breast also works on a
## chair or in a hammock; `h` is the head. Multiply by `arm` what the arms must reach.

const Shape := preload("res://scripts/cat_shape.gd")
const Poses := preload("res://scripts/cat_poses.gd")
const Clay := preload("res://scripts/clay.gd")
const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Bone := Shape.Bone
const K := Poses.K

const LEFT := 0
const RIGHT := 1
## Further from the camera than this nothing is heard, in metres.
const HEARD := 8.0
## How long it takes to bring the tool out from behind the back.
const TAKE_TIME := 0.42
## How long a movement still runs out that an act breaks off, in seconds.
const RUNS_OUT := 0.085

# ---- What a work says about itself (in _init).

## How the cat holds itself. A cat on a seat has the pose "chair" or "back" instead.
var pose := "upright"
## On which seats it can be done, besides the ground.
var seats: Array = ["chair", "back"]
## The acts, and how many seconds each lasts.
var lengths := {"idle": 3.0}
var main: Array = ["idle"]
## How many acts of `main` there are between two breaks, at least and at most.
var rounds := Vector2i(3, 6)
var breaks: Array = []
## The act in which it waits while somebody talks to it.
var still := "idle"
## Which paws are used as hands: the two front ones, the two hind ones.
var uses := [true, true, false, false]
## True lets the head look about by itself, as that of a resting cat.
var gazes := false
## Which paw can leave its work for a moment to say hello (-1: neither, then it only nods).
var waver := RIGHT
## The parts of the tool that stay in that paw while it does: it waves with the brush in it.
var keeps: Array = []
## Where the tool comes from and goes to: behind its back, or a place on the ground.
var home := Vector3(0.0, 0.24, 0.10)

# ---- What it needs to know.

var cat: Node3D
var dice := RandomNumberGenerator.new()
## The act, and where in it the cat is.
var act := ""
var t := 0.0
var long := 1.0
var u := 0.0
## Seconds since the work began. Never the same for two cats.
var time := 0.0
## How quick this cat is.
var tempo := 1.0
## Against an ordinary cat: how long its arms are, how big its head and how round its body.
var arm := 1.0
var big := 1.0
var fat := 1.0
## How far the fur of the breast is in front of the shoulders.
var fur := 0.093
var f := Transform3D.IDENTITY
var h := Transform3D.IDENTITY
## The tool: a sculpted model with bones, all of which stand on their own.
var tool: Skeleton3D
var parts: Array[Transform3D] = []
## 0 to 1: how far the paw is up that says hello. A work that holds something in it looks at this.
var hailing := 0.0

var _t_before := 0.0
var _left := 0          # acts until the next break
var _turn := 0          # which one of `main` is next
var _last_break := ""
var _paused := 0.0
var _hello := 0.0       # how long it still waves
var _waved := 0.0       # for how long it has
var _ends := -1.0       # when a work that is done only once is over
var _out := 1.0         # how far the tool has come out
var _mix := 1.0
var _mix_time := 0.3
var _old: PackedFloat32Array
var _old_goal: Array[Transform3D] = []
var _old_bow: Array[Vector3] = []
var _old_parts: Array[Transform3D] = []
var _ways := {}         # which way round things turn that are gliding somewhere (see _glide)
var _seen: Array = []     # what is shown now, and what was shown `_seen_step` seconds before: numbers, paws, parts
var _seen_before: Array = []
var _seen_at := -1.0
var _seen_step := 0.0
var _run: Array = []    # from where everything came when the last act was broken off, and how long before that
var _run_step := 0.0


# ------------------------------------------------------------ what each work writes itself

func begin() -> void:
	pass


## Changes the numbers of the pose.
func move(_p: PackedFloat32Array) -> void:
	pass


## Puts the paws and the parts of the tool in their places.
func hands() -> void:
	hang(LEFT)
	hang(RIGHT)


func happen() -> void:
	pass


## An act has just begun.
func began() -> void:
	pass


## Which act comes next.
func next() -> String:
	if _left <= 0 and not breaks.is_empty():
		_left = dice.randi_range(rounds.x, rounds.y)
		var choice: Array = breaks.filter(func(name: String) -> bool: return name != _last_break) if breaks.size() > 1 else breaks
		_last_break = choice[dice.randi() % choice.size()]
		return _last_break
	_left -= 1
	_turn += 1
	return main[(_turn - 1) % main.size()]


# ------------------------------------------------------------ what the cat calls

func start(who: Node3D, at_once: bool) -> void:
	cat = who
	dice.randomize()
	tempo = dice.randf_range(0.93, 1.07)
	time = dice.randf() * 60.0
	var numbers: Dictionary = who._made["numbers"]
	arm = numbers["leg"]
	big = numbers["head"]
	fat = numbers["fat"]
	fur = 0.008 + 0.085 * lerpf(1.0, fat, 0.7) + 0.010 * float(numbers["fluff"])
	if who.seat in seats:
		pose = who.seat
	_left = dice.randi_range(rounds.x, rounds.y)
	_out = 1.0 if at_once else 0.0
	begin()
	go(next() if at_once or not lengths.has("take") else "take")
	_mix = 1.0
	if at_once:
		t = dice.randf() * long
		_t_before = t
		u = t / long


## Moves on by `delta` seconds. Called in every frame, also when nobody sees the cat.
func live(delta: float) -> void:
	time += delta
	_t_before = t
	t += delta
	_mix = move_toward(_mix, 1.0, delta / _mix_time)
	_out = move_toward(_out, 1.0, delta / TAKE_TIME)
	if _ends > 0.0:
		_ends -= delta
		if _ends <= 0.0:
			cat.work = ""
			return
	_hello = maxf(_hello - delta, 0.0)
	_waved = _waved + delta if hailing > 0.0 else 0.0
	hailing = move_toward(hailing, 1.0 if _hello > 0.0 else 0.0, delta / 0.42)
	if _paused > 0.0:
		_paused -= delta
		if _paused <= 0.0:
			go(next())
	elif t >= long:
		go(next())
	if _mix == 0.0:
		_mix = minf(delta / _mix_time, 1.0)  # (the new act begins in this very picture)
	u = clampf(t / long, 0.0, 1.0)
	happen()


func body(p: PackedFloat32Array) -> void:
	# Who is looked at is turned to with the whole breast, not with the head alone.
	var heed := smoothstep(0.0, 1.0, float(cat._heed))
	move(p)
	p[K.TWIST] -= clampf(cat._look.x, -0.9, 0.9) * 0.34 * heed
	p[K.FACE_TIP] *= 1.0 - heed * 0.6
	if hailing > 0.0:
		# It leans away from the paw that is up, with its head too: so the paw has room beside it.
		var up := smoothstep(0.0, 1.0, hailing)
		var side := -1.0 if waver == LEFT else 1.0
		p[K.LEAN] -= 0.13 * up * side
		p[K.FACE_TIP] -= (0.13 + 0.05 * sin(_waved * 5.2)) * up * side
		p[K.HEAD] += 0.10 * up
		if waver < 0:
			p[K.HEAD] -= 0.24 * hump(0.35, 0.95, _waved) + 0.16 * hump(1.0, 1.5, _waved)
	p[K.LID] = lerpf(p[K.LID], maxf(p[K.LID], 0.9), heed)
	p[K.LID_LOW] = lerpf(p[K.LID_LOW], minf(p[K.LID_LOW], -0.9), heed)
	if _mix < 1.0 and not _old.is_empty():
		var k := smoothstep(0.0, 1.0, _mix)
		if _run.is_empty():
			for i in K.COUNT:
				p[i] = lerpf(_old[i], p[i], k)
		else:
			var on := _runs_on()
			var before: PackedFloat32Array = _run[0]
			for i in K.COUNT:
				p[i] = lerpf(_old[i] + clampf((_old[i] - before[i]) * on, -0.12, 0.12), p[i], k)


func paws() -> void:
	f = cat.breast()
	h = cat.skull()
	hands()
	if hailing > 0.0 and waver >= 0:
		var goal: Transform3D = cat._goal[waver]
		var bow: Vector3 = cat._bow[waver]
		var k := smoothstep(0.0, 1.0, hailing)
		wave(waver, _waved)
		cat._goal[waver] = _glide(-1, goal, cat._goal[waver], k)
		cat._bow[waver] = bow.lerp(cat._bow[waver], k)
		for part: int in keeps:
			parts[part] = cat._goal[waver] * goal.affine_inverse() * parts[part]
	else:
		_ways.erase(-1)
	if _mix < 1.0 and not _old_goal.is_empty():
		var k := smoothstep(0.0, 1.0, _mix)
		var on := 0.0 if _run.is_empty() else _runs_on()
		for i in 4:
			if uses[i]:
				cat._goal[i] = _glide(i, _old_goal[i] if on == 0.0 else _run_on(_run[1][i], _old_goal[i], on), cat._goal[i], k)
				cat._bow[i] = _old_bow[i].lerp(cat._bow[i], k)
		for i in parts.size():
			parts[i] = _glide(4 + i, _old_parts[i] if on == 0.0 else _run_on(_run[2][i], _old_parts[i], on), parts[i], k)
	if time > _seen_at:
		_seen_before = _seen
		_seen_step = time - _seen_at
		_seen_at = time
	_seen = [cat._now.duplicate(), cat._goal.duplicate(), parts.duplicate()]
	if tool != null:
		_show_tool(_out)


func pause(seconds: float) -> void:
	if _paused <= 0.0 and act != still:
		go(still)
	_paused = maxf(_paused, seconds)
	long = maxf(long, 1.0)


## The pause is over in `seconds`, however long it was meant to be.
func go_on(seconds := 0.0) -> void:
	if _paused > 0.0:
		_paused = maxf(seconds, 0.01)


## Says hello with one paw for so long, and goes on.
func hello(seconds: float) -> void:
	pause(seconds + 0.45)
	_hello = seconds


## This work is only done for so many seconds.
func once(seconds: float) -> void:
	_ends = seconds


## The work is over: the tool goes back to where it came from.
func leave() -> void:
	if tool == null:
		cat._leaving.erase(self)
		return
	var away := tool.create_tween()
	away.tween_method(_show_tool, _out, 0.0, 0.32)
	away.tween_callback(tool.queue_free)
	away.tween_callback(func() -> void: cat._leaving.erase(self))


# ------------------------------------------------------------ for writing works

## Goes on to another act. Everything glides there in `glide` seconds.
func go(what: String, glide := 0.32) -> void:
	if act != "":
		_old = cat._now.duplicate()
		_old_goal = cat._goal.duplicate()
		_old_bow = cat._bow.duplicate()
		_old_parts = parts.duplicate()
		var hail: Variant = _ways.get(-1)
		_ways.clear()
		if hail != null:
			_ways[-1] = hail
		_mix = 0.0
		_mix_time = glide
		_run = _seen_before if _seen_step > 0.0 and _seen_step < 0.1 and time - _seen_at < 0.1 else []
		_run_step = _seen_step
		# Whoever has turned round and round is where it began: it does not turn back.
		var rounds_ := _old[K.TURN] - wrapf(_old[K.TURN], -PI, PI)
		if absf(rounds_) > 1.0:
			_old[K.TURN] -= rounds_
			if not _run.is_empty():
				_run[0][K.TURN] -= rounds_
	act = what
	t = 0.0
	u = 0.0
	_t_before = -1.0
	long = float(lengths[what]) * tempo * dice.randf_range(0.94, 1.08)
	began()


## In began(): this part of the tool does not glide over from where it was, but grows where it is now.
func appears(part: int, where: Vector3) -> void:
	if part < _old_parts.size():
		_old_parts[part] = Transform3D(Basis.from_scale(Vector3.ONE * 0.001), where)


## True in the one frame in which the act passes this moment (in seconds).
func at(moment: float) -> bool:
	return _t_before < moment and t >= moment


## Brings a tool: a model with bones. PART names are the bones in the order they were made.
func take_tool(model: String, colors := {}) -> void:
	tool = Clay.body(model, colors.merged(cat.tool_colors, true))
	tool.get_node(^"Skin").custom_aabb = AABB(Vector3(-0.8, -0.4, -0.9), Vector3(1.6, 1.7, 1.7))
	cat.add_child(tool)
	parts.resize(tool.get_bone_count())
	parts.fill(Transform3D(Basis.IDENTITY, home))


## Places one part of the tool, seen from the cat.
func put(part: int, where: Vector3, turned := Basis.IDENTITY, size := 1.0) -> void:
	parts[part] = Transform3D(turned * maxf(size, 0.001), where)


func put_at(part: int, where: Transform3D) -> void:
	parts[part] = where


## A front paw. `where` is the middle of the paw (`deep` 0) or of its sole (1); `fingers` is where
## its toes point, `palm` where its sole looks, `elbow` which way the elbow goes.
func paw(k: int, where: Vector3, fingers: Vector3, palm: Vector3, elbow := Vector3.ZERO, deep := 0.0) -> void:
	cat.put_paw(k, where, fingers, palm, elbow, deep)


## The paw hangs before the breast with its wrist bent, as that of a cat that begs.
func hang(k: int, sway := 0.0) -> void:
	var side := -1.0 if k == LEFT else 1.0
	paw(k, f * Vector3(0.036 * side, (-0.040 + sway) * arm, -fur - 0.030), f.basis * Vector3(-0.1 * side, -0.92, -0.35), f.basis * Vector3(0.0, -0.30, 0.95),
			f.basis * Vector3(0.75 * side, -1.0, 0.1))


## The paw goes up beside the ear and tips from side to side, the whole forearm with it.
func wave(k: int, seconds: float, high := 1.0) -> void:
	var side := -1.0 if k == LEFT else 1.0
	# Three slow waves that grow smaller, a breath, and again.
	var round := fmod(seconds, 2.7)
	var tip := sin((round - 0.30) * TAU * 1.12) * keys([0.25, 0.0, 0.55, 1.0, 1.4, 0.75, 2.3, 0.0], round)
	var elbow := f * Vector3(0.096 * side, 0.048 * arm, -0.046)
	var up := (f.basis.y * 0.6 + Vector3.UP * 0.4).rotated(f.basis.z.normalized(), -(0.40 + 0.42 * tip) * side)
	paw(k, elbow + up * (0.112 * arm) * high - f.basis.z * 0.026, up - f.basis.z * 0.12, -f.basis.z - up * 0.10, f.basis * Vector3(1.0 * side, -0.7, 0.35))


## The paw holds something that runs through it, a stick or a handle: `at` is the place on it, `palm`
## where the sole presses against it and `fingers` where the toes go round it.
func grip(k: int, at: Vector3, palm: Vector3, fingers: Vector3, elbow := Vector3.ZERO, thick := 0.010) -> void:
	paw(k, at - palm.normalized() * (0.013 + thick), fingers, palm, elbow)


## The place, or if paw `k` cannot go so far, the furthest one on the way there.
func near(k: int, at: Vector3) -> Vector3:
	var shoulder: Vector3 = cat._places[Bone.ARM_L if k == LEFT else Bone.ARM_R]
	return shoulder + (at - shoulder).limit_length(0.172 * arm)


## Where the mouth is, seen from the cat, `ahead` metres before the lips.
func mouth(ahead := 0.0) -> Vector3:
	return h * (Vector3(0.0, -0.046, -0.108) * big + Vector3(0.0, 0.0, -ahead))


## How big a tool is for the paws of this cat.
func fit() -> float:
	return lerpf(1.0, arm, 0.6)


## A lock of steam, `which` of three: it rises from `where`, curls and is gone, again and again.
func steam(part: int, which: int, where: Vector3, size := 1.0, wind := Vector3.ZERO) -> void:
	var s := fposmod(time * 0.42 + which * 0.37, 1.0)
	put(part, where + Vector3(sin(time * 1.1 + which * 2.0) * 0.010, 0.010 + 0.105 * s, 0.0) * size + wind * s * s,
			ry(which * 2.1 + s * 1.2) * rx(-wind.length() * 3.0 * s), size * (0.35 + 0.75 * s) * hump(0.0, 1.0, s))


## Turns the head and the eyes to a place seen from the cat. The eyes go further than the head.
func look_to(p: PackedFloat32Array, where: Vector3, much := 1.0) -> void:
	var to: Vector3 = where - cat._places[Bone.HEAD] - Vector3(0.0, 0.03, 0.0)
	var flat := Vector2(to.x, to.z).length()
	# (What is right below its nose is neither to the left nor to the right.)
	var aside: float = wrapf(atan2(to.x, -to.z) + cat._heading(), -PI, PI) * smoothstep(0.015, 0.085, flat)
	var up := atan2(to.y, flat)
	p[K.FACE_X] = lerpf(p[K.FACE_X], clampf(aside, -1.2, 1.2) * 0.82, much)
	p[K.EYE_X] = lerpf(p[K.EYE_X], clampf(aside * 0.6, -0.7, 0.7), much)
	p[K.NECK] += clampf(up, -0.9, 0.6) * 0.22 * much
	p[K.HEAD] += clampf(up, -0.9, 0.7) * 0.55 * much
	p[K.EYE_Y] = lerpf(p[K.EYE_Y], clampf(up * 1.3, -0.9, 0.8), much)
	p[K.LID] = minf(p[K.LID], lerpf(1.0, lerpf(1.0, 0.42, clampf(-up * 1.2, 0.0, 1.0)), much))


## Eyes closed in delight (1) or open (0).
func bliss(p: PackedFloat32Array, much: float) -> void:
	p[K.LID] = lerpf(p[K.LID], 0.46, much)
	p[K.LID_LOW] = lerpf(p[K.LID_LOW], 0.44, much)


## Eyes closed as in sleep (1).
func doze(p: PackedFloat32Array, much: float) -> void:
	p[K.LID] = lerpf(p[K.LID], -0.46, much)
	p[K.LID_LOW] = lerpf(p[K.LID_LOW], -0.54, much)


## A value that goes through `track` (time, value, time, value ...) and comes to rest at each.
static func keys(track: Array, moment: float) -> float:
	if moment <= track[0]:
		return track[1]
	for i in range(2, track.size(), 2):
		if moment < track[i]:
			return lerpf(track[i - 1], track[i + 1], smoothstep(track[i - 2], track[i], moment))
	return track[-1]


## The same as one smooth line, without a rest on the way.
static func flow(track: Array, moment: float) -> float:
	var n := track.size() / 2
	if moment <= track[0]:
		return track[1]
	for i in range(1, n):
		if moment < track[i * 2]:
			var a := i - 1
			var x0: float = track[a * 2]
			var x1: float = track[i * 2]
			var y0: float = track[a * 2 + 1]
			var y1: float = track[i * 2 + 1]
			var m0 := 0.0
			var m1 := 0.0
			if a > 0:
				m0 = (y1 - float(track[a * 2 - 1])) / (x1 - float(track[a * 2 - 2]))
			if i < n - 1:
				m1 = (float(track[i * 2 + 3]) - y0) / (float(track[i * 2 + 2]) - x0)
			var d := x1 - x0
			var s := (moment - x0) / d
			return y0 * (1.0 + 2.0 * s) * (1.0 - s) * (1.0 - s) + m0 * d * s * (1.0 - s) * (1.0 - s) + y1 * s * s * (3.0 - 2.0 * s) + m1 * d * s * s * (s - 1.0)
	return track[-1]


## From 0 to 1 between two moments, softly.
static func rise(from: float, to: float, moment: float) -> float:
	return smoothstep(from, to, moment)


## Up to 1 and down again between two moments.
static func hump(from: float, to: float, moment: float) -> float:
	var s := clampf((moment - from) / (to - from), 0.0, 1.0)
	return sin(s * PI) * sin(s * PI)


## From 0 to 1 with a jump: a little too far, and back.
static func pop(from: float, long_: float, moment: float) -> float:
	var s := clampf((moment - from) / long_, 0.0, 1.0)
	return 1.0 + 2.2 * pow(s - 1.0, 3.0) + 1.2 * pow(s - 1.0, 2.0)


## A turn round the axis that goes from left to right, up, or back.
static func rx(a: float) -> Basis:
	return Basis(Vector3.RIGHT, a)


static func ry(a: float) -> Basis:
	return Basis(Vector3.UP, a)


static func rz(a: float) -> Basis:
	return Basis(Vector3.BACK, a)


## A frame whose y goes along `up` and whose -z looks as nearly as it can toward `ahead`.
static func frame(up: Vector3, ahead: Vector3) -> Basis:
	var y := up.normalized()
	var x := ahead.cross(y).normalized()
	return Basis(x, y, x.cross(y))


## Where the one who looks at the cat is, seen from the cat (or straight ahead of it).
func viewer() -> Vector3:
	var camera := cat.get_viewport().get_camera_3d() if cat.is_inside_tree() else null
	return cat.global_transform.affine_inverse() * camera.global_position if camera != null else Vector3(0.0, 1.0, -3.0)


## A flat thing (its face is z) turned to the one who looks.
func to_viewer() -> Basis:
	var way := viewer()
	return ry(atan2(way.x, way.z))


## A soft sound, heard only when the camera is near. Never twice the same.
func sound(what: String, loud := 0.0, high := 1.0) -> void:
	var camera := cat.get_viewport().get_camera_3d() if cat.is_inside_tree() else null
	if camera == null or not cat.is_visible_in_tree():
		return
	var away := camera.global_position.distance_to(cat.global_position)
	if away < HEARD:
		Sfx.paws(what, loud - 4.0 - 16.0 * smoothstep(1.5, HEARD, away), high * dice.randf_range(0.94, 1.06))


func _show_tool(out: float) -> void:
	if out >= 1.0:
		for i in parts.size():
			tool.set_bone_pose(i, parts[i])
		return
	var k := maxf(pop(0.0, 1.0, out), 0.001) if out > 0.0 else 0.001
	for i in parts.size():
		tool.set_bone_pose(i, Transform3D(parts[i].basis.scaled(Vector3.ONE * k), home.lerp(parts[i].origin, minf(k, 1.0))))


## Nothing stops dead because an act is over: for a moment everything goes on as it went, slower and
## slower, while it already glides to where the new act wants it. This is how many steps of the last
## picture that makes by now.
func _runs_on() -> float:
	return RUNS_OUT * (1.0 - exp(-_mix * _mix_time / RUNS_OUT)) / _run_step


## Where something comes to that goes on as it went from `before` to `now`.
func _run_on(before: Transform3D, now: Transform3D, on: float) -> Transform3D:
	var way := now.origin - before.origin
	var size := now.basis.get_scale()
	if size.x < 0.01 or way.length() > 4.0 * _run_step or before.basis.get_scale().x < 0.01:
		return now  # (it was not there, or it has jumped)
	var turned := now.basis.orthonormalized().get_rotation_quaternion()
	var turn := (turned * before.basis.orthonormalized().get_rotation_quaternion().inverse()).normalized()
	if turn.w < 0.0:
		turn = -turn
	var angle := turn.get_angle()
	if angle > 0.0005:
		turned = Quaternion(turn.get_axis().normalized(), minf(angle * on, 0.5)) * turned
	return Transform3D(Basis(turned.normalized()) * Basis.from_scale(size), now.origin + way * on)


## The same for something that is on its way for several pictures while both ends move: it keeps
## turning the way round it began, also when the other one becomes shorter. `key` tells whose way it is.
func _glide(key: int, a: Transform3D, b: Transform3D, k: float) -> Transform3D:
	var sa := a.basis.get_scale()
	var sb := b.basis.get_scale()
	if maxf(sa.x, sb.x) < 0.01:
		return b
	var qa := a.basis.orthonormalized().get_rotation_quaternion()
	var qb := b.basis.orthonormalized().get_rotation_quaternion()
	var was: Variant = _ways.get(key)
	if was == null:
		if qa.dot(qb) < 0.0:
			qb = -qb
	else:
		if qa.dot(was[0]) < 0.0:
			qa = -qa
		if qb.dot(was[1]) < 0.0:
			qb = -qb
	_ways[key] = [qa, qb]
	return Transform3D(Basis(qa.slerpni(qb, k).normalized()) * Basis.from_scale(sa.lerp(sb, k)), a.origin.lerp(b.origin, k))


## Something between two places, `k` of the way, turned the shorter way round.
static func _between(a: Transform3D, b: Transform3D, k: float) -> Transform3D:
	var sa := a.basis.get_scale()
	var sb := b.basis.get_scale()
	if maxf(sa.x, sb.x) < 0.01:
		return b
	var turned := a.basis.orthonormalized().get_rotation_quaternion().slerp(b.basis.orthonormalized().get_rotation_quaternion(), k)
	return Transform3D(Basis(turned) * Basis.from_scale(sa.lerp(sb, k)), a.origin.lerp(b.origin, k))
