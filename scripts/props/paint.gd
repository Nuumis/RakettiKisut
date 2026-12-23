extends RefCounted
## The materials of the props kit, each made only once, and the shapes of its models as
## lists of points for those who sew many together (melt.gd, fence.gd, cloth.gd).

const Clay := preload("res://scripts/clay.gd")
const SHADER := preload("res://shaders/props.gdshader")

## How the paints five to eight are kept in a skin (see second()).
const FORMAT := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT

static var _made := {}
static var _shapes := {}


## The model's paints as [lit, shade] pairs, eight of them. `colors` gives others by name.
static func pairs(model: String, colors := {}) -> Array:
	var out := []
	for slot: Array in Clay.mesh(model).get_meta("paints"):
		out.append(colors.get(slot[0], [Color(String(slot[1])), Color(String(slot[2]))]))
	return out


## The material for a model in these colours.
static func of(model: String, colors := {}) -> ShaderMaterial:
	return with(pairs(model, colors), SHADER)


## A material with up to eight [lit, shade] pairs for one of the shaders of the kit; `more`
## are other settings of it.
static func with(paints: Array, shader: Shader, more := {}) -> ShaderMaterial:
	var lit := PackedColorArray()
	var shade := PackedColorArray()
	for pair: Array in paints:
		lit.append(pair[0])
		shade.append(pair[1])
	lit.resize(8)
	shade.resize(8)
	var key := [shader, lit, shade, more]
	if not _made.has(key):
		var m := ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter(&"lit_colors", lit)
		m.set_shader_parameter(&"shade_colors", shade)
		for word: String in more:
			m.set_shader_parameter(StringName(word), more[word])
		_made[key] = m
	return _made[key]


## A [lit, shade] pair for glass and paper with a light behind it: when it gets dark it
## shines by itself in its lit colour.
static func glass(lit: Color, shade: Color) -> Array:
	return [lit, Color(shade, 0.0)]


## The points, normals, paints and corners of a model. (Never change them: they are shared.)
static func shape(model: String) -> Array:
	if not _shapes.has(model):
		_shapes[model] = arrays(Clay.mesh(model))
	return _shapes[model]


## The arrays of a sculpted skin. Its paints five to eight are floats there, whatever they were in the file: of four bytes the
## browser's renderer reads only the first.
static func arrays(mesh: Mesh) -> Array:
	var all := mesh.surface_get_arrays(0)
	if all[Mesh.ARRAY_CUSTOM0] is PackedByteArray:
		var bytes: PackedByteArray = all[Mesh.ARRAY_CUSTOM0]
		var floats := PackedFloat32Array()
		floats.resize(bytes.size())
		for i in bytes.size():
			floats[i] = bytes[i] / 255.0
		all[Mesh.ARRAY_CUSTOM0] = floats
	return all
