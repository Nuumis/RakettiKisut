extends RefCounted
## The curve of the slide, measured in metres along it from its top. The model
## (models/playground.py) remembers its place, and which way is up from it, every 10 cm;
## everything that goes down it follows this curve: she, the kitten and the camera.

const Timber := preload("res://scripts/playground/timber.gd")

const MODEL := "playground_slide"
const STEP := 0.1
## The trough across: (to the side, up), from the middle outward.
const ACROSS: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.15, 0.004), Vector2(0.245, 0.034), Vector2(0.30, 0.105), Vector2(0.325, 0.20), Vector2(0.335, 0.275)]

var length := 0.0

var _at := PackedVector3Array()
var _way := PackedVector3Array()
var _up := PackedVector3Array()
var _bend := PackedFloat32Array()


func _init() -> void:
	var marks: Dictionary = Timber.mesh(MODEL).get_meta("marks")
	while marks.has("at%02d" % _at.size()):
		var k := _at.size()
		_at.append(Timber.spot(MODEL, "at%02d" % k))
		_up.append(Timber.spot(MODEL, "up%02d" % k).normalized())
	var last := _at.size() - 1
	length = last * STEP
	for k in _at.size():
		_way.append((_at[mini(k + 1, last)] - _at[maxi(k - 1, 0)]).normalized())
	for k in _at.size():
		var a := _way[maxi(k - 1, 0)]
		var b := _way[mini(k + 1, last)]
		_bend.append(Vector3(a.x, 0.0, a.z).signed_angle_to(Vector3(b.x, 0.0, b.z), Vector3.UP) / (STEP * (mini(k + 1, last) - maxi(k - 1, 0))))


## Its bottom in the middle. Before its top and after its end it goes straight on.
func place(s: float) -> Vector3:
	if s < 0.0:
		return _at[0] + _way[0] * s
	if s >= length:
		return _at[-1] + _way[-1] * (s - length)
	var k := int(s / STEP)
	return _at[k].lerp(_at[k + 1], s / STEP - k)


## The way down it.
func way(s: float) -> Vector3:
	return _between(_way, s).normalized()


## Its own up, which leans into the bends.
func up(s: float) -> Vector3:
	return _between(_up, s).normalized()


## How sharply it turns to the left (radians in a metre).
func bend(s: float) -> float:
	var x := clampf(s / STEP, 0.0, _bend.size() - 1.001)
	return lerpf(_bend[int(x)], _bend[int(x) + 1], x - int(x))


func _between(from: PackedVector3Array, s: float) -> Vector3:
	var x := clampf(s / STEP, 0.0, from.size() - 1.001)
	return from[int(x)].lerp(from[int(x) + 1], x - int(x))


## How high its sides are here, against how high they are in the middle of it.
func sides(s: float) -> float:
	return minf(clampf(remap(s, 0.35, 0.9, 0.74, 1.0), 0.62, 1.0), clampf(remap(s, length - 0.9, length, 1.0, 0.62), 0.62, 1.0))


## How much higher the trough is this far from its middle.
func rise(aside: float) -> float:
	var x := absf(aside)
	for k in range(1, ACROSS.size()):
		if x < ACROSS[k].x:
			return lerpf(ACROSS[k - 1].y, ACROSS[k].y, inverse_lerp(ACROSS[k - 1].x, ACROSS[k].x, x))
	return ACROSS[-1].y


## Something that sits in it: -Z goes down along it, +Y is up from it.
func seat(s: float, aside := 0.0, lift := 0.0) -> Transform3D:
	var ahead := way(s)
	var high := up(s)
	var side := ahead.cross(high).normalized()
	return Transform3D(Basis(side, side.cross(ahead), -ahead), place(s) + side * aside + high * (rise(aside) + lift))


## The top of its side, to hold on to.
func rim(s: float, side: float) -> Vector3:
	var on := seat(s)
	return on * Vector3(0.352 * side, 0.30 * sides(s), 0.0)


## Where `at` is in it: how far along, how far to the right of its middle, how far above it.
func find(at: Vector3) -> Vector3:
	var best := 0
	for k in _at.size():
		if _at[k].distance_squared_to(at) < _at[best].distance_squared_to(at):
			best = k
	var s := clampf(best * STEP + (at - _at[best]).dot(_way[best]), 0.0, length)
	var on := seat(s).affine_inverse() * at
	return Vector3(s, on.x, on.y)


## What she walks on, and bumps into from below.
func solid() -> ConcavePolygonShape3D:
	var across: Array[Vector2] = []
	for k in range(ACROSS.size() - 1, 0, -1):
		across.append(Vector2(-ACROSS[k].x, ACROSS[k].y))
	across.append_array(ACROSS.slice(1))
	var faces := PackedVector3Array()
	var before: Array[Vector3] = []
	for k in range(0, _at.size(), 3):
		var on := seat(minf(k * STEP, length))
		var row: Array[Vector3] = []
		for p in across:
			row.append(on * Vector3(p.x, p.y * sides(k * STEP), 0.0))
		for i in before.size() - 1:
			faces.append_array([before[i], row[i], before[i + 1], before[i + 1], row[i], row[i + 1]])
		before = row
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	return shape
