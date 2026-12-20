extends Node
## Makes the drawings of icon.gd into files, one by one and large, for make_ui.py
## to paint. Run it with ui/make_ui.py, which starts this by itself.

const Icon := preload("res://scripts/icon.gd")
const SIDE := 576


func _ready() -> void:
	var out := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--bake="):
			out = arg.trim_prefix("--bake=")
	var view := SubViewport.new()
	view.size = Vector2i(SIDE, SIDE)
	view.transparent_bg = true
	view.msaa_2d = Viewport.MSAA_8X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var icon := Icon.new()
	icon.flat = true
	# A margin all round, as some drawings reach a little over their edge.
	icon.position = Vector2.ONE * SIDE * 0.06
	icon.size = Vector2.ONE * SIDE * 0.88
	view.add_child(icon)
	for kind: String in Icon.all_kinds():
		icon.kind = kind
		for i in 3:
			await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png("%s/%s.png" % [out, kind])
	get_tree().quit()
