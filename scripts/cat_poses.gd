extends RefCounted
## The ways a cat can hold itself, as lists of numbers that walking_cat.gd can
## glide between: how the back is bent, where the four paws are, how the tail
## goes. They are worked out for each build, as a fat cat sits higher than a thin one.
##
## Angles are in radians: forward and up is plus. Places are in metres from the
## point where the cat stands; -z is forward.

const Shape := preload("res://scripts/cat_shape.gd")
const Bone := Shape.Bone

enum K {
	HIP_Y, HIP_Z, HIP_PITCH, HIP_ROLL,
	## How much more each part of the back is bent than the one behind it.
	SPINE, WAIST, CHEST,
	## The back bent to the side, for curling up.
	CURL,
	## How neck and head are held, however the body lies.
	NECK, HEAD, HEAD_YAW, HEAD_ROLL,
	## The paws: where, and how they are tipped.
	HAND_LX, HAND_LY, HAND_LZ, HAND_LT, HAND_RX, HAND_RY, HAND_RZ, HAND_RT,
	FOOT_LX, FOOT_LY, FOOT_LZ, FOOT_LT, FOOT_RX, FOOT_RY, FOOT_RZ, FOOT_RT,
	## The tail: how steeply it leaves the body, how each piece of it bends on up,
	## which way it goes and how it turns, and the hook at its end.
	TAIL_UP, TAIL_BEND, TAIL_YAW, TAIL_TURN, TAIL_HOOK,
	## The edges of the upper and the lower eyelid: 1 is right up, -1 right down.
	LID, LID_LOW,
	## Ears laid back.
	EARS,
	## How much wider than standing the flanks are.
	SPREAD,
	# ---- From here on: for cats that use their paws (cat_works/). All are 0 in the old poses.
	## The upper body turned and bent to its right side, the hips moved and turned.
	TWIST, LEAN, HIP_X, HIP_TURN,
	## How much rounder the belly is, how much shorter the body when it sits down into itself,
	## and how much thicker the neck between breast and head.
	BELLY, SQUASH, RUFF,
	## 1: the tail lies on the ground, whatever its numbers say. And how it is rolled over.
	FLOOR, TAIL_ROLL,
	## The knees and the toes of the hind legs turned outward, and the toes lifted.
	KNEES, FEET_OUT, TOES,
	## The head turned to its right and tipped to its right shoulder, and where its eyes look.
	FACE_X, FACE_TIP, EYE_X, EYE_Y,
	## The mouth open.
	MOUTH,
	## The whole cat, feet and all, turned to its right on the spot.
	TURN,
	COUNT,
}

static var _made := {}


static func of(build: String, made: Dictionary) -> Dictionary:
	if not _made.has(build):
		_made[build] = _think(made)
	return _made[build]


static func _think(made: Dictionary) -> Dictionary:
	var j: Array = made["joints"]
	var b: Dictionary = made["numbers"]
	var leg: float = b["leg"]
	var long: float = b["long"]
	var thick := lerpf(1.0, b["fat"], 0.8)
	var arm := _far(j, Bone.ARM_L, Bone.FOREARM_L) + _far(j, Bone.FOREARM_L, Bone.HAND_L)

	var stand := PackedFloat32Array()
	stand.resize(K.COUNT)
	_fill(stand, {K.HIP_Y: j[Bone.HIPS].y - 0.006 * leg, K.HIP_Z: j[Bone.HIPS].z,
			K.TAIL_UP: -0.55, K.TAIL_BEND: 0.20, K.TAIL_HOOK: 0.12, K.LID: 1.0, K.LID_LOW: -1.0})
	_paw(stand, 0, Vector3(j[Bone.HAND_L].x, 0.0, j[Bone.HAND_L].z), 0.0)
	_paw(stand, 2, Vector3(j[Bone.TOES_L].x, 0.0, j[Bone.TOES_L].z), 0.0)

	# Sitting: the rump is on the ground and the back rises just so far that the
	# front legs stand straight under the chest.
	var sit := stand.duplicate()
	var rump := 0.074 * thick
	var seat := 0.066 * long
	var want := arm * 0.985 + 0.034
	var bends := [1.02, 0.02, -0.26, -0.34]
	var lean := 1.0
	var low := 0.2
	var high := 1.5
	var shoulder := Vector3.ZERO
	for k in 24:
		lean = (low + high) * 0.5
		shoulder = _shoulder(j, Vector3(0.0, rump, seat), bends, lean)
		if shoulder.y < want:
			low = lean
		else:
			high = lean
	_fill(sit, {K.HIP_Y: rump, K.HIP_Z: seat, K.HIP_PITCH: bends[0] * lean, K.SPINE: bends[1] * lean, K.WAIST: bends[2] * lean,
			K.CHEST: bends[3] * lean, K.NECK: 0.22, K.TAIL_UP: -0.04, K.TAIL_BEND: 0.0, K.TAIL_YAW: 1.45, K.TAIL_TURN: 0.47, K.TAIL_HOOK: 0.0, K.SPREAD: 0.32})
	_paw(sit, 0, Vector3(-0.025, 0.0, shoulder.z - 0.004), 0.0)
	_paw(sit, 2, Vector3(j[Bone.TOES_L].x * 0.96, 0.0, seat - 0.070 * leg), 1.0)

	# Washing: sitting, with one front paw at the mouth and the head bent to it.
	var wash := sit.duplicate()
	_fill(wash, {K.NECK: -0.25, K.HEAD: -0.42, K.HEAD_YAW: 0.18, K.HEAD_ROLL: 0.10, K.EARS: 0.12,
			K.HAND_LX: -0.010, K.HAND_LY: shoulder.y + 0.010, K.HAND_LZ: shoulder.z - 0.085 * lerpf(1.0, leg, 0.5), K.HAND_LT: 0.9})

	# A loaf: lying on its belly with the paws tucked in under the chest.
	var loaf := stand.duplicate()
	_fill(loaf, {K.HIP_Y: 0.086 * thick, K.HIP_Z: 0.085 * long, K.HIP_PITCH: 0.08, K.SPINE: 0.02, K.WAIST: -0.04, K.CHEST: 0.02, K.NECK: 0.05,
			K.TAIL_UP: -0.60, K.TAIL_BEND: 0.12, K.TAIL_YAW: 1.40, K.TAIL_TURN: 0.44, K.TAIL_HOOK: 0.0, K.LID: 0.50, K.SPREAD: 0.16})
	_paw(loaf, 0, Vector3(-0.024, 0.0, j[Bone.ARM_L].z - 0.036), 0.25)
	_paw(loaf, 2, Vector3(j[Bone.TOES_L].x * 1.35, 0.0, 0.085 * long - 0.055 * leg), 1.05)

	# Asleep: curled up on its side, nose by the tail.
	var sleep := loaf.duplicate()
	_fill(sleep, {K.HIP_Y: 0.084 * thick, K.HIP_Z: 0.02, K.HIP_PITCH: 0.0, K.HIP_ROLL: 0.15, K.SPINE: 0.0, K.WAIST: 0.0, K.CHEST: 0.0, K.CURL: 0.60,
			K.NECK: -1.40, K.HEAD: 0.02, K.HEAD_YAW: 0.85, K.HEAD_ROLL: 0.20, K.TAIL_UP: -0.60, K.TAIL_BEND: 0.12, K.TAIL_YAW: -0.7, K.TAIL_TURN: -0.50,
			K.LID: -0.46, K.LID_LOW: -0.54, K.EARS: 0.15})

	# A long stretch: the front far down, the rump high up.
	var stretch := stand.duplicate()
	_fill(stretch, {K.HIP_Y: j[Bone.HIPS].y + 0.010 * leg, K.HIP_Z: j[Bone.HIPS].z - 0.005, K.HIP_PITCH: -0.30, K.SPINE: -0.16, K.WAIST: -0.10, K.CHEST: 0.12,
			K.NECK: 0.12, K.HEAD: 0.12, K.TAIL_UP: 0.95, K.TAIL_BEND: 0.10, K.TAIL_HOOK: 0.2, K.LID: -0.40, K.LID_LOW: -0.50, K.EARS: 0.35})
	_paw(stretch, 0, Vector3(j[Bone.HAND_L].x, 0.0, j[Bone.HAND_L].z - 0.135 * leg), 0.6)

	var all := {"stand": stand, "sit": sit, "wash": wash, "loaf": loaf, "sleep": sleep, "stretch": stretch}
	_think_paws(all, j, b)
	return all


## The poses that leave the front paws free. In all of them these hang before the breast
## with their wrists bent, as those of a cat that begs, until a work needs them.
static func _think_paws(all: Dictionary, j: Array, b: Dictionary) -> void:
	var leg: float = b["leg"]
	var long: float = b["long"]
	var thick := lerpf(1.0, b["fat"], 0.8)
	var foot: Vector3 = j[Bone.TOES_L]

	# Up on its haunches: the rump and the whole hind feet on the ground, the knees out
	# to the sides and the round belly between them.
	var upright: PackedFloat32Array = all["stand"].duplicate()
	var bends := [1.32, 0.16, -0.08, -0.26]
	var hips := Vector3(0.0, 0.074 * thick, 0.034 * long)
	_back(upright, hips, bends)
	_fill(upright, {K.NECK: 0.18, K.SPREAD: 0.50, K.BELLY: 0.26, K.SQUASH: 0.12, K.RUFF: 0.22, K.FLOOR: 1.0, K.KNEES: 0.75, K.FEET_OUT: 0.40,
			K.TAIL_UP: -0.10, K.TAIL_BEND: 0.0, K.TAIL_YAW: 0.75, K.TAIL_TURN: 0.36, K.TAIL_HOOK: 0.0})
	_paw(upright, 2, Vector3(foot.x * 1.62, 0.0, hips.z - 0.112 * leg), 1.0)
	_beg(upright, j, b, hips, bends)
	all["upright"] = upright

	# On its hind legs, with the tail as a third one. The knees stay bent and the rump low.
	var standing: PackedFloat32Array = all["stand"].duplicate()
	bends = [1.26, 0.20, -0.04, -0.24]
	hips = Vector3(0.0, 0.168 * leg, 0.034)
	_back(standing, hips, bends)
	_fill(standing, {K.NECK: 0.16, K.SPREAD: 0.32, K.BELLY: 0.24, K.SQUASH: 0.10, K.RUFF: 0.22, K.FLOOR: 1.0, K.KNEES: 0.42, K.FEET_OUT: 0.30,
			K.TAIL_UP: -0.85, K.TAIL_BEND: 0.16, K.TAIL_YAW: 0.25, K.TAIL_TURN: 0.10, K.TAIL_HOOK: 0.10})
	_paw(standing, 2, Vector3(foot.x * 1.34, 0.0, hips.z - 0.050 * leg), 0.62)
	_beg(standing, j, b, hips, bends)
	all["standing"] = standing

	# On a bench, as a soft toy sits: the back against the rest, the hind legs straight ahead
	# over the edge with the soles to be seen.
	var chair: PackedFloat32Array = upright.duplicate()
	bends = [1.50, 0.08, -0.10, -0.28]
	hips = Vector3(0.0, 0.072 * thick, 0.022)
	_back(chair, hips, bends)
	_fill(chair, {K.SPREAD: 0.44, K.KNEES: 0.25, K.FEET_OUT: 0.30, K.TOES: 0.95, K.TAIL_UP: -0.04, K.TAIL_YAW: 1.45, K.TAIL_TURN: 0.46})
	_paw(chair, 2, Vector3(foot.x * 1.30, 0.034, hips.z - 0.190 * leg), 1.95)
	_beg(chair, j, b, hips, bends)
	all["chair"] = chair

	# On its back with the head toward +z: flat in the hay, and as steep as in a deck chair.
	# walking_cat.gd mixes the two by its `slope`. The feet stand, the knees are up.
	var flat: PackedFloat32Array = chair.duplicate()
	bends = [2.94, 0.10, 0.02, -0.12]
	hips = Vector3(0.0, 0.062 * thick, -0.030 * long)
	_back(flat, hips, bends)
	_fill(flat, {K.NECK: 1.10, K.HEAD: 0.74, K.SPREAD: 0.34, K.BELLY: 0.20, K.SQUASH: 0.06, K.RUFF: 0.10, K.KNEES: 0.35, K.FEET_OUT: 0.20, K.TOES: 0.0,
			K.FLOOR: 1.0, K.TAIL_ROLL: PI, K.TAIL_UP: -0.10, K.TAIL_BEND: 0.03, K.TAIL_YAW: 2.55, K.TAIL_TURN: -0.16, K.TAIL_HOOK: 0.12})
	_paw(flat, 2, Vector3(foot.x * 1.30, 0.0, hips.z - 0.165 * leg), 1.0)
	_beg(flat, j, b, hips, bends)
	all["back_flat"] = flat
	var steep: PackedFloat32Array = flat.duplicate()
	bends = [2.30, 0.04, -0.06, -0.16]
	hips = Vector3(0.0, 0.074 * thick, 0.010)
	_back(steep, hips, bends)
	_fill(steep, {K.NECK: 0.42, K.HEAD: 0.22, K.TOES: 0.60, K.TAIL_YAW: 1.52, K.TAIL_TURN: 0.20, K.TAIL_UP: 0.02, K.FLOOR: 1.0, K.TAIL_BEND: 0.03, K.TAIL_HOOK: 0.20})
	_paw(steep, 2, Vector3(foot.x * 1.30, 0.075, hips.z - 0.195 * leg), 1.60)
	_beg(steep, j, b, hips, bends)
	all["back_steep"] = steep

	# Looking over an edge whose top is at its middle: the chin on it, a paw on either side.
	# The rest of the cat stands behind and below.
	var peek: PackedFloat32Array = standing.duplicate()
	bends = [1.20, 0.10, -0.06, -0.20]
	hips = Vector3(0.0, 0.0, 0.0)
	var big: float = b["head"]
	# Where the middle of the head comes to, and from that where the hips must be.
	var skull := _shoulder(j, hips, bends, 1.0, 0.9) - Basis(Vector3.RIGHT, 1.04) * (Vector3(j[Bone.ARM_L]) - Vector3(j[Bone.CHEST])) \
			+ Basis(Vector3.RIGHT, 1.04) * (Vector3(j[Bone.NECK]) - Vector3(j[Bone.CHEST])) + Basis(Vector3.RIGHT, 0.10) * (Vector3(j[Bone.HEAD]) - Vector3(j[Bone.NECK])) \
			+ Vector3(0.0, 0.030, -0.034) * big
	hips = Vector3(0.0, 0.074 * big - skull.y, 0.096 * big - skull.z)
	_back(peek, hips, bends)
	_fill(peek, {K.NECK: 0.10, K.SQUASH: 0.10, K.FLOOR: 0.0, K.TAIL_UP: -0.42, K.TAIL_BEND: 0.13, K.KNEES: 0.2})
	_paw(peek, 0, Vector3(-0.112 * big, 0.0, 0.004), -0.35)
	_paw(peek, 2, Vector3(foot.x * 1.2, hips.y - 0.17 * leg, hips.z - 0.05 * leg), 0.62)
	all["peek"] = peek


## On its back, `slope` between flat (0) and as in a deck chair (1).
static func leaning(poses: Dictionary, slope: float) -> PackedFloat32Array:
	var mixed: PackedFloat32Array = poses["back_flat"].duplicate()
	var steep: PackedFloat32Array = poses["back_steep"]
	for i in K.COUNT:
		mixed[i] = lerpf(mixed[i], steep[i], slope)
	return mixed


## The hips at `hips` and the back bent like this.
static func _back(pose: PackedFloat32Array, hips: Vector3, bends: Array) -> void:
	_fill(pose, {K.HIP_Y: hips.y, K.HIP_Z: hips.z, K.HIP_PITCH: bends[0], K.SPINE: bends[1], K.WAIST: bends[2], K.CHEST: bends[3]})


## The front paws hang before the breast.
static func _beg(pose: PackedFloat32Array, j: Array, b: Dictionary, hips: Vector3, bends: Array) -> void:
	var tip := 0.0
	for bend: float in bends:
		tip += bend
	var ahead := 0.008 + 0.085 * lerpf(1.0, b["fat"], 0.7) + 0.026
	var at := _shoulder(j, hips, bends, 1.0, 1.0 - pose[K.SQUASH]) + Basis(Vector3.RIGHT, tip - PI * 0.5) * Vector3(-0.034, -0.062 * float(b["leg"]), -ahead)
	_paw(pose, 0, at, tip - PI * 0.5 - 1.15)


static func _fill(pose: PackedFloat32Array, numbers: Dictionary) -> void:
	for k: int in numbers:
		pose[k] = numbers[k]


## Sets a pair of paws: the left one is told, the right one is its mirror picture.
static func _paw(pose: PackedFloat32Array, pair: int, at: Vector3, tip: float) -> void:
	for side in 2:
		var first := K.HAND_LX + (pair + side) * 4
		pose[first] = at.x if side == 0 else -at.x
		pose[first + 1] = at.y
		pose[first + 2] = at.z
		pose[first + 3] = tip


static func _far(j: Array, a: int, c: int) -> float:
	return Vector3(j[a]).distance_to(j[c])


## Where the shoulders come when the hips are at `hips` and the back is bent so.
static func _shoulder(j: Array, hips: Vector3, bends: Array, lean: float, long := 1.0) -> Vector3:
	var at := hips
	var tip := 0.0
	var line := [Bone.HIPS, Bone.SPINE, Bone.WAIST, Bone.CHEST, Bone.ARM_L]
	for i in 4:
		tip += float(bends[i]) * lean
		at += Basis(Vector3.RIGHT, tip) * (Vector3(j[line[i + 1]]) - Vector3(j[line[i]])) * (long if i == 1 or i == 2 else 1.0)
	return at
