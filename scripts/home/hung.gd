extends MeshInstance3D
## Any number of garments melted into ONE shape that is drawn in one go: a whole rail of clothes, a
## shelf of hats, a dress form with everything on it. They keep their own patterns and colours, and
## what hangs from a hook sways when she walks past.
##
##     var rail := Hung.new()
##     rail.add(Outfit.piece("shirt_stripes"), at)                      any garment as outfit.gd gives it
##     rail.add(piece, at, Vector3(0, 1.5, 0))                          ...it swings from this place
##     rail.add_shape(Paint.ball(0.02), at, Pal.WOOD, hook)             a shape made with paint.gd
##     rail.finish()
##
## Every garment is a row in a small picture (`rows` in the shader) with its colours, its pattern
## and its hook; every point knows its row. The shader is made from the hero's own cloth
## (shaders/hero_worn.gdshader): where that has settings, this one looks them up in the row. So a
## new pattern there works here at once.

const Pal := preload("res://scripts/pal.gd")
const Clay := preload("res://scripts/clay.gd")
const HeroBody := preload("res://scripts/hero_body.gd")

## How many numbers (of four) there are in a row.
const COLUMNS := 24

static var _shader: Shader
static var _known := {}  # mesh -> what it is made of

## How many triangles there are in it.
var triangles := 0

var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _first := PackedColorArray()
var _second := PackedFloat32Array()
var _place := PackedVector2Array()
var _more := PackedVector2Array()
var _corners := PackedInt32Array()
var _rows: Array[PackedColorArray] = []
var _row_of := {}


## A garment (or anything else made with Clay, Build and Mat) at `at`, both measured in this node. The
## node is done away with. `hook`: it swings from there.
func add(piece: Node3D, at := Transform3D.IDENTITY, hook := Vector3.INF, coarse := false) -> void:
	_row_of.clear()  # each garment has rows of its own: they swing one by one
	_add(piece, at * piece.transform, hook, coarse)
	piece.free()


func _add(node: Node, at: Transform3D, hook: Vector3, coarse: bool) -> void:
	var it := node as MeshInstance3D
	if it != null and it.mesh != null and it.visible:
		var material: Material = it.material_override
		if material == null:
			material = it.mesh.surface_get_material(0)
		var row := _row(material, hook)
		if row >= 0:
			_melt(it.mesh, at, row, material, coarse)
		else:
			# Something that shines in a way of its own (a string of lights): it stays as it is.
			var own := MeshInstance3D.new()
			own.mesh = it.mesh
			own.material_override = material
			own.transform = at
			own.cast_shadow = SHADOW_CASTING_SETTING_OFF
			own.layers = layers
			add_child(own)
	for child in node.get_children():
		if child is Node3D and (child as Node3D).visible:
			_add(child, at * (child as Node3D).transform, hook, coarse)


## A shape made with paint.gd, in a pair of colours (or a single one, which shines).
func add_shape(shape: Array, at: Transform3D, colors: Array, hook := Vector3.INF) -> void:
	var key := [colors, hook]
	if not _row_of.has(key):
		var row := _new_row(hook)
		row[0] = colors[0]
		row[8] = colors[1] if colors.size() > 1 else colors[0]
		row[23] = Color(0.0, 1.0, 0.0, 1.0 if colors.size() == 1 else 0.0)
		_rows.append(row)
		_row_of[key] = _rows.size() - 1
	_put(shape[0], shape[1], shape[3], at, _row_of[key], {})


## Everything is there: the shape is made, and can be seen.
func finish() -> void:
	if _points.is_empty():
		mesh = null
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _first
	arrays[Mesh.ARRAY_CUSTOM0] = _second
	arrays[Mesh.ARRAY_TEX_UV] = _place
	arrays[Mesh.ARRAY_TEX_UV2] = _more
	arrays[Mesh.ARRAY_INDEX] = _corners
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	# (It swings: a little more room, so that it is not left out when it is at the edge of the picture.)
	made.custom_aabb = made.get_aabb().grow(0.1)
	mesh = made
	var numbers := PackedColorArray()
	for row in _rows:
		numbers.append_array(row)
	var picture := Image.create_from_data(COLUMNS, _rows.size(), false, Image.FORMAT_RGBAF, numbers.to_byte_array())
	var m := ShaderMaterial.new()
	m.shader = _cloth()
	m.set_shader_parameter(&"rows", ImageTexture.create_from_image(picture))
	material_override = m
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	triangles = _corners.size() / 3
	for list: Variant in [_points, _normals, _first, _second, _place, _more, _corners, _rows]:
		list.clear()


## She walks past at `her` (measured in this node), as fast as `much` (0 to 1) tells: what hangs near her sways.
func passed(her: Vector3, much: float) -> void:
	if material_override != null:
		(material_override as ShaderMaterial).set_shader_parameter(&"passing", Color(her.x, her.y, her.z, much))


# ------------------------------------------------------------ inside

func _new_row(hook: Vector3) -> PackedColorArray:
	var row := PackedColorArray()
	row.resize(COLUMNS)
	row.fill(Color(0.0, 0.0, 0.0, 0.0))
	row[21] = Color(0.0, 0.0, 0.0, 9.0)
	row[22] = Color(hook.x, hook.y, hook.z, 1.0) if hook.is_finite() else Color(0.0, 0.0, 0.0, 0.0)
	return row


## The row of a material, or -1 if it is of a kind that cannot be melted.
func _row(material: Material, hook: Vector3) -> int:
	if _row_of.has(material):
		return _row_of[material]
	var row := _new_row(hook)
	if material is StandardMaterial3D:
		row[0] = (material as StandardMaterial3D).albedo_color
		row[8] = row[0]
		row[23] = Color(0.0, 1.0, 0.0, 1.0)
	elif material is ShaderMaterial and material.get_shader_parameter(&"lit_colors") != null:
		var lit: PackedColorArray = material.get_shader_parameter(&"lit_colors")
		var shade: PackedColorArray = material.get_shader_parameter(&"shade_colors")
		for k in mini(8, lit.size()):
			row[k] = lit[k]
			row[8 + k] = shade[k]
		var asked := func(what: StringName, otherwise: Variant) -> Variant:
			var value: Variant = material.get_shader_parameter(what)
			return otherwise if value == null else value
		for words: Array in [[16, &"print_lit", &"pattern", 0], [17, &"print_shade", &"motif", 1], [18, &"more_lit", &"pattern_size", 0.04], [19, &"more_shade", &"hem_wide", 0.12]]:
			var c: Color = asked.call(words[1], Color.WHITE)
			c.a = float(asked.call(words[2], words[3]))
			row[words[0]] = c
		var at: Vector2 = asked.call(&"print_at", Vector2(0.0, 0.525))
		row[20] = Color(at.x, at.y, float(asked.call(&"stuffed", 0.0)), float(asked.call(&"tuck", 0.012)))
		var covered: Variant = asked.call(&"covered", Vector4(0.0, 0.0, 0.0, 9.0))
		row[21] = Color(covered.x, covered.y, covered.z, covered.w)
		var hero: bool = material.shader == HeroBody.WORN or material.shader == HeroBody.HAIR
		row[23] = Color(float(asked.call(&"line_dark", 0.45)) if hero else 0.0, float(asked.call(&"line_from", 0.24)), 0.0, 0.0)
	elif material is ShaderMaterial and typeof(material.get_shader_parameter(&"lit_color")) == TYPE_COLOR and material.get_shader_parameter(&"shade_color") != null:
		row[0] = material.get_shader_parameter(&"lit_color")
		row[8] = material.get_shader_parameter(&"shade_color")
		row[23] = Color(0.0, 1.0, 0.0, 0.0)
	else:
		_row_of[material] = -1
		return -1
	_rows.append(row)
	_row_of[material] = _rows.size() - 1
	return _rows.size() - 1


func _melt(of: Mesh, at: Transform3D, row: int, material: Material, coarse: bool) -> void:
	if not _known.has(of):
		_known[of] = _take(of)
	var it: Dictionary = _known[of]
	var plain: bool = material is StandardMaterial3D or material.get_shader_parameter(&"lit_colors") == null
	_put(it["points"], it["normals"], it["coarse"] if coarse else it["corners"], at, row, {} if plain else it)


## The corners of a mesh. One without a list of them has its points in order, three for each triangle.
static func corners_of(arrays: Array) -> PackedInt32Array:
	if arrays[Mesh.ARRAY_INDEX] != null:
		return arrays[Mesh.ARRAY_INDEX]
	return PackedInt32Array(range((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))


static func _take(of: Mesh) -> Dictionary:
	var arrays: Array = of.get_mesh_arrays() if of is PrimitiveMesh else of.surface_get_arrays(0)
	var it := {"points": arrays[Mesh.ARRAY_VERTEX], "normals": arrays[Mesh.ARRAY_NORMAL], "corners": corners_of(arrays)}
	it["coarse"] = _coarser(of, it["corners"])
	if arrays[Mesh.ARRAY_COLOR] != null and arrays[Mesh.ARRAY_CUSTOM0] is PackedFloat32Array:
		it["first"] = arrays[Mesh.ARRAY_COLOR]
		it["second"] = arrays[Mesh.ARRAY_CUSTOM0]
		if arrays[Mesh.ARRAY_TEX_UV2] != null:
			it["place"] = arrays[Mesh.ARRAY_TEX_UV]
			it["more"] = arrays[Mesh.ARRAY_TEX_UV2]
	return it


## The corners of the coarser skin a sculpted model has for far away: a rail is never seen from very near.
static func _coarser(of: Mesh, corners: PackedInt32Array) -> PackedInt32Array:
	var from: Mesh = of
	for key: Array in HeroBody._still:
		if HeroBody._still[key] == of:
			from = Clay.mesh(key[0])
			break
	if from is PrimitiveMesh or from.get_surface_count() == 0:
		return corners
	var told := RenderingServer.mesh_get_surface(from.get_rid(), 0)
	var best := corners
	for lod: Dictionary in told.get("lods", []):
		var bytes: PackedByteArray = lod["index_data"]
		var less := PackedInt32Array()
		if int(told["vertex_count"]) > 65535:
			less = bytes.to_int32_array()
		else:
			less.resize(bytes.size() / 2)
			for i in less.size():
				less[i] = bytes.decode_u16(i * 2)
		if less.size() < best.size() and less.size() >= corners.size() * 0.42:
			best = less
	return best


func _put(points: PackedVector3Array, normals: PackedVector3Array, corners: PackedInt32Array, at: Transform3D, row: int, it: Dictionary) -> void:
	var from := _points.size()
	var count := points.size()
	_points.append_array(at * points)
	var turn := at.basis
	var scl := turn.get_scale()
	if absf(scl.x - scl.y) > 0.001 or absf(scl.x - scl.z) > 0.001:
		turn = turn.inverse().transposed()
	_normals.append_array(Transform3D(turn, Vector3.ZERO) * normals)
	if it.has("first"):
		_first.append_array(it["first"])
		_second.append_array(it["second"])
	else:
		var one := PackedColorArray()
		one.resize(count)
		one.fill(Color(1.0, 0.0, 0.0, 0.0))
		_first.append_array(one)
		_second.resize(_second.size() + count * 4)
	# Which part of the body it is on (0 to 3), and four more for each row.
	var numbered := Transform2D(Vector2.RIGHT, Vector2.DOWN, Vector2(0.0, row * 4.0 + 1.0))
	if it.has("place"):
		_place.append_array(it["place"])
		_more.append_array(numbered * (it["more"] as PackedVector2Array))
	else:
		var flat := PackedVector2Array()
		flat.resize(count)
		var deep := PackedVector2Array()
		deep.resize(count)
		for i in count:
			flat[i] = Vector2(points[i].x, points[i].y)
			deep[i] = Vector2(points[i].z, 0.0)
		_place.append_array(flat)
		_more.append_array(numbered * deep)
	var had := _corners.size()
	_corners.resize(had + corners.size())
	if at.basis.determinant() > 0.0:
		for i in corners.size():
			_corners[had + i] = from + corners[i]
	else:
		var last := corners.size() - 1
		for i in corners.size():
			_corners[had + i] = from + corners[last - i]


## The hero's cloth, with its settings taken from the row of each garment.
static func _cloth() -> Shader:
	if _shader != null:
		return _shader
	var code: String = HeroBody.WORN.code
	var look := RegEx.new()
	look.compile("(?m)^uniform\\s+\\w+\\s+(covered|tuck|plump|stuffed|falls|pattern|motif|pattern_size|print_lit|print_shade|more_lit|more_shade|print_at|hem_wide)\\b.*$")
	code = look.sub(code, "", true)
	code = code.replace("UV2.y", "v_part")
	code = code.replace("lit_colors[which].rgb", "row_color(which)").replace("shade_colors[which].rgb", "row_color(which + 8)")
	code = code.replace("groove(v_second.w)", "own_groove(v_second.w)")
	code = code.replace("shader_type spatial;", "shader_type spatial;\n#define HUNG")
	var begin := code.find("void vertex() {")
	code = code.substr(0, begin) + """
#include "res://shaders/home_wash_color.gdshaderinc"
uniform sampler2D rows : filter_nearest, repeat_disable, hint_default_black;
// Where she walks past (as the points of this shape are measured), and how fast.
uniform vec4 passing = vec4(0.0);
varying float v_part;
varying flat int v_row;

vec4 row_at(int k) {
	return texelFetch(rows, ivec2(k, v_row), 0);
}
vec3 row_color(int k) {
	return kept_color(row_at(k).rgb);
}
float own_groove(float depth) {
	vec4 how = row_at(23);
	float soft = max(fwidth(depth), 0.02);
	return smoothstep(how.y - soft, how.y + soft, depth) * how.x;
}
""" + code.substr(begin)
	code = code.replace("void vertex() {", """void vertex() {
	v_row = int(floor((UV2.y + 0.5) * 0.25));
	v_part = UV2.y - 1.0 - 4.0 * float(v_row);
	vec4 row_20 = row_at(20);
	vec4 covered = row_at(21);
	float tuck = row_20.w;
	float stuffed = row_20.z;
	float plump = 0.0;
	float falls = 0.0;""")
	var after := code.find("v_second = CUSTOM0;")
	code = code.substr(0, after) + """v_second = CUSTOM0;
	NORMAL = normalize(NORMAL);
	vec4 hook = row_at(22);
	if (hook.w > 0.5) {
		// It hangs: a breath of air always moves it, and she does when she brushes past.
		vec3 away = hook.xyz - passing.xyz;
		float near = exp(-dot(away.xz, away.xz) * 7.0) * passing.w;
		float own = hook.x * 5.3 + hook.z * 7.1;
		float turn = 0.035 * sin(TIME * 0.8 + own) + near * 0.42 * sin(TIME * 6.0 + own * 2.0);
		float lean = 0.012 * sin(TIME * 1.1 + own * 1.7) + near * 0.16 * sin(TIME * 5.1 + own);
		vec3 q = VERTEX - hook.xyz;
		float c = cos(turn);
		float s = sin(turn);
		q.xz = vec2(q.x * c + q.z * s, q.z * c - q.x * s);
		NORMAL.xz = vec2(NORMAL.x * c + NORMAL.z * s, NORMAL.z * c - NORMAL.x * s);
		q.xz += away.xz / max(length(away.xz), 0.05) * lean * -q.y;
		VERTEX = hook.xyz + q;
	}""" + code.substr(after + "v_second = CUSTOM0;".length())
	code = code.replace("void fragment() {", """void fragment() {
	vec4 row_16 = row_at(16);
	vec4 row_17 = row_at(17);
	vec4 row_18 = row_at(18);
	vec4 row_19 = row_at(19);
	int pattern = int(row_16.w + 0.5);
	int motif = int(row_17.w + 0.5);
	float pattern_size = max(row_18.w, 0.001);
	float hem_wide = row_19.w;
	vec4 print_lit = vec4(kept_color(row_16.rgb), 1.0);
	vec4 print_shade = vec4(kept_color(row_17.rgb), 1.0);
	vec4 more_lit = vec4(kept_color(row_18.rgb), 1.0);
	vec4 more_shade = vec4(kept_color(row_19.rgb), 1.0);
	vec2 print_at = row_at(20).xy;
	float glows = row_at(23).w;""")
	code = code.replace("EMISSION = cel_shade(shade);", "EMISSION = glows > 0.5 ? lit : cel_shade(shade);\n\tif (glows > 0.5) { v_lit = vec3(0.0); v_shade = vec3(0.0); }")
	_shader = Shader.new()
	_shader.code = code
	return _shader
