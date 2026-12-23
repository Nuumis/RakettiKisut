extends MeshInstance3D
## Spots of light that wander over the walls, the floor and the ceiling of a room: the stars of a star
## lamp or the dots of a mirror ball. One draw. Each spot lies flat on what its ray meets (home_spots.gdshader).
##
##     _light = Spots.of(room, from, 90, colours, "star")   `from` is where the lamp is, in the frame of the room

const SHADER := preload("res://shaders/home_spots.gdshader")

## 0 (dark) to 1, and how far it has turned.
var bright := 0.0:
	set(to):
		bright = to
		visible = to > 0.004
		(material_override as ShaderMaterial).set_shader_parameter(&"bright", to)
var turned := 0.0:
	set(to):
		turned = to
		(material_override as ShaderMaterial).set_shader_parameter(&"turned", to)


## `up_from`: no ray goes lower than this (its height, -1 to 1). `size` is how wide a spot is, one metre from the lamp.
static func of(room: Node3D, from: Vector3, count: int, colors: Array, shape := "dot", up_from := -1.0, size := 0.05) -> MeshInstance3D:
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var tints := PackedColorArray()
	var corners := PackedInt32Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for k in count:
		# Evenly round about, each a little beside its place.
		var y := lerpf(up_from, 0.97, (k + 0.5) / count)
		var a := k * 2.39996 + rng.randf_range(-0.25, 0.25)
		var flat := sqrt(maxf(1.0 - y * y, 0.0))
		var way := Vector3(cos(a) * flat, y, sin(a) * flat)
		var tint: Color = colors[k % colors.size()]
		tint.a = rng.randf_range(0.65, 1.25) * size * 4.0
		var first := points.size()
		for corner: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(1.0, 1.0), Vector2(-1.0, 1.0)]:
			points.append(way)
			uvs.append(corner)
			tints.append(tint)
		corners.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = tints
	arrays[Mesh.ARRAY_INDEX] = corners
	var own := ArrayMesh.new()
	own.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var it: MeshInstance3D = (load("res://scripts/home/goods/spots.gd") as GDScript).new()
	it.mesh = own
	it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	it.custom_aabb = AABB(Vector3(-20.0, -10.0, -20.0), Vector3(40.0, 20.0, 40.0))
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter(&"lamp", from)
	m.set_shader_parameter(&"star", 1.0 if shape == "star" else 0.0)
	# Each wall is a plane with the room on its side.
	var planes := PackedVector4Array()
	var holes := PackedVector4Array()
	var sills := PackedFloat32Array()
	for wall: Dictionary in room.walls:
		var frame: Transform3D = wall["frame"]
		planes.append(Vector4(frame.basis.z.x, 0.0, frame.basis.z.z, frame.basis.z.dot(frame.origin)))
		for opening: Dictionary in wall["openings"]:
			var middle := frame * Vector3(opening["u"], 0.0, 0.0)
			if holes.size() < 10:
				holes.append(Vector4(middle.x, middle.z, float(opening["wide"]) * 0.5 + 0.10, room.ground + float(opening["top"]) + 0.10))
				sills.append(room.ground + float(opening["low"]))
	planes.append(Vector4(0.0, 1.0, 0.0, room.ground + 0.045))
	planes.append(Vector4(0.0, -1.0, 0.0, -(room.ground + room.high)))
	m.set_shader_parameter(&"count", planes.size())
	while planes.size() < 10:
		planes.append(Vector4.ZERO)
	m.set_shader_parameter(&"planes", planes)
	m.set_shader_parameter(&"hole_count", holes.size())
	while holes.size() < 10:
		holes.append(Vector4.ZERO)
		sills.append(0.0)
	m.set_shader_parameter(&"holes", holes)
	m.set_shader_parameter(&"sills", sills)
	it.material_override = m
	it.bright = 0.0
	return it
