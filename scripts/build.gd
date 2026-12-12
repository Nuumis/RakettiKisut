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
		if shape != null and shape.get_child_count() == 0 and shape.mesh is PrimitiveMesh and shape.material_override != null \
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
