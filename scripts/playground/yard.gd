extends RefCounted
## Many models of the playground's carpentry (timber.gd) melted into one shape, which
## is one draw however many they are: a fence, its gate, the benches, the still parts
## of the toys.
##
##   var yard := Yard.new()
##   yard.put("playground_bench", Transform3D(...))
##   yard.words("LEIKKIPUISTO", 0.3, "white", func(x: float) -> Transform3D: ...)
##   parent.add_child(yard.finish())

const Timber := preload("res://scripts/playground/timber.gd")

static var _arrays := {}

## All of it as it was melted together beforehand (ground.gd, YARD): then there is nothing to do here.
var ready_made: ArrayMesh

var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _more := PackedFloat32Array()
var _corners := PackedInt32Array()


func put(model: String, at: Transform3D) -> void:
	if ready_made != null:
		return
	if not _arrays.has(model):
		_arrays[model] = Timber.mesh(model).surface_get_arrays(0)
	var from: Array = _arrays[model]
	_add(from, at)
	_colors.append_array(from[Mesh.ARRAY_COLOR])
	_more.append_array(from[Mesh.ARRAY_CUSTOM0])


func _add(from: Array, at: Transform3D) -> void:
	var first := _points.size()
	_points.append_array(at * (from[Mesh.ARRAY_VERTEX] as PackedVector3Array))
	_normals.append_array(Transform3D(at.basis.orthonormalized(), Vector3.ZERO) * (from[Mesh.ARRAY_NORMAL] as PackedVector3Array))
	var corners: PackedInt32Array = from[Mesh.ARRAY_INDEX]
	var turned := at.basis.determinant() < 0.0
	for i in range(0, corners.size(), 3):
		_corners.append(first + corners[i])
		_corners.append(first + corners[i + (2 if turned else 1)])
		_corners.append(first + corners[i + (1 if turned else 2)])


## Letters sawn out of wood, `high` metres high. `place` gives the frame of a letter whose middle is `x`
## metres to the right of the middle of the text; its +Z looks at the reader.
func words(text: String, high: float, paint: String, place: Callable, thick := 0.03, gap := 1.0) -> void:
	if ready_made != null:
		return
	var font: Font = load("res://fonts/BubblegumSans-Regular.ttf")
	var size := 64
	var long := 0.0
	var wide := PackedFloat32Array()
	for letter in text:
		wide.append(font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x / size * high * 1.38 * gap)
		long += wide[-1]
	var number := Timber.number(paint)
	var x := -long * 0.5
	for k in text.length():
		var at := x + wide[k] * 0.5
		x += wide[k]
		if text[k] == " ":
			continue
		var shape := TextMesh.new()
		shape.font = font
		shape.font_size = size
		shape.pixel_size = high * 1.38 / size
		shape.depth = thick
		shape.curve_step = 5.0
		shape.text = text[k]
		var from := shape.surface_get_arrays(0)
		_add(from, place.call(at))
		var many: int = (from[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var color := Color(number / 255.0, 0.0, (17.0 + k * 23.0) / 255.0, 1.0)
		for i in many:
			_colors.append(color)
			_more.append_array([0.3, 0.5, 0.0, 0.0])


func melted(coarser := false) -> ArrayMesh:
	if ready_made != null:
		return ready_made
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_CUSTOM0] = _more
	arrays[Mesh.ARRAY_INDEX] = _corners
	var whole := ArrayMesh.new()
	# (kyla: with coarser copies for far away, when it is baked: from the square one sees only the tops of it.)
	var lower := {}
	if coarser:
		var plain := []
		plain.resize(Mesh.ARRAY_MAX)
		for part in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_INDEX]:
			plain[part] = arrays[part]
		var importer := ImporterMesh.new()
		importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, plain)
		importer.generate_lods(60.0, 25.0, [])
		for k in importer.get_surface_lod_count(0):
			var few := importer.get_surface_lod_indices(0, k)
			print("  coarser yard: ", few.size() / 3, " of ", _corners.size() / 3, ", off by ", importer.get_surface_lod_size(0, k))
			if few.size() > _corners.size() * 0.12:
				lower[importer.get_surface_lod_size(0, k)] = few
	whole.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lower, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return whole


func finish() -> MeshInstance3D:
	var shape := MeshInstance3D.new()
	shape.name = "PlaygroundYard"
	shape.mesh = melted()
	shape.material_override = Timber.paint()
	shape.lod_bias = 0.45  # (kyla: the coarser copy already from the square)
	return shape


## A shape for the sun alone: only the places of the points, and only `part` of the triangles. `whole` is a list of
## [mesh, where, part]. (Only for bake() in playground.gd: slow, and the game itself cannot do it.)
static func shadow_of(whole: Array) -> ArrayMesh:
	var points := PackedVector3Array()
	var corners := PackedInt32Array()
	for one: Array in whole:
		var from: Array = (one[0] as ArrayMesh).surface_get_arrays(0)
		var at: Transform3D = one[1]
		# Points in the same place become one: then the shape is closed and can be made simpler.
		var known := {}
		var spots := PackedVector3Array()
		var number := PackedInt32Array()
		for p: Vector3 in from[Mesh.ARRAY_VERTEX]:
			var key := Vector3i((p * 1000.0).round())
			if not known.has(key):
				known[key] = spots.size()
				spots.append(p)
			number.append(known[key])
		var all := PackedInt32Array()
		var given: PackedInt32Array = from[Mesh.ARRAY_INDEX]
		for i in range(0, given.size(), 3):
			var a := number[given[i]]
			var b := number[given[i + 1]]
			var c := number[given[i + 2]]
			if a != b and b != c and c != a:
				all.append_array([a, b, c])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = spots
		arrays[Mesh.ARRAY_INDEX] = all
		var importer := ImporterMesh.new()
		importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
		importer.generate_lods(180.0, 180.0, [])
		var best := all
		for k in importer.get_surface_lod_count(0):
			var few := importer.get_surface_lod_indices(0, k)
			print("  simpler: ", few.size() / 3, " of ", all.size() / 3, ", off by ", importer.get_surface_lod_size(0, k))
			if few.size() >= all.size() * float(one[2]) * 0.75:
				best = few
		var kept := {}
		for i in best:
			if not kept.has(i):
				kept[i] = points.size()
				points.append(at * spots[i])
			corners.append(kept[i])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_INDEX] = corners
	var shape := ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return shape
