extends MultiMeshInstance3D
## Warm steam: puffs that swell and rise and come apart (shaders/steam.gdshader). All of them are drawn in one go, and nothing while
## there are none.
##
##     steam.puff(point, speed, size, seconds)     one; `point` and `speed` in the world, it slows down by itself
##     steam.cloud(point, up, 1.0)                 what comes when water is thrown on hot stones

const SHADER := preload("res://shaders/steam.gdshader")

const MOST := 48

var _puffs: Array = []  # [where, speed, size, age, seconds, own, thick]
var _later: Array = []  # [in how many seconds, the arguments of puff()]


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	var sheet := QuadMesh.new()
	sheet.size = Vector2(2.0, 2.0)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = sheet
	multimesh.instance_count = MOST
	multimesh.visible_instance_count = 0
	var ink := ShaderMaterial.new()
	ink.shader = SHADER
	ink.render_priority = 8
	material_override = ink
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false
	set_process(false)


func puff(point: Vector3, speed: Vector3, size := 0.3, seconds := 2.0, thick := 0.8, wait := 0.0) -> void:
	if wait > 0.0:
		_later.append([wait, [point, speed, size, seconds, thick]])
	elif _puffs.size() < MOST:
		_puffs.append([point, speed, size, 0.0, seconds, randf(), thick])
	set_process(true)


func cloud(point: Vector3, up: Vector3, much := 1.0) -> void:
	var side := up.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	var other := up.cross(side)
	for k in int(18 * much):
		var a := k * 2.39996
		var out := side * cos(a) + other * sin(a)
		# First straight up like a mushroom, then out to all sides under the roof.
		puff(point + out * 0.10, up * randf_range(1.0, 1.9) + out * randf_range(0.4, 2.3), randf_range(0.24, 0.46) * (0.7 + 0.3 * much), randf_range(2.2, 3.8), 0.78, k * 0.045)


func _process(delta: float) -> void:
	var i := 0
	while i < _later.size():
		_later[i][0] -= delta
		if _later[i][0] <= 0.0:
			puff.callv(_later[i][1])
			_later.remove_at(i)
		else:
			i += 1
	i = 0
	while i < _puffs.size():
		var it: Array = _puffs[i]
		it[3] += delta / float(it[4])
		if it[3] >= 1.0:
			_puffs.remove_at(i)
			continue
		var up: Vector3 = (it[0] as Vector3).normalized()
		it[1] = (it[1] as Vector3).lerp(up * 0.16, 1.0 - exp(-delta * 1.9))
		it[0] += it[1] * delta
		i += 1
	visible = not _puffs.is_empty()
	multimesh.visible_instance_count = _puffs.size()
	if _puffs.is_empty():
		if _later.is_empty():
			set_process(false)
		return
	var low := Vector3.INF
	var high := -Vector3.INF
	for k in _puffs.size():
		var it: Array = _puffs[k]
		var grown: float = it[2] * (0.45 + 0.85 * (1.0 - pow(1.0 - it[3], 2.2)))
		multimesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * grown), it[0]))
		multimesh.set_instance_custom_data(k, Color(it[3], it[5], it[6], 0.0))
		low = low.min(it[0])
		high = high.max(it[0])
	custom_aabb = AABB(low, high - low).grow(1.0)
