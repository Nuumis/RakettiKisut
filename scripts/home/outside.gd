extends Node
## What is seen through the windows of her home: the planet where the house stands. When she
## goes in, four pictures of it are taken from the place of the house, one toward each side, and
## the glass (home_pane.gdshader) shows them as if they were far away. They are taken only
## once, so windows cost nothing while she is at home.

const PANE := preload("res://shaders/home_pane.gdshader")
const SIZE := 768
## From this high above the ground: over the bushes and fences near the house.
const EYE := 4.6
## In the order of the pictures in the shader: ahead (-Z), right (+X), behind, left.
const TURNS := [0.0, -90.0, 180.0, 90.0]
const NAMES := [&"ahead", &"right", &"behind", &"left"]

## The material of all the glass.
var glass := ShaderMaterial.new()

var _views: Array[SubViewport] = []


func _init() -> void:
	glass.shader = PANE


## Takes the pictures at the end of this frame. `frame`: where the house stands, its -Z being the front.
func take(frame: Transform3D) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _views.is_empty():
		for k in 4:
			var view := SubViewport.new()
			view.size = Vector2i(SIZE, SIZE) if not Controls.light else Vector2i(SIZE, SIZE) / 2
			view.render_target_update_mode = SubViewport.UPDATE_DISABLED
			view.msaa_3d = Viewport.MSAA_2X
			view.positional_shadow_atlas_size = 0
			var camera := Camera3D.new()
			camera.fov = 90.0
			camera.near = 0.6
			camera.far = 4000.0
			view.add_child(camera)
			add_child(view)
			_views.append(view)
			glass.set_shader_parameter(NAMES[k], view.get_texture())
	for k in 4:
		var camera: Camera3D = _views[k].get_child(0)
		camera.global_transform = Transform3D(frame.basis.rotated(frame.basis.y, deg_to_rad(TURNS[k])), frame.origin + frame.basis.y * EYE)
		camera.current = true
		_views[k].render_target_update_mode = SubViewport.UPDATE_ONCE
	glass.set_shader_parameter(&"taken", 1.0)
