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
##   --sheet=gear      things to wear: --list=straw_red,chef+apron_white (+ puts several on one cat); --builds
##   --sheet=face      faces close up, with their moods
##   --sheet=paws      the poses with free front paws; with --builds one of them (--pose=NAME) for all five builds
##   --sheet=works     cats at work: every work once, or with --work=sweep (--act=stroke) one of them moment by
##                     moment: --frames=8 --every=0.15 --from=0 --across=8 --views=side,front,over,back
##                     --seat=chair --slope=0.5 --build=NAME, or --builds for one moment of all five;
##                     --rows=water:pour:0.55:0.3,fish:bite:0.7:0.6:chair  several works in one picture, eight
##                     moments of each (work:act:every:from:seat)
##                     --hello=0.1: it is greeting, from that moment on
##   --gear=scarf_red  puts these on (cat_gear.gd)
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
var _cell := CELL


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
		"gear": _gear_sheet()
		"poses": _pose_sheet()
		"steps": _step_sheet()
		"coats": _coat_sheet()
		"builds": _build_sheet()
		"face": _face_sheet()
		"paws": _paw_sheet()
		"works": _work_sheet()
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
	if _args.has("gear"):
		cat.gear = _args["gear"]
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


## Things to wear (--sheet=gear --list=straw_red,chef+apron_white): each from ahead, from behind and on a standing
## cat; with --builds on all five builds.
func _gear_sheet() -> void:
	var things := String(_args["list"]).split(",")
	var builds: Array = WalkingCat.Shape.BUILDS.keys() if _args.has("builds") else []
	var each := 5 if not builds.is_empty() else 3
	var across: int = maxi(1, 9 / each) * each
	for i in things.size():
		for k in each:
			var n := i * each + k
			var look := {"gear": String(things[i]).replace("+", ",")}
			if not builds.is_empty():
				look["build"] = builds[k]
			var pose: String = "sit" if not builds.is_empty() or k < 2 else "stand"
			_cat(look, Vector2((n % across) * CELL.x, -(n / across) * CELL.y), [PI * 0.82, PI * 0.18, PI * 0.62][k] if builds.is_empty() else PI * 0.82, pose)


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


## The poses of cats that use their paws: from the side, from ahead and from three quarters.
func _paw_sheet() -> void:
	var poses: Array = String(_args.get("pose", "upright,standing,chair,back_flat,back_steep,peek")).split(",")
	var builds := ["cat"]
	if _args.has("builds"):
		builds = WalkingCat.Shape.BUILDS.keys()
	var column := 0
	for pose: String in poses:
		for build: String in builds:
			for row in 4:
				var turned: float = [PI * 0.5, PI * 0.80, PI, 0.0][row]
				var cat := _cat({"build": build}, Vector2(column * CELL.x, -row * CELL.y * 1.24), turned, pose)
				_seat(cat, pose)
				if row == 0 and _args.has("numbers"):
					var breast: Transform3D = cat.breast()
					var skull: Transform3D = cat.skull()
					print("%-10s %-7s breast %s up %s  shoulder %s  skull %s  jaw %s  hips %s  tail %s  arm %.3f" % [pose, build, breast.origin, breast.basis.y,
							cat._places[WalkingCat.Bone.ARM_R], skull.origin, skull * (Vector3(0.0, -0.046, -0.104) * cat._head.scale.x), cat._places[0], cat._places[WalkingCat.Bone.TAIL],
							cat._offsets[WalkingCat.Bone.FOREARM_L].length() + cat._offsets[WalkingCat.Bone.HAND_L].length()])
			column += 1


## Cats at work.
const VIEWS := {"side": [PI * 0.5, 0.0], "front": [PI * 0.80, 0.16], "face": [PI, 0.16], "over": [PI * 0.86, 0.42], "back": [PI * 0.15, 0.30], "left": [-PI * 0.80, 0.16]}
## The act and the moment in it that shows each work best.
const BEST := {"wave": ["wave", 0.62], "sweep": ["stroke", 0.62], "knit": ["knit", 1.0], "read": ["read", 1.6], "paint": ["dab", 1.2], "drink": ["hold", 1.0],
	"accordion": ["play", 2.3], "stir": ["stir", 1.0], "throw": ["swing", 1.02], "lounge": ["lie", 2.0], "peek": ["look", 1.3],
	"hold": ["show", 1.5], "knead": ["knead", 0.9], "bake": ["out", 2.2], "sack": ["carry", 0.9],
	"water": ["pour", 2.4], "feed": ["throw", 1.4], "laundry": ["hang", 1.2], "tray": ["stand", 1.2], "sell": ["show", 1.4],
	"fish": ["bite", 3.0], "roast": ["hold", 1.2], "sauna": ["whisk", 1.5], "telescope": ["look", 3.0], "snooze": ["nap", 2.0],
	"chess": ["move", 1.9], "kite": ["hold", 1.0], "pram": ["rock", 1.0], "cheer": ["hurrah", 1.0], "dance": ["kick", 1.2],
	"box": ["sit", 1.0], "push": ["push", 3.2], "tail": ["chase", 1.0], "claw": ["pull", 1.2],
	"lantern": ["light", 2.0], "bubbles": ["blow", 2.6], "pounce": ["leap", 0.55], "fiddle": ["play", 2.0], "pass": ["pass", 1.8]}


func _work_sheet() -> void:
	_cell = Vector2(float(_args.get("cell", "0.86")), 0.84)
	var views: Array = String(_args.get("views", "side,front")).split(",")
	var jobs := []
	var across := int(_args.get("across", "8"))
	if _args.has("rows"):
		_args["work"] = ""
		for row: String in String(_args["rows"]).split(","):
			var said := row.split(":")
			for i in 8:
				jobs.append([said[0], said[1], float(said[3]) + i * float(said[2]), {}, 0.0, said[4] if said.size() > 4 else ""])
	elif _args.has("work"):
		var what: String = _args["work"]
		var best: Array = BEST.get(what, ["", 1.0])
		if _args.has("builds"):
			for build: String in WalkingCat.Shape.BUILDS:
				jobs.append([what, _args.get("act", best[0]), float(_args.get("from", str(best[1]))), {"build": build}])
			across = 5
		else:
			for i in int(_args.get("frames", "8")):
				# With --hello the act stands still where it is, and the greeting goes on.
				var later := i * float(_args.get("every", "0.15"))
				jobs.append([what, _args.get("act", best[0]), float(_args.get("from", "0")) + (0.0 if _args.has("hello") else later), {}, later])
	else:
		var cast := Cast.NAMED.values()
		for what: String in BEST:
			var look: Dictionary = (cast[(jobs.size() * 3) % cast.size()] as Dictionary).duplicate()
			look.erase("rest")
			jobs.append([what, BEST[what][0], BEST[what][1], look])
		across = 6
		for i in jobs.size():
			var name_ := Label3D.new()
			name_.text = jobs[i][0]
			name_.font_size = 60
			name_.pixel_size = 0.0011
			name_.outline_size = 0
			name_.modulate = Pal.COFFEE
			name_.position = Vector3((i % across) * _cell.x, -((i / across + 1) * views.size() - 1) * _cell.y - 0.118, 0.6)
			add_child(name_)
	for i in jobs.size():
		for v in views.size():
			var row := (i / across) * views.size() + v
			_worker(jobs[i], Vector2((i % across) * _cell.x, -row * _cell.y), VIEWS[views[v]])


## One cat at one moment of its work.
func _worker(job: Array, at: Vector2, view: Array) -> void:
	seed(4)
	var cat := WalkingCat.new()
	var look: Dictionary = job[3]
	for part: String in look:
		cat.set(part, look[part])
	if _args.has("build") and not look.has("build"):
		cat.build = _args["build"]
	if _args.has("gear"):
		cat.gear = _args["gear"]
	if _args.has("coat"):
		var coat: Dictionary = _cast()[int(_args["coat"])]
		for part: String in coat:
			cat.set(part, coat[part])
	cat.seat = "back" if job[0] in ["lounge", "snooze"] else ("peek" if job[0] == "peek" else String(_args.get("seat", job[5] if job.size() > 5 else "")))
	cat.slope = float(_args.get("slope", "0.0"))
	if _args.has("kind"):
		cat.tool_kind = _args["kind"]
	cat.work = job[0]
	var holder := Node3D.new()
	holder.position = Vector3(at.x, at.y, 0.0)
	holder.rotation = Vector3(view[1], 0.0, 0.0)
	add_child(holder)
	cat.rotation.y = view[0]
	holder.add_child(cat)
	cat.set_process(false)
	cat._handed = 1.0
	if job[0] == "hold":
		cat.hold(preload("res://scripts/decor.gd").held("lollipop"), WalkingCat.RIGHT, Transform3D(Basis(Vector3.UP, 0.3).scaled(Vector3.ONE * 1.1), Vector3.ZERO))
	var doing: WalkingCat.Work = cat._doing
	doing.dice.seed = 3
	doing.tempo = 1.0
	doing.time = 10.0
	if job[1] != "":
		doing.go(job[1])
		doing._mix = 1.0
	for k in int(job[2] * 30.0):
		cat._live(1.0 / 30.0)
		cat._bend()
	if _args.has("hello"):
		cat.greet()
		for k in int((float(_args["hello"]) + (job[4] if job.size() > 4 else 0.0)) * 30.0):
			cat._live(1.0 / 30.0)
			cat._bend()
	_cats.append(cat)
	var ground := MeshInstance3D.new()
	ground.mesh = CylinderMesh.new()
	ground.mesh.top_radius = _cell.x * 0.52
	ground.mesh.bottom_radius = _cell.x * 0.52
	ground.mesh.height = 0.02
	ground.mesh.radial_segments = 40
	ground.material_override = WalkingCat.Mat.pair(Pal.GRASS)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.position.y = -0.010
	if _args.has("shade"):
		ground.scale.y = 0.2
	if cat.seat == "chair":
		ground.position.y -= 0.12
		_seat(cat, "chair")
		cat.position.y -= 0.10
	elif cat.seat == "peek":
		_seat(cat, "peek")
	holder.add_child(ground)


## What it sits on or looks over.
func _seat(cat: Node3D, pose: String) -> void:
	if not pose in ["chair", "back_steep", "peek"]:
		return
	var bench := MeshInstance3D.new()
	bench.mesh = BoxMesh.new()
	bench.material_override = WalkingCat.Mat.pair(Pal.WOOD)
	cat.add_child(bench)
	match pose:
		"chair":
			bench.mesh.size = Vector3(0.34, 0.05, 0.24)
			bench.position = Vector3(0.0, -0.025, 0.0)
			cat.position.y += 0.10
		"peek":
			# (As high as it is from its hind feet to where its paws lie.)
			var deep: float = -cat._poses["peek"][WalkingCat.Poses.K.FOOT_LY] if cat.is_node_ready() else 0.45
			bench.mesh.size = Vector3(0.50, deep, 0.05)
			bench.position = Vector3(0.0, -deep * 0.5, 0.0)
			cat.position.y += deep
		"back_steep":
			# The cloth of a deck chair.
			bench.mesh.size = Vector3(0.36, 0.02, 0.36)
			bench.position = Vector3(0.0, 0.12, 0.17)
			bench.rotation.x = -deg_to_rad(57.0)
			cat.position.y += 0.05


func _finish() -> void:
	var low := Vector2(INF, INF)
	var high := -low
	for cat: Node3D in _cats:
		var at: Vector3 = cat.get_parent().position
		low = low.min(Vector2(at.x, at.y))
		high = high.max(Vector2(at.x, at.y))
	var sheet_: String = _args.get("sheet", "turn")
	low -= Vector2(_cell.x * (0.6 if sheet_ != "works" else 0.5), 0.36 if sheet_ == "poses" else (0.06 if sheet_ != "works" else (0.15 if _args.has("work") else 0.24)))
	high += Vector2(_cell.x * 0.5, _cell.y - 0.02 if sheet_ != "paws" else CELL.y * 1.22)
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
