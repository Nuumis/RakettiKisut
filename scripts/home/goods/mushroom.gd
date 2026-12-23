extends "res://scripts/home/goods/thing.gd"
## A lamp like a big toadstool with a small door and a window. It glows; when she pats it, it is shy, squeezes itself and changes its colour.

const TINTS := [Color("ff8f7c"), Color("ffc163"), Color("9fdc9a"), Color("8fc6f2"), Color("d2a2ee")]

var _cap: Node3D
var _caps: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _which := 0
var _hit := 9.0
var _hearts: Node3D


func set_up() -> void:
	_which = int(Game.extra.get("mushroom", 0)) % TINTS.size()
	part(paint_foot)
	_cap = joint(Vector3(0.0, 0.50, 0.0))
	for k in TINTS.size():
		var it := part(paint_cap.bind(k), Transform3D.IDENTITY, _cap)
		it.visible = k == _which
		_caps.append(it)
	_light = room.lamp(Vector3(0.0, 0.46, 0.30), (TINTS[_which] as Color).lerp(Color.WHITE, 0.25), 0.75, 3.0, self)
	_hearts = Rising.of("star")
	add_child(_hearts)
	room.solid_round(0.21, 0.8, in_room().origin)
	shades(Vector2(0.40, 0.40))
	spot(Vector3(0.0, 0.0, 0.0), "[E]  Vaihda väriä", func(_who: Node) -> void:
		_hit = 0.0
		_which = (_which + 1) % TINTS.size()
		Game.extra["mushroom"] = _which
		for k in _caps.size():
			_caps[k].visible = k == _which
		_light.light_color = (TINTS[_which] as Color).lerp(Color.WHITE, 0.25)
		_hearts.fling(Vector3(0.0, 0.80, 0.0), 0.8)
		Tones.play("home_spring", -12.0, 1.0 + 0.12 * _which), Vector2(0.15, 0.15), 0.95)


func _process(delta: float) -> void:
	_hit += delta
	var hop := sin(_hit * 17.0) * exp(-_hit * 4.0)
	_cap.scale = Vector3(1.0 + 0.16 * hop, 1.0 - 0.20 * hop, 1.0 + 0.16 * hop)
	_cap.position.y = 0.50 - 0.06 * hop


static func paint_whole(p: Paint) -> void:
	paint_foot(p)
	p.take(paint_cap.bind(0), Transform3D(Basis(), Vector3(0.0, 0.50, 0.0)))


static func paint_foot(p: Paint) -> void:
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.150, 0.0), Vector2(0.172, 0.040), Vector2(0.160, 0.130), Vector2(0.125, 0.270), Vector2(0.110, 0.400), Vector2(0.125, 0.520), Vector2(0.0, 0.530)], 24), Transform3D.IDENTITY, CREAM)
	p.add(Paint.lathe([Vector2(0.112, 0.425), Vector2(0.150, 0.395), Vector2(0.182, 0.380), Vector2(0.176, 0.400), Vector2(0.140, 0.428), Vector2(0.112, 0.440)], 24), Transform3D.IDENTITY, Paint.tone(CREAM, -0.04))
	var door := Transform3D(Basis(Vector3.RIGHT, -0.10), Vector3(0.0, 0.085, 0.160))
	p.add(Paint.plate([Vector2(-0.045, -0.075), Vector2(0.045, -0.075), Vector2(0.045, 0.030), Vector2(0.030, 0.062), Vector2(0.0, 0.076), Vector2(-0.030, 0.062), Vector2(-0.045, 0.030)], 0.022, 0.007), door, OAK, 0.6)
	p.add(Paint.ball(0.007, 7, 5), door * Transform3D(Basis(), Vector3(0.028, -0.010, 0.014)), GOLD)
	p.add(Paint.plate(Paint.round_edge(0.034, 16), 0.018, 0.005), Transform3D(Basis(Vector3.RIGHT, -0.13), Vector3(0.0, 0.268, 0.122)), [Color("ffe9a0")])
	p.add(Paint.hoop(0.036, 0.007, 18, 6), Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.13), Vector3(0.0, 0.268, 0.130)), OAK)
	for k in 9:
		var a := k * TAU / 9.0 + 0.2
		p.add(Paint.bar([Vector3(cos(a) * 0.15, 0.0, sin(a) * 0.15), Vector3(cos(a) * 0.185, 0.055 + 0.02 * (k % 3), sin(a) * 0.185), Vector3(cos(a) * 0.215, 0.085 + 0.02 * (k % 3), sin(a) * 0.215)], [0.020, 0.016, 0.003], 0.006, Vector3.UP, 0.002), Transform3D.IDENTITY, Paint.tones(Pal.PINE, 0.10, 3)[k % 3])


static func paint_cap(p: Paint, k: int) -> void:
	var glow: Color = TINTS[k]
	p.add(Paint.lathe([Vector2(0.0, -0.035), Vector2(0.200, -0.048), Vector2(0.285, -0.055), Vector2(0.315, -0.030), Vector2(0.305, 0.030), Vector2(0.250, 0.125), Vector2(0.155, 0.195), Vector2(0.0, 0.220)], 30), Transform3D.IDENTITY, [glow])
	p.add(Paint.lathe([Vector2(0.0, -0.040), Vector2(0.205, -0.054), Vector2(0.290, -0.058)], 30), Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 1.0)), Vector3(0.0, -0.002, 0.0)), [glow.lerp(Color("fff6d8"), 0.7)])
	for j in 13:
		var a := j * 2.39996
		var t := sqrt((j + 0.6) / 13.0)
		var around := t * 0.285
		var y := lerpf(0.220, 0.195, around / 0.155) if around < 0.155 else (lerpf(0.195, 0.125, (around - 0.155) / 0.095) if around < 0.25 else lerpf(0.125, 0.030, (around - 0.25) / 0.055))
		var out := Vector3(cos(a) * t * 0.9, 1.05 - t * 0.55, sin(a) * t * 0.9).normalized()
		p.add(Paint.ball(0.024 + 0.014 * (j % 3) * 0.7, 12, 7), Transform3D(Basis(Quaternion(Vector3.UP, out)) * Basis.from_scale(Vector3(1.0, 0.35, 1.0)), Vector3(cos(a) * around, y, sin(a) * around)), [Color("fff9ea")])
