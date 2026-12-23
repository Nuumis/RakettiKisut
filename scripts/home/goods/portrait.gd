extends "res://scripts/home/goods/thing.gd"
## A painting of her in a golden frame, in the clothes she had on when it was painted. □ paints a new
## one, as she is now. (The place is the middle of it on a wall.)

const SHADER := preload("res://shaders/home_portrait.gdshader")
const SIZE := Vector2(0.56, 0.70)

var _canvas: ShaderMaterial
var _view: SubViewport
var _girl: Node3D
var _shows := 0.0     # how far the brush has come
var _since := 0.0


func set_up() -> void:
	part(paint_frame)
	var canvas := MeshInstance3D.new()
	var flat := QuadMesh.new()
	flat.size = SIZE
	canvas.mesh = flat
	canvas.position.z = 0.016
	canvas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_canvas = ShaderMaterial.new()
	_canvas.shader = SHADER
	canvas.material_override = _canvas
	add_child(canvas)
	var worn: Variant = Game.extra.get("portrait")
	_paint_her(worn if worn is Dictionary else Game.wearing)
	_shows = 1.0
	var down: float = room.ground - in_room().origin.y
	spot(Vector3(0.0, down, 1.15), func() -> String: return "[E]  Maalaa uusi kuva" if _shows >= 1.0 else "", func(_who: Node) -> void:
		Game.extra["portrait"] = Game.wearing.duplicate()
		_paint_her(Game.wearing)
		_shows = 0.0
		Tones.play("home_blow", -14.0, 0.9), Vector2(0.25, 0.1), 0.6)


## A small world of its own with only her in it: her picture is taken, and then she goes from there again.
func _paint_her(wearing: Dictionary) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _view == null:
		_view = SubViewport.new()
		_view.size = Vector2i(SIZE * 720.0)
		_view.own_world_3d = true
		_view.transparent_bg = true
		_view.msaa_3d = Viewport.MSAA_4X
		add_child(_view)
		var sun := DirectionalLight3D.new()
		sun.basis = Basis.looking_at(Vector3(-0.55, -0.55, 0.75).normalized())
		_view.add_child(sun)
		var camera := Camera3D.new()
		camera.fov = 24.0
		camera.position = Vector3(0.0, 0.86, -1.95)
		camera.basis = Basis.looking_at(Vector3(0.0, -0.045, 1.0), Vector3.UP)
		_view.add_child(camera)
		_canvas.set_shader_parameter(&"her_picture", _view.get_texture())
	if _girl != null:
		_girl.queue_free()
	_girl = (load("res://scripts/girl.gd") as GDScript).new()
	_girl.look = her.girl.look
	_girl.rotation.y = -0.22
	_view.add_child(_girl)
	_girl.set_outfit(wearing)
	_girl.pose_as(func(_t: float, _g: Node3D) -> Dictionary:
		return {"pose": [0.0, 0.0, 0.0, 0.0, 0.42, 0.42, -0.18, -0.18, 1.0, 1.0, 0.03, 0.0], "head": Vector3(0.06, 0.12, 0.07), "laugh": true, "gaze": Vector2.ZERO, "tail": 0.6}, 0.05)
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_since = 0.0


func _process(delta: float) -> void:
	if _girl != null:
		_since += delta
		if _since > 0.6:
			_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
			_girl.queue_free()
			_girl = null
	if _view != null:
		_canvas.set_shader_parameter(&"ready", 1.0 if _since > 0.4 else 0.0)
	if _since > 0.4 or _view == null:
		_shows = move_toward(_shows, 1.0, delta * 0.7)
	_canvas.set_shader_parameter(&"fresh", _shows)


static func paint_frame(p: Paint) -> void:
	var half := SIZE * 0.5
	p.add(Paint.block(Vector3(SIZE.x + 0.06, SIZE.y + 0.06, 0.020), 0.004), Transform3D(Basis(), Vector3(0.0, 0.0, 0.002)), NUT)
	for side: float in [-1.0, 1.0]:
		p.add(Paint.bar([Vector3(side * (half.x + 0.025), -half.y - 0.055, 0.022), Vector3(side * (half.x + 0.025), half.y + 0.055, 0.022)], 0.062, 0.040, Vector3.BACK, 0.016), Transform3D.IDENTITY, GOLD, 0.6)
		p.add(Paint.bar([Vector3(-half.x - 0.055, side * (half.y + 0.025), 0.022), Vector3(half.x + 0.055, side * (half.y + 0.025), 0.022)], 0.062, 0.042, Vector3.BACK, 0.016), Transform3D.IDENTITY, GOLD, 0.6)
		for up: float in [-1.0, 1.0]:
			p.add(Paint.plate(Paint.round_edge(0.056, 40, 8, 0.008), 0.030, 0.010), Transform3D(Basis(), Vector3(side * (half.x + 0.025), up * (half.y + 0.025), 0.040)), GOLD)
			p.add(Paint.ball(0.017, 10, 7), Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.6)), Vector3(side * (half.x + 0.025), up * (half.y + 0.025), 0.057)), Join.VELVET)
		p.add(Paint.plate([Vector2(-0.040, 0.0), Vector2(0.040, 0.0), Vector2(0.006, 0.070), Vector2(-0.006, 0.070)], 0.026, 0.009), Transform3D(Basis(Vector3.BACK, side * -0.25), Vector3(side * 0.075, half.y + 0.050, 0.026)), GOLD)
	p.add(Paint.plate(Paint.heart(0.055), 0.020, 0.007), Transform3D(Basis(), Vector3(0.0, half.y + 0.030, 0.048)), Join.VELVET)


## For the shop: the frame with a child with a cat's ears painted in it.
static func paint_whole(p: Paint) -> void:
	paint_frame(p)
	var layer := func(outline: Array, x: float, y: float, up: int, colors: Array) -> void:
		p.add(Paint.plate(outline, 0.008, 0.002), Transform3D(Basis(), Vector3(x, y, 0.014 + up * 0.004)), colors)
	var hair := [Color("6b4334"), Color("4a2d28")]
	layer.call(Paint.round_rect(SIZE.x, SIZE.y, 0.01, 2), 0.0, 0.0, 0, [Color("7db7b0"), Color("55908f")])
	layer.call(Paint.round_edge(0.235, 36, 9, 0.010), 0.0, 0.03, 1, [Color("ffe3a4"), Color("d9b673")])
	layer.call([Vector2(-0.20, -0.14), Vector2(-0.09, 0.02), Vector2(0.09, 0.02), Vector2(0.20, -0.14)], 0.0, -0.205, 2, Join.VELVET)
	layer.call(Paint.round_edge(0.165, 30), 0.0, 0.040, 2, hair)
	for side: float in [-1.0, 1.0]:
		layer.call([Vector2(side * 0.03, 0.10), Vector2(side * 0.145, 0.045), Vector2(side * 0.135, 0.215)], 0.0, 0.045, 2, hair)
		layer.call(Paint.round_edge(0.050, 18).map(func(v: Vector2) -> Vector2: return Vector2(v.x, v.y * 1.8)), side * 0.185, -0.055, 2, hair)
	layer.call(Paint.round_edge(0.130, 28).map(func(v: Vector2) -> Vector2: return Vector2(v.x * 1.02, v.y * 0.88)), 0.0, 0.0, 3, [Color("f8d9c0"), Color("d5a992")])
	layer.call([Vector2(-0.142, 0.0), Vector2(-0.110, -0.030), Vector2(-0.05, 0.012), Vector2(0.0, -0.018), Vector2(0.05, 0.012), Vector2(0.110, -0.030), Vector2(0.142, 0.0), Vector2(0.10, 0.09), Vector2(0.0, 0.115), Vector2(-0.10, 0.09)], 0.0, 0.055, 4, hair)
	for side: float in [-1.0, 1.0]:
		layer.call(Paint.round_edge(0.017, 14).map(func(v: Vector2) -> Vector2: return Vector2(v.x, v.y * 1.4)), side * 0.054, -0.012, 4, Pal.DARK)
		layer.call(Paint.round_edge(0.020, 14).map(func(v: Vector2) -> Vector2: return Vector2(v.x, v.y * 0.6)), side * 0.088, -0.046, 4, ROSE)
	p.add(Paint.tube([Vector3(-0.024, -0.052, 0.036), Vector3(0.0, -0.064, 0.036), Vector3(0.024, -0.052, 0.036)], 0.005, 5, 3), Transform3D.IDENTITY, Join.VELVET)
