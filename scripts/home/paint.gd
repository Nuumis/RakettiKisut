extends RefCounted
## Many shapes in as many colours as one likes, melted into ONE mesh that is drawn in one go.
## Everything in her home that stands still is made with this: a whole room with its beams,
## shelves, pans and books is a single draw. (Build.bake() melts the shapes of each colour
## together; here every point brings its own colours along, so colours cost nothing.)
##
##     var paint := Paint.new()
##     paint.put(Paint.block(Vector3(1.0, 0.2, 0.3), 0.03), Vector3(0, 1, 0), Pal.WOOD, Vector3.ZERO, 1.0, 0.6)
##     paint.put(Paint.ball(0.1), Vector3(0, 1.3, 0), [Color("ffe9a0")])     # one colour only: it shines by itself
##     paint.pour(Clay.still(null, "home_stove"), Transform3D(Basis(), at))  # any model made with Build, Mat or Clay
##     add_child(paint.shown())
##
## A SHAPE is a list [points, normals, metres along and across the wood, corners]. The static
## functions here make them; the same measures always give the same list, made only once: never
## change it. Colours are [lit, shade] pairs as in pal.gd. `grain` (0 to 1) is how clearly the
## strokes of a dry brush show along the wood.
##
## `group` (0 to 15) is the bunch of things the next shapes belong to: a room can take a bunch
## away, softly, when it stands between her and the camera (room.gd). shaders/home_paint.gdshaderinc
## draws it.

const Pal := preload("res://scripts/pal.gd")
const Build := preload("res://scripts/build.gd")
const SHADER := preload("res://shaders/home_paint.gdshader")

static var _shapes := {}
static var _coat: ShaderMaterial

var group := 0

var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _lit := PackedColorArray()
var _shade := PackedColorArray()  # the shade colour, and in its alpha the grain and the bunch (0 to 255)
var _along := PackedVector2Array()
var _corners := PackedInt32Array()


# ------------------------------------------------------------ putting shapes in

## One shape at `at`, which may also turn it and make it bigger.
func add(shape: Array, at: Transform3D, colors: Array, grain := 0.0) -> void:
	var first := _points.size()
	var points: PackedVector3Array = shape[0]
	_points.append_array(at * points)
	var turn := at.basis
	var scl := turn.get_scale()
	if absf(scl.x - scl.y) > 0.001 or absf(scl.x - scl.z) > 0.001:
		turn = turn.inverse().transposed()
	_normals.append_array(Transform3D(turn, Vector3.ZERO) * (shape[1] as PackedVector3Array))
	if grain > 0.0:
		# Each piece of wood has strokes of its own.
		var from := at.origin
		_along.append_array(Transform2D(0.0, Vector2(from.x * 3.7 + from.z * 5.3, from.y * 2.9 + from.x * 1.7 + from.z * 2.3)) * (shape[2] as PackedVector2Array))
	else:
		_along.append_array(shape[2])
	var corners: PackedInt32Array = shape[3]
	var had := _corners.size()
	_corners.resize(had + corners.size())
	if turn.determinant() > 0.0:
		for i in corners.size():
			_corners[had + i] = first + corners[i]
	else:
		# Seen in a mirror the corners go round the other way.
		var last := corners.size() - 1
		for i in corners.size():
			_corners[had + i] = first + corners[last - i]
	_color(points.size(), colors, grain)


## One shape standing straight at `at`, turned by `turn` degrees.
func put(shape: Array, at: Vector3, colors: Array, turn := Vector3.ZERO, size: Variant = 1.0, grain := 0.0) -> void:
	var frame := Basis.IDENTITY if turn == Vector3.ZERO else Basis.from_euler(turn * (PI / 180.0))
	if size is Vector3:
		frame = frame.scaled_local(size)
	elif float(size) != 1.0:
		frame = frame.scaled(Vector3.ONE * float(size))
	add(shape, Transform3D(frame, at), colors, grain)


func _color(count: int, colors: Array, grain: float) -> void:
	var lit: Color = colors[0]
	var shade: Color = lit
	if colors.size() > 1:
		shade = colors[1]
		lit.a = 1.0
	else:
		lit.a = 0.0  # it shines by itself
	var c := PackedColorArray()
	c.resize(count)
	c.fill(lit)
	_lit.append_array(c)
	shade.a = (clampi(roundi(grain * 15.0), 0, 15) << 4) | group
	c = PackedColorArray()
	c.resize(count)
	c.fill(shade)
	_shade.append_array(c)


## A skin over rows of points of one's own, each row with the same number of them (`round`: the
## last of a row joins the first). Its outside is where one stands when a row goes to the right
## and the next one is above it. `both`: it is seen from the other side too.
func skin(rows: Array, colors: Array, round := false, grain := 0.0, both := false) -> void:
	add(sheet(rows, round), Transform3D.IDENTITY, colors, grain)
	if both:
		add(sheet(rows, round, true), Transform3D.IDENTITY, colors, grain)


## All that `make(paint)` paints, put in at `at`: a part that moves by itself in the room, but not in a shop's picture.
func take(make: Callable, at: Transform3D) -> void:
	var own: RefCounted = (load("res://scripts/home/paint.gd") as GDScript).new()
	own.group = group
	make.call(own)
	var first := _points.size()
	_points.append_array(at * (own._points as PackedVector3Array))
	_normals.append_array(Transform3D(at.basis.inverse().transposed().orthonormalized(), Vector3.ZERO) * (own._normals as PackedVector3Array))
	_lit.append_array(own._lit)
	_shade.append_array(own._shade)
	_along.append_array(own._along)
	for corner: int in own._corners:
		_corners.append(first + corner)


## Everything in `node` and below it: models made with Build and Mat, or sculpted ones from
## Clay. The node is done away with. Boxes get edges that are `soft` metres round.
func pour(node: Node3D, at := Transform3D.IDENTITY, soft := 0.0) -> void:
	_pour(node, at * node.transform, soft)
	node.free()


func _pour(node: Node, at: Transform3D, soft: float) -> void:
	var it := node as MeshInstance3D
	if it != null and it.mesh != null and it.visible:
		var colors: Variant = _paint_of(it)
		if it.mesh is BoxMesh and soft > 0.0 and colors is Array:
			var size: Vector3 = (it.mesh as BoxMesh).size
			add(block(size, minf(soft, minf(size.x, minf(size.y, size.z)) * 0.3)), at, colors)
		elif colors is Array:
			add(shape_of(it.mesh), at, colors)
		else:
			_pour_clay(it, at, colors)
	for child in node.get_children():
		if child is Node3D and (child as Node3D).visible:
			_pour(child, at * (child as Node3D).transform, soft)


## The colours of a material: a pair, a single shining colour, or the material itself if it is clay.
static func _paint_of(it: MeshInstance3D) -> Variant:
	var material: Material = it.material_override
	if material == null:
		material = it.mesh.surface_get_material(0)
	if material is ShaderMaterial:
		var lit: Variant = material.get_shader_parameter(&"lit_color")
		if typeof(lit) == TYPE_COLOR:
			return [lit, material.get_shader_parameter(&"shade_color")]
		if material.get_shader_parameter(&"lit_colors") != null:
			return material
	elif material is StandardMaterial3D:
		return [(material as StandardMaterial3D).albedo_color]
	return [Pal.CREAM[0], Pal.CREAM[1]]


func _pour_clay(it: MeshInstance3D, at: Transform3D, material: ShaderMaterial) -> void:
	var lit: PackedColorArray = material.get_shader_parameter(&"lit_colors")
	var shade: PackedColorArray = material.get_shader_parameter(&"shade_colors")
	var shape := shape_of(it.mesh)
	add(shape, at, Pal.CREAM)
	# Each point gets the paint it has most of.
	var from := _lit.size() - (shape[0] as PackedVector3Array).size()
	var paints: PackedByteArray = shape[4]
	var tops := PackedColorArray()
	var lows := PackedColorArray()
	for k in lit.size():
		var c := lit[k]
		c.a = 1.0
		tops.append(c)
		c = shade[k]
		c.a = group
		lows.append(c)
	for i in paints.size():
		_lit[from + i] = tops[paints[i]]
		_shade[from + i] = lows[paints[i]]


# ------------------------------------------------------------ the finished mesh

func is_empty() -> bool:
	return _points.is_empty()


func triangles() -> int:
	return _corners.size() / 3


func mesh() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _lit
	# (Four floats for each point: the browser's renderer reads only the first of four bytes.)
	arrays[Mesh.ARRAY_CUSTOM0] = _shade.to_byte_array().to_float32_array()
	arrays[Mesh.ARRAY_TEX_UV] = _along
	arrays[Mesh.ARRAY_INDEX] = _corners
	var made := ArrayMesh.new()
	if _points.is_empty():
		return made
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return made


## The finished thing, ready to be added somewhere.
func shown(shadow := true) -> MeshInstance3D:
	var it := MeshInstance3D.new()
	it.mesh = mesh()
	it.material_override = coat()
	if not shadow:
		it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return it


## The material of everything made with this: one and the same for all.
static func coat() -> ShaderMaterial:
	if _coat == null:
		_coat = ShaderMaterial.new()
		_coat.shader = SHADER
	return _coat


# ------------------------------------------------------------ colours

## The same colour a little lighter or darker (`more` -1 to 1) and a little warmer or cooler.
static func tone(colors: Array, more: float, warm := 0.0) -> Array:
	var out := []
	for c: Color in colors:
		var k := 1.0 + more
		out.append(Color(clampf(c.r * k * (1.0 + warm), 0.0, 1.0), clampf(c.g * k, 0.0, 1.0), clampf(c.b * k * (1.0 - warm), 0.0, 1.0)))
	return out


## A few versions of one colour, for planks and tiles that differ a little from each other.
static func tones(colors: Array, spread := 0.09, count := 4) -> Array:
	var key := ["tones", colors, spread, count]
	if not _shapes.has(key):
		var list := []
		for i in count:
			var k := i / maxf(count - 1.0, 1.0) * 2.0 - 1.0
			list.append(tone(colors, k * spread, (0.5 - absf(k)) * spread * 0.5))
		_shapes[key] = list
	return _shapes[key]


static func mixed(a: Array, b: Array, much: float) -> Array:
	return [(a[0] as Color).lerp(b[0], much), (a[1] as Color).lerp(b[1], much)]


# ------------------------------------------------------------ shapes

## A box with its edges planed off by `soft` metres, round its middle.
static func block(size: Vector3, soft := 0.02) -> Array:
	var key := ["block", size, soft]
	if _shapes.has(key):
		return _shapes[key]
	soft = minf(soft, minf(size.x, minf(size.y, size.z)) * 0.45)
	var half := size * 0.5
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var along := PackedVector2Array()
	var corners := PackedInt32Array()
	# Which way the wood runs: along the longest side.
	var long := size.max_axis_index()
	var other := (long + 1) % 3
	var third := (long + 2) % 3
	for c in 8:
		var way := Vector3(1.0 if c & 1 else -1.0, 1.0 if c & 2 else -1.0, 1.0 if c & 4 else -1.0)
		for axis in 3:
			var at := way * (half - Vector3.ONE * soft)
			at[axis] = way[axis] * half[axis]
			points.append(at)
			var n := Vector3.ZERO
			n[axis] = way[axis]
			normals.append(n)
			along.append(Vector2(at[long], at[other] + at[third] * 1.3))
	# Six faces, twelve edges, eight tips.
	for axis in 3:
		var u := 1 << ((axis + 1) % 3)
		var v := 1 << ((axis + 2) % 3)
		for s in 2:
			var c := s << axis
			_quad(points, normals, corners, c * 3 + axis, (c | u) * 3 + axis, (c | u | v) * 3 + axis, (c | v) * 3 + axis)
		# The edges that run along `axis`.
		for k in 4:
			var c := (u if k & 1 else 0) | (v if k & 2 else 0)
			var d := c | (1 << axis)
			var a1 := (axis + 1) % 3
			var a2 := (axis + 2) % 3
			_quad(points, normals, corners, c * 3 + a1, d * 3 + a1, d * 3 + a2, c * 3 + a2)
	for c in 8:
		_three(points, normals, corners, c * 3, c * 3 + 1, c * 3 + 2)
	_shapes[key] = [points, normals, along, corners]
	return _shapes[key]


## Something soft and stuffed, round its middle: a cushion, a mattress, the seat of a sofa. Its
## faces bulge by `puff` metres in the middle and its edges are round (`soft`).
static func cushion(size: Vector3, puff := 0.04, soft := 0.05, fine := 5) -> Array:
	var key := ["cushion", size, puff, soft, fine]
	if _shapes.has(key):
		return _shapes[key]
	var half := size * 0.5
	soft = minf(soft, minf(half.x, minf(half.y, half.z)) * 0.98)
	var inner := half - Vector3.ONE * soft
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var along := PackedVector2Array()
	var corners := PackedInt32Array()
	var steps := []
	for i in fine + 1:
		steps.append(sin((float(i) / fine - 0.5) * PI))  # closer together near the edges
	for axis in 3:
		var a1 := (axis + 1) % 3
		var a2 := (axis + 2) % 3
		for s: float in [-1.0, 1.0]:
			var first := points.size()
			for i in fine + 1:
				for j in fine + 1:
					var cube := Vector3.ZERO
					cube[axis] = s
					cube[a1] = steps[i]
					cube[a2] = steps[j]
					var at := cube * half
					var core := at.clamp(-inner, inner)
					var out := (at - core).normalized()
					var p := core + out * soft
					var bulge := (1.0 - pow(absf(cube[a1]), 2.0)) * (1.0 - pow(absf(cube[a2]), 2.0))
					p[axis] += s * puff * bulge
					points.append(p)
					normals.append(out)
					along.append(Vector2(p[a1], p[a2]))
			for i in fine:
				for j in fine:
					var a := first + i * (fine + 1) + j
					var b := a + 1
					var c := a + fine + 1
					var d := c + 1
					if s > 0.0:
						corners.append_array([a, d, c, a, b, d])
					else:
						corners.append_array([a, c, d, a, d, b])
	normals = _weld(points, corners)
	_shapes[key] = [points, normals, along, corners]
	return _shapes[key]


## Soft normals for a shape whose faces do not share their corners: points in the same place
## count as one.
static func _weld(points: PackedVector3Array, corners: PackedInt32Array) -> PackedVector3Array:
	var sums := {}
	for t in range(0, corners.size(), 3):
		var a := points[corners[t]]
		var out := (points[corners[t + 2]] - a).cross(points[corners[t + 1]] - a)
		for k in 3:
			var key := Vector3i((points[corners[t + k]] * 4000.0).round())
			sums[key] = sums.get(key, Vector3.ZERO) + out
	var normals := PackedVector3Array()
	normals.resize(points.size())
	for i in points.size():
		var n: Vector3 = sums.get(Vector3i((points[i] * 4000.0).round()), Vector3.UP)
		normals[i] = n.normalized() if n.length_squared() > 0.0 else Vector3.UP
	return normals


## A beam, a board, a rail: along `line` (points), `wide` metres to the sides and `thick` metres
## through, with its edges planed off. `up` is the way its broad side faces. `wide` and `thick`
## may be lists with one number for each point. `ends`: 0 for no lids, 1 for both.
static func bar(line: Array, wide: Variant, thick: Variant, up := Vector3.UP, soft := 0.015, ends := 1) -> Array:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var along := PackedVector2Array()
	var corners := PackedInt32Array()
	var count := line.size()
	var run := 0.0
	for i in count:
		var at: Vector3 = line[i]
		var way := ((line[mini(i + 1, count - 1)] as Vector3) - (line[maxi(i - 1, 0)] as Vector3)).normalized()
		var x := way.cross(up).normalized()
		var y := x.cross(way)
		var w: float = (wide[i] if wide is Array else wide) * 0.5
		var t: float = (thick[i] if thick is Array else thick) * 0.5
		var s := minf(soft, minf(w, t) * 0.6)
		if i > 0:
			run += at.distance_to(line[i - 1])
		_ring(points, normals, along, at, x, y, w, t, s, Vector3.ZERO, run)
	for i in count - 1:
		for k in 8:
			var a := i * 8 + k
			var b := i * 8 + (k + 1) % 8
			corners.append_array([a, a + 8, b, b, a + 8, b + 8])
	if ends > 0:
		for end in 2:
			var i := 0 if end == 0 else count - 1
			var at: Vector3 = line[i]
			var way := ((line[1] as Vector3) - at if end == 0 else at - (line[count - 2] as Vector3)).normalized()
			var x := way.cross(up).normalized()
			var y := x.cross(way)
			var w: float = (wide[i] if wide is Array else wide) * 0.5
			var t: float = (thick[i] if thick is Array else thick) * 0.5
			var s := minf(soft, minf(w, t) * 0.6)
			var out := -way if end == 0 else way
			var first := points.size()
			_ring(points, normals, along, at + out * s, x, y, w - s, t - s, s, out, 0.0)
			for k in 8:
				var a := i * 8 + k
				var b := i * 8 + (k + 1) % 8
				var c := first + k
				var d := first + (k + 1) % 8
				if end == 0:
					corners.append_array([c, a, d, d, a, b])
				else:
					corners.append_array([a, c, b, b, c, d])
			for k in range(1, 7):
				corners.append_array([first, first + k, first + k + 1] if end == 0 else [first, first + k + 1, first + k])
	return [points, normals, along, corners]


## Eight points round `at`: two on each face, with the edges between them cut off.
static func _ring(points: PackedVector3Array, normals: PackedVector3Array, along: PackedVector2Array, at: Vector3, x: Vector3, y: Vector3,
		w: float, t: float, s: float, normal: Vector3, run: float) -> void:
	var plain := normal != Vector3.ZERO
	for corner: Array in [[w - s, t, y], [w, t - s, x], [w, s - t, x], [w - s, -t, -y], [s - w, -t, -y], [-w, s - t, -x], [-w, t - s, -x], [s - w, t, y]]:
		points.append(at + x * float(corner[0]) + y * float(corner[1]))
		normals.append(normal if plain else corner[2])
		along.append(Vector2(float(corner[0]) * 0.3, float(corner[1])) if plain else Vector2(run, float(corner[0]) + float(corner[1]) * 0.7))


## Something turned on a lathe: `profile` is a list of Vector2(radius, height) from the bottom up.
## The same point twice makes a sharp edge there.
static func lathe(profile: Array, sides := 12) -> Array:
	var key := ["lathe", profile, sides]
	if _shapes.has(key):
		return _shapes[key]
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var along := PackedVector2Array()
	var corners := PackedInt32Array()
	var count := profile.size()
	for j in count:
		var p: Vector2 = profile[j]
		var before: Vector2 = profile[maxi(j - 1, 0)]
		var after: Vector2 = profile[mini(j + 1, count - 1)]
		var way := Vector2.ZERO
		if not p.is_equal_approx(before):
			way += (p - before).normalized()
		if not p.is_equal_approx(after):
			way += (after - p).normalized()
		if p.is_equal_approx(before) and j > 0:
			way = after - p
		elif p.is_equal_approx(after) and j < count - 1:
			way = p - before
		var out := Vector2(way.y, -way.x).normalized()
		for i in sides + 1:
			var a := i * TAU / sides
			points.append(Vector3(sin(a) * p.x, p.y, cos(a) * p.x))
			normals.append(Vector3(sin(a) * out.x, out.y, cos(a) * out.x))
			along.append(Vector2(p.y, a * maxf(p.x, 0.02)))
	for j in count - 1:
		var low: Vector2 = profile[j]
		var high: Vector2 = profile[j + 1]
		if low.is_equal_approx(high):
			continue
		for i in sides:
			var a := j * (sides + 1) + i
			var b := a + 1
			var c := a + sides + 1
			var d := c + 1
			if low.x > 0.0001:
				corners.append_array([a, c, b])
			if high.x > 0.0001:
				corners.append_array([b, c, d])
	_shapes[key] = [points, normals, along, corners]
	return _shapes[key]


## An upright post, a bucket, a cone: round, `low` metres wide (radius) at the bottom and `high`
## at the top, with lids. It stands on its middle's height 0.
static func drum(low: float, high: float, tall: float, sides := 12, soft := 0.0) -> Array:
	if soft > 0.0:
		return lathe([Vector2(0.0, 0.0), Vector2(low - soft, 0.0), Vector2(low, soft), Vector2(high, tall - soft), Vector2(maxf(high - soft, 0.0), tall), Vector2(0.0, tall)], sides)
	return lathe([Vector2(0.0, 0.0), Vector2(low, 0.0), Vector2(low, 0.0), Vector2(high, tall), Vector2(high, tall), Vector2(0.0, tall)], sides)


static func ball(radius: float, sides := 10, rows := 6) -> Array:
	var key := ["ball", radius, sides, rows]
	if _shapes.has(key):
		return _shapes[key]
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var along := PackedVector2Array()
	var corners := PackedInt32Array()
	for j in rows + 1:
		var v := PI * j / rows
		for i in sides + 1:
			var a := i * TAU / sides
			var n := Vector3(sin(v) * sin(a), -cos(v), sin(v) * cos(a))
			points.append(n * radius)
			normals.append(n)
			along.append(Vector2(n.y, a) * radius)
	for j in rows:
		for i in sides:
			var a := j * (sides + 1) + i
			var c := a + sides + 1
			if j > 0:
				corners.append_array([a, c, a + 1])
			if j < rows - 1:
				corners.append_array([a + 1, c, c + 1])
	_shapes[key] = [points, normals, along, corners]
	return _shapes[key]


## A ring, lying flat: `radius` to the middle of its rope, which is `thick` metres from its middle.
static func hoop(radius: float, thick: float, sides := 16, round := 6) -> Array:
	var key := ["hoop", radius, thick, sides, round]
	if _shapes.has(key):
		return _shapes[key]
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var along := PackedVector2Array()
	var corners := PackedInt32Array()
	for i in sides + 1:
		var a := i * TAU / sides
		var way := Vector3(sin(a), 0.0, cos(a))
		for k in round + 1:
			var b := k * TAU / round
			var n := way * cos(b) + Vector3.UP * sin(b)
			points.append(way * radius + n * thick)
			normals.append(n)
			along.append(Vector2(a * radius, b * thick))
	for i in sides:
		for k in round:
			var a := i * (round + 1) + k
			var c := a + round + 1
			corners.append_array([a, a + 1, c, a + 1, c + 1, c])
	_shapes[key] = [points, normals, along, corners]
	return _shapes[key]


## A rope, a handle, a twig: a round tube along a smooth line through `line`, `thick` metres
## from its middle (one number, or one for each point).
static func tube(line: Array, thick: Variant, sides := 6, per := 3) -> Array:
	var at := PackedVector3Array()
	var wide := PackedFloat32Array()
	var count := line.size()
	for i in count - 1:
		var before: Vector3 = line[maxi(i - 1, 0)]
		var a: Vector3 = line[i]
		var b: Vector3 = line[i + 1]
		var after: Vector3 = line[mini(i + 2, count - 1)]
		for k in per:
			var t := float(k) / per
			at.append(a.cubic_interpolate(b, before, after, t))
			wide.append(lerpf(thick[i], thick[i + 1], t) if thick is Array else thick)
	at.append(line[-1])
	wide.append(thick[-1] if thick is Array else thick)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var along := PackedVector2Array()
	var corners := PackedInt32Array()
	var side := Vector3.ZERO
	var run := 0.0
	var rows := at.size()
	for i in rows:
		var way := (at[mini(i + 1, rows - 1)] - at[maxi(i - 1, 0)]).normalized()
		if side == Vector3.ZERO:
			side = way.cross(Vector3.BACK if absf(way.z) < 0.9 else Vector3.RIGHT)
		side = (side - way * side.dot(way)).normalized()
		var up := way.cross(side)
		if i > 0:
			run += at[i].distance_to(at[i - 1])
		for k in sides:
			var a := k * TAU / sides
			var out := side * cos(a) + up * sin(a)
			points.append(at[i] + out * wide[i])
			normals.append(out)
			along.append(Vector2(run, a * 0.03))
	for i in rows - 1:
		for k in sides:
			var a := i * sides + k
			var b := i * sides + (k + 1) % sides
			corners.append_array([a, a + sides, b, b, a + sides, b + sides])
	for end in 2:
		var i := 0 if end == 0 else rows - 1
		var way := (at[1] - at[0]).normalized() * -1.0 if end == 0 else (at[rows - 1] - at[rows - 2]).normalized()
		var hub := points.size()
		points.append(at[i] + way * wide[i] * 0.6)
		normals.append(way)
		along.append(Vector2.ZERO)
		for k in sides:
			var a := i * sides + k
			var b := i * sides + (k + 1) % sides
			corners.append_array([hub, a, b] if end == 0 else [hub, b, a])
	return [points, normals, along, corners]


## The shape that skin() adds. Its normals are worked out and are soft.
static func sheet(rows: Array, round := false, inside_out := false) -> Array:
	var points := PackedVector3Array()
	var along := PackedVector2Array()
	var corners := PackedInt32Array()
	var many: int = rows[0].size()
	for j in rows.size():
		for i in many:
			var p: Vector3 = rows[j][i]
			points.append(p)
			along.append(Vector2(p.y + p.z * 0.5, p.x + p.z * 0.5))
	for j in rows.size() - 1:
		for i in (many if round else many - 1):
			var a := j * many + i
			var b := j * many + (i + 1) % many
			if inside_out:
				corners.append_array([a, b, a + many, b, b + many, a + many])
			else:
				corners.append_array([a, a + many, b, b, a + many, b + many])
	return [points, soft_normals(points, corners), along, corners]


## Normals that are the middle of those of the faces round each point. (Godot's corners go
## clockwise as seen from outside.)
static func soft_normals(points: PackedVector3Array, corners: PackedInt32Array) -> PackedVector3Array:
	var normals := PackedVector3Array()
	normals.resize(points.size())
	for t in range(0, corners.size(), 3):
		var a := points[corners[t]]
		var out := (points[corners[t + 2]] - a).cross(points[corners[t + 1]] - a)
		normals[corners[t]] += out
		normals[corners[t + 1]] += out
		normals[corners[t + 2]] += out
	for i in normals.size():
		normals[i] = normals[i].normalized() if normals[i].length_squared() > 0.0 else Vector3.UP
	return normals


## A curtain, `wide` and `tall` metres, hanging down from its upper edge in the middle of the XY plane (its
## front toward +Z). It has `folds` folds `deep` metres deep. `waist`: how wide it is at the height
## where a band holds it together (`at`, 0 the top to 1 the bottom), as a part of its width; `aside`
## pulls that place to the left (-) or the right (+).
static func drape(wide: float, tall: float, folds := 6, deep := 0.045, waist := 1.0, at := 0.62, aside := 0.0, hem := 0.0) -> Array:
	var key := ["drape", wide, tall, folds, deep, waist, at, aside, hem]
	if _shapes.has(key):
		return _shapes[key]
	var across := folds * 4
	var down := 12
	var rows := []
	for j in range(down, -1, -1):
		var v := float(j) / down
		var narrow := 1.0
		var shift := 0.0
		if waist < 1.0:
			var near := v / at if v < at else (1.0 - v) / (1.0 - at)
			near = clampf(near, 0.0, 1.0)
			var pull := pow(near, 2.2) if v < at else pow(near, 1.4) * 0.72 + 0.28 * near
			narrow = lerpf(1.0, waist, pull)
			shift = aside * (1.0 - narrow) * wide * 0.5
		var row := PackedVector3Array()
		for i in across + 1:
			var u := float(i) / across - 0.5
			var wave := sin(u * folds * TAU + sin(v * 2.3 + u * 3.0) * 0.5)
			var z := wave * deep * (0.55 + 0.45 * v) * (1.0 if narrow > 0.6 else 1.25)
			var low := hem * absf(cos(u * folds * PI)) if j == down else 0.0
			row.append(Vector3(u * wide * narrow + shift, -v * tall + low, z))
		rows.append(row)
	_shapes[key] = sheet(rows)
	return _shapes[key]


## A board sawn along `outline` (Vector2 corners, going round it), `thick` metres thick, its
## edges planed off by `soft`: a heart, a fish, a paw. It lies in the XY plane round z = 0.
static func plate(outline: Array, thick: float, soft := 0.012) -> Array:
	var key := ["plate", outline, thick, soft]
	if _shapes.has(key):
		return _shapes[key]
	var rim := PackedVector2Array(outline)
	if Geometry2D.is_polygon_clockwise(rim):
		rim.reverse()
	var count := rim.size()
	var inner := PackedVector2Array()
	for i in count:
		var a := (rim[i] - rim[posmod(i - 1, count)]).normalized()
		var b := (rim[(i + 1) % count] - rim[i]).normalized()
		var inward := (a.orthogonal() + b.orthogonal()) * -0.5
		inner.append(rim[i] + inward * soft / maxf(0.4, inward.length_squared()))
	var h := thick * 0.5
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var along := PackedVector2Array()
	var corners := PackedInt32Array()
	for ring: Array in [[inner, -h, Vector3.FORWARD], [rim, soft - h, Vector3.ZERO], [rim, h - soft, Vector3.ZERO], [inner, h, Vector3.BACK]]:
		var edge: PackedVector2Array = ring[0]
		for i in count:
			points.append(Vector3(edge[i].x, edge[i].y, ring[1]))
			along.append(edge[i])
			if ring[2] != Vector3.ZERO:
				normals.append(ring[2])
			else:
				var way := (rim[(i + 1) % count] - rim[posmod(i - 1, count)]).normalized()
				normals.append(Vector3(way.y, -way.x, 0.0))
	for r in 3:
		for i in count:
			var a := r * count + i
			var b := r * count + (i + 1) % count
			corners.append_array([a, a + count, b, b, a + count, b + count])
	var faces := Geometry2D.triangulate_polygon(inner)
	if faces.is_empty():
		faces = Geometry2D.triangulate_polygon(rim)  # (a sharp tip, where the inner line crosses itself)
	for t in range(0, faces.size(), 3):
		var a := faces[t]
		var b := faces[t + 1]
		var c := faces[t + 2]
		if (inner[b] - inner[a]).cross(inner[c] - inner[a]) < 0.0:
			var swap := b
			b = c
			c = swap
		corners.append_array([a, b, c])  # the side toward -Z
		corners.append_array([3 * count + a, 3 * count + c, 3 * count + b])
	_shapes[key] = [points, normals, along, corners]
	return _shapes[key]


## A round disc for plate(): `bumps` waves of `deep` metres round its edge.
static func round_edge(radius: float, sides := 16, bumps := 0, deep := 0.0) -> Array:
	var outline := []
	for i in sides:
		var a := i * TAU / sides
		var r := radius + (deep * cos(a * bumps) if bumps > 0 else 0.0)
		outline.append(Vector2(sin(a) * r, cos(a) * r))
	return outline


## The outline of a rectangle with round corners, for plate().
static func round_rect(wide: float, tall: float, corner: float, per := 4) -> Array:
	var outline := []
	for q in 4:
		var middle := Vector2((wide * 0.5 - corner) * (1.0 if q in [0, 3] else -1.0), (tall * 0.5 - corner) * (1.0 if q in [0, 1] else -1.0))
		for k in per + 1:
			outline.append(middle + Vector2.from_angle(q * PI * 0.5 + k * PI * 0.5 / per) * corner)
	return outline


static func heart(size: float) -> Array:
	var outline := []
	for i in 20:
		var t := i * TAU / 20.0
		outline.append(Vector2(16.0 * pow(sin(t), 3.0), 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t) + 2.5) * size / 34.0)
	return outline


static func star(points: int, outer: float, inner: float) -> Array:
	var outline := []
	for k in points * 2:
		outline.append(Vector2.from_angle(PI * 0.5 + k * PI / points) * (outer if k % 2 == 0 else inner))
	return outline


## Raised letters, `high` metres from the bottom to the top of a capital letter and `deep` metres
## thick. The middle of the word is at 0, its back on z = 0 and its face toward +Z.
static func letters(text: String, high: float, deep := 0.02) -> Array:
	var key := ["letters", text, high, deep]
	if _shapes.has(key):
		return _shapes[key]
	var made := TextMesh.new()
	made.text = text
	made.font = load("res://fonts/names.tres")
	made.font_size = 32
	made.pixel_size = high / 23.0
	made.curve_step = 5.0
	made.depth = deep
	var arrays := made.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var along := PackedVector2Array()
	along.resize(points.size())
	_shapes[key] = [Transform3D(Basis(), Vector3(0.0, 0.0, deep * 0.5)) * points, arrays[Mesh.ARRAY_NORMAL], along, arrays[Mesh.ARRAY_INDEX]]
	return _shapes[key]


## The shape of any mesh, fetched only once. Balls, boxes and cylinders are made here, which
## is much quicker than asking the graphics card for them.
static func shape_of(of: Mesh) -> Array:
	if _shapes.has(of):
		return _shapes[of]
	var shape := []
	if of is SphereMesh and is_equal_approx(of.height, of.radius * 2.0):
		shape = ball(of.radius, of.radial_segments, of.rings + 1)
	elif of is BoxMesh:
		shape = block((of as BoxMesh).size, 0.002)
	elif of is CylinderMesh:
		var h: float = of.height * 0.5
		var profile := []
		if of.bottom_radius > 0.0:
			profile.append_array([Vector2(0.0, -h), Vector2(of.bottom_radius, -h)])
		profile.append(Vector2(of.bottom_radius, -h))
		profile.append(Vector2(of.top_radius, h))
		if of.top_radius > 0.0:
			profile.append_array([Vector2(of.top_radius, h), Vector2(0.0, h)])
		shape = lathe(profile, of.radial_segments)
	else:
		var arrays: Array = Build._points[of] if Build._points.has(of) else of.get_mesh_arrays() if of is PrimitiveMesh else of.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var along := PackedVector2Array()
		along.resize(points.size())
		# (A mesh without a list of corners has its points in order, three for each triangle.)
		var list: Variant = arrays[Mesh.ARRAY_INDEX]
		shape = [points, arrays[Mesh.ARRAY_NORMAL], along, list if list != null else PackedInt32Array(range(points.size()))]
		if of.has_meta("paints"):
			shape.append(_strongest(arrays))
	_shapes[of] = shape
	return shape


## Which of its eight paints each point of a sculpted model has most of.
static func _strongest(arrays: Array) -> PackedByteArray:
	var first: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var more: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM0]
	var which := PackedByteArray()
	which.resize(first.size())
	for i in first.size():
		var c := first[i]
		var best := c.r
		var k := 0
		if c.g > best:
			best = c.g
			k = 1
		if c.b > best:
			best = c.b
			k = 2
		if c.a > best:
			best = c.a
			k = 3
		for j in 4:
			var much := more[i * 4 + j]
			if much > best:
				best = much
				k = 4 + j
		which[i] = k
	return which


# ------------------------------------------------------------ small helpers

## Two triangles, whichever way round their corners must go to be seen from outside.
static func _quad(points: PackedVector3Array, normals: PackedVector3Array, corners: PackedInt32Array, a: int, b: int, c: int, d: int) -> void:
	_three(points, normals, corners, a, b, c)
	_three(points, normals, corners, a, c, d)


static func _three(points: PackedVector3Array, normals: PackedVector3Array, corners: PackedInt32Array, a: int, b: int, c: int) -> void:
	var out := (points[c] - points[a]).cross(points[b] - points[a])
	if out.dot(normals[a] + normals[b] + normals[c]) >= 0.0:
		corners.append_array([a, b, c])
	else:
		corners.append_array([a, c, b])
