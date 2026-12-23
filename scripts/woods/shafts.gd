extends MultiMeshInstance3D
## Shafts of sunlight between the trees, all of a wood in one draw (shaders/woods_shaft.gdshader).
##     var light := Shafts.new(); light.world = world; light.fall(at(2.0, 3.0), 3, 0.3); ...; add_child(light)

const SHADER := preload("res://shaders/woods_shaft.gdshader")

var world
var light := Color("fff2b8")
var long := 8.5

var _all: Array = []  # [place, how it lies, width, strength]
var _rng := RandomNumberGenerator.new()


## `many` shafts beside each other whose light falls on the ground at `dir`; `strong` 0 to 1.
func fall(dir: Vector3, many: int, strong: float, wide := 0.8) -> void:
	var sun: Vector3 = world.sun_dir.slide(dir).normalized()
	var across := dir.cross(sun)
	_rng.seed = hash(dir)
	for k in many:
		var off := (k - (many - 1) * 0.5) * wide * 1.25 + _rng.randf_range(-0.2, 0.2)
		var foot: Vector3 = (dir + (across * off + sun * _rng.randf_range(-0.7, 0.7)) / world.planet.ground_radius).normalized()
		var way := (dir + sun * (0.62 + 0.05 * k) + across * _rng.randf_range(-0.05, 0.05)).normalized() * long * _rng.randf_range(0.85, 1.15)
		var side := way.cross(dir).normalized()
		_all.append([Transform3D(Basis(side, way, side.cross(way).normalized()), world.planet.ground_point(foot)), wide * _rng.randf_range(0.55, 1.25), strong * _rng.randf_range(0.7, 1.1), _rng.randf()])


func _ready() -> void:
	var strip := SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in 2:
		for x in 2:
			strip.set_uv(Vector2(x, y))
			strip.add_vertex(Vector3(x - 0.5, y, 0.0))
	for i in [0, 1, 2, 1, 3, 2]:
		strip.add_index(i)
	var list := MultiMesh.new()
	list.transform_format = MultiMesh.TRANSFORM_3D
	list.use_colors = true  # (the browser's renderer mixes up the numbers of a list that has only the other)
	list.use_custom_data = true
	list.mesh = strip.commit()
	list.instance_count = _all.size()
	for i in _all.size():
		list.set_instance_transform(i, _all[i][0])
		list.set_instance_color(i, Color.WHITE)
		list.set_instance_custom_data(i, Color(_all[i][1], _all[i][2], _all[i][3], 0.0))
	multimesh = list
	var paint := ShaderMaterial.new()
	paint.shader = SHADER
	paint.set_shader_parameter("light", light)
	material_override = paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
