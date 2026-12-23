extends "res://scripts/home/goods/thing.gd"
## A rug with squares to hop on, from the moon to the sun: every square sings its own note and lights up
## when she steps on it. (It lies along -Z: the first square is at the near end.)

## x, z and the size of each square, and how many half tones over the first one it sings.
const CELLS := [[0.0, 0.90, 0], [0.0, 0.52, 2], [-0.21, 0.13, 4], [0.21, 0.13, 5], [0.0, -0.26, 7], [-0.21, -0.65, 9], [0.21, -0.65, 11], [0.0, -1.03, 12]]
const PAINTS := ["PEACH", "LEMON", "LIME", "MINT", "SKY", "LILAC", "BLUSH", "MUSTARD"]

var _lit: Array[MeshInstance3D] = []
var _glow: Array[float] = []
var _on := -1
var _right := 0
var _stars: Node3D


func set_up() -> void:
	part(paint, Transform3D.IDENTITY, null, false)
	for k in CELLS.size():
		var it := part(_paint_light.bind(k), Transform3D(Basis(), Vector3(CELLS[k][0], 0.017, CELLS[k][1])), null, false)
		it.visible = false
		_lit.append(it)
		_glow.append(0.0)
	_stars = Rising.of("star")
	add_child(_stars)


func _process(delta: float) -> void:
	var off := global_transform.affine_inverse() * her.global_position
	var now := -1
	if off.y < 0.12 and off.y > -0.1:
		for k in CELLS.size():
			if absf(off.x - CELLS[k][0]) < (0.21 if CELLS[k][0] != 0.0 else 0.26) and absf(off.z - CELLS[k][1]) < 0.20:
				now = k
	if now != _on:
		_on = now
		if now >= 0:
			_glow[now] = 1.0
			Tones.play("home_wood", -9.0, Tones.up(CELLS[now][2]))
			# The whole way up from the first to the last: stars.
			_right = _right + 1 if now >= _right else (1 if now == 0 else 0)
			if now == 7 and _right >= 5:
				_right = 0
				for k in 5:
					_stars.fling(Vector3(randf_range(-0.4, 0.4), 0.3, CELLS[7][1] + randf_range(-0.3, 0.3)), 1.2)
				Sfx.play("sparkle", -12.0)
	for k in _glow.size():
		if _glow[k] > 0.0:
			_glow[k] = 1.0 if k == _on else maxf(_glow[k] - delta * 2.2, 0.0)
			_lit[k].visible = _glow[k] > 0.0
			_lit[k].scale = Vector3.ONE * lerpf(0.55, 1.0, smoothstep(0.0, 1.0, _glow[k]))


static func paint(p: Paint) -> void:
	var flat := Basis(Vector3.RIGHT, -PI * 0.5)
	p.add(Paint.plate(Paint.round_rect(1.02, 2.66, 0.30, 8), 0.014, 0.005), Transform3D(flat, Vector3(0.0, 0.006, -0.06)), TEAL)
	p.add(Paint.plate(Paint.round_rect(0.95, 2.59, 0.27, 8), 0.014, 0.005), Transform3D(flat, Vector3(0.0, 0.0085, -0.06)), CREAM)
	for k in CELLS.size():
		var wide := 0.375
		var at := Transform3D(flat, Vector3(CELLS[k][0], 0.011, CELLS[k][1]))
		p.add(Paint.plate(Paint.round_rect(wide if CELLS[k][0] != 0.0 else 0.44, 0.350, 0.06, 5), 0.013, 0.004), at, Pal.CLOTH[PAINTS[k]])
		if k == 0:
			var moon := []
			for j in 13:
				var a := -PI * 0.5 + j * PI / 12.0
				moon.append(Vector2(cos(a), sin(a)) * 0.115)
			for j in range(11, 0, -1):
				var a := -PI * 0.5 + j * PI / 12.0
				moon.append(Vector2(cos(a) * 0.045, sin(a) * 0.115))
			p.add(Paint.plate(moon, 0.010, 0.002), at * Transform3D(Basis(Vector3.BACK, 0.3), Vector3(-0.035, 0.0, 0.0045)), CREAM)
		elif k == 7:
			p.add(Paint.plate(Paint.star(12, 0.140, 0.092), 0.010, 0.002), at * Transform3D(Basis(), Vector3(0.0, 0.0, 0.0045)), Join.VELVET)
			p.add(Paint.plate(Paint.round_edge(0.078, 24), 0.010, 0.002), at * Transform3D(Basis(), Vector3(0.0, 0.0, 0.0060)), CREAM)
		else:
			# A paw in the middle of every other square, a star in the others.
			if k % 2 == 1:
				p.add(Paint.plate(Paint.star(5, 0.098, 0.048), 0.010, 0.002), at * Transform3D(Basis(), Vector3(0.0, 0.0, 0.0045)), CREAM)
			else:
				p.add(Paint.plate(Paint.round_edge(0.056, 18), 0.010, 0.002), at * Transform3D(Basis.from_scale(Vector3(1.1, 0.9, 1.0)), Vector3(0.0, -0.028, 0.0045)), CREAM)
				for j in 4:
					p.add(Paint.plate(Paint.round_edge(0.024, 12), 0.010, 0.002), at * Transform3D(Basis(), Vector3((j - 1.5) * 0.050, 0.052 - 0.014 * absf(j - 1.5), 0.0045)), CREAM)
	for side: float in [-1.0, 1.0]:
		for k in 15:
			p.add(Paint.tube([Vector3(-0.36 + k * 0.051, 0.006, -0.06 + side * 1.325), Vector3(-0.36 + k * 0.053, 0.004, -0.06 + side * 1.395)], 0.007, 5, 1), Transform3D.IDENTITY, CREAM)


static func _paint_light(p: Paint, k: int) -> void:
	p.add(Paint.plate(Paint.round_rect(0.375 if CELLS[k][0] != 0.0 else 0.44, 0.350, 0.06, 5), 0.008, 0.002), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO), [(Pal.CLOTH[PAINTS[k]][0] as Color).lerp(Color("fffbe0"), 0.62)])
	p.add(Paint.plate(Paint.star(5, 0.115, 0.056), 0.008, 0.002), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.003, 0.0)), [Color("fffef4")])
