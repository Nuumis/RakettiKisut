extends RefCounted
## What the carpenter has made for the playground (models/playground.py, with
## models/timber.py): boards, turned posts, ropes, brass. All of these models share
## one material, so any number of them can be melted into one shape:
##
##   Timber.still(parent, "playground_bench", at)         one of them, a draw of its own
##   var yard := Yard.new()                               many of them, one draw together (yard.gd)
##   yard.put("playground_bench", Transform3D(...))
##   parent.add_child(yard.finish())
##
## To look at them: gd.sh studio leikkipuisto NAME --make=res://scripts/playground/timber.gd:sample --with=playground_bench

const SHADER := preload("res://shaders/timber.gdshader")

static var _paint: ShaderMaterial


static func mesh(model: String) -> ArrayMesh:
	return load("res://models/%s.res" % model)


## The one material of them all. The colours come with the models (PAINTS in models/timber.py).
static func paint() -> ShaderMaterial:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = SHADER
		var lit := PackedColorArray()
		var shade := PackedColorArray()
		for slot: Array in mesh("playground_rocket").get_meta("paints"):
			lit.append(Color(String(slot[1])))
			shade.append(Color(String(slot[2])))
		lit.resize(24)
		shade.resize(24)
		_paint.set_shader_parameter(&"lit_colors", lit)
		_paint.set_shader_parameter(&"shade_colors", shade)
	return _paint


## The same material, but one's own: for something that moves in the shader (`limp`).
static func own_paint() -> ShaderMaterial:
	return paint().duplicate()


## The number of a paint, as the shader knows it.
static func number(called: String) -> int:
	var k := 0
	for slot: Array in mesh("playground_rocket").get_meta("paints"):
		if String(slot[0]) == called:
			return k
		k += 1
	return 0


static func still(parent: Node3D, model: String, pos := Vector3.ZERO, rot_deg := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var shape := MeshInstance3D.new()
	shape.mesh = mesh(model)
	shape.material_override = paint()
	shape.position = pos
	shape.rotation_degrees = rot_deg
	shape.scale = scl
	if parent != null:
		parent.add_child(shape)
	return shape


## A place that the model remembers (Timber.spot() in models/timber.py).
static func spot(model: String, what: String) -> Vector3:
	var at: Array = mesh(model).get_meta("marks").get(what, [0.0, 0.0, 0.0])
	return Vector3(at[0], at[1], at[2])


## For the studio: these models as they are.
static func sample(a := "", b := "", c := "", d := "", e := "", f := "", g := "", h := "") -> Dictionary:
	var made := {}
	for model: String in [a, b, c, d, e, f, g, h]:
		if model != "":
			made[model] = still(null, model)
	return made
