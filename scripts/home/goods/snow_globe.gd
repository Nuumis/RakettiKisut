extends "res://scripts/home/goods/thing.gd"
## A big glass ball on a turned foot, with a little house, a fir tree and a cat of snow in it. When she
## shakes it, it snows for a good while.

const BALL := 0.165
const MIDDLE := Vector3(0.0, 0.745, 0.0)
const FLAKES := 46

var _inside: Node3D
var _snow: MultiMesh
var _flakes: Array[Vector3] = []
var _shake := 9.0
var _wild := 0.0
var _time := 0.0


func set_up() -> void:
	part(paint_foot)
	_inside = joint(MIDDLE)
	part(paint_inside, Transform3D.IDENTITY, _inside)
	var glass := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = BALL
	ball.height = BALL * 2.0
	ball.radial_segments = 28
	ball.rings = 14
	glass.mesh = ball
	glass.material_override = ShaderMaterial.new()
	glass.material_override.shader = preload("res://shaders/home_bubble.gdshader")
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_inside.add_child(glass)
	var p := Paint.new()
	p.add(Paint.ball(0.0052, 5, 4), Transform3D.IDENTITY, [Color("ffffff")])
	_snow = MultiMesh.new()
	_snow.transform_format = MultiMesh.TRANSFORM_3D
	_snow.mesh = p.mesh()
	_snow.instance_count = FLAKES
	var many := MultiMeshInstance3D.new()
	many.multimesh = _snow
	many.material_override = Paint.coat()
	many.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_inside.add_child(many)
	for k in FLAKES:
		_flakes.append(_somewhere(k))
	room.solid_round(0.19, 0.95, in_room().origin)
	shades(Vector2(0.28, 0.28))
	spot(Vector3(0.0, 0.0, 0.0), func() -> String: return "[E]  Ravista" if _shake > 1.4 else "", func(_who: Node) -> void:
		_shake = 0.0
		_wild = 1.0
		for k in 3:
			Tones.play("home_bell", -17.0, 1.2 + 0.25 * k)
			await get_tree().create_timer(0.16).timeout, Vector2(0.15, 0.15), 0.9)


func _somewhere(k: int) -> Vector3:
	var a := k * 2.39996
	var far := 0.145 * sqrt((k + 0.5) / FLAKES)
	return Vector3(cos(a) * far, -0.060, sin(a) * far)


func _process(delta: float) -> void:
	_time += delta
	_shake += delta
	_wild = move_toward(_wild, 0.0, delta * 0.075)
	var hop := exp(-_shake * 2.6)
	_inside.position = MIDDLE + Vector3(sin(_shake * 26.0) * 0.022 * hop, absf(sin(_shake * 13.0)) * 0.030 * hop, 0.0)
	_inside.rotation.z = sin(_shake * 24.0) * 0.16 * hop
	if _wild <= 0.0 and _shake > 14.0:
		return
	for k in FLAKES:
		var at := _flakes[k]
		if _shake < 0.9:
			at += Vector3(sin(k * 5.1 + _time * 9.0), cos(k * 3.7 + _time * 8.0) + 0.8, sin(k * 1.9 + _time * 7.0)) * delta * 0.45
		else:
			var slow := 0.024 + 0.014 * fposmod(k * 0.618, 1.0)
			at += Vector3(sin(_time * 0.9 + k) * 0.012, -slow, cos(_time * 0.8 + k * 1.7) * 0.012) * delta
			# Some rise again from the middle as long as the water still turns.
			if at.y < -0.060:
				at = Vector3(at.x, 0.13 * _wild, at.z) if _wild > 0.15 and k % 2 == 0 else Vector3(at.x, -0.060, at.z)
		if at.length() > 0.150:
			at = at.normalized() * 0.150
		_flakes[k] = at
		_snow.set_instance_transform(k, Transform3D(Basis(), at))


static func paint_whole(p: Paint) -> void:
	paint_foot(p)
	p.take(paint_inside, Transform3D(Basis.from_scale(Vector3.ONE * 1.0), MIDDLE))
	# (In the picture the glass is a painted sky behind the house.)
	p.add(Paint.plate(Paint.round_edge(BALL, 30), 0.012, 0.004), Transform3D(Basis(), MIDDLE + Vector3(0.0, 0.0, -0.105)), [Color("9fd0e6"), Color("7db0cc")])
	for k in 9:
		var a := k * 2.39996
		p.add(Paint.ball(0.011, 8, 5), Transform3D(Basis(), MIDDLE + Vector3(cos(a) * 0.045 * sqrt(k + 0.5), 0.045 + sin(a) * 0.030 * sqrt(k + 0.5), -0.070)), [Color("ffffff")])


static func paint_foot(p: Paint) -> void:
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.155, 0.0), Vector2(0.165, 0.022), Vector2(0.150, 0.050), Vector2(0.080, 0.075), Vector2(0.052, 0.125), Vector2(0.062, 0.180), Vector2(0.044, 0.250), Vector2(0.044, 0.330), Vector2(0.075, 0.415),
			Vector2(0.160, 0.440), Vector2(0.172, 0.462), Vector2(0.160, 0.482), Vector2(0.0, 0.482)], 24), Transform3D.IDENTITY, NUT, 0.5)
	p.add(Paint.lathe([Vector2(0.0, 0.482), Vector2(0.142, 0.482), Vector2(0.150, 0.500), Vector2(0.140, 0.560), Vector2(0.122, 0.596), Vector2(0.126, 0.615), Vector2(0.108, 0.632), Vector2(0.0, 0.632)], 26), Transform3D.IDENTITY, Join.VELVET)
	p.add(Paint.hoop(0.146, 0.008, 28, 6), Transform3D(Basis(), Vector3(0.0, 0.496, 0.0)), GOLD)
	p.add(Paint.hoop(0.121, 0.010, 28, 6), Transform3D(Basis(), Vector3(0.0, 0.612, 0.0)), GOLD)
	for k in 9:
		var a := k * TAU / 9.0
		p.add(Paint.plate(Paint.star(6, 0.024, 0.010), 0.010, 0.002), Transform3D(Basis(Vector3.UP, PI * 0.5 - a) * Basis(Vector3.RIGHT, -0.18), Vector3(cos(a) * 0.145, 0.545, sin(a) * 0.145)), CREAM)


static func paint_inside(p: Paint) -> void:
	var snow := [Color("ffffff"), Color("cfdcec")]
	p.add(Paint.lathe([Vector2(0.0, -0.150), Vector2(0.066, -0.145), Vector2(0.128, -0.095), Vector2(0.142, -0.066), Vector2(0.090, -0.056), Vector2(0.040, -0.048), Vector2(0.0, -0.046)], 22), Transform3D.IDENTITY, snow)
	var house := Transform3D(Basis(Vector3.UP, 0.35), Vector3(-0.032, -0.055, -0.020))
	p.add(Paint.block(Vector3(0.070, 0.056, 0.058), 0.004), house * Transform3D(Basis(), Vector3(0.0, 0.028, 0.0)), Join.VELVET)
	p.add(Paint.plate([Vector2(-0.034, 0.0), Vector2(0.034, 0.0), Vector2(0.0, 0.032)], 0.056, 0.002), house * Transform3D(Basis(), Vector3(0.0, 0.055, 0.0)), Join.VELVET)
	for side: float in [-1.0, 1.0]:
		p.add(Paint.block(Vector3(0.056, 0.013, 0.074), 0.005), house * Transform3D(Basis(Vector3.BACK, side * -0.76), Vector3(side * 0.021, 0.074, 0.0)), snow)
		p.add(Paint.block(Vector3(0.014, 0.016, 0.004), 0.001), house * Transform3D(Basis(), Vector3(side * 0.020, 0.034, 0.030)), [Color("ffe08a")])
	p.add(Paint.block(Vector3(0.015, 0.028, 0.004), 0.001), house * Transform3D(Basis(), Vector3(0.0, 0.014, 0.030)), OAK)
	for tree: Array in [[Vector3(0.062, -0.054, -0.034), 1.0], [Vector3(-0.088, -0.058, 0.022), 0.62]]:
		for k in 3:
			p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2((0.034 - k * 0.008) * tree[1], 0.0), Vector2(0.0, 0.044 * tree[1])], 9), Transform3D(Basis(), tree[0] + Vector3(0.0, (0.016 + k * 0.026) * tree[1], 0.0)), Pal.PINE)
			p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2((0.018 - k * 0.004) * tree[1], 0.0), Vector2(0.0, 0.025 * tree[1])], 9), Transform3D(Basis(), tree[0] + Vector3(0.0, (0.037 + k * 0.026) * tree[1], 0.0)), snow)
	var cat := Vector3(0.032, -0.052, 0.056)
	p.add(Paint.ball(0.024, 10, 7), Transform3D(Basis(), cat + Vector3(0.0, 0.014, 0.0)), snow)
	p.add(Paint.ball(0.017, 10, 7), Transform3D(Basis(), cat + Vector3(0.0, 0.046, 0.0)), snow)
	p.add(Paint.hoop(0.014, 0.0045, 12, 5), Transform3D(Basis(), cat + Vector3(0.0, 0.033, 0.0)), Join.VELVET)
	for side: float in [-1.0, 1.0]:
		p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.006, 0.0), Vector2(0.0, 0.014)], 5), Transform3D(Basis(), cat + Vector3(side * 0.010, 0.058, 0.0)), snow)
		p.add(Paint.ball(0.0024, 5, 4), Transform3D(Basis(), cat + Vector3(side * 0.006, 0.050, 0.0155)), Pal.DARK)
