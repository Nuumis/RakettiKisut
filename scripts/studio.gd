extends Node3D
## A studio for looking at models, away from the planets: it starts in a couple of
## seconds and takes one picture. Not a part of the game.
##
##   godot --path . res://scripts/studio.tscn -- --nosave --model=fox,deer --shot=C:/pictures/fox.png
##
##   --model=A,B       sculpted models (models/), each in a row: front, three-quarter, side, from behind, back, above
##   --make=FILE:NAME  what the static function NAME() of a script gives: a Node3D, or an Array of them (a row
##                     each), or a Dictionary of name -> Node3D. FILE is e.g. res://scripts/decor.gd
##   --with=A,B        words handed to that function
##   --row             each one only once, from three-quarters, side by side (--across=N in a row)
##   --turn=DEG        with --row: how it stands (180 looks at the camera; default 145)
##   --wait=S          let it live this long first (default 0.4)
##   --frames=N        N pictures, --every=S seconds apart (NAME_00.png ...), to see how it moves
##   --shade           black shapes only; --night: in moonlight; --plain: without the picture book lines
##   --near            half as wide a cell: bigger pictures of the thing itself
##   --person          the girl beside each row, to compare the size
##   --sheet=NAME      goes to CatStudio (cat_studio.gd) instead, which is the same for cats only

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Looks := preload("res://scripts/looks.gd")

const VIEWS := [180.0, 135.0, 90.0, 35.0, 0.0]

var _args := {}
var _rows: Array = []    # each: {"name", "views": [Node3D...]}


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		var parts := String(arg).trim_prefix("--").split("=", true, 1)
		_args[parts[0]] = parts[1] if parts.size() > 1 else ""
	if _args.has("sheet"):
		get_tree().change_scene_to_file.call_deferred("res://scripts/cat_studio.tscn")
		return
	var made := {}
	if _args.has("model"):
		for model: String in String(_args["model"]).split(",", false):
			made[model] = func() -> Node3D:
				var clay := load("res://scripts/clay.gd")
				return clay.body(model) if not (clay.mesh(model).get_meta("bones") as Array).is_empty() else clay.still(null, model)
	if _args.has("make"):
		var at := String(_args["make"]).rfind(":")
		var script: GDScript = load(String(_args["make"]).left(at))
		var words: Array = Array(String(_args.get("with", "")).split(",", false))
		var make := Callable(script, String(_args["make"]).substr(at + 1)).bindv(words)
		var first: Variant = make.call()
		var several: Dictionary = first if first is Dictionary else {}
		if first is Array:
			for i in first.size():
				several["%d" % i] = first[i]
		if several.is_empty():
			made["0"] = make
		for key: String in several:
			made[key] = func() -> Node3D:
				var again: Variant = make.call()
				return again[key] if again is Dictionary else again[int(key)]
	_stage(made)
	_finish()


## Puts every model on its own bit of ground.
func _stage(made: Dictionary) -> void:
	var big := Vector3.ZERO
	for key: String in made:
		var one: Node3D = made[key].call()
		add_child(one)
		var box := _room(one, one.global_transform.affine_inverse())
		big = big.max(Vector3(maxf(absf(box.position.x), absf(box.end.x)), box.end.y, maxf(absf(box.position.z), absf(box.end.z))))
		one.free()
	var wide := maxf(big.x, big.z) * 2.0 * (0.72 if _args.has("near") else 1.08)
	var high := maxf(big.y, wide * 0.3) * 1.14
	var at := Vector2.ZERO
	if _args.has("row"):
		var across := int(_args.get("across", str(mini(made.size(), 8))))
		for key: String in made:
			_put(made[key].call(), at, float(_args.get("turn", "145")), 0.0, Vector2(wide, high))
			at.x += wide
			if roundi(at.x / wide) >= across:
				at = Vector2(0.0, at.y - high)
	else:
		for key: String in made:
			for turn: float in VIEWS:
				_put(made[key].call(), at, turn, 0.0, Vector2(wide, high))
				at.x += wide
			_put(made[key].call(), at + Vector2(0.0, wide * 0.5), 90.0, 90.0, Vector2(wide, high))
			if _args.has("person"):
				_put(load("res://scripts/girl.gd").new(), at + Vector2(wide, 0.0), 150.0, 0.0, Vector2(wide, high))
			at = Vector2(0.0, at.y - maxf(high, wide * 1.02))
	set_meta("cell", Vector2(wide, high))


var _holders: Array[Node3D] = []
var _low := Vector2(INF, INF)
var _high := -_low


func _put(thing: Node3D, at: Vector2, turn: float, tipped: float, cell: Vector2) -> void:
	var holder := Node3D.new()
	holder.position = Vector3(at.x, at.y, 0.0)
	holder.rotation_degrees = Vector3(tipped, 0.0, 0.0)
	holder.set_meta("tipped", tipped)
	_holders.append(holder)
	add_child(holder)
	thing.rotation_degrees.y += turn
	holder.add_child(thing)
	if tipped == 0.0:
		# The ground, seen from its edge: what sinks into it is not to be seen.
		var slab := MeshInstance3D.new()
		slab.mesh = BoxMesh.new()
		slab.mesh.size = Vector3(cell.x, cell.y * 0.03, cell.x)
		slab.material_override = Mat.pair(Pal.GRASS)
		slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		slab.position = Vector3(at.x, at.y - cell.y * 0.015, 0.0)
		slab.set_meta("ground", true)
		add_child(slab)
	_low = _low.min(at - Vector2(cell.x * 0.5, cell.y * 0.04 if tipped == 0.0 else cell.x * 0.5))
	_high = _high.max(at + Vector2(cell.x * 0.5, cell.y * 0.97 if tipped == 0.0 else cell.x * 0.5))


## The box round everything that shows in `node`.
func _room(node: Node, to: Transform3D) -> AABB:
	var box := AABB()
	var shape := node as VisualInstance3D
	if shape != null and not shape is Light3D and shape.visible:
		box = to * shape.global_transform * (shape.mesh.get_aabb() if shape is MeshInstance3D and shape.mesh != null else shape.get_aabb())
	for child in node.get_children():
		var other := _room(child, to)
		if other.size != Vector3.ZERO:
			box = other if box.size == Vector3.ZERO else box.merge(other)
	return box


func _finish() -> void:
	var wide := _high - _low
	var scaled := minf(2000.0 / wide.x, 2000.0 / wide.y)
	var window := get_window()
	window.mode = Window.MODE_WINDOWED
	window.size = Vector2i(wide * scaled)
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	window.position = Vector2i(4000, 3000)
	var camera := Camera3D.new()
	# From far away with a long lens, as in an artist's drawing.
	camera.fov = 14.0
	camera.position = Vector3((_low.x + _high.x) * 0.5, (_low.y + _high.y) * 0.5, wide.y * 0.5 / tan(deg_to_rad(7.0)))
	# Those at the edges turn a little, so that each is seen from the side it should be.
	for holder in _holders:
		if holder.get_meta("tipped") == 0.0:
			holder.rotation.y = atan2(camera.position.x - holder.position.x, camera.position.z)
	camera.near = camera.position.z * 0.2
	camera.far = camera.position.z * 3.0
	add_child(camera)
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color("cfe3c4")
	var world := WorldEnvironment.new()
	world.environment = sky
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, 32.0, 0.0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = camera.position.z * 1.4
	add_child(sun)
	if _args.has("night"):
		sky.background_color = Color("3a3560")
		RenderingServer.global_shader_parameter_set(&"world_tint", Vector3(0.50, 0.46, 0.72))
		sun.light_color = Color(0.75, 0.8, 1.0)
	if _args.has("shade"):
		var black := StandardMaterial3D.new()
		black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		black.albedo_color = Color.BLACK
		for shape: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
			if shape.has_meta("ground"):
				shape.visible = false
			shape.material_override = black
		sky.background_color = Color.WHITE
	elif not _args.has("plain"):
		RenderingServer.global_shader_parameter_set(&"look_edge", Looks.LOOKS["book"]["edge"])
		var sheet := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(2, 2)
		quad.flip_faces = true
		sheet.mesh = quad
		var m := ShaderMaterial.new()
		m.shader = Looks.BRUSH
		m.render_priority = -128
		# The lens is long: the lines are measured against how far the camera is.
		m.set_shader_parameter(&"line", 0.8)
		m.set_shader_parameter(&"light", 0.1)
		m.set_shader_parameter(&"thick", 1.6)
		sheet.material_override = m
		sheet.extra_cull_margin = 16384.0
		sheet.position = Vector3(0, 0, -camera.near * 1.5)
		camera.add_child(sheet)
	await get_tree().create_timer(float(_args.get("wait", "0.4"))).timeout
	var file: String = _args.get("shot", "user://studio.png")
	var many := int(_args.get("frames", "1"))
	for k in many:
		await RenderingServer.frame_post_draw
		var to := file if many == 1 else file.get_basename() + "_%02d.png" % k
		print("shot: ", to, " -> ", error_string(get_viewport().get_texture().get_image().save_png(to)))
		if k < many - 1:
			await get_tree().create_timer(float(_args.get("every", "0.1"))).timeout
	get_tree().quit()
