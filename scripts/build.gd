extends RefCounted
## Small helpers for building models out of simple shapes.
## Every function adds the new shape to `parent` and returns it.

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
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = segments
	m.rings = maxi(int(segments * 0.5), 4)
	return add(parent, m, mat, pos, Vector3.ZERO, scl)


static func box(parent: Node3D, size: Vector3, mat: Material, pos := Vector3.ZERO,
		rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return add(parent, m, mat, pos, rot_deg)


## A cylinder standing upright. Different top and bottom radius gives a cone or a skirt shape.
static func cylinder(parent: Node3D, top: float, bottom: float, height: float, mat: Material,
		pos := Vector3.ZERO, rot_deg := Vector3.ZERO, segments := 12) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = segments
	m.rings = 1
	return add(parent, m, mat, pos, rot_deg)


static func capsule(parent: Node3D, radius: float, height: float, mat: Material,
		pos := Vector3.ZERO, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = height
	m.radial_segments = 10
	m.rings = 4
	return add(parent, m, mat, pos, rot_deg)


static func torus(parent: Node3D, inner: float, outer: float, mat: Material,
		pos := Vector3.ZERO, rot_deg := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = 24
	m.ring_segments = 8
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
