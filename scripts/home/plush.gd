extends RefCounted
## Soft toys that sit about in her home, painted into a room (see paint.gd). Each sits on `at`, looks toward -Z and is
## about `tall` metres high.

const Pal := preload("res://scripts/pal.gd")
const Paint := preload("res://scripts/home/paint.gd")
const Join := preload("res://scripts/home/joinery.gd")


static func _body(paint: Paint, at: Transform3D, s: float, fur: Array, pale: Array) -> void:
	paint.add(Paint.ball(0.20 * s, 12, 8), at * Transform3D(Basis.from_scale(Vector3(1.0, 1.08, 0.92)), Vector3(0.0, 0.20 * s, 0.0)), fur)
	paint.add(Paint.ball(0.135 * s, 10, 7), at * Transform3D(Basis.from_scale(Vector3(1.0, 1.1, 0.6)), Vector3(0.0, 0.20 * s, -0.125 * s)), pale)
	for side: float in [-1.0, 1.0]:
		paint.add(Paint.tube([Vector3(side * 0.13, 0.09, -0.02) * s, Vector3(side * 0.18, 0.075, -0.18) * s, Vector3(side * 0.20, 0.080, -0.30) * s], [0.075 * s, 0.075 * s, 0.070 * s], 8, 2), at, fur)
		paint.add(Paint.ball(0.078 * s, 9, 6), at * Transform3D(Basis.from_scale(Vector3(1.0, 1.15, 0.6)), Vector3(side * 0.205, 0.085, -0.325) * s), pale)
		paint.add(Paint.tube([Vector3(side * 0.15, 0.32, -0.02) * s, Vector3(side * 0.235, 0.22, -0.07) * s, Vector3(side * 0.235, 0.14, -0.13) * s], [0.060 * s, 0.056 * s, 0.056 * s], 7, 2), at, fur)


static func _face(paint: Paint, head: Transform3D, s: float) -> void:
	for side: float in [-1.0, 1.0]:
		paint.add(Paint.ball(0.024 * s, 7, 5), head * Transform3D(Basis(), Vector3(side * 0.085, 0.03, -0.185) * s), Pal.DARK)
	paint.add(Paint.ball(0.024 * s, 7, 5), head * Transform3D(Basis.from_scale(Vector3(1.3, 0.9, 0.8)), Vector3(0.0, -0.022, -0.232) * s), Pal.DARK)


static func bear(paint: Paint, at: Transform3D, tall: float) -> void:
	var s := tall / 0.80
	var fur := [Color("b98253"), Color("835539")]
	var pale := [Color("ecd2a4"), Color("bd9b70")]
	_body(paint, at, s, fur, pale)
	var head := at * Transform3D(Basis(), Vector3(0.0, 0.56 * s, -0.02 * s))
	paint.add(Paint.ball(0.20 * s, 13, 9), head * Transform3D(Basis.from_scale(Vector3(1.06, 0.95, 1.0)), Vector3.ZERO), fur)
	paint.add(Paint.ball(0.088 * s, 10, 7), head * Transform3D(Basis.from_scale(Vector3(1.15, 0.85, 0.85)), Vector3(0.0, -0.05, -0.165) * s), pale)
	for side: float in [-1.0, 1.0]:
		paint.add(Paint.ball(0.075 * s, 9, 6), head * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.55)), Vector3(side * 0.155, 0.155, 0.0) * s), fur)
		paint.add(Paint.ball(0.045 * s, 8, 5), head * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.45)), Vector3(side * 0.155, 0.155, -0.032) * s), pale)
	_face(paint, head, s)
	_bow(paint, at * Transform3D(Basis(), Vector3(0.0, 0.385, -0.185) * s), s, Join.VELVET)


static func bunny(paint: Paint, at: Transform3D, tall: float) -> void:
	var s := tall / 1.02
	var fur := [Color("f4ece0"), Color("cbbcab")]
	var pale := [Color("f3c6b4"), Color("d0988a")]
	_body(paint, at, s, fur, fur)
	var head := at * Transform3D(Basis(), Vector3(0.0, 0.55 * s, -0.02 * s))
	paint.add(Paint.ball(0.19 * s, 13, 9), head, fur)
	for side: float in [-1.0, 1.0]:
		var bend := 0.0 if side < 0.0 else 0.10
		paint.add(Paint.tube([Vector3(side * 0.075, 0.14, 0.0) * s, Vector3(side * 0.10, 0.30, 0.02) * s, Vector3(side * (0.115 + bend), 0.44 - bend * 0.6, 0.0) * s], [0.050 * s, 0.062 * s, 0.030 * s], 8, 3), head, fur)
		paint.add(Paint.tube([Vector3(side * 0.077, 0.18, -0.035) * s, Vector3(side * 0.10, 0.30, -0.030) * s, Vector3(side * (0.112 + bend * 0.8), 0.40 - bend * 0.5, -0.026) * s], [0.022 * s, 0.032 * s, 0.014 * s], 6, 3), head, pale)
	_face(paint, head, s)
	_bow(paint, at * Transform3D(Basis(), Vector3(0.0, 0.38, -0.18) * s), s, Pal.CLOTH["SKY"])


## A kitten with a carved face made soft; `furs` are the paints of models/home_cat_head.
static func kitten(paint: Paint, at: Transform3D, tall: float, furs: Dictionary, ribbon: Array) -> void:
	var s := tall / 0.86
	var fur: Array = furs.get("wood", [Color("e2a765"), Color("ae7445")])
	_body(paint, at, s, fur, Join.LINEN)
	paint.pour(preload("res://scripts/clay.gd").still(null, "home_cat_head", furs), at * Transform3D(Basis.from_scale(Vector3.ONE * 1.12 * s), Vector3(0.0, 0.26, -0.03) * s))
	_bow(paint, at * Transform3D(Basis(), Vector3(0.0, 0.375, -0.19) * s), s, ribbon)


static func _bow(paint: Paint, at: Transform3D, s: float, colors: Array) -> void:
	for side: float in [-1.0, 1.0]:
		paint.add(Paint.plate([Vector2(0.0, -0.022) * s, Vector2(side * 0.12, -0.075) * s, Vector2(side * 0.13, 0.07) * s, Vector2(0.0, 0.022) * s], 0.045 * s, 0.014 * s), at, colors)
	paint.add(Paint.ball(0.034 * s, 8, 5), at * Transform3D(Basis(), Vector3(0.0, 0.0, -0.012 * s)), colors)
