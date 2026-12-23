extends MultiMeshInstance3D
## Soap bubbles in the air of a room: they rise, sway, and pop at her, at the ceiling or when they are old.
## One draw. `thing` is what blows them (thing.gd): they live in its frame.

const COUNT := 48

var thing: Node3D
var _at: Array[Vector3] = []
var _way: Array[Vector3] = []
var _big: Array[float] = []
var _age: Array[float] = []
var _next := 0
var _time := 0.0


func _init() -> void:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 16
	ball.rings = 8
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = ball
	multimesh.instance_count = COUNT
	material_override = ShaderMaterial.new()
	material_override.shader = preload("res://shaders/home_bubble.gdshader")
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-6.0, -1.0, -6.0), Vector3(12.0, 6.0, 12.0))
	for k in COUNT:
		_at.append(Vector3.ZERO)
		_way.append(Vector3.ZERO)
		_big.append(0.0)
		_age.append(99.0)
		multimesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	visible = false


func blow(from: Vector3, way: Vector3, big: float) -> void:
	_at[_next] = from
	_way[_next] = way
	_big[_next] = big
	_age[_next] = 0.0
	_next = (_next + 1) % COUNT
	visible = true


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	var her: Vector3 = thing.global_transform.affine_inverse() * (thing.her.global_position + thing.global_basis.y * 0.5)
	var top: float = thing.room.high - 0.12
	var some := false
	for k in COUNT:
		if _age[k] > 9.0:
			continue
		some = true
		_age[k] += delta
		_way[k] = _way[k].lerp(Vector3(sin(_time * 0.6 + k) * 0.10, 0.10 + 0.05 * sin(_time * 0.9 + k * 2.0), cos(_time * 0.5 + k * 1.3) * 0.10), delta * 0.85)
		_at[k] += _way[k] * delta
		var off := _at[k] - her
		if off.length() < 0.30 + _big[k] or _at[k].y > top or _age[k] > 5.5 + 0.07 * (k * 13 % COUNT) or _at[k].z < _big[k]:
			_age[k] = 99.0
			multimesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
			if off.length() < 0.45 + _big[k]:
				Sfx.play("pop", -22.0, randf_range(1.5, 2.1))
			continue
		var size := _big[k] * smoothstep(0.0, 0.45, _age[k])
		var wobble := 0.06 * sin(_time * 5.0 + k)
		multimesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3(1.0 + wobble, 1.0 - wobble, 1.0) * size), _at[k]))
	visible = some
