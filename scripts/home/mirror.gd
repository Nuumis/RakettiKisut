extends MeshInstance3D
## A mirror in which she really sees herself and the room behind her: a second camera stands where
## the first one is seen in the mirror, and looks out through the glass as through a window.
##
## It draws only while somebody can see it. The glass is `size` metres, its middle is this node's
## place and its front is +Z. A round top is `arch` metres high.

const SHADER := preload("res://shaders/home_mirror.gdshader")
## The glass of all mirrors is on this layer, which mirrors do not see.
const GLASS := 1 << 18

var size := Vector2.ONE
var room: Node3D
## The names of the rooms that can be seen in it.
var shows: Array = []
## How many dots there are for each metre.
var fine := 300.0
## In the browser it draws every other frame, when this is 0 or 1; -1 is always.
var turn := -1

var _view: SubViewport
var _camera: Camera3D


func set_up(in_room: Node3D, big: Vector2, arch: float, see: Array) -> void:
	room = in_room
	size = big
	shows = see
	var line: Array = in_room.outline_of({"u": 0.0, "wide": big.x, "low": -big.y * 0.5, "top": big.y * 0.5, "arch": arch}, 0.0, 16)
	var points := PackedVector3Array([Vector3.ZERO])
	var uvs := PackedVector2Array([Vector2(0.5, 0.5)])
	var corners := PackedInt32Array()
	for p: Vector2 in line:
		points.append(Vector3(p.x, p.y, 0.0))
		uvs.append(Vector2(0.5 - p.x / big.x, 0.5 - p.y / big.y))
	for k in line.size():
		corners.append_array([0, 1 + k, 1 + (k + 1) % line.size()])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = corners
	var glass := ArrayMesh.new()
	glass.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = glass
	layers = GLASS
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter(&"size", big)
	material_override = m


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_view = SubViewport.new()
	var dots := fine * (0.6 if Controls.light else 1.0)
	_view.size = Vector2i((size * dots).ceil())
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_view.msaa_3d = Viewport.MSAA_DISABLED if Controls.light else Viewport.MSAA_2X
	_view.positional_shadow_atlas_size = 0
	_camera = Camera3D.new()
	_camera.cull_mask = 1 | 2 | 4 | 8
	for id: String in shows:
		_camera.cull_mask |= 1 << room.home.rooms[id].layer_bit()
	_view.add_child(_camera)
	add_child(_view)
	(material_override as ShaderMaterial).set_shader_parameter(&"seen", _view.get_texture())


## Moves its camera to where the picture's camera is seen in it. (After the camera itself has moved.)
## `resting`: just now it keeps the picture it has.
func reflect(eye: Camera3D, resting := false) -> void:
	if _view == null:
		return
	var at := global_transform.affine_inverse() * eye.global_position
	var useful: bool = at.z > 0.12 and is_visible_in_tree() and _on_screen(eye)
	if useful and Controls.light and turn >= 0:
		useful = Engine.get_process_frames() % 2 == turn
	useful = useful and not resting
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE if useful else SubViewport.UPDATE_DISABLED
	if not useful:
		return
	_camera.global_transform = global_transform.orthonormalized() * Transform3D(Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD), Vector3(at.x, at.y, -at.z))
	_camera.set_frustum(size.y, Vector2(at.x, -at.y), at.z, at.z + 26.0)
	_camera.current = true


func _on_screen(eye: Camera3D) -> bool:
	for corner: Vector2 in [Vector2.ZERO, Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(-1.0, 1.0), Vector2(1.0, 1.0)]:
		if eye.is_position_in_frustum(global_transform * Vector3(corner.x * size.x * 0.5, corner.y * size.y * 0.5, 0.0)):
			return true
	return false
