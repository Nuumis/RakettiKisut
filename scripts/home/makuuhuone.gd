extends "res://scripts/home/room.gd"
## Makuuhuone: her bed in its alcove, with a patchwork quilt and a cat at its foot. Sleeping saves the game:
## she climbs in, the quilt comes up to her chin, three notes, night, and it is morning.

const Props := preload("res://scripts/props.gd")
const Rest := preload("res://scripts/props/rest.gd")
const Plush := preload("res://scripts/home/plush.gd")

const WOOD := [Color("c08a5a"), Color("8b5c40")]
const PALE := [Color("d9a873"), Color("a27650")]
const NIGHT := [Color("3f4d7c"), Color("2c3760")]
const STARS := [Color("f6dc93"), Color("c9a765")]
const CORAL := [Color("e88f78"), Color("b5614f")]

const BED := 0.42           # along wall 2
const BED_HIGH := 0.42

var _rest: Rest
var _quilt: Node3D
var _covers := 0.0          # how far the quilt is pulled up
var _wants := 0.0
var _planets: Node3D
var _cat: Node3D
var _time := 0.0


func _init() -> void:
	super()
	corners = Plan.MAKUUHUONE
	high = 3.2
	walls_look = {"color": [Color("7d93ab"), Color("566783")], "kind": 2, "figure": 2, "cell": 0.5, "a": [Color("f6dc93"), Color("c9a765")], "b": [Color("f6dc93"), Color("c9a765")],
			"dado": 0.9, "panel": [Color("efe0be"), Color("c2a88c")], "ceiling": [Color("ecd9b0"), Color("bb9f7c")]}
	floor_look = {"color": [Color("b27a4e"), Color("7f5238")], "a": [Color("a56c44"), Color("744a33")], "kind": 0, "cell": 0.24, "turned": PI * 0.5}
	windows = [{"wall": 3, "u": 0.4, "wide": 1.5, "low": 0.9, "top": 2.3, "arch": 0.6, "deep": 0.4}]


func furnish() -> void:
	_build_alcove()
	await home.breathe()
	_build_bed()
	await home.breathe()
	_build_desk()
	_build_drawers()
	await home.breathe()
	_build_toys()
	_build_middle()
	await home.breathe()
	await _sell()


## What else she can buy for this room (scripts/home/goods/).
func _sell() -> void:
	sample_book(on_wall(1, -0.52, 1.50), Vector3(-4.0, 2.2, 5.4), Vector3(-8.4, 1.0, 9.4))
	perch(on_floor(-5.62, 8.35, 60.0), {"work": "loaf", "also": ["wash", "sleep"]})
	offer("furn_teddy", on_wall(0, 0.18), preload("res://scripts/home/goods/teddy.gd"))
	await home.breathe()
	offer("furn_starlamp", on_floor(-9.42, 8.62), preload("res://scripts/home/goods/star_lamp.gd"))
	await home.breathe()
	offer("furn_bookcase", on_wall(1, 2.12), preload("res://scripts/home/goods/bookcase.gd"))
	await home.breathe()
	offer("furn_snowglobe", on_floor(-9.42, 6.02), preload("res://scripts/home/goods/snow_globe.gd"))
	await home.breathe()
	offer("furn_moonlamp", Transform3D(Basis(), Vector3(-9.05, high, 5.25)), preload("res://scripts/home/goods/moon_lamp.gd"))
	await home.breathe()
	paint.group = STAYS
	offer("furn_basket", on_floor(-9.30, 5.10, 225.0), preload("res://scripts/home/goods/basket.gd"))
	await home.breathe()
	paint.group = STAYS
	offer("furn_cloudrug", on_floor(-7.45, 8.92), preload("res://scripts/home/goods/plain.gd").cloud_rug, Vector3.ZERO, false)
	await home.breathe()


## The alcove: a little house of wood round the bed, open to the room, with stars inside.
func _build_alcove() -> void:
	var at := on_wall(2, BED)
	var wide := 2.86
	var deep := 1.34
	var tall := 2.42
	# Drawers under the bed, and a step to climb up.
	Join.cupboard(paint, at, wide - 0.12, 0.275, deep, 4, CORAL, WOOD, false, false)
	paint.add(Paint.block(Vector3(0.62, 0.14, 0.24), 0.02), at * Transform3D(Basis(), Vector3(-0.78, 0.07, deep + 0.13)), PALE, 0.8)
	# Its back is the night; both sides are boards.
	paint.add(Paint.block(Vector3(wide - 0.1, tall - 0.28, 0.02), 0.003), at * Transform3D(Basis(), Vector3(0.0, 0.27 + (tall - 0.28) * 0.5, 0.012)), NIGHT)
	for side: float in [-1.0, 1.0]:
		paint.add(Paint.block(Vector3(0.07, tall, deep), 0.018), at * Transform3D(Basis(), Vector3(side * (wide * 0.5 - 0.03), tall * 0.5, deep * 0.5)), WOOD, 0.8)
		paint.add(Paint.block(Vector3(0.012, tall - 0.30, deep - 0.06), 0.002), at * Transform3D(Basis(), Vector3(side * (wide * 0.5 - 0.072), 0.28 + (tall - 0.28) * 0.5, deep * 0.5)), NIGHT)
	paint.add(Paint.block(Vector3(wide + 0.10, 0.07, deep + 0.10), 0.022), at * Transform3D(Basis(), Vector3(0.0, tall + 0.02, deep * 0.5 + 0.02)), WOOD, 0.8)
	paint.add(Paint.block(Vector3(wide - 0.1, 0.02, deep - 0.05), 0.003), at * Transform3D(Basis(), Vector3(0.0, tall - 0.025, deep * 0.5)), NIGHT)
	# The front: a board with a wide round opening, a moon in its middle and two ears.
	var half := wide * 0.5
	var board := [Vector2(-half, 1.42), Vector2(-half, tall), Vector2(-half * 0.55, tall + 0.14), Vector2(-0.44, tall + 0.22), Vector2(-0.38, tall + 0.46), Vector2(-0.33, tall + 0.48), Vector2(-0.16, tall + 0.34), Vector2(0.0, tall + 0.32),
			Vector2(0.16, tall + 0.34), Vector2(0.33, tall + 0.48), Vector2(0.38, tall + 0.46), Vector2(0.44, tall + 0.22), Vector2(half * 0.55, tall + 0.14), Vector2(half, tall), Vector2(half, 1.42)]
	var edge := []
	for k in 17:
		var a := PI * k / 16.0
		edge.append(Vector2(cos(a) * (half - 0.09), 1.42 + pow(sin(a), 0.75) * (tall - 1.42 - 0.16)))
	paint.add(Paint.plate(board + edge, 0.06, 0.014), at * Transform3D(Basis(), Vector3(0.0, 0.0, deep + 0.01)), PALE, 0.7)
	var line := [at * Vector3(half - 0.09, 0.28, deep + 0.045)]
	for p: Vector2 in edge:
		line.append(at * Vector3(p.x, p.y, deep + 0.045))
	line.append(at * Vector3(-half + 0.09, 0.28, deep + 0.045))
	paint.add(Paint.bar(line, 0.085, 0.05, at.basis.z, 0.016), Transform3D.IDENTITY, WOOD, 0.8)
	paint.add(Paint.plate(Paint.round_edge(0.115, 22), 0.03, 0.010), at * Transform3D(Basis(), Vector3(0.0, tall + 0.10, deep + 0.045)), STARS)
	for side: float in [-1.0, 1.0]:
		paint.add(Paint.ball(0.012, 7, 5), at * Transform3D(Basis.from_scale(Vector3(1.0, 0.6, 0.6)), Vector3(side * 0.040, tall + 0.115, deep + 0.062)), Pal.DARK)
		for k in 2:
			paint.add(Paint.plate(Paint.star(5, 0.065 - k * 0.018, 0.029 - k * 0.008), 0.02, 0.005), at * Transform3D(Basis(Vector3.BACK, side * 0.3 + k), Vector3(side * (0.62 + k * 0.36), tall - 0.04 - k * 0.05, deep + 0.045)), STARS)
	paint.add(Paint.tube([Vector3(-0.026, tall + 0.068, deep + 0.063), Vector3(0.0, tall + 0.058, deep + 0.065), Vector3(0.026, tall + 0.068, deep + 0.063)], 0.005, 5, 2), at, Pal.DARK)
	curtains(func(p: Paint, cloth: Array, tie: Array) -> void: Join.curtains(p, at * Transform3D(Basis(), Vector3(0.0, 2.16, deep - 0.06)), wide - 0.22, 1.86, 0.42, cloth, tie), CORAL, STARS)
	# Stars on the back that shine, small lamps, and a board with what one needs at night.
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for k in 20:
		var x := -1.25 + 2.5 * fposmod(k * 0.618 + 0.2, 1.0)
		var y := rng.randf_range(1.35, 2.25)
		var big := rng.randf_range(0.020, 0.042)
		paint.add(Paint.plate(Paint.star(5, big, big * 0.45), 0.01, 0.002), at * Transform3D(Basis(Vector3.BACK, rng.randf() * TAU), Vector3(x, y, 0.026)), [Color("ffeeb0")])
	var crescent := []
	for k in 13:
		var a := -PI * 0.5 + k * PI / 12.0
		crescent.append(Vector2(cos(a), sin(a)) * 0.16)
	for k in range(11, 0, -1):
		var a := -PI * 0.5 + k * PI / 12.0
		crescent.append(Vector2(cos(a) * 0.075, sin(a) * 0.16))
	paint.add(Paint.plate(crescent, 0.02, 0.005), at * Transform3D(Basis(Vector3.BACK, 0.35), Vector3(0.52, 1.92, 0.03)), [Color("ffeeb0")])
	Join.lights(paint, at * Vector3(-half + 0.1, 2.28, deep - 0.02), at * Vector3(half - 0.1, 2.28, deep - 0.02), 0.16, 11)
	var board_at := at * Transform3D(Basis(), Vector3(-0.72, 1.10, 0.02))
	Join.shelf(paint, board_at, 0.98, 0.18, PALE)
	Join.books(paint, board_at * Transform3D(Basis(), Vector3(-0.24, 0.018, -0.015)), 0.42, 0.20, 12)
	_alarm(board_at * Transform3D(Basis(Vector3.UP, 0.2), Vector3(0.13, 0.018, 0.09)))
	Join.picture(paint, board_at * Transform3D(Basis(Vector3.UP, -0.2) * Basis(Vector3.RIGHT, -0.15), Vector3(0.36, 0.11, 0.08)), 0.15, 0.17, "cat")
	ground_under(Vector2(wide, deep), on_wall(2, BED, 0.0, deep * 0.5))
	paint.group = 2
	solid(Vector3(wide, BED_HIGH, deep), on_wall(2, BED, 0.0, deep * 0.5))
	for side: float in [-1.0, 1.0]:
		solid(Vector3(0.10, tall, deep), on_wall(2, BED + side * (half - 0.03), 0.0, deep * 0.5))
	note_loose(lamp(at * Vector3(-0.35, 1.75, 0.95), Color(1.0, 0.83, 0.58), 0.6, 2.5), 2)


func _alarm(at: Transform3D) -> void:
	paint.add(Paint.drum(0.062, 0.062, 0.05, 16, 0.010), at * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.080, -0.025)), Join.VELVET)
	paint.add(Paint.plate(Paint.round_edge(0.049, 16), 0.008, 0.002), at * Transform3D(Basis(), Vector3(0.0, 0.080, 0.026)), Join.LINEN)
	paint.add(Paint.block(Vector3(0.006, 0.034, 0.004), 0.001), at * Transform3D(Basis(), Vector3(0.0, 0.094, 0.032)), Pal.DARK)
	paint.add(Paint.block(Vector3(0.024, 0.006, 0.004), 0.001), at * Transform3D(Basis(), Vector3(0.010, 0.080, 0.032)), Pal.DARK)
	for side: float in [-1.0, 1.0]:
		paint.add(Paint.ball(0.026, 8, 5), at * Transform3D(Basis.from_scale(Vector3(1.0, 0.7, 1.0)), Vector3(side * 0.036, 0.142, 0.0)), Join.BRASS)
		paint.add(Paint.bar([Vector3(side * 0.03, 0.03, 0.0), Vector3(side * 0.05, 0.0, 0.0)], 0.014, 0.014, Vector3.BACK, 0.004), at, Join.BRASS)


func _build_bed() -> void:
	var at := on_wall(2, BED)
	paint.add(Paint.cushion(Vector3(2.62, 0.17, 1.20), 0.015, 0.045, 5), at * Transform3D(Basis(), Vector3(0.0, 0.345, 0.68)), Join.LINEN)
	# Her head lies at the left end, on two pillows; a rabbit and a star keep them warm.
	var turned := Basis(Vector3.UP, -PI * 0.5)
	paint.add(Paint.cushion(Vector3(0.66, 0.13, 0.42), 0.045, 0.045, 5), at * Transform3D(Basis.from_euler(Vector3(0.0, -PI * 0.5, 0.22)), Vector3(-1.03, 0.50, 0.70)), Pal.WHITE)
	paint.add(Paint.cushion(Vector3(0.44, 0.12, 0.34), 0.040, 0.040, 4), at * Transform3D(Basis.from_euler(Vector3(0.1, -PI * 0.5 + 0.3, 0.9)), Vector3(-1.16, 0.62, 0.36)), CORAL)
	paint.add(Paint.bar([at * Vector3(-0.58, 0.432, 0.14), at * Vector3(-0.58, 0.437, 0.68), at * Vector3(-0.58, 0.432, 1.24), at * Vector3(-0.58, 0.30, 1.30)], 0.24, 0.03, Vector3.UP, 0.010), Transform3D.IDENTITY, Pal.WHITE)
	Plush.bunny(paint, at * Transform3D(Basis.from_euler(Vector3(-0.35, 0.5, 0.0)) * turned.inverse() * Basis(Vector3.UP, PI * 0.5), Vector3(-1.08, 0.46, 0.20)), 0.30)
	# The quilt of many colours: it lies over the bed and hangs down in front, and she pulls it up to her chin.
	_quilt = Node3D.new()
	_quilt.transform = at * Transform3D(Basis(), Vector3(1.31, 0.425, 0.0))
	add_child(_quilt)
	note_loose(_quilt)
	part(_sew_quilt, Transform3D.IDENTITY, _quilt)
	# Its foot is for the cat.
	_cat = cat(at * Transform3D(Basis(Vector3.UP, 0.6), Vector3(0.98, 0.53, 0.66)), {"work": "sleep", "also": ["sleep", "loaf"], "every": Vector2(60.0, 140.0), "coat": "Mirri", "size": 0.80, "greets": false, "lines": ["Prrr…", "Mrrr… zzz…"]})
	var node := Node3D.new()
	node.transform = at
	add_child(node)
	_rest = Props.rest(node, "lie", [[Vector3(-0.18, BED_HIGH + 0.02, 0.70), -90.0]])
	_rest.word = "Nuku"
	_rest.sat.connect(func(_seat: int) -> void: _sleep())
	_rest.rose.connect(func(_seat: int) -> void: _wants = 0.0)
	# Slippers wait on the floor.
	for side: float in [-1.0, 1.0]:
		var shoe := at * Transform3D(Basis(Vector3.UP, side * 0.16 + 0.2), Vector3(-0.10 + side * 0.09, 0.0, 1.62))
		paint.add(Paint.cushion(Vector3(0.105, 0.05, 0.20), 0.008, 0.024, 3), shoe * Transform3D(Basis(), Vector3(0.0, 0.028, 0.0)), CORAL)
		paint.add(Paint.ball(0.056, 9, 6), shoe * Transform3D(Basis.from_scale(Vector3(0.95, 0.62, 1.0)), Vector3(0.0, 0.052, 0.050)), CORAL)
		for ear: float in [-1.0, 1.0]:
			paint.add(Paint.plate([Vector2(-0.016, 0.0), Vector2(0.016, 0.0), Vector2(0.0, 0.035)], 0.012, 0.004), shoe * Transform3D(Basis(), Vector3(ear * 0.028, 0.076, 0.058)), CORAL)
	paint.group = 2


## From its foot (x = 0) toward her head (−x), .9 m long; lying flat it is a little domed.
func _sew_quilt(p: Paint) -> void:
	var cloths := [Pal.CLOTH["SKY"], Join.LINEN, Pal.YELLOW, CORAL, Pal.LEAF, Pal.CLOTH["LILAC"], Join.LINEN, NIGHT, Pal.CLOTH["MINT"]]
	var long := 1.26
	var each := long / 7.0
	# Across the bed: up from behind, over the middle and down in front.
	var across := []
	for k in 9:
		var t := k / 8.0
		var z := lerpf(0.10, 1.32, minf(t * 1.22, 1.0))
		var y := 0.050 + 0.055 * sin(PI * clampf((z - 0.10) / 1.22, 0.0, 1.0))
		if t > 0.82:
			y -= (t - 0.82) * 1.05
			z = 1.32 + 0.022 * sin((t - 0.82) * 12.0)
		across.append(Vector2(z, y))
	for i in 7:
		for j in 8:
			var a: Vector2 = across[j]
			var b: Vector2 = across[j + 1]
			var middle := (a + b) * 0.5
			var way := (b - a)
			var turn := atan2(-way.y, way.x)
			p.add(Paint.cushion(Vector3(each - 0.006, 0.042, way.length() - 0.002), 0.006, 0.018, 2), Transform3D(Basis(Vector3.RIGHT, turn), Vector3(-each * (i + 0.5), middle.y, middle.x)), cloths[(i * 4 + j * 5 + i * j) % 9])
			if (i + j) % 4 == 1:
				p.add(Paint.plate(Paint.heart(0.085) if j % 2 == 0 else Paint.star(5, 0.048, 0.022), 0.010, 0.002), Transform3D(Basis(Vector3.RIGHT, turn) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(-each * (i + 0.5), middle.y, middle.x) + Basis(Vector3.RIGHT, turn).y * 0.024), Join.VELVET if j % 2 == 0 else STARS)
	# The border at her chin.
	var hem := []
	for q: Vector2 in across:
		hem.append(Vector3(-long - 0.03, q.y + 0.004, q.x))
	p.add(Paint.bar(hem, 0.10, 0.05, Vector3.UP, 0.018), Transform3D.IDENTITY, Join.LINEN)


func _sleep() -> void:
	var who = home.space.player
	await get_tree().create_timer(0.55).timeout
	if not _rest.in_use():
		return
	Sfx.play("cloth", -4.0)
	_wants = 1.0
	var bed := _rest.get_parent() as Node3D
	home.space.rig.show_from(func() -> Transform3D:
		return Transform3D(Basis(), bed.global_transform * Vector3(-0.42, 1.50, 2.35)).looking_at(bed.global_transform * Vector3(-0.50, 0.62, 0.62), bed.global_basis.y), 0.9)
	who.girl.pose_as(_sleeping, 0.5)
	await get_tree().create_timer(0.9).timeout
	if not _rest.in_use():
		return
	Sfx.play("lullaby", -8.0)
	_rest.set_physics_process(false)  # she does not get up in the dark
	await get_tree().create_timer(0.5).timeout
	await home.sleep()
	who.girl.pose_as(_waking, 0.4)
	await get_tree().create_timer(1.3).timeout
	_wants = 0.0
	home.space.rig.stop_showing()
	who.girl.pose_as(Callable(), 0.3)
	_rest.set_physics_process(true)
	if _rest.in_use():
		_rest.get_up()


func _sleeping(t: float, _girl: Node3D) -> Dictionary:
	return {"pose": [0.05, 0.05, 0.04, 0.04, 0.42, 0.42, 0.16, 0.16, 0.75, 0.75, 0.0, 0.025 * sin(t * 1.3)], "up": 0.0, "turn": Vector3(1.52, 0.0, 0.0),
			"head": Vector3(-0.06, 0.20 * smoothstep(0.8, 1.8, t), 0.0), "eyes": smoothstep(0.5, 1.2, t)}


## She stretches: good morning!
func _waking(t: float, _girl: Node3D) -> Dictionary:
	var up := sin(PI * clampf(t / 1.3, 0.0, 1.0))
	return {"pose": [0.05, 0.05, 0.04, 0.04, 0.42 + up * 2.3, 0.42 + up * 2.3, 0.16 + up * 0.5, 0.16 + up * 0.5, 0.75 - up * 0.5, 0.75 - up * 0.5, 0.0, 0.0], "up": 0.0, "turn": Vector3(1.52 - up * 0.12, 0.0, 0.0),
			"head": Vector3(-0.1, 0.0, 0.0), "eyes": 1.0 - smoothstep(0.1, 0.5, t), "laugh": t > 0.7}


## The desk by the window: paper, pencils and a lamp.
func _build_desk() -> void:
	var at := on_wall(3, 0.4)
	paint.add(Paint.block(Vector3(1.50, 0.045, 0.56), 0.016), at * Transform3D(Basis(), Vector3(0.0, 0.525, 0.30)), PALE, 0.9)
	for side: float in [-1.0, 1.0]:
		for z: float in [0.10, 0.50]:
			paint.add(Paint.bar([Vector3(side * 0.68, 0.0, z), Vector3(side * 0.66, 0.50, z)], [0.034, 0.048], 0.040, Vector3.BACK, 0.010), at, WOOD, 0.6)
	paint.add(Paint.block(Vector3(1.32, 0.10, 0.44), 0.014), at * Transform3D(Basis(), Vector3(0.0, 0.455, 0.30)), WOOD, 0.6)
	for k in 3:
		paint.add(Paint.block(Vector3(0.38, 0.075, 0.02), 0.008), at * Transform3D(Basis(), Vector3((k - 1) * 0.43, 0.455, 0.525)), CORAL)
		paint.add(Paint.ball(0.013, 7, 5), at * Transform3D(Basis(), Vector3((k - 1) * 0.43, 0.455, 0.542)), Join.BRASS)
	var top := at * Transform3D(Basis(), Vector3(0.0, 0.549, 0.0))
	for k in 3:
		Join.picture(paint, top * Transform3D(Basis(Vector3.UP, [0.2, -0.25, 0.05][k]) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3([-0.18, 0.12, -0.02][k], 0.001 + k * 0.008, [0.38, 0.40, 0.30][k])), 0.22, 0.16, ["heart", "fish", "drawing"][k], Pal.WHITE)
	paint.add(Paint.drum(0.036, 0.040, 0.085, 12, 0.008), top * Transform3D(Basis(), Vector3(0.44, 0.0, 0.22)), Pal.CLOTH["SKY"])
	for k in 5:
		paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.006, 0.0), Vector2(0.006, 0.125), Vector2(0.0, 0.142)], 6), top * Transform3D(Basis.from_euler(Vector3(0.22 * cos(k * 1.3), 0.0, 0.22 * sin(k * 1.3))), Vector3(0.44, 0.02, 0.22)), [Join.VELVET, Pal.YELLOW, Pal.LEAF, NIGHT, CORAL][k])
	# A lamp like a mushroom.
	paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.075, 0.0), Vector2(0.060, 0.018), Vector2(0.024, 0.04), Vector2(0.022, 0.15), Vector2(0.0, 0.15)], 12), top * Transform3D(Basis(), Vector3(-0.54, 0.0, 0.20)), Join.LINEN)
	paint.add(Paint.lathe([Vector2(0.0, 0.13), Vector2(0.115, 0.13), Vector2(0.125, 0.15), Vector2(0.095, 0.215), Vector2(0.040, 0.245), Vector2(0.0, 0.250)], 14), top * Transform3D(Basis(), Vector3(-0.54, 0.0, 0.20)), [Color("ffd98f")])
	for k in 6:
		var a := k * TAU / 6.0
		paint.add(Paint.plate(Paint.round_edge(0.016, 9), 0.008, 0.002), top * Transform3D(Basis(Vector3.UP, PI * 0.5 - a) * Basis(Vector3.RIGHT, -0.75), Vector3(-0.54 + cos(a) * 0.108, 0.185, 0.20 + sin(a) * 0.108)), Join.VELVET)
	Join.chair(paint, on_wall(3, 0.40, 0.0, 0.86) * Transform3D(Basis(Vector3.UP, 0.25), Vector3.ZERO), WOOD, CORAL)
	curtains(func(p: Paint, cloth: Array, tie: Array) -> void:
		Join.curtains(p, on_wall(3, 0.4, 2.46, 0.12), 2.30, 1.86, 0.42, cloth, tie)
		Join.valance(p, on_wall(3, 0.4, 2.46, 0.15), 2.22, 0.18, 9, cloth, Join.LINEN), STARS, CORAL)
	ground_under(Vector2(1.4, 0.5), on_wall(3, 0.4, 0.0, 0.3))
	paint.group = 3
	solid(Vector3(1.50, 0.55, 0.56), on_wall(3, 0.4, 0.0, 0.30))
	solid_round(0.18, 0.32, on_wall(3, 0.40, 0.0, 0.86).origin)
	var node := Node3D.new()
	node.transform = on_wall(3, 0.40, 0.0, 0.86) * Transform3D(Basis(Vector3.UP, 0.25), Vector3.ZERO)
	add_child(node)
	Props.rest(node, "sit", [[Vector3(0.0, 0.338, -0.02), 0.0]])
	# In the corner a low bookcase, and a big soft bear on it.
	var case := on_wall(3, -1.86)
	paint.add(Paint.block(Vector3(1.10, 0.82, 0.02), 0.003), case * Transform3D(Basis(), Vector3(0.0, 0.42, 0.012)), Paint.tone(WOOD, -0.2))
	for x: float in [-0.55, 0.0, 0.55]:
		paint.add(Paint.block(Vector3(0.045, 0.84, 0.29), 0.012), case * Transform3D(Basis(), Vector3(x, 0.42, 0.15)), WOOD, 0.7)
	for up: float in [0.06, 0.43, 0.83]:
		paint.add(Paint.block(Vector3(1.16, 0.034, 0.31), 0.010), case * Transform3D(Basis(), Vector3(0.0, up, 0.155)), PALE, 0.8)
	Join.books(paint, case * Transform3D(Basis(), Vector3(-0.275, 0.077, 0.02)), 0.48, 0.32, 5)
	Join.books(paint, case * Transform3D(Basis(), Vector3(0.275, 0.447, 0.02)), 0.46, 0.34, 9)
	paint.pour(Props.make("basket"), case * Transform3D(Basis.from_scale(Vector3.ONE * 0.88), Vector3(0.275, 0.077, 0.16)))
	paint.pour(Props.make("flower_pot:3"), case * Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * 0.9), Vector3(-0.27, 0.447, 0.15)))
	Plush.bear(paint, case * Transform3D(Basis(Vector3.UP, PI + 0.25), Vector3(0.18, 0.847, 0.16)), 0.46)
	paint.pour(Props.make("lantern"), case * Transform3D(Basis(), Vector3(-0.36, 1.157, 0.15)))
	solid(Vector3(1.16, 0.85, 0.32), on_wall(3, -1.86, 0.0, 0.16))
	Join.picture(paint, on_wall(3, -1.86, 1.86, 0.02), 0.52, 0.62, "moon", Join.BRASS)


## A chest of drawers with her treasures, beside the bed.
func _build_drawers() -> void:
	var at := on_wall(2, -2.12)
	Join.cupboard(paint, at, 1.24, 0.40, 0.46, 2, Pal.CLOTH["SKY"], WOOD, false, true)
	Join.cupboard(paint, at * Transform3D(Basis(), Vector3(0.0, 0.36, 0.0)), 1.24, 0.36, 0.46, 3, Pal.CLOTH["SKY"], WOOD, true, true)
	var top := at * Transform3D(Basis(), Vector3(0.0, 0.72, 0.0))
	# A globe of snow with her rocket in it.
	var snow := top * Transform3D(Basis(), Vector3(-0.40, 0.0, 0.22))
	paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.095, 0.0), Vector2(0.085, 0.045), Vector2(0.0, 0.045)], 14), snow, Join.VELVET)
	paint.add(Paint.ball(0.098, 14, 9), snow * Transform3D(Basis(), Vector3(0.0, 0.122, 0.0)), [Color("cfe6ec"), Color("9fc3cf")])
	paint.add(Paint.plate(Paint.heart(0.07), 0.01, 0.002), snow * Transform3D(Basis(), Vector3(0.0, 0.125, 0.098)), Join.VELVET)
	Join.picture(paint, top * Transform3D(Basis(Vector3.UP, 0.15) * Basis(Vector3.RIGHT, -0.14), Vector3(-0.10, 0.145, 0.14)), 0.26, 0.22, "rocket", STARS)
	Join.candle(paint, top * Transform3D(Basis(), Vector3(0.20, 0.0, 0.28)), 0.09)
	paint.pour(Props.make("flower_pot:2"), top * Transform3D(Basis.from_scale(Vector3.ONE * 0.62), Vector3(0.44, 0.0, 0.20)))
	Join.picture(paint, on_wall(2, -2.12, 1.76, 0.02), 0.66, 0.50, "cat", STARS)
	ground_under(Vector2(1.24, 0.46), on_wall(2, -2.12, 0.0, 0.23))
	paint.group = 2
	solid(Vector3(1.26, 0.74, 0.48), on_wall(2, -2.12, 0.0, 0.24))


## The bench of the soft toys along the wall to the dressing room.
func _build_toys() -> void:
	var at := on_wall(1, -1.70)
	paint.add(Paint.block(Vector3(1.90, 0.05, 0.38), 0.016), at * Transform3D(Basis(), Vector3(0.0, 0.285, 0.22)), PALE, 0.9)
	for x: float in [-0.82, 0.0, 0.82]:
		paint.add(Paint.block(Vector3(0.06, 0.27, 0.32), 0.016), at * Transform3D(Basis(), Vector3(x, 0.135, 0.22)), WOOD, 0.7)
	paint.add(Paint.cushion(Vector3(1.84, 0.05, 0.36), 0.008, 0.020, 4), at * Transform3D(Basis(), Vector3(0.0, 0.330, 0.22)), CORAL)
	var sit := func(k: int) -> Transform3D: return at * Transform3D(Basis(Vector3.UP, PI + [0.25, -0.1, 0.15, -0.2, 0.1][k]), Vector3(-0.74 + k * 0.37, 0.355, 0.20))
	Plush.kitten(paint, sit.call(0), 0.36, {"wood": [Color("c9bfb2"), Color("938a80")], "mark": [Color("9b9188"), Color("6f675f")]}, Join.VELVET)
	Plush.bunny(paint, sit.call(1), 0.34)
	Plush.kitten(paint, sit.call(2), 0.44, {}, NIGHT)
	Plush.bear(paint, sit.call(3), 0.36)
	Plush.kitten(paint, sit.call(4), 0.33, {"wood": [Color("f3e6cb"), Color("cdb491")], "mark": [Color("e2a765"), Color("ae7445")]}, Pal.LEAF)
	ground_under(Vector2(1.9, 0.38), on_wall(1, -1.70, 0.0, 0.2))
	paint.group = 1
	solid(Vector3(1.90, 0.34, 0.40), on_wall(1, -1.70, 0.0, 0.22))
	# Little flags over them.
	var line := []
	for k in 8:
		var t := k / 7.0
		line.append(on_wall(1, -2.75 + t * 2.10, 1.98 - 0.20 * (1.0 - pow(t * 2.0 - 1.0, 2.0)), 0.04).origin)
	paint.add(Paint.tube(line, 0.006, 4, 1), Transform3D.IDENTITY, Join.LINEN)
	for k in 7:
		var here: Vector3 = (line[k] as Vector3).lerp(line[k + 1], 0.5)
		var way: Vector3 = ((line[k + 1] as Vector3) - (line[k] as Vector3)).normalized()
		var hang := Transform3D(Basis(way, Vector3.UP, way.cross(Vector3.UP)).orthonormalized(), here)
		paint.add(Paint.plate([Vector2(-0.10, 0.0), Vector2(0.10, 0.0), Vector2(0.0, -0.20)], 0.012, 0.003), hang, [CORAL, STARS, Pal.LEAF, Join.LINEN, NIGHT, STARS, Join.VELVET][k])
	Join.picture(paint, on_wall(1, -1.70, 1.22, 0.02), 0.44, 0.34, "boat", WOOD)
	Join.picture(paint, on_wall(0, 0.18, 1.62, 0.02), 0.50, 0.62, "flower", WOOD)


## The rug of the moon, and the planets that go round over it.
func _build_middle() -> void:
	var at := on_floor(-6.55, 7.35)
	Join.round_rug(paint, at, [[1.30, Join.LINEN, 18], [1.12, NIGHT], [1.05, NIGHT]])
	var lie := Basis(Vector3.RIGHT, -PI * 0.5)
	var crescent := []
	for k in 15:
		var a := -PI * 0.5 + k * PI / 14.0
		crescent.append(Vector2(cos(a), sin(a)) * 0.60)
	for k in range(13, 0, -1):
		var a := -PI * 0.5 + k * PI / 14.0
		crescent.append(Vector2(cos(a) * 0.24, sin(a) * 0.60))
	paint.add(Paint.plate(crescent, 0.014, 0.004), at * Transform3D(Basis(Vector3.UP, 0.5) * lie, Vector3(-0.12, 0.030, 0.0)), STARS)
	for k in 7:
		var a := k * 2.399
		var r := 0.55 + 0.32 * fposmod(k * 0.618, 1.0)
		paint.add(Paint.plate(Paint.star(5, 0.09, 0.040), 0.014, 0.003), at * Transform3D(Basis(Vector3.UP, a) * lie, Vector3(0.12 + cos(a) * r, 0.030, sin(a) * r)), Join.LINEN if k % 2 == 0 else STARS)
	# The lamp is the sun.
	paint.group = CEILING
	var sun := Vector3(-6.55, ground + 2.52, 7.35)
	paint.add(Paint.tube([sun + Vector3.UP * 0.15, sun + Vector3.UP * 0.72], 0.008, 5, 1), Transform3D.IDENTITY, Pal.DARK)
	paint.put(Paint.ball(0.17, 16, 10), sun, [Color("ffe3a0")])
	for k in 10:
		var a := k * TAU / 10.0
		paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.036, 0.0), Vector2(0.0, 0.11)], 6), Transform3D(Basis(Vector3(0.0, -1.0, 0.0), Vector3(cos(a), 0.0, sin(a)), Vector3(cos(a), 0.0, sin(a)).cross(Vector3(0.0, -1.0, 0.0)) * -1.0).orthonormalized(), sun + Vector3(cos(a), 0.0, sin(a)) * 0.165), [Color("ffc766")])
	_planets = Node3D.new()
	_planets.position = sun
	add_child(_planets)
	note_loose(_planets)
	part(func(p: Paint) -> void:
		for k in 5:
			var a := k * 2.2
			var r: float = [0.34, 0.46, 0.60, 0.74, 0.86][k]
			var place := Vector3(cos(a) * r, -0.10 - 0.05 * (k % 3), sin(a) * r)
			p.add(Paint.tube([Vector3(0.0, 0.20, 0.0), Vector3(place.x, 0.16, place.z)], 0.005, 4, 1), Transform3D.IDENTITY, Join.BRASS)
			p.add(Paint.tube([Vector3(place.x, 0.16, place.z), place], 0.003, 4, 1), Transform3D.IDENTITY, Pal.DARK)
			p.add(Paint.ball([0.055, 0.070, 0.090, 0.075, 0.060][k], 12, 8), Transform3D(Basis(), place), [Pal.GINGER, Pal.CLOTH["SKY"], CORAL, Pal.LEAF, Pal.CLOTH["LILAC"]][k])
			if k == 2:
				p.add(Paint.hoop(0.140, 0.012, 20, 5), Transform3D(Basis.from_euler(Vector3(0.35, 0.0, 0.2)), place), STARS), Transform3D.IDENTITY, _planets, false)
	note_loose(lamp(sun + Vector3.DOWN * 0.25, Color(1.0, 0.86, 0.62), 0.55, 4.6), CEILING)


func _process(delta: float) -> void:
	_time += delta
	if _planets != null:
		_planets.rotation.y = _time * 0.22
	if _quilt != null:
		_covers = move_toward(_covers, _wants, delta / 0.8)
		var k := smoothstep(0.0, 1.0, _covers)
		var breath := 0.03 * sin(_time * 1.3) * k
		_quilt.scale = Vector3(1.0 + 0.36 * k, 1.0 + (1.25 + breath) * k, 1.0)
		if _cat != null:
			_cat.position.y = 0.105 * (_quilt.scale.y - 1.0)
