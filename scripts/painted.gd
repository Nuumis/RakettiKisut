extends RefCounted
## Many shapes, in as many colours as one likes, melted into ONE mesh that is drawn in one go.
## (Build.bake() melts the shapes of each colour together; here every point brings its own
## colours along, so the number of colours costs nothing.) The houses are made with this
## (building.gd), but anything that stands still can be:
##
##     var paint := Painted.new()
##     paint.add(Painted.block(Vector3(1.0, 0.2, 0.3), 0.03), Transform3D(Basis(), Vector3(0, 1, 0)), Pal.WOOD, 0.6)
##     paint.put(Painted.ball(0.1), Vector3(0, 1.3, 0), [Color("ffe9a0")])       # one colour only: it shines by itself
##     paint.pour(some_model, Transform3D(Basis(), at))                          # any model made with Build, Mat or Clay
##     add_child(paint.shown())
##
## A SHAPE is a list [points, normals, metres along and across the wood, corners]. The static
## functions here make them; the same measures always give the same list, made only once: never
## change it. Colours are [lit, shade] pairs as in pal.gd. `grain` (0 to 1) is how clearly
## strokes of a dry brush show along the wood.
##
## FROM FAR AWAY nobody sees the round edges of a board or the sixteenth side of a pot. Many shapes have a plain
## sister with a third of the triangles (plain()). After with_plain() a Painted makes two meshes at once, one with the shapes and
## one with their sisters, and shown_all() gives both: they change places by themselves at AFAR metres. A shape of one's own
## gets a sister with sister().

const Pal := preload("res://scripts/pal.gd")
const Build := preload("res://scripts/build.gd")
const SHADER := preload("res://shaders/painted.gdshader")

static var _shapes := {}
static var _coats := {}
## Parts that many shapes have in common, so that each is worked out only once.
static var _planed := []
static var _rings := {}
static var _weaves := {}
static var _lods := {}

## Which side of the house the next shapes belong to, 0 to 7: a side can be taken away so that
## one sees in (shop_house.gd).
var side := 0
## Another Painted that gets what one sees of all this from far away: a box in the same colours for each small shape
## (nothing for a tiny one), and a copy of each that is bigger than half a metre.
var twin
## Two more that get everything instead of this one, after with_plain(): `near` as it is, `afar` the plain sister of each shape
## that has one.
var near
var afar
## How far (metres) the shapes that go in here may be off, so that they need fewer triangles: 0.004 cannot be seen from
## two metres away, 0.007 is good for a shelf behind a counter. 0: they are taken as they are.
var rough := 0.0

var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _lit := PackedColorArray()
var _shade := PackedVector2Array()  # see packed()
var _along := PackedVector2Array()
var _corners := PackedInt32Array()


# ------------------------------------------------------------ putting shapes in

## One shape at `at`, which may also turn it and make it bigger.
func add(shape: Array, at: Transform3D, colors: Array, grain := 0.0) -> void:
	if rough > 0.0 and shape.size() > 5:
		var lighter := plain(shape, rough / maxf(at.basis.x.length(), maxf(at.basis.y.length(), at.basis.z.length())))
		if not lighter.is_empty():
			shape = lighter
	if twin != null and not _stand_in(shape, at, colors):
		twin.side = side
		var plainer := plain(shape)
		twin.add(shape if plainer.is_empty() else plainer, at, colors, grain)
	if afar != null:
		var plainer := plain(shape)
		near.side = side
		near.add(shape, at, colors, grain)
		afar.side = side
		afar.add(shape if plainer.is_empty() else plainer, at, colors, grain)
		return
	var first := _points.size()
	var points: PackedVector3Array = shape[0]
	_points.append_array(at * points)
	var turn := at.basis
	var scl := turn.get_scale()
	if absf(scl.x - scl.y) > 0.001 or absf(scl.x - scl.z) > 0.001:
		turn = turn.inverse().transposed()
	_normals.append_array(Transform3D(turn, Vector3.ZERO) * (shape[1] as PackedVector3Array))
	if grain > 0.0:
		var from := at.origin
		_along.append_array(Transform2D(0.0, Vector2(from.x * 3.7 + from.z * 5.3, from.y * 2.9 + from.x * 1.7 + from.z * 2.3)) * (shape[2] as PackedVector2Array))
	else:
		_along.append_array(shape[2])
	var corners: PackedInt32Array = shape[3]
	if turn.determinant() > 0.0:
		for c in corners:
			_corners.append(first + c)
	else:
		# Seen in a mirror the corners go round the other way.
		for i in range(corners.size() - 1, -1, -1):
			_corners.append(first + corners[i])
	_color(points.size(), colors, grain)


## A box for the twin instead of a small shape. Gives false when the shape is too big for that.
func _stand_in(shape: Array, at: Transform3D, colors: Array) -> bool:
	var points: PackedVector3Array = shape[0]
	if points.is_empty():
		return true
	var a := points[0]
	var c := a
	for i in range(0, points.size(), maxi(1, points.size() / 24)):
		a = a.min(points[i])
		c = c.max(points[i])
	var size := (c - a).max(Vector3.ONE * 0.002)
	var real := size * at.basis.get_scale()
	var most := maxf(real.x, maxf(real.y, real.z))
	if most > 0.5:
		return false
	if most > 0.07:
		twin.side = side
		twin.add(_box(Vector3.ONE), at * Transform3D(Basis.from_scale(size), (a + c) * 0.5), colors)
	return true


## One shape standing straight at `at`, turned by `turn` degrees.
func put(shape: Array, at: Vector3, colors: Array, turn := Vector3.ZERO, size: Variant = 1.0, grain := 0.0) -> void:
	var frame := Basis.IDENTITY if turn == Vector3.ZERO else Basis.from_euler(turn * (PI / 180.0))
	if size is Vector3:
		frame = frame.scaled_local(size)
	elif float(size) != 1.0:
		frame = frame.scaled(Vector3.ONE * float(size))
	add(shape, Transform3D(frame, at), colors, grain)


## The same thickness of `colors` for the next `count` points.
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
	var s := PackedVector2Array()
	s.resize(count)
	s.fill(packed(shade, grain))
	_shade.append_array(s)


## The shade colour, how strong the grain is and which side it is on, as two numbers. (They go to the shader as UV2:
## the browser's renderer reads only the first byte of a colour of its own kind, CUSTOM0.)
func packed(shade: Color, grain := 0.0) -> Vector2:
	return Vector2(shade.r8 + (shade.g8 << 8) + (shade.b8 << 16), (clampi(roundi(grain * 31.0), 0, 31) << 3) | side)


## A skin over rows of points of one's own, each row with the same number of them (`round`: the
## last of a row joins the first). Its outside is where one stands when a row goes to the right
## and the next one is above it. `both`: it is seen from the other side too.
func skin(rows: Array, colors: Array, round := false, grain := 0.0, both := false) -> void:
	add(sheet(rows, round), Transform3D.IDENTITY, colors, grain)
	if both:
		add(sheet(rows, round, true), Transform3D.IDENTITY, colors, grain)


## Bare points with their own normals and corners, already where they should be.
func raw(points: PackedVector3Array, normals: PackedVector3Array, along: PackedVector2Array, corners: PackedInt32Array, colors: Array, grain := 0.0) -> void:
	add([points, normals, along, corners], Transform3D.IDENTITY, colors, grain)


## Everything in `node` and below it: models made with Build and Mat, or sculpted ones from
## Clay. The node is done away with. Boxes get edges that are `soft` metres round. `keep`: how many of the triangles
## of sculpted models are kept (0.3 is plenty for a thing on a shelf that is seen from two metres away; see light()).
func pour(node: Node3D, at := Transform3D.IDENTITY, soft := 0.0, keep := 1.0) -> void:
	_pour(node, at * node.transform, soft, keep)
	node.free()


func _pour(node: Node, at: Transform3D, soft: float, keep := 1.0) -> void:
	var it := node as MeshInstance3D
	if it != null and it.mesh != null and it.visible:
		var colors: Variant = _paint_of(it)
		if it.mesh is BoxMesh and soft > 0.0 and colors is Array:
			var size: Vector3 = (it.mesh as BoxMesh).size
			add(block(size, minf(soft, minf(size.x, minf(size.y, size.z)) * 0.3)), at, colors)
		elif colors is Array:
			add(shape_of(it.mesh) if keep >= 1.0 or not it.mesh is ArrayMesh else light(it.mesh, keep), at, colors)
		else:
			_pour_clay(it, at, colors, keep)
	for child in node.get_children():
		if child is Node3D and (child as Node3D).visible:
			_pour(child, at * (child as Node3D).transform, soft, keep)


## The corners of a mesh with only about a part `keep` of its triangles: the same points, but not all of them used.
static func fewer(of: ArrayMesh, keep: float) -> PackedInt32Array:
	if not _lods.has(of):
		var arrays := of.surface_get_arrays(0)
		# Its paints are no matter here: only the points, their normals and the corners.
		var bare := []
		bare.resize(Mesh.ARRAY_MAX)
		for what: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_INDEX]:
			bare[what] = arrays[what]
		var maker := ImporterMesh.new()
		maker.add_surface(Mesh.PRIMITIVE_TRIANGLES, bare)
		maker.generate_lods(60.0, 25.0, [])
		var list := [arrays[Mesh.ARRAY_INDEX]]
		for i in maker.get_surface_lod_count(0):
			list.append(maker.get_surface_lod_indices(0, i))
		_lods[of] = list
	var best: PackedInt32Array = _lods[of][0]
	var goal := best.size() * keep
	for less: PackedInt32Array in _lods[of]:
		if absf(less.size() - goal) < absf(best.size() - goal):
			best = less
	return best


## The same mesh with fewer triangles (see fewer()), for a model that stays a node of its own. It is made once.
static func light_mesh(of: ArrayMesh, keep: float) -> ArrayMesh:
	var key := ["light_mesh", of, keep]
	if not _shapes.has(key):
		var arrays := of.surface_get_arrays(0)
		arrays[Mesh.ARRAY_INDEX] = fewer(of, keep)
		var it := ArrayMesh.new()
		# The kinds of its CUSTOM channels are in the format.
		it.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, of.surface_get_format(0) & (0xfff << Mesh.ARRAY_FORMAT_CUSTOM_BASE))
		it.surface_set_material(0, of.surface_get_material(0))
		for what in of.get_meta_list():
			it.set_meta(what, of.get_meta(what))
		_shapes[key] = [it]
	return _shapes[key][0]


## The shape of a sculpted mesh with only about a part `keep` of its triangles, its outline and its paints kept as well
## as that goes. It is made once.
static func light(of: ArrayMesh, keep: float) -> Array:
	var key := ["light", of, keep]
	if _shapes.has(key):
		return _shapes[key]
	var full := shape_of(of)
	var best := fewer(of, keep)
	# Only the points that are still used.
	var shape := []
	var where := {}
	var used := PackedInt32Array()
	var corners := PackedInt32Array()
	corners.resize(best.size())
	for i in best.size():
		var k := best[i]
		if not where.has(k):
			where[k] = used.size()
			used.append(k)
		corners[i] = where[k]
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var along := PackedVector2Array()
	points.resize(used.size())
	normals.resize(used.size())
	along.resize(used.size())
	for i in used.size():
		points[i] = full[0][used[i]]
		normals[i] = full[1][used[i]]
		along[i] = full[2][used[i]]
	shape = [points, normals, along, corners]
	if full.size() > 4 and full[4] != null:
		var paints := PackedByteArray()
		paints.resize(used.size())
		for i in used.size():
			paints[i] = full[4][used[i]]
		shape.append(paints)
	_shapes[key] = shape
	return shape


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


func _pour_clay(it: MeshInstance3D, at: Transform3D, material: ShaderMaterial, keep := 1.0) -> void:
	var lit: PackedColorArray = material.get_shader_parameter(&"lit_colors")
	var shade: PackedColorArray = material.get_shader_parameter(&"shade_colors")
	var shape := shape_of(it.mesh) if keep >= 1.0 or not it.mesh is ArrayMesh else light(it.mesh, keep)
	if twin != null:
		var paints: PackedByteArray = shape[4]
		var most := 0
		for k in lit.size():
			if paints.count(k) > paints.count(most):
				most = k
		if not _stand_in(shape, at, [Color(lit[most], 1.0), shade[most]]):
			twin.side = side
			twin._add_clay(light(it.mesh, keep * PLAIN_CLAY) if it.mesh is ArrayMesh else shape, at, lit, shade)
	if afar != null:
		near.side = side
		near._add_clay(shape, at, lit, shade)
		afar.side = side
		afar._add_clay(light(it.mesh, keep * PLAIN_CLAY) if it.mesh is ArrayMesh else shape, at, lit, shade)
	else:
		_add_clay(shape, at, lit, shade)


## A sculpted shape, whose points each have a paint of their own.
func _add_clay(shape: Array, at: Transform3D, lit: PackedColorArray, shade: PackedColorArray) -> void:
	var other = twin
	twin = null
	add(shape, at, Pal.CREAM)
	twin = other
	# Each point gets the paint it has most of.
	var paints: PackedByteArray = shape[4]
	var from := _lit.size() - (shape[0] as PackedVector3Array).size()
	var bright: Array[Color] = []
	var dark: Array[Vector2] = []
	for k in lit.size():
		bright.append(Color(lit[k], 1.0))
		dark.append(packed(shade[k]))
	for i in paints.size():
		_lit[from + i] = bright[paints[i]]
		_shade[from + i] = dark[paints[i]]


# ------------------------------------------------------------ from far away

## How exact a plain sister is, in metres: she is looked at from further than AFAR.
const PLAIN := 0.014
## How much of a sculpted model is left in her.
const PLAIN_CLAY := 0.4
## How far (metres from the camera to the middle of the thing) the two of them change places.
const AFAR := 13.0


## Makes this one for near and for far. To be called before anything is put in.
func with_plain() -> void:
	near = get_script().new()
	afar = get_script().new()


## The plain sister of a shape, no more than `off` metres from it, or nothing: the shape is plain enough. She is made
## when she is asked for the first time.
static func plain(shape: Array, off := PLAIN) -> Array:
	if shape.size() < 6:
		return []
	if shape.size() < 7:
		shape.append({})
	var made: Dictionary = shape[6]
	off = snappedf(off, 0.001)
	if not made.has(off):
		made[off] = (shape[5] as Callable).call(off)
	return made[off]


## Tells how the plain sister of `shape` is made: a function that is told how far off she may be.
static func sister(shape: Array, how: Callable) -> Array:
	if shape.size() < 5:
		shape.append(null)
	shape.append(how)
	return shape


## How many sides something round needs, `radius` metres big, to be no more than `off` off.
static func _plain_sides(radius: float, sides: int, off: float) -> int:
	return mini(sides, maxi(5, ceili(PI / acos(1.0 - minf(off / maxf(radius, 0.001), 0.9)))))


## The points of a line (Vector2 or Vector3) that are needed, so that it goes no more than about `off` metres past the others.
static func _fewer_points(line: Array, off: float) -> Array:
	var keep := range(line.size())
	for turn in 2:
		if keep.size() < 4:
			break
		var less := [0]
		var i := 1
		while i < keep.size() - 1:
			var a: Variant = line[less[-1]]
			var b: Variant = line[keep[i]]
			var c: Variant = line[keep[i + 1]]
			var way: Variant = c - a
			var long: float = way.length_squared()
			if long > 0.0 and not b.is_equal_approx(a) and not b.is_equal_approx(c) and (a + way * clampf((b - a).dot(way) / long, 0.0, 1.0)).distance_to(b) < off:
				less.append(keep[i + 1])
				i += 2
			else:
				less.append(keep[i])
				i += 1
		if less[-1] != keep[-1]:
			less.append(keep[-1])
		keep = less
	return keep


static func _plain_block(off: float, size: Vector3, soft: float) -> Array:
	return _box(size) if soft < off * 1.5 or off > 0.01 else []


static func _plain_bar(off: float, soft: float, line: Array, wide: Variant, thick: Variant, up: Vector3, ends: int, back: bool) -> Array:
	var sharp := soft < off * 1.5 or off > 0.01
	if line.size() > 3:
		var keep := _fewer_points(line, off)
		if keep.size() < line.size() and (keep.size() > 3 or not (line[0] as Vector3).is_equal_approx(line[-1])):
			wide = keep.map(func(i: int) -> float: return wide[i]) if wide is Array else wide
			thick = keep.map(func(i: int) -> float: return thick[i]) if thick is Array else thick
			line = keep.map(func(i: int) -> Vector3: return line[i])
		elif not sharp:
			return []
	elif not sharp:
		return []
	return bar(line, wide, thick, up, 0.0 if sharp else soft, ends, back)


static func _plain_lathe(off: float, profile: Array, sides: int) -> Array:
	var most := 0.0
	for p: Vector2 in profile:
		most = maxf(most, p.x)
	var keep := _fewer_points(profile, minf(off, most * 0.25))
	var less := _plain_sides(most, sides, off)
	if less * (keep.size() - 1) > sides * (profile.size() - 1) * 0.85:
		return []
	return lathe(keep.map(func(i: int) -> Vector2: return profile[i]), less)


static func _plain_ball(off: float, radius: float, sides: int, rows: int) -> Array:
	var less := _plain_sides(radius, sides, off)
	if less == sides:
		return []
	return ball(radius, less, mini(rows, maxi(3, roundi(less * 0.6))))


static func _plain_tube(off: float, line: Array, thick: Variant, sides: int, per: int) -> Array:
	var most: float = thick.max() if thick is Array else thick
	return tube(line, thick, mini(sides, 3 if most < off * 0.9 else 4 if most < off * 2.2 else _plain_sides(most, sides, off)), (per + 1) / 2 if off > 0.01 else per)


## The front and the back of a plate() with a sharp rim between them; of a relief() only the front, if it is thin.
static func _plain_plate(off: float, outline: Array, thick: float, whole := true) -> Array:
	var keep := _fewer_points(outline, off * 0.6)
	var rim := PackedVector2Array(keep.map(func(i: int) -> Vector2: return outline[i]))
	if Geometry2D.is_polygon_clockwise(rim):
		rim.reverse()
	var count := rim.size()
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var along := PackedVector2Array()
	var corners := PackedInt32Array()
	var h := thick * 0.5
	var front := -h if whole else -thick
	var back := h if whole else 0.0
	for ring in (4 if whole else 1 if thick < off * 2.1 else 3):
		for i in count:
			var way := (rim[(i + 1) % count] - rim[posmod(i - 1, count)]).normalized()
			points.append(Vector3(rim[i].x, rim[i].y, front if ring < 2 else back))
			normals.append(Vector3.FORWARD if ring == 0 else Vector3.BACK if ring == 3 else Vector3(way.y, -way.x, 0.0))
			along.append(rim[i])
	if points.size() > count:
		for i in count:
			var a := count + i
			var b := count + (i + 1) % count
			corners.append_array([a, a + count, b, b, a + count, b + count])
	var faces := Geometry2D.triangulate_polygon(rim)
	for t in range(0, faces.size(), 3):
		var a := faces[t]
		var b := faces[t + 1]
		var c := faces[t + 2]
		if (rim[b] - rim[a]).cross(rim[c] - rim[a]) < 0.0:
			b = faces[t + 2]
			c = faces[t + 1]
		corners.append_array([a, b, c])
		if whole:
			corners.append_array([3 * count + a, 3 * count + c, 3 * count + b])
	return [points, normals, along, corners]


## Only what looks toward -Z (letters on a sign).
static func _plain_front(off: float, shape: Array) -> Array:
	if off < 0.01:
		return []
	var normals: PackedVector3Array = shape[1]
	var corners: PackedInt32Array = shape[3]
	var front := PackedInt32Array()
	for t in range(0, corners.size(), 3):
		if normals[corners[t]].z < -0.7:
			front.append_array([corners[t], corners[t + 1], corners[t + 2]])
	return only(shape, front)


## The same shape with other triangles between its points: those that nobody needs any more are left out.
static func only(shape: Array, corners: PackedInt32Array) -> Array:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var along := PackedVector2Array()
	var where := {}
	var moved := PackedInt32Array()
	for k in corners:
		if not where.has(k):
			where[k] = points.size()
			points.append(shape[0][k])
			normals.append(shape[1][k])
			along.append(shape[2][k])
		moved.append(where[k])
	return [points, normals, along, moved]


## A sister with only these triangles.
static func fewer_faces(off: float, shape: Array, corners: PackedInt32Array) -> Array:
	return only(shape, corners) if off > 0.01 else []


## Its sister with four-cornered faces [a, b, c, d] and three-cornered ones [a, b, c] between its points, whichever way round.
static func faces(off: float, shape: Array, list: Array) -> Array:
	if off < 0.01:
		return []
	var corners := PackedInt32Array()
	for f: Array in list:
		if f.size() == 4:
			_quad(shape[0], shape[1], corners, f[0], f[1], f[2], f[3])
		else:
			_three(shape[0], shape[1], corners, f[0], f[1], f[2])
	return only(shape, corners)


# ------------------------------------------------------------ the finished mesh

func is_empty() -> bool:
	return _points.is_empty() if near == null else near.is_empty()


func triangles() -> int:
	return _corners.size() / 3 if near == null else near.triangles()


func mesh() -> ArrayMesh:
	if near != null:
		return near.mesh()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _lit
	arrays[Mesh.ARRAY_TEX_UV] = _along
	arrays[Mesh.ARRAY_TEX_UV2] = _shade
	arrays[Mesh.ARRAY_INDEX] = _corners
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made


## The finished thing, ready to be added somewhere. `wind`: it is cloth that moves so many
## metres where its weight is 1; `damp`: how much darker it is near the ground.
func shown(shadow := true, wind := 0.0, damp := 0.0) -> MeshInstance3D:
	var it := MeshInstance3D.new()
	it.mesh = mesh()
	it.material_override = coat(wind, damp)
	if not shadow:
		it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if wind > 0.0:
		it.extra_cull_margin = wind * 2.0
	return it


## The finished thing, and after with_plain() both of them: what one sees from near and what from far away. How far that is
## is measured from the middle of their bounds, so both get the same ones and one of them is always there.
func shown_all(shadow := false) -> Array[MeshInstance3D]:
	var list: Array[MeshInstance3D] = []
	if is_empty():
		return list
	if near == null:
		list.append(shown(shadow))
		return list
	var a: MeshInstance3D = near.shown(shadow)
	var b: MeshInstance3D = afar.shown(shadow)
	a.custom_aabb = a.mesh.get_aabb().merge(b.mesh.get_aabb())
	b.custom_aabb = a.custom_aabb
	a.visibility_range_end = AFAR
	b.visibility_range_begin = AFAR
	list.append_array([a, b])
	return list


static func coat(wind := 0.0, damp := 0.0) -> ShaderMaterial:
	var key := [wind, damp]
	if not _coats.has(key):
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter(&"wind", wind)
		m.set_shader_parameter(&"damp", damp)
		_coats[key] = m
	return _coats[key]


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
	if _planed.is_empty():
		_plan_block()
	var inner := size * 0.5 - Vector3.ONE * soft
	var points := PackedVector3Array()
	var along := PackedVector2Array()
	# Which way the wood runs: along the longest side.
	var long := size.max_axis_index()
	var other := (long + 1) % 3
	var third := (long + 2) % 3
	var normals: PackedVector3Array = _planed[0]
	var ways: PackedVector3Array = _planed[1]
	for i in 24:
		var at := ways[i] * inner + normals[i] * soft
		points.append(at)
		along.append(Vector2(at[long], at[other] + at[third] * 1.3))
	var corners: PackedInt32Array = _planed[2]
	_shapes[key] = [points, normals, along, corners, null, _plain_block.bind(size, soft)]
	return _shapes[key]


## What all blocks have in common: the normals, the way to each corner, and the triangles.
static func _plan_block() -> void:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var ways := PackedVector3Array()
	var corners := PackedInt32Array()
	for c in 8:
		var way := Vector3(1.0 if c & 1 else -1.0, 1.0 if c & 2 else -1.0, 1.0 if c & 4 else -1.0)
		for axis in 3:
			var n := Vector3.ZERO
			n[axis] = way[axis]
			points.append(way * 0.9 + n * 0.1)
			normals.append(n)
			ways.append(way)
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
	_planed = [normals, ways, corners]


## A beam, a board, a rail: along `line` (points), `wide` metres to the sides and `thick` metres
## through, with its edges planed off. `up` is the way its broad side faces. `wide` and `thick`
## may be lists with one number for each point. `ends`: 0 for no lids, 1 for both. A line that ends
## where it began makes a ring. Without `back` the side away from `up` is left out (it is on a wall).
static func bar(line: Array, wide: Variant, thick: Variant, up := Vector3.UP, soft := 0.015, ends := 1, back := true) -> Array:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var along := PackedVector2Array()
	var count := line.size()
	var run := 0.0
	# A line that ends where it began is a ring.
	var ring := count > 3 and (line[0] as Vector3).is_equal_approx(line[-1])
	for i in count:
		var at: Vector3 = line[i]
		var next := mini(i + 1, count - 1)
		var last := maxi(i - 1, 0)
		if ring and (i == 0 or i == count - 1):
			next = 1
			last = count - 2
		var way := ((line[next] as Vector3) - (line[last] as Vector3)).normalized()
		var x := way.cross(up).normalized()
		var turn := Basis(x, x.cross(way), way)
		var w: float = (wide[i] if wide is Array else wide) * 0.5
		var t: float = (thick[i] if thick is Array else thick) * 0.5
		if i > 0:
			run += at.distance_to(line[i - 1])
		var cut := _section(w, t, minf(soft, minf(w, t) * 0.6))
		points.append_array(Transform3D(turn, at) * (cut[0] as PackedVector3Array))
		normals.append_array(Transform3D(turn, Vector3.ZERO) * EIGHT)
		along.append_array(Transform2D(0.0, Vector2(run, 0.0)) * (cut[1] as PackedVector2Array))
	if ends > 0:
		for end in 2:
			var i := 0 if end == 0 else count - 1
			var at: Vector3 = line[i]
			var way := ((line[1] as Vector3) - at if end == 0 else at - (line[count - 2] as Vector3)).normalized()
			var x := way.cross(up).normalized()
			var w: float = (wide[i] if wide is Array else wide) * 0.5
			var t: float = (thick[i] if thick is Array else thick) * 0.5
			var s := minf(soft, minf(w, t) * 0.6)
			var out := -way if end == 0 else way
			var cut := _section(w - s, t - s, s)
			points.append_array(Transform3D(Basis(x, x.cross(way), way), at + out * s) * (cut[0] as PackedVector3Array))
			var same := PackedVector3Array()
			same.resize(8)
			same.fill(out)
			normals.append_array(same)
			along.append_array(cut[2])
	var made := [points, normals, along, _weave_bar(count, ends > 0, back, soft <= 0.0005)]
	return made if soft <= 0.0005 else sister(made, _plain_bar.bind(soft, line, wide, thick, up, ends, back))


## The normals of the eight points of a bar's section (_section).
const EIGHT: PackedVector3Array = [Vector3.UP, Vector3.RIGHT, Vector3.RIGHT, Vector3.DOWN, Vector3.DOWN, Vector3.LEFT, Vector3.LEFT, Vector3.UP]


## Eight points round the middle of a bar, `w` and `t` from it: two on each face, with the edges between them cut off by
## `s`; how far each is across the wood, and the same for its end.
static func _section(w: float, t: float, s: float) -> Array:
	var key := Vector3(w, t, s)
	var made: Variant = _rings.get(key)
	if made != null:
		return made
	var points := PackedVector3Array([Vector3(w - s, t, 0.0), Vector3(w, t - s, 0.0), Vector3(w, s - t, 0.0), Vector3(w - s, -t, 0.0), Vector3(s - w, -t, 0.0), Vector3(-w, s - t, 0.0), Vector3(-w, t - s, 0.0), Vector3(s - w, t, 0.0)])
	var across := PackedVector2Array()
	var end := PackedVector2Array()
	for p in points:
		across.append(Vector2(0.0, p.x + p.y * 0.7))
		end.append(Vector2(p.x * 0.3, p.y))
	_rings[key] = [points, across, end]
	return _rings[key]


## The triangles between the rings of eight points of a bar. Without `back` those that lie on the wall are left out, its
## two edges there too; a `sharp` one has no edges that are planed off.
static func _weave_bar(count: int, ends: bool, back: bool, sharp := false) -> PackedInt32Array:
	var key := Vector3i(count, 1 if ends else 0, (1 if back else 0) + (2 if sharp else 0))
	if _weaves.has(key):
		return _weaves[key]
	var corners := PackedInt32Array()
	for i in count - 1:
		for k in 8:
			if k in [2, 3, 4] and not back or sharp and k % 2 == 0:
				continue
			var a := i * 8 + k
			var b := i * 8 + (k + 1) % 8
			corners.append_array([a, a + 8, b, b, a + 8, b + 8])
	for end in (2 if ends else 0):
		var i := 0 if end == 0 else count - 1
		var first := (count + end) * 8
		if sharp:
			corners.append_array([first, first + 2, first + 4, first, first + 4, first + 6] if end == 0 else [first, first + 4, first + 2, first, first + 6, first + 4])
			continue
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
	_weaves[key] = corners
	return corners


## Something turned on a lathe: `profile` is a list of Vector2(radius, height) from the bottom up.
## The same point twice makes a sharp edge there.
static func lathe(profile: Array, sides := 12) -> Array:
	var key := ["lathe", profile, sides]
	if _shapes.has(key):
		return _shapes[key]
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var along := PackedVector2Array()
	var count := profile.size()
	if not _rings.has(sides):
		var circle := PackedVector3Array()
		var around := PackedVector2Array()
		for i in sides + 1:
			var a := i * TAU / sides
			circle.append(Vector3(sin(a), 0.0, cos(a)))
			around.append(Vector2(0.0, a))
		_rings[sides] = [circle, around]
	var circle: PackedVector3Array = _rings[sides][0]
	var around: PackedVector2Array = _rings[sides][1]
	# Which rings have triangles below and above them: two bits for each pair of rings.
	var weave := 0
	for j in count:
		var p: Vector2 = profile[j]
		var before: Vector2 = profile[maxi(j - 1, 0)]
		var after: Vector2 = profile[mini(j + 1, count - 1)]
		var way := Vector2.ZERO
		var first := p.is_equal_approx(before)
		var last := p.is_equal_approx(after)
		if first and j > 0:
			way = after - p
		elif last and j < count - 1:
			way = p - before
		else:
			if not first:
				way += (p - before).normalized()
			if not last:
				way += (after - p).normalized()
		var out := Vector2(way.y, -way.x).normalized()
		points.append_array(Transform3D(Basis.from_scale(Vector3(p.x, 1.0, p.x)), Vector3(0.0, p.y, 0.0)) * circle)
		normals.append_array(Transform3D(Basis.from_scale(Vector3(out.x, 1.0, out.x)), Vector3(0.0, out.y, 0.0)) * circle)
		along.append_array(Transform2D(Vector2.RIGHT, Vector2(0.0, maxf(p.x, 0.02)), Vector2(p.y, 0.0)) * around)
		if j < count - 1 and not last:
			weave |= ((1 if p.x > 0.0001 else 0) | (2 if after.x > 0.0001 else 0)) << (j * 2)
	_shapes[key] = [points, normals, along, _weave_lathe(count, sides, weave)]
	if sides > 5:
		sister(_shapes[key], _plain_lathe.bind(profile, sides))
	return _shapes[key]


static func _weave_lathe(count: int, sides: int, weave: int) -> PackedInt32Array:
	var key := Vector4i(count, sides, weave & 0x3fffffff, weave >> 30)
	if count < 30 and _weaves.has(key):
		return _weaves[key]
	var corners := PackedInt32Array()
	for j in count - 1:
		var which := (weave >> (j * 2)) & 3
		if which == 0:
			continue
		for i in sides:
			var a := j * (sides + 1) + i
			var c := a + sides + 1
			if which & 1:
				corners.append(a)
				corners.append(c)
				corners.append(a + 1)
			if which & 2:
				corners.append(a + 1)
				corners.append(c)
				corners.append(c + 1)
	_weaves[key] = corners
	return corners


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
	_shapes[key] = [points, normals, along, corners, null, _plain_ball.bind(radius, sides, rows)]
	return _shapes[key]


## The upper part of a ball, for things of which only the top is to be seen (fruit in a heap, buttons).
## `down`: how far round it goes on the way down, in degrees (90 is half a ball).
static func cap(radius: float, sides := 7, rows := 2, down := 118.0) -> Array:
	var profile := []
	for j in rows + 1:
		var v := deg_to_rad(down) * (1.0 - float(j) / rows)
		profile.append(Vector2(sin(v), cos(v)) * radius)
	profile[rows] = Vector2(0.0, radius)
	return lathe(profile, sides)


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
	var ring_key := -sides
	if not _rings.has(ring_key):
		var ring := PackedVector3Array()
		var round_it := PackedVector2Array()
		for k in sides:
			var a := k * TAU / sides
			ring.append(Vector3(cos(a), sin(a), 0.0))
			round_it.append(Vector2(0.0, a * 0.03))
		_rings[ring_key] = [ring, round_it]
	var circle: PackedVector3Array = _rings[ring_key][0]
	var around: PackedVector2Array = _rings[ring_key][1]
	var side := Vector3.ZERO
	var run := 0.0
	var rows := at.size()
	for i in rows:
		var way := (at[mini(i + 1, rows - 1)] - at[maxi(i - 1, 0)]).normalized()
		if side == Vector3.ZERO:
			side = way.cross(Vector3.BACK if absf(way.z) < 0.9 else Vector3.RIGHT)
		side = (side - way * side.dot(way)).normalized()
		if i > 0:
			run += at[i].distance_to(at[i - 1])
		var out := Transform3D(Basis(side, way.cross(side), way), Vector3.ZERO) * circle
		normals.append_array(out)
		points.append_array(Transform3D(Basis.from_scale(Vector3.ONE * wide[i]), at[i]) * out)
		along.append_array(Transform2D(0.0, Vector2(run, 0.0)) * around)
	for end in 2:
		var i := 0 if end == 0 else rows - 1
		var way := (at[1] - at[0]).normalized() * -1.0 if end == 0 else (at[rows - 1] - at[rows - 2]).normalized()
		points.append(at[i] + way * wide[i] * 0.6)
		normals.append(way)
		along.append(Vector2.ZERO)
	var key := Vector2i(rows, sides)
	if not _weaves.has(key):
		var corners := PackedInt32Array()
		for i in rows - 1:
			for k in sides:
				var a := i * sides + k
				var b := i * sides + (k + 1) % sides
				corners.append_array([a, a + sides, b, b, a + sides, b + sides])
		for end in 2:
			var hub := rows * sides + end
			var i := 0 if end == 0 else rows - 1
			for k in sides:
				var a := i * sides + k
				var b := i * sides + (k + 1) % sides
				corners.append_array([hub, a, b] if end == 0 else [hub, b, a])
		_weaves[key] = corners
	var made := [points, normals, along, _weaves[key]]
	return made if sides < 4 else sister(made, _plain_tube.bind(line, thick, sides, per))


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


## A board sawn along `outline` (Vector2 corners, going round it), `thick` metres thick, its
## edges planed off by `soft`: a heart, a fish, a paw. It lies in the XY plane round z = 0,
## with its face toward -Z.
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
	for t in range(0, faces.size(), 3):
		var a := faces[t]
		var b := faces[t + 1]
		var c := faces[t + 2]
		if (inner[b] - inner[a]).cross(inner[c] - inner[a]) < 0.0:
			var swap := b
			b = c
			c = swap
		corners.append_array([a, b, c])  # the front, seen from -Z
		corners.append_array([3 * count + a, 3 * count + c, 3 * count + b])
	_shapes[key] = [points, normals, along, corners, null, _plain_plate.bind(outline, thick)]
	return _shapes[key]


## The same for thin things on a wall or a board, whose back is never seen: a face `thick` metres
## in front of z = 0 (toward -Z), its edges sloping back to the wall. Costs a third of a plate.
static func relief(outline: Array, thick: float, slope := 0.01) -> Array:
	var key := ["relief", outline, thick, slope]
	if _shapes.has(key):
		return _shapes[key]
	var rim := PackedVector2Array(outline)
	if Geometry2D.is_polygon_clockwise(rim):
		rim.reverse()
	var count := rim.size()
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var along := PackedVector2Array()
	var corners := PackedInt32Array()
	var inner := PackedVector2Array()
	for i in count:
		var a := (rim[i] - rim[posmod(i - 1, count)]).normalized()
		var b := (rim[(i + 1) % count] - rim[i]).normalized()
		var inward := (a.orthogonal() + b.orthogonal()) * -0.5
		inner.append(rim[i] + inward * slope / maxf(0.4, inward.length_squared()))
	for ring in 3:
		for i in count:
			var way := (rim[(i + 1) % count] - rim[posmod(i - 1, count)]).normalized()
			var p := rim[i] if ring == 2 else inner[i]
			points.append(Vector3(p.x, p.y, 0.0 if ring == 2 else -thick))
			normals.append(Vector3.FORWARD if ring == 0 else Vector3(way.y, -way.x, -0.35).normalized())
			along.append(p)
	for i in count:
		var a := count + i
		var b := count + (i + 1) % count
		corners.append_array([a, a + count, b, b, a + count, b + count])
	var faces := Geometry2D.triangulate_polygon(inner)
	for t in range(0, faces.size(), 3):
		if (inner[faces[t + 1]] - inner[faces[t]]).cross(inner[faces[t + 2]] - inner[faces[t]]) < 0.0:
			corners.append_array([faces[t], faces[t + 2], faces[t + 1]])
		else:
			corners.append_array([faces[t], faces[t + 1], faces[t + 2]])
	_shapes[key] = [points, normals, along, corners, null, _plain_plate.bind(outline, thick, false)]
	return _shapes[key]


## A round disc lying in the XY plane, for plate(): `bumps` waves of `deep` metres round its edge.
static func round_edge(radius: float, sides := 16, bumps := 0, deep := 0.0) -> Array:
	var outline := []
	for i in sides:
		var a := i * TAU / sides
		var r := radius + (deep * cos(a * bumps) if bumps > 0 else 0.0)
		outline.append(Vector2(sin(a) * r, cos(a) * r))
	return outline


## Raised letters, `high` metres from the bottom to the top of a capital letter and `deep` metres
## thick. The middle of the word is at 0, its back on z = 0 and its face toward -Z.
static func letters(text: String, high: float, deep := 0.05) -> Array:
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
	# It faces +Z round z = 0: turned round so that it is read from the front.
	var turn := Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.0, -deep * 0.5))
	var along := PackedVector2Array()
	along.resize(points.size())
	_shapes[key] = [turn * points, Transform3D(turn.basis, Vector3.ZERO) * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array), along, arrays[Mesh.ARRAY_INDEX]]
	return sister(_shapes[key], _plain_front.bind(_shapes[key]))


## The shape of any mesh, fetched only once. Balls, boxes and cylinders are made here, which
## is much quicker than asking the graphics card for them.
static func shape_of(of: Mesh) -> Array:
	if _shapes.has(of):
		return _shapes[of]
	var shape := []
	if of is SphereMesh and is_equal_approx(of.height, of.radius * 2.0):
		shape = ball(of.radius, of.radial_segments, of.rings + 1)
	elif of is BoxMesh:
		shape = _box((of as BoxMesh).size)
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
		shape = [points, arrays[Mesh.ARRAY_NORMAL], along, arrays[Mesh.ARRAY_INDEX]]
		if of.has_meta("paints") or arrays[Mesh.ARRAY_CUSTOM0] is PackedFloat32Array and arrays[Mesh.ARRAY_COLOR] is PackedColorArray:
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


static func _box(size: Vector3) -> Array:
	var key := ["box", size]
	if _shapes.has(key):
		return _shapes[key]
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var along := PackedVector2Array()
	var corners := PackedInt32Array()
	var long := size.max_axis_index()
	for axis in 3:
		for s: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = s
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = 0.5
			var v := Vector3.ZERO
			v[(axis + 2) % 3] = 0.5
			var first := points.size()
			for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var at := (n * 0.5 + u * k.x + v * k.y) * size
				points.append(at)
				normals.append(n)
				along.append(Vector2(at[long], at[(long + 1) % 3] + at[(long + 2) % 3] * 1.3))
			_quad(points, normals, corners, first, first + 1, first + 2, first + 3)
	_shapes[key] = [points, normals, along, corners]
	return _shapes[key]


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
