extends RefCounted
## The painted skin of the animals that are sculpted with models/animal_clay.py:
## their coat, their eyes and the thin lines of their faces (shaders/beast.gdshader).
##
##   Fur.paint("fox", {"fur": [lit, shade]}, {"eyes": [lit, shade]})
##
## One material for each coat. What the face of one animal is doing at the moment is told
## to a copy of its own: material.duplicate(), and then the parameter `face`.

const Clay := preload("res://scripts/clay.gd")
const SHADER := preload("res://shaders/beast.gdshader")
const LINES := 40

static var _made := {}


## `look` may have: "eyes" and "ring" (colour pairs), "ring_wide" (in half eyes), "ink", "pupil" (Vector3: wide, high, how
## strong the upper lid is), "fuzz" (Vector2: how far the edges of the coat wave, how many waves in a metre), "folds", "plain" (true: without its spots).
static func paint(model: String, colors := {}, look := {}) -> ShaderMaterial:
	var key := "%s %s %s" % [model, colors, look]
	if _made.has(key):
		return _made[key]
	var mesh := Clay.mesh(model)
	var marks: Dictionary = mesh.get_meta("marks")
	var lit := PackedColorArray()
	var shade := PackedColorArray()
	for slot: Array in mesh.get_meta("paints"):
		var pair: Array = colors.get(slot[0], [Color(String(slot[1])), Color(String(slot[2]))])
		lit.append(pair[0])
		shade.append(pair[1])
	lit.resize(8)
	shade.resize(8)
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter(&"lit_colors", lit)
	m.set_shader_parameter(&"shade_colors", shade)
	if marks.has("eye"):
		var e: Array = marks["eye"]
		m.set_shader_parameter(&"eye_at", Vector4(e[0], e[1], e[2], e[3]))
		m.set_shader_parameter(&"eye_out", Vector4(e[4], e[5], e[6], e[7]))
		m.set_shader_parameter(&"eye_side", Vector4(e[8], e[9], e[10], e[11]))
		m.set_shader_parameter(&"eye_up", Vector3(e[12], e[13], e[14]))
	var count: Array = marks.get("line_count", [0.0, 0.0, -1.0])
	m.set_shader_parameter(&"lines", _list(marks.get("lines", []), model))
	m.set_shader_parameter(&"line_count", Vector3(count[0], count[1], count[2]))
	var dabs: Array = marks.get("dabs", [])
	m.set_shader_parameter(&"dabs", _list(dabs, model))
	m.set_shader_parameter(&"dab_count", 0.0 if look.get("plain", false) else dabs.size() / 8.0)
	for part: String in look:
		match part:
			"eyes":
				m.set_shader_parameter(&"iris_lit", look[part][0])
				m.set_shader_parameter(&"iris_shade", look[part][1])
			"ring":
				var pale: Color = look[part][0]
				pale.a = look.get("ring_wide", 0.35)
				m.set_shader_parameter(&"ring_lit", pale)
				m.set_shader_parameter(&"ring_shade", look[part][1])
			"ink", "pupil", "fuzz", "folds":
				m.set_shader_parameter(StringName(part), look[part])
	_made[key] = m
	return m


static func _list(from: Array, model: String) -> PackedVector4Array:
	var list := PackedVector4Array()
	for i in mini(from.size() / 4, LINES):
		list.append(Vector4(from[i * 4], from[i * 4 + 1], from[i * 4 + 2], from[i * 4 + 3]))
	if from.size() / 4 > LINES:
		push_warning("%s has too many ink lines or dabs" % model)
	list.resize(LINES)
	return list


## A skeleton that wears its skin (a child called "Skin"), with a face of its own.
static func body(model: String, colors := {}, look := {}) -> Skeleton3D:
	var bones := Clay.body(model)
	(bones.get_node("Skin") as MeshInstance3D).material_override = paint(model, colors, look).duplicate()
	return bones
