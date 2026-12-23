extends RefCounted
## The body of every cat: one unbroken skin over a small skeleton.
##
## A cat is first thought of as soft clay: lumps and rolls that melt into each
## other (`_lumps`). The skin is then laid over the clay in rings: from rump to
## neck, round the head, down each leg, along the tail. Where two parts meet,
## both skins are pulled onto the same melted surface, so no seam is to be seen.
## Every point of the skin follows the bones nearest to it (`_tie`), and
## walking_cat.gd bends the bones.
##
## Each build of cat is made once and shared by all who have it. A cat faces -Z,
## stands on y = 0, and is made standing, with its legs and its tail straight.

## The builds. All numbers are against an ordinary grown cat (1 = the same):
## leg and body length, how round the body is, how thick the limbs are, the
## size of head, ears, eyes and cheeks, length and thickness of the tail, and
## how long the fur is (0: short).
const BUILDS := {
	"cat": {},
	"slim": {"leg": 1.1, "long": 1.08, "fat": 0.86, "limb": 0.88, "head": 0.95, "ear": 1.16, "cheek": 0.86, "tail": 1.12, "brush": 0.86},
	"round": {"leg": 0.88, "long": 1.0, "fat": 1.26, "limb": 1.14, "head": 1.07, "ear": 0.88, "cheek": 1.2, "tail": 0.9, "brush": 1.12},
	"fluffy": {"leg": 0.94, "long": 1.02, "fat": 1.14, "limb": 1.08, "head": 1.04, "ear": 0.94, "cheek": 1.12, "tail": 1.04, "brush": 1.75, "fluff": 1.0},
	"kitten": {"leg": 0.66, "long": 0.66, "fat": 0.84, "limb": 0.96, "head": 0.94, "ear": 0.96, "eye": 1.16, "cheek": 1.0, "tail": 0.62, "brush": 0.92},
}
## Every head is drawn a little larger than life, so that a cat still reads as a
## cat from far off.
const HEAD_BIG := 1.1
const PLAIN := {"leg": 1.0, "long": 1.0, "fat": 1.0, "limb": 1.0, "head": 1.0, "ear": 1.0, "eye": 1.0, "cheek": 1.0, "tail": 1.0, "brush": 1.0, "fluff": 0.0}

## The bones, in the order they are in the skeleton.
enum Bone { HIPS, SPINE, WAIST, CHEST, NECK, HEAD, JAW, EAR_L, EAR_R,
	ARM_L, FOREARM_L, HAND_L, ARM_R, FOREARM_R, HAND_R,
	THIGH_L, SHIN_L, HOCK_L, TOES_L, THIGH_R, SHIN_R, HOCK_R, TOES_R, TAIL }
const TAIL_BONES := 7
const PARENTS := [-1, 0, 1, 2, 3, 4, 5, 5, 5, 3, 9, 10, 3, 12, 13, 0, 15, 16, 17, 0, 19, 20, 21, 0, 23, 24, 25, 26, 27, 28]

## What part of the cat a point of the skin is on; cat.gdshader paints by it.
enum Part { BODY, HEAD, FORELEG, HINDLEG, TAIL, EAR, WHISKER }

## How far the pull of a leg reaches into the body, in metres.
const TIE := 0.016

static var _made := {}


## A piece of clay: a ball (its `size` along x, y and z) or a roll from `at` to
## `to`, `thick` at one end and `thin` at the other. `melt` says how softly it
## joins those before it.
class Lump:
	var at: Vector3
	var to: Vector3
	var size: Vector3
	var thick: float
	var thin: float
	var melt: float
	var ball: bool
	var over: float


static func ball(at: Vector3, size: Vector3, melt: float) -> Lump:
	var l := Lump.new()
	l.ball = true
	l.at = at
	l.size = size
	l.melt = melt
	return l


static func roll(at: Vector3, to: Vector3, thick: float, thin: float, melt: float) -> Lump:
	var l := Lump.new()
	l.at = at
	l.to = to
	l.thick = thick
	l.thin = thin
	l.melt = melt
	l.over = 1.0 / maxf(at.distance_squared_to(to), 0.000001)
	return l


# ------------------------------------------------------------ what others ask for

## Everything about one build: the numbers, where the bones are, the skin and
## how it hangs on the bones.
static func of(build: String) -> Dictionary:
	if not _made.has(build):
		var b := PLAIN.duplicate()
		b.merge(BUILDS[build], true)
		b["head"] *= HEAD_BIG
		_made[build] = _make(b)
	return _made[build]


## A new skeleton of this build, with its skin on it.
static func skeleton(build: String) -> Skeleton3D:
	var made := of(build)
	var joints: Array = made["joints"]
	var bones := Skeleton3D.new()
	for i in joints.size():
		bones.add_bone("b%d" % i)
		if PARENTS[i] >= 0:
			bones.set_bone_parent(i, PARENTS[i])
		var rest := Transform3D(Basis.IDENTITY, made["offsets"][i])
		bones.set_bone_rest(i, rest)
		bones.set_bone_pose_position(i, rest.origin)
	if not made.has("skin"):
		made["skin"] = bones.create_skin_from_rest_transforms()
	var body := MeshInstance3D.new()
	body.name = "Skin"
	body.mesh = made["mesh"]
	body.skin = made["skin"]
	body.custom_aabb = AABB(Vector3(-0.4, -0.06, -0.5), Vector3(0.8, 0.9, 1.05))
	bones.add_child(body)
	body.skeleton = ^".."
	return bones


# ------------------------------------------------------------ the clay

## Where every joint is, for a cat of these numbers.
static func _joints(b: Dictionary) -> Array[Vector3]:
	var leg: float = b["leg"]
	var long: float = b["long"]
	var fat: float = b["fat"]
	var head: float = b["head"]
	var up := 0.213 * leg
	var j: Array[Vector3] = []
	j.resize(Bone.TAIL + TAIL_BONES)
	j[Bone.HIPS] = Vector3(0.0, up + 0.018, 0.112 * long)
	j[Bone.SPINE] = Vector3(0.0, up + 0.022, 0.040 * long)
	j[Bone.WAIST] = Vector3(0.0, up + 0.022, -0.030 * long)
	j[Bone.CHEST] = Vector3(0.0, up + 0.018, -0.098 * long)
	j[Bone.NECK] = Vector3(0.0, up + 0.046, -0.098 * long - 0.052)
	j[Bone.HEAD] = j[Bone.NECK] + Vector3(0.0, 0.060 + 0.018 * head, -0.034)
	j[Bone.JAW] = j[Bone.HEAD] + Vector3(0.0, -0.012, -0.050) * head
	for side: int in [0, 1]:
		var s := -1.0 if side == 0 else 1.0
		var x := 0.042 * lerpf(1.0, fat, 0.6) * s
		var arm := Bone.ARM_L + side * 3
		j[arm] = Vector3(x, up - 0.006, -0.108 * long)
		j[arm + 1] = Vector3(x, 0.121 * leg, -0.108 * long + 0.030 * leg)
		j[arm + 2] = Vector3(x, 0.034, -0.108 * long + 0.006 * leg)
		x = 0.048 * lerpf(1.0, fat, 0.6) * s
		var thigh := Bone.THIGH_L + side * 4
		j[thigh] = Vector3(x, up - 0.004, 0.112 * long + 0.008)
		j[thigh + 1] = Vector3(x, 0.132 * leg, 0.112 * long - 0.040 * leg)
		j[thigh + 2] = Vector3(x, 0.064 * leg, 0.112 * long + 0.040 * leg)
		j[thigh + 3] = Vector3(x, 0.015, 0.112 * long + 0.018 * leg)
		j[Bone.EAR_L + side] = _ear_at(b, _head_middle(b, j), s)
	for i in TAIL_BONES:
		j[Bone.TAIL + i] = Vector3(0.0, up + 0.044, 0.112 * long + 0.056 + 0.050 * b["tail"] * i)
	return j


## 1 for legs as short as a kitten's, 0 for those of grown cats.
static func _short(b: Dictionary) -> float:
	return 1.0 - smoothstep(0.66, 0.84, float(b["leg"]))


static func _head_middle(b: Dictionary, j: Array[Vector3]) -> Vector3:
	return j[Bone.HEAD] + Vector3(0.0, 0.030, -0.034) * float(b["head"])


static func _head_size(b: Dictionary) -> Vector3:
	return Vector3(0.108, 0.094, 0.097) * float(b["head"])


static func _ear_at(b: Dictionary, middle: Vector3, side: float) -> Vector3:
	return middle + Vector3(0.061 * side, 0.060, 0.004) * float(b["head"])


## The lumps of each part of the cat: body, head, tail, and the legs of the
## left side (the right side is its mirror picture).
static func _lumps(b: Dictionary, j: Array[Vector3]) -> Dictionary:
	var fat: float = b["fat"]
	var long: float = b["long"]
	var limb: float = b["limb"]
	var big: float = b["head"]
	var fluff: float = b["fluff"]
	var up: float = j[Bone.CHEST].y
	var body: Array[Lump] = [
		ball(Vector3(0.0, up + 0.000, 0.108 * long), Vector3(0.076 * fat, 0.078 * lerpf(1.0, fat, 0.8), 0.090), 0.05),
		ball(Vector3(0.0, up - 0.018, 0.012 * long), Vector3(0.076 * fat, 0.073 * lerpf(1.0, fat, 1.1), 0.114 * long), 0.06),
		ball(Vector3(0.0, up - 0.014, -0.084 * long), Vector3(0.075 * lerpf(1.0, fat, 0.8), 0.085 * lerpf(1.0, fat, 0.7), 0.096), 0.06),
		roll(j[Bone.CHEST] + Vector3(0.0, 0.006, -0.028), j[Bone.HEAD] + Vector3(0.0, 0.004, 0.004), 0.064 * lerpf(1.0, fat, 0.6), 0.051 * lerpf(1.0, big, 0.8), 0.05),
	]
	if fluff > 0.0:
		# A thick collar and a chest full of fur.
		body.append(ball(j[Bone.NECK] + Vector3(0.0, -0.040, -0.026), Vector3(0.072, 0.070, 0.056) * (0.85 + 0.2 * fluff), 0.04))
		body.append(ball(Vector3(0.0, up - 0.044, 0.05 * long), Vector3(0.062, 0.045, 0.09) * (0.8 + 0.25 * fluff), 0.05))

	var m := _head_middle(b, j)
	var size := _head_size(b)
	var cheek: float = b["cheek"]
	var head: Array[Lump] = [
		ball(m, size, 0.04),
		ball(m + Vector3(-0.050, -0.028, 0.004) * big, Vector3(0.058 * cheek, 0.050, 0.062) * big, 0.035),
		ball(m + Vector3(0.050, -0.028, 0.004) * big, Vector3(0.058 * cheek, 0.050, 0.062) * big, 0.035),
		# The muzzle: two soft pads, the chin under them and the bridge of the nose above.
		ball(m + Vector3(-0.019, -0.036, -0.084) * big, Vector3(0.030, 0.023, 0.030) * big, 0.022),
		ball(m + Vector3(0.019, -0.036, -0.084) * big, Vector3(0.030, 0.023, 0.030) * big, 0.016),
		ball(m + Vector3(0.0, -0.060, -0.066) * big, Vector3(0.026, 0.018, 0.030) * big, 0.018),
		ball(m + Vector3(0.0, -0.016, -0.094) * big, Vector3(0.015, 0.012, 0.019) * big, 0.016),
	]
	if fluff > 0.0:
		for side: float in [-1.0, 1.0]:
			head.append(roll(m + Vector3(0.070 * side, -0.030, 0.010) * big, m + Vector3(0.124 * side, -0.066, 0.018) * big, 0.040 * big, 0.010 * big, 0.03))

	var fore: Array[Lump] = [
		roll(j[Bone.ARM_L] + Vector3(0.0, -0.004, 0.0), j[Bone.FOREARM_L], 0.042 * lerpf(1.0, limb, 0.8), 0.029 * limb, 0.03),
		roll(j[Bone.FOREARM_L], j[Bone.HAND_L], 0.027 * limb, 0.0205 * limb, 0.02),
		ball(j[Bone.HAND_L] + Vector3(0.0, -0.016, -0.014), Vector3(0.0245 * limb, 0.0205, 0.031 * limb), 0.014),
	]
	# The thighs of a kitten are slimmer, or they would stand out from its thin body.
	var thigh := 0.058 * lerpf(1.0, limb, 0.8) * lerpf(1.0, 0.88, _short(b))
	var hind: Array[Lump] = [
		roll(j[Bone.THIGH_L] + Vector3(0.002, -0.006, -0.002), j[Bone.SHIN_L] + Vector3(0.0, 0.006, 0.008), thigh, 0.041 * limb, 0.035),
		roll(j[Bone.SHIN_L], j[Bone.HOCK_L], 0.033 * limb, 0.0195 * limb, 0.03),
		roll(j[Bone.HOCK_L], j[Bone.TOES_L] + Vector3(0.0, 0.008, 0.0), 0.0185 * limb, 0.0195 * limb, 0.012),
		ball(j[Bone.TOES_L] + Vector3(0.0, 0.004, -0.019), Vector3(0.0250 * limb, 0.0205, 0.035 * limb), 0.014),
	]

	var brush: float = b["brush"]
	var tail: Array[Lump] = []
	var rows := 8
	for i in rows:
		var a := _tail_point(j, float(i) / rows)
		var z := _tail_point(j, float(i + 1) / rows)
		tail.append(roll(a, z, _tail_thick(float(i) / rows, brush, fluff), _tail_thick(float(i + 1) / rows, brush, fluff), 0.004))
	return {"body": body, "head": head, "fore": fore, "hind": hind, "tail": tail}


static func _tail_point(j: Array[Vector3], t: float) -> Vector3:
	var root := j[Bone.TAIL]
	var step := j[Bone.TAIL + 1] - root
	return root + Vector3(0.0, 0.0, -0.030) + (step * TAIL_BONES + Vector3(0.0, 0.0, 0.030)) * t


static func _tail_thick(t: float, brush: float, fluff: float) -> float:
	var short := lerpf(0.0265, 0.0195, smoothstep(0.0, 0.5, t)) * brush
	# A long-haired tail is thin at its root and widest past the middle.
	var full := lerpf(0.024, 0.047, smoothstep(0.05, 0.55, t)) * lerpf(1.0, 0.66, smoothstep(0.72, 1.0, t))
	return lerpf(short, full, fluff)


## How far the place `p` is from the surface of the clay (negative inside).
## The way straight out from there is left in `_out`.
static var _out := Vector3.UP
static func _feel(list: Array[Lump], p: Vector3) -> float:
	var d := INF
	var g := Vector3.UP
	for l in list:
		var e: float
		var h: Vector3
		var q := p - l.at
		if l.ball:
			var u := q / l.size
			var v := u / l.size
			var k := v.length()
			if k < 0.0001:
				e = -minf(l.size.x, minf(l.size.y, l.size.z))
				h = Vector3.UP
			else:
				var n := u.length()
				e = n * (n - 1.0) / k
				h = v / k
		else:
			var along := l.to - l.at
			var t := clampf(q.dot(along) * l.over, 0.0, 1.0)
			q -= along * t
			var far := q.length()
			e = far - lerpf(l.thick, l.thin, t)
			h = q / far if far > 0.0001 else Vector3.UP
		if d == INF:
			d = e
			g = h
		else:
			var share := clampf(0.5 + 0.5 * (d - e) / l.melt, 0.0, 1.0)
			d = lerpf(d, e, share) - l.melt * share * (1.0 - share)
			g = g.lerp(h, share)
	_out = g.normalized()
	return d


# ------------------------------------------------------------ the skin

## What is gathered while the skin is laid.
class Cloth:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var parts := PackedFloat32Array()
	var corners := PackedInt32Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()


## Builds a cat of these numbers.
static func _make(b: Dictionary) -> Dictionary:
	var j := _joints(b)
	var clay := _lumps(b, j)
	var whole: Array[Lump] = []
	for part: String in ["body", "head", "fore", "hind", "tail"]:
		whole.append_array(clay[part])
	clay["near_neck"] = (clay["body"] as Array[Lump]) + (clay["head"] as Array[Lump])
	clay["whole"] = whole
	var skin := Cloth.new()
	_lay_body(skin, b, j, clay)
	_lay_head(skin, b, j, clay)
	for side: float in [-1.0, 1.0]:
		_lay_leg(skin, b, j, clay, side, true)
		_lay_leg(skin, b, j, clay, side, false)
	_lay_tail(skin, b, j, clay)
	for side: float in [-1.0, 1.0]:
		_lay_ear(skin, b, j, clay, side)
	_lay_whiskers(skin, b, j)

	# Where each point was while the cat stood still goes along in the two sets
	# of picture coordinates, so that the coat stays put on the skin.
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	for i in skin.points.size():
		uv.append(Vector2(skin.points[i].x, skin.points[i].y))
		uv2.append(Vector2(skin.points[i].z, skin.parts[i]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = skin.points
	arrays[Mesh.ARRAY_NORMAL] = skin.normals
	arrays[Mesh.ARRAY_COLOR] = skin.colors
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_BONES] = skin.bones
	arrays[Mesh.ARRAY_WEIGHTS] = skin.weights
	arrays[Mesh.ARRAY_INDEX] = skin.corners
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], thinner(skin.points, skin.normals, skin.parts, skin.corners))

	var offsets: Array[Vector3] = []
	for i in j.size():
		offsets.append(j[i] - (j[PARENTS[i]] if PARENTS[i] >= 0 else Vector3.ZERO))
	# Where a collar goes: round the neck, leaning as the neck does.
	var lean := (j[Bone.HEAD] - j[Bone.NECK]).normalized()
	var at := j[Bone.NECK].lerp(j[Bone.HEAD], 0.30)
	var frame := Basis(Vector3.RIGHT, lean, Vector3.RIGHT.cross(lean))
	var wide := Vector3(_reach(clay["body"], at, frame.x, 0.06).distance_to(at), 1.0, 0.0)
	var front := _reach(clay["body"], at, -frame.z, 0.06).distance_to(at)
	var back := _reach(clay["body"], at, frame.z, 0.06).distance_to(at)
	wide.z = (front + back) * 0.5
	var size := _head_size(b)
	return {"numbers": b, "clay": clay["near_neck"], "neck": {"at": at + frame.z * (back - front) * 0.5, "frame": frame, "wide": wide}, "joints": j, "offsets": offsets, "mesh": mesh, "head_at": _head_middle(b, j), "head_size": size,
			"face": _face(b, j)}


## What cat.gdshader has to know about where things are on this build.
static func _face(b: Dictionary, j: Array[Vector3]) -> Dictionary:
	var big: float = b["head"]
	var eye: float = b["eye"]
	return {
		"head_at": _head_middle(b, j), "head_big": big,
		"eye": Vector4(0.0465, -0.009 - 0.04 * (eye - 1.0), 0.0270 * eye, 0.0290 * eye),
		"back_y": j[Bone.SPINE].y + 0.060 * float(b["fat"]), "belly_y": j[Bone.SPINE].y - 0.044,
		"chest_z": j[Bone.ARM_L].z, "long": b["long"],
		# The outline of the thigh from the side: hip and knee (z, y), and how wide it is there.
		"haunch": Vector4(j[Bone.THIGH_L].z, j[Bone.THIGH_L].y, j[Bone.SHIN_L].z, j[Bone.SHIN_L].y),
		"haunch_wide": Vector2(0.060, 0.045) * lerpf(1.0, b["limb"], 0.8),
	}


## Puts one point into the skin. `along` tells how far down a limb it is.
static func _add(skin: Cloth, at: Vector3, out: Vector3, part: int, along: float, inner := 0.0) -> int:
	skin.points.append(at)
	skin.normals.append(out)
	skin.colors.append(Color(along, inner, 0.0, 1.0))
	skin.parts.append(part)
	return skin.points.size() - 1


## Ties the point added last to at most four bones, heaviest first.
static func _hang(skin: Cloth, pulls: Dictionary) -> void:
	var list := []
	for bone: int in pulls:
		if pulls[bone] > 0.004:
			list.append([pulls[bone], bone])
	list.sort_custom(func(a: Array, c: Array) -> bool: return a[0] > c[0])
	var sum := 0.0
	for i in mini(4, list.size()):
		sum += list[i][0]
	for i in 4:
		skin.bones.append(list[i][1] if i < list.size() else 0)
		skin.weights.append(list[i][0] / sum if i < list.size() else 0.0)


## Closes the space between two rings of the same size.
static func _stitch(skin: Cloth, a: int, c: int, sides: int) -> void:
	var first := skin.corners.size()
	for i in sides:
		var n := (i + 1) % sides
		skin.corners.append_array([a + i, a + n, c + i, a + n, c + n, c + i])
	_right_way_out(skin, first)


static func _cap(skin: Cloth, ring: int, hub: int, sides: int) -> void:
	var first := skin.corners.size()
	for i in sides:
		skin.corners.append_array([ring + i, ring + (i + 1) % sides, hub])
	_right_way_out(skin, first)


## Godot wants the corners clockwise seen from outside. All pieces of a ring lie
## the same way, so they are turned all together.
static func _right_way_out(skin: Cloth, first: int) -> void:
	var sum := 0.0
	for t in range(first, skin.corners.size(), 3):
		var a := skin.corners[t]
		var b := skin.corners[t + 1]
		var c := skin.corners[t + 2]
		sum += (skin.points[b] - skin.points[a]).cross(skin.points[c] - skin.points[a]).dot(skin.normals[a] + skin.normals[b] + skin.normals[c])
	if sum > 0.0:
		for t in range(first, skin.corners.size(), 3):
			var swap := skin.corners[t + 1]
			skin.corners[t + 1] = skin.corners[t + 2]
			skin.corners[t + 2] = swap


## Goes out from `from` along `way` to the surface of the clay.
static func _reach(list: Array[Lump], from: Vector3, way: Vector3, guess: float) -> Vector3:
	var r := guess
	for k in 6:
		var d := _feel(list, from + way * r)
		r = clampf(r - d / maxf(_out.dot(way), 0.35), 0.001, guess * 5.0)
		if absf(d) < 0.0002:
			break
	return from + way * r


## The same skin with fewer triangles, for a cat that is far away (it is about 30 pixels high then, and its shadow
## less): points that lie close together become one. Godot takes these by itself when a step of `size` metres is
## less than a pixel. `kinds`: only points of one kind are put together (parts of the cat, colours of a cloth).
static func thinner(points: PackedVector3Array, normals: PackedVector3Array, kinds: Variant, corners: PackedInt32Array) -> Dictionary:
	var lods := {}
	var full := corners.size()
	for step: Array in [[0.017, 0.011], [0.030, 0.021], [0.050, 0.042]]:
		var cell: float = step[0]
		var boxes := {}
		for i in points.size():
			var n := normals[i]
			var side := (1 if n.x > 0.35 else (2 if n.x < -0.35 else 0)) + (3 if n.y > 0.35 else (6 if n.y < -0.35 else 0))
			var at := (points[i] / cell).round()
			var key := [int(at.x), int(at.y), int(at.z), kinds[i], side]
			if boxes.has(key):
				boxes[key].append(i)
			else:
				boxes[key] = PackedInt32Array([i])
		var one := PackedInt32Array()
		one.resize(points.size())
		for key: Array in boxes:
			var many: PackedInt32Array = boxes[key]
			var middle := Vector3.ZERO
			for i in many:
				middle += points[i]
			middle /= many.size()
			var best := many[0]
			for i in many:
				if points[i].distance_squared_to(middle) < points[best].distance_squared_to(middle):
					best = i
			for i in many:
				one[i] = best
		var less := PackedInt32Array()
		var there := {}
		for k in range(0, corners.size(), 3):
			var a := one[corners[k]]
			var b := one[corners[k + 1]]
			var c := one[corners[k + 2]]
			if a == b or b == c or a == c:
				continue
			# (each triangle once)
			var low := mini(a, mini(b, c))
			var name := Vector3i(a, b, c) if a == low else (Vector3i(b, c, a) if b == low else Vector3i(c, a, b))
			if there.has(name):
				continue
			there[name] = true
			less.append_array([a, b, c])
		if less.size() < full * 0.8 and less.size() > 30:
			lods[step[1]] = less
			full = less.size()
	return lods


## Pulls a point onto the surface where all parts are melted together. A point
## that is well inside another part stays there, out of sight.
static func _settle(list: Array[Lump], p: Vector3) -> Vector3:
	for k in 3:
		var d := _feel(list, p)
		p -= _out * d * smoothstep(-0.034, -0.018, d)
	_feel(list, p)
	return p


# ---- the parts, one by one

## The rings round the body: how far forward and high their middles are, and how
## much they lean up toward the neck.
static func _lay_body(skin: Cloth, b: Dictionary, j: Array[Vector3], clay: Dictionary) -> void:
	var long: float = b["long"]
	var y: float = j[Bone.CHEST].y
	var neck := j[Bone.NECK]
	var head := j[Bone.HEAD]
	var rows := [
		[Vector3(0.0, y + 0.002, 0.112 * long + 0.068), 0.0], [Vector3(0.0, y + 0.002, 0.112 * long + 0.048), 0.0],
		[Vector3(0.0, y + 0.002, 0.112 * long + 0.018), 0.0], [Vector3(0.0, y, 0.085 * long), 0.0], [Vector3(0.0, y - 0.002, 0.050 * long), 0.0],
		[Vector3(0.0, y - 0.004, 0.012 * long), 0.0], [Vector3(0.0, y - 0.004, -0.026 * long), 0.0], [Vector3(0.0, y - 0.004, -0.060 * long), 0.06],
		[Vector3(0.0, y, -0.088 * long), 0.22], [neck.lerp(Vector3(0.0, y + 0.004, -0.098 * long), 0.62), 0.5],
		[neck + Vector3(0.0, -0.006, 0.010), 0.8], [neck.lerp(head, 0.34), 0.98], [neck.lerp(head, 0.72), 1.02], [head + Vector3(0.0, 0.014, -0.010), 1.02],
	]
	var sides := 16
	var body: Array[Lump] = clay["body"]
	var whole: Array[Lump] = clay["whole"]
	var before := -1
	for k in rows.size():
		var middle: Vector3 = rows[k][0]
		var lean: float = rows[k][1]
		var top := Vector3(0.0, cos(lean), sin(lean))
		var half: Array[Vector3] = []
		var outs: Array[Vector3] = []
		for i in sides / 2 + 1:
			var a := i * TAU / sides
			var p := _settle(whole, _reach(body, middle, Vector3(-sin(a), 0.0, 0.0) + top * cos(a), 0.06))
			half.append(p)
			outs.append(_out)
		var first := skin.points.size()
		for i in sides:
			var mirrored := i > sides / 2
			var from := sides - i if mirrored else i
			var p := half[from]
			var n := outs[from]
			if mirrored:
				p.x = -p.x
				n.x = -n.x
			_add(skin, p, n, Part.BODY, float(k) / (rows.size() - 1))
			_hang(skin, _tie(b, j, clay, p, "body", neck_share(k)))
		if before >= 0:
			_stitch(skin, before, first, sides)
		else:
			var p := _reach(body, middle, Vector3.BACK, 0.03)
			_feel(whole, p)
			var hub := _add(skin, p, _out, Part.BODY, 0.0)
			_hang(skin, _tie(b, j, clay, p, "body", 0.0))
			_cap(skin, first, hub, sides)
		before = first


## How much the ring `k` of the body belongs to the neck (0 to 1) and, past that,
## to the head (1 to 2).
static func neck_share(k: int) -> float:
	return [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.3, 0.7, 1.0, 1.5, 2.0][k]


## Rings round the nose, wider and wider, and then closing at the back of the head.
static func _lay_head(skin: Cloth, b: Dictionary, j: Array[Vector3], clay: Dictionary) -> void:
	var middle := _head_middle(b, j)
	var big: float = b["head"]
	var rows := [9.0, 17.0, 25.0, 33.0, 42.0, 53.0, 66.0, 80.0, 95.0, 111.0, 128.0, 146.0, 163.0]
	var sides := 22
	var head: Array[Lump] = clay["head"]
	var both: Array[Lump] = clay["near_neck"]
	# The rings are centred on the nose.
	var forth := Vector3(0.0, -0.030, -0.100).normalized()
	var top := Vector3(0.0, -forth.z, forth.y)
	var before := -1
	for k in rows.size():
		var wide := deg_to_rad(rows[k])
		var half: Array[Vector3] = []
		var outs: Array[Vector3] = []
		for i in sides / 2 + 1:
			var a := i * TAU / sides
			var way := (Vector3(-sin(a), 0.0, 0.0) + top * cos(a)) * sin(wide) + forth * cos(wide)
			half.append(_settle(both, _reach(head, middle, way, 0.1 * big)))
			outs.append(_out)
		var first := skin.points.size()
		for i in sides:
			var mirrored := i > sides / 2
			var from := sides - i if mirrored else i
			var p := half[from]
			var n := outs[from]
			if mirrored:
				p.x = -p.x
				n.x = -n.x
			_add(skin, p, n, Part.HEAD, 0.0)
			_hang(skin, _tie(b, j, clay, p, "head", 0.0))
		if before >= 0:
			_stitch(skin, before, first, sides)
		else:
			var tip := _reach(head, middle, forth, 0.1 * big)
			var hub := _add(skin, tip, _out, Part.HEAD, 0.0)
			_hang(skin, {Bone.HEAD: 1.0})
			_cap(skin, first, hub, sides)
		before = first
	var back := _reach(head, middle, -forth, 0.1 * big)
	var end := _add(skin, back, _out, Part.HEAD, 0.0)
	_hang(skin, _tie(b, j, clay, back, "head", 0.0))
	_cap(skin, before, end, sides)


static func _lay_leg(skin: Cloth, b: Dictionary, j: Array[Vector3], clay: Dictionary, side: float, front: bool) -> void:
	var list: Array[Lump] = clay["fore" if front else "hind"]
	var whole: Array[Lump] = clay["whole"]
	var line: Array[Vector3] = []
	var flat := 3  # this many of the last rings lie level: they are the paw
	if front:
		var arm := j[Bone.ARM_L]
		var elbow := j[Bone.FOREARM_L]
		var wrist := j[Bone.HAND_L]
		line = [arm + Vector3(0.0, 0.014, -0.004), arm.lerp(elbow, 0.22), arm.lerp(elbow, 0.5), arm.lerp(elbow, 0.78), elbow.lerp(wrist, 0.06),
				elbow.lerp(wrist, 0.36), elbow.lerp(wrist, 0.68), wrist + Vector3(0.0, 0.002, -0.002),
				wrist + Vector3(0.0, -0.011, -0.011), wrist + Vector3(0.0, -0.021, -0.014), wrist + Vector3(0.0, -0.029, -0.014)]
	else:
		var hip := j[Bone.THIGH_L]
		var knee := j[Bone.SHIN_L]
		var hock := j[Bone.HOCK_L]
		var toes := j[Bone.TOES_L]
		line = [hip + Vector3(0.0, 0.014, 0.002), hip.lerp(knee, 0.2), hip.lerp(knee, 0.48), hip.lerp(knee, 0.76), knee.lerp(hock, 0.06) + Vector3(0.0, 0.004, 0.0),
				knee.lerp(hock, 0.34), knee.lerp(hock, 0.66), hock + Vector3(0.0, 0.004, 0.002), hock.lerp(toes, 0.45) + Vector3(0.0, 0.007 * _short(b), 0.0),
				toes + Vector3(0.0, 0.016, -0.006), toes + Vector3(0.0, 0.003, -0.018), toes + Vector3(0.0, -0.007, -0.018)]
	var sides := 10
	var tip := 0.5 * (1.0 - _short(b))
	var before := -1
	for k in line.size():
		var level := k >= line.size() - flat
		var down := (line[mini(k + 1, line.size() - 1)] - line[maxi(k - 1, 0)]).normalized()
		# The rings are tipped only half as much as the leg, or they would cross at the knee.
		# On short legs they lie so close together that they have to be level.
		down = Vector3.DOWN if level else Vector3.DOWN.lerp(down, tip).normalized()
		var ahead := Vector3(0.0, -down.z, down.y) if down.y < 0.0 else Vector3.FORWARD
		ahead = ahead if ahead.z < 0.0 else -ahead
		var first := skin.points.size()
		for i in sides:
			var a := i * TAU / sides
			var p := _reach(list, line[k], Vector3(sin(a), 0.0, 0.0) + ahead * cos(a), 0.03)
			if k < 7:
				p = _settle(whole, p)
			else:
				_feel(list, p)
			var n := _out
			if k == line.size() - 1:
				# The edge of the sole is rounded.
				p = Vector3(lerpf(line[k].x, p.x, 0.94), 0.003, lerpf(line[k].z, p.z, 0.94))
				n = (n + Vector3.DOWN * 0.8).normalized()
			_mirror_in(skin, b, j, clay, p, n, side, front, float(k) / (line.size() - 1))
		if before >= 0:
			_stitch(skin, before, first, sides)
		before = first
	var middle := Vector3(line[-1].x, 0.0, line[-1].z)
	var hub := _mirror_in(skin, b, j, clay, middle, Vector3.DOWN, side, front, 1.0)
	_cap(skin, before, hub, sides)


## Adds a point of the left leg, or its mirror picture on the right.
static func _mirror_in(skin: Cloth, b: Dictionary, j: Array[Vector3], clay: Dictionary, p: Vector3, n: Vector3, side: float, front: bool, along: float) -> int:
	var pulls := _tie(b, j, clay, p, "fore" if front else "hind", 0.0)
	if side > 0.0:
		p.x = -p.x
		n.x = -n.x
		var other := {}
		for bone: int in pulls:
			other[_other_side(bone)] = pulls[bone]
		pulls = other
	var at := _add(skin, p, n, Part.FORELEG if front else Part.HINDLEG, along)
	_hang(skin, pulls)
	return at


static func _other_side(bone: int) -> int:
	if bone >= Bone.ARM_L and bone <= Bone.HAND_L:
		return bone + 3
	if bone >= Bone.THIGH_L and bone <= Bone.TOES_L:
		return bone + 4
	return bone


static func _lay_tail(skin: Cloth, b: Dictionary, j: Array[Vector3], clay: Dictionary) -> void:
	var brush: float = b["brush"]
	var fluff: float = b["fluff"]
	var whole: Array[Lump] = clay["whole"]
	var rows := 15
	var sides := 10
	var before := -1
	for k in rows + 2:
		# Two smaller rings make the tip round.
		var t := minf(float(k) / rows, 1.0)
		var thick := _tail_thick(t, brush, fluff)
		var middle := _tail_point(j, t)
		if k > rows:
			middle.z += thick * 0.68
			thick *= 0.72
		var first := skin.points.size()
		for i in sides:
			var a := i * TAU / sides
			var way := Vector3(sin(a), cos(a), 0.0)
			var p := middle + way * thick
			var n := way
			if k < 5:
				p = _settle(whole, p)
				n = _out
			elif k == rows:
				n = (way + Vector3.BACK * 0.35).normalized()
			elif k > rows:
				n = (way + Vector3.BACK).normalized()
			_add(skin, p, n, Part.TAIL, t)
			_hang(skin, _tie(b, j, clay, p, "tail", 0.0))
		if before >= 0:
			_stitch(skin, before, first, sides)
		before = first
	var end := _tail_point(j, 1.0) + Vector3(0.0, 0.0, _tail_thick(1.0, brush, fluff))
	var hub := _add(skin, end, Vector3.BACK, Part.TAIL, 1.0)
	_hang(skin, {Bone.TAIL + TAIL_BONES - 1: 1.0})
	_cap(skin, before, hub, sides)


## An ear: a bent leaf with thickness, hollow in front. `inner` is how pink it is.
static func _lay_ear(skin: Cloth, b: Dictionary, j: Array[Vector3], clay: Dictionary, side: float) -> void:
	var size: float = b["ear"] * b["head"]
	var root := j[Bone.EAR_L if side < 0.0 else Bone.EAR_R]
	# It leans outward, and its opening is turned a little to the side.
	var turned := Basis.from_euler(Vector3(-0.08, -0.52 * side, -0.36 * side))
	var high := 0.090 * size
	var wide := 0.047 * size
	var both: Array[Lump] = clay["near_neck"]
	var heights := [-0.16, 0.06, 0.28, 0.5, 0.7, 0.87, 0.97]
	var sides := 14
	var before := -1
	var bone := Bone.EAR_L if side < 0.0 else Bone.EAR_R
	for k in heights.size():
		var t: float = heights[k]
		var up := clampf(t, 0.0, 1.0)
		# The sides of the ear are a little rounded, like a leaf.
		var w := wide * maxf(pow(1.0 - up, 0.82), 0.10) * (1.0 + 0.10 * sin(up * PI))
		var deep := 0.036 * size * pow(1.0 - up, 0.75) + 0.004 * size
		var thick := 0.010 * size * (1.0 - up * 0.6)
		var first := skin.points.size()
		for i in sides:
			var a := i * TAU / sides
			var x := cos(a) * w
			var bow := sqrt(maxf(0.0, 1.0 - cos(a) * cos(a)))
			# The back of the ear bulges back, the front is hollow.
			var back := sin(a) >= -0.001
			var z := bow * deep + (0.0 if back else -thick * (1.0 - bow * 0.2))
			# The tip bends a little back and in.
			var p := Vector3(x - side * 0.006 * size * up * up, t * high, z - deep * 0.5 + 0.010 * size * up * up)
			var n := Vector3(cos(a), 0.22, bow if back else -bow * 0.55).normalized()
			if not back:
				n = Vector3(-cos(a) * 0.75, 0.12, -1.0).normalized() if bow > 0.35 else Vector3(cos(a) * 0.6, 0.1, -1.0).normalized()
			p = root + turned * p
			n = turned * n
			# At its root it has the light of the head it grows from.
			if k < 2:
				_feel(both, p)
				n = n.lerp(_out, 0.75 if k == 0 else 0.4).normalized()
			var pink := 0.0
			if not back:
				pink = clampf((bow - 0.52) / 0.4, 0.0, 1.0) * (1.0 - smoothstep(0.78, 0.97, up))
			_add(skin, p, n, Part.EAR, clampf(t, 0.0, 1.0), pink)
			var own := 0.35 if k == 0 else (0.85 if k == 1 else 1.0)
			_hang(skin, {bone: own, Bone.HEAD: 1.0 - own})
		if before >= 0:
			_stitch(skin, before, first, sides)
		before = first
	var tip := root + turned * Vector3(-side * 0.006 * size, high * 1.015, 0.010 * size - 0.002 * size)
	var hub := _add(skin, tip, turned * Vector3.UP, Part.EAR, 1.0)
	_hang(skin, {bone: 1.0})
	_cap(skin, before, hub, sides)


## Whiskers are strips with no width at all: cat.gdshader pulls their edges
## apart along the normals when the camera is near, and else they are not there.
static func _lay_whiskers(skin: Cloth, b: Dictionary, j: Array[Vector3]) -> void:
	var middle := _head_middle(b, j)
	var big: float = b["head"]
	for side: float in [-1.0, 1.0]:
		for k in 3:
			var from := middle + Vector3(0.036 * side, -0.030 - 0.007 * k, -0.092 + 0.003 * k) * big
			var way := Vector3(0.98 * side, 0.16 - 0.17 * k, 0.16).normalized()
			var first := skin.points.size()
			for i in 4:
				var t := i / 3.0
				var p := from + way * 0.092 * big * t + Vector3(0.0, -0.012 * t * t, 0.014 * t * t) * big
				for edge: float in [-1.0, 1.0]:
					_add(skin, p, Vector3.UP * edge * lerpf(1.0, 0.25, t), Part.WHISKER, t)
					_hang(skin, {Bone.HEAD: 1.0})
				if i > 0:
					# Both sides show.
					var c := first + i * 2
					skin.corners.append_array([c - 2, c - 1, c, c - 1, c + 1, c, c - 1, c - 2, c, c + 1, c - 1, c])


# ------------------------------------------------------------ which bones move what

## How much each bone moves the place `p`. Where two parts meet, both pull: the
## nearer the surface of a part is, the more.
static func _tie(b: Dictionary, j: Array[Vector3], clay: Dictionary, p: Vector3, part: String, neck: float) -> Dictionary:
	var pulls := {}
	var left := Vector3(-absf(p.x), p.y, p.z)
	var on_left := p.x <= 0.0
	var body := exp(-maxf(_feel(clay["body"], p), 0.0) / TIE)
	if part == "head" or (part == "body" and neck > 0.0):
		var head := exp(-maxf(_feel(clay["head"], p), 0.0) / 0.014)
		if part == "head":
			body *= 0.6
		else:
			head *= 0.5 if neck < 1.2 else 1.5
		# The chin drops when the mouth opens.
		var q := (p - _head_middle(b, j)) / float(b["head"])
		var chin := smoothstep(-0.044, -0.056, q.y) * smoothstep(-0.030, -0.060, q.z) if part == "head" else 0.0
		_pull(pulls, Bone.HEAD, head * (1.0 - chin))
		_pull(pulls, Bone.JAW, head * chin)
	elif part == "tail":
		var own := exp(-maxf(_feel(clay["tail"], p), 0.0) / TIE)
		var step := j[Bone.TAIL + 1].z - j[Bone.TAIL].z
		var far := (p.z - j[Bone.TAIL].z) / step
		for i in TAIL_BONES:
			var share := smoothstep(i - 0.5, i + 0.5, far) if i > 0 else 1.0
			if i < TAIL_BONES - 1:
				share *= 1.0 - smoothstep(i + 0.5, i + 1.5, far)
			_pull(pulls, Bone.TAIL + i, own * share)
		body *= 1.0 - smoothstep(0.2, 1.0, far)
	if part == "fore" or part == "body":
		_pull_leg(pulls, _feel(clay["fore"], left), left, [j[Bone.ARM_L], j[Bone.FOREARM_L], j[Bone.HAND_L]], Bone.ARM_L, on_left, part == "fore")
	if part == "hind" or part == "body":
		_pull_leg(pulls, _feel(clay["hind"], left), left, [j[Bone.THIGH_L], j[Bone.SHIN_L], j[Bone.HOCK_L], j[Bone.TOES_L]], Bone.THIGH_L, on_left, part == "hind")
	if part == "body" and p.z > j[Bone.HIPS].z:
		_pull(pulls, Bone.TAIL, exp(-maxf(_feel(clay["tail"], p), 0.0) / TIE) * 0.6)

	# The body's own share goes to the bones of the back, and up the neck.
	var line := [j[Bone.HIPS].z, j[Bone.SPINE].z, j[Bone.WAIST].z, j[Bone.CHEST].z]
	var soft := 0.030
	var chest := 1.0
	for i in 3:
		var share := smoothstep(line[i + 1] - soft, line[i + 1] + soft, p.z)
		var upper := 1.0 if i == 0 else 1.0 - smoothstep(line[i] - soft, line[i] + soft, p.z)
		_pull(pulls, Bone.HIPS + i, body * share * upper)
	chest = 1.0 - smoothstep(line[3] - soft, line[3] + soft, p.z)
	if part == "head":
		_pull(pulls, Bone.NECK, body)
	else:
		var up := clampf(neck, 0.0, 1.0)
		var skull := clampf(neck - 1.0, 0.0, 1.0)
		_pull(pulls, Bone.CHEST, body * chest * (1.0 - up))
		_pull(pulls, Bone.NECK, body * chest * up * (1.0 - skull))
		_pull(pulls, Bone.HEAD, body * chest * skull)
	return pulls


static func _pull(pulls: Dictionary, bone: int, how_much: float) -> void:
	pulls[bone] = pulls.get(bone, 0.0) + how_much


## Shares the pull of a leg between its bones, softly at the joints.
static func _pull_leg(pulls: Dictionary, away: float, p: Vector3, joints: Array, first: int, on_left: bool, own: bool) -> void:
	var pull := exp(-maxf(away, 0.0) / TIE) * (2.2 if own else 1.4)
	if pull < 0.02:
		return
	# How far down the leg the point is, counted in bones.
	var best := INF
	var down := 0.0
	for i in joints.size() - 1:
		var a: Vector3 = joints[i]
		var c: Vector3 = joints[i + 1]
		var along := c - a
		var t := clampf((p - a).dot(along) / along.length_squared(), 0.0, 1.0)
		var far := (p - a - along * t).length()
		if far < best - 0.0001:
			best = far
			down = i + t
	if p.y < joints[-1].y:
		down = joints.size() - 1.0 + 0.5
	for i in joints.size():
		var share := 1.0 if i == 0 else smoothstep(i - 0.24, i + 0.24, down)
		if i < joints.size() - 1:
			share *= 1.0 - smoothstep(i + 1 - 0.24, i + 1 + 0.24, down)
		if share > 0.0:
			var bone := first + i
			_pull(pulls, bone if on_left else _other_side(bone), pull * share)
