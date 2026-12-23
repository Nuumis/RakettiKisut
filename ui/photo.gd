extends Node
## Photographs the model of a thing for its picture on the screen, so that what she
## sees in the shop is exactly what she gets. make_ui.py then paints the photo in
## watercolour and ink, like all the other pictures. bake.gd uses this.
##
## An item gets its picture this way when its entry in the tables (clothes.gd, fishes.gd,
## foods.gd, furniture.gd, items.gd) has "photo": how to see it, in degrees:
##
##     "photo": [turn, tip]        e.g. [35, -15]: turned a little to the right, seen from a little above
##     "photo": [turn, tip, "res://scripts/foods.gd:apple"]   the static function that makes the model
##
## Without a function the model is: a garment -> Outfit.piece(id), a fish -> Decor.fish(id),
## everything else -> Decor.held(id). At turn 0 one looks at the model's front (its -Z side).

const Outfit := preload("res://scripts/outfit.gd")
const Decor := preload("res://scripts/decor.gd")
const Items := preload("res://scripts/items.gd")

const SIDE := 576
## So much of the picture is left empty round the model, for the ink line and the paper.
const EDGE := 0.075

## Draws each surface by which way it faces.
const FACING := "shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 n;
void vertex() { n = NORMAL; }
void fragment() { vec3 v = normalize(cross(dFdx(VERTEX), dFdy(VERTEX))); vec3 s = normalize(NORMAL); ALBEDO = pow(vec3(s.x, s.y, s.z) * 0.5 + 0.5, vec3(2.2)); }"
## Draws how far each place is (red) and which thing it belongs to (green and blue).
const DEPTH := "shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float near_z;
uniform float far_z;
uniform vec2 which;
void fragment() { ALBEDO = pow(vec3(clamp((-VERTEX.z - near_z) / (far_z - near_z), 0.0, 1.0), which), vec3(2.2)); }"

var _view: SubViewport
var _camera: Camera3D
var _stand: Node3D
var _sun: DirectionalLight3D


static func has_photo(id: String) -> bool:
	return Items.ITEMS.get(id, {}).has("photo")


static func model(id: String) -> Node3D:
	var item: Dictionary = Items.ITEMS[id]
	var how: Array = item["photo"]
	if how.size() > 2:
		var at := String(how[2]).rfind(":")
		return Callable(load(String(how[2]).left(at)) as GDScript, String(how[2]).substr(at + 1)).call()
	if item.has("wear"):
		return Outfit.piece(id)
	if Items.FISH.has(id):
		return Decor.fish(id)
	if Items.Treats.TREATS.has(id):
		return load("res://scripts/treat_models.gd").picture(id)  # (herkut)
	return Decor.held(id)


func _ready() -> void:
	_view = SubViewport.new()
	_view.size = Vector2i(SIDE, SIDE)
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_8X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-42.0, -32.0, 0.0)
	_sun.shadow_enabled = false
	_view.add_child(_sun)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_view.add_child(_camera)
	_stand = Node3D.new()
	_view.add_child(_stand)


## Saves OUT.png (its colours), OUT.facing.png and OUT.depth.png (where the ink goes).
func shoot(id: String, out: String) -> void:
	await shoot_model(model(id), Items.ITEMS[id]["photo"], out)


func shoot_model(thing: Node3D, how: Array, out: String) -> void:
	_stand.add_child(thing)
	for i in 3:
		await RenderingServer.frame_post_draw
	# The camera goes round the model, and moves back until all of it is in the picture.
	_camera.basis = Basis.from_euler(Vector3(deg_to_rad(float(how[1])), PI + deg_to_rad(float(how[0])), 0.0))
	var low := Vector3.INF
	var high := -Vector3.INF
	var shapes := _shapes(thing)
	for shape: GeometryInstance3D in shapes:
		for point in _corners(shape):
			var at := _camera.basis.inverse() * point
			low = low.min(at)
			high = high.max(at)
	var middle := (low + high) * 0.5
	_camera.size = maxf(high.x - low.x, high.y - low.y) / (1.0 - EDGE * 2.0)
	_camera.near = 0.01
	_camera.far = high.z - low.z + 2.2
	_camera.position = _camera.basis * Vector3(middle.x, middle.y, high.z + 1.0)
	# The light comes from the upper left of the picture, wherever the camera is.
	_sun.basis = _camera.basis * Basis.from_euler(Vector3(deg_to_rad(-38.0), deg_to_rad(-34.0), 0.0))
	await _save(out + ".png")
	var was := []
	for shape: GeometryInstance3D in shapes:
		was.append(shape.material_override)
		shape.material_override = _plain(FACING)
	await _save(out + ".facing.png")
	var flat := {}
	for i in shapes.size():
		# (Things of the same colour that lie on one another get no line between them.)
		var key: Variant = was[i] if was[i] != null else shapes[i]
		if not flat.has(key):
			var m := _plain(DEPTH)
			m.set_shader_parameter("near_z", 1.0)
			m.set_shader_parameter("far_z", 1.0 + maxf(high.z - low.z, 0.01))
			var n := flat.size() + 1
			m.set_shader_parameter("which", Vector2(fmod(n * 0.381966, 1.0), fmod(n * 0.754878, 1.0)))
			flat[key] = m
		shapes[i].material_override = flat[key]
	await _save(out + ".depth.png")
	thing.queue_free()
	await get_tree().process_frame


func _save(file: String) -> void:
	for i in 3:
		await RenderingServer.frame_post_draw
	_view.get_texture().get_image().save_png(file)


static func _plain(code: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = code
	return m


static func _shapes(node: Node) -> Array[GeometryInstance3D]:
	var list: Array[GeometryInstance3D] = []
	if node is MeshInstance3D and (node as MeshInstance3D).is_visible_in_tree():
		var paint := (node as MeshInstance3D).material_override as ShaderMaterial
		if paint != null and paint.shader != null and paint.shader.resource_path.contains("halo"):
			(node as MeshInstance3D).visible = false  # (light round a lamp cannot be photographed)
		else:
			list.append(node)
	for child in node.get_children():
		list.append_array(_shapes(child))
	return list


## Every point of a shape where it stands now (as many as are needed to know how big it is).
static func _corners(shape: GeometryInstance3D) -> PackedVector3Array:
	var list := PackedVector3Array()
	var mesh: Mesh = (shape as MeshInstance3D).mesh
	var points := mesh.get_faces()
	for i in range(0, points.size(), maxi(1, points.size() / 3000)):
		list.append(shape.global_transform * points[i])
	return list
