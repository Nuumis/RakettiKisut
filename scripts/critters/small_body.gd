extends "res://scripts/critters/body.gd"
## What the animals of the shore and the small ones share: how they feel that they are being moved, look about,
## blink, choose what to do next, and hold themselves with a little weight. How each one moves is its own
## affair: a species (frog.gd, crab.gd ...) says in _init() which model it wears (models/waterside.py,
## insects.py) and writes _pose(), which is called in every picture and turns its bones.
##
## s("name", target, quickness, calm) is a number that follows its target like something with a weight (quickness:
## swings a second; calm 1: comes to rest at once, less: swings over). It may be used for anything.
## Angles are in radians; + about x is up (the nose, seen from its middle), about y to its left, about z to its right side down.

var model := ""
var paints := {}
var size := 1.0
var quick := 1.0
## How far its head turns to a side.
var turns := 0.9
var floats := false
var shadow := true
## What it does by itself, and how often each: a name -> a number. `calm_acts`: those it also does while it rests.
var acts := {"look": 4.0}
var calm_acts: Array = ["look"]
## How long each lasts, in seconds.
var lasts := {"look": 1.8}
## A pause between two acts, from and to.
var pause := Vector2(0.8, 4.0)

var act := ""
var act_at := 0.0
var act_long := 1.0
var act_side := 1.0
var time := 0.0
## How fast it is moved (metres a second), turned to the left, and lifted.
var speed := 0.0
var spin := 0.0
var climb := 0.0
var perched := false
var carrier: Node3D
var afloat := false
## Where its eyes and its head turn: to the left and up (radians). How far its eyes are shut (0 to 1).
var gaze := Vector2.ZERO
var shut := 0.0

var bones: Skeleton3D
var skin: MeshInstance3D
var rng := RandomNumberGenerator.new()

var _joint := {}
var _rest := {}
var _parent := {}
var _swing := {}        # name -> [where it is, how fast it changes]
var _lids: Array = []   # [bone, axis]
var _was := Transform3D.IDENTITY
var _here := Transform3D.IDENTITY
var _stood := false
var _next_act := 1.0
var _last_act := ""
var _glance := 0.0
var _aim := Vector2.ZERO
var _next_blink := 2.0
var _blink := 1.0
var _far := 1
var _count := 0
var _due := 0.0
var _delta := 0.016
var _foot_at: Array[Vector3] = []

static var _last_song := -100000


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
	for name: String in _joint:
		var up := bones.get_bone_parent(_joint[name])
		_parent[name] = _rest[bones.get_bone_name(up)] if up >= 0 else Vector3.ZERO
	for n: String in ["_l", "_r"]:
		if _joint.has("lid" + n):
			var look := Clay.mark(model, "look" + n)
			_lids.append([_joint["lid" + n], look.cross(Vector3.UP).normalized()])
	quick *= rng.randf_range(0.93, 1.08)
	time = rng.randf() * 20.0
	_next_act = rng.randf_range(0.3, 3.0)
	if floats:
		critter.swimming = true
	settle()


## Straight into the pose it has when it stands here and does nothing.
func settle() -> void:
	_stood = false
	_swing.clear()
	_feel(0.016)
	afloat = critter.swimming and not critter.flying
	_delta = 0.0
	_pose(0.0)
	_place_lids()


func top() -> float:
	return (Clay.mark(model, "top").y + 0.10) * size


# ------------------------------------------------------------ living

func live(delta: float) -> void:
	time += delta
	_count += 1
	if _count % 16 == 0:
		var camera := get_viewport().get_camera_3d()
		var away := camera.global_position.distance_to(global_position) / maxf(size, 0.3) if camera != null else 0.0
		_far = (1 if away < 12.0 else (2 if away < 22.0 else 4)) * (2 if Controls.light and away > 6.0 else 1)
	_due += delta
	if _count % _far != 0:
		return
	delta = minf(_due, 0.1)
	_due = 0.0
	_delta = delta
	_feel(delta)
	afloat = critter.swimming and not critter.flying
	_live_idle(delta)
	_look(delta)
	_blink_now(delta)
	_pose(delta)
	_place_lids()


## To be written by each species: turns its bones for this moment.
func _pose(_time_gone: float) -> void:
	pass


func _feel(delta: float) -> void:
	_here = critter.transform if carrier == null else carrier.transform * critter.transform
	if not _stood:
		_was = _here
		_stood = true
		_set_down()
	var moved := _here.origin - _was.origin
	var scale_now := maxf(_here.basis.x.length(), 0.001) * size
	if moved.length() > 1.2 * scale_now + 12.0 * delta:
		moved = Vector3.ZERO
		_set_down()
	var frame := _here.basis.orthonormalized()
	var over := frame.transposed() * moved / maxf(delta, 0.001)
	speed = lerpf(speed, Vector2(over.x, over.z).length() / scale_now, 1.0 - exp(-14.0 * delta))
	if speed < 0.015:
		speed = 0.0
	climb = lerpf(climb, over.y, 1.0 - exp(-14.0 * delta))
	var turned := (_was.basis.orthonormalized().z).signed_angle_to(frame.z, frame.y)
	spin = lerpf(spin, turned / maxf(delta, 0.001), 1.0 - exp(-10.0 * delta))
	_was = _here


## It was put somewhere else.
func _set_down() -> void:
	pass


# ------------------------------------------------------------ what it does by itself

func _live_idle(delta: float) -> void:
	if act != "":
		act_at += delta
		if act_at >= act_long:
			act = ""
			_next_act = rng.randf_range(pause.x, pause.y) / quick
		return
	if critter.mood == "sleep" or critter.mood == "alert" or critter.flying:
		return
	if speed > 0.08 and not afloat:
		return
	if critter.mood in ["eat", "drink"]:
		_next_act = minf(_next_act, 0.6)
	_next_act -= delta
	if _next_act <= 0.0:
		play(_pick_act())


func _pick_act() -> String:
	if critter.mood in ["eat", "drink"] and lasts.has("munch"):
		return "munch"
	var resting: bool = critter.mood in ["sit", "lie"]
	var all := 0.0
	for name: String in acts:
		if name != _last_act and (not resting or name in calm_acts) and _may(name):
			all += acts[name]
	var pick := rng.randf() * all
	for name: String in acts:
		if name != _last_act and (not resting or name in calm_acts) and _may(name):
			pick -= acts[name]
			if pick <= 0.0:
				return name
	return "look"


## Whether it can do this act here and now (some only in the water, some only on land).
func _may(_name: String) -> bool:
	return true


func play(what: String, side := 0.0) -> void:
	act = what
	_last_act = what
	act_at = 0.0
	act_long = float(lasts.get(what, 1.6)) * rng.randf_range(0.94, 1.08)
	act_side = side if side != 0.0 else (1.0 if rng.randf() < 0.5 else -1.0)
	_begin(what)


## Called once when an act begins, for sounds.
func _begin(_what: String) -> void:
	pass


## How far the act `what` is on, 0 to 1: it comes in during its first part and goes out during its last. 0 when it does something else.
func doing(what: String, come := 0.18, go := 0.2) -> float:
	return swell(act_at / act_long, come, go) if act == what else 0.0


## How far the act is done, 0 to 1.
func part() -> float:
	return clampf(act_at / act_long, 0.0, 1.0)


static func swell(k: float, come := 0.18, go := 0.2) -> float:
	return smoothstep(0.0, come, k) * (1.0 - smoothstep(1.0 - go, 1.0, k))


## A sound of its own, if she is near enough; `rest`: how long all of them keep quiet after it (thousandths of a second).
func sound(name: String, near: float, volume := -12.0, rest := 0) -> void:
	var clock := Time.get_ticks_msec()
	if rest > 0 and clock - _last_song < rest:
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_to(global_position) > near + 5.0:
		return
	if rest > 0:
		_last_song = clock
	Sfx.play(name, volume, randf_range(0.92, 1.12) / sqrt(maxf(size * critter.scale.x, 0.4)))


func _look(delta: float) -> void:
	_glance -= delta
	if critter.watching:
		var at := critter.to_local(critter.watch_point) as Vector3
		at -= Vector3(0.0, Clay.mark(model, "top").y * size, 0.0)
		_aim = Vector2(clampf(atan2(-at.x, -at.z), -turns, turns), clampf(atan2(at.y, Vector2(at.x, at.z).length()), -0.8, 0.8))
	elif _glance <= 0.0:
		_glance = rng.randf_range(0.8, 3.5) / quick
		_aim = Vector2(rng.randf_range(-0.8, 0.8) * turns, rng.randf_range(-0.2, 0.25))
	var calm := 0.35 if speed > 0.08 and not critter.watching else 1.0
	gaze = Vector2(s("_gaze_x", _aim.x * calm, 2.4 * quick, 0.85), s("_gaze_y", _aim.y * calm, 2.4 * quick, 0.85))


func _blink_now(delta: float) -> void:
	_next_blink -= delta
	if _next_blink <= 0.0:
		_next_blink = rng.randf_range(1.6, 6.0)
		_blink = 0.0
	if _blink < 1.0:
		_blink = minf(_blink + delta * 5.5, 1.0)
	shut = maxf(sin(_blink * PI), 1.0 if critter.mood == "sleep" else 0.0)


func _place_lids() -> void:
	for lid: Array in _lids:
		bones.set_bone_pose_rotation(lid[0], Quaternion(lid[1], -clampf(shut, 0.0, 1.0) * 2.85))


# ------------------------------------------------------------ tools for poses

func s(name: String, target: float, fast := 4.0, calm := 0.7) -> float:
	if not _swing.has(name) or _delta <= 0.0:
		_swing[name] = [target, 0.0]
		return target
	var now: Array = _swing[name]
	var w := TAU * fast
	var v: float = (now[1] + w * w * (target - now[0]) * _delta) / (1.0 + 2.0 * calm * w * _delta + w * w * _delta * _delta)
	now[1] = v
	now[0] += v * _delta
	return now[0]


## Turns a bone from how it lies in the model.
func turn(bone: String, x: float, y := 0.0, z := 0.0) -> void:
	bones.set_bone_pose_rotation(_joint[bone], Quaternion.from_euler(Vector3(x, y, z)))


## Moves a joint from where it is in the model.
func shift(bone: String, by: Vector3) -> void:
	bones.set_bone_pose_position(_joint[bone], (_rest[bone] as Vector3) - (_parent[bone] as Vector3) + by)


func grow(bone: String, much: Vector3) -> void:
	bones.set_bone_pose_scale(_joint[bone], much.clampf(0.001, 20.0))


## Points a chain of bones: for each one the way it points in the model and the way it shall point now, both in the space of the first
## one's parent. Gives back how the last one is turned.
func aim(chain: Array, from: Array, to: Array) -> Basis:
	var before := Basis.IDENTITY
	for i in chain.size():
		var now := Basis(Quaternion((from[i] as Vector3).normalized(), (to[i] as Vector3).normalized()))
		bones.set_bone_pose_rotation(_joint[chain[i]], (before.transposed() * now).orthonormalized().get_rotation_quaternion())
		before = now
	return before


## Where a leg of this phase (0 to 1) swings to: x from 1 (ahead) to -1 (behind) while it carries, y how far it is lifted while it comes back.
static func stride(phase: float, swing := 0.42) -> Vector2:
	phase = fposmod(phase, 1.0)
	if phase < swing:
		var t := phase / swing
		return Vector2(-cos(t * PI), sin(t * PI))
	return Vector2(1.0 - 2.0 * (phase - swing) / (1.0 - swing), 0.0)


## A place on it for something it wears (the frog king's crown): what is put there, in the measures of its model, goes
## with the bone.
func worn(bone: String) -> Node3D:
	var held := BoneAttachment3D.new()
	held.bone_name = bone
	bones.add_child(held)
	var on := Node3D.new()
	on.position = -(_rest[bone] as Vector3)
	held.add_child(on)
	return on
