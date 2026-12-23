extends "res://scripts/home/goods/thing.gd"
## A small ice cream cart of her own. □ and she has a cone in her hand, each time another kind.

const KINDS := ["ice_cream", "ice_cream_strawberry", "ice_cream_blueberry"]
const Eating := preload("res://scripts/eating.gd")

var _lids: Array[Node3D] = []
var _which := 0
var _opens := 9.0
var _bell := 9.0
var _swings: Node3D


func set_up() -> void:
	part(paint)
	for k in 3:
		var lid := joint(_lid_at(k))
		part(_paint_lid.bind(k), Transform3D.IDENTITY, lid)
		_lids.append(lid)
	_swings = joint(Vector3(0.30, 1.045, 0.335))
	part(_paint_bell, Transform3D.IDENTITY, _swings, false)
	stands(Vector3(0.70, 0.75, 0.46), Vector3(0.0, 0.0, 0.25))
	spot(Vector3(0.0, 0.0, 0.62), func() -> String: return "[E]  Ota jäätelö" if _opens > 1.6 else "", _serve, Vector2(0.30, 0.15), 0.95)


static func _lid_at(k: int) -> Vector3:
	return Vector3((k - 1) * 0.185, 0.630, 0.235)


func _serve(who: Node) -> void:
	_which = (_which + 1 + randi() % 2) % 3
	_opens = 0.0
	_bell = 0.0
	Tones.play("home_bell", -12.0, 1.35)
	await get_tree().create_timer(0.75).timeout
	if is_instance_valid(who) and not who.riding:
		Eating.start(who, KINDS[_which])


func _process(delta: float) -> void:
	_opens += delta
	_bell += delta
	# The lid jumps up, a scoop is taken, and it falls back with a little hop.
	for k in 3:
		var up := 0.0
		if k == _which and _opens < 1.4:
			up = smoothstep(0.0, 0.22, _opens) * (1.0 - smoothstep(0.85, 1.02, _opens)) * 0.16 + 0.02 * maxf(0.0, sin((_opens - 1.02) / 0.22 * PI)) * float(_opens > 1.02 and _opens < 1.24)
		_lids[k].position = _lid_at(k) + Vector3(0.0, up, 0.0)
		_lids[k].rotation.x = -up * 2.2
	_swings.rotation.z = 0.7 * exp(-_bell * 1.6) * sin(_bell * 13.0)


static func paint_whole(p: Paint) -> void:
	paint(p)
	for k in 3:
		p.take(_paint_lid.bind(k), Transform3D(Basis(), _lid_at(k)))
	p.take(_paint_bell, Transform3D(Basis(), Vector3(0.30, 1.045, 0.335)))


static func paint(p: Paint) -> void:
	var mint := [Color("a9dcc3"), Color("78b397")]
	# The box, round in front, with a white belly and three sprinkled scoops on it.
	p.add(Paint.block(Vector3(0.66, 0.36, 0.40), 0.045), Transform3D(Basis(), Vector3(0.0, 0.415, 0.235)), mint)
	p.add(Paint.block(Vector3(0.70, 0.040, 0.44), 0.016), Transform3D(Basis(), Vector3(0.0, 0.610, 0.235)), CREAM)
	p.add(Paint.block(Vector3(0.68, 0.032, 0.42), 0.014), Transform3D(Basis(), Vector3(0.0, 0.245, 0.235)), Join.VELVET)
	p.add(Paint.plate(Paint.round_rect(0.54, 0.25, 0.08, 6), 0.018, 0.006), Transform3D(Basis(), Vector3(0.0, 0.425, 0.437)), CREAM)
	for k in 3:
		_paint_cone(p, Transform3D(Basis(Vector3.BACK, [-0.16, 0.0, 0.16][k] * -1.0), Vector3((k - 1) * 0.150, 0.405 + (0.012 if k == 1 else 0.0), 0.452)), 0.42, [ROSE, CREAM, Pal.CLOTH["LILAC"]][k], k)
	# Two wheels in front, legs behind, a handle to push it by.
	for side: float in [-1.0, 1.0]:
		var wheel := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(side * 0.365, 0.150, 0.315))
		p.add(Paint.hoop(0.130, 0.018, 24, 7), wheel * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), GOLD)
		p.add(Paint.ball(0.032, 9, 6), wheel * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.8)), Vector3.ZERO), Join.VELVET)
		for k in 8:
			var a := k * TAU / 8.0
			p.add(Paint.tube([Vector3(cos(a) * 0.025, sin(a) * 0.025, 0.0), Vector3(cos(a) * 0.122, sin(a) * 0.122, 0.0)], 0.007, 5, 1), wheel, CREAM)
		p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.018, 0.0), Vector2(0.022, 0.03), Vector2(0.015, 0.10), Vector2(0.020, 0.24), Vector2(0.0, 0.24)], 9), Transform3D(Basis(), Vector3(side * 0.28, 0.0, 0.085)), OAK, 0.4)
		p.add(Paint.tube([Vector3(side * 0.305, 0.63, 0.070), Vector3(side * 0.312, 1.02, 0.070), Vector3(side * 0.312, 1.24, 0.090)], 0.014, 8, 1), Transform3D.IDENTITY, CREAM)
		p.add(Paint.tube([Vector3(side * 0.305, 0.63, 0.395), Vector3(side * 0.312, 0.96, 0.395), Vector3(side * 0.312, 1.10, 0.390)], 0.014, 8, 1), Transform3D.IDENTITY, CREAM)
	p.add(Paint.tube([Vector3(-0.335, 0.56, 0.06), Vector3(-0.42, 0.585, 0.08), Vector3(-0.43, 0.585, 0.235), Vector3(-0.42, 0.585, 0.39), Vector3(-0.335, 0.56, 0.41)], 0.014, 7, 3), Transform3D.IDENTITY, OAK)
	# A striped roof that slopes to the front, with scallops, and a big cone upon it.
	var rose := [Color("f3b3ab"), Color("cc8480")]
	for k in 8:
		var x := (k - 3.5) * 0.0975
		var rows := []
		for j in 5:
			var t := j / 4.0
			var from := Vector3(x, 1.262 - 0.155 * t + 0.030 * sin(t * PI), 0.045 + 0.425 * t)
			rows.append(PackedVector3Array([from + Vector3(-0.049, 0.0, 0.0), from + Vector3(0.0, 0.007, 0.0), from + Vector3(0.049, 0.0, 0.0)]))
		rows.reverse()
		p.skin(rows, rose if k % 2 == 0 else Pal.WHITE, false, 0.0, true)
	Join.valance(p, Transform3D(Basis(), Vector3(0.0, 1.107, 0.470)), 0.78, 0.085, 8, rose, Pal.WHITE)
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.055, 0.0), Vector2(0.050, 0.020), Vector2(0.0, 0.026)], 14), Transform3D(Basis(Vector3.RIGHT, 0.20), Vector3(0.0, 1.235, 0.215)), CREAM)
	_paint_cone(p, Transform3D(Basis(Vector3.BACK, -0.10), Vector3(0.0, 1.405, 0.215)), 1.25, ROSE, 1)


## An ice cream cone, about .30 m tall when `s` is 1, round the place where the scoop meets the wafer.
static func _paint_cone(p: Paint, at: Transform3D, s: float, ice: Array, seed: int) -> void:
	var wafer := [Color("e2ab66"), Color("b67a43")]
	p.add(Paint.lathe([Vector2(0.0, -0.170 * s), Vector2(0.010 * s, -0.166 * s), Vector2(0.062 * s, -0.012 * s), Vector2(0.069 * s, 0.0), Vector2(0.060 * s, 0.010 * s), Vector2(0.0, 0.010 * s)], 14), at, wafer)
	for k in 5:
		p.add(Paint.hoop((0.014 + k * 0.0115) * s, 0.0030 * s, 12, 4), at * Transform3D(Basis(Vector3.BACK, 0.35 if k % 2 == 0 else -0.35), Vector3(0.0, (-0.150 + k * 0.032) * s, 0.0)), Paint.tone(wafer, -0.12))
	p.add(Paint.ball(0.072 * s, 14, 9), at * Transform3D(Basis(), Vector3(0.0, 0.045 * s, 0.0)), ice)
	for k in 7:
		var a := k * TAU / 7.0
		p.add(Paint.ball(0.020 * s, 7, 5), at * Transform3D(Basis.from_scale(Vector3(1.1, 0.8, 1.1)), Vector3(cos(a) * 0.060, 0.012 - 0.006 * (k % 2), sin(a) * 0.060) * s), ice)
	p.add(Paint.ball(0.052 * s, 12, 8), at * Transform3D(Basis(), Vector3(0.010 * s, 0.115 * s, 0.0)), CREAM if ice != CREAM else ROSE)
	p.add(Paint.ball(0.019 * s, 9, 6), at * Transform3D(Basis(), Vector3(0.014, 0.176, 0.0) * s), Pal.RED)
	p.add(Paint.tube([Vector3(0.014, 0.190, 0.0) * s, Vector3(0.022, 0.215, 0.0) * s, Vector3(0.040, 0.228, 0.0) * s], 0.0028 * s, 5, 2), at, Pal.LEAF)
	for k in 14:
		var a := k * 2.4 + seed
		var up := 0.25 + 0.6 * fposmod(k * 0.618, 1.0)
		var out := Vector3(cos(a) * cos(up), sin(up), sin(a) * cos(up))
		p.add(Paint.block(Vector3(0.018, 0.006, 0.006) * s, 0.002 * s), at * Transform3D(Basis(out.cross(Vector3.UP).normalized(), out, out.cross(Vector3.UP).normalized().cross(out)) * Basis(Vector3.UP, k * 1.7), Vector3(0.0, 0.045 * s, 0.0) + out * 0.073 * s), [Pal.YELLOW, Pal.CLOTH["SKY"], Join.VELVET, TEAL][k % 4])


static func _paint_lid(p: Paint, k: int) -> void:
	p.add(Paint.lathe([Vector2(0.076, 0.0), Vector2(0.080, 0.010), Vector2(0.068, 0.036), Vector2(0.036, 0.056), Vector2(0.0, 0.061)], 18), Transform3D.IDENTITY, [ROSE, Pal.WHITE, Pal.CLOTH["LILAC"]][k])
	p.add(Paint.hoop(0.078, 0.006, 20, 5), Transform3D(Basis(), Vector3(0.0, 0.005, 0.0)), GOLD)
	p.add(Paint.ball(0.013, 8, 5), Transform3D(Basis(), Vector3(0.0, 0.069, 0.0)), GOLD)


static func _paint_bell(p: Paint) -> void:
	p.add(Paint.lathe([Vector2(0.034, -0.062), Vector2(0.026, -0.050), Vector2(0.022, -0.022), Vector2(0.010, -0.010), Vector2(0.0, -0.008)], 12), Transform3D.IDENTITY, GOLD)
	p.add(Paint.ball(0.008, 7, 5), Transform3D(Basis(), Vector3(0.0, -0.064, 0.0)), Join.BRASS)
