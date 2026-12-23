extends Node3D
## The water of the fountain: a jet out of the fish on the cat's head, that falls into the bowl and
## runs over its edge into the basin, and a paper boat that somebody has left there. The water
## is one skin and moves in its shader; the boat sails only while somebody is near to see it.

const Clay := preload("res://scripts/clay.gd")
const Paint := preload("res://scripts/props/paint.gd")
const SHADER := preload("res://shaders/fountain.gdshader")

const NEAR := 26.0
## How high the jet goes over the mouth of the fish.
const JET := 0.34

static var _water: ArrayMesh
static var _wet: ShaderMaterial

var _boat: Node3D
var _time := randf() * 60.0
var _wait := 0.0


func _ready() -> void:
	if _water == null:
		_water = _make_water()
		_wet = ShaderMaterial.new()
		_wet.shader = SHADER
	var water := MeshInstance3D.new()
	water.name = "Water"
	water.mesh = _water
	water.material_override = _wet
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.visibility_range_end = 130.0
	add_child(water)
	_boat = Clay.still(self, "prop_paper_boat")
	_boat.material_override = Paint.of("prop_paper_boat")
	_boat.visibility_range_end = 45.0
	_sail()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_squared_to(global_position) > NEAR * NEAR:
		_wait = 0.7
		return
	_time += delta
	_sail()


## Round the cat it goes, with the ripples, and turns a little to and fro.
func _sail() -> void:
	var a := _time * 0.13 + 0.25 * sin(_time * 0.31)
	var far := 0.965 + 0.035 * sin(_time * 0.47)
	_boat.position = Vector3(sin(a) * far, 0.258 + 0.006 * sin(_time * 2.2), cos(a) * far)
	_boat.rotation = Vector3(0.07 * sin(_time * 2.2 + 1.0), a - PI * 0.5 + 0.35 * sin(_time * 0.6), 0.09 * sin(_time * 1.7))


# ------------------------------------------------------------ the skin of the water

static func _make_water() -> ArrayMesh:
	var marks: Dictionary = Clay.mesh("prop_fountain").get_meta("marks")
	var sheet := Sheet.new()
	var basin: Array = marks["water"]
	var bowl: Array = marks["bowl"]
	var lip: Array = marks["lip"]
	var spout := Vector3(marks["spout"][0], marks["spout"][1], marks["spout"][2])
	sheet.pond(float(basin[1]), 0.24, float(basin[3]) + 0.005, 0.0, 40)
	sheet.pond(float(bowl[1]), 0.12, float(bowl[3]) + 0.01, 1.0, 28)
	# Up out of the fish, thinner and thinner, to where it opens like an umbrella.
	var top := spout + Vector3(0.0, JET, 0.0)
	sheet.stream([spout, spout.lerp(top, 0.35), spout.lerp(top, 0.7), top + Vector3(0.0, 0.012, 0.0)], [0.026, 0.024, 0.028, 0.040], 0.0, 0.0, 0.35, 7)
	for k in 9:
		var a := (k + 0.0) / 9.0 * TAU
		var way := Vector3(sin(a), 0.0, cos(a))
		var line := []
		var thick := []
		for i in 9:
			var t := i / 8.0
			line.append(Vector3(spout.x, 0.0, spout.z) + way * 0.40 * t + Vector3.UP * lerpf(top.y, float(bowl[1]), t * t) + Vector3.UP * 0.05 * sin(minf(t * 3.0, 1.0) * PI))
			thick.append(lerpf(0.021, 0.0125, t))
		sheet.stream(line, thick, k + 1.0, 0.25, 0.78, 4)
	# Over the edge of the bowl, one stream from each of its low places.
	for k in 12:
		var a := k / 12.0 * TAU
		var way := Vector3(sin(a), 0.0, cos(a))
		var r := float(lip[3])
		var y := float(lip[1])
		var line := []
		for i in 7:
			var t := i / 6.0
			line.append(way * (r - 0.055 + 0.055 * minf(t * 4.0, 1.0) + 0.105 * t) + Vector3.UP * (y + 0.010 * sin(minf(t * 4.0, 1.0) * PI) - (y - float(basin[1])) * pow(maxf(t - 0.12, 0.0) / 0.88, 1.7)))
		sheet.ribbon(line, way.cross(Vector3.UP), [0.070, 0.088, 0.082, 0.070, 0.062, 0.056, 0.052], k + 20.0, 0.08 + 0.04 * (k % 3), 0.72)
	return sheet.done()


class Sheet:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var ways := PackedVector2Array()
	var kinds := PackedVector2Array()
	var corners := PackedInt32Array()

	func _point(at: Vector3, normal: Vector3, way: Vector2, kind: Vector2) -> int:
		points.append(at)
		normals.append(normal)
		ways.append(way)
		kinds.append(kind)
		return points.size() - 1

	func _piece(a: int, b: int, c: int, d: int) -> void:
		corners.append_array([a, b, c, a, c, d])

	## Still water: a flat ring.
	func pond(high: float, inner: float, outer: float, kind: float, sides: int) -> void:
		const ROWS := 4
		var first := points.size()
		for j in ROWS + 1:
			for i in sides:
				var a := i / float(sides) * TAU
				var r := lerpf(outer, inner, j / float(ROWS))
				_point(Vector3(sin(a) * r, high, cos(a) * r), Vector3.UP, Vector2.ZERO, Vector2(kind, 0.0))
		for j in ROWS:
			for i in sides:
				var k := (i + 1) % sides
				_piece(first + j * sides + i, first + (j + 1) * sides + i, first + (j + 1) * sides + k, first + j * sides + k)

	## A round stream along a line of places. `from` and `to`: how far it has come (0 to 1) at its ends.
	func stream(line: Array, thick: Array, number: float, from: float, to: float, sides: int) -> void:
		var last := []
		var far := 0.0
		for i in line.size():
			var way: Vector3 = ((line[mini(i + 1, line.size() - 1)] as Vector3) - (line[maxi(i - 1, 0)] as Vector3)).normalized()
			var side := way.cross(Vector3.RIGHT if absf(way.x) < 0.8 else Vector3.UP).normalized()
			var other := way.cross(side)
			if i > 0:
				far += (line[i] as Vector3).distance_to(line[i - 1])
			var now := []
			for k in sides + 1:
				var a := k / float(sides) * TAU
				var out := side * cos(a) + other * sin(a)
				now.append(_point((line[i] as Vector3) + out * float(thick[i]), out, Vector2(number + clampf(k / float(sides), 0.001, 0.999), far), Vector2(2.0, lerpf(from, to, i / float(line.size() - 1)))))
			if i > 0:
				for k in sides:
					_piece(last[k], now[k], now[k + 1], last[k + 1])
			last = now

	## A flat stream, bowed a little in the middle.
	func ribbon(line: Array, side: Vector3, wide: Array, number: float, from: float, to: float) -> void:
		var last := []
		var far := 0.0
		for i in line.size():
			var way: Vector3 = ((line[mini(i + 1, line.size() - 1)] as Vector3) - (line[maxi(i - 1, 0)] as Vector3)).normalized()
			var out := side.cross(way).normalized()
			if out.dot(line[i] * Vector3(1.0, 0.0, 1.0)) < 0.0:
				out = -out
			if i > 0:
				far += (line[i] as Vector3).distance_to(line[i - 1])
			var now := []
			for k in 5:
				var x := k / 4.0 * 2.0 - 1.0
				now.append(_point((line[i] as Vector3) + side * x * float(wide[i]) * 0.5 + out * (1.0 - x * x) * 0.014, (out + side * x * 0.9).normalized(), Vector2(number + clampf(k / 4.0, 0.001, 0.999), far), Vector2(2.0, lerpf(from, to, i / float(line.size() - 1)))))
			if i > 0:
				for k in 4:
					_piece(last[k], now[k], now[k + 1], last[k + 1])
			last = now

	func done() -> ArrayMesh:
		var all := []
		all.resize(Mesh.ARRAY_MAX)
		all[Mesh.ARRAY_VERTEX] = points
		all[Mesh.ARRAY_NORMAL] = normals
		all[Mesh.ARRAY_TEX_UV] = ways
		all[Mesh.ARRAY_TEX_UV2] = kinds
		all[Mesh.ARRAY_INDEX] = corners
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
		return mesh
