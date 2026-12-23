extends RefCounted
## Models sculpted beforehand from soft clay: animals, trees and other things that
## should have one unbroken skin. They are described in models/*.py and made by
## models/make_models.py; here they only get their paint and their bones.
##
##   Clay.still(parent, "oak", {"leaf": Pal.LEAF})       a thing that does not bend
##   var bones := Clay.body("fox", {"fur": Pal.GREY})     a Skeleton3D with its skin on:
##   bones.set_bone_pose_rotation(bones.find_bone("head"), ...)
##
## A model has names for its paints ("fur", "white" ...). Those that are not given
## keep the colours it was made with. Each is a [lit, shade] pair, as in pal.gd.

const SHADER := preload("res://shaders/clay.gdshader")
const Garden := preload("res://scripts/garden.gd")  # luonto: the plants of the nature kit are made in another way

static var _paints := {}
static var _skins := {}


## The bare mesh, for a MultiMesh. Give the material from paint() to it.
static func mesh(model: String) -> ArrayMesh:
	var shape: ArrayMesh = load("res://models/%s.res" % model)
	return Garden.mesh(model) if shape.has_meta("near") else shape


## The material for a model in these colours. Each one is made only once. `sway`:
## how far leaves move in the wind, for each metre above the ground.
static func paint(model: String, colors := {}, sway := 0.0) -> ShaderMaterial:
	var lit := PackedColorArray()
	var shade := PackedColorArray()
	if Garden.has(model):
		return Garden.paint()
	for slot: Array in mesh(model).get_meta("paints"):
		var pair: Array = colors.get(slot[0], [Color(String(slot[1])), Color(String(slot[2]))])
		lit.append(pair[0])
		shade.append(pair[1])
	lit.resize(8)
	shade.resize(8)
	var key := [lit, shade, sway]
	if not _paints.has(key):
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter(&"lit_colors", lit)
		m.set_shader_parameter(&"shade_colors", shade)
		m.set_shader_parameter(&"sway", sway)
		_paints[key] = m
	return _paints[key]


## A model that does not bend, added to `parent`.
static func still(parent: Node3D, model: String, colors := {}, pos := Vector3.ZERO, rot_deg := Vector3.ZERO,
		scl := Vector3.ONE, sway := 0.0) -> MeshInstance3D:
	var shape := MeshInstance3D.new()
	shape.mesh = Garden.mesh(model, colors) if Garden.has(model) else mesh(model)
	shape.material_override = paint(model, colors, sway)
	shape.position = pos
	shape.rotation_degrees = rot_deg
	shape.scale = scl
	if parent != null:
		parent.add_child(shape)
	return shape


## A model with bones: a skeleton that wears its skin (a child called "Skin").
static func body(model: String, colors := {}) -> Skeleton3D:
	var shape := mesh(model)
	var bones := Skeleton3D.new()
	var joints: Array = shape.get_meta("bones")
	for i in joints.size():
		var parent := int(joints[i][1])
		var at := _place(joints[i][2])
		bones.add_bone(joints[i][0])
		if parent >= 0:
			bones.set_bone_parent(i, parent)
			at -= _place(joints[parent][2])
		bones.set_bone_rest(i, Transform3D(Basis.IDENTITY, at))
		bones.set_bone_pose_position(i, at)
	if not _skins.has(model):
		_skins[model] = bones.create_skin_from_rest_transforms()
	var skin := MeshInstance3D.new()
	skin.name = "Skin"
	skin.mesh = shape
	skin.skin = _skins[model]
	skin.material_override = paint(model, colors)
	# Room for what the bones do with it.
	skin.custom_aabb = shape.get_aabb().grow(shape.get_aabb().size.length() * 0.25)
	bones.add_child(skin)
	skin.skeleton = ^".."
	return bones


## Where the joint `bone` is when the model stands as it was made.
static func joint(model: String, bone: String) -> Vector3:
	for entry: Array in mesh(model).get_meta("bones"):
		if entry[0] == bone:
			return _place(entry[2])
	return Vector3.ZERO


## A named place on the model, for a hat, a seat or a speech bubble.
static func mark(model: String, what: String) -> Vector3:
	return _place(mesh(model).get_meta("marks").get(what, [0.0, 0.0, 0.0]))


static func _place(at: Array) -> Vector3:
	return Vector3(at[0], at[1], at[2])
