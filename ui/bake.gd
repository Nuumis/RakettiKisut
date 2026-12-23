extends Node
## Makes the drawings of icon.gd, and photos of the models of those things that have
## one (photo.gd), into files, one by one and large, for make_ui.py to paint. Run it with
## ui/make_ui.py, which starts this by itself. --only=A,B: just these. --photo=TURN,TIP:
## photos of them all, seen that way, whatever their entries say (to try how they would look).

const Icon := preload("res://scripts/icon.gd")
const Photo := preload("res://ui/photo.gd")
const SIDE := 576


var _idle := 0.0


## A mistake in a script would otherwise leave this standing for ever.
func _process(delta: float) -> void:
	_idle += delta
	if _idle > 12.0:
		print("STOPPED: one of the pictures did not get ready")
		get_tree().quit(1)


func _ready() -> void:
	var out := ""
	var only: Array = []
	var attempt: Array = []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--bake="):
			out = arg.trim_prefix("--bake=")
		elif arg.begins_with("--only="):
			only = Array(arg.trim_prefix("--only=").split(",", false))
		elif arg.begins_with("--photo="):
			attempt = Array(arg.trim_prefix("--photo=").split_floats(","))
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
	var photo := Photo.new()
	add_child(photo)
	for kind: String in Icon.all_kinds():
		if not only.is_empty() and not kind in only:
			continue
		if not attempt.is_empty() and Photo.Items.ITEMS.has(kind):
			Photo.Items.ITEMS[kind] = (Photo.Items.ITEMS[kind] as Dictionary).merged({"photo": attempt}, true)
		_idle = 0.0
		if Photo.has_photo(kind):
			await photo.shoot(kind, "%s/%s" % [out, kind])
			continue
		icon.kind = kind
		for i in 3:
			await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png("%s/%s.png" % [out, kind])
	get_tree().quit()
