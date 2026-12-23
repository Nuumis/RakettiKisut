extends RefCounted
## The hero's bones, and how the sculpted skin and clothes are put on them: the other half of
## models/hero_rig.py. girl.gd moves the bones, outfit.gd chooses the clothes.
##
## All models "worn" on the body (hero_body, wear_*) have the same bones in the same order, so any
## of them can be put on the one skeleton of a hero:
##
##   var bones := HeroBody.skeleton()
##   HeroBody.put_on(bones, "hero_body", HeroBody.worn("hero_body", {"skin": Pal.SKIN}))
##
## They were sculpted with the arms out and the legs a little apart; when all bones are in their
## first places the arms and legs hang straight down, just as girl.gd counts its angles.

const Clay := preload("res://scripts/clay.gd")

const WORN := preload("res://shaders/hero_worn.gdshader")
const FACE := preload("res://shaders/hero_face.gdshader")
const HAIR := preload("res://shaders/hero_hair.gdshader")

enum Bone { BODY, CHEST, ARM_L, ARM_R, FORE_L, FORE_R, LEG_L, LEG_R, SHIN_L, SHIN_R, FOOT_L, FOOT_R, SKIRT }
const NAMES := ["body", "chest", "arm_l", "arm_r", "fore_l", "fore_r", "leg_l", "leg_r", "shin_l", "shin_r", "foot_l", "foot_r",
	"skirt_0", "skirt_1", "skirt_2", "skirt_3", "skirt_4", "skirt_5"]
## How far out the arms and the legs were held when all this was sculpted, in degrees.
const ARM_OUT := 58.0
const LEG_OUT := 9.0
## Where the joints are, on her right side (the left one is the same with -x). As in girl.gd.
const SHOULDER := Vector3(0.12, 0.575, 0.0)
const HIP := Vector3(0.075, 0.31, 0.0)
const UPPER_ARM := 0.115
const THIGH := 0.13
const SHIN := 0.13
const CHEST := Vector3(0.0, 0.47, 0.0)
## A skirt hangs from six bones round the waist: which way each looks, in degrees (0 ahead, 90 her right).
const SKIRT_TURNS := [-30.0, 30.0, 90.0, 150.0, -150.0, -90.0]
const SKIRT_AT := 0.455
const SKIRT_WIDE := 0.085

static var _skin: Skin
static var _paints := {}
static var _still := {}


## Where a bone was when the models were made: its joint and its turn.
static func sculpted(bone: int) -> Transform3D:
	if bone == Bone.BODY:
		return Transform3D.IDENTITY
	if bone == Bone.CHEST:
		return Transform3D(Basis.IDENTITY, CHEST)
	if bone >= Bone.SKIRT:
		return Transform3D(Basis.IDENTITY, waist(bone - Bone.SKIRT))
	var side := -1.0 if bone % 2 == 0 else 1.0
	var mirror := Vector3(side, 1.0, 1.0)
	if bone <= Bone.FORE_R:
		var arm := Transform3D(Basis(Vector3.BACK, deg_to_rad(ARM_OUT) * side), SHOULDER * mirror)
		return arm if bone <= Bone.ARM_R else arm * Transform3D(Basis.IDENTITY, Vector3(0.0, -UPPER_ARM, 0.0))
	var leg := Transform3D(Basis(Vector3.BACK, deg_to_rad(LEG_OUT) * side), HIP * mirror)
	var down := 0.0 if bone <= Bone.LEG_R else (THIGH if bone <= Bone.SHIN_R else THIGH + SHIN)
	return leg * Transform3D(Basis.IDENTITY, Vector3(0.0, -down, 0.0))


## Where the skirt's bone number `k` hangs from the waist.
static func waist(k: int) -> Vector3:
	var a := deg_to_rad(SKIRT_TURNS[k])
	return Vector3(sin(a) * SKIRT_WIDE, SKIRT_AT, -cos(a) * SKIRT_WIDE)


## Where a bone is when she stands with her arms and legs straight down.
static func resting(bone: int) -> Transform3D:
	var side := -1.0 if bone % 2 == 0 else 1.0
	var mirror := Vector3(side, 1.0, 1.0)
	match bone:
		Bone.ARM_L, Bone.ARM_R:
			return Transform3D(Basis.IDENTITY, SHOULDER * mirror)
		Bone.FORE_L, Bone.FORE_R:
			return Transform3D(Basis.IDENTITY, SHOULDER * mirror + Vector3(0.0, -UPPER_ARM, 0.0))
		Bone.LEG_L, Bone.LEG_R:
			return Transform3D(Basis.IDENTITY, HIP * mirror)
		Bone.SHIN_L, Bone.SHIN_R:
			return Transform3D(Basis.IDENTITY, HIP * mirror + Vector3(0.0, -THIGH, 0.0))
		Bone.FOOT_L, Bone.FOOT_R:
			return Transform3D(Basis.IDENTITY, HIP * mirror + Vector3(0.0, -THIGH - SHIN, 0.0))
	return sculpted(bone)


static func skeleton() -> Skeleton3D:
	var bones := Skeleton3D.new()
	bones.name = "Bones"
	for i in NAMES.size():
		bones.add_bone(NAMES[i])
		var rest := resting(i)
		bones.set_bone_rest(i, rest)
		bones.set_bone_pose(i, rest)
	return bones


## Puts a model that is worn on the body on these bones.
static func put_on(bones: Skeleton3D, model: String, paint: Material) -> MeshInstance3D:
	if _skin == null:
		_skin = Skin.new()
		for i in NAMES.size():
			_skin.add_bind(i, sculpted(i).affine_inverse())
	var shape := MeshInstance3D.new()
	shape.mesh = Clay.mesh(model)
	shape.skin = _skin
	shape.material_override = paint
	# Room for whatever she does with her arms and legs.
	shape.custom_aabb = AABB(Vector3(-0.5, -0.12, -0.5), Vector3(1.0, 1.15, 1.0))
	bones.add_child(shape)
	shape.skeleton = ^".."
	return shape


## The same model as a thing by itself, with no bones: on a hanger, a shelf or a picture. `pose` says how
## the arms and the legs are held then: degrees out from straight down.
static func lying(model: String, paint: Material, arms_out := 24.0, legs_out := 4.0) -> MeshInstance3D:
	var key := [model, arms_out, legs_out]
	if not _still.has(key):
		_still[key] = _bent(Clay.mesh(model), arms_out, legs_out)
	var shape := MeshInstance3D.new()
	shape.mesh = _still[key]
	shape.material_override = paint
	return shape


static func _bent(mesh: ArrayMesh, arms_out: float, legs_out: float) -> ArrayMesh:
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var moves: Array[Transform3D] = []
	for i in NAMES.size():
		var to := resting(i)
		var side := -1.0 if i % 2 == 0 else 1.0
		if i >= Bone.ARM_L and i <= Bone.FORE_R:
			var turn := Transform3D(Basis(Vector3.BACK, deg_to_rad(arms_out) * side), SHOULDER * Vector3(side, 1.0, 1.0))
			to = turn if i <= Bone.ARM_R else turn * Transform3D(Basis.IDENTITY, Vector3(0.0, -UPPER_ARM, 0.0))
		elif i >= Bone.LEG_L and i <= Bone.FOOT_R:
			var turn := Transform3D(Basis(Vector3.BACK, deg_to_rad(legs_out) * side), HIP * Vector3(side, 1.0, 1.0))
			to = turn * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0 if i <= Bone.LEG_R else (-THIGH if i <= Bone.SHIN_R else -THIGH - SHIN), 0.0))
		moves.append(to * sculpted(i).affine_inverse())
	for i in points.size():
		var at := Vector3.ZERO
		var out := Vector3.ZERO
		for k in 4:
			var much := weights[i * 4 + k]
			if much > 0.0:
				var move := moves[bones[i * 4 + k]]
				at += move * points[i] * much
				out += move.basis * normals[i] * much
		points[i] = at
		normals[i] = out.normalized()
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_BONES] = null
	arrays[Mesh.ARRAY_WEIGHTS] = null
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return made


# ------------------------------------------------------------ paint

## A material of hero_worn.gdshader (skin and clothes) or hero_hair.gdshader (hair, ears, tail) for a
## model in these colours: the name of a paint -> [lit, shade]. `more` are other things the shader wants.
## The same wishes give the same material again, unless it is to be `own` (because it moves).
static func paint(shader: Shader, model: String, colors := {}, more := {}, own := false) -> ShaderMaterial:
	var lit := PackedColorArray()
	var shade := PackedColorArray()
	for slot: Array in Clay.mesh(model).get_meta("paints"):
		var pair: Array = colors.get(slot[0], [Color(String(slot[1])), Color(String(slot[2]))])
		lit.append(pair[0])
		shade.append(pair[1])
	lit.resize(8)
	shade.resize(8)
	var key := [shader, lit, shade, more]
	if not own and _paints.has(key):
		return _paints[key]
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter(&"lit_colors", lit)
	m.set_shader_parameter(&"shade_colors", shade)
	for what: String in more:
		m.set_shader_parameter(what, more[what])
	if not own:
		_paints[key] = m
	return m


static func worn(model: String, colors := {}, more := {}) -> ShaderMaterial:
	return paint(WORN, model, colors, more)


## The same material shining by itself in its lit colours, whatever the light is (the lollipop).
static func shining(of: ShaderMaterial, tint: Color) -> ShaderMaterial:
	var key := [of, tint]
	if not _paints.has(key):
		var m: ShaderMaterial = of.duplicate()
		var bright := _bright(of, tint)
		for what: String in bright:
			m.set_shader_parameter(what, bright[what])
		_paints[key] = m
	return _paints[key]


## The same for a material that is somebody's own (with the meta "own": it changes as she moves). It is
## painted over in place, and gets its colours back when `on` is false.
static func light_up(m: ShaderMaterial, on: bool, tint: Color) -> void:
	if m.has_meta("plain"):
		var plain: Dictionary = m.get_meta("plain")
		for what: String in plain:
			m.set_shader_parameter(what, plain[what])
		m.remove_meta("plain")
	if on:
		var bright := _bright(m, tint)
		var plain := {}
		for what: String in bright:
			plain[what] = 1.0 if what == "tint_amount" else m.get_shader_parameter(what)
			m.set_shader_parameter(what, bright[what])
		m.set_meta("plain", plain)


static func _bright(of: ShaderMaterial, tint: Color) -> Dictionary:
	var bright := {"tint_amount": 0.0}
	for pair: Array in [["lit_colors", "shade_colors"], ["print_lit", "print_shade"], ["more_lit", "more_shade"], ["gleam_lit", "gleam_shade"],
			["skin_lit", "skin_shade"], ["blush_lit", "blush_shade"], ["brow_lit", "brow_shade"]]:
		var lit: Variant = of.get_shader_parameter(pair[0])
		if lit is Color:
			lit = _lit_up(lit, tint)
		elif lit is PackedColorArray:
			for i in lit.size():
				lit[i] = _lit_up(lit[i], tint)
		else:
			continue
		bright[pair[0]] = lit
		bright[pair[1]] = lit
	return bright


static func _lit_up(color: Color, tint: Color) -> Color:
	if tint == Color.WHITE:
		return color
	var own := color.srgb_to_linear()
	var light := tint.srgb_to_linear()
	return Color(own.r * light.r + light.r * 0.25, own.g * light.g + light.g * 0.25, own.b * light.b + light.b * 0.25).linear_to_srgb().clamp()
