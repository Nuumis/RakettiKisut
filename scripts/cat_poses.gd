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
	return {"stand": stand, "sit": sit, "wash": wash, "loaf": loaf, "sleep": sleep, "stretch": stretch}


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
static func _shoulder(j: Array, hips: Vector3, bends: Array, lean: float) -> Vector3:
	var at := hips
	var tip := 0.0
	var line := [Bone.HIPS, Bone.SPINE, Bone.WAIST, Bone.CHEST, Bone.ARM_L]
	for i in 4:
		tip += float(bends[i]) * lean
		at += Basis(Vector3.RIGHT, tip) * (Vector3(j[line[i + 1]]) - Vector3(j[line[i]]))
	return at
