extends RefCounted
## Makes the two-tone materials and remembers them, so each colour pair is
## only created once however many things use it.

const CEL_SHADER := preload("res://shaders/cel.gdshader")

static var _cel := {}
static var _glow := {}


## A two-tone material. `tinted` false means it ignores the day/night colouring
## (for things far away in the sky).
static func cel(lit: Color, shade: Color, tinted := true) -> ShaderMaterial:
	var key := lit.to_html() + shade.to_html() + ("t" if tinted else "s")
	if _cel.has(key):
		return _cel[key]
	var m := ShaderMaterial.new()
	m.shader = CEL_SHADER
	m.set_shader_parameter("lit_color", lit)
	m.set_shader_parameter("shade_color", shade)
	m.set_shader_parameter("tint_amount", 1.0 if tinted else 0.0)
	_cel[key] = m
	return m


## Same, from one of the [lit, shade] pairs in pal.gd.
static func pair(colors: Array, tinted := true) -> ShaderMaterial:
	return cel(colors[0], colors[1], tinted)


## One flat colour that ignores light and night: lantern glow, eye shine, fishing line.
static func glow(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if _glow.has(key):
		return _glow[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	_glow[key] = m
	return m
