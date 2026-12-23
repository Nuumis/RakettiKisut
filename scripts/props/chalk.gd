extends RefCounted
## Drawings of chalk on the ground. Props.chalk() lays one over the real ground, with all its bumps; what make() gives lies on the
## level. A drawing is a handful of lines in metres, right and up, drawn as a child draws: not quite round, not quite straight.

const Pal := preload("res://scripts/pal.gd")
const Cloth := preload("res://scripts/cloth.gd")
const Paint := preload("res://scripts/props/paint.gd")
const SHADER := preload("res://shaders/props.gdshader")

const WHITE_ := 0
const ROSE_ := 1
const YELLOW_ := 2
const BLUE_ := 3
const GREEN_ := 4

const WIDE := 0.048
const LIFT := 0.014

static var _paint: ShaderMaterial


## All drawings there are.
static func names() -> PackedStringArray:
	return ["hopscotch", "cat", "sun", "rocket", "flower", "fish"]


## How far one reaches from its middle.
static func reach(what: String) -> float:
	return 1.45 if what == "hopscotch" else 0.62


## `place`: gives the point of the ground for metres right and up; or nothing: a level floor.
static func draw(what: String, size := 1.0, place := Callable()) -> MeshInstance3D:
	var sew := Cloth.Sewing.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(what)
	for line: Array in _lines(what):
		_stroke(sew, line[1], line[0], size, place, rng)
	if _paint == null:
		_paint = Paint.with([Pal.WHITE, Pal.ROSE, Pal.YELLOW, [Color("9fd0de"), Color("6ba3b5")], [Color("a8d99a"), Color("76ad72")], Pal.WHITE, Pal.WHITE, Pal.WHITE], SHADER)
	var shape := MeshInstance3D.new()
	shape.name = "Drawing"
	shape.mesh = sew.done()
	shape.material_override = _paint
	shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shape.visibility_range_end = 30.0
	shape.set_meta("keep", true)
	return shape


## Over the ground of a world: right is right for somebody who stands below it and looks `toward`.
static func on_ground(world: Node3D, what: String, dir: Vector3, toward: Vector3, size := 1.0) -> MeshInstance3D:
	var planet: Node3D = world.planet
	var stand: Basis = planet.upright_basis(dir, toward)
	var middle: Vector3 = planet.ground_point(dir)
	var shape := draw(what, size, func(at: Vector2) -> Array:
		var way := (middle + stand.x * at.x - stand.z * at.y).normalized()
		return [(planet.ground_point(way) as Vector3) + way * LIFT - middle, way])
	shape.position = middle
	return shape


static func _stroke(sew: Cloth.Sewing, points: Array, paint: int, size: float, place: Callable, rng: RandomNumberGenerator) -> void:
	# In short pieces, so that it follows the ground.
	var line := PackedVector2Array()
	for i in points.size():
		var p: Vector2 = points[i]
		if i > 0:
			var from: Vector2 = points[i - 1]
			var many := maxi(ceili(from.distance_to(p) * size / 0.16), 1)
			for k in range(1, many):
				line.append(from.lerp(p, float(k) / many) + Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * 0.006)
		line.append(p)
	var last := []
	for i in line.size():
		var way := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		var wide := WIDE * 0.5 * rng.randf_range(0.72, 1.18) * (0.6 if i == 0 or i == line.size() - 1 else 1.0)
		var now := []
		for s: float in [-1.0, 1.0]:
			var at := line[i] * size + way.orthogonal() * wide * s
			var there: Array = place.call(at) if place.is_valid() else [Vector3(at.x, LIFT * 0.5, -at.y), Vector3.UP]
			now.append(sew.point(there[0], there[1], paint))
		if i > 0:
			sew.piece4(last[1], last[0], now[0], now[1])
		last = now


static func _ring(at: Vector2, wide: float, high: float, many := 14, from := 0.0, to := TAU) -> Array:
	var out := []
	for k in many + 1:
		var a := lerpf(from, to, k / float(many))
		out.append(at + Vector2(cos(a) * wide, sin(a) * high) * (1.0 + 0.035 * sin(a * 3.0 + at.x * 9.0)))
	return out


## [[paint, [points]], ...]
static func _lines(what: String) -> Array:
	match what:
		"hopscotch":
			return _hopscotch()
		"cat":
			return [[WHITE_, [Vector2(-0.34, 0.12), Vector2(-0.36, 0.46), Vector2(-0.14, 0.33), Vector2(0.13, 0.34), Vector2(0.35, 0.47), Vector2(0.35, 0.13), Vector2(0.36, -0.08), Vector2(0.24, -0.29), Vector2(0.0, -0.37), Vector2(-0.24, -0.29), Vector2(-0.36, -0.08), Vector2(-0.34, 0.12)]],
				[BLUE_, _ring(Vector2(-0.145, 0.045), 0.040, 0.058, 8)], [BLUE_, _ring(Vector2(0.145, 0.045), 0.040, 0.058, 8)], [ROSE_, [Vector2(-0.04, -0.085), Vector2(0.04, -0.085), Vector2(0.0, -0.125), Vector2(-0.04, -0.085)]],
				[WHITE_, [Vector2(-0.12, -0.17), Vector2(-0.06, -0.20), Vector2(0.0, -0.14), Vector2(0.06, -0.20), Vector2(0.12, -0.17)]],
				[YELLOW_, [Vector2(-0.24, -0.09), Vector2(-0.54, -0.04)]], [YELLOW_, [Vector2(-0.24, -0.15), Vector2(-0.52, -0.20)]], [YELLOW_, [Vector2(0.24, -0.09), Vector2(0.54, -0.04)]], [YELLOW_, [Vector2(0.24, -0.15), Vector2(0.52, -0.20)]]]
		"sun":
			var out := [[YELLOW_, _ring(Vector2.ZERO, 0.25, 0.25)], [ROSE_, _ring(Vector2(0.0, -0.01), 0.13, 0.12, 7, PI * 1.12, PI * 1.88)], [WHITE_, _ring(Vector2(-0.09, 0.06), 0.022, 0.030, 6)], [WHITE_, _ring(Vector2(0.09, 0.06), 0.022, 0.030, 6)]]
			for k in 11:
				var way := Vector2.from_angle(k / 11.0 * TAU + 0.2)
				out.append([YELLOW_ if k % 2 == 0 else ROSE_, [way * 0.32, way * (0.56 if k % 2 == 0 else 0.46)]])
			return out
		"rocket":
			return [[WHITE_, [Vector2(-0.16, -0.26), Vector2(-0.20, 0.02), Vector2(-0.13, 0.30), Vector2(0.0, 0.52), Vector2(0.13, 0.30), Vector2(0.20, 0.02), Vector2(0.16, -0.26), Vector2(-0.16, -0.26)]], [ROSE_, [Vector2(-0.13, 0.28), Vector2(0.13, 0.29)]],
				[BLUE_, _ring(Vector2(0.0, 0.07), 0.075, 0.075, 10)], [ROSE_, [Vector2(-0.19, -0.04), Vector2(-0.36, -0.30), Vector2(-0.17, -0.22)]], [ROSE_, [Vector2(0.19, -0.04), Vector2(0.36, -0.31), Vector2(0.17, -0.22)]],
				[YELLOW_, [Vector2(-0.10, -0.31), Vector2(-0.07, -0.46), Vector2(-0.03, -0.36), Vector2(0.01, -0.58), Vector2(0.04, -0.36), Vector2(0.08, -0.46), Vector2(0.10, -0.31)]]]
		"flower":
			var out := [[YELLOW_, _ring(Vector2(0.0, 0.16), 0.075, 0.075, 9)], [GREEN_, [Vector2(0.0, -0.07), Vector2(0.02, -0.28), Vector2(-0.01, -0.52)]], [GREEN_, [Vector2(0.01, -0.36), Vector2(0.18, -0.24), Vector2(0.20, -0.34), Vector2(0.01, -0.42)]]]
			for k in 6:
				var way := Vector2.from_angle(k / 6.0 * TAU + 0.3)
				out.append([ROSE_, _ring(Vector2(0.0, 0.16) + way * 0.185, 0.095, 0.095, 9, way.angle() - PI * 0.80, way.angle() + PI * 0.80)])
			return out
		"fish":
			return [[BLUE_, [Vector2(0.26, 0.0), Vector2(0.12, 0.17), Vector2(-0.12, 0.20), Vector2(-0.33, 0.09), Vector2(-0.40, 0.0), Vector2(-0.33, -0.09), Vector2(-0.12, -0.20), Vector2(0.12, -0.17), Vector2(0.26, 0.0), Vector2(0.50, 0.18), Vector2(0.44, 0.0), Vector2(0.50, -0.18), Vector2(0.26, 0.0)]],
				[WHITE_, _ring(Vector2(-0.24, 0.05), 0.026, 0.030, 6)], [WHITE_, _ring(Vector2(-0.17, 0.0), 0.10, 0.13, 6, -1.0, 1.0)], [ROSE_, _ring(Vector2(-0.02, 0.0), 0.09, 0.12, 6, -1.0, 1.0)], [WHITE_, _ring(Vector2(-0.50, 0.12), 0.030, 0.030, 7)], [WHITE_, _ring(Vector2(-0.56, 0.24), 0.045, 0.045, 8)]]
	return []


## Eight squares and the moon at the end.
static func _hopscotch() -> Array:
	var out := []
	var a := 0.40
	var y := -1.38
	var number := 1
	for two: bool in [false, false, true, false, true, false]:
		var left := -a if two else -a * 0.5
		var right := a if two else a * 0.5
		out.append([WHITE_ if number % 3 != 0 else ROSE_, [Vector2(left, y), Vector2(right, y + 0.01), Vector2(right + 0.01, y + a), Vector2(left, y + a - 0.01), Vector2(left, y)]])
		if two:
			out.append([WHITE_, [Vector2(0.0, y), Vector2(0.01, y + a)]])
		for k in (2 if two else 1):
			for stroke: Array in _number(number):
				var there := []
				for p: Vector2 in stroke:
					there.append(p * 0.20 + Vector2((k - 0.5) * a if two else 0.0, y + a * 0.5))
				out.append([[YELLOW_, BLUE_, ROSE_][number % 3], there])
			number += 1
		y += a
	out.append([YELLOW_, _ring(Vector2(0.0, y), 0.36, 0.34, 9, 0.0, PI)])
	out.append([WHITE_, _ring(Vector2(-0.10, y + 0.15), 0.020, 0.028, 6)])
	out.append([WHITE_, _ring(Vector2(0.10, y + 0.15), 0.020, 0.028, 6)])
	out.append([ROSE_, _ring(Vector2(0.0, y + 0.11), 0.07, 0.05, 5, PI * 1.1, PI * 1.9)])
	return out


## The strokes of a number, one metre high round its middle.
static func _number(number: int) -> Array:
	match number:
		1:
			return [[Vector2(-0.18, 0.22), Vector2(0.04, 0.5), Vector2(0.04, -0.5)]]
		2:
			return [[Vector2(-0.28, 0.25), Vector2(-0.10, 0.48), Vector2(0.18, 0.44), Vector2(0.26, 0.20), Vector2(-0.28, -0.46), Vector2(0.32, -0.46)]]
		3:
			return [[Vector2(-0.26, 0.40), Vector2(0.10, 0.50), Vector2(0.26, 0.26), Vector2(-0.02, 0.03), Vector2(0.28, -0.20), Vector2(0.10, -0.48), Vector2(-0.28, -0.40)]]
		4:
			return [[Vector2(0.10, -0.5), Vector2(0.10, 0.5), Vector2(-0.32, -0.14), Vector2(0.32, -0.14)]]
		5:
			return [[Vector2(0.28, 0.48), Vector2(-0.22, 0.48), Vector2(-0.24, 0.08), Vector2(0.12, 0.12), Vector2(0.28, -0.16), Vector2(0.10, -0.46), Vector2(-0.28, -0.40)]]
		6:
			return [[Vector2(0.18, 0.48), Vector2(-0.18, 0.16), Vector2(-0.26, -0.22), Vector2(0.0, -0.48), Vector2(0.26, -0.24), Vector2(0.04, -0.02), Vector2(-0.24, -0.14)]]
		7:
			return [[Vector2(-0.28, 0.46), Vector2(0.28, 0.46), Vector2(-0.06, -0.5)]]
	return [[Vector2(0.0, 0.04), Vector2(-0.22, 0.26), Vector2(0.0, 0.48), Vector2(0.22, 0.26), Vector2(0.0, 0.04), Vector2(-0.26, -0.22), Vector2(0.0, -0.48), Vector2(0.26, -0.22), Vector2(0.0, 0.04)]]
