extends MeshInstance3D
## Small waves that run up the sand (shaders/surf.gdshader): one ribbon that lies on the beach along the water's edge.

const SHADER := preload("res://shaders/surf.gdshader")

const ROWS := [-0.62, -0.30, -0.08, 0.10, 0.28, 0.46, 0.64]


## From one angle round the middle of the lake to another, in degrees. `side` is lake_side.gd.
func lay(world: Node3D, side: Node3D, from: float, to: float) -> void:
	var planet: Node3D = world.planet
	var many := int((to - from) / 1.7)
	var points := PackedVector3Array()
	var along := PackedVector2Array()
	var ends := PackedVector2Array()
	var corners := PackedInt32Array()
	var long := deg_to_rad(to - from) * 12.4
	for i in many + 1:
		var a := lerpf(from, to, float(i) / many)
		# Where the still water ends there.
		var low := 11.0
		var high := 13.6
		for k in 12:
			var half := (low + high) * 0.5
			if planet.water_depth(side.shore(a, half)) > 0.0:
				low = half
			else:
				high = half
		for y: float in ROWS:
			var dir: Vector3 = side.shore(a, low + y)
			points.append(dir * (maxf(planet.height(dir), planet.water_level) + 0.022))
			along.append(Vector2(long * i / many, y))
			ends.append(Vector2(minf(long * i / many, long * (many - i) / many), 0.0))
	var row := ROWS.size()
	for i in many:
		for k in row - 1:
			var p := i * row + k
			corners.append_array([p, p + 1, p + row, p + 1, p + row + 1, p + row])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = along
	arrays[Mesh.ARRAY_TEX_UV2] = ends
	arrays[Mesh.ARRAY_INDEX] = corners
	var ribbon := ArrayMesh.new()
	ribbon.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = ribbon
	var ink := ShaderMaterial.new()
	ink.shader = SHADER
	material_override = ink
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.horizon.watch(self, side.shore((from + to) * 0.5, 12.3), long * 0.5, 0.3)
