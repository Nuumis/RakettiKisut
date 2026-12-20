extends Node3D
## A little studio for looking at the cats, away from the planets. Not a part
## of the game: start it on its own and it takes one picture.
##
##   godot --path . res://scripts/cat_studio.tscn -- --nosave --sheet=turn --shot=C:/pictures/cats.png
##
##   --sheet=turn      one cat from all sides, in three poses (--coat=N, --build=NAME)
##   --sheet=poses     every pose, from the side, the front and above
##   --sheet=steps     eight moments of one step (--pace=M: how fast)
##   --sheet=coats     all the cats of the game side by side
##   --sheet=builds    the five builds
##   --sheet=face      faces close up, with their moods
##   --shade           black shapes only; --night: in moonlight; --plain: without the picture book lines
##   --time            print how long it takes to make the cats

const Pal := preload("res://scripts/pal.gd")
const WalkingCat := preload("res://scripts/walking_cat.gd")
const Cast := preload("res://scripts/cat_cast.gd")
const CubeCat := preload("res://scripts/cube_cat.gd")
const Looks := preload("res://scripts/looks.gd")

const CELL := Vector2(0.70, 0.64)

var _args := {}
var _cats: Array = []


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		var parts := String(arg).trim_prefix("--").split("=", true, 1)
		_args[parts[0]] = parts[1] if parts.size() > 1 else ""
	if _args.has("time"):
		for build: String in WalkingCat.Shape.BUILDS:
			var began := Time.get_ticks_usec()
			var made: Dictionary = WalkingCat.Shape.of(build)
			print("%s: %.1f ms, %d corners, %d points" % [build, (Time.get_ticks_usec() - began) / 1000.0,
					made["mesh"].surface_get_array_index_len(0), made["mesh"].surface_get_array_len(0)])
	match _args.get("sheet", "turn"):
		"turn": _turn_sheet()
		"poses": _pose_sheet()
		"steps": _step_sheet()
		"coats": _coat_sheet()
		"builds": _build_sheet()
		"face": _face_sheet()
	_finish()


## Every cat of the game that looks like somebody.
func _cast() -> Array:
	var cast := []
	for list: Dictionary in [Cast.NAMED, Cast.KEEPERS]:
		for who: String in list:
			var look: Dictionary = (list[who] as Dictionary).duplicate()
			look.erase("rest")
			if who in ["Bipsu", "Verso"]:
				look.merge({"fur": Cast.MINT, "belly": Cast.MINT_BELLY, "feelers": true})
			cast.append(look)
	cast.append_array(Cast.BY_DAY + Cast.BY_NIGHT + Cast.CROWD)
	return cast


func _cat(look: Dictionary, at: Vector2, turned: float, pose := "stand", tipped := 0.0, size := 1.0) -> Node3D:
	var cat := WalkingCat.new()
	for part: String in look:
		cat.set(part, look[part])
	if _args.has("build") and not look.has("build"):
		cat.build = _args["build"]
	cat.sitting = pose != "stand" and pose != "walk"
	cat.rest = pose if cat.sitting else "sit"
	var holder := Node3D.new()
	holder.position = Vector3(at.x, at.y, 0.0)
	holder.rotation = Vector3(tipped, 0.0, 0.0)
	holder.scale = Vector3.ONE * size
	add_child(holder)
	cat.rotation.y = turned
	holder.add_child(cat)
	if tipped == 0.0:
		# The ground, seen from its edge: what sinks into it is not to be seen.
		var slab := MeshInstance3D.new()
		slab.mesh = BoxMesh.new()
		slab.mesh.size = Vector3(CELL.x * maxf(size * 0.7, 1.0), 0.03, 1.2)
		slab.material_override = WalkingCat.Mat.pair(Pal.GRASS)
		slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		slab.position = Vector3(at.x, at.y - 0.015, 0.0)
		add_child(slab)
	cat.set_process(false)
	cat._handed = 1.0
	cat._time = 3.0
	cat._bend()
	_cats.append(cat)
	return cat


## Camera at +z looking at -z: a cat turned by PI shows its face, by -PI/2 it walks to the right.
func _turn_sheet() -> void:
	var look := {}
	var row := 0
	for pose: String in ["stand", "walk", "sit"]:
		var views := [PI, PI * 0.75, PI * 0.5, PI * 0.25, 0.0]
		for i in views.size():
			var cat := _cat(look, Vector2(i * CELL.x, -row * CELL.y), views[i], pose)
			_stride(cat, pose, 0.3)
		var above := _cat(look, Vector2(5 * CELL.x, -row * CELL.y + 0.28), PI * 0.5, pose, PI * 0.5)
		_stride(above, pose, 0.3)
		row += 1


## Lets a cat walk on the spot until it is at this moment of its step.
func _stride(cat: Node3D, pose: String, moment: float, pace := 0.75) -> void:
	if pose != "walk":
		return
	cat.pace = pace
	cat._stride = 0.0
	for k in 400:
		var before: float = cat._stride
		cat._was = cat.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, pace / 60.0))
		cat._walk(1.0 / 60.0)
		if k > 200 and before < moment and cat._stride >= moment and cat._stride < moment + 0.3:
			break
	cat._bend()


func _pose_sheet() -> void:
	var poses := ["stand", "sit", "wash", "loaf", "sleep", "stretch"]
	for i in poses.size():
		_cat({}, Vector2(i * CELL.x, 0.0), PI * 0.5, poses[i])
		_cat({}, Vector2(i * CELL.x, -CELL.y), PI * 0.82, poses[i])
		_cat({}, Vector2(i * CELL.x, -CELL.y * 2.0 + 0.28), PI * 0.5, poses[i], PI * 0.5)


func _step_sheet() -> void:
	var pace := float(_args.get("pace", "0.75"))
	for i in 8:
		var cat := _cat({}, Vector2((i % 4) * CELL.x, -(i / 4) * CELL.y), PI * 0.5, "walk")
		_stride(cat, "walk", i / 8.0 + 0.02, pace)


func _coat_sheet() -> void:
	var cast := _cast()
	for i in cast.size():
		_cat(cast[i], Vector2((i % 7) * CELL.x, -(i / 7) * CELL.y), PI * 0.80, "sit" if (i + i / 7) % 2 == 1 else "stand")


func _build_sheet() -> void:
	var i := 0
	for build: String in WalkingCat.Shape.BUILDS:
		_cat({"build": build}, Vector2(i * CELL.x, 0.0), PI * 0.5)
		_cat({"build": build, "socks": Pal.WHITE, "bib": 0.6}, Vector2(i * CELL.x, CELL.y), PI * 0.75)
		_cat({"build": build}, Vector2(i * CELL.x, -CELL.y), PI * 0.82, "sit")
		_cat({"build": build}, Vector2(i * CELL.x, -CELL.y * 2.0), PI * 0.5, "sit")
		i += 1


func _face_sheet() -> void:
	var moods := [[], ["_meow", 0.5], ["_wiggle", 1.0], ["_shut", 0.45], ["sleepy", 1.0]]
	for i in moods.size():
		for row in 2:
			var cat := _cat({}, Vector2(i * CELL.x * 0.76, -row * CELL.y * 1.1), PI if row == 0 else PI * 0.7)
			if not moods[i].is_empty():
				cat.set(moods[i][0], moods[i][1])
			cat._bend()


func _finish() -> void:
	var low := Vector2(INF, INF)
	var high := -low
	for cat: Node3D in _cats:
		var at: Vector3 = cat.get_parent().position
		low = low.min(Vector2(at.x, at.y))
		high = high.max(Vector2(at.x, at.y))
	low -= Vector2(CELL.x * 0.6, 0.36 if _args.get("sheet", "turn") == "poses" else 0.06)
	high += Vector2(CELL.x * 0.5, CELL.y - 0.02)
	var wide := high - low
	var scaled := 2000.0 / wide.x
	var window := get_window()
	window.mode = Window.MODE_WINDOWED
	window.size = Vector2i(2000, int(wide.y * scaled))
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	window.position = Vector2i(4000, 3000)

	var camera := Camera3D.new()
	# From far away with a long lens, as in an artist's drawing.
	camera.fov = 14.0
	camera.position = Vector3((low.x + high.x) * 0.5, (low.y + high.y) * 0.5, wide.y * 0.5 / tan(deg_to_rad(7.0)))
	camera.near = 1.0
	camera.far = 100.0
	add_child(camera)
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color("b9d8b4")
	var world := WorldEnvironment.new()
	world.environment = sky
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, 32.0, 0.0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = camera.position.z + 4.0
	add_child(sun)
	if _args.has("night"):
		sky.background_color = Color("3a3560")
		RenderingServer.global_shader_parameter_set(&"world_tint", Vector3(0.50, 0.46, 0.72))
		sun.light_color = Color(0.75, 0.8, 1.0)
	if _args.has("shade"):
		var black := StandardMaterial3D.new()
		black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		black.albedo_color = Color.BLACK
		for shape: GeometryInstance3D in find_children("*", "MeshInstance3D", true, false):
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
		sheet.position = Vector3(0, 0, -2)
		camera.add_child(sheet)
	await get_tree().create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_args.get("shot", "user://cats.png"))
	get_tree().quit()


## Goes round all the cats of the planet where the game is running, and makes one
## sheet of pictures of them where they really live (--cats in dev.gd). `from` is
## "front", "side", "back" or "far" (as far off and as large as she often sees them),
## "talk" (each says something) or "copies" (one of them has eaten a magic banana).
static func visit(world: Node3D, from: String, file: String) -> void:
	var rig: Node3D = world.space.rig
	var camera: Camera3D = rig.camera
	rig.process_mode = Node.PROCESS_MODE_DISABLED
	world.space.player.visible = false
	var here: Node3D = world.space.here
	if from == "copies" and here.has_node("WanderCats"):
		# What the magic banana does: copies of one of the cats.
		var herd := here.get_node("WanderCats")
		herd.copy_nearest(herd.cats[0].cat.global_position, 60.0, 3)
		await world.get_tree().create_timer(1.5).timeout
	var found := here.find_children("*", "Node3D", true, false).filter(
			func(n: Node) -> bool: return (n.has_method("how_upright") or n is CubeCat) and n.is_visible_in_tree())
	var cell := Vector2i(320, 270) if found.size() > 12 else Vector2i(480, 400)
	var columns := mini(1920 / cell.x, maxi(1, found.size()))
	var sheet := Image.create_empty(columns * cell.x, ceili(float(found.size()) / columns) * cell.y, false, Image.FORMAT_RGB8)
	for i in found.size():
		var cat: Node3D = found[i]
		if from == "talk" and cat.has_method("say"):
			cat.say("Miau!", 1.0)
			cat.wiggle()
			await world.get_tree().create_timer(0.25).timeout
		for k in 5:
			var size := cat.global_basis.get_scale().x * (2.6 if cat is CubeCat else 1.0)
			var frame := cat.global_basis.orthonormalized()
			var way := Vector3(0.50, 0.30, -0.90)
			match from:
				"side": way = Vector3(1.0, 0.16, -0.05)
				"back": way = Vector3(-0.55, 0.5, 0.85)
				"talk", "copies": way = Vector3(0.35, 0.25, -1.45)
			camera.fov = 32.0 if from != "far" else 60.0
			var talking := from == "talk" or from == "copies"
			var middle := cat.global_position + frame.y * (0.55 if talking else 0.30) * size
			camera.global_position = middle + frame * way.normalized() * (7.0 if from == "far" else (4.0 if talking else 2.3) * size)
			camera.look_at(middle, frame.y)
			await RenderingServer.frame_post_draw
		var picture := world.get_viewport().get_texture().get_image()
		picture.convert(Image.FORMAT_RGB8)
		var high := picture.get_height() if from != "far" else cell.y
		var wide := high * cell.x / cell.y
		var part := picture.get_region(Rect2i((picture.get_width() - wide) / 2, (picture.get_height() - high) / 2, wide, high))
		part.resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(part, Rect2i(Vector2i.ZERO, cell), Vector2i(i % columns, i / columns) * cell)
	sheet.save_png(file)
