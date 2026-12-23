extends Node3D
## (talot) A mirror in which the hero really sees herself, for the price of drawing her once more (and only while she
## stands before it): behind the glass there is a hollow, and in it everything she is made of is shown a second time,
## the wrong way round. No second camera is needed, so it works in the browser as well.
##
##     var mirror := MirrorTwin.new()          # on the glass, at the height of its lower edge; -Z out of it, to her
##     mirror.world = world
##     mirror.wide = 1.1; mirror.high = 1.9    # the opening in the wall (its top may be round: that is up to the wall)
##     mirror.deep = 1.35                      # how deep the hollow behind it is: from so far away she sees herself
##     add_child(mirror)
##
## The wall round the opening and the hollow itself (paint it like the room before it, a little paler) are the house's.
## Whoever owns the mirror may set `on` to false.

const Painted := preload("res://scripts/painted.gd")

var world
var wide := 1.1
var high := 1.9
var deep := 1.35
var on := true

var _twins := []   # [the shape of hers, its double, the mesh it had, its material]
var _look_again := 0.0
var _shown := false


func _ready() -> void:
	# The glass: a breath of blue and two streaks of light.
	var it := MeshInstance3D.new()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x := wide * 0.5
	for s: Array in [[Vector2(-x * 0.86, high * 0.62), Vector2(-x * 0.1, high * 0.93), 0.13, 0.32], [Vector2(-x * 0.86, high * 0.42), Vector2(x * 0.32, high * 0.9), 0.05, 0.26], [Vector2(x * 0.3, high * 0.1), Vector2(x * 0.88, high * 0.34), 0.07, 0.2]]:
		var a: Vector2 = s[0]
		var b: Vector2 = s[1]
		var w := Vector2(-(b - a).normalized().y, (b - a).normalized().x) * float(s[2]) * 0.5
		var corners := [a - w, a + w * 0.6, b + w, a - w, b + w, b - w * 0.6]
		for p: Vector2 in corners:
			tool.set_color(Color(1.0, 1.0, 0.94, s[3]))
			tool.add_vertex(Vector3(p.x, p.y, 0.0))
	it.mesh = tool.commit()
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.vertex_color_use_as_albedo = true
	glass.vertex_color_is_srgb = true
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	it.material_override = glass
	it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	it.visibility_range_end = 9.0
	it.position.z = -0.012
	add_child(it)
	process_priority = 60  # when she, her skirt and her hair have been moved


func _exit_tree() -> void:
	_forget()


## Does somebody at this place (in the world) see herself?
func sees(at: Vector3) -> bool:
	var p := to_local(at)
	return p.z < 0.05 and p.z > -deep + 0.12 and absf(p.x) < wide * 0.5 + 0.9 and absf(p.y) < 1.4


func _process(delta: float) -> void:
	var girl: Node3D = world.player if world != null else null
	var can: bool = on and girl != null and girl.is_inside_tree() and is_visible_in_tree() and girl.girl.is_visible_in_tree() and sees(girl.global_position)
	if can:
		can = to_local(get_viewport().get_camera_3d().global_position).z < 0.0
	if not can:
		if _shown:
			_forget()
		return
	_look_again -= delta
	if not _shown or _look_again <= 0.0:
		_look_again = 0.3
		_find(girl.girl)
	_shown = true
	# Mirrored in the plane of the glass.
	var n := global_basis.z.normalized()
	var turn := Basis(Vector3.RIGHT - n * 2.0 * n.x, Vector3.UP - n * 2.0 * n.y, Vector3.BACK - n * 2.0 * n.z)
	var over := Transform3D(turn, n * 2.0 * n.dot(global_position))
	for twin: Array in _twins:
		var of: MeshInstance3D = twin[0]
		if not is_instance_valid(of) or of.mesh != twin[2] or of.material_override != twin[3]:
			_look_again = 0.0
			continue
		RenderingServer.instance_set_transform(twin[1], over * of.global_transform)
		RenderingServer.instance_set_visible(twin[1], of.is_visible_in_tree())


func _find(girl: Node3D) -> void:
	var now := []
	for it: MeshInstance3D in girl.find_children("*", "MeshInstance3D", true, false):
		if it.mesh != null and it.is_visible_in_tree():
			now.append(it)
	var same := now.size() == _twins.size()
	for i in (now.size() if same else 0):
		same = same and is_instance_valid(_twins[i][0]) and now[i] == _twins[i][0] and now[i].mesh == _twins[i][2] and now[i].material_override == _twins[i][3]
	if same:
		return
	_forget()
	for it: MeshInstance3D in now:
		var twin := RenderingServer.instance_create2(it.mesh.get_rid(), get_world_3d().scenario)
		RenderingServer.instance_geometry_set_cast_shadows_setting(twin, RenderingServer.SHADOW_CASTING_SETTING_OFF)
		if it.material_override != null:
			RenderingServer.instance_geometry_set_material_override(twin, it.material_override.get_rid())
		for k in it.mesh.get_surface_count():
			var own := it.get_surface_override_material(k)
			if own != null:
				RenderingServer.instance_set_surface_override_material(twin, k, own.get_rid())
		var skin := it.get_skin_reference()
		if skin != null:
			RenderingServer.instance_attach_skeleton(twin, skin.get_skeleton())
		RenderingServer.instance_set_extra_visibility_margin(twin, 0.6)
		_twins.append([it, twin, it.mesh, it.material_override])


func _forget() -> void:
	for twin: Array in _twins:
		RenderingServer.free_rid(twin[1])
	_twins.clear()
	_shown = false
