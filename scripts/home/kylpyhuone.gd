extends "res://scripts/home/room.gd"
## Kylpyhuone: a tub on cat's paws with foam up to her chin and a duck, a sink where she brushes her teeth and
## sees it in the mirror, and a little stove that keeps the towels warm.

const Props := preload("res://scripts/props.gd")
const Bath := preload("res://scripts/home/bath.gd")
const Mirror := preload("res://scripts/home/mirror.gd")
const BUBBLE := preload("res://shaders/home_bubble.gdshader")

const WOOD := [Color("c79058"), Color("8f5f3d")]
const SEA := [Color("6fa9a3"), Color("4a7a79")]
const CHINA := [Color("fdf8ec"), Color("d3c9b6")]
const IRON := [Color("5b5257"), Color("3b343b")]
const WATER := [Color("a9dfd9"), Color("76b7ba")]
const FOAM := [Color("ffffff"), Color("d9e6ee")]
const CORAL := [Color("ea8a72"), Color("b75d50")]

const SINK := 0.25      # along wall 0
const STOVE := -0.70    # along wall 1
const BUBBLES := 16
const DROPS := 18

var _tub: Node3D
var _bath: Bath
var _foam: Node3D
var _suds := 0.35
var _duck: Node3D
var _duck_hop := 0.0
var _bubbles: MultiMesh
var _drops: MultiMesh
var _since := 9.0       # since she last splashed
var _mirror: Mirror
var _stream: Node3D
var _runs := 0.0
var _fire: OmniLight3D
var _time := 0.0


func _init() -> void:
	super()
	corners = Plan.KYLPYHUONE
	high = 3.2
	walls_look = {"color": [Color("eef2df"), Color("b7c9bd")], "kind": 3, "figure": 5, "cell": 0.24, "a": [Color("7fb3ac"), Color("55827f")], "b": [Color("f0b69a"), Color("c1836c")],
			"dado": 0.0, "ceiling": [Color("efe6cd"), Color("bfae90")]}
	floor_look = {"color": [Color("f2ead2"), Color("bfae93")], "a": [Color("8fbdb2"), Color("5f8b84")], "kind": 1, "cell": 0.34, "turned": PI * 0.25}
	windows = [{"wall": 3, "u": 0.0, "wide": 1.2, "low": 1.2, "top": 2.4, "arch": 0.6, "deep": 0.4, "frost": 0.8}]


func furnish() -> void:
	_build_tub()
	await home.breathe()
	_build_sink()
	_build_stove()
	await home.breathe()
	_build_laundry()
	_build_rest()
	await home.breathe()
	await _sell()


## What else she can buy for this room (scripts/home/goods/).
func _sell() -> void:
	sample_book(on_wall(2, 0.24, 1.50), Vector3(-7.0, 2.1, 3.3), Vector3(-11.6, 1.0, 3.5))
	offer("furn_ducks", on_wall(3, 0.0, 0.0, 0.70), preload("res://scripts/home/goods/ducks.gd"))
	await home.breathe()
	offer("furn_bubbles", on_wall(0, -1.28), preload("res://scripts/home/goods/bubbles.gd"))
	await home.breathe()
	offer("furn_fishmobile", Transform3D(Basis(), Vector3(-9.62, high, 2.02)), preload("res://scripts/home/goods/fish_mobile.gd"))
	await home.breathe()
	offer("furn_snapper", on_floor(-6.98, 3.62, 45.0), preload("res://scripts/home/goods/snapper.gd"))
	await home.breathe()
	offer("furn_goldfish", on_floor(-11.27, 3.13, 180.0), preload("res://scripts/home/goods/goldfish.gd"))
	await home.breathe()


func _build_tub() -> void:
	var at := on_wall(3, 0.0, 0.0, 0.70)
	Join.clay(paint, "home_tub", at)
	var pool := []
	for k in 28:
		var a := k * TAU / 28.0
		pool.append(Vector2(cos(a) * 0.712 + 0.01, sin(a) * 0.334))
	paint.add(Paint.plate(pool, 0.012, 0.003), at * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.434, 0.0)), WATER)
	# The tap at her feet, with a warm and a cold wheel.
	paint.add(Paint.tube([Vector3(-0.96, 0.0, 0.0), Vector3(-0.965, 0.45, 0.0), Vector3(-0.945, 0.74, 0.0), Vector3(-0.83, 0.84, 0.0), Vector3(-0.71, 0.80, 0.0), Vector3(-0.68, 0.70, 0.0)], 0.026, 8, 3), at, Join.BRASS)
	paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.065, 0.0), Vector2(0.055, 0.03), Vector2(0.026, 0.05)], 12), at * Transform3D(Basis(), Vector3(-0.96, 0.0, 0.0)), Join.BRASS)
	for side: float in [-1.0, 1.0]:
		paint.add(Paint.tube([Vector3(-0.955, 0.62, 0.0), Vector3(-0.945, 0.635, side * 0.10)], 0.016, 6, 2), at, Join.BRASS)
		var wheel := at * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-0.945, 0.635, side * 0.115))
		for k in 3:
			paint.add(Paint.bar([Vector3(cos(k * PI / 3.0), 0.0, sin(k * PI / 3.0)) * -0.045, Vector3(cos(k * PI / 3.0), 0.0, sin(k * PI / 3.0)) * 0.045], 0.018, 0.018, Vector3.UP, 0.006), wheel, CHINA)
		paint.add(Paint.ball(0.017, 8, 5), at * Transform3D(Basis(), Vector3(-0.945, 0.635, side * 0.132)), Join.VELVET if side < 0.0 else Pal.CLOTH["SKY"])
	# A board across the foot of it with a sponge, a brush and a soap in the shape of a heart.
	var board := at * Transform3D(Basis(Vector3.BACK, 0.16), Vector3(-0.56, 0.505, 0.0))
	paint.add(Paint.block(Vector3(0.19, 0.026, 0.80), 0.009), board, WOOD, 0.8)
	paint.add(Paint.cushion(Vector3(0.13, 0.055, 0.17), 0.006, 0.020, 3), board * Transform3D(Basis(Vector3.UP, 0.3), Vector3(0.0, 0.040, 0.20)), Pal.YELLOW)
	paint.add(Paint.plate(Paint.heart(0.10), 0.03, 0.010), board * Transform3D(Basis(Vector3.UP, -0.5) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.01, 0.029, -0.22)), CORAL)
	ground_under(Vector2(1.7, 0.86), on_wall(3, 0.0, 0.0, 0.70))
	paint.group = 3
	solid(Vector3(1.66, 0.62, 0.86), on_wall(3, 0.0, 0.0, 0.70))
	_tub = Node3D.new()
	_tub.transform = at
	add_child(_tub)
	note_loose(_tub, 3)
	_foam = Node3D.new()
	_foam.position = Vector3(0.0, 0.438, 0.0)
	_tub.add_child(_foam)
	part(_paint_foam, Transform3D.IDENTITY, _foam)
	_duck = Node3D.new()
	_duck.position = Vector3(-0.12, 0.44, 0.07)
	_tub.add_child(_duck)
	part(_paint_duck, Transform3D.IDENTITY, _duck)
	# She sits at the high end and looks toward the tap.
	var node := Node3D.new()
	node.position = Vector3(0.30, 0.150, 0.0)
	_tub.add_child(node)
	_bath = Bath.new()
	_bath.name = "Rest"
	_bath.pose = "floor"
	_bath.seats = [[Vector3(0.0, 0.012, 0.0), 90.0]]
	_bath.asks = "Kylpyyn"
	_bath.plays = "Läiskytä"
	_bath.does = _splash
	node.add_child(_bath)
	_bath.sat.connect(func(_seat: int) -> void: _get_in())
	_bath.rose.connect(func(_seat: int) -> void: _get_out())
	_bubbles = _many(BUBBLES, func(p: Paint) -> void: p.add(Paint.ball(1.0, 14, 9), Transform3D.IDENTITY, FOAM), true)
	_drops = _many(DROPS, func(p: Paint) -> void: p.add(Paint.ball(1.0, 7, 5), Transform3D.IDENTITY, [Color("cdeef0"), Color("8cc6cf")]), false)


func _paint_foam(p: Paint) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for k in 62:
		var a := k * 2.39996
		var r := sqrt((k + 0.5) / 62.0)
		var place := Vector2(cos(a) * r * 0.655 + 0.01, sin(a) * r * 0.285)
		# (A bay for her, and one for the duck.)
		var near := Vector2(place.x - 0.24, place.y).length()
		if near < 0.145 or Vector2(place.x + 0.12, place.y - 0.07).length() < 0.135:
			continue
		var size := rng.randf_range(0.044, 0.080) * (1.30 - 0.45 * smoothstep(0.15, 0.6, near))
		p.add(Paint.ball(size, 9, 6), Transform3D(Basis(), Vector3(place.x, size * 0.22, place.y)), Paint.tone(FOAM, rng.randf_range(-0.05, 0.0)))


## Many of the same for one draw, in the frame of the tub.
func _many(count: int, make: Callable, soap: bool) -> MultiMesh:
	var one := Paint.new()
	make.call(one)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = one.mesh()
	many.instance_count = count
	many.custom_aabb = AABB(Vector3(-1.3, 0.0, -1.3), Vector3(2.6, 3.0, 2.6))
	for k in count:
		many.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.ZERO))
	var it := MultiMeshInstance3D.new()
	it.multimesh = many
	it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if soap:
		var skin := ShaderMaterial.new()
		skin.shader = BUBBLE
		it.material_override = skin
	else:
		it.material_override = Paint.coat()
	_tub.add_child(it)
	return many


## A rubber duck that is a captain. It looks toward -Z and swims at y = 0.
static func _paint_duck(p: Paint) -> void:
	var yellow := [Color("ffd84f"), Color("dc9f34")]
	p.add(Paint.ball(0.074, 12, 8), Transform3D(Basis.from_scale(Vector3(0.90, 0.72, 1.12)), Vector3(0.0, 0.030, 0.0)), yellow)
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.040, 0.0), Vector2(0.0, 0.065)], 8), Transform3D(Basis(Vector3.RIGHT, 0.85), Vector3(0.0, 0.052, 0.060)), yellow)
	p.add(Paint.ball(0.052, 11, 8), Transform3D(Basis(), Vector3(0.0, 0.108, -0.036)), yellow)
	p.add(Paint.cushion(Vector3(0.050, 0.020, 0.040), 0.003, 0.008, 2), Transform3D(Basis(Vector3.RIGHT, -0.1), Vector3(0.0, 0.098, -0.092)), [Color("f08a3c"), Color("bb5a2c")])
	for side: float in [-1.0, 1.0]:
		p.add(Paint.ball(0.0085, 7, 5), Transform3D(Basis(), Vector3(side * 0.025, 0.120, -0.081)), Pal.DARK)
		p.add(Paint.ball(0.040, 8, 5), Transform3D(Basis.from_euler(Vector3(0.25, 0.0, 0.0)).scaled_local(Vector3(0.35, 0.62, 1.05)), Vector3(side * 0.062, 0.040, 0.014)), Paint.tone(yellow, -0.05))
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.040, 0.0), Vector2(0.038, 0.018), Vector2(0.050, 0.034), Vector2(0.040, 0.046), Vector2(0.0, 0.050)], 12), Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0.0, 0.147, -0.030)), CHINA)
	p.add(Paint.hoop(0.040, 0.005, 14, 5), Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0.0, 0.158, -0.031)), Pal.CLOTH["SKY"])


func _get_in() -> void:
	var who = home.space.player
	home.space.rig.show_from(func() -> Transform3D:
		var eye := _tub.global_transform * Vector3(-0.72, 1.12, 1.50)
		return Transform3D(Basis(), eye).looking_at(_tub.global_transform * Vector3(0.12, 0.60, 0.0), _tub.global_basis.y.normalized()), 0.9)
	await get_tree().create_timer(0.40).timeout
	if not _bath.in_use():
		return
	Sfx.play("splash", -8.0)
	_since = 0.45
	who.girl.pose_as(_bathing, 0.3)


func _get_out() -> void:
	home.space.rig.stop_showing()
	home.space.player.girl.pose_as(Callable(), 0.25)
	Sfx.play("splash", -14.0, 1.3)


func _bathing(t: float, _girl: Node3D) -> Dictionary:
	var slap := 1.0 - smoothstep(0.75, 1.05, _since)
	var beat := sin(_since * 18.0) * slap
	var rest := smoothstep(4.0, 6.0, minf(t, _since)) * smoothstep(-0.5, -0.1, sin(t * 0.5))
	return {"pose": [1.80, 1.90, 0.55, 0.70, 0.55 + slap * 0.95 + beat * 0.45, 0.55 + slap * 0.95 - beat * 0.45, 0.30 + slap * 0.25, 0.30 + slap * 0.25, 0.35 - slap * 0.2, 0.35 - slap * 0.2, 0.02 - slap * 0.05, 0.02 * sin(t * 1.4)],
			"up": -0.29, "turn": Vector3.ZERO, "head": Vector3(-0.10 * rest - 0.05 * slap, 0.35 * sin(t * 0.45) * (1.0 - slap), 0.07 * sin(t * 0.8)), "eyes": rest, "laugh": slap > 0.3}


func _splash() -> void:
	if _since < 0.35:
		return
	_since = 0.0
	_duck_hop = 1.0
	Sfx.play("splash", -9.0, randf_range(1.0, 1.35))


# ------------------------------------------------------------ the sink

func _build_sink() -> void:
	var at := on_wall(0, SINK)
	Join.cupboard(paint, at, 1.34, 0.47, 0.44, 2, SEA, WOOD, true, true)
	var top := at * Transform3D(Basis(), Vector3(0.0, 0.47, 0.0))
	paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.11, 0.0), Vector2(0.195, 0.05), Vector2(0.232, 0.115), Vector2(0.242, 0.125), Vector2(0.235, 0.134), Vector2(0.212, 0.125), Vector2(0.165, 0.065), Vector2(0.09, 0.040), Vector2(0.0, 0.036)], 20), top * Transform3D(Basis.from_scale(Vector3(1.12, 1.0, 0.86)), Vector3(0.0, 0.0, 0.235)), CHINA)
	paint.add(Paint.tube([Vector3(0.0, 0.0, 0.045), Vector3(0.0, 0.215, 0.045), Vector3(0.0, 0.262, 0.095), Vector3(0.0, 0.245, 0.165), Vector3(0.0, 0.215, 0.185)], 0.017, 7, 3), top, Join.BRASS)
	for side: float in [-1.0, 1.0]:
		paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.026, 0.0), Vector2(0.016, 0.02), Vector2(0.016, 0.075), Vector2(0.0, 0.08)], 8), top * Transform3D(Basis(), Vector3(side * 0.13, 0.0, 0.050)), Join.BRASS)
		paint.add(Paint.bar([Vector3(-0.035, 0.0, 0.0), Vector3(0.035, 0.0, 0.0)], 0.018, 0.018, Vector3.UP, 0.007), top * Transform3D(Basis(Vector3.UP, 0.6 * side), Vector3(side * 0.13, 0.085, 0.050)), CHINA)
	# A mug with two brushes, a tube that is squeezed in the middle, a bottle and a soap.
	var mug := top * Transform3D(Basis(), Vector3(0.40, 0.0, 0.20))
	paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.034, 0.0), Vector2(0.040, 0.085), Vector2(0.034, 0.085), Vector2(0.030, 0.012), Vector2(0.0, 0.012)], 12), mug, CORAL)
	for k in 2:
		_paint_brush(paint, mug * Transform3D(Basis.from_euler(Vector3(-0.12 + 0.22 * k, 1.9 * k, 0.20 - 0.45 * k)), Vector3(0.0, 0.015, 0.0)), [Join.VELVET, Pal.CLOTH["SKY"]][k])
	paint.add(Paint.cushion(Vector3(0.060, 0.030, 0.150), 0.002, 0.012, 3), top * Transform3D(Basis(Vector3.UP, 1.1), Vector3(0.53, 0.017, 0.30)), Pal.CLOTH["MINT"])
	paint.add(Paint.drum(0.013, 0.013, 0.022, 8, 0.003), top * Transform3D(Basis(Vector3.UP, 1.1) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.53, 0.017, 0.30) + Basis(Vector3.UP, 1.1) * Vector3(0.0, 0.0, 0.070)), CHINA)
	for k in 3:
		var bottle := top * Transform3D(Basis(), Vector3(-0.56 + k * 0.125, 0.0, 0.14 + 0.06 * (k % 2)))
		var size: float = [1.0, 0.72, 0.85][k]
		paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.044, 0.0), Vector2(0.050, 0.02), Vector2(0.046, 0.12), Vector2(0.018, 0.150), Vector2(0.018, 0.175), Vector2(0.0, 0.175)], 11), bottle * Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.ZERO), [Pal.CLOTH["LILAC"], Pal.YELLOW, Pal.CLOTH["MINT"]][k])
		paint.add(Paint.ball(0.022 * size, 8, 5), bottle * Transform3D(Basis(), Vector3(0.0, 0.185 * size, 0.0)), WOOD)
	paint.add(Paint.cushion(Vector3(0.11, 0.034, 0.075), 0.004, 0.016, 3), top * Transform3D(Basis(Vector3.UP, 0.3), Vector3(-0.42, 0.018, 0.335)), CORAL)
	# The mirror has ears, like everything she likes.
	var glass := at * Transform3D(Basis(), Vector3(0.0, 1.14, 0.035))
	var line := []
	for p: Vector2 in outline_of({"u": 0.0, "wide": 0.78, "low": -0.43, "top": 0.43, "arch": 0.39}, 0.02, 18):
		line.append(glass * Vector3(p.x, p.y, 0.012))
	paint.add(Paint.bar(line + [line[0]], 0.075, 0.05, at.basis.z, 0.016), Transform3D.IDENTITY, Join.BRASS)
	for side: float in [-1.0, 1.0]:
		paint.add(Paint.plate([Vector2(-0.12, 0.0), Vector2(0.10, 0.02), Vector2(0.03, 0.19), Vector2(0.0, 0.20)], 0.04, 0.014), glass * Transform3D(Basis(Vector3.BACK, -side * 0.62).scaled_local(Vector3(1.0, 1.0, 1.0)), Vector3(side * 0.255, 0.335, 0.004)), Join.BRASS)
	_mirror = Mirror.new()
	_mirror.fine = 380.0
	_mirror.transform = glass
	_mirror.set_up(self, Vector2(0.78, 0.86), 0.39, ["kylpyhuone", "makuuhuone"])
	add_child(_mirror)
	note_loose(_mirror, 0)
	RenderingServer.frame_pre_draw.connect(_reflect)
	for side: float in [-1.0, 1.0]:
		paint.group = 0
		paint.add(Paint.tube([Vector3(side * 0.60, 1.18, 0.0), Vector3(side * 0.60, 1.16, 0.10), Vector3(side * 0.60, 1.22, 0.12)], 0.014, 6, 2), at, Join.BRASS)
		paint.add(Paint.ball(0.062, 12, 8), at * Transform3D(Basis(), Vector3(side * 0.60, 1.285, 0.12)), [Color("fff0b8")])
	note_loose(lamp(at * Vector3(0.0, 1.30, 0.42), Color(1.0, 0.90, 0.70), 0.35, 2.4), 0)
	_stream = Node3D.new()
	_stream.transform = top
	add_child(_stream)
	note_loose(_stream, 0)
	part(func(p: Paint) -> void: p.add(Paint.tube([Vector3(0.0, 0.215, 0.187), Vector3(0.0, 0.12, 0.192), Vector3(0.0, 0.045, 0.194)], [0.010, 0.008, 0.012], 7, 2), Transform3D.IDENTITY, [Color("d8f1f2"), Color("9fd0d8")]), Transform3D.IDENTITY, _stream, false)
	_stream.visible = false
	ground_under(Vector2(1.34, 0.44), on_wall(0, SINK, 0.0, 0.22))
	paint.group = 0
	solid(Vector3(1.36, 0.62, 0.46), on_wall(0, SINK, 0.0, 0.23))
	# A stool to stand on, with a paw on it.
	var stool := on_wall(0, SINK + 0.92, 0.0, 0.30)
	paint.pour(Props.make("stool"), stool * Transform3D(Basis.from_scale(Vector3(0.9, 0.86, 0.9)), Vector3.ZERO))
	for k in 3:
		paint.add(Paint.cushion(Vector3(0.27 - k * 0.012, 0.055, 0.21), 0.006, 0.022, 3), stool * Transform3D(Basis(Vector3.UP, 0.1 * (k - 1)), Vector3(0.0, 0.292 + k * 0.052, 0.0)), [Join.LINEN, CORAL, Pal.CLOTH["SKY"]][k])
	solid_round(0.17, 0.4, stool.origin)
	spot(on_wall(0, SINK, 0.5, 0.40), "Pese hampaat", _brush, Vector2(0.45, 0.25), 1.05)


## A toothbrush; it stands on its end, its bristles look toward -Z.
static func _paint_brush(p: Paint, at: Transform3D, colors: Array) -> void:
	p.add(Paint.bar([Vector3(0.0, 0.0, 0.0), Vector3(0.0, 0.10, 0.004), Vector3(0.0, 0.17, 0.0)], [0.016, 0.014, 0.011], 0.011, Vector3.BACK, 0.004), at, colors)
	p.add(Paint.block(Vector3(0.014, 0.036, 0.020), 0.004), at * Transform3D(Basis(), Vector3(0.0, 0.150, -0.013)), CHINA)


func _brush(who: Node) -> void:
	if who.riding or _runs > 0.0:
		return
	var sink := global_transform * on_wall(0, SINK)
	step_to(who, on_wall(0, SINK, 0.0, 0.72))
	_runs = 3.6
	home.space.rig.show_from(func() -> Transform3D:
		return Transform3D(Basis(), sink * Vector3(0.50, 1.24, 1.66)).looking_at(sink * Vector3(0.02, 0.86, 0.0), sink.basis.y), 0.5)
	Sfx.play("splash", -16.0, 1.7)
	var tool := Node3D.new()
	var p := Paint.new()
	_paint_brush(p, Transform3D(Basis(), Vector3(0.0, -0.03, 0.0)), Join.VELVET)
	for k in 5:
		p.add(Paint.ball(0.020 - k * 0.002, 7, 5), Transform3D(Basis(), Vector3(0.020 * sin(k * 2.4), 0.120 + 0.012 * (k % 3), -0.030 - 0.012 * cos(k * 2.4))), FOAM)
	tool.add_child(p.shown())
	who.girl.hold_thing(tool)
	var scrubs := [0]
	who.girl.pose_as(func(t: float, girl: Node3D) -> Dictionary:
		if t > 3.4:
			girl.pose_as()
			girl.hold_thing(null)
			girl.celebrate()
			home.space.rig.stop_showing()
			Sfx.play("sparkle", -10.0)
			return {}
		var up := smoothstep(0.1, 0.5, t) * (1.0 - smoothstep(2.9, 3.3, t))
		var rub := sin(t * 21.0) * up
		if t * 21.0 / TAU > scrubs[0] + 1 and up > 0.6:
			scrubs[0] = int(t * 21.0 / TAU)
			Sfx.play("cloth", -17.0, 2.1)
		return {"pose": [0.0, 0.0, 0.0, 0.0, 0.25, 0.4 + up * 1.10 + rub * 0.05, 0.12, 0.1 - up * 0.42 + rub * 0.07, 0.3, 0.6 + up * 0.95, 0.0, 0.0], "head": Vector3(0.04, rub * 0.05, up * 0.10), "eyes": up * 0.55, "laugh": up > 0.7}, 0.2)


func _reflect() -> void:
	if seen and _mirror != null and is_instance_valid(_mirror):
		_mirror.reflect(home.space.rig.camera)


func looks_into() -> Array:
	return ["makuuhuone"] if _mirror != null and _mirror._view != null and _mirror._view.render_target_update_mode != SubViewport.UPDATE_DISABLED else []


# ------------------------------------------------------------ the stove and the towels

func _build_stove() -> void:
	var at := on_wall(1, STOVE, 0.0, 0.46)
	paint.add(Paint.plate(Paint.round_edge(0.46, 24), 0.05, 0.014), at * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.020, 0.0)), [Color("c9b08a"), Color("957b62")])
	for k in 3:
		var a := PI * 0.5 + k * TAU / 3.0
		paint.add(Paint.tube([Vector3(cos(a) * 0.13, 0.16, sin(a) * 0.13), Vector3(cos(a) * 0.20, 0.09, sin(a) * 0.20)], 0.026, 7, 2), at, IRON)
		paint.add(Paint.ball(0.038, 8, 6), at * Transform3D(Basis.from_scale(Vector3(1.0, 0.75, 1.0)), Vector3(cos(a) * 0.205, 0.068, sin(a) * 0.205)), IRON)
	paint.add(Paint.lathe([Vector2(0.0, 0.13), Vector2(0.16, 0.13), Vector2(0.205, 0.17), Vector2(0.225, 0.26), Vector2(0.232, 0.40), Vector2(0.212, 0.54), Vector2(0.17, 0.62), Vector2(0.0, 0.64)], 22), at, [Color("cf5148"), Color("963340")])
	for up: float in [0.185, 0.575]:
		paint.add(Paint.hoop(0.214 if up < 0.3 else 0.200, 0.012, 24, 6), at * Transform3D(Basis(), Vector3(0.0, up, 0.0)), Join.BRASS)
	paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.205, 0.0), Vector2(0.215, 0.014), Vector2(0.200, 0.030), Vector2(0.0, 0.034)], 22), at * Transform3D(Basis(), Vector3(0.0, 0.632, 0.0)), IRON)
	paint.add(Paint.plate(Paint.round_rect(0.235, 0.235, 0.09, 5), 0.03, 0.010), at * Transform3D(Basis(), Vector3(0.0, 0.375, 0.222)), IRON)
	paint.add(Paint.plate(Paint.round_edge(0.080, 20), 0.012, 0.003), at * Transform3D(Basis(), Vector3(0.0, 0.382, 0.240)), [Color("ffb350")])
	paint.add(Paint.plate(Paint.heart(0.085), 0.010, 0.002), at * Transform3D(Basis(), Vector3(0.0, 0.375, 0.246)), [Color("ffe08a")])
	for k in 2:
		paint.add(Paint.block(Vector3(0.012 if k == 0 else 0.175, 0.175 if k == 0 else 0.012, 0.012), 0.004), at * Transform3D(Basis(), Vector3(0.0, 0.382, 0.250)), IRON)
	paint.add(Paint.ball(0.018, 8, 5), at * Transform3D(Basis(), Vector3(0.135, 0.375, 0.235)), Join.BRASS)
	paint.add(Paint.tube([Vector3(0.0, 0.64, -0.10), Vector3(0.0, 1.75, -0.10), Vector3(0.0, 2.05, -0.14), Vector3(0.0, 2.16, -0.52)], 0.062, 12, 3), at, IRON)
	for up: float in [0.72, 1.40]:
		paint.add(Paint.hoop(0.064, 0.014, 14, 5), at * Transform3D(Basis(), Vector3(0.0, up, -0.10)), Join.BRASS)
	paint.pour(Props.make("teapot"), at * Transform3D(Basis(Vector3.UP, 0.8), Vector3(0.02, 0.666, 0.06)))
	# Wood for it, in a basket.
	var wood := on_wall(1, STOVE - 0.76, 0.0, 0.30)
	paint.pour(Props.make("basket"), wood * Transform3D(Basis.from_scale(Vector3.ONE * 1.25), Vector3.ZERO))
	for k in 6:
		var log := wood * Transform3D(Basis.from_euler(Vector3(PI * 0.5 - 0.95 + 0.12 * sin(k * 2.0), 0.9 * k, 0.0)), Vector3(0.055 * cos(k * 1.05), 0.20 + 0.02 * (k % 3), 0.055 * sin(k * 1.05)))
		paint.add(Paint.drum(0.034, 0.034, 0.26, 8, 0.004), log * Transform3D(Basis(), Vector3(0.0, -0.13, 0.0)), Paint.tone([Color("a4714a"), Color("744a35")], 0.05 * (k % 3 - 1)))
	ground_under(Vector2(0.9, 0.9), at)
	paint.group = 1
	solid_round(0.27, 0.70, at.origin)
	solid_round(0.19, 0.30, wood.origin)
	_fire = lamp(at * Vector3(0.0, 0.42, 0.55), Color(1.0, 0.62, 0.30), 0.7, 2.6)
	note_loose(_fire, 1)
	# Towels over the rail beside it.
	var rail := on_wall(1, STOVE + 1.32)
	for side: float in [-1.0, 1.0]:
		paint.add(Paint.tube([Vector3(side * 0.50, 0.0, 0.10), Vector3(side * 0.50, 1.18, 0.10), Vector3(side * 0.50, 1.20, 0.0)], 0.020, 7, 2), rail, WOOD)
		paint.add(Paint.ball(0.030, 8, 6), rail * Transform3D(Basis(), Vector3(side * 0.50, 1.20, 0.10)), Join.BRASS)
	for up: float in [0.42, 0.80, 1.14]:
		paint.add(Paint.tube([Vector3(-0.50, up, 0.10), Vector3(0.50, up, 0.10)], 0.015, 6, 1), rail, WOOD)
	_towel(rail * Transform3D(Basis(), Vector3(-0.23, 1.14, 0.10)), 0.38, 0.50, CORAL, Join.LINEN)
	_towel(rail * Transform3D(Basis(), Vector3(0.21, 1.14, 0.10)), 0.34, 0.40, Join.LINEN, SEA)
	_towel(rail * Transform3D(Basis(), Vector3(0.16, 0.42, 0.10)), 0.46, 0.27, Pal.YELLOW, Join.LINEN)
	solid(Vector3(1.1, 1.2, 0.16), on_wall(1, STOVE + 1.32, 0.0, 0.08))
	perch(on_wall(1, STOVE + 0.46, 0.0, 1.05) * Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.7), Vector3.ZERO), {"work": "wash", "also": ["loaf", "sleep", "wash"]})


## A towel over a rail that runs along X.
func _towel(at: Transform3D, wide: float, long: float, colors: Array, stripe: Array) -> void:
	var line := [Vector3(0.0, -long, 0.034), Vector3(0.0, -long * 0.5, 0.040), Vector3(0.0, -0.03, 0.032), Vector3(0.0, 0.020, 0.0), Vector3(0.0, -0.03, -0.030), Vector3(0.0, -long * 0.72, -0.032)]
	paint.add(Paint.bar(line, 0.022, wide, Vector3.RIGHT, 0.008), at, colors)
	for k in 2:
		paint.add(Paint.block(Vector3(wide + 0.004, 0.026, 0.026), 0.007), at * Transform3D(Basis(), Vector3(0.0, -long + 0.07 + k * 0.045, 0.036)), stripe)


# ------------------------------------------------------------ the washing

func _build_laundry() -> void:
	var at := on_wall(2, 1.32)
	# A bench with a basket full of washing, and one that jumped out.
	paint.add(Paint.block(Vector3(1.30, 0.05, 0.38), 0.016), at * Transform3D(Basis(), Vector3(0.0, 0.30, 0.22)), WOOD, 0.9)
	for x: float in [-0.54, 0.54]:
		paint.add(Paint.block(Vector3(0.06, 0.28, 0.32), 0.016), at * Transform3D(Basis(), Vector3(x, 0.14, 0.22)), WOOD, 0.7)
	paint.pour(Props.make("basket"), at * Transform3D(Basis.from_scale(Vector3(1.5, 1.25, 1.15)), Vector3(-0.28, 0.325, 0.22)))
	for k in 7:
		var a := k * 2.4
		paint.add(Paint.cushion(Vector3(0.17, 0.09, 0.13), 0.02, 0.03, 3), at * Transform3D(Basis.from_euler(Vector3(0.4 * sin(a), a, 0.35 * cos(a))), Vector3(-0.28 + 0.10 * cos(a), 0.545 + 0.022 * (k % 3), 0.22 + 0.05 * sin(a))), [Pal.CLOTH["SKY"], Join.LINEN, CORAL, Pal.YELLOW, Pal.CLOTH["LILAC"], SEA, Join.VELVET][k])
	paint.pour(Props.make("flower_pot:4"), at * Transform3D(Basis.from_scale(Vector3.ONE * 0.85), Vector3(0.36, 0.325, 0.22)))
	_sock(at * Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.05, 0.014, 0.62)), 1.5, Join.VELVET)
	solid(Vector3(1.32, 0.34, 0.42), on_wall(2, 1.32, 0.0, 0.22))
	ground_under(Vector2(1.3, 0.38), on_wall(2, 1.32, 0.0, 0.22))
	# The robes hang above it.
	paint.group = 2
	paint.add(Paint.block(Vector3(1.24, 0.09, 0.03), 0.012), at * Transform3D(Basis(), Vector3(0.0, 1.46, 0.02)), WOOD, 0.9)
	for k in 4:
		paint.add(Paint.tube([Vector3(-0.45 + k * 0.30, 1.46, 0.03), Vector3(-0.45 + k * 0.30, 1.44, 0.09), Vector3(-0.45 + k * 0.30, 1.49, 0.115)], 0.012, 6, 2), at, Join.BRASS)
	_robe(at * Transform3D(Basis(), Vector3(-0.45, 1.44, 0.10)), Pal.CLOTH["SKY"], Join.LINEN)
	_robe(at * Transform3D(Basis(), Vector3(0.15, 1.44, 0.10)), CORAL, Join.LINEN)
	# A line under the ceiling with socks on it, from the pipe of the stove to the window.
	paint.group = CEILING
	var from := on_wall(2, -2.35, 2.42, 0.60).origin
	var to := on_wall(2, 2.35, 2.42, 0.60).origin
	var line := []
	for k in 13:
		var t := k / 12.0
		line.append(from.lerp(to, t) + Vector3.DOWN * 0.24 * (1.0 - pow(t * 2.0 - 1.0, 2.0)))
	paint.add(Paint.tube(line, 0.006, 5, 1), Transform3D.IDENTITY, Join.LINEN)
	var hang := on_wall(2, 0.0).basis
	var colors := [Join.VELVET, Join.VELVET, Pal.YELLOW, Pal.CLOTH["SKY"], Pal.CLOTH["SKY"], Join.LINEN, Pal.CLOTH["MINT"], Pal.CLOTH["MINT"], CORAL]
	for k in 9:
		var t := 0.12 + k * 0.095
		var here: Vector3 = from.lerp(to, t) + Vector3.DOWN * 0.24 * (1.0 - pow(t * 2.0 - 1.0, 2.0))
		if k == 5:
			_little_shirt(Transform3D(hang, here), Join.LINEN, Join.VELVET)
		elif k != 2 and k != 8:
			_sock(Transform3D(hang * Basis(Vector3.BACK, 0.05 * sin(k * 3.0)), here), 1.0 + 0.1 * (k % 2), colors[k])
		paint.add(Paint.block(Vector3(0.016, 0.055, 0.020), 0.004), Transform3D(hang, here + Vector3.DOWN * 0.005), WOOD)


func _sock(at: Transform3D, size: float, colors: Array) -> void:
	var line := [Vector2(-0.035, 0.0), Vector2(0.035, 0.0), Vector2(0.035, -0.105), Vector2(0.082, -0.135), Vector2(0.095, -0.165), Vector2(0.075, -0.190), Vector2(0.005, -0.190), Vector2(-0.028, -0.165)]
	for k in line.size():
		line[k] = (line[k] as Vector2) * size
	line.reverse()
	paint.add(Paint.plate(line, 0.022 * size, 0.008), at, colors)
	paint.add(Paint.block(Vector3(0.076, 0.026, 0.028) * size, 0.006), at * Transform3D(Basis(), Vector3(0.0, -0.016, 0.0) * size), Join.LINEN)


func _little_shirt(at: Transform3D, colors: Array, stripe: Array) -> void:
	paint.add(Paint.plate([Vector2(-0.10, -0.26), Vector2(0.10, -0.26), Vector2(0.09, -0.10), Vector2(0.15, -0.13), Vector2(0.18, -0.07), Vector2(0.08, 0.0), Vector2(-0.08, 0.0), Vector2(-0.18, -0.07), Vector2(-0.15, -0.13), Vector2(-0.09, -0.10)], 0.026, 0.009), at, colors)
	paint.add(Paint.plate(Paint.heart(0.08), 0.006, 0.001), at * Transform3D(Basis(), Vector3(0.0, -0.14, 0.015)), stripe)


## A bathrobe with ears on its hood.
func _robe(at: Transform3D, colors: Array, belt: Array) -> void:
	paint.add(Paint.drape(0.40, 0.80, 5, 0.040, 0.86, 0.50, 0.0, 0.10), at * Transform3D(Basis(), Vector3(0.0, -0.06, 0.0)), colors)
	paint.add(Paint.ball(0.115, 10, 7), at * Transform3D(Basis.from_scale(Vector3(1.0, 0.95, 0.55)), Vector3(0.0, -0.075, 0.015)), colors)
	for side: float in [-1.0, 1.0]:
		paint.add(Paint.plate([Vector2(-0.034, 0.0), Vector2(0.034, 0.0), Vector2(0.0, 0.070)], 0.03, 0.010), at * Transform3D(Basis(Vector3.BACK, -side * 0.35), Vector3(side * 0.062, 0.010, 0.012)), colors)
		paint.add(Paint.tube([Vector3(side * 0.12, -0.14, 0.02), Vector3(side * 0.20, -0.32, 0.035), Vector3(side * 0.185, -0.52, 0.045)], [0.050, 0.056, 0.060], 8, 2), at, colors)
	paint.add(Paint.bar([Vector3(-0.17, -0.45, 0.030), Vector3(0.0, -0.46, 0.066), Vector3(0.17, -0.45, 0.030)], 0.040, 0.020, Vector3.BACK, 0.007), at, belt)
	for side: float in [-1.0, 1.0]:
		paint.add(Paint.bar([Vector3(side * 0.02, -0.46, 0.070), Vector3(side * 0.05, -0.64, 0.066)], 0.032, 0.016, Vector3.BACK, 0.006), at, belt)


# ------------------------------------------------------------ what is left

func _build_rest() -> void:
	# The mat before the tub is a big paw.
	var mat := on_floor(-9.62, 2.02, -90.0)
	var lie := Basis(Vector3.RIGHT, -PI * 0.5)
	paint.add(Paint.plate(Paint.round_edge(0.50, 28, 14, 0.03), 0.022, 0.008), mat * Transform3D(lie, Vector3(0.0, 0.012, 0.0)), Join.LINEN)
	paint.add(Paint.plate(Paint.round_edge(0.20, 18), 0.014, 0.005), mat * Transform3D(lie * Basis.from_scale(Vector3(1.15, 0.9, 1.0)), Vector3(0.0, 0.026, 0.13)), CORAL)
	for k in 4:
		paint.add(Paint.plate(Paint.round_edge(0.080, 12), 0.014, 0.005), mat * Transform3D(lie * Basis.from_scale(Vector3(0.85, 1.15, 1.0)), Vector3(-0.255 + k * 0.17, 0.026, -0.13 if k in [0, 3] else -0.23)), CORAL)
	# Beside the window: a shelf with towels and a boat, and a fern that hangs.
	Join.shelf(paint, on_wall(3, -1.42, 1.32, 0.0), 0.80, 0.22, WOOD)
	var shelf := on_wall(3, -1.42, 1.34, 0.12)
	for k in 3:
		paint.add(Paint.drum(0.052, 0.052, 0.20, 10, 0.012), shelf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-0.27 + 0.107 * k, 0.052, -0.10)), [CORAL, Join.LINEN, SEA][k])
	paint.add(Paint.drum(0.052, 0.052, 0.20, 10, 0.012), shelf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-0.215, 0.143, -0.10)), Pal.YELLOW)
	_boat(shelf * Transform3D(Basis(Vector3.UP, 0.4), Vector3(0.20, 0.0, 0.0)))
	Join.picture(paint, on_wall(3, -1.42, 1.98, 0.02), 0.44, 0.40, "fish", WOOD)
	Join.picture(paint, on_wall(2, 1.90, 1.98, 0.02), 0.30, 0.34, "bird", Join.BRASS)
	Join.picture(paint, on_wall(0, 1.62, 1.55, 0.02), 0.42, 0.50, "boat", WOOD)
	paint.group = 3
	curtains(func(p: Paint, cloth: Array, tie: Array) -> void: Join.curtains(p, on_wall(3, 0.0, 2.52, 0.10), 1.66, 1.18, 0.30, cloth, tie), CORAL, Join.LINEN)
	paint.pour(Props.make("flower_pot:1"), on_wall(3, 0.30, 1.21, -0.14) * Transform3D(Basis.from_scale(Vector3.ONE * 0.62), Vector3.ZERO))
	# The corner behind the tub: a tall plant that likes the steam.
	var pot := on_wall(0, -2.02, 0.0, 0.42)
	paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.13, 0.0), Vector2(0.185, 0.20), Vector2(0.20, 0.30), Vector2(0.172, 0.30), Vector2(0.155, 0.25), Vector2(0.0, 0.25)], 16), pot, CHINA)
	paint.add(Paint.hoop(0.190, 0.012, 20, 5), pot * Transform3D(Basis(), Vector3(0.0, 0.205, 0.0)), SEA)
	for k in 11:
		var a := k * 2.4
		var far := 0.24 + 0.16 * fposmod(k * 0.618, 1.0)
		var tall := 0.95 - 0.35 * fposmod(k * 0.38, 1.0)
		paint.add(Paint.bar([Vector3(0.0, 0.25, 0.0), Vector3(cos(a) * far * 0.35, 0.25 + tall * 0.55, sin(a) * far * 0.35), Vector3(cos(a) * far * 0.80, 0.25 + tall * 0.80, sin(a) * far * 0.80), Vector3(cos(a) * far * 1.15, 0.25 + tall * 0.70, sin(a) * far * 1.15)], [0.030, 0.105, 0.085, 0.015], 0.012, Vector3.UP, 0.004), pot, Paint.tone(Pal.LEAF, 0.10 * (fposmod(k * 0.71, 1.0) - 0.5)))
	solid_round(0.2, 0.5, pot.origin)
	ground_under(Vector2(0.42, 0.42), pot)
	# The lamp: three bubbles.
	paint.group = CEILING
	var lamp_at := Vector3(-9.0, ground + 2.72, 1.75)
	paint.add(Paint.tube([lamp_at + Vector3.UP * 0.10, lamp_at + Vector3.UP * 0.50], 0.012, 6, 1), Transform3D.IDENTITY, Join.BRASS)
	for k in 3:
		var a := k * TAU / 3.0 + 0.4
		var off := Vector3(cos(a) * 0.15, -0.03 * k, sin(a) * 0.15)
		paint.add(Paint.tube([lamp_at + Vector3.UP * 0.12, lamp_at + off * 0.7 + Vector3.UP * 0.10, lamp_at + off], 0.010, 6, 2), Transform3D.IDENTITY, Join.BRASS)
		paint.put(Paint.ball(0.090 - k * 0.012, 14, 9), lamp_at + off + Vector3.DOWN * 0.07, [Color("fff2c4")])
	note_loose(lamp(lamp_at + Vector3.DOWN * 0.2, Color(1.0, 0.92, 0.76), 0.5, 4.2), CEILING)


func _boat(at: Transform3D) -> void:
	paint.add(Paint.bar([Vector3(-0.12, 0.052, 0.0), Vector3(-0.07, 0.030, 0.0), Vector3(0.07, 0.030, 0.0), Vector3(0.13, 0.058, 0.0)], [0.03, 0.085, 0.085, 0.02], 0.055, Vector3.UP, 0.010), at, Join.VELVET)
	paint.add(Paint.tube([Vector3(0.0, 0.05, 0.0), Vector3(0.0, 0.25, 0.0)], 0.007, 5, 1), at, WOOD)
	paint.add(Paint.plate([Vector2(0.012, 0.075), Vector2(0.10, 0.085), Vector2(0.012, 0.235)], 0.010, 0.003), at, CHINA)
	paint.add(Paint.plate([Vector2(-0.012, 0.20), Vector2(-0.075, 0.085), Vector2(-0.012, 0.075)], 0.010, 0.003), at, CORAL)


func _process(delta: float) -> void:
	_time += delta
	_since += delta
	var inside: bool = _bath != null and _bath.in_use()
	if _fire != null:
		_fire.light_energy = 0.7 + 0.10 * sin(_time * 7.1) + 0.08 * sin(_time * 11.7 + 1.0)
	if _runs > 0.0:
		_runs -= delta
		_stream.visible = _runs > 2.9 or (_runs < 0.75 and _runs > 0.05)
		if _stream.visible:
			_stream.scale = Vector3(1.0 + 0.12 * sin(_time * 40.0), 1.0, 1.0)
	if _foam == null or _drops == null:
		return
	_suds = move_toward(_suds, 1.0 if inside else 0.40, delta * (0.9 if inside else 0.15))
	var swell := 0.03 * sin(_time * 1.7)
	_foam.scale = Vector3(1.0, _suds * (1.0 + swell), 1.0)
	_foam.position.y = 0.438 - 0.035 * (1.0 - _suds)
	_duck_hop = maxf(_duck_hop - delta * 1.1, 0.0)
	var hop := absf(sin(_duck_hop * PI * 2.0)) * _duck_hop
	_duck.position.y = 0.440 + 0.007 * sin(_time * 2.1) + hop * 0.13
	_duck.rotation = Vector3(0.05 * sin(_time * 1.6), -1.9 + 0.5 * sin(_time * 0.35) + _duck_hop * _duck_hop * 5.0, 0.07 * sin(_time * 2.1 + 1.0))
	for k in BUBBLES:
		var part_way := fposmod(_time * (0.13 + 0.05 * fposmod(k * 0.618, 1.0)) + k * 0.37, 1.0)
		var size := (0.024 + 0.034 * fposmod(k * 0.73, 1.0)) * smoothstep(0.0, 0.12, part_way) * (1.0 if part_way < 0.96 else 0.0)
		if k >= 5 and _suds < 0.9:
			size = 0.0
		var x := -0.62 + 0.66 * fposmod(k * 0.618, 1.0) + 0.07 * sin(_time * 0.9 + k)
		_bubbles.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * maxf(size, 0.0001)), Vector3(x, 0.52 + part_way * (0.9 + 0.5 * fposmod(k * 0.41, 1.0)), 0.20 * sin(k * 2.0) + 0.08 * sin(_time * 0.7 + k * 2.0))))
	for k in DROPS:
		var t := _since - 0.05 * (k % 3)
		var size := (0.014 + 0.010 * (k % 3)) * (1.0 if t > 0.0 and t < 0.75 else 0.0)
		var a := k * 2.4
		var speed := 0.35 + 0.65 * fposmod(k * 0.618, 1.0)
		_drops.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * maxf(size, 0.0001)), Vector3(0.12 + cos(a) * (0.12 + speed * t), 0.48 + (1.9 + 0.7 * fposmod(k * 0.33, 1.0)) * t - 3.6 * t * t, sin(a) * (0.12 + speed * t))))
