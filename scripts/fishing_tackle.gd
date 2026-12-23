extends Node3D
## Her fishing things: the rods, the line and the float.
##
## A rod is one shape with one material that can bend (shaders/tackle.gdshader): the more
## the fish pulls, the more it bends, and its reel turns while she reels. The same rod is
## slung on her back when she does not fish (girl.gd asks for both with rod()).
##
##     Tackle.rod(holder, "rod_good")            builds a rod that stands up along +Y from her hand
##     Tackle.make_float("duck")                 a float; "" is the plain one, the others are in fishing_floats.gd
##     tackle.show_stars(3)                      her luck: little stars that circle round the float
##     tackle.bend(Vector2(0.2, -1.1))           across the rod; the tip follows
##     tackle.tip()                              where the tip is, in the rod's own space
##     tackle.stretch(from, to, sag)             the line
##
## fishing.gd makes one of these.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Floats := preload("res://scripts/fishing_floats.gd")
const PAINTED := preload("res://shaders/tackle.gdshader")
const LINE := preload("res://shaders/fishing_line.gdshader")

## Where the rod begins to bend, how long the part is that does, and where its tip is while
## it is straight (girl.gd has the tip there too).
const BEND_FROM := 0.24
const BEND_LONG := 0.835
## The middle of the reel, and how far from it the knob is that she turns.
const REEL := Vector3(0.0, 0.085, -0.054)
const HANDLE := 0.036
const HANDLE_OUT := -0.05
## The float is bigger than life, so that one sees it out there.
const FLOAT_BIG := 1.28

## How each rod looks: the colours are the pairs of pal.gd. `knots`: a stick straight from
## the wood; `star`: the knob of its reel is a star.
const RODS := {
	"rod": {"stick": "WOOD", "tip": "WOOD", "grip": "SAND", "wrap": "RED", "reel": "WOOD", "face": "CREAM", "knob": "RED", "cap": "DARK", "knots": true},
	"rod_good": {"stick": "DENIM", "tip": "DENIM", "grip": "SAND", "wrap": "WHITE", "reel": "RED", "face": "WHITE", "knob": "WHITE", "cap": "RED"},
	"rod_best": {"stick": "YELLOW", "tip": "YELLOW", "grip": "RED", "wrap": "WHITE", "reel": "YELLOW", "face": "RED", "knob": "WHITE", "cap": "YELLOW", "star": true},
}

static var _shapes := {}

var _float: Node3D
var _float_kind := "none"
var _line: MeshInstance3D
var _ink: ShaderMaterial
var _bend := Vector2.ZERO
var _crank := 0.0
var _time := 0.0
var _rod_ink: ShaderMaterial
var _stars: MultiMeshInstance3D
var _stars_many := 0
var _stars_since: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _stars_was := 0
var _stars_gone := 1.0
var _stars_time := 0.0


func _ready() -> void:
	_stars = MultiMeshInstance3D.new()
	_stars.name = "Luck"
	_stars.multimesh = MultiMesh.new()
	_stars.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_stars.multimesh.mesh = load("res://scripts/magic_dust.gd").star_mesh()
	_stars.multimesh.instance_count = 5
	var gold := Mat.glow(Color("ffd84a")).duplicate() as StandardMaterial3D
	gold.cull_mode = BaseMaterial3D.CULL_DISABLED
	_stars.material_override = gold
	_stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stars.custom_aabb = AABB(Vector3.ONE * -300.0, Vector3.ONE * 600.0)
	_stars.visible = false
	add_child(_stars)
	_ink = ShaderMaterial.new()
	_ink.shader = LINE
	_ink.render_priority = 8
	_line = MeshInstance3D.new()
	_line.name = "Line"
	_line.mesh = _ribbon(28)
	_line.material_override = _ink
	_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_line.custom_aabb = AABB(Vector3.ONE * -300.0, Vector3.ONE * 600.0)
	add_child(_line)
	put_away()


## Takes out the line and the float.
func take_out(kind := "") -> void:
	if kind != _float_kind:
		_float_kind = kind
		if _float != null:
			_float.queue_free()
		_float = make_float(kind)
		add_child(_float)
	_float.visible = true
	_line.visible = true


func put_away() -> void:
	_line.visible = false
	_stars.visible = false
	_stars_many = 0
	if _float != null:
		_float.visible = false


## So many little stars (0 to 5) circle round the float. With 0 they fly off.
func show_stars(many: int) -> void:
	many = clampi(many, 0, 5)
	if many == _stars_many:
		return
	for k in range(_stars_many, many):
		_stars_since[k] = 0.0
	if many < _stars_many:
		_stars_was = _stars_many
		_stars_gone = 0.0
	_stars_many = many
	_stars.visible = true


func _process(delta: float) -> void:
	if not _stars.visible:
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null or _float == null:
		return
	_stars_time = fmod(_stars_time + delta, 1000.0)
	_stars_gone += delta
	var leaving := clampf(_stars_gone / 0.35, 0.0, 1.0)
	var up := float_at().normalized()
	var side := up.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	var over := side.cross(up)
	var turned := camera.global_basis.orthonormalized()
	for k in 5:
		_stars_since[k] += delta
		var big := 0.0
		var out := 0.3
		if k < _stars_many:
			var t := clampf(_stars_since[k] / 0.4, 0.0, 1.0)
			big = 1.0 - pow(2.0, -8.0 * t) * cos(t * 8.0)
		elif k < _stars_was:
			big = 1.0 - leaving
			out += 0.5 * leaving
		var a := _stars_time * 1.1 + k * TAU / 5.0
		var at := float_at() + (side * cos(a) + over * sin(a)) * out + up * (0.24 + 0.04 * sin(a * 2.0 + k))
		var spun := turned.rotated(turned.z, 0.35 * sin(a * 1.7 + k))
		_stars.multimesh.set_instance_transform(k, Transform3D(spun.scaled_local(Vector3.ONE * 0.075 * maxf(big, 0.0001)), at))
	if _stars_many == 0 and leaving >= 1.0:
		_stars.visible = false


## Puts the float at a place in the world, tipped over by `tilt` (radians) toward `toward`.
func put_float(at: Vector3, tilt := 0.0, toward := Vector3.ZERO, spin := 0.0) -> void:
	var up := at.normalized()
	var side := up.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	var frame := Basis(side, up, side.cross(up)).rotated(up, spin)
	if tilt != 0.0 and toward != Vector3.ZERO:
		var axis := up.cross(toward)
		if axis.length() > 0.001:
			frame = frame.rotated(axis.normalized(), tilt)
	_float.global_transform = Transform3D(frame.scaled_local(Vector3.ONE * FLOAT_BIG), at)


func float_at() -> Vector3:
	return _float.global_position


func show_float(on: bool) -> void:
	_float.visible = on


## The line from the rod to `to`: how deep it hangs, how much it trembles, and its colour.
func stretch(from: Vector3, to: Vector3, sag: float, tremble: float, color: Color, delta: float) -> void:
	_time = fmod(_time + delta, 100.0)
	_ink.set_shader_parameter(&"from_at", from)
	_ink.set_shader_parameter(&"to_at", to)
	_ink.set_shader_parameter(&"sag", sag)
	_ink.set_shader_parameter(&"tremble", tremble)
	_ink.set_shader_parameter(&"now", _time)
	_ink.set_shader_parameter(&"paint", color)


# ------------------------------------------------------------ the rod in her hand

## `holder` is the rod in her hand, built by rod().
func hold(holder: Node3D) -> void:
	_rod_ink = null
	for child in holder.get_children():
		if child is MeshInstance3D and (child as MeshInstance3D).material_override is ShaderMaterial:
			var ink := (child as MeshInstance3D).material_override as ShaderMaterial
			if ink.shader == PAINTED:
				_rod_ink = ink


## Bends the rod in her hand: which way across it, and how far (in radians at the tip).
func bend(how: Vector2) -> void:
	_bend = how.limit_length(1.9)
	if _rod_ink != null:
		_rod_ink.set_shader_parameter(&"bend", _bend)


## Turns the handle of the reel by so many radians.
func turn_reel(by: float) -> void:
	_crank = fposmod(_crank + by, TAU)
	if _rod_ink != null:
		_rod_ink.set_shader_parameter(&"crank", _crank)


## Where the tip of the rod is, in the rod's own space.
func tip() -> Vector3:
	var b := _bend.length()
	if b < 0.001:
		return Vector3(0.0, BEND_FROM + BEND_LONG, 0.0)
	var way := _bend / b
	var b2 := b * b
	var out := b * (1.0 / 3.0 - b2 / 42.0 + b2 * b2 / 1320.0)
	var along := 1.0 - b2 / 10.0 + b2 * b2 / 216.0
	return Vector3(way.x * out * BEND_LONG, BEND_FROM + along * BEND_LONG, way.y * out * BEND_LONG)


## Where the knob of the reel is, in the rod's own space.
func handle() -> Vector3:
	return REEL + Vector3(HANDLE_OUT, HANDLE * cos(_crank), HANDLE * sin(_crank))


# ------------------------------------------------------------ building

## Builds rod `kind` on `holder`: her hand is at its origin and it stands up along +Y,
## the reel on the side of -Z. All of it is one shape.
static func rod(holder: Node3D, kind: String) -> void:
	var look: Dictionary = RODS.get(kind, RODS["rod"])
	if not _shapes.has(kind):
		var model := Node3D.new()
		_build_rod(model, look)
		_shapes[kind] = melt(model)
		model.free()
	holder.add_child(_dressed(_shapes[kind]))


## The same by itself, to look at (in the shop, in pictures).
static func rod_model(kind: String) -> Node3D:
	var model := Node3D.new()
	rod(model, kind)
	return model


static func make_float(kind: String) -> Node3D:
	var special := Floats.make(kind) if kind != "" else null
	if special != null:
		special.name = "Float"
		return special
	if not _shapes.has("float"):
		var model := Node3D.new()
		_plain_float(model)
		_shapes["float"] = melt(model)
		model.free()
	var all := Node3D.new()
	all.name = "Float"
	all.add_child(_dressed(_shapes["float"]))
	return all


static func _dressed(shape: Mesh) -> MeshInstance3D:
	var ink := ShaderMaterial.new()
	ink.shader = PAINTED
	ink.set_shader_parameter(&"bend_from", BEND_FROM)
	ink.set_shader_parameter(&"bend_long", BEND_LONG)
	ink.set_shader_parameter(&"crank_at", REEL)
	var shown := MeshInstance3D.new()
	shown.mesh = shape
	shown.material_override = ink
	shown.set_meta("keep", true)
	return shown


static func _build_rod(on: Node3D, look: Dictionary) -> void:
	var stick := Mat.pair(Pal.pair_named(look["stick"]))
	var tip_ := Mat.pair(Pal.pair_named(look["tip"]))
	var wrap_ := Mat.pair(Pal.pair_named(look["wrap"]))
	var cork := Mat.pair(Pal.pair_named(look["grip"]))
	var cap := Mat.pair(Pal.pair_named(look["cap"]))
	var metal := Mat.pair(Pal.GREY)
	# The stick, thinner and thinner. One straight from the wood has knots.
	var knots: bool = look.get("knots", false)
	var points: Array = []
	var thick: Array = []
	for k in 15:
		var y := 0.09 + k * 0.0704
		points.append(Vector3(sin(k * 2.1) * 0.002 if knots and k > 0 and k < 14 else 0.0, y, 0.0))
		thick.append(lerpf(0.0165, 0.0058, pow(k / 14.0, 0.8)) * (1.22 if knots and k in [3, 6, 9] else 1.0))
	Build.rope(on, points.slice(0, 9), thick.slice(0, 9), stick, 8, 2)
	Build.rope(on, points.slice(8), thick.slice(8), tip_, 7, 2)
	# The handle: cork rings, a waist where her hand goes, and a cap at its end.
	Build.lathe(on, [Vector3(0.0165, 0.142, 0.0), Vector3(0.0225, 0.134, 0.0), Vector3(0.0235, 0.116, 0.0), Vector3(0.0205, 0.108, 0.0), Vector3(0.0205, 0.056, 0.0),
			Vector3(0.0235, 0.048, 0.0), Vector3(0.022, 0.028, 0.0), Vector3(0.0205, -0.01, 0.0), Vector3(0.0215, -0.05, 0.0), Vector3(0.026, -0.1, 0.0), Vector3(0.0275, -0.132, 0.0), Vector3(0.0245, -0.142, 0.0)], cork, Vector3.ZERO, Vector3.ZERO, 12)
	Build.lathe(on, [Vector3(0.0245, -0.138, 0.0), Vector3(0.0285, -0.145, 0.0), Vector3(0.0285, -0.166, 0.0), Vector3(0.022, -0.178, 0.0), Vector3(0.0, -0.182, 0.0)], cap, Vector3.ZERO, Vector3.ZERO, 12)
	Build.lathe(on, [Vector3(0.0165, 0.158, 0.0), Vector3(0.0205, 0.153, 0.0), Vector3(0.0205, 0.142, 0.0), Vector3(0.0165, 0.138, 0.0)], wrap_, Vector3.ZERO, Vector3.ZERO, 12)
	# The rings that guide the line, each bound on with thread: nearer and nearer to the tip.
	var spots := [0.34, 0.54, 0.72, 0.87, 0.98]
	for k in spots.size():
		var y: float = spots[k]
		var r := 0.0185 - k * 0.0028
		var stem := lerpf(0.0165, 0.0058, pow((y - 0.09) / 0.985, 0.8))
		Build.torus(on, r * 0.72, r, metal, Vector3(0.0, y, -stem - r * 0.95), Vector3(0.0, 0.0, 0.0))
		for side: float in [-0.017, 0.017]:
			Build.cylinder(on, stem + 0.0022, stem + 0.0022, 0.012, wrap_, Vector3(0.0, y + side, 0.0), Vector3.ZERO, 8)
		Build.rope(on, [Vector3(0.0, y - 0.017, -stem), Vector3(0.0, y, -stem - r * 0.3), Vector3(0.0, y + 0.017, -stem)], [0.0022, 0.0028, 0.0022], metal, 5, 1)
	Build.torus(on, 0.006, 0.0095, metal, Vector3(0.0, 1.075, -0.004), Vector3(90.0, 0.0, 0.0))
	Build.cylinder(on, 0.0085, 0.0085, 0.016, wrap_, Vector3(0.0, 1.056, 0.0), Vector3.ZERO, 8)
	# The line inside the rings.
	Build.rope(on, [Vector3(0.0, 0.14, -0.05), Vector3(0.0, 0.34, -0.034), Vector3(0.0, 0.54, -0.027), Vector3(0.0, 0.72, -0.022), Vector3(0.0, 0.87, -0.017), Vector3(0.0, 1.075, -0.004)],
			[0.0022, 0.0022, 0.0022, 0.0022, 0.002, 0.002], Mat.pair(Pal.WHITE), 4, 2)
	# The reel: a foot, a drum with the line on it between two round plates, and its handle.
	var reel := Mat.pair(Pal.pair_named(look["reel"]))
	var face := Mat.pair(Pal.pair_named(look["face"]))
	Build.box(on, Vector3(0.012, 0.05, 0.02), metal, Vector3(0.0, REEL.y, -0.024))
	Build.cylinder(on, 0.031, 0.031, 0.026, Mat.pair(Pal.CREAM), REEL, Vector3(0.0, 0.0, 90.0), 14)
	for side: float in [-1.0, 1.0]:
		Build.cylinder(on, 0.043, 0.043, 0.009, reel, REEL + Vector3(0.0165 * side, 0.0, 0.0), Vector3(0.0, 0.0, 90.0), 18)
	Build.cylinder(on, 0.03, 0.03, 0.005, face, REEL + Vector3(0.0225, 0.0, 0.0), Vector3(0.0, 0.0, 90.0), 16)
	var turning := Node3D.new()
	turning.set_meta("crank", true)
	turning.position = REEL
	on.add_child(turning)
	Build.cylinder(turning, 0.03, 0.03, 0.005, face, Vector3(-0.0225, 0.0, 0.0), Vector3(0.0, 0.0, 90.0), 16)
	Build.box(turning, Vector3(0.007, HANDLE + 0.016, 0.012), metal, Vector3(-0.029, HANDLE * 0.5, 0.0))
	Build.sphere(turning, 0.009, metal, Vector3(-0.029, 0.0, 0.0), Vector3.ONE, 8)
	var knob := Mat.pair(Pal.pair_named(look["knob"]))
	if look.get("star", false):
		Build.plate(turning, Build.star(5, 0.021, 0.0105), 0.014, knob, Vector3(-0.044, HANDLE, 0.0), Vector3(0.0, 90.0, 0.0), 0.004)
	else:
		Build.sphere(turning, 0.0135, knob, Vector3(-0.043, HANDLE, 0.0), Vector3(1.15, 1.0, 1.0), 10)


## A little wooden float, turned on a lathe: red on top, a white belt, and an aerial.
static func _plain_float(on: Node3D) -> void:
	var red := Mat.pair(Pal.RED)
	var white := Mat.pair(Pal.WHITE)
	Build.lathe(on, [Vector3(0.012, 0.112, 0.0), Vector3(0.03, 0.104, 0.0), Vector3(0.055, 0.078, 0.0), Vector3(0.071, 0.042, 0.0), Vector3(0.0745, 0.012, 0.0)], red, Vector3.ZERO, Vector3.ZERO, 16)
	Build.lathe(on, [Vector3(0.0745, 0.012, 0.0), Vector3(0.0765, 0.0, 0.0), Vector3(0.0735, -0.022, 0.0), Vector3(0.055, -0.066, 0.0), Vector3(0.028, -0.1, 0.0), Vector3(0.0, -0.118, 0.0)], white, Vector3.ZERO, Vector3.ZERO, 16)
	Build.torus(on, 0.0735, 0.0805, Mat.pair(Pal.DARK), Vector3(0.0, 0.012, 0.0))
	Build.rope(on, [Vector3(0.0, 0.1, 0.0), Vector3(0.0, 0.215, 0.0)], [0.0105, 0.008], white, 7, 1)
	Build.cylinder(on, 0.012, 0.012, 0.022, red, Vector3(0.0, 0.16, 0.0), Vector3.ZERO, 8)
	Build.sphere(on, 0.021, Mat.pair(Pal.YELLOW), Vector3(0.0, 0.228, 0.0), Vector3.ONE, 10)


## A long thin sheet for the line: x along it, y across.
static func _ribbon(parts: int) -> ArrayMesh:
	var sheet := SurfaceTool.new()
	sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in parts + 1:
		for side in 2:
			sheet.set_uv(Vector2(float(k) / parts, side))
			sheet.add_vertex(Vector3(float(k) / parts, side, 0.0))
	for k in parts:
		var a := k * 2
		for i in [a, a + 1, a + 2, a + 2, a + 1, a + 3]:
			sheet.add_index(i)
	return sheet.commit()


## Makes one shape of everything on `model` that has a two-tone material: the lit colour of
## every point goes into COLOR, the shade into CUSTOM0, whose alpha is 1 for what hangs
## under a node with the meta "crank". Drawn with shaders/tackle.gdshader.
static func melt(model: Node3D) -> ArrayMesh:
	var all := {"points": PackedVector3Array(), "normals": PackedVector3Array(), "lit": PackedColorArray(), "shade": PackedByteArray(), "order": PackedInt32Array()}
	_gather(model, Transform3D.IDENTITY, false, all)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = all["points"]
	arrays[Mesh.ARRAY_NORMAL] = all["normals"]
	arrays[Mesh.ARRAY_COLOR] = all["lit"]
	arrays[Mesh.ARRAY_CUSTOM0] = all["shade"]
	arrays[Mesh.ARRAY_INDEX] = all["order"]
	var shape := ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return shape


static func _gather(node: Node, to: Transform3D, cranked: bool, all: Dictionary) -> void:
	cranked = cranked or node.has_meta("crank")
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		var shown := node as MeshInstance3D
		var ink: Material = shown.material_override if shown.material_override != null else shown.mesh.surface_get_material(0)
		var lit := Color.WHITE
		var shade := Color.GRAY
		if ink is ShaderMaterial and (ink as ShaderMaterial).get_shader_parameter("lit_color") != null:
			lit = (ink as ShaderMaterial).get_shader_parameter("lit_color")
			shade = (ink as ShaderMaterial).get_shader_parameter("shade_color")
		var arrays := shown.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var first: int = (all["points"] as PackedVector3Array).size()
		var turned := to.basis.inverse().transposed()
		for i in points.size():
			all["points"].append(to * points[i])
			all["normals"].append((turned * normals[i]).normalized())
			all["lit"].append(lit)
			for part: float in [shade.r, shade.g, shade.b]:
				all["shade"].append(int(roundf(part * 255.0)))
			all["shade"].append(255 if cranked else 0)
		if arrays[Mesh.ARRAY_INDEX] == null:
			for i in points.size():
				all["order"].append(first + i)
		else:
			for i: int in arrays[Mesh.ARRAY_INDEX]:
				all["order"].append(first + i)
	for child in node.get_children():
		if child is Node3D:
			_gather(child, to * (child as Node3D).transform, cranked, all)
