extends "res://scripts/home/goods/thing.gd"
## A sunflower in a pot by the front door. It turns its round face after her, and nods when she comes near.

var _stem: Node3D
var _face: Node3D
var _turn := 0.0
var _time := 0.0
var _nod := 0.0
var _met := false


func set_up() -> void:
	part(paint_pot)
	_stem = joint(Vector3(0.0, 0.27, 0.0))
	part(paint_stem, Transform3D.IDENTITY, _stem)
	_face = joint(Vector3(0.0, 0.80, 0.035), _stem)
	part(paint_face, Transform3D.IDENTITY, _face)
	room.solid_round(0.18, 0.9, in_room().origin)
	shades(Vector2(0.26, 0.26))


func _process(delta: float) -> void:
	_time += delta
	var off := global_transform.affine_inverse() * her.global_position
	var far := Vector2(off.x, off.z).length()
	_turn = lerp_angle(_turn, clampf(atan2(off.x, off.z), -1.2, 1.2), minf(1.0, delta * 1.5))
	if far < 1.5 and not _met:
		_nod = 1.6
		_met = true
	elif far > 3.2:
		_met = false
	_nod = maxf(0.0, _nod - delta)
	_stem.rotation = Vector3(0.05 * sin(_time * 0.8), _turn, 0.04 * sin(_time * 1.1))
	_face.rotation = Vector3(0.12 + 0.28 * sin(_nod * 9.0) * smoothstep(0.0, 0.5, _nod), 0.0, 0.10 * sin(_time * 0.9))


static func paint_whole(p: Paint) -> void:
	paint_pot(p)
	p.take(paint_stem, Transform3D(Basis(), Vector3(0.0, 0.27, 0.0)))
	p.take(paint_face, Transform3D(Basis(Vector3.RIGHT, 0.08), Vector3(0.0, 1.07, 0.035)))


static func paint_pot(p: Paint) -> void:
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.115, 0.0), Vector2(0.158, 0.195), Vector2(0.172, 0.200), Vector2(0.174, 0.262), Vector2(0.152, 0.262), Vector2(0.146, 0.232), Vector2(0.0, 0.236)], 20), Transform3D.IDENTITY, Pal.CLOTH["SKY"])
	p.add(Paint.drum(0.142, 0.142, 0.012, 16), Transform3D(Basis(), Vector3(0.0, 0.238, 0.0)), Pal.DARK)
	for k in 9:
		var a := k * TAU / 9.0
		p.add(Paint.plate(Paint.round_edge(0.017, 10), 0.008, 0.003), Transform3D(Basis(Vector3.UP, PI * 0.5 - a) * Basis(Vector3.RIGHT, -0.22), Vector3(cos(a) * 0.137, 0.095 + 0.03 * (k % 2), sin(a) * 0.137)), CREAM)


static func paint_stem(p: Paint) -> void:
	p.add(Paint.tube([Vector3(0.0, -0.03, 0.0), Vector3(0.018, 0.22, -0.012), Vector3(-0.012, 0.50, -0.010), Vector3(0.0, 0.74, -0.022), Vector3(0.0, 0.80, 0.020)], [0.019, 0.016, 0.014, 0.013, 0.014], 8, 3), Transform3D.IDENTITY, Pal.CLOVER)
	for k in 4:
		var a: float = [0.4, 3.3, 1.9, 5.0][k]
		var up: float = [0.14, 0.26, 0.42, 0.53][k]
		var long := 0.21 - k * 0.022
		var out := Vector3(cos(a), 0.0, sin(a))
		var side := Vector3(-sin(a), 0.0, cos(a))
		var rows := []
		for j in 7:
			var t := j / 6.0
			var spine := Vector3(0.0, up, 0.0) + out * long * t + Vector3.UP * (0.060 * sin(t * PI * 0.75) - 0.050 * t * t)
			var wide := 0.070 * pow(sin(minf(t + 0.05, 1.0) * PI), 0.75)
			rows.append(PackedVector3Array([spine - side * wide + Vector3.DOWN * wide * 0.25, spine, spine + side * wide + Vector3.DOWN * wide * 0.25]))
		p.skin(rows, Paint.tones(Pal.LEAF, 0.14, 4)[k], false, 0.0, true)


## Two rings of petals round a brown heart of seeds with a small sleepy smile.
static func paint_face(p: Paint) -> void:
	for ring in 2:
		for k in 15:
			var a := (k + 0.5 * ring) * TAU / 15.0
			p.add(Paint.plate([Vector2(-0.016, 0.0), Vector2(0.016, 0.0), Vector2(0.026, 0.045), Vector2(0.014, 0.088), Vector2(0.0, 0.100), Vector2(-0.014, 0.088), Vector2(-0.026, 0.045)], 0.008, 0.003),
					Transform3D(Basis(Vector3.BACK, a) * Basis(Vector3.RIGHT, 0.32 - 0.30 * ring), Vector3(-sin(a) * 0.078, cos(a) * 0.078, 0.004 + 0.012 * ring)), [Color("f5b93c"), Color("cf8b2b")] if ring == 0 else Pal.YELLOW)
	p.add(Paint.ball(0.098, 18, 10), Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.38)), Vector3(0.0, 0.0, 0.014)), NUT)
	for k in 26:
		var a := k * 2.39996
		var far := 0.0175 * sqrt(k + 6.0)
		if far > 0.055:
			p.add(Paint.ball(0.0062, 5, 4), Transform3D(Basis(), Vector3(cos(a) * far, sin(a) * far, 0.014 + 0.037 * sqrt(maxf(0.0, 1.0 - pow(far / 0.098, 2.0))))), Pal.DARK)
	for side: float in [-1.0, 1.0]:
		p.add(Paint.ball(0.0085, 8, 5), Transform3D(Basis.from_scale(Vector3(0.9, 1.25, 0.5)), Vector3(side * 0.026, 0.012, 0.050)), CREAM)
		p.add(Paint.ball(0.0100, 8, 5), Transform3D(Basis.from_scale(Vector3(1.2, 0.8, 0.4)), Vector3(side * 0.044, -0.010, 0.047)), ROSE)
	p.add(Paint.tube([Vector3(-0.014, -0.012, 0.051), Vector3(0.0, -0.020, 0.052), Vector3(0.014, -0.012, 0.051)], 0.003, 5, 2), Transform3D.IDENTITY, CREAM)
	p.add(Paint.ball(0.050, 10, 6), Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.45)), Vector3(0.0, 0.0, -0.014)), Pal.CLOVER)
