extends "res://scripts/home/goods/thing.gd"
## A goldfish in a round bowl on a little table with a cloth of lace. It swims round and round, and
## comes up when she feeds it.

const BOWL := 0.180
const MIDDLE := Vector3(0.0, 0.775, 0.0)

var _fish: Node3D
var _tail: Node3D
var _flakes: Array = []
var _crumbs: MultiMesh
var _angle := 0.0
var _speed := 0.7
var _up := 0.0
var _time := 0.0
var _eats := -1.0
var _hearts: Node3D


func set_up() -> void:
	part(paint)
	_fish = joint(MIDDLE)
	part(_paint_fish, Transform3D.IDENTITY, _fish, false)
	_tail = joint(Vector3(0.0, 0.0, 0.034), _fish)
	part(_paint_tail, Transform3D.IDENTITY, _tail, false)
	add_child(glass(MIDDLE))
	_crumbs = MultiMesh.new()
	_crumbs.transform_format = MultiMesh.TRANSFORM_3D
	var p := Paint.new()
	p.add(Paint.ball(0.0075, 6, 4), Transform3D(Basis.from_scale(Vector3(1.0, 0.5, 1.0)), Vector3.ZERO), Pal.RED)
	_crumbs.mesh = p.mesh()
	_crumbs.instance_count = 6
	_crumbs.visible_instance_count = 0
	var many := MultiMeshInstance3D.new()
	many.multimesh = _crumbs
	many.material_override = Paint.coat()
	many.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(many)
	_hearts = Rising.of("heart")
	add_child(_hearts)
	room.solid_round(0.21, 0.95, in_room().origin)
	shades(Vector2(0.30, 0.30))
	spot(Vector3(0.0, 0.0, 0.0), func() -> String: return "[E]  Ruoki kultakalaa" if _eats < 0.0 else "", func(_who: Node) -> void:
		_eats = 0.0
		for k in 6:
			_flakes.append(Vector3(randf_range(-0.05, 0.05), 0.30 + 0.05 * k, randf_range(-0.05, 0.05)))
		Sfx.play("plop", -18.0, 1.8), Vector2(0.15, 0.15), 0.9)


## The glass, and the water in it.
static func glass(at: Vector3) -> Node3D:
	var root := Node3D.new()
	root.position = at
	for k in 2:
		var line := []
		var most := 15 if k == 0 else 11
		for j in most:
			var a := -PI * 0.5 + 0.30 + j * 0.176
			line.append(Vector2(cos(a) * BOWL * (1.0 - k * 0.03), sin(a) * BOWL * 0.92))
		if k == 0:
			line.append_array([Vector2(line[-1].x + 0.004, line[-1].y + 0.016), Vector2(line[-1].x + 0.018, line[-1].y + 0.026)])
		else:
			line.append(Vector2(0.0, line[-1].y))
		var shape := Paint.lathe(line, 24)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = shape[0]
		arrays[Mesh.ARRAY_NORMAL] = shape[1]
		arrays[Mesh.ARRAY_INDEX] = shape[3]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var it := MeshInstance3D.new()
		it.mesh = mesh
		it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if k == 0:
			it.material_override = ShaderMaterial.new()
			it.material_override.shader = preload("res://shaders/home_bubble.gdshader")
		else:
			it.material_override = ShaderMaterial.new()
			it.material_override.shader = preload("res://shaders/home_bowl.gdshader")
			it.material_override.render_priority = -1
		root.add_child(it)
	return root


func _process(delta: float) -> void:
	_time += delta
	var hungry := _eats >= 0.0
	if hungry:
		_eats += delta
	_speed = lerpf(_speed, 1.9 if hungry and _eats < 3.4 else 0.55 + 0.35 * sin(_time * 0.37), minf(1.0, delta * 2.0))
	_angle += delta * _speed
	_up = lerpf(_up, 0.070 if hungry and _eats > 0.8 and _eats < 3.4 else -0.020 + 0.035 * sin(_time * 0.6), minf(1.0, delta * 1.6))
	var far := 0.085 + 0.012 * sin(_time * 0.9)
	_fish.position = MIDDLE + Vector3(cos(_angle) * far, _up, sin(_angle) * far)
	_fish.rotation = Vector3(0.0, -_angle, 0.0)
	_fish.rotate_object_local(Vector3.RIGHT, clampf((0.4 if hungry and _eats > 0.6 and _eats < 1.4 else 0.0), -0.4, 0.4))
	_fish.rotate_object_local(Vector3.UP, PI + sin(_time * (5.0 + _speed * 4.0)) * 0.12)
	_tail.rotation.y = sin(_time * (5.0 + _speed * 4.0) - 1.1) * 0.55
	if hungry:
		# The crumbs fall, lie on the water, and the fish takes them one by one.
		_crumbs.visible_instance_count = _flakes.size()
		for k in _flakes.size():
			var low := 0.112 + 0.004 * sin(_time * 3.0 + k)
			_flakes[k].y = maxf(low, _flakes[k].y - delta * 0.55)
			_crumbs.set_instance_transform(k, Transform3D(Basis(Vector3.UP, k * 1.3), MIDDLE + _flakes[k]))
		if _eats > 1.3 + 0.32 * (6 - _flakes.size()) and not _flakes.is_empty():
			_flakes.pop_front()
			Tones.play("home_wood", -24.0, randf_range(1.4, 1.9))
		if _eats > 3.6:
			_eats = -1.0
			_crumbs.visible_instance_count = 0
			_hearts.fling(MIDDLE + Vector3(0.0, 0.16, 0.0), 0.9)


static func paint_whole(p: Paint) -> void:
	paint(p)
	# (In the picture the water is painted, and the fish swims before it.)
	var water := [Color("a5dcea"), Color("7dbdd6")]
	p.add(Paint.ball(BOWL, 26, 16), Transform3D(Basis.from_scale(Vector3(1.0, 0.94, 1.0)), MIDDLE), water)
	p.add(Paint.hoop(BOWL * 0.62, 0.012, 26, 7), Transform3D(Basis(), MIDDLE + Vector3(0.0, BOWL * 0.80, 0.0)), Pal.WHITE)
	var before := Transform3D(Basis(Vector3.UP, PI * 0.5).scaled(Vector3.ONE * 1.7), MIDDLE + Vector3(-0.01, 0.01, -BOWL - 0.01))
	p.take(_paint_fish, before)
	p.take(_paint_tail, before * Transform3D(Basis(), Vector3(0.0, 0.0, 0.034)))


static func paint(p: Paint) -> void:
	# The table on one turned leg with three paws, and its cloth.
	for k in 3:
		var a := k * TAU / 3.0 + 0.5
		var out := Vector3(cos(a), 0.0, sin(a))
		p.add(Paint.tube([out * 0.155 + Vector3.UP * 0.018, out * 0.115 + Vector3.UP * 0.050, out * 0.055 + Vector3.UP * 0.120, Vector3.UP * 0.150], [0.021, 0.018, 0.018, 0.016], 8, 2), Transform3D.IDENTITY, NUT)
		p.add(Paint.ball(0.026, 8, 6), Transform3D(Basis.from_scale(Vector3(1.1, 0.72, 1.1)), out * 0.160 + Vector3.UP * 0.018), NUT)
	p.add(Paint.lathe([Vector2(0.0, 0.10), Vector2(0.030, 0.10), Vector2(0.036, 0.16), Vector2(0.020, 0.21), Vector2(0.017, 0.30), Vector2(0.032, 0.40), Vector2(0.020, 0.47), Vector2(0.030, 0.555), Vector2(0.180, 0.565), Vector2(0.188, 0.578), Vector2(0.180, 0.590), Vector2(0.0, 0.590)], 20), Transform3D.IDENTITY, NUT, 0.5)
	p.add(Paint.plate(Paint.round_edge(0.172, 84, 14, 0.010), 0.006, 0.002), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.594, 0.0)), Pal.WHITE)
	for k in 14:
		var a := k * TAU / 14.0
		p.add(Paint.plate([Vector2(-0.020, 0.0), Vector2(0.020, 0.0), Vector2(0.0, -0.044)], 0.004, 0.001), Transform3D(Basis(Vector3.UP, PI * 0.5 - a), Vector3(cos(a) * 0.190, 0.594, sin(a) * 0.190)), Pal.WHITE)
	# What is on the bottom of the bowl: gravel, a green plant, a tiny gate.
	var low := MIDDLE + Vector3(0.0, -BOWL * 0.86, 0.0)
	var colors := [Pal.CLOTH["SKY"], CREAM, ROSE, Pal.CLOTH["LEMON"]]
	for k in 46:
		var a := k * 2.39996
		var far := 0.0145 * sqrt(float(k))
		p.add(Paint.ball(0.0115, 6, 4), Transform3D(Basis.from_scale(Vector3(1.0, 0.75, 1.0)), low + Vector3(cos(a) * far, 0.006 + 0.95 * far * far * 2.4 + 0.003 * (k % 3), sin(a) * far)), colors[(k * 7) % 4])
	for k in 5:
		var a := k * 1.35 + 2.4
		var foot := low + Vector3(cos(2.6) * 0.062 + cos(a) * 0.012, 0.012, sin(2.6) * 0.062 + sin(a) * 0.012)
		p.add(Paint.tube([foot, foot + Vector3(cos(a) * 0.012, 0.055, sin(a) * 0.012), foot + Vector3(cos(a) * 0.022, 0.095 + 0.014 * (k % 3), sin(a) * 0.020)], [0.004, 0.007, 0.002], 5, 2), Transform3D.IDENTITY, Paint.tones(Pal.LEAF, 0.2, 3)[k % 3])
	for side: float in [-1.0, 1.0]:
		p.add(Paint.drum(0.012, 0.011, 0.060, 9), Transform3D(Basis(), low + Vector3(0.035 + side * 0.024, 0.044, 0.030)), CREAM)
		p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.018, 0.0), Vector2(0.0, 0.026)], 9), Transform3D(Basis(), low + Vector3(0.035 + side * 0.024, 0.073, 0.030)), Join.VELVET)
	p.add(Paint.bar([low + Vector3(0.012, 0.062, 0.030), low + Vector3(0.058, 0.062, 0.030)], 0.014, 0.012, Vector3.UP, 0.003), Transform3D.IDENTITY, CREAM)


## Its nose is toward -Z.
static func _paint_fish(p: Paint) -> void:
	p.add(Paint.ball(0.031, 12, 8), Transform3D(Basis.from_scale(Vector3(0.72, 0.95, 1.30)), Vector3.ZERO), Pal.GINGER)
	p.add(Paint.ball(0.022, 10, 6), Transform3D(Basis.from_scale(Vector3(0.75, 0.80, 1.30)), Vector3(0.0, -0.011, -0.007)), Pal.CLOTH["LEMON"])
	p.add(Paint.plate([Vector2(-0.022, 0.0), Vector2(0.020, 0.0), Vector2(0.020, 0.012), Vector2(0.004, 0.030), Vector2(-0.012, 0.022)], 0.005, 0.002), Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(0.0, 0.024, 0.0)), Pal.RED)
	for side: float in [-1.0, 1.0]:
		p.add(Paint.ball(0.0085, 8, 5), Transform3D(Basis(), Vector3(side * 0.0165, 0.008, -0.026)), Pal.WHITE)
		p.add(Paint.ball(0.0052, 7, 5), Transform3D(Basis(), Vector3(side * 0.0215, 0.009, -0.028)), Pal.DARK)
		p.add(Paint.plate([Vector2(0.0, 0.006), Vector2(0.026, 0.010), Vector2(0.024, -0.010), Vector2(0.0, -0.005)], 0.004, 0.001), Transform3D(Basis(Vector3.UP, -PI * 0.5 + side * 0.7), Vector3(side * 0.020, -0.004, 0.002)), Pal.RED)


static func _paint_tail(p: Paint) -> void:
	p.add(Paint.plate([Vector2(0.0, 0.006), Vector2(0.022, 0.024), Vector2(0.052, 0.034), Vector2(0.044, 0.006), Vector2(0.056, -0.020), Vector2(0.024, -0.018), Vector2(0.0, -0.006)], 0.005, 0.002), Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.ZERO), Pal.RED)
