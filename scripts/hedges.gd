extends Node3D
## The hedges of the giant maze, and the solid walls inside them.
##
## They are planted in pieces (maze.gd pieces()), and every piece is one of a
## few shapes used over and over. The roses on them tell how near the heart of
## the maze is: yellow far out, then pink, then red.
##
## Until the maze has been solved there is an unseen wall above every hedge, so
## that nobody can jump over; open_sky() takes it away.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Maze := preload("res://scripts/maze.gd")

const HIGH := 2.8
## This much of a hedge is in the ground, so that no light shows under it on a slope.
const SUNK := 0.45
## How high the unseen walls reach.
const SKY := 11.0
## The camera sees through this layer, as through glass (greenhouse.gd).
const GLASS_LAYER := 4
## Leaves and roses are only drawn within this many metres.
const NEAR := 80.0
const SHAPES := 2
const SECTORS := 6

## From the heart outward: the last ring of each band, leaves [lit, shade], the light leaves, the roses.
const BANDS := [
	[5, [Color("2f7d5b"), Color("1c5846")], [Color("4fa173"), Color("2c7557")], [Color("e03a46"), Color("a82038")]],
	[11, [Color("3f8f5c"), Color("276b4a")], [Color("66b576"), Color("3d8a5c")], [Color("f58fa8"), Color("cf5f80")]],
	[99, [Color("5fa552"), Color("3b7d45")], [Color("8ecb6c"), Color("58a052")], [Color("ffd75a"), Color("dca332")]],
]

var planet
var maze: Maze

var _high: StaticBody3D


static func band_of(ring: int) -> int:
	for k in BANDS.size():
		if ring <= int(BANDS[k][0]):
			return k
	return BANDS.size() - 1


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 515
	var bodies := []
	var trims := []
	for band in BANDS.size():
		var body_row := []
		var trim_row := []
		for k in SHAPES:
			var pair := _shape(rng, BANDS[band])
			body_row.append(pair[0])
			trim_row.append(pair[1])
		bodies.append(body_row)
		trims.append(trim_row)
	var low := _solid(1)
	_high = _solid(GLASS_LAYER)
	var boxes := {}
	var groups := {}
	for piece in maze.pieces():
		var a: Vector3 = planet.ground_point(piece[0])
		var b: Vector3 = planet.ground_point(piece[1])
		var long := a.distance_to(b)
		var up := (a + b).normalized()
		var along := (b - a).normalized()
		along = (along - up * along.dot(up)).normalized()
		var frame := Transform3D(Basis(along, up, along.cross(up)), (a + b) * 0.5 - up * SUNK)
		var stretch := (long + 0.16) / Maze.PIECE
		var key := [band_of(piece[2]), rng.randi() % SHAPES, int(fposmod(maze.measure(up).y, TAU) / TAU * SECTORS)]
		if not groups.has(key):
			groups[key] = []
		var turned := frame
		if rng.randf() < 0.5:
			turned.basis = turned.basis.rotated(up, PI)
		groups[key].append(Transform3D(turned.basis.scaled_local(Vector3(stretch, rng.randf_range(0.97, 1.03), 1.0)), turned.origin))
		# Walls of the same length share one shape.
		var size := snappedf(long + 0.2, 0.1)
		if not boxes.has(size):
			boxes[size] = [_box(size, HIGH + SUNK), _box(size, SKY - HIGH)]
		_put(low, boxes[size][0], frame.translated_local(Vector3(0.0, (HIGH + SUNK) * 0.5, 0.0)))
		_put(_high, boxes[size][1], frame.translated_local(Vector3(0.0, SUNK + (SKY + HIGH) * 0.5, 0.0)))
	for key in groups:
		_batch(bodies[key[0]][key[1]], groups[key], 0.0)
		_batch(trims[key[0]][key[1]], groups[key], NEAR)


## Nothing above the hedges any more: from now on she may fly and jump over them.
func open_sky() -> void:
	if _high != null:
		_high.queue_free()
		_high = null


func _solid(layer: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	body.add_to_group("slippery")  # a hedge is too soft to kick off from
	add_child(body)
	return body


func _box(long: float, high: float) -> BoxShape3D:
	var shape := BoxShape3D.new()
	shape.size = Vector3(long, high, Maze.THICK - 0.1)
	return shape


func _put(body: StaticBody3D, shape: Shape3D, at: Transform3D) -> void:
	var holder := body.create_shape_owner(body)
	body.shape_owner_set_transform(holder, at)
	body.shape_owner_add_shape(holder, shape)


func _batch(mesh: Mesh, spots: Array, seen_from: float) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = spots.size()
	for i in spots.size():
		batch.set_instance_transform(i, spots[i])
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = batch
	if seen_from > 0.0:
		shown.visibility_range_end = seen_from
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shown)


# ------------------------------------------------------------ the shape of a piece

## The outline of a hedge seen from its end: [to the side, up], from one foot over the top to the other.
static func _outline() -> Array[Vector2]:
	var half := Maze.THICK * 0.5
	var top := HIGH + SUNK
	var line: Array[Vector2] = []
	for p: Vector2 in [Vector2(1.0, 0.0), Vector2(1.06, 0.28), Vector2(1.04, 0.58), Vector2(0.98, 0.84), Vector2(0.8, 0.95), Vector2(0.42, 1.0)]:
		line.append(Vector2(p.x * half, p.y * top))
	for k in range(5, -1, -1):
		line.append(Vector2(-line[k].x, line[k].y))
	return line


## A place on the skin of the hedge: `u` from end to end (0 to 1), `v` along the
## outline. The lumps are the same at both ends, so that the pieces fit together.
static func _skin(line: Array[Vector2], u: float, v: float, shape: int) -> Vector3:
	var at := clampf(v, 0.0, 1.0) * (line.size() - 1)
	var k := mini(int(at), line.size() - 2)
	var p := line[k].lerp(line[k + 1], at - k)
	var way := line[k + 1] - line[k]
	var out := Vector2(way.y, -way.x).normalized()
	if out.dot(p - Vector2(0.0, 1.4)) < 0.0:
		out = -out
	var lump := 0.06 * sin(TAU * u + p.y * 2.7 + shape * 1.3 * sin(PI * u)) + 0.05 * sin(TAU * 2.0 * u - p.y * 4.3 + p.x * 3.0)
	p += out * lump
	return Vector3((u - 0.5) * Maze.PIECE, p.y, p.x)


## One piece of hedge, as [its body, its leaves and roses].
static func _shape(rng: RandomNumberGenerator, band: Array) -> Array:
	var shape := rng.randi() % 7
	var line := _outline()
	var body := SurfaceTool.new()
	body.begin(Mesh.PRIMITIVE_TRIANGLES)
	var across := 6
	var around := 14
	for i in across + 1:
		for j in around + 1:
			var u := float(i) / across
			var v := float(j) / around
			var here := _skin(line, u, v, shape)
			var ahead := _skin(line, u + 0.01, v, shape) - _skin(line, u - 0.01, v, shape)
			var side := _skin(line, u, minf(v + 0.02, 1.0), shape) - _skin(line, u, maxf(v - 0.02, 0.0), shape)
			var out := ahead.cross(side).normalized()
			if out.dot(Vector3(0.0, here.y - 1.6, here.z * 3.0)) < 0.0:
				out = -out
			body.set_normal(out)
			body.add_vertex(here)
	for i in across:
		for j in around:
			var a := i * (around + 1) + j
			var b := a + around + 1
			for k: int in [a, b, a + 1, a + 1, b, b + 1]:
				body.add_index(k)
	# The two ends, for where a hedge stops.
	var first := (across + 1) * (around + 1)
	for end in 2:
		var way := Vector3(end * 2.0 - 1.0, 0.0, 0.0)
		for j in around + 1:
			body.set_normal(way)
			body.add_vertex(_skin(line, float(end), float(j) / around, shape))
		for j in range(1, around):
			var corners := [first, first + j, first + j + 1] if end == 0 else [first, first + j + 1, first + j]
			for k: int in corners:
				body.add_index(k)
		first += around + 1
	var arrays := body.commit_to_arrays()
	_turn_outward(arrays)
	var whole := ArrayMesh.new()
	whole.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	whole.surface_set_material(0, Mat.pair(band[1]))

	# Leaves that stick out and catch the light.
	var leaves := SurfaceTool.new()
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 64:
		var u := rng.randf_range(0.02, 0.98)
		var v := rng.randf_range(0.06, 0.94)
		var here := _skin(line, u, v, shape)
		var out := Vector3(0.0, clampf((here.y - 2.5) * 1.6, 0.0, 1.0), here.z * 1.6).normalized()
		out = (out + Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.1, 0.6), rng.randf_range(-0.3, 0.3))).normalized()
		var tip := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(0.2, 1.0), rng.randf_range(-0.4, 0.4))
		tip = (tip - out * tip.dot(out)).normalized()
		var wide := out.cross(tip)
		var long := rng.randf_range(0.1, 0.17)
		here += out * 0.03
		for corner: Vector3 in [here - tip * long, here - wide * long * 0.5, here + tip * long, here - tip * long, here + tip * long, here + wide * long * 0.5]:
			leaves.set_normal(out)
			leaves.add_vertex(corner)
	var trim := ArrayMesh.new()
	var leaf_arrays := leaves.commit_to_arrays()
	_turn_outward(leaf_arrays)
	trim.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, leaf_arrays)
	trim.surface_set_material(0, Mat.pair(band[2]))
	# Roses: a ball of petals with a paler middle would be too small to see, so just the ball and a bud.
	var roses := SurfaceTool.new()
	roses.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 7
	ball.rings = 4
	for k in 5:
		var here := _skin(line, (k + rng.randf_range(0.2, 0.8)) / 5.0, rng.randf_range(0.2, 0.42) if k % 2 == 0 else rng.randf_range(0.58, 0.8), shape)
		var r := rng.randf_range(0.09, 0.14)
		roses.append_from(ball, 0, Transform3D(Basis.from_scale(Vector3(r, r * 0.9, r)), here))
		roses.append_from(ball, 0, Transform3D(Basis.from_scale(Vector3.ONE * r * 0.62), here + Vector3(rng.randf_range(-0.1, 0.1), 0.05, signf(here.z) * r * 0.6)))
	roses.commit(trim)
	trim.surface_set_material(1, Mat.pair(band[3]))
	return [whole, trim]


## Godot wants the corners of a triangle clockwise, seen from the side its normals point to.
static func _turn_outward(arrays: Array) -> void:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var corners := PackedInt32Array()
	if arrays[Mesh.ARRAY_INDEX] != null:
		corners = arrays[Mesh.ARRAY_INDEX]
	else:
		corners = PackedInt32Array(range(points.size()))
	for t in range(0, corners.size(), 3):
		var face := (points[corners[t + 2]] - points[corners[t]]).cross(points[corners[t + 1]] - points[corners[t]])
		if face.dot(normals[corners[t]] + normals[corners[t + 1]] + normals[corners[t + 2]]) < 0.0:
			var swap := corners[t + 1]
			corners[t + 1] = corners[t + 2]
			corners[t + 2] = swap
	arrays[Mesh.ARRAY_INDEX] = corners
