extends MeshInstance3D
## The ground of the playground: bark, sandy paths, sand to land in and a court with chalk drawings,
## in one thin skin over the lawn (shaders/playground.gdshader). Where what lies is in plan.gd.

const Plan := preload("res://scripts/playground/plan.gd")
const SHADER := preload("res://shaders/playground.gdshader")

const CELL := 0.62
const LIFT := 0.018
const CHALK := Color("fff8e2")
const ROSE := Color("f7b6b4")
const LEMON := Color("ffe489")
const SKY := Color("bfe0ee")
const MINT := Color("bfe8b4")

## Set before it is added.
var world
var middle: Vector3

var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _uv := PackedVector2Array()
var _uv2 := PackedVector2Array()
var _colors := PackedColorArray()
var _corners := PackedInt32Array()


## Laying the ground, drawing with chalk, finding the edge of the bark and melting the yard together take a fifth
## of a second; so all of that is done beforehand and kept in three files. After a change in plan.gd, in here, in
## playground.gd or in one of the models that stand still, they must be made anew:
##     gd.sh album FOLDER LIST --only      with the line: x at=playground:0,0 stage=leikkipuisto:bake
## (the test tells when that has been forgotten. Without the files the game makes it all itself, more slowly.)
const BAKED := "res://models/playground_ground.res"
const YARD := "res://models/playground_yard.res"
const SHADE := "res://models/playground_shadow.res"   # what throws the shadow of them all
const EDITION := 2


## What the files were made from, as far as the game can tell quickly.
static func mark() -> int:
	return hash([EDITION, Plan.BARK, Plan.PATHS, Plan.SAND, Plan.COURT, Plan.COURT_WIDE, Plan.HOPS, Plan.HOP_WIDE, Plan.ARCH, Plan.ROCKET,
			Plan.SWING, Plan.TRAMPOLINE, Plan.SANDPIT, Plan.STUMPS, Plan.TYRE_TREE, Plan.TYRE, Plan.KITE_TREE, Plan.PLAYHOUSE, Plan.SEESAW, Plan.RIDERS, Plan.DOME])


## And exactly: for the test.
static func fingerprint() -> int:
	var all := []
	for file in ["res://scripts/playground/plan.gd", "res://scripts/playground/yard.gd", "res://scripts/playground.gd"]:
		all.append(FileAccess.get_file_as_string(file).replace("\r", "").md5_text())
	for file in DirAccess.get_files_at("res://models"):
		if file.begins_with("playground_") and file.ends_with(".res") and file != "playground_yard.res" and file != "playground_shadow.res" and file != "playground_ground.res" and not file.contains("_sand_c") and not file.contains("_sand_d"):
			all.append(FileAccess.get_md5("res://models/" + file))
	return hash(all)


static func baked(file := BAKED) -> ArrayMesh:
	var skin: ArrayMesh = load(file) if ResourceLoader.exists(file) else null
	return skin if skin != null and skin.get_meta("mark", 0) == mark() else null


func _ready() -> void:
	name = "PlaygroundGround"
	var skin := baked()
	if skin == null:
		skin = make()
	mesh = skin
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint := ShaderMaterial.new()
	paint.shader = SHADER
	paint.set_shader_parameter(&"what", 0)
	var pieces := PackedVector4Array()
	var how := PackedVector2Array()
	for kind in 3:
		for piece: Array in [Plan.BARK, Plan.PATHS, Plan.SAND][kind]:
			pieces.append(Vector4(piece[0].x, piece[0].y, piece[1].x, piece[1].y))
			how.append(Vector2(piece[2], kind))
	paint.set_shader_parameter(&"piece_count", pieces.size())
	pieces.resize(20)
	how.resize(20)
	paint.set_shader_parameter(&"pieces", pieces)
	paint.set_shader_parameter(&"pieces_how", how)
	paint.set_shader_parameter(&"court", Vector3(Plan.COURT.x, Plan.COURT.y, Plan.COURT_WIDE))
	material_override = paint
	# Nothing wild grows here (home_planet.gd).
	world.floors.append([middle, cos(12.5 / world.planet.ground_radius), self])


## For world.floors: is this place, in metres of its own, not lawn?
func covers(at: Vector2) -> bool:
	return Plan.is_bare(at, 0.12)


func make() -> ArrayMesh:
	_lay()
	_draw_chalk()
	_tread()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_TEX_UV2] = _uv2
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _corners
	var skin := ArrayMesh.new()
	skin.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return skin


func _point(at: Vector2, lift: float, uv2 := Vector2.ZERO, color := Color(0, 0, 0, 0)) -> int:
	var dir: Vector3 = world.around(world.PLAYGROUND_AT, at)
	var spot: Vector3 = world.planet.ground_point(dir) + dir * lift
	_points.append(global_transform.affine_inverse() * spot)
	_normals.append(global_basis.inverse() * dir)
	_uv.append(at)
	_uv2.append(uv2)
	_colors.append(color)
	return _points.size() - 1


func _lay() -> void:
	var known := {}
	var n := ceili(12.2 / CELL)
	for y in range(-n, n):
		for x in range(-n, n):
			var corner := Vector2(x, y) * CELL
			if not Plan.is_bare(corner + Vector2.ONE * CELL * 0.5, CELL * 0.8):
				continue
			var four: Array[int] = []
			for k in 4:
				var key := Vector2i(x + (k & 1), y + (k >> 1))
				if not known.has(key):
					known[key] = _point(Vector2(key) * CELL, LIFT)
				four.append(known[key])
			_corners.append_array([four[0], four[1], four[2], four[1], four[3], four[2]])


## A line of chalk through these points.
func _stroke(points: Array, color := CHALK, wide := 0.034) -> void:
	var along := 0.0
	for i in points.size() - 1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var way := (b - a).normalized()
		var side := Vector2(-way.y, way.x) * wide * 0.5
		a -= way * wide * 0.3
		b += way * wide * 0.3
		var paint := Color(color, 1.0)
		var long := a.distance_to(b)
		var one := _point(a - side, LIFT + 0.004, Vector2(-1.0, along), paint)
		_point(a + side, LIFT + 0.004, Vector2(1.0, along), paint)
		_point(b - side, LIFT + 0.004, Vector2(-1.0, along + long), paint)
		_point(b + side, LIFT + 0.004, Vector2(1.0, along + long), paint)
		_corners.append_array([one, one + 2, one + 1, one + 1, one + 2, one + 3])
		along += long


func _ring(at: Vector2, wide: float, color := CHALK, high := 0.0, from := 0.0, to := 360.0, thick := 0.034) -> void:
	var points := []
	var many := maxi(5, int(absf(to - from) / 360.0 * (10.0 + wide * 22.0)))
	for k in many + 1:
		var a := deg_to_rad(lerpf(from, to, float(k) / many))
		points.append(at + Vector2(cos(a) * wide, sin(a) * (high if high > 0.0 else wide)))
	_stroke(points, color, thick)


## What children have drawn on the court. Up in a drawing is toward the west: one sees it so when
## one comes in through the arch.
func _draw_chalk() -> void:
	const DIGITS := {1: [[-1, -2, 0, -3, 0, 3]], 2: [[-2, -2, -1, -3, 1, -3, 2, -2, 2, -1, -2, 3, 2, 3]], 3: [[-2, -3, 2, -3, 0, -0.6, 1.6, 0, 2, 1.6, 1, 3, -1, 3, -2, 2]],
			4: [[1, 3, 1, -3, -2, 1, 2, 1]], 5: [[2, -3, -1.6, -3, -2, -0.4, 0.6, -0.7, 2, 0.6, 1.6, 2.6, 0, 3, -2, 2.4]], 6: [[1.6, -3, -1, -1.4, -2, 1, -1, 3, 1, 3, 2, 1.4, 1, 0, -1.6, 0.4]],
			7: [[-2, -3, 2, -3, -0.6, 3]], 8: [[0, 0, -1.6, -1.4, -1, -3, 1, -3, 1.6, -1.4, 0, 0, -2, 1.6, -1, 3, 1, 3, 2, 1.6, 0, 0]]}
	var tints := [CHALK, CHALK, ROSE, ROSE, CHALK, SKY, SKY, LEMON]
	for k in Plan.HOPS.size():
		var at: Vector2 = Plan.HOPS[k]
		var h := Plan.HOP_WIDE * 0.5
		var slip := Vector2(sin(k * 2.1), cos(k * 3.7)) * 0.012
		_stroke([at + Vector2(-h, -h) + slip, at + Vector2(h, -h), at + Vector2(h, h) - slip, at + Vector2(-h, h), at + Vector2(-h, -h) - slip], tints[k], 0.036)
		for line: Array in DIGITS[k + 1]:
			var points := []
			for i in range(0, line.size(), 2):
				# (right of a digit is north, its top is west)
				points.append(at + Vector2(float(line[i + 1]), -float(line[i])) * 0.036)
			_stroke(points, tints[k], 0.034)
	var c := Plan.COURT
	# A cat with whiskers.
	var cat := c + Vector2(0.15, 0.95)
	var far := func(x: float, y: float) -> Vector2: return cat + Vector2(-y, -x)
	_ring(cat, 0.40, CHALK, 0.0, -28.0, 208.0 + 0.0, 0.036)
	_stroke([far.call(-0.35, 0.19), far.call(-0.36, 0.56), far.call(-0.13, 0.38), far.call(0.13, 0.38), far.call(0.36, 0.56), far.call(0.35, 0.19)], CHALK, 0.036)
	for side: float in [-1.0, 1.0]:
		_ring(far.call(0.15 * side, 0.08), 0.045, SKY, 0.0, 0.0, 360.0, 0.05)
		_stroke([far.call(0.20 * side, -0.06), far.call(0.56 * side, 0.0)], CHALK, 0.028)
		_stroke([far.call(0.20 * side, -0.12), far.call(0.55 * side, -0.16)], CHALK, 0.028)
		_stroke([far.call(0.0, -0.10), far.call(0.05 * side, -0.17), far.call(0.13 * side, -0.14)], ROSE, 0.03)
	_stroke([far.call(-0.04, -0.03), far.call(0.04, -0.03), far.call(0.0, -0.09), far.call(-0.04, -0.03)], ROSE, 0.034)
	# The sun, a flower, a heart, and a small rocket with its flames.
	var sun := c + Vector2(-1.15, 1.05)
	_ring(sun, 0.19, LEMON, 0.0, 0.0, 360.0, 0.05)
	for k in 9:
		var a := k * TAU / 9.0
		_stroke([sun + Vector2.from_angle(a) * 0.27, sun + Vector2.from_angle(a) * (0.40 if k % 2 == 0 else 0.35)], LEMON, 0.036)
	var flower := c + Vector2(1.15, 1.12)
	for k in 6:
		_ring(flower + Vector2.from_angle(k * TAU / 6.0) * 0.135, 0.075, ROSE, 0.0, 0.0, 360.0, 0.03)
	_ring(flower, 0.045, LEMON, 0.0, 0.0, 360.0, 0.06)
	_stroke([flower + Vector2(0.21, 0.0), flower + Vector2(0.36, 0.02), flower + Vector2(0.52, 0.0)], MINT, 0.034)
	_stroke([flower + Vector2(0.40, 0.02), flower + Vector2(0.30, 0.13), flower + Vector2(0.42, 0.13), flower + Vector2(0.44, 0.02)], MINT, 0.03)
	var heart := c + Vector2(-1.45, -0.05)
	_stroke([heart + Vector2(0.17, 0.0), heart + Vector2(0.0, 0.16), heart + Vector2(-0.10, 0.12), heart + Vector2(-0.10, 0.03), heart + Vector2(-0.04, 0.0),
			heart + Vector2(-0.10, -0.03), heart + Vector2(-0.10, -0.12), heart + Vector2(0.0, -0.16), heart + Vector2(0.17, 0.0)], ROSE, 0.04)
	var ship := c + Vector2(0.35, -1.45)
	_stroke([ship + Vector2(0.22, 0.10), ship + Vector2(-0.10, 0.12), ship + Vector2(-0.34, 0.0), ship + Vector2(-0.10, -0.12), ship + Vector2(0.22, -0.10), ship + Vector2(0.22, 0.10)], CHALK, 0.032)
	_ring(ship + Vector2(-0.06, 0.0), 0.05, SKY, 0.0, 0.0, 360.0, 0.03)
	for side: float in [-1.0, 1.0]:
		_stroke([ship + Vector2(0.05, 0.11 * side), ship + Vector2(0.28, 0.23 * side), ship + Vector2(0.20, 0.10 * side)], MINT, 0.032)
	for y: float in [-0.07, 0.0, 0.07]:
		_stroke([ship + Vector2(0.27, y), ship + Vector2(0.38 + 0.07 * absf(sin(y * 40.0)), y * 1.3)], LEMON, 0.034)


## A cat has walked from the arch over the path to the sand.
func _tread() -> void:
	var way := Curve2D.new()
	for place: Vector2 in [Vector2(10.4, -1.2), Vector2(8.6, -1.0), Vector2(7.4, 0.1), Vector2(7.1, 1.8), Vector2(5.6, 2.9), Vector2(3.4, 3.7), Vector2(1.9, 5.2)]:
		var n := way.point_count
		way.add_point(place)
		if n > 0:
			var half := (place - way.get_point_position(n - 1)) * 0.22
			way.set_point_out(n - 1, way.get_point_out(n - 1) + half)
			way.set_point_in(n, -half)
	var long := way.get_baked_length()
	var step := 0
	var s := 0.1
	while s < long:
		var at := way.sample_baked(s)
		var ahead := (way.sample_baked(s + 0.05) - way.sample_baked(s - 0.05)).normalized()
		var side := Vector2(-ahead.y, ahead.x)
		at += side * (0.075 if step % 2 == 0 else -0.075)
		s += 0.17 if step % 2 == 0 else 0.13
		step += 1
		if at.distance_to(Plan.COURT) < Plan.COURT_WIDE + 0.2 or minf(Plan.edge(Plan.PATHS, at), Plan.edge(Plan.SAND, at)) > -0.1:
			continue
		var paint := Color(0.80, 0.70, 0.52, 0.5)
		var first := _points.size()
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			_point(at + side * corner.x * 0.058 - ahead * corner.y * 0.058, LIFT + 0.004, corner, paint)
		_corners.append_array([first, first + 1, first + 2, first + 1, first + 3, first + 2])
