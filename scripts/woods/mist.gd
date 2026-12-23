extends MultiMeshInstance3D
## Thin mist over a pond: a few wide soft veils that sail round slowly. One draw. Zero is on the water.

var wide := 4.0
var color := Color("dfeef2")
var many := 9
var _time := 0.0


func _ready() -> void:
	var soft := GradientTexture2D.new()
	soft.width = 64
	soft.height = 64
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.gradient = Gradient.new()
	soft.gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	soft.gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_texture = soft
	paint.albedo_color = Color(color, 0.30)
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	paint.billboard_keep_scale = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.disable_receive_shadows = true
	paint.proximity_fade_enabled = not Controls.light
	paint.proximity_fade_distance = 0.7
	paint.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	paint.distance_fade_min_distance = 1.0
	paint.distance_fade_max_distance = 4.0
	var quad := QuadMesh.new()
	quad.size = Vector2(3.4, 0.62)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = quad
	multimesh.instance_count = many
	material_override = paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-wide - 2.0, -0.5, -wide - 2.0), Vector3(wide + 2.0, 1.0, wide + 2.0) * 2.0)
	visibility_range_end = 60.0
	_process(0.0)


func _process(delta: float) -> void:
	_time += delta
	if not visible:
		return
	for i in many:
		var a := i * 2.4 + _time * (0.03 + 0.006 * (i % 3))
		var out := wide * (0.35 + 0.55 * fposmod(i * 0.618, 1.0))
		var size := 0.75 + 0.45 * fposmod(i * 0.37, 1.0) + 0.08 * sin(_time * 0.4 + i)
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(size, size, size)), Vector3(cos(a) * out, 0.24 + 0.10 * (i % 3), sin(a) * out)))
