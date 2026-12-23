extends MultiMeshInstance3D
## A burst of paper scraps that flutter down. All of one burst is drawn at once.
##
##   Confetti.burst(world, point, 30)

const Pal := preload("res://scripts/pal.gd")

const LASTS := 2.6

static var _paper: QuadMesh

var _speeds: PackedVector3Array = []
var _turns: PackedVector3Array = []
var _spins: PackedFloat32Array = []
var _places: PackedVector3Array = []
var _up := Vector3.UP
var _time := 0.0


static func burst(near: Node, point: Vector3, count: int, power := 1.0) -> void:
	var one: MultiMeshInstance3D = load("res://scripts/games/confetti.gd").new()
	one.call("_fill", point, count, power)
	near.add_child(one)


func _fill(point: Vector3, count: int, power: float) -> void:
	if _paper == null:
		_paper = QuadMesh.new()
		_paper.size = Vector2(0.062, 0.040)
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.vertex_color_use_as_albedo = true
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		_paper.material = paint
	_up = point.normalized()
	var side := _up.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	var other := _up.cross(side)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = _paper
	multimesh.instance_count = count
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(point - Vector3.ONE * 3.0, Vector3.ONE * 6.0)
	var colors := [Pal.RED[0], Pal.YELLOW[0], Pal.DENIM[0], Pal.LEAF[0], Pal.PINK[0], Pal.WHITE[0]]
	for i in count:
		var a := randf() * TAU
		var wide := sqrt(randf())
		_places.append(point)
		_speeds.append(((side * cos(a) + other * sin(a)) * wide * 1.9 + _up * randf_range(2.0, 4.6)) * power)
		_turns.append(Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized())
		_spins.append(randf_range(4.0, 11.0))
		multimesh.set_instance_color(i, colors[i % colors.size()])
		multimesh.set_instance_transform(i, Transform3D(Basis(), point))


func _process(delta: float) -> void:
	_time += delta
	if _time >= LASTS:
		queue_free()
		return
	for i in _places.size():
		var v := _speeds[i]
		# Paper is light: the air stops it, and then it sinks slowly, swinging.
		v -= _up * 7.0 * delta
		v *= exp(-3.0 * delta)
		_speeds[i] = v
		var swing := _turns[i].cross(_up) * sin(_time * 5.0 + i) * 0.35
		_places[i] += (v + swing) * delta
		var small := smoothstep(LASTS, LASTS - 0.5, _time + (i % 5) * 0.12)
		multimesh.set_instance_transform(i, Transform3D(Basis(_turns[i], _time * _spins[i]).scaled(Vector3.ONE * maxf(small, 0.001)), _places[i]))
