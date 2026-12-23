extends RefCounted
## Cloth for the games: flags, bunting and a striped roof, all of it gathered into one
## mesh that moves in the wind (shaders/game_cloth.gdshader).
##
##   var cloth := Cloth.new([Pal.RED, Pal.WHITE])
##   cloth.pennant(pole_top, way, up, 0.9, 0.4, 0)
##   cloth.bunting(from, to, 0.5, up)
##   parent.add_child(cloth.done())
##
## Places are in the frame of the parent. Colours are numbers in the list given to new().

const SHADER := preload("res://shaders/game_cloth.gdshader")
const Build := preload("res://scripts/build.gd")

var _colors: Array
var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _paints := PackedVector2Array()
var _loose := PackedVector2Array()
var _corners := PackedInt32Array()
var _phase := 0.0


func _init(colors: Array) -> void:
	_colors = colors


func _point(at: Vector3, normal: Vector3, paint: int, loose: float) -> int:
	_points.append(at)
	_normals.append(normal)
	_paints.append(Vector2(paint, 0.0))
	_loose.append(Vector2(loose, _phase))
	return _points.size() - 1


## A long flag with a point, or two when `split`: `at` is the upper corner at the pole,
## `way` where the wind takes it, `up` along the pole. A second colour makes a stripe along it.
func pennant(at: Vector3, way: Vector3, up: Vector3, long: float, high: float, paint: int, stripe := -1, split := false) -> void:
	_phase = fposmod(_phase + 0.37, 1.0)
	way = way.normalized()
	up = up.normalized()
	var out := way.cross(up).normalized()
	const COLS := 8
	const ROWS := 4
	for row in ROWS:
		var first := -1
		for col in COLS + 1:
			var t := float(col) / COLS
			var last := -1
			for k in 2:
				var v := float(row + k) / ROWS          # 0 at the top, 1 at the bottom
				var slim := 1.0 - 0.72 * t if not split else 1.0 - 0.16 * t
				var y := -0.5 + (0.5 - v) * slim
				var x := t * long
				if split and col == COLS:
					x -= (1.0 - absf(v * 2.0 - 1.0)) * long * 0.22
				var droop := -0.10 * t * t * long
				var made := _point(at + way * x + up * (y * high + droop), out, stripe if stripe >= 0 and (row == 1 or row == 2) else paint, t)
				last = made
			if first >= 0:
				_corners.append_array([first - 1, first, last - 1, first, last, last - 1])
			first = last


## Small flags on a string from `from` to `to`, which hangs `sag` metres in the middle.
## Gives back the line of the string, for a rope.
func bunting(from: Vector3, to: Vector3, sag: float, up: Vector3, gap := 0.34, size := 0.24, first_paint := 0) -> PackedVector3Array:
	var line := PackedVector3Array()
	const STEPS := 14
	for k in STEPS + 1:
		var t := float(k) / STEPS
		line.append(from.lerp(to, t) - up * sag * 4.0 * t * (1.0 - t))
	var long := from.distance_to(to)
	var many := int(long / gap)
	for k in many:
		_phase = fposmod(_phase + 0.29, 1.0)
		var t := (k + 0.5) / many
		var at := from.lerp(to, t) - up * sag * 4.0 * t * (1.0 - t)
		var beyond := minf(t + 0.02, 1.0)
		var way := (from.lerp(to, beyond) - up * sag * 4.0 * beyond * (1.0 - beyond) - at).normalized()
		var down := -(up - way * up.dot(way)).normalized()
		var out := way.cross(down).normalized()
		var paint := (first_paint + k) % _colors.size()
		var a := _point(at - way * size * 0.5, out, paint, 0.0)
		var b := _point(at + way * size * 0.5, out, paint, 0.0)
		var c := _point(at - way * size * 0.27 + down * size * 0.60, out, paint, 0.35)
		var d := _point(at + way * size * 0.27 + down * size * 0.60, out, paint, 0.35)
		var e := _point(at + down * size * 1.2, out, paint, 0.7)
		_corners.append_array([a, b, c, b, d, c, c, d, e])
	return line


## A football shirt that hangs from its shoulders at `at`, with a band across its chest.
func shirt(at: Vector3, way: Vector3, up: Vector3, size: float, paint: int, band: int) -> void:
	_phase = fposmod(_phase + 0.31, 1.0)
	var out := way.cross(up).normalized()
	# [half width, metres down] of the body from the shoulders to the hem.
	var rows := [[0.30, 0.0], [0.33, 0.16], [0.31, 0.34], [0.31, 0.52], [0.33, 0.74], [0.35, 0.95]]
	for i in rows.size() - 1:
		var a: Array = rows[i]
		var b: Array = rows[i + 1]
		var color := band if i == 2 else paint
		var ids := []
		for row: Array in [a, b]:
			for x: float in [-1.0, 0.0, 1.0]:
				# (The neck is cut out in the middle.)
				var dip := 0.09 if float(row[1]) == 0.0 and x == 0.0 else 0.0
				ids.append(_point(at + way * x * float(row[0]) * size - up * (float(row[1]) + dip) * size, out, color, 0.55 * float(row[1])))
		for k in 2:
			_corners.append_array([ids[k], ids[k + 1], ids[k + 3], ids[k + 1], ids[k + 4], ids[k + 3]])
	for side: float in [-1.0, 1.0]:
		var c := [Vector2(0.29, 0.0), Vector2(0.62, 0.22), Vector2(0.52, 0.42), Vector2(0.31, 0.27)]
		var ids := []
		for p: Vector2 in c:
			ids.append(_point(at + way * side * p.x * size - up * p.y * size, out, paint, 0.4 * p.y + 0.02))
		_corners.append_array([ids[0], ids[1], ids[3], ids[1], ids[2], ids[3]])


## A striped roof of cloth in the frame `at`: `wide` along x, `deep` along z (its front at
## -z hangs over with a scalloped edge), `front` and `back` metres up.
func awning(at: Transform3D, wide: float, deep: float, front: float, back: float, stripes: int, paint_a: int, paint_b: int, hem := 0.20) -> void:
	_phase = 0.4
	const ROWS := 6
	const FINE := 6
	for s in stripes:
		var paint := paint_a if s % 2 == 0 else paint_b
		var x0 := (float(s) / stripes - 0.5) * wide
		var x1 := (float(s + 1) / stripes - 0.5) * wide
		var rows: Array = []
		for row in ROWS + 1:
			var t := float(row) / ROWS
			var ids := []
			for x: float in [x0, (x0 + x1) * 0.5, x1]:
				ids.append(_roof_point(at, x, t, wide, deep, front, back, paint))
			rows.append(ids)
		for row in ROWS:
			for k in 2:
				var a: int = rows[row][k]
				var b: int = rows[row][k + 1]
				var c: int = rows[row + 1][k]
				var d: int = rows[row + 1][k + 1]
				_corners.append_array([a, c, b, b, c, d])
		# The edge that hangs over in front.
		var tops := []
		var lows := []
		for k in FINE + 1:
			var u := float(k) / FINE
			var x := lerpf(x0, x1, u)
			var y := _roof(x, 0.0, wide, front, back)
			var drop := hem * (0.62 + 0.38 * sqrt(maxf(0.0, 1.0 - pow(u * 2.0 - 1.0, 2.0))))
			var out := at.basis * Vector3(0.0, 0.10, -1.0).normalized()
			tops.append(_point(at * Vector3(x, y, -deep * 0.5), out, paint, 0.04))
			lows.append(_point(at * Vector3(x, y - drop, -deep * 0.5 - 0.025), out, paint, 0.34))
		for k in FINE:
			_corners.append_array([tops[k], tops[k + 1], lows[k], tops[k + 1], lows[k + 1], lows[k]])


func _roof(x: float, t: float, wide: float, front: float, back: float) -> float:
	return lerpf(front, back, t) - 0.085 * sin(t * PI) - 0.045 * (1.0 - pow(x / (wide * 0.5), 2.0)) * (1.0 - t)


func _roof_point(at: Transform3D, x: float, t: float, wide: float, deep: float, front: float, back: float, paint: int) -> int:
	var y := _roof(x, t, wide, front, back)
	var by := (_roof(x, t + 0.02, wide, front, back) - _roof(x, t - 0.02, wide, front, back)) / (0.04 * deep)
	var normal := at.basis * Vector3(0.0, 1.0, -by).normalized()
	return _point(at * Vector3(x, y, (t - 0.5) * deep), normal, paint, 0.42 * sin(t * PI) * (1.0 - pow(absf(x) / (wide * 0.5), 3.0)))


func done() -> MeshInstance3D:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_TEX_UV] = _paints
	arrays[Mesh.ARRAY_TEX_UV2] = _loose
	arrays[Mesh.ARRAY_INDEX] = _corners
	var shape := ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var paint := ShaderMaterial.new()
	paint.shader = SHADER
	var lit := PackedColorArray()
	var shade := PackedColorArray()
	for pair: Array in _colors:
		lit.append(pair[0])
		shade.append(pair[1])
	lit.resize(8)
	shade.resize(8)
	paint.set_shader_parameter(&"lit_colors", lit)
	paint.set_shader_parameter(&"shade_colors", shade)
	var node := MeshInstance3D.new()
	node.name = "Cloth"
	node.mesh = shape
	node.material_override = paint
	node.extra_cull_margin = 0.2
	return node
