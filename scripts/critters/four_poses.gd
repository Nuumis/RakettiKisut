extends RefCounted
## The ways an animal with four legs can hold itself, as lists of numbers that four_legs.gd
## glides between: how high the hips are, how the back is bent, where the feet stand, how the
## head and the tail are held. They are worked out from the bones of each model, so that a
## rabbit sits down on its rump, a deer folds its legs under it, and the mouth of
## each comes down to the grass when it eats.
##
## Angles are in radians: nose up and turned to the left is plus. Places are in metres from the
## point where the animal stands; -z is forward.

const Clay := preload("res://scripts/clay.gd")

enum K {
	## The hips: where, and how the whole back is turned there.
	HIP_X, HIP_Y, HIP_Z, YAW, PITCH, ROLL,
	## The back rounded like a bridge (or hollow, if less than zero), and bent to the left.
	BOW, CURL,
	## Neck and head are held like this however the body lies (sideways: against the chest).
	NECK, NECK_YAW, HEAD, HEAD_YAW, HEAD_ROLL, JAW,
	## Ears laid back, and hanging out to the sides.
	EARS, SPLAY,
	## The tail: how much it is raised at its root and bent on up at each joint, and the same to the left.
	TAIL_UP, TAIL_BEND, TAIL_YAW, TAIL_TURN,
	## The edges of the upper and the lower eyelid (1 is right up, -1 right down), and where the eyes look.
	LID, LID_LOW, GAZE_X, GAZE_Y,
	## How much wider the flanks are than standing, and how much the breath fills them.
	SPREAD, BREATH,
	## Elbows and knees turned out.
	ELBOWS, KNEES,
	## The whole animal up in the air, and turned round to the left.
	LIFT, SPIN,
	## From here on six numbers for each foot (front left, front right, hind left, hind right): where it
	## stands (x, y, z), how its toes are tipped, how the joint above them is folded, and how flat the heel lies.
	FEET,
}
const EACH := 6
const COUNT := K.FEET + 4 * EACH


## The bones of a model, and which is which.
class Rig:
	var names := PackedStringArray()
	var parents := PackedInt32Array()
	## Where each joint is while the animal stands as it was made, and the same counted from its parent.
	var rest: Array[Vector3] = []
	var offsets: Array[Vector3] = []
	var back: Array[int] = []
	var neck: Array[int] = []
	var head := -1
	var jaw := -1
	var ears: Array[int] = []
	var tips: Array[int] = []
	var tail: Array[int] = []
	## How thick the tail is at each of its joints, and at its end.
	var fat := PackedFloat32Array()
	## For each leg: shoulder, elbow, wrist and toes (or hip, knee, heel and toes). -1: it has no joint at the toes.
	var legs: Array = []
	## The spot on the ground over which each foot rolls, and how high the paw is.
	var soles: Array[Vector3] = []
	var pads := PackedFloat32Array()
	## How far each leg can reach from its first joint to that spot.
	var reach := PackedFloat32Array()
	var mouth := Vector3.ZERO
	var top := Vector3.ZERO
	## Where somebody can sit on its back.
	var seat := Vector3.ZERO
	## How far the belly is under the first and the last joint of the back.
	var under_hips := 0.1
	var under_chest := 0.1
	## How high the hips stand: what steps and speeds are measured with.
	var leg := 0.3

	func at(bone: String) -> int:
		return names.find(bone)


static var _rigs := {}
static var _made := {}


static func rig(model: String) -> Rig:
	if _rigs.has(model):
		return _rigs[model]
	var r := Rig.new()
	var mesh := Clay.mesh(model)
	var marks: Dictionary = mesh.get_meta("marks")
	for entry: Array in mesh.get_meta("bones"):
		r.names.append(entry[0])
		r.parents.append(int(entry[1]))
		var place := Vector3(entry[2][0], entry[2][1], entry[2][2])
		r.offsets.append(place - (r.rest[int(entry[1])] if int(entry[1]) >= 0 else Vector3.ZERO))
		r.rest.append(place)
	for bone in ["hips", "loin", "waist", "chest"]:
		if r.at(bone) >= 0:
			r.back.append(r.at(bone))
	for bone in ["neck", "neck2"]:
		if r.at(bone) >= 0:
			r.neck.append(r.at(bone))
	r.head = r.at("head")
	r.jaw = r.at("jaw")
	for side in ["l", "r"]:
		if r.at("ear_" + side) >= 0:
			r.ears.append(r.at("ear_" + side))
		if r.at("ear2_" + side) >= 0:
			r.tips.append(r.at("ear2_" + side))
	var k := 1
	while r.at("tail" if k == 1 else "tail%d" % k) >= 0:
		r.tail.append(r.at("tail" if k == 1 else "tail%d" % k))
		r.fat.append(_spot(marks, "under_" + r.names[r.tail[k - 1]], Vector3.ZERO).y)
		k += 1
	r.fat.append(r.fat[-1] * 0.3 if not r.fat.is_empty() else 0.0)
	for bones: Array in [["arm_", "fore_", "hand_", "toe_"], ["thigh_", "shin_", "foot_", "claw_"]]:
		for side in ["l", "r"]:
			var leg: Array[int] = []
			for bone: String in bones:
				leg.append(r.at(bone + side))
			r.legs.append(leg)
			var last: int = leg[3] if leg[3] >= 0 else leg[2]
			var sole: Array = marks.get("sole_" + r.names[last], [r.rest[last].x, 0.03, r.rest[last].z])
			r.soles.append(Vector3(sole[0], 0.0, sole[2]))
			r.pads.append(sole[1])
			var whole := r.offsets[leg[1]].length() + r.offsets[leg[2]].length()
			r.reach.append(whole + (r.offsets[leg[3]].length() + r.rest[leg[3]].y if leg[3] >= 0 else r.rest[leg[2]].y))
	r.mouth = _spot(marks, "mouth", r.rest[r.head])
	r.top = _spot(marks, "top", r.rest[r.head])
	r.seat = _spot(marks, "seat", Vector3(0.0, r.rest[r.back[1]].y + 0.1, r.rest[r.back[1]].z))
	r.under_hips = _spot(marks, "under_hips", Vector3(0.0, 0.1, 0.0)).y
	r.under_chest = _spot(marks, "under_chest", Vector3(0.0, 0.1, 0.0)).y
	r.leg = r.rest[r.back[0]].y
	_rigs[model] = r
	return r


static func _spot(marks: Dictionary, what: String, otherwise: Vector3) -> Vector3:
	var at: Array = marks.get(what, [])
	return Vector3(at[0], at[1], at[2]) if at.size() == 3 else otherwise


# ------------------------------------------------------------ from numbers to bones

## Puts the back, the neck and the head where the numbers say: `places` and `turns` are seen from the animal.
static func hold(r: Rig, p: PackedFloat32Array, places: Array[Vector3], turns: Array[Basis]) -> void:
	var first := r.back[0]
	var joints := r.back.size() - 1
	places[first] = Vector3(p[K.HIP_X], p[K.HIP_Y] + p[K.LIFT], p[K.HIP_Z])
	turns[first] = Basis.from_euler(Vector3(p[K.PITCH] + p[K.BOW] * 0.5, p[K.YAW] - p[K.CURL] * 0.5, p[K.ROLL]))
	var each := Basis.from_euler(Vector3(-p[K.BOW] / joints, p[K.CURL] / joints, 0.0))
	for i in range(1, r.back.size()):
		var bone := r.back[i]
		var from := r.parents[bone]
		places[bone] = places[from] + turns[from] * r.offsets[bone]
		turns[bone] = turns[from] * each
	var ahead := turns[r.back[joints]].get_euler()
	var many := r.neck.size()
	# (Rolled over on its back, the neck goes along.)
	var over := smoothstep(0.5, 1.2, absf(ahead.z))
	for i in many:
		var bone := r.neck[i]
		var from := r.parents[bone]
		var part := float(i + 1) / many
		places[bone] = places[from] + turns[from] * r.offsets[bone]
		turns[bone] = Basis.from_euler(Vector3(lerpf(ahead.x, p[K.NECK], 0.45 + 0.55 * part), ahead.y + p[K.NECK_YAW] * part, lerpf(ahead.z * 0.5 * (1.0 - part), lerpf(ahead.z, p[K.HEAD_ROLL], 0.5 * part), over)))
	var from := r.parents[r.head]
	places[r.head] = places[from] + turns[from] * r.offsets[r.head]
	turns[r.head] = Basis.from_euler(Vector3(p[K.HEAD], ahead.y + p[K.HEAD_YAW], p[K.HEAD_ROLL]))


# ------------------------------------------------------------ the poses

## All poses of a model. `n` are the numbers of its species (see NUMBERS in four_legs.gd).
static func of(model: String, n: Dictionary) -> Dictionary:
	if not _made.has(model):
		_made[model] = _think(rig(model), n)
	return _made[model]


static func _think(r: Rig, n: Dictionary) -> Dictionary:
	var stand := PackedFloat32Array()
	stand.resize(COUNT)
	var hips := r.rest[r.back[0]]
	var chest := r.rest[r.back[r.back.size() - 1]]
	fill(stand, {K.HIP_Y: hips.y, K.HIP_Z: hips.z, K.LID: 1.0, K.LID_LOW: -1.0})
	fill(stand, n["stand"])
	for k in 4:
		foot(stand, k, r.soles[k])

	# Eating: the neck goes down, and as much of the chest as is needed for the mouth to reach the grass.
	var eat := stand.duplicate()
	fill(eat, {K.LID: 0.72, K.EARS: 0.10})
	fill(eat, n["eat"])
	var bow_down: Vector2 = n["graze"]
	var low := 0.0
	var high := 1.0
	var dip := 0.0
	for turn in 2:
		low = 0.0
		high = 1.0
		for i in 14:
			var part := (low + high) * 0.5
			if turn == 0:
				eat[K.NECK] = stand[K.NECK] - bow_down.x * part
				eat[K.HEAD] = stand[K.HEAD] - bow_down.y * part
			else:
				dip = part
				_dip(r, stand, eat, dip * float(n["dip"]))
			if _mouth(r, eat).y > 0.010:
				low = part
			else:
				high = part
		if high < 1.0:
			break
	var drink := eat.duplicate()
	fill(drink, {K.LID: 0.55, K.HEAD: eat[K.HEAD] * 0.82})
	fill(drink, n["drink"])

	# Sitting: the rump is on the ground, and the back rises until the front legs stand straight.
	var sit := stand.duplicate()
	var seat: float = hips.z + float(n["seat"]) * r.leg
	fill(sit, {K.HIP_Y: r.under_hips * float(n["rump"]), K.HIP_Z: seat, K.BOW: 0.35, K.SPREAD: 0.16, K.KNEES: 0.35})
	fill(sit, n["sit"])
	low = 0.0
	high = 1.5
	var shoulder := Vector3.ZERO
	for i in 16:
		sit[K.PITCH] = (low + high) * 0.5
		shoulder = _joint_of(r, sit, 0)
		if shoulder.y < r.reach[0] * float(n["sit_reach"]):
			low = sit[K.PITCH]
		else:
			high = sit[K.PITCH]
	var under := r.soles[0].z - r.rest[r.legs[0][0]].z
	for k in 2:
		foot(sit, k, Vector3(r.soles[k].x * float(n["sit_narrow"]), 0.0, shoulder.z + under * 0.6))
		foot(sit, k + 2, Vector3(r.soles[k + 2].x * 1.12, 0.0, seat - float(n["sit_feet"]) * r.leg), 0.0, 0.0, 1.0)

	# Lying on its belly like a sphinx, or with the legs folded under it.
	var lie := stand.duplicate()
	var folded: bool = n["hooves"]
	fill(lie, {K.HIP_Y: r.under_hips * 0.96, K.SPREAD: 0.10, K.KNEES: 0.55, K.ELBOWS: 0.30, K.LID: 0.80})
	fill(lie, n["lie"])
	lie[K.PITCH] = asin(clampf((r.under_chest * float(n["lie_chest"]) - lie[K.HIP_Y] - (chest.y - hips.y)) / maxf(chest.distance_to(hips), 0.01), -0.5, 0.5))
	var elbow := _joint_of(r, lie, 0)
	for k in 2:
		var side := signf(r.soles[k].x)
		if folded:
			# The knee is on the ground in front of the chest and the hoof under it.
			foot(lie, k, Vector3(r.soles[k].x * 0.9, r.pads[k] * 0.2, elbow.z + r.leg * 0.02), -1.2, -2.45)
			foot(lie, k + 2, Vector3(r.soles[k + 2].x * 1.5, 0.0, hips.z - r.leg * 0.34), 0.0, 0.0, 1.0)
		else:
			foot(lie, k, Vector3(r.soles[k].x + side * r.leg * 0.02, 0.0, elbow.z - r.reach[k] * float(n["lie_paws"])))
			foot(lie, k + 2, Vector3(r.soles[k + 2].x * 1.25, 0.0, hips.z - r.leg * float(n["lie_feet"])), 0.0, 0.0, 1.0)

	# Asleep: curled up, the nose by the tail, or the head laid back along the side.
	var sleep := lie.duplicate()
	fill(sleep, {K.LID: -0.46, K.LID_LOW: -0.54, K.EARS: 0.25, K.CURL: 1.5, K.HEAD_YAW: 1.0, K.NECK_YAW: 0.7, K.NECK: -0.7, K.HEAD: -0.15,
			K.TAIL_YAW: -0.9, K.TAIL_TURN: -0.55, K.TAIL_UP: -0.25})
	fill(sleep, n["sleep"])
	# The legs go along with the ends of the bent back.
	var flat := _room(r)
	var bent := _room(r)
	hold(r, lie, flat[0], flat[1])
	hold(r, sleep, bent[0], bent[1])
	for k in 4:
		var end := r.back[0 if k > 1 else r.back.size() - 1]
		var first := K.FEET + k * EACH
		var off: Vector3 = Vector3(lie[first], 0.0, lie[first + 2]) - flat[0][end]
		var heading: float = (bent[1][end] as Basis).get_euler().y
		var tucked := (0.72 if k < 2 else 0.95) if not folded else 1.0
		off = Vector3(off.x * 0.92, 0.0, off.z * tucked).rotated(Vector3.UP, heading)
		sleep[first] = bent[0][end].x + off.x
		sleep[first + 2] = bent[0][end].z + off.z

	# Watchful: the neck up, the ears up, the eyes wide.
	var alert := stand.duplicate()
	fill(alert, {K.NECK: 0.18, K.EARS: -0.12, K.LID: 1.0})
	if n["alert_up"] > 0.0:
		# On its hind legs, to see better.
		alert = sit.duplicate()
		fill(alert, {K.HIP_Y: r.under_hips * 1.12, K.PITCH: n["alert_up"], K.EARS: -0.12, K.BOW: 0.25, K.NECK: 0.40, K.LID: 1.0})
		fill(alert, n["alert"])
		shoulder = _joint_of(r, alert, 0)
		for k in 2:
			foot(alert, k, Vector3(r.soles[k].x * 0.62, shoulder.y - r.reach[k] * 0.66, shoulder.z - r.reach[k] * 0.34), -0.9, -0.3)
	fill(alert, n["alert"])
	if n["eat_up"]:
		# It sits up and holds what it eats between its paws.
		eat = alert.duplicate()
		fill(eat, {K.NECK: alert[K.NECK] - 0.25, K.HEAD: -0.30, K.EARS: 0.0, K.LID: 0.85})
		fill(eat, n["eat"])
		var lips := _mouth(r, eat)
		for k in 2:
			foot(eat, k, lips + Vector3(signf(r.soles[k].x) * r.pads[k] * 0.9, -r.pads[k] * 1.1, -r.pads[k] * 0.7), -1.35, -0.3)
	return {"": stand, "eat": eat, "drink": drink, "sit": sit, "lie": lie, "sleep": sleep, "alert": alert}


## The chest goes down by `much` (radians of the back), the front legs bend and stand a little apart.
static func _dip(r: Rig, stand: PackedFloat32Array, pose: PackedFloat32Array, much: float) -> void:
	pose[K.PITCH] = stand[K.PITCH] - much
	pose[K.ELBOWS] = much * 0.8
	for k in 2:
		pose[K.FEET + k * EACH] = r.soles[k].x * (1.0 + much * 1.1)
		pose[K.FEET + k * EACH + 2] = r.soles[k].z - r.leg * much * 0.25


static func fill(pose: PackedFloat32Array, numbers: Dictionary) -> void:
	for k: int in numbers:
		pose[k] = numbers[k]


static func foot(pose: PackedFloat32Array, k: int, at: Vector3, tip := 0.0, fold := 0.0, flat := 0.0) -> void:
	var first := K.FEET + k * EACH
	pose[first] = at.x
	pose[first + 1] = at.y
	pose[first + 2] = at.z
	pose[first + 3] = tip
	pose[first + 4] = fold
	pose[first + 5] = flat


static func _room(r: Rig) -> Array:
	var places: Array[Vector3] = []
	var turns: Array[Basis] = []
	places.resize(r.rest.size())
	turns.resize(r.rest.size())
	return [places, turns]


## The pose in which the mouth is `high` metres over the ground, from standing toward grazing; or, for a small one,
## stretched up toward it. For food in somebody's hand. Returns [pose, where the mouth is then].
static func mouth_at(r: Rig, poses: Dictionary, n: Dictionary, high: float) -> Array:
	var stand: PackedFloat32Array = poses[""]
	var pose := stand.duplicate()
	var from := 0.0
	var to := 1.0
	var down := _mouth(r, stand).y > high
	if n["eat_up"] and down:
		return [pose, _mouth(r, pose)]
	for i in 12:
		var part := (from + to) * 0.5
		if down:
			for k: int in [K.NECK, K.HEAD, K.PITCH, K.ELBOWS]:
				pose[k] = lerpf(stand[k], poses["eat"][k], part)
			if n["nose_up"]:
				# (Antlers stay back, away from who holds the food.)
				pose[K.HEAD] = stand[K.HEAD] + 0.12
		else:
			pose[K.NECK] = stand[K.NECK] + 0.75 * part
			pose[K.HEAD] = stand[K.HEAD] - 0.20 * part
			pose[K.PITCH] = stand[K.PITCH] + 0.16 * part
		if (_mouth(r, pose).y > high) == down:
			from = part
		else:
			to = part
	return [pose, _mouth(r, pose)]


static func _mouth(r: Rig, pose: PackedFloat32Array) -> Vector3:
	var room := _room(r)
	hold(r, pose, room[0], room[1])
	return room[0][r.head] + room[1][r.head] * (r.mouth - r.rest[r.head])


## Where the first joint of a leg is.
static func _joint_of(r: Rig, pose: PackedFloat32Array, k: int) -> Vector3:
	var room := _room(r)
	hold(r, pose, room[0], room[1])
	var bone: int = r.legs[k][0]
	var from := r.parents[bone]
	return room[0][from] + room[1][from] * r.offsets[bone]
