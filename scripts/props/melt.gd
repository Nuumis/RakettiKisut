extends RefCounted
## Sews many things of the props kit into one skin, so that a whole market corner costs one
## draw. See Props.melt().

const Paint := preload("res://scripts/props/paint.gd")
const SHADER := preload("res://shaders/props_melted.gdshader")
const ClayShader := preload("res://shaders/clay.gdshader")

## More points than this go into the next skin.
const MOST := 60000


## All still models under `node` become one. What moves by itself (it hangs under a node with a
## script), has the meta "keep" or has a skeleton stays as it is; so do solids and seats.
static func melt(node: Node3D) -> void:
	var found := []
	find(node, Transform3D.IDENTITY, found)
	if found.size() > 1:
		sew(found, node)


## What melt() would melt: the still models under `node` as [model, where it is seen from `at`].
static func find(node: Node, at: Transform3D, found: Array) -> void:
	for child in node.get_children():
		if not child is Node3D or child.get_script() != null or child.has_meta("keep") or not (child as Node3D).visible:
			continue
		var here: Transform3D = at * (child as Node3D).transform
		var shape := child as MeshInstance3D
		if shape != null and shape.get_child_count() == 0 and shape.skin == null and _is_ours(shape):
			found.append([shape, here])
		else:
			find(child, here, found)


## Sews these [model, place] pairs into as few skins as possible and hangs them on `node`.
## The models themselves go away.
static func sew(found: Array, node: Node3D) -> Array[MeshInstance3D]:
	var rows := {}  # material -> its row in the little picture of paints
	var hides := []
	var hide := Hide.new()
	for thing: Array in found:
		var shape: MeshInstance3D = thing[0]
		var arrays := _arrays(shape.mesh)
		if hide.points.size() > 0 and hide.points.size() + (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() > MOST:
			hides.append(hide)
			hide = Hide.new()
		var paint := shape.material_override as ShaderMaterial
		if not rows.has(paint):
			rows[paint] = rows.size()
		hide.add(arrays, thing[1], rows[paint])
	hides.append(hide)
	var paints := picture(rows)
	var made: Array[MeshInstance3D] = []
	for one: Hide in hides:
		var whole := MeshInstance3D.new()
		whole.name = "Melted"
		whole.mesh = one.done()
		whole.material_override = paints
		node.add_child(whole)
		made.append(whole)
	for thing: Array in found:
		var shape: MeshInstance3D = thing[0]
		shape.get_parent().remove_child(shape)
		shape.free()
	return made


static func _is_ours(shape: MeshInstance3D) -> bool:
	var paint := shape.material_override as ShaderMaterial
	if paint == null or shape.mesh == null or not shape.mesh.has_meta("paints"):
		return false
	return paint.shader == Paint.SHADER or (paint.shader == ClayShader and float(paint.get_shader_parameter(&"sway")) == 0.0)


static var _kept := {}


static func _arrays(mesh: Mesh) -> Array:
	if not _kept.has(mesh):
		_kept[mesh] = Paint.arrays(mesh)
	return _kept[mesh]


## Every thing has a row, with the lit and the shade colour of its eight paints by turns.
static func picture(rows: Dictionary) -> ShaderMaterial:
	var picture := Image.create_empty(16, maxi(rows.size(), 1), false, Image.FORMAT_RGBA8)
	for paint: ShaderMaterial in rows:
		var lit: PackedColorArray = paint.get_shader_parameter(&"lit_colors")
		var shade: PackedColorArray = paint.get_shader_parameter(&"shade_colors")
		for k in 8:
			picture.set_pixel(k * 2, rows[paint], lit[k])
			picture.set_pixel(k * 2 + 1, rows[paint], shade[k])
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter(&"paints", ImageTexture.create_from_image(picture))
	return m


## One skin that grows.
class Hide:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var first := PackedColorArray()
	var second := PackedFloat32Array()
	var rows := PackedVector2Array()
	var corners := PackedInt32Array()

	func add(arrays: Array, at: Transform3D, row: int) -> void:
		var more: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var start := points.size()
		points.append_array(at * more)
		normals.append_array(Transform3D(at.basis.orthonormalized(), Vector3.ZERO) * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array))
		first.append_array(arrays[Mesh.ARRAY_COLOR])
		second.append_array(arrays[Mesh.ARRAY_CUSTOM0])
		var which := PackedVector2Array()
		which.resize(more.size())
		which.fill(Vector2(row, 0.0))
		rows.append_array(which)
		var own: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var from := corners.size()
		corners.append_array(own)
		for i in range(from, corners.size()):
			corners[i] += start

	func done(with_rows := true) -> ArrayMesh:
		var all := []
		all.resize(Mesh.ARRAY_MAX)
		all[Mesh.ARRAY_VERTEX] = points
		all[Mesh.ARRAY_NORMAL] = normals
		all[Mesh.ARRAY_COLOR] = first
		all[Mesh.ARRAY_CUSTOM0] = second
		if with_rows:
			all[Mesh.ARRAY_TEX_UV] = rows
		all[Mesh.ARRAY_INDEX] = corners
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all, [], {}, Paint.FORMAT)
		return mesh
