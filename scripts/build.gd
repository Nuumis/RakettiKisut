extends RefCounted
## Small helpers for building models out of simple shapes.
## Every function adds the new shape to `parent` and returns it.
##
## Shapes of the same size share one mesh, so never change the mesh of a shape
## that is already made: resize the shape itself instead.

## Every mesh made so far, by its kind and measures.
static var _meshes := {}
## The points of those meshes. The graphics card hands them back slowly, and the
## same ones are asked for again and again when models are melted together.
static var _points := {}


static func add(parent: Node3D, mesh: Mesh, mat: Material, pos := Vector3.ZERO,
		rot_deg := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	parent.add_child(mi)
	return mi


static func sphere(parent: Node3D, radius: float, mat: Material, pos := Vector3.ZERO,
		scl := Vector3.ONE, segments := 16) -> MeshInstance3D:
	return add(parent, _sphere_mesh(radius, segments, maxi(int(segments * 0.5), 4)), mat, pos, Vector3.ZERO, scl)


## A ball or a rod as a bare mesh, for things that come and go all the time.
static func sphere_mesh(radius: float, segments: int) -> Mesh:
	return _sphere_mesh(radius, segments, maxi(int(segments * 0.5), 4))


static func cylinder_mesh(top: float, bottom: float, height: float, segments: int) -> Mesh:
	var key := ["cylinder", top, bottom, height, segments]
	if not _meshes.has(key):
		var m := CylinderMesh.new()
		m.top_radius = top
		m.bottom_radius = bottom
		m.height = height
		m.radial_segments = segments
		m.rings = 1
		_meshes[key] = m
	return _meshes[key]


static func _sphere_mesh(radius: float, segments: int, rings: int) -> SphereMesh:
	var key := ["sphere", radius, segments, rings]
	var m: SphereMesh = _meshes.get(key)
	if m == null:
		m = SphereMesh.new()
		m.radius = radius
		m.height = radius * 2.0
		m.radial_segments = segments
		m.rings = rings
		_meshes[key] = m
	return m


static func box(parent: Node3D, size: Vector3, mat: Material, pos := Vector3.ZERO,
		rot_deg := Vector3.ZERO) -> MeshInstance3D:
	return add(parent, _box_mesh(size), mat, pos, rot_deg)


static func _box_mesh(size: Vector3) -> BoxMesh:
	var key := ["box", size]
	var m: BoxMesh = _meshes.get(key)
	if m == null:
		m = BoxMesh.new()
		m.size = size
		_meshes[key] = m
	return m


## A cylinder standing upright. Different top and bottom radius gives a cone or a skirt shape.
static func cylinder(parent: Node3D, top: float, bottom: float, height: float, mat: Material,
		pos := Vector3.ZERO, rot_deg := Vector3.ZERO, segments := 12) -> MeshInstance3D:
	var key := ["cylinder", top, bottom, height, segments]
	var m: CylinderMesh = _meshes.get(key)
	if m == null:
		m = CylinderMesh.new()
		m.top_radius = top
		m.bottom_radius = bottom
		m.height = height
		m.radial_segments = segments
		m.rings = 1
		_meshes[key] = m
	return add(parent, m, mat, pos, rot_deg)


static func capsule(parent: Node3D, radius: float, height: float, mat: Material,
		pos := Vector3.ZERO, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var key := ["capsule", radius, height]
	var m: CapsuleMesh = _meshes.get(key)
	if m == null:
		m = CapsuleMesh.new()
		m.radius = radius
		m.height = height
		m.radial_segments = 10
		m.rings = 4
		_meshes[key] = m
	return add(parent, m, mat, pos, rot_deg)


static func torus(parent: Node3D, inner: float, outer: float, mat: Material,
		pos := Vector3.ZERO, rot_deg := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var key := ["torus", inner, outer]
	var m: TorusMesh = _meshes.get(key)
	if m == null:
		m = TorusMesh.new()
		m.inner_radius = inner
		m.outer_radius = outer
		m.rings = 24
		m.ring_segments = 8
		_meshes[key] = m
	return add(parent, m, mat, pos, rot_deg, scl)


## Something round like a vase, turned on a lathe. `profile` is its outline from
## the top down as Vector3(radius, height, how deep its folds are); with `folds`
## it has that many folds all the way round, like a skirt. Radius 0 closes an end.
static func lathe(parent: Node3D, profile: Array, mat: Material, pos := Vector3.ZERO, rot_deg := Vector3.ZERO,
		segments := 20, folds := 0, turn := 0.0) -> MeshInstance3D:
	var key := ["lathe", profile, segments, folds, turn]
	if not _meshes.has(key):
		var rows := []
		for ring: Vector3 in profile:
			var row := PackedVector3Array()
			for i in segments:
				var a := i * TAU / segments
				var r := ring.x + ring.z * cos(a * folds + turn)
				row.append(Vector3(sin(a) * r, ring.y, cos(a) * r))
			rows.append(row)
		_meshes[key] = _skin(rows)
	return add(parent, _meshes[key], mat, pos, rot_deg)


## A soft rope through `points`, `thick` metres from its middle at each of them:
## a lock of hair, the end of a scarf, an eyebrow. `flat` below 1 presses it
## flat along Z. Thickness 0 makes a pointed end, any other a round one.
static func rope(parent: Node3D, points: Array, thick: Array, mat: Material, sides := 8, smooth := 3, flat := 1.0) -> MeshInstance3D:
	var key := ["rope", points, thick, sides, smooth, flat]
	if not _meshes.has(key):
		var line := PackedVector3Array()
		var wide := PackedFloat32Array()
		for i in points.size() - 1:
			var before: Vector3 = points[maxi(i - 1, 0)]
			var a: Vector3 = points[i]
			var b: Vector3 = points[i + 1]
			var after: Vector3 = points[mini(i + 2, points.size() - 1)]
			for k in smooth:
				var t := float(k) / smooth
				line.append(a.cubic_interpolate(b, before, after, t))
				wide.append(lerpf(thick[i], thick[i + 1], t))
		line.append(points[-1])
		wide.append(thick[-1])
		# Round ends: two smaller rings beyond each.
		for end in 2:
			var tip := line[-1] if end == 0 else line[0]
			var inner := line[-2] if end == 0 else line[1]
			var r := wide[-1] if end == 0 else wide[0]
			if r > 0.001:
				var out := (tip - inner).normalized()
				for step: Array in [[0.5, 0.87], [0.87, 0.5]]:
					if end == 0:
						line.append(tip + out * r * float(step[0]))
						wide.append(r * float(step[1]))
					else:
						line.insert(0, tip + out * r * float(step[0]))
						wide.insert(0, r * float(step[1]))
		var rows := []
		var side := Vector3.ZERO
		for i in line.size():
			var along := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
			if side == Vector3.ZERO:
				side = along.cross(Vector3.BACK)
				if side.length() < 0.1:
					side = along.cross(Vector3.RIGHT)
			side = (side - along * side.dot(along)).normalized()
			var other := along.cross(side)
			var row := PackedVector3Array()
			for k in sides:
				var a := k * TAU / sides
				var out := side * cos(a) + other * sin(a)
				row.append(line[i] + out * Vector3(1.0, 1.0, flat) * wide[i])
			rows.append(row)
		_meshes[key] = _skin(rows)
	return add(parent, _meshes[key], mat)


## Puts a closed skin over rings of points, each with the same number of them.
static func _skin(rows: Array) -> ArrayMesh:
	var sides: int = rows[0].size()
	var points := PackedVector3Array()
	var corners := PackedInt32Array()
	for row: PackedVector3Array in rows:
		points.append_array(row)
	for j in rows.size() - 1:
		for i in sides:
			var a := j * sides + i
			var b := j * sides + (i + 1) % sides
			corners.append_array([a, b, a + sides, b, b + sides, a + sides])
	# Lids on both ends.
	for end in 2:
		var first := 0 if end == 0 else (rows.size() - 1) * sides
		var middle := Vector3.ZERO
		for i in sides:
			middle += points[first + i] / sides
		var hub := points.size()
		points.append(middle)
		for i in sides:
			var a := first + i
			var b := first + (i + 1) % sides
			corners.append_array([hub, b, a] if end == 0 else [hub, a, b])
	# Which way round the corners go is checked by the volume they hold: Godot
	# wants them clockwise seen from outside, which makes it negative.
	var volume := 0.0
	for t in range(0, corners.size(), 3):
		volume += points[corners[t]].dot(points[corners[t + 1]].cross(points[corners[t + 2]]))
	if volume > 0.0:
		for t in range(0, corners.size(), 3):
			var swap := corners[t + 1]
			corners[t + 1] = corners[t + 2]
			corners[t + 2] = swap
	var normals := PackedVector3Array()
	normals.resize(points.size())
	for t in range(0, corners.size(), 3):
		var a := points[corners[t]]
		var out := (points[corners[t + 2]] - a).cross(points[corners[t + 1]] - a)
		for k in 3:
			normals[corners[t + k]] += out
	for i in normals.size():
		normals[i] = normals[i].normalized() if normals[i].length() > 0.0 else Vector3.UP
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = corners
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_points[mesh] = arrays
	return mesh


## A pipe standing on end, open at both ends: `inner` and `outer` are its radii.
static func pipe(parent: Node3D, inner: float, outer: float, height: float, mat: Material, pos := Vector3.ZERO, rot_deg := Vector3.ZERO, sides := 24) -> MeshInstance3D:
	var key := ["pipe", inner, outer, height, sides]
	if not _meshes.has(key):
		var quads := []
		var h := height * 0.5
		for i in sides:
			var a := Vector3(sin(i * TAU / sides), 0.0, cos(i * TAU / sides))
			var b := Vector3(sin((i + 1) * TAU / sides), 0.0, cos((i + 1) * TAU / sides))
			var up := Vector3.UP * h
			quads.append([[a * outer - up, b * outer - up, b * outer + up, a * outer + up], [a, b, b, a]])
			quads.append([[b * inner - up, a * inner - up, a * inner + up, b * inner + up], [-b, -a, -a, -b]])
			quads.append([[a * inner + up, a * outer + up, b * outer + up, b * inner + up], []])
			quads.append([[a * outer - up, a * inner - up, b * inner - up, b * outer - up], []])
		_meshes[key] = _patch(quads)
	return add(parent, _meshes[key], mat, pos, rot_deg)


## A board (`size` wide, high and thick) with a round hole of this `radius`, `up`
## metres above its lower edge. The board stands on `pos`.
static func board_with_hole(parent: Node3D, size: Vector3, radius: float, up: float, mat: Material, pos := Vector3.ZERO, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var key := ["hole", size, radius, up]
	if not _meshes.has(key):
		var corners := [Vector2(-size.x * 0.5, -up), Vector2(size.x * 0.5, -up), Vector2(size.x * 0.5, size.y - up), Vector2(-size.x * 0.5, size.y - up)]
		var angles := []
		for c: Vector2 in corners:
			angles.append(c.angle())
		for i in 20:
			angles.append(wrapf(i * TAU / 20.0 + 0.07, -PI, PI))
		angles.sort()
		var z := Vector3(0.0, 0.0, size.z * 0.5)
		var quads := []
		for i in angles.size():
			var ends := []
			for a: float in [angles[i], angles[(i + 1) % angles.size()]]:
				var way := Vector2(cos(a), sin(a))
				# Where this way leaves the board.
				var far := INF
				if absf(way.x) > 0.0001:
					far = minf(far, size.x * 0.5 / absf(way.x))
				if absf(way.y) > 0.0001:
					far = minf(far, (size.y - up if way.y > 0.0 else up) / absf(way.y))
				var out := way * far
				ends.append([Vector3(way.x * radius, way.y * radius + up, 0.0), Vector3(out.x, out.y + up, 0.0), Vector3(way.x, way.y, 0.0)])
			var a0: Vector3 = ends[0][0]
			var a1: Vector3 = ends[0][1]
			var b0: Vector3 = ends[1][0]
			var b1: Vector3 = ends[1][1]
			quads.append([[a0 + z, a1 + z, b1 + z, b0 + z], []])
			quads.append([[b0 - z, b1 - z, a1 - z, a0 - z], []])
			quads.append([[a0 - z, a0 + z, b0 + z, b0 - z], [-ends[0][2], -ends[0][2], -ends[1][2], -ends[1][2]]])
			quads.append([[a1 + z, a1 - z, b1 - z, b1 + z], []])
		_meshes[key] = _patch(quads)
	return add(parent, _meshes[key], mat, pos, rot_deg)


## A board sawn along `outline` (its corners, as Vector2), `thick` metres thick and
## with its edges planed off by `bevel`: a fin, a star, a paw. It lies in the
## XY plane, with its middle at `pos`.
static func plate(parent: Node3D, outline: Array, thick: float, mat: Material, pos := Vector3.ZERO, rot_deg := Vector3.ZERO, bevel := 0.02) -> MeshInstance3D:
	var key := ["plate", outline, thick, bevel]
	if not _meshes.has(key):
		var rim := PackedVector2Array(outline)
		var area := 0.0
		for i in rim.size():
			area += rim[i].cross(rim[(i + 1) % rim.size()])
		if area < 0.0:
			rim.reverse()  # anticlockwise from the front
		var inner := PackedVector2Array()
		for i in rim.size():
			var a := (rim[i] - rim[posmod(i - 1, rim.size())]).normalized()
			var b := (rim[(i + 1) % rim.size()] - rim[i]).normalized()
			var in_way := (a.orthogonal() + b.orthogonal()) * -0.5
			inner.append(rim[i] + in_way * bevel / maxf(0.35, in_way.length_squared()))
		var h := thick * 0.5
		var quads := []
		for i in rim.size():
			var j := (i + 1) % rim.size()
			var steps := [[inner, h], [rim, h - minf(bevel, h)], [rim, minf(bevel, h) - h], [inner, -h]]
			for k in 3:
				var top: PackedVector2Array = steps[k][0]
				var low: PackedVector2Array = steps[k + 1][0]
				if k == 1 and bevel >= h:
					continue
				quads.append([[_lift(low[i], steps[k + 1][1]), _lift(low[j], steps[k + 1][1]), _lift(top[j], steps[k][1]), _lift(top[i], steps[k][1])], []])
		var faces := Geometry2D.triangulate_polygon(inner)
		for t in range(0, faces.size(), 3):
			var a := inner[faces[t]]
			var b := inner[faces[t + 1]]
			var c := inner[faces[t + 2]]
			if (b - a).cross(c - a) < 0.0:
				var swap := b
				b = c
				c = swap
			quads.append([[_lift(a, h), _lift(b, h), _lift(c, h), _lift(c, h)], []])
			quads.append([[_lift(c, -h), _lift(b, -h), _lift(a, -h), _lift(a, -h)], []])
		_meshes[key] = _patch(quads)
	return add(parent, _meshes[key], mat, pos, rot_deg)


static func _lift(at: Vector2, z: float) -> Vector3:
	return Vector3(at.x, at.y, z)


## The corners of a star with `points` points, for plate().
static func star(points: int, outer: float, inner: float) -> Array:
	var corners := []
	for k in points * 2:
		corners.append(Vector2.from_angle(PI * 0.5 + k * PI / points) * (outer if k % 2 == 0 else inner))
	return corners


## Flat pieces with four corners each, as [[a, b, c, d], [a normal for each, or
## none]]. The corners go anticlockwise seen from the side that shows.
static func _patch(quads: Array) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var corners := PackedInt32Array()
	for quad in quads:
		var at: Array = quad[0]
		var flat: Vector3 = ((at[1] as Vector3) - (at[0] as Vector3)).cross((at[2] as Vector3) - (at[0] as Vector3))
		var first := points.size()
		for k in 4:
			points.append(at[k])
			normals.append((quad[1][k] as Vector3) if not (quad[1] as Array).is_empty() else flat.normalized())
		corners.append_array([first, first + 2, first + 1, first, first + 3, first + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = corners
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_points[mesh] = arrays
	return mesh


## An empty node to hang other shapes on, e.g. a shoulder that an arm swings from.
static func pivot(parent: Node3D, pos := Vector3.ZERO, rot_deg := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees = rot_deg
	parent.add_child(n)
	return n


## Stops a group of shapes from casting shadows (for tiny things where it is not worth it).
static func no_shadows(node: Node) -> void:
	if node is GeometryInstance3D:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		no_shadows(child)


## Melts the shapes that hang on the same node and have the same material into
## one shape, so that a model made of many little shapes is quick to draw.
## Joints that move stay joints. Shapes marked with the meta "keep" are left alone.
## With `scenery` it also leaves alone everything that has a script of its own,
## such as a cat behind a counter: only its own script knows what moves in it.
static func bake(node: Node, scenery := false) -> void:
	var groups := {}
	for child in node.get_children():
		var shape := child as MeshInstance3D
		if shape != null and shape.get_child_count() == 0 and (shape.mesh is PrimitiveMesh or _points.has(shape.mesh)) and shape.material_override != null \
				and not shape.has_meta("keep"):
			var kind := [shape.material_override, shape.cast_shadow]
			if not groups.has(kind):
				groups[kind] = []
			groups[kind].append(shape)
		elif not scenery or child.get_script() == null:
			bake(child, scenery)
	for kind in groups:
		var shapes: Array = groups[kind]
		if shapes.size() < 2:
			continue
		var points := PackedVector3Array()
		var normals := PackedVector3Array()
		var corners := PackedInt32Array()
		for shape: MeshInstance3D in shapes:
			# Every ball is the same ball, and every box the same box, only resized.
			var mesh_used := shape.mesh
			var at := shape.transform
			if mesh_used is BoxMesh:
				at = at.scaled_local((mesh_used as BoxMesh).size)
				mesh_used = _box_mesh(Vector3.ONE)
			elif mesh_used is SphereMesh and is_equal_approx(mesh_used.height, mesh_used.radius * 2.0):
				at = at.scaled_local(Vector3.ONE * mesh_used.radius)
				mesh_used = _sphere_mesh(1.0, mesh_used.radial_segments, mesh_used.rings)
			if not _points.has(mesh_used):
				_points[mesh_used] = (mesh_used as PrimitiveMesh).get_mesh_arrays()
			var arrays: Array = _points[mesh_used]
			var first := points.size()
			points.append_array(at * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array))
			normals.append_array(Transform3D(at.basis.inverse().transposed(), Vector3.ZERO) * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array))
			for corner in (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array):
				corners.append(first + corner)
		var all := []
		all.resize(Mesh.ARRAY_MAX)
		all[Mesh.ARRAY_VERTEX] = points
		all[Mesh.ARRAY_NORMAL] = normals
		all[Mesh.ARRAY_INDEX] = corners
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
		var one := MeshInstance3D.new()
		one.mesh = mesh
		one.material_override = kind[0]
		one.cast_shadow = kind[1]
		one.visibility_range_end = shapes[0].visibility_range_end
		node.add_child(one)
		for shape: MeshInstance3D in shapes:
			node.remove_child(shape)
			shape.free()


## The same for a model in which nothing moves at all: its joints are done away
## with as well, so that all shapes of one material become one.
static func melt(node: Node3D) -> void:
	_lift_out(node, node, Transform3D.IDENTITY)
	bake(node, true)


static func _lift_out(node: Node3D, top: Node3D, at: Transform3D) -> void:
	for child in node.get_children():
		var shape := child as MeshInstance3D
		if shape != null:
			if node != top and shape.get_child_count() == 0:
				node.remove_child(shape)
				shape.transform = at * shape.transform
				top.add_child(shape)
		elif child.get_class() == "Node3D" and child.get_script() == null:
			_lift_out(child, top, at * (child as Node3D).transform)
