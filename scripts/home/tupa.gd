extends "res://scripts/home/room.gd"
## Tupa: the living room with the hearth and the kitchen corner. The front door is here.
##
## At the left of the door the hearth, the sofa of two cats, the clock and the books; at the right the
## kitchen with its stove and the table. The way from the door straight on to the dressing room is free.

const Props := preload("res://scripts/props.gd")
const Campfire := preload("res://scripts/campfire.gd")

const Plain := preload("res://scripts/home/goods/plain.gd")
const Robot := preload("res://scripts/home/goods/robot.gd")

const WOOD := [Color("b57e50"), Color("83553a")]
const PALE := [Color("cf9a62"), Color("97683f")]
const STONE := [Color("cdbb9d"), Color("9b8670")]
const FRONTS := [Color("7fae9b"), Color("557f72")]
const IRON := [Color("5b5257"), Color("3b343b")]
const LIME := [Color("f6ead0"), Color("cdb692")]

## Where things are, for the other functions and the furniture that is bought.
const Memories := preload("res://scripts/home/memories.gd")
const Picnic := preload("res://scripts/picnic.gd")
const HEARTH := -1.2      # along wall 3
const SOFA := 1.62        # along wall 2
const TABLE := Vector2(3.0, -1.0)

var _memories: Memories
var _pendulum: Node3D
var _hands: Array = []
var _fire: OmniLight3D
var _steam: Array = []
var _lid: Node3D
var _water: Node3D
var _runs := 0.0
var _time := 0.0
var _mouse: Node3D
var _mouse_door: Node3D
var _peeks := 0.0


func _init() -> void:
	super()
	corners = Plan.TUPA
	high = 3.3
	walls_look = {"color": [Color("f1e4bd"), Color("cdb287")], "kind": 2, "figure": 3, "cell": 0.42, "a": [Color("a9b887"), Color("81906a")], "b": [Color("dd8f72"), Color("b06a58")],
			"dado": 0.95, "panel": [Color("93a678"), Color("6d7f5b")], "ceiling": [Color("e2c394"), Color("b18c66")], "ceiling_board": 0.26}
	floor_look = {"color": [Color("c9935f"), Color("94643f")], "a": [Color("b97f50"), Color("855636")], "kind": 0, "cell": 0.27}
	windows = [
		{"wall": 0, "u": -2.6, "wide": 1.7, "low": 0.95, "top": 2.35, "arch": 0.3, "deep": 0.42, "bars": [1, 1]},
		{"wall": 0, "u": 4.35, "wide": 1.4, "low": 1.05, "top": 2.3, "arch": 0.25, "deep": 0.42, "bars": [1, 1]},
	]


func furnish() -> void:
	_build_door()
	await home.breathe()
	_build_hearth()
	await home.breathe()
	_build_sofa()
	_build_memories()
	await home.breathe()
	_build_clock()
	await home.breathe()
	_build_books()
	await home.breathe()
	_build_window_seat()
	await home.breathe()
	_build_kitchen()
	await home.breathe()
	_build_table()
	await home.breathe()
	_build_beams()
	await home.breathe()
	_lay_rugs()
	await home.breathe()
	_build_mouse()
	for_sale("furn_chair", on_floor(-4.35, -0.62, 148.0), func(it: Node3D) -> void:
		put_clay(it, "home_armchair")
		Props.rest(it, "sit", [[Vector3(0.0, 0.325, -0.06), 0.0]]), Vector3(0.8, 0.45, 0.72))
	for_sale("furn_lamp", on_floor(-3.42, -1.05), _floor_lamp, Vector3(0.24, 1.2, 0.24))
	for_sale("furn_plant", on_floor(-5.35, -3.45), _big_plant, Vector3(0.45, 0.8, 0.45))
	for_sale("furn_rug", on_floor(-1.0, -1.35), func(it: Node3D) -> void:
		part(func(p: Paint) -> void:
			Join.round_rug(p, Transform3D.IDENTITY, [[1.02, Pal.CLOTH["SKY"], 14], [0.86, Join.LINEN], [0.80, Pal.DENIM], [0.52, Join.LINEN], [0.47, Pal.CLOTH["SKY"]]])
			for k in 8:
				p.add(Paint.plate(Paint.star(5, 0.085, 0.038), 0.012, 0.003), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(cos(k * TAU / 8.0) * 0.67, 0.036, sin(k * TAU / 8.0) * 0.67)), [Color("f6dc93"), Color("c9a765")])
			Join.clay(p, "home_cat_head", Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, PI * 0.5).scaled_local(Vector3(1.30, 1.30, 0.07)), Vector3(0.0, 0.044, 0.33)), {"foot": Pal.DENIM}), Transform3D.IDENTITY, it, false))
	await home.breathe()
	await _sell()
	perch(on_floor(-4.75, 0.15, 60.0), {"work": "sleep", "also": ["loaf", "wash", "sleep"]})
	perch(on_wall(0, -2.95, 0.405, 0.23) * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), {"work": "loaf", "also": ["sit", "sleep"]})


## What else she can buy for this room (scripts/home/goods/).
func _sell() -> void:
	sample_book(on_wall(2, 0.72, 1.50), Vector3(2.0, 1.9, 3.2), Vector3(-4.0, 0.9, -0.7))
	offer("furn_piano", on_wall(2, -3.85), preload("res://scripts/home/goods/piano.gd"))
	await home.breathe()
	offer("furn_portrait", on_wall(2, -3.85, 2.02), preload("res://scripts/home/goods/portrait.gd"))
	await home.breathe()
	offer("furn_gramophone", on_wall(1, 3.47), preload("res://scripts/home/goods/gramophone.gd"))
	await home.breathe()
	offer("furn_disco", Transform3D(Basis(), Vector3(2.45, high, 1.75)), preload("res://scripts/home/goods/disco.gd"))
	await home.breathe()
	offer("furn_rocking", on_floor(-1.0, 1.15, 84.0), preload("res://scripts/home/goods/rocking_chair.gd"))
	await home.breathe()
	offer("furn_cuckoo", on_wall(2, 2.86, 1.70), preload("res://scripts/home/goods/cuckoo.gd"))
	await home.breathe()
	offer("furn_palm", on_wall(0, -0.98), preload("res://scripts/home/goods/palm.gd"))
	await home.breathe()
	offer("furn_sunflower", on_wall(0, -4.06, 0.0, 0.38), preload("res://scripts/home/goods/sunflower.gd"))
	await home.breathe()
	offer("furn_icecream", on_wall(0, 2.58), preload("res://scripts/home/goods/icecream.gd"))
	await home.breathe()
	Robot.way = [Vector2(0.22, -2.2), Vector2(0.22, 0.0), Vector2(0.20, 2.35), Vector2(0.55, 3.2), Vector2(1.65, 3.15), Vector2(2.0, 2.3), Vector2(1.95, 0.4), Vector2(1.85, -1.8), Vector2(1.1, -2.6)]
	paint.group = STAYS
	offer("furn_robot", Transform3D.IDENTITY, Robot)
	await home.breathe()
	offer("furn_rug_rag", on_floor(TABLE.x, TABLE.y), Plain.rag_rug, Vector3.ZERO, false)
	await home.breathe()
	# A rose climbs round the doorway of the dressing room, and little lamps hang along the walls.
	var arch: Array = outline_of({"u": 0.0, "wide": 2.3, "low": 0.0, "top": 2.62, "arch": 0.85}, 0.235, 14)
	offer("furn_roses", on_wall(2, -1.5), func(p: Paint) -> void: Plain.rose_vine(p, arch))
	await home.breathe()
	for i in 4:
		var long: float = walls[i]["long"] - 0.08
		offer("furn_fairy", on_wall(i, 0.0, high - 0.30), func(p: Paint) -> void: Plain.fairy_lights(p, long, roundi(long / 1.35)), Vector3.ZERO, false)


func _build_door() -> void:
	var at := on_wall(0, 1.5)
	var outline: Array = outline_of({"u": 0.0, "wide": 1.10, "low": 0.0, "top": 2.02, "arch": 0.48}, 0.0, 14)
	paint.add(Paint.plate(outline, 0.07, 0.014), at * Transform3D(Basis(), Vector3(0.0, 0.0, 0.02)), Pal.LEAF, 0.5)
	for k in 4:
		var x := (k - 1.5) * 0.22
		paint.add(Paint.block(Vector3(0.014, 1.80 - absf(k - 1.5) * 0.14, 0.012), 0.003), at * Transform3D(Basis(), Vector3(x, 0.92 - absf(k - 1.5) * 0.05, 0.054)), Paint.tone(Pal.LEAF, -0.16))
	var line := []
	for p: Vector2 in outline_of({"u": 0.0, "wide": 1.10, "low": -0.02, "top": 2.02, "arch": 0.48}, 0.05, 14):
		line.append(at * Vector3(p.x, p.y, 0.03))
	paint.add(Paint.bar(line, 0.14, 0.10, at.basis.z, 0.022), Transform3D.IDENTITY, WOOD, 0.9)
	# A round window, hinges, the handle, and the little door of the cats.
	paint.add(Paint.plate(Paint.round_edge(0.17, 22), 0.02, 0.005), at * Transform3D(Basis(), Vector3(0.0, 1.42, 0.058)), [Color("d5ecec"), Color("9fc4c6")])
	paint.add(Paint.hoop(0.18, 0.026, 22, 6), at * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 1.42, 0.066)), Join.BRASS)
	for turn in 2:
		paint.add(Paint.block(Vector3(0.34, 0.018, 0.016), 0.004), at * Transform3D(Basis(Vector3.BACK, turn * PI * 0.5), Vector3(0.0, 1.42, 0.070)), Join.BRASS)
	for up: float in [0.62, 1.62]:
		paint.add(Paint.bar([Vector3(-0.52, up, 0.062), Vector3(-0.30, up, 0.062), Vector3(-0.18, up, 0.062)], [0.050, 0.040, 0.012], 0.014, Vector3.BACK, 0.004), at, IRON)
	paint.add(Paint.hoop(0.042, 0.011, 14, 6), at * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.40, 0.90, 0.075)), Join.BRASS)
	paint.add(Paint.ball(0.022, 8, 5), at * Transform3D(Basis(), Vector3(0.40, 0.942, 0.068)), Join.BRASS)
	var flap: Array = outline_of({"u": 0.0, "wide": 0.30, "low": 0.0, "top": 0.36, "arch": 0.15}, 0.0, 10)
	paint.add(Paint.plate(flap.map(func(p: Vector2) -> Vector2: return p * 1.16), 0.02, 0.006), at * Transform3D(Basis(), Vector3(0.0, 0.035, 0.058)), WOOD)
	var cat_door := Node3D.new()
	cat_door.transform = at * Transform3D(Basis(), Vector3(0.0, 0.40, 0.074))
	add_child(cat_door)
	note_loose(cat_door)
	part(func(p: Paint) -> void:
		p.add(Paint.plate(flap, 0.014, 0.004), Transform3D(Basis(), Vector3(0.0, -0.355, 0.0)), Pal.YELLOW)
		_paw(p, Transform3D(Basis(), Vector3(0.0, -0.19, 0.010)), 0.5, Pal.DARK), Transform3D.IDENTITY, cat_door, false)
	cat_door.set_meta("swing", 0.0)
	_swings = cat_door
	# The mat, and a lantern beside the door.
	var mat := on_floor(1.0, -3.28)
	paint.add(Paint.plate(Paint.round_rect(1.02, 0.62, 0.12), 0.018, 0.006), mat * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.010, 0.0)), Pal.GINGER)
	paint.add(Paint.plate(Paint.round_rect(0.90, 0.50, 0.09), 0.018, 0.004), mat * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.014, 0.0)), PALE)
	for side: float in [-1.0, 1.0]:
		_paw(paint, mat * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5) * Basis(Vector3.BACK, side * 0.22), Vector3(side * 0.20, 0.028, 0.02)), 0.95, Pal.DARK)
	paint.pour(Props.make("lantern:wall"), on_wall(0, 0.52, 1.72, 0.0) * Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.0, 0.13)))
	# Pegs with a scarf, and umbrellas in a jar.
	paint.add(Paint.bar([Vector3(-0.42, 0.0, 0.0), Vector3(0.42, 0.0, 0.0)], 0.10, 0.03, Vector3.BACK, 0.010), on_wall(0, 0.10, 1.22, 0.02), WOOD, 0.7)
	for k in 4:
		paint.add(Paint.tube([Vector3(0.0, 0.0, 0.0), Vector3(0.0, -0.004, 0.06), Vector3(0.0, 0.02, 0.075)], 0.010, 6, 2), on_wall(0, 0.10 + (k - 1.5) * 0.22, 1.215, 0.03), Join.BRASS)
	var scarf := Paint.drape(0.13, 0.50, 2, 0.02, 0.9, 0.5, 0.0, 0.01)
	paint.add(scarf, on_wall(0, -0.23, 1.22, 0.085), Join.VELVET)
	paint.add(Paint.drape(0.12, 0.42, 2, 0.02, 0.9, 0.5, 0.0, 0.01), on_wall(0, -0.20, 1.22, 0.10), Join.LINEN)
	paint.pour(Props.make("basket"), on_wall(0, 0.32, 0.98, 0.15) * Transform3D(Basis.from_scale(Vector3.ONE * 0.62), Vector3.ZERO))
	var jar := on_wall(0, -0.25, 0.0, 0.24)
	paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.10, 0.0), Vector2(0.125, 0.10), Vector2(0.115, 0.26), Vector2(0.13, 0.32), Vector2(0.112, 0.32), Vector2(0.10, 0.26), Vector2(0.0, 0.22)], 14), jar, Pal.DENIM)
	for k in 2:
		var lean := jar * Transform3D(Basis.from_euler(Vector3(0.10, k * 2.2, 0.16 - k * 0.30)), Vector3(0.03 - k * 0.06, 0.10, 0.0))
		var color: Array = [Join.VELVET, Pal.YELLOW][k]
		paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.010, 0.02), Vector2(0.040, 0.22), Vector2(0.032, 0.46), Vector2(0.008, 0.50), Vector2(0.0, 0.50)], 8), lean, color)
		paint.add(Paint.tube([Vector3(0.0, 0.48, 0.0), Vector3(0.0, 0.66, 0.0), Vector3(0.025, 0.70, 0.0), Vector3(0.055, 0.68, 0.0), Vector3(0.055, 0.64, 0.0)], 0.010, 6, 2), lean, WOOD)
	solid_round(0.13, 0.6, jar.origin)
	spot(on_wall(0, 1.5, 0.0, 0.42), "[E]  Ulos", func(_who: Node) -> void: home.go(false), Vector2(0.5, 0.25), 0.8)


var _swings: Node3D
var _tongues: Array = []


## The print of a paw in the XY plane, about .2 m wide.
static func _paw(p: Paint, at: Transform3D, size: float, colors: Array) -> void:
	p.add(Paint.plate(Paint.round_edge(0.055 * size, 14).map(func(v: Vector2) -> Vector2: return Vector2(v.x * 1.15, v.y * 0.92)), 0.008, 0.002), at, colors)
	for k in 4:
		var a := PI * (0.5 + (k - 1.5) * 0.235)
		p.add(Paint.plate(Paint.round_edge(0.024 * size, 10), 0.008, 0.002), at * Transform3D(Basis(), Vector3(cos(a) * 0.088 * size, sin(a) * 0.088 * size - 0.004, 0.0)), colors)


func _build_hearth() -> void:
	var at := on_wall(3, HEARTH)
	bulges.append(Vector4(3, HEARTH, 1.10, 0.60))
	var half := 1.05
	var deep := 0.56
	var inside := func(p: Vector2) -> bool: return absf(p.x) < 0.56 and p.y < 0.52 or p.distance_to(Vector2(0.0, 0.46)) < 0.545
	# The stone it stands on.
	var step := [Vector2(-1.22, 0.0), Vector2(1.22, 0.0)]
	for k in 13:
		var a := k * PI / 12.0
		step.append(Vector2(cos(a) * 1.22, 0.62 + sin(a) * 0.55))
	paint.add(Paint.plate(step, 0.12, 0.028), at * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.06, 0.0)), Paint.tone(STONE, -0.08), 0.0)
	# What is behind the stones: dark, with the hollow for the fire.
	var dark := [Color("6f5b4f"), Color("4c3b36")]
	var soot := [Color("4a3833"), Color("332625")]
	for side: float in [-1.0, 1.0]:
		paint.add(Paint.block(Vector3(0.50, 1.14, deep), 0.01), at * Transform3D(Basis(), Vector3(side * 0.79, 0.66, deep * 0.5)), dark)
	paint.add(Paint.block(Vector3(2.08, 0.28, deep), 0.01), at * Transform3D(Basis(), Vector3(0.0, 1.09, deep * 0.5)), dark)
	var hollow := []
	for z: float in [deep, 0.06]:
		var row := []
		for k in 13:
			var a := PI * k / 12.0
			row.append(Vector3(cos(a) * 0.54, 0.44 + sin(a) * 0.51, z))
		row.push_front(Vector3(0.54, 0.10, z))
		row.append(Vector3(-0.54, 0.10, z))
		hollow.append(PackedVector3Array(row))
	paint.add(Paint.sheet(hollow, false, true), at, soot)
	paint.add(Paint.sheet(hollow), at, soot)
	paint.add(Paint.block(Vector3(1.12, 0.92, 0.03), 0.004), at * Transform3D(Basis(), Vector3(0.0, 0.55, 0.05)), soot)
	# The stones: the front, both sides, and the arch.
	Join.stones(paint, at * Transform3D(Basis(), Vector3(-half, 0.12, deep)), half * 2.0, 1.10, 0.185, STONE, 4, func(p: Vector2) -> bool: return inside.call(p - Vector2(half, -0.12)))
	for side: float in [-1.0, 1.0]:
		var turn := Basis(Vector3.UP, side * PI * 0.5)
		Join.stones(paint, at * Transform3D(turn, Vector3(side * half, 0.12, 0.02 if side < 0.0 else deep)), deep - 0.02, 1.10, 0.185, STONE, 9 + int(side))
	for k in 11:
		var a := PI * (k + 0.5) / 11.0
		var wedge := Basis(Vector3.BACK, a - PI * 0.5)
		paint.add(Paint.block(Vector3(0.150, 0.165 if k != 5 else 0.205, 0.11), 0.026), at * Transform3D(wedge, Vector3(cos(a) * 0.61, 0.44 + sin(a) * 0.60, deep + 0.012)), Paint.tones(Paint.tone(STONE, 0.05), 0.10, 5)[k % 5])
	paint.add(Paint.plate(Paint.heart(0.085), 0.02, 0.004), at * Transform3D(Basis(), Vector3(0.0, 1.045, deep + 0.070)), Join.VELVET)
	# The mantelpiece, and the chimney that grows narrower.
	paint.add(Paint.block(Vector3(2.42, 0.13, 0.74), 0.034), at * Transform3D(Basis(), Vector3(0.0, 1.285, 0.36)), WOOD, 1.0)
	for side: float in [-1.0, 1.0]:
		paint.add(Paint.block(Vector3(0.15, 0.17, 0.12), 0.03), at * Transform3D(Basis(), Vector3(side * 0.93, 1.15, deep + 0.06)), WOOD, 0.8)
	var hood := []
	for level: Array in [[1.34, 0.95, 0.52], [1.75, 0.86, 0.48], [2.30, 0.66, 0.42], [2.75, 0.58, 0.39], [3.32, 0.56, 0.38]]:
		var row := []
		var w: float = level[1]
		var d: float = level[2]
		for c: Vector2 in [Vector2(-w, 0.0), Vector2(-w, d - 0.08), Vector2(-w + 0.03, d - 0.02), Vector2(-w + 0.10, d), Vector2(0.0, d + 0.01), Vector2(w - 0.10, d), Vector2(w - 0.03, d - 0.02), Vector2(w, d - 0.08), Vector2(w, 0.0)]:
			row.append(Vector3(c.x, level[0], c.y))
		hood.append(PackedVector3Array(row))
	paint.add(Paint.sheet(hood), at, LIME)
	Join.picture(paint, at * Transform3D(Basis(Vector3.RIGHT, -0.10), Vector3(0.0, 1.96, 0.50)), 0.78, 0.56, "rocket", WOOD)
	# On the mantelpiece.
	var top := at * Transform3D(Basis(), Vector3(0.0, 1.35, 0.0))
	Join.candle(paint, top * Transform3D(Basis(), Vector3(-0.98, 0.0, 0.52)), 0.17)
	Join.candle(paint, top * Transform3D(Basis(), Vector3(-0.83, 0.0, 0.60)), 0.10)
	paint.pour(Props.make("flower_pot:3"), top * Transform3D(Basis(Vector3.UP, PI + 0.2).scaled(Vector3.ONE * 0.80), Vector3(0.95, 0.0, 0.50)))
	paint.pour(Props.make("cup"), top * Transform3D(Basis(Vector3.UP, 1.1), Vector3(0.66, 0.0, 0.62)))
	Join.picture(paint, top * Transform3D(Basis(Vector3.UP, 0.22) * Basis(Vector3.RIGHT, -0.16), Vector3(-0.60, 0.115, 0.60)), 0.17, 0.20, "cat")
	# A kettle over the fire, tools, logs, and a cushion for whoever comes.
	paint.add(Paint.tube([Vector3(-0.50, 0.78, 0.30), Vector3(-0.20, 0.83, 0.34), Vector3(0.0, 0.83, 0.36)], 0.014, 6), at, Pal.DARK)
	paint.add(Paint.tube([Vector3(0.0, 0.83, 0.36), Vector3(0.0, 0.74, 0.36)], 0.007, 5, 1), at, Pal.DARK)
	paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.085, 0.0), Vector2(0.115, 0.05), Vector2(0.095, 0.11), Vector2(0.05, 0.135), Vector2(0.015, 0.14), Vector2(0.015, 0.16), Vector2(0.0, 0.165)], 14), at * Transform3D(Basis(), Vector3(0.0, 0.545, 0.36)), IRON)
	paint.add(Paint.hoop(0.075, 0.008, 14, 5), at * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.67, 0.36)), Join.BRASS)
	var logs := at * Transform3D(Basis(), Vector3(-1.02, 0.12, 0.92))
	for k in 5:
		var where: Vector3 = [Vector3(-0.09, 0.055, 0.0), Vector3(0.03, 0.055, 0.02), Vector3(0.14, 0.05, -0.01), Vector3(-0.03, 0.15, 0.0), Vector3(0.09, 0.145, 0.01)][k]
		var roll := logs * Transform3D(Basis(Vector3.UP, sin(k * 3.0) * 0.10) * Basis(Vector3.RIGHT, PI * 0.5), where + Vector3(0.0, 0.0, -0.19))
		paint.add(Paint.drum(0.056, 0.052, 0.38, 9, 0.008), roll, [Color("8a5f45"), Color("5f4033")])
		paint.add(Paint.drum(0.044, 0.044, 0.392, 9), roll * Transform3D(Basis(), Vector3(0.0, -0.006, 0.0)), [Color("ecc995"), Color("bd9365")])
	paint.pour(Props.make("cushion:cat"), at * Transform3D(Basis(Vector3.UP, PI - 0.4), Vector3(0.78, 0.12, 1.0)))
	ground_under(Vector2(2.2, 0.6), on_wall(3, HEARTH, 0.0, 0.3))
	paint.group = 3
	solid(Vector3(2.12, 3.0, 0.60), on_wall(3, HEARTH, 0.0, 0.30))
	solid(Vector3(2.0, 0.12, 0.5), on_wall(3, HEARTH, 0.0, 0.82))
	var fire := Campfire.new()
	fire.in_fireplace = true
	fire.transform = at * Transform3D(Basis(), Vector3(0.0, 0.12, 0.27))
	add_child(fire)
	note_loose(fire)
	# (It cooks, but what burns here is bigger: embers, three logs and tongues of flame.)
	for flame: Node3D in fire._flames:
		flame.set_meta("away", true)
		flame.visible = false
	var bed := at * Transform3D(Basis(), Vector3(0.0, 0.12, 0.27))
	paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.36, 0.0), Vector2(0.28, 0.030), Vector2(0.0, 0.050)], 14), bed * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.55)), Vector3.ZERO), [Color("7a4038"), Color("55302e")])
	for k in 9:
		paint.add(Paint.ball(0.030, 7, 5), bed * Transform3D(Basis.from_scale(Vector3(1.2, 0.8, 1.0)), Vector3(-0.24 + k * 0.06, 0.036 + 0.010 * sin(k * 2.0), 0.07 * sin(k * 2.6))), [[Color("ff9a4a")], [Color("e2603a")], [Color("ffc067")]][k % 3])
	for k in 3:
		var tilt := Basis.from_euler(Vector3(0.0, [0.25, -0.35, 0.05][k], [PI * 0.5 - 0.10, PI * 0.5 + 0.16, PI * 0.5 - 0.03][k]))
		paint.add(Paint.drum(0.045, 0.040, 0.52, 9, 0.010), bed * Transform3D(tilt, Vector3(0.26, [0.085, 0.080, 0.155][k], [-0.045, 0.055, 0.0][k])), [Color("6d483a"), Color("4b332e")])
	for k in 5:
		var tongue := Node3D.new()
		tongue.transform = bed * Transform3D(Basis(), Vector3([-0.17, 0.15, 0.0, -0.08, 0.09][k], 0.10, [-0.02, -0.03, -0.05, 0.05, 0.06][k]))
		add_child(tongue)
		note_loose(tongue)
		var big: float = [0.75, 0.70, 1.15, 0.62, 0.55][k]
		part(func(p: Paint) -> void:
			for layer: Array in [[1.0, [Color("f2793a")], 0.0], [0.70, [Color("ffb04c")], 0.018], [0.42, [Color("ffe9a0")], 0.036]]:
				var w: float = layer[0] * 0.085 * (0.7 + big * 0.4)
				var h: float = layer[0] * 0.40 * big
				p.add(Paint.plate([Vector2(0.0, -0.03), Vector2(w * 0.7, -0.015), Vector2(w, h * 0.22), Vector2(w * 0.72, h * 0.50), Vector2(w * 0.25, h * 0.78), Vector2(w * 0.10, h), Vector2(-w * 0.22, h * 0.80), Vector2(-w * 0.62, h * 0.55), Vector2(-w, h * 0.25), Vector2(-w * 0.7, -0.015)], 0.030, 0.010), Transform3D(Basis(), Vector3(0.0, 0.0, layer[2])), layer[1]), Transform3D.IDENTITY, tongue, false)
		_tongues.append(tongue)
	_fire = lamp(at * Vector3(0.0, 0.75, 1.15), Color(1.0, 0.62, 0.32), 0.9, 3.7)
	note_loose(_fire)


func _build_sofa() -> void:
	var at := against(2, SOFA, 0.0, 0.50)
	Join.clay(paint, "home_sofa", at)
	Join.pillow(paint, at * Transform3D(Basis.from_euler(Vector3(-0.34, 0.25, 0.10)), Vector3(0.68, 0.455, 0.045)), 0.34, Pal.YELLOW, "star")
	Join.pillow(paint, at * Transform3D(Basis.from_euler(Vector3(-0.30, -0.20, -0.12)), Vector3(-0.70, 0.450, 0.050)), 0.33, Pal.LEAF, "cat")
	# A patchwork blanket thrown over the arm.
	var cloths := [Pal.CLOTH["SKY"], Join.LINEN, Pal.YELLOW, Pal.ROSE, Pal.LEAF, Pal.CLOTH["MINT"]]
	for i in 4:
		for j in 5:
			var t := j / 5.0
			var line := []
			for k in 3:
				var a := PI * (1.12 - 1.24 * (t + k * 0.1))
				line.append(Vector3(-0.875 + cos(a) * 0.125, 0.455 + sin(a) * 0.118 - maxf(0.0, absf(t + k * 0.1 - 0.5) - 0.34) * 0.75, -0.26 + (i + 0.5) * 0.105))
			paint.add(Paint.bar(line, 0.102, 0.014, Vector3.UP, 0.004), at, cloths[(i * 2 + j * 3 + i * j) % 6])
	ground_under(Vector2(1.9, 0.75), at, 0.55)
	paint.group = 2
	solid(Vector3(1.95, 0.44, 0.76), at)
	var sit := Node3D.new()
	sit.transform = at
	add_child(sit)
	Props.rest(sit, "sit", [[Vector3(0.40, 0.322, -0.06), 0.0], [Vector3(-0.40, 0.322, -0.06), 0.0]])
	# A small table with a book on it, and a basket of wool.
	var side := on_floor(-3.42, 3.42)
	paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.15, 0.0), Vector2(0.15, 0.02), Vector2(0.04, 0.045), Vector2(0.026, 0.10), Vector2(0.036, 0.20), Vector2(0.022, 0.32), Vector2(0.05, 0.40), Vector2(0.0, 0.40)], 12), side, WOOD, 0.4)
	paint.add(Paint.drum(0.235, 0.235, 0.032, 18, 0.010), side * Transform3D(Basis(), Vector3(0.0, 0.395, 0.0)), PALE, 0.8)
	paint.pour(Props.make("cup"), side * Transform3D(Basis(Vector3.UP, 0.6), Vector3(0.10, 0.427, 0.06)))
	paint.add(Paint.block(Vector3(0.15, 0.028, 0.20), 0.007), side * Transform3D(Basis(Vector3.UP, 0.5), Vector3(-0.07, 0.441, -0.03)), Pal.DENIM)
	paint.add(Paint.block(Vector3(0.13, 0.024, 0.17), 0.006), side * Transform3D(Basis(Vector3.UP, 0.8), Vector3(-0.07, 0.467, -0.03)), Join.VELVET)
	solid_round(0.22, 0.43, side.origin)
	var wool := on_floor(-0.86, 3.30, 30.0)
	paint.pour(Props.make("basket"), wool * Transform3D(Basis.from_scale(Vector3.ONE * 0.80), Vector3.ZERO))
	for k in 4:
		paint.add(Paint.ball(0.078, 10, 7), wool * Transform3D(Basis(), Vector3(cos(k * 1.7) * 0.075, 0.115 + k % 2 * 0.03, sin(k * 1.7) * 0.06)), [Join.VELVET, Pal.YELLOW, Pal.CLOTH["SKY"], Pal.LEAF][k])
	var away := on_floor(-1.35, 2.62)
	paint.add(Paint.ball(0.075, 12, 8), away * Transform3D(Basis(), Vector3(0.0, 0.074, 0.0)), Join.VELVET)
	for k in 3:
		paint.add(Paint.hoop(0.0755, 0.005, 14, 4), away * Transform3D(Basis.from_euler(Vector3(k * 1.1, 0.0, 0.5 + k * 0.9)), Vector3(0.0, 0.074, 0.0)), Paint.tone(Join.VELVET, 0.12))
	paint.add(Paint.tube([Vector3(-0.86, 0.17, 3.18), Vector3(-0.92, 0.01, 3.02), Vector3(-1.20, 0.006, 2.95), Vector3(-1.02, 0.006, 2.86), Vector3(-1.32, 0.006, 2.79), Vector3(-1.33, 0.02, 2.68)], 0.005, 4, 4), Transform3D.IDENTITY, Join.VELVET)


## Photographs of her picnics over the sofa, and before it a table with the album and her flowers (memories.gd).
func _build_memories() -> void:
	var at := on_floor(-2.15, 2.34, 180.0, 0.300)
	_memories = Memories.new()
	_memories.room = self
	add_child(_memories)
	_memories.set_up(2, SOFA + 0.17, 2.02, at)
	_memories.set_vase(at * Transform3D(Basis(Vector3.UP, 0.12), Vector3(0.29, 0.0, 0.02)))
	solid(Vector3(0.92, 0.30, 0.44), at * Transform3D(Basis(), Vector3(0.0, -0.30, 0.0)))
	ground_under(Vector2(0.98, 0.52), on_floor(-2.15, 2.34), 0.55)
	spot(on_floor(-1.99, 2.20), "[E]  Retkikirja", func(_who: Node) -> void:
		var log_: Array = Picnic.album()["log"]
		Game.page_requested.emit("res://scripts/ui_picnics.gd", {"place": log_[-1].get("at", "meadow") if not log_.is_empty() else "meadow"}), Vector2(0.26, 0.30), 0.85)
	spot(on_floor(-2.44, 2.20), func() -> String: return "[E]  Kukat maljakkoon" if Game.count("bouquet") > 0 else "", _memories.give_flowers, Vector2(0.24, 0.30), 0.95)


func _build_clock() -> void:
	var at := on_wall(2, 0.16)
	paint.add(Paint.block(Vector3(0.50, 0.42, 0.33), 0.020), at * Transform3D(Basis(), Vector3(0.0, 0.21, 0.175)), WOOD, 0.9)
	paint.add(Paint.block(Vector3(0.36, 0.30, 0.02), 0.012), at * Transform3D(Basis(), Vector3(0.0, 0.22, 0.342)), PALE, 0.6)
	paint.add(Paint.block(Vector3(0.38, 0.98, 0.05), 0.014), at * Transform3D(Basis(), Vector3(0.0, 0.88, 0.05)), WOOD, 0.7)
	for side: float in [-1.0, 1.0]:
		paint.add(Paint.block(Vector3(0.055, 0.98, 0.25), 0.014), at * Transform3D(Basis(), Vector3(side * 0.165, 0.88, 0.165)), WOOD, 0.8)
	paint.add(Paint.block(Vector3(0.28, 0.93, 0.02), 0.002), at * Transform3D(Basis(), Vector3(0.0, 0.88, 0.075)), [Color("4e3a3c"), Color("35282d")])
	# The head: a round face between two ears.
	paint.add(Paint.block(Vector3(0.52, 0.56, 0.31), 0.030), at * Transform3D(Basis(), Vector3(0.0, 1.64, 0.170)), WOOD, 0.9)
	var crown := [Vector2(-0.28, 0.0), Vector2(0.28, 0.0), Vector2(0.285, 0.06), Vector2(0.255, 0.235), Vector2(0.225, 0.240), Vector2(0.125, 0.125), Vector2(0.0, 0.105), Vector2(-0.125, 0.125), Vector2(-0.225, 0.240), Vector2(-0.255, 0.235), Vector2(-0.285, 0.06)]
	paint.add(Paint.plate(crown, 0.32, 0.022), at * Transform3D(Basis(), Vector3(0.0, 1.905, 0.175)), WOOD)
	paint.add(Paint.plate(Paint.round_edge(0.215, 26), 0.02, 0.005), at * Transform3D(Basis(), Vector3(0.0, 1.64, 0.332)), Join.LINEN)
	paint.add(Paint.hoop(0.218, 0.020, 26, 6), at * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 1.64, 0.340)), Join.BRASS)
	for k in 12:
		var a := k * TAU / 12.0
		paint.add(Paint.block(Vector3(0.012, 0.045 if k % 3 == 0 else 0.022, 0.008), 0.002), at * Transform3D(Basis(Vector3.BACK, -a), Vector3(sin(a) * 0.168, 1.64 + cos(a) * 0.168, 0.345)), Pal.DARK)
	for side: float in [-1.0, 1.0]:
		paint.add(Paint.plate(Paint.round_edge(0.020, 8), 0.006, 0.001), at * Transform3D(Basis(), Vector3(side * 0.060, 1.690, 0.344)), Pal.ROSE)
	for k in 2:
		var hand := Node3D.new()
		hand.transform = at * Transform3D(Basis(), Vector3(0.0, 1.64, 0.353 + k * 0.007))
		add_child(hand)
		note_loose(hand)
		part(func(p: Paint) -> void:
			var long := 0.100 if k == 0 else 0.150
			p.add(Paint.plate([Vector2(-0.008, -0.025), Vector2(0.008, -0.025), Vector2(0.015 - k * 0.004, long * 0.6), Vector2(0.0, long), Vector2(-0.015 + k * 0.004, long * 0.6)], 0.006, 0.0015), Transform3D.IDENTITY, Pal.DARK)
			p.add(Paint.ball(0.013, 7, 5), Transform3D.IDENTITY, Join.BRASS), Transform3D.IDENTITY, hand, false)
		_hands.append(hand)
	_pendulum = Node3D.new()
	_pendulum.transform = at * Transform3D(Basis(), Vector3(0.0, 1.36, 0.14))
	add_child(_pendulum)
	note_loose(_pendulum)
	part(func(p: Paint) -> void:
		p.add(Paint.block(Vector3(0.012, 0.66, 0.008), 0.002), Transform3D(Basis(), Vector3(0.0, -0.33, 0.0)), Join.BRASS)
		p.add(Paint.plate(Paint.round_edge(0.075, 18), 0.024, 0.008), Transform3D(Basis(), Vector3(0.0, -0.70, 0.0)), Join.BRASS)
		for side: float in [-1.0, 1.0]:
			p.add(Paint.plate([Vector2(-0.030, 0.0), Vector2(0.030, 0.0), Vector2(0.0, 0.055)], 0.020, 0.006), Transform3D(Basis(Vector3.BACK, side * -0.55), Vector3(side * 0.050, -0.648, 0.0)), Join.BRASS), Transform3D.IDENTITY, _pendulum, false)
	ground_under(Vector2(0.5, 0.33), on_wall(2, 0.16, 0.0, 0.17))
	paint.group = 2
	solid(Vector3(0.52, 2.0, 0.34), on_wall(2, 0.16, 0.0, 0.17))


func _build_books() -> void:
	# The bookcase between the hearth and the corner.
	var at := on_wall(3, -3.13)
	var wide := 1.36
	var tall := 2.02
	paint.add(Paint.block(Vector3(wide - 0.04, tall - 0.04, 0.02), 0.003), at * Transform3D(Basis(), Vector3(0.0, tall * 0.5, 0.012)), Paint.tone(WOOD, -0.18), 0.5)
	for x: float in [-0.5, 0.5]:
		paint.add(Paint.block(Vector3(0.05, tall, 0.31), 0.014), at * Transform3D(Basis(), Vector3(x * (wide - 0.05), tall * 0.5, 0.155)), WOOD, 0.8)
	var ups := [0.07, 0.47, 0.84, 1.19, 1.53]
	for k in ups.size():
		paint.add(Paint.block(Vector3(wide - 0.08, 0.032, 0.295), 0.010), at * Transform3D(Basis(), Vector3(0.0, ups[k], 0.150)), Paint.tone(PALE, [0.0, 0.04, -0.03, 0.02, -0.02][k]), 0.8)
	_put_crown_on(at * Transform3D(Basis(), Vector3(0.0, tall - 0.01, 0.17)), wide + 0.08)
	var shelf := func(k: int, x: float) -> Transform3D: return at * Transform3D(Basis(), Vector3(x, ups[k] + 0.016, 0.03))
	Join.books(paint, shelf.call(0, 0.0), 1.20, 0.34, 3)
	Join.books(paint, shelf.call(1, -0.26), 0.68, 0.31, 14)
	Join.books(paint, shelf.call(2, 0.22), 0.76, 0.29, 25)
	Join.books(paint, shelf.call(3, -0.30), 0.60, 0.28, 36)
	Join.books(paint, shelf.call(4, 0.16), 0.84, 0.30, 47)
	paint.pour(Props.make("honey"), shelf.call(1, 0.42) * Transform3D(Basis(), Vector3(0.0, 0.0, 0.14)))
	Join.clay(paint, "home_cat_head", shelf.call(2, -0.40) * Transform3D(Basis(Vector3.UP, PI + 0.3).scaled(Vector3.ONE * 0.56), Vector3(0.0, 0.0, 0.13)), {"wood": [Color("e8dcc4"), Color("b9a688")], "mark": [Color("cdbb9d"), Color("9b8670")]})
	paint.pour(Props.make("flower_pot:1"), shelf.call(3, 0.36) * Transform3D(Basis.from_scale(Vector3.ONE * 0.62), Vector3(0.0, 0.0, 0.14)))
	_rocket(shelf.call(4, -0.46) * Transform3D(Basis(Vector3.UP, 0.4), Vector3(0.0, 0.0, 0.14)), 0.25)
	ground_under(Vector2(wide, 0.32), on_wall(3, -3.13, 0.0, 0.16))
	paint.group = 3
	solid(Vector3(wide, 2.0, 0.34), on_wall(3, -3.13, 0.0, 0.17))
	# The low chest on the other side of the hearth, with a globe of this planet; over it the map of the sky.
	var chest := on_wall(3, 0.84)
	Join.cupboard(paint, chest, 1.16, 0.54, 0.40, 3, Join.VELVET, WOOD, true, false)
	paint.pour(Props.make("lantern"), chest * Transform3D(Basis(), Vector3(-0.42, 0.86, 0.22)))
	paint.pour(Props.make("flower_pot:2"), chest * Transform3D(Basis.from_scale(Vector3.ONE * 0.72), Vector3(0.40, 0.54, 0.20)))
	_rocket(chest * Transform3D(Basis(Vector3.UP, 0.3), Vector3(0.02, 0.54, 0.20)), 0.34)
	Join.picture(paint, chest * Transform3D(Basis(), Vector3(0.0, 1.55, 0.02)), 0.92, 0.58, "moon", Join.BRASS)
	solid(Vector3(1.16, 0.56, 0.42), on_wall(3, 0.84, 0.0, 0.21))


## A toy rocket.
func _rocket(at: Transform3D, tall: float) -> void:
	var s := tall
	paint.add(Paint.lathe([Vector2(0.0, 0.16 * s), Vector2(0.11 * s, 0.16 * s), Vector2(0.17 * s, 0.38 * s), Vector2(0.155 * s, 0.62 * s), Vector2(0.10 * s, 0.80 * s)], 12), at, Join.LINEN)
	paint.add(Paint.lathe([Vector2(0.108 * s, 0.78 * s), Vector2(0.05 * s, 0.92 * s), Vector2(0.0, 1.0 * s)], 12), at, Join.VELVET)
	paint.add(Paint.lathe([Vector2(0.0, 0.08 * s), Vector2(0.10 * s, 0.08 * s), Vector2(0.075 * s, 0.17 * s), Vector2(0.0, 0.17 * s)], 10), at, Join.BRASS)
	for k in 3:
		var fin := at * Transform3D(Basis(Vector3.UP, k * TAU / 3.0 + 0.4), Vector3.ZERO)
		paint.add(Paint.plate([Vector2(0.10, 0.22) * s, Vector2(0.27, 0.0) * s, Vector2(0.29, 0.12) * s, Vector2(0.15, 0.48) * s], 0.05 * s, 0.012 * s), fin, Join.VELVET)
	paint.add(Paint.ball(0.052 * s, 9, 6), at * Transform3D(Basis(), Vector3(0.0, 0.56 * s, 0.135 * s)), Pal.CLOTH["SKY"])


func _put_crown_on(at: Transform3D, wide: float) -> void:
	paint.add(Paint.block(Vector3(wide, 0.06, 0.36), 0.018), at * Transform3D(Basis(), Vector3(0.0, 0.03, 0.0)), WOOD, 0.8)


func _build_window_seat() -> void:
	var at := on_wall(0, -2.6)
	var wide := 2.10
	Join.cupboard(paint, at, wide, 0.26, 0.50, 3, FRONTS, WOOD, true, false)
	paint.add(Paint.cushion(Vector3(wide - 0.06, 0.085, 0.50), 0.012, 0.036, 4), at * Transform3D(Basis(), Vector3(0.0, 0.295, 0.26)), Join.VELVET)
	for k in 5:
		paint.add(Paint.block(Vector3(0.055, 0.006, 0.44), 0.002), at * Transform3D(Basis(), Vector3((k - 2) * 0.42, 0.3435, 0.26)), Join.LINEN)
	var turned := at * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	Join.pillow(paint, turned * Transform3D(Basis.from_euler(Vector3(-0.28, 0.5, 0.0)), Vector3(0.82, 0.49, -0.17)), 0.33, Pal.CLOTH["SKY"], "heart")
	Join.pillow(paint, turned * Transform3D(Basis.from_euler(Vector3(-0.30, -0.4, 0.08)), Vector3(-0.80, 0.49, -0.17)), 0.35, Pal.GINGER, "cat")
	paint.group = 0
	curtains(func(p: Paint, cloth: Array, tie: Array) -> void:
		Join.curtains(p, on_wall(0, -2.6, 2.52, 0.13), 2.56, 1.62, 0.46, cloth, tie)
		Join.valance(p, on_wall(0, -2.6, 2.52, 0.17), 2.48, 0.20, 11, Join.LINEN, cloth), Join.VELVET)
	paint.pour(Props.make("flower_pot:1"), on_wall(0, -3.1, 0.95, -0.20) * Transform3D(Basis.from_scale(Vector3.ONE * 0.78), Vector3.ZERO))
	paint.pour(Props.make("flower_pot:3"), on_wall(0, -2.2, 0.95, -0.20) * Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * 0.86), Vector3.ZERO))
	ground_under(Vector2(wide, 0.5), on_wall(0, -2.6, 0.0, 0.25))
	paint.group = 0
	solid(Vector3(wide, 0.30, 0.50), on_wall(0, -2.6, 0.0, 0.26))
	var sit := Node3D.new()
	sit.transform = turned
	add_child(sit)
	Props.rest(sit, "sit", [[Vector3(0.42, 0.335, -0.30), 0.0], [Vector3(-0.42, 0.335, -0.30), 0.0]])


func _build_kitchen() -> void:
	# Along the front wall: the sink under the window.
	var sink := on_wall(0, 4.02)
	Join.cupboard(paint, sink, 1.86, 0.62, 0.54, 4, FRONTS, Join.LINEN)
	var basin := on_wall(0, 4.35, 0.62, 0.29)
	paint.add(Paint.block(Vector3(0.56, 0.10, 0.42), 0.035), basin * Transform3D(Basis(), Vector3(0.0, 0.015, 0.0)), Pal.WHITE)
	paint.add(Paint.block(Vector3(0.44, 0.03, 0.30), 0.012), basin * Transform3D(Basis(), Vector3(0.0, 0.056, 0.0)), [Color("a9cfd0"), Color("7ba5a9")])
	paint.add(Paint.tube([Vector3(0.0, 0.05, -0.17), Vector3(0.0, 0.25, -0.17), Vector3(0.0, 0.31, -0.10), Vector3(0.0, 0.27, -0.03)], 0.015, 7), basin, Join.BRASS)
	for side: float in [-1.0, 1.0]:
		paint.add(Paint.ball(0.022, 8, 5), basin * Transform3D(Basis(), Vector3(side * 0.09, 0.09, -0.17)), Join.BRASS)
	_water = part(func(p: Paint) -> void: p.add(Paint.drum(0.011, 0.014, 0.21, 7), Transform3D.IDENTITY, [Color("d6f1f3"), Color("a6d3da")]), basin * Transform3D(Basis(), Vector3(0.0, 0.06, -0.03)), null, false)
	_water.visible = false
	spot(on_wall(0, 4.35, 0.0, 0.75), "[E]  Vesihana", func(_who: Node) -> void:
		_runs = 2.6
		Sfx.play("splash", -14.0, 1.7), Vector2(0.4, 0.15), 0.7)
	curtains(func(p: Paint, cloth: Array, _tie: Array) -> void:
		Join.curtains(p, on_wall(0, 4.35, 2.42, 0.10), 1.72, 0.80, 0.34, Join.LINEN, cloth)
		Join.valance(p, on_wall(0, 4.35, 2.42, 0.13), 1.66, 0.17, 9, cloth, Join.LINEN), Join.VELVET)
	paint.pour(Props.make("flower_pot:4"), on_wall(0, 4.80, 1.05, -0.20) * Transform3D(Basis.from_scale(Vector3.ONE * 0.62), Vector3.ZERO))
	paint.pour(Props.make("jam"), on_wall(0, 4.02, 1.05, -0.18))
	paint.pour(Props.make("honey"), on_wall(0, 3.86, 1.05, -0.20) * Transform3D(Basis.from_scale(Vector3.ONE * 0.8), Vector3.ZERO))
	paint.pour(Props.make("bread"), on_wall(0, 3.42, 0.62, 0.28) * Transform3D(Basis(Vector3.UP, 0.15), Vector3.ZERO))
	solid(Vector3(1.90, 0.64, 0.56), on_wall(0, 4.02, 0.0, 0.28))
	ground_under(Vector2(1.9, 0.5), on_wall(0, 4.02, 0.0, 0.28))
	# The corner, and along the right wall: the stove, more cupboards, and the dresser with the plates.
	Join.cupboard(paint, on_wall(1, -3.36), 1.28, 0.62, 0.54, 2, FRONTS, Join.LINEN)
	paint.pour(Props.make("apples"), on_wall(1, -3.62, 0.62, 0.30))
	paint.pour(Props.make("teapot"), on_wall(1, -2.98, 0.62, 0.28) * Transform3D(Basis(Vector3.UP, 0.8), Vector3.ZERO))
	var stove := against(1, -2.20, 0.0, 0.33)
	Join.clay(paint, "home_stove", stove)
	paint.add(Paint.tube([Vector3(0.02, 0.62, 0.17), Vector3(0.02, 1.70, 0.17)], 0.058, 10, 1), stove, Pal.DARK)
	paint.add(Paint.tube([Vector3(0.02, 1.68, 0.17), Vector3(0.02, 2.02, 0.17), Vector3(0.02, 2.14, 0.24), Vector3(0.02, 2.17, 0.36)], 0.058, 10, 3), stove, Pal.DARK)
	for up: float in [0.66, 1.15, 1.70]:
		paint.add(Paint.hoop(0.062, 0.012, 12, 5), stove * Transform3D(Basis(), Vector3(0.02, up, 0.17)), Join.BRASS)
	var pot := stove * Transform3D(Basis(), Vector3(-0.25, 0.628, -0.05))
	paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.105, 0.0), Vector2(0.115, 0.02), Vector2(0.115, 0.13), Vector2(0.122, 0.14), Vector2(0.0, 0.135)], 16), pot, Join.VELVET)
	for side: float in [-1.0, 1.0]:
		paint.add(Paint.tube([Vector3(side * 0.112, 0.10, -0.03), Vector3(side * 0.150, 0.105, 0.0), Vector3(side * 0.112, 0.10, 0.03)], 0.010, 6, 2), pot, Join.BRASS)
	_lid = Node3D.new()
	_lid.transform = pot * Transform3D(Basis(), Vector3(0.0, 0.140, 0.0))
	_lid.set_meta("at", _lid.position)
	add_child(_lid)
	note_loose(_lid)
	part(func(p: Paint) -> void:
		p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.122, 0.0), Vector2(0.116, 0.014), Vector2(0.05, 0.034), Vector2(0.0, 0.036)], 16), Transform3D.IDENTITY, Join.VELVET)
		p.add(Paint.ball(0.020, 8, 5), Transform3D(Basis(), Vector3(0.0, 0.050, 0.0)), Join.BRASS), Transform3D.IDENTITY, _lid, false)
	for k in 3:
		var puff := part(func(p: Paint) -> void:
			var line := []
			for i in 9:
				line.append(Vector3(0.030 * sin(i * 0.95), i * 0.026, 0.012 * cos(i * 0.8)))
			p.add(Paint.tube(line, [0.002, 0.009, 0.014, 0.017, 0.017, 0.014, 0.010, 0.006, 0.001], 8, 3), Transform3D.IDENTITY, [Color("fffaf0"), Color("ece2d0")]), _lid.transform, null, false)
		_steam.append(puff)
	paint.pour(Props.make("teapot"), stove * Transform3D(Basis(Vector3.UP, 2.4), Vector3(0.27, 0.628, -0.05)))
	paint.add(Paint.bar([Vector3(0.10, 0.428, -0.345), Vector3(0.10, 0.30, -0.350), Vector3(0.10, 0.22, -0.345)], 0.15, 0.012, Vector3.FORWARD, 0.004), stove, Join.LINEN)
	paint.add(Paint.bar([Vector3(0.10, 0.262, -0.353), Vector3(0.10, 0.242, -0.353)], 0.152, 0.012, Vector3.FORWARD, 0.003), stove, Join.VELVET)
	solid(Vector3(0.98, 0.64, 0.62), stove)
	spot(against(1, -2.20, 0.0, 0.95), "[E]  Kaakaota", _drink, Vector2(0.4, 0.15), 0.8)
	Join.cupboard(paint, on_wall(1, -1.27), 0.86, 0.62, 0.54, 2, FRONTS, Join.LINEN)
	paint.pour(Props.make("buns"), on_wall(1, -1.40, 0.62, 0.28) * Transform3D(Basis.from_scale(Vector3.ONE * 0.86), Vector3.ZERO))
	paint.pour(Props.make("juice"), on_wall(1, -1.06, 0.62, 0.24))
	ground_under(Vector2(3.1, 0.5), on_wall(1, -2.4, 0.0, 0.28))
	paint.group = 1
	solid(Vector3(1.30, 0.64, 0.56), on_wall(1, -3.36, 0.0, 0.28))
	solid(Vector3(0.88, 0.64, 0.56), on_wall(1, -1.27, 0.0, 0.28))
	# Pans on a rail, and jars on a shelf over it.
	var rail := on_wall(1, -2.98, 1.62, 0.09)
	paint.add(Paint.tube([Vector3(-0.62, 0.0, 0.0), Vector3(0.48, 0.0, 0.0)], 0.011, 6, 1), rail, Join.BRASS)
	var copper := [Color("dd8f5c"), Color("a5603f")]
	for k in 4:
		Join.pan(paint, rail * Transform3D(Basis(Vector3.BACK, sin(k * 2.3) * 0.06), Vector3(-0.50 + k * 0.29, -0.01, 0.01)), [0.105, 0.085, 0.10, 0.070][k], [copper, Pal.DARK, copper, Pal.CLOTH["SKY"]][k], k == 1)
	var jars := on_wall(1, -2.98, 1.86, 0.0)
	Join.shelf(paint, jars, 1.24, 0.20, WOOD)
	for k in 6:
		_jar(jars * Transform3D(Basis(), Vector3(-0.50 + k * 0.20, 0.018, 0.10)), [0.9, 1.1, 0.8, 1.0, 1.15, 0.85][k], [Pal.GINGER, Join.VELVET, Pal.LEAF, Pal.YELLOW, Pal.ROSE, Pal.DENIM][k])
	var low := on_wall(1, -1.27, 1.42, 0.0)
	Join.shelf(paint, low, 0.86, 0.20, WOOD)
	paint.pour(Props.make("cups"), low * Transform3D(Basis(), Vector3(-0.20, 0.018, 0.10)))
	paint.pour(Props.make("pears"), low * Transform3D(Basis.from_scale(Vector3.ONE * 0.85), Vector3(0.20, 0.018, 0.10)))
	# The dresser.
	var dresser := on_wall(1, 0.12)
	Join.cupboard(paint, dresser, 1.26, 0.70, 0.42, 3, Pal.CLOTH["SKY"], WOOD)
	paint.add(Paint.block(Vector3(1.20, 1.24, 0.02), 0.004), dresser * Transform3D(Basis(), Vector3(0.0, 1.32, 0.012)), Join.LINEN, 0.4)
	for side: float in [-1.0, 1.0]:
		paint.add(Paint.block(Vector3(0.045, 1.26, 0.22), 0.012), dresser * Transform3D(Basis(), Vector3(side * 0.60, 1.32, 0.11)), WOOD, 0.8)
	for k in 3:
		paint.add(Paint.block(Vector3(1.18, 0.030, 0.21), 0.009), dresser * Transform3D(Basis(), Vector3(0.0, 1.05 + k * 0.42, 0.11)), PALE, 0.8)
	paint.add(Paint.block(Vector3(1.32, 0.055, 0.27), 0.016), dresser * Transform3D(Basis(), Vector3(0.0, 1.95, 0.125)), WOOD, 0.8)
	Join.valance(paint, dresser * Transform3D(Basis(), Vector3(0.0, 1.925, 0.235)), 1.20, 0.10, 9, Join.VELVET, Join.LINEN)
	for row in 2:
		for k in 4:
			var plate := dresser * Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.16), Vector3(-0.42 + k * 0.28, 1.175 + row * 0.42, 0.055))
			var color: Array = [Pal.DENIM, Join.VELVET, Pal.LEAF, Pal.YELLOW][(k + row) % 4]
			paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.07, 0.0), Vector2(0.115, 0.016), Vector2(0.115, 0.022), Vector2(0.07, 0.008), Vector2(0.0, 0.008)], 16), plate, Pal.WHITE)
			paint.add(Paint.hoop(0.098, 0.006, 16, 4), plate * Transform3D(Basis(), Vector3(0.0, 0.016, 0.0)), color)
	paint.pour(Props.make("cookies"), dresser * Transform3D(Basis.from_scale(Vector3.ONE * 0.9), Vector3(-0.32, 0.70, 0.22)))
	paint.pour(Props.make("berries"), dresser * Transform3D(Basis(), Vector3(0.05, 0.70, 0.22)))
	paint.pour(Props.make("plates"), dresser * Transform3D(Basis(), Vector3(0.40, 0.70, 0.22)))
	ground_under(Vector2(1.26, 0.42), on_wall(1, 0.12, 0.0, 0.21))
	paint.group = 1
	solid(Vector3(1.28, 1.9, 0.44), on_wall(1, 0.12, 0.0, 0.22))


func _jar(at: Transform3D, size: float, colors: Array) -> void:
	paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.050, 0.0), Vector2(0.060, 0.02), Vector2(0.060, 0.09), Vector2(0.045, 0.115), Vector2(0.0, 0.115)], 10), at * Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.ZERO), colors)
	paint.add(Paint.drum(0.050, 0.046, 0.026, 10, 0.006), at * Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3(0.0, 0.113 * size, 0.0)), Join.LINEN)


func _build_table() -> void:
	var at := on_floor(TABLE.x, TABLE.y)
	paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.27, 0.0), Vector2(0.27, 0.03), Vector2(0.08, 0.075), Vector2(0.05, 0.16), Vector2(0.075, 0.28), Vector2(0.05, 0.40), Vector2(0.12, 0.49), Vector2(0.0, 0.49)], 14), at, WOOD, 0.4)
	paint.add(Paint.drum(0.62, 0.62, 0.045, 30, 0.014), at * Transform3D(Basis(), Vector3(0.0, 0.475, 0.0)), PALE)
	# The cloth: it hangs over the edge in soft folds, with a red hem.
	var rows := []
	var hem := []
	for level: Array in [[0.29, 0.688, 0.060], [0.315, 0.682, 0.058], [0.42, 0.655, 0.036], [0.500, 0.640, 0.010], [0.524, 0.622, 0.0], [0.527, 0.30, 0.0], [0.527, 0.0, 0.0]]:
		var row := PackedVector3Array()
		for k in 72:
			var a := k * TAU / 72.0
			var r: float = level[1] + level[2] * sin(a * 12.0)
			row.append(Vector3(cos(a) * r, level[0] + (0.028 * cos(a * 6.0) if level[0] < 0.4 else 0.0), sin(a) * r))
		rows.append(row)
	hem = [rows[0], rows[1]]
	paint.add(Paint.sheet(rows.slice(1), true, true), at, Join.LINEN)
	paint.add(Paint.sheet(rows.slice(0, 5), true), at, Paint.tone(Join.LINEN, -0.12))
	paint.add(Paint.sheet(hem, true, true), at, Join.VELVET)
	for k in 12:
		var a := k * TAU / 12.0 + 0.26
		paint.add(Paint.plate(Paint.heart(0.07), 0.006, 0.001), at * Transform3D(Basis(Vector3.UP, PI * 0.5 - a) * Basis(Vector3.RIGHT, -0.20), Vector3(cos(a) * 0.700, 0.405, sin(a) * 0.700)), Join.VELVET)
	var top := at * Transform3D(Basis(), Vector3(0.0, 0.529, 0.0))
	paint.add(Paint.plate(Paint.round_edge(0.20, 48, 12, 0.014), 0.008, 0.002), top * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.003, 0.0)), Pal.CLOTH["SKY"])
	paint.pour(Props.make("strawberry_cake"), top * Transform3D(Basis(Vector3.UP, 0.7), Vector3(0.0, 0.006, 0.0)))
	paint.pour(Props.make("teapot"), top * Transform3D(Basis(Vector3.UP, 2.6).scaled(Vector3.ONE * 0.9), Vector3(-0.30, 0.0, -0.14)))
	Join.candle(paint, top * Transform3D(Basis(), Vector3(0.16, 0.0, -0.30)), 0.12)
	var seats := []
	for k in 4:
		var a := k * TAU / 4.0 + PI * 0.25
		var way := Vector3(sin(a), 0.0, cos(a))
		var chair := at * Transform3D(Basis(Vector3.UP, a), way * 0.86)
		Join.chair(paint, chair, [WOOD, PALE, WOOD, PALE][k], [Join.VELVET, Pal.LEAF, Pal.YELLOW, Pal.CLOTH["SKY"]][k])
		paint.pour(Props.make("cup"), top * Transform3D(Basis(Vector3.UP, a + 0.8), way * 0.44 + Vector3(cos(a), 0.0, -sin(a)) * 0.12))
		seats.append([way * 0.84 + Vector3.UP * 0.335, rad_to_deg(a)])
		solid_round(0.17, 0.32, chair.origin)
	ground_under(Vector2(1.5, 1.5), at, 0.5)
	solid_round(0.62, 0.53, at.origin)
	var sit := Node3D.new()
	sit.transform = at
	add_child(sit)
	Props.rest(sit, "sit", seats)


func _build_beams() -> void:
	paint.group = CEILING
	for x: float in [-4.6, -1.8, 1.0, 3.8]:
		paint.add(Paint.bar([Vector3(x, high - 0.08, -4.0), Vector3(x, high - 0.08, 4.0)], 0.17, 0.19, Vector3.UP, 0.03, 0), Transform3D.IDENTITY, FRAME, 0.9)
	# A copper lamp over the table and a lantern over the rug.
	var shade := Transform3D(Basis(), Vector3(TABLE.x, 1.86, TABLE.y))
	paint.add(Paint.tube([Vector3(0.0, 0.25, 0.0), Vector3(0.0, 1.45, 0.0)], 0.008, 5, 1), shade, Pal.DARK)
	paint.add(Paint.lathe([Vector2(0.27, 0.0), Vector2(0.25, 0.05), Vector2(0.13, 0.17), Vector2(0.05, 0.22), Vector2(0.04, 0.27), Vector2(0.0, 0.27)], 18), shade, Join.VELVET)
	paint.add(Paint.lathe([Vector2(0.0, 0.21), Vector2(0.045, 0.21), Vector2(0.125, 0.16), Vector2(0.245, 0.045), Vector2(0.265, 0.0)], 18), shade, [Color("ffe2a2")])
	paint.add(Paint.hoop(0.268, 0.012, 20, 5), shade, Join.BRASS)
	paint.add(Paint.ball(0.062, 10, 7), shade * Transform3D(Basis(), Vector3(0.0, 0.07, 0.0)), Join.GLOW)
	note_loose(lamp(Vector3(TABLE.x, 1.75, TABLE.y), Color(1.0, 0.85, 0.62), 0.6, 4.0), CEILING)
	# Herbs and garlic drying by the kitchen.
	for k in 4:
		var hook := Vector3(3.8, high - 0.18, -3.2 + k * 0.42)
		paint.add(Paint.tube([hook, hook + Vector3.DOWN * 0.10], 0.005, 4, 1), Transform3D.IDENTITY, Pal.DARK)
		if k % 2 == 0:
			for j in 6:
				var a := j * TAU / 6.0
				paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.020, -0.10), Vector2(0.028, -0.22), Vector2(0.0, -0.30)].map(func(v: Vector2) -> Vector2: return v), 5), Transform3D(Basis.from_euler(Vector3(cos(a) * 0.20, 0.0, sin(a) * 0.20)), hook + Vector3.DOWN * 0.10), [Pal.LEAF, [Color("a9b887"), Color("81906a")]][j % 2])
		else:
			for j in 7:
				paint.add(Paint.ball(0.042, 8, 6), Transform3D(Basis(), hook + Vector3(0.03 * (1.0 if j % 2 == 0 else -1.0), -0.12 - j * 0.050, 0.02 * sin(j * 2.0))), Join.LINEN if k == 1 else Join.VELVET)
	note_loose(lamp(Vector3(-2.4, 2.35, 1.1), Color(1.0, 0.86, 0.64), 0.45, 5.0), CEILING)


func _lay_rugs() -> void:
	# A striped runner from the door to the dressing room.
	var colors := [Pal.DENIM, Join.LINEN, Pal.GINGER, Join.LINEN, Join.VELVET, Join.LINEN, Pal.LEAF, Join.LINEN]
	var at := on_floor(1.0, -2.75)
	for k in 28:
		paint.add(Paint.block(Vector3(0.98 + 0.012 * sin(k * 2.7), 0.016, 0.222), 0.006), at * Transform3D(Basis(), Vector3(0.006 * sin(k * 1.9), 0.008, (k + 0.5) * 0.215)), colors[k % 8])
	for end: float in [-0.02, 28 * 0.215 + 0.02]:
		for k in 13:
			paint.add(Paint.block(Vector3(0.020, 0.008, 0.075), 0.003), at * Transform3D(Basis(Vector3.UP, sin(k * 3.3) * 0.15), Vector3((k - 6) * 0.075, 0.005, end)), Join.LINEN)
	# The round rag rug before the fire.
	Join.round_rug(paint, on_floor(-3.05, 1.35), [[1.36, Join.VELVET, 22], [1.22, Join.LINEN], [1.08, Pal.GINGER], [0.93, Pal.LEAF], [0.78, Join.LINEN], [0.63, Pal.DENIM], [0.48, Pal.YELLOW], [0.32, Join.LINEN], [0.17, Join.VELVET]])
	# Somebody came in with wet paws.
	for k in 9:
		var where := Vector2(0.62, -2.85).lerp(Vector2(-3.4, 0.05), k / 9.0) + Vector2(sin(k * 1.3) * 0.12, cos(k * 1.7) * 0.10) + Vector2(0.10, 0.12) * (1.0 if k % 2 == 0 else -1.0)
		_paw(paint, on_floor(where.x, where.y, 52.0 + sin(k * 2.0) * 14.0) * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.003, 0.0)), 0.55, [Color("a8774c"), Color("7d5538")])


## In the skirting beside the sofa lives somebody very small.
func _build_mouse() -> void:
	var at := on_wall(2, 2.98, 0.0, 0.0)
	var outline: Array = outline_of({"u": 0.0, "wide": 0.13, "low": 0.0, "top": 0.19, "arch": 0.065}, 0.0, 10)
	paint.add(Paint.plate(outline, 0.012, 0.002), at * Transform3D(Basis(), Vector3(0.0, 0.0, 0.040)), [Color("3d2c2c"), Color("2a2022")])
	var line := []
	for p: Vector2 in outline_of({"u": 0.0, "wide": 0.13, "low": 0.0, "top": 0.19, "arch": 0.065}, 0.010, 10):
		line.append(at * Vector3(p.x, p.y, 0.046))
	paint.add(Paint.bar(line, 0.022, 0.018, at.basis.z, 0.005), Transform3D.IDENTITY, PALE)
	paint.add(Paint.plate(Paint.round_rect(0.17, 0.08, 0.02), 0.006, 0.002), at * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.004, 0.11)), Join.VELVET)
	paint.add(Paint.ball(0.012, 7, 5), at * Transform3D(Basis(), Vector3(0.105, 0.155, 0.055)), Join.GLOW)
	_mouse_door = Node3D.new()
	_mouse_door.transform = at * Transform3D(Basis(), Vector3(-0.062, 0.0, 0.050))
	add_child(_mouse_door)
	note_loose(_mouse_door)
	part(func(p: Paint) -> void:
		p.add(Paint.plate(outline.map(func(v: Vector2) -> Vector2: return v * 0.95), 0.010, 0.003), Transform3D(Basis(), Vector3(0.062, 0.0, 0.0)), Pal.CLOTH["SKY"])
		p.add(Paint.ball(0.007, 6, 4), Transform3D(Basis(), Vector3(0.108, 0.085, 0.010)), Join.BRASS), Transform3D.IDENTITY, _mouse_door, false)
	_mouse = Node3D.new()
	_mouse.transform = at * Transform3D(Basis(), Vector3(0.0, 0.0, -0.06))
	_mouse.set_meta("at", _mouse.position)
	add_child(_mouse)
	note_loose(_mouse)
	part(func(p: Paint) -> void:
		var fur := [Color("b9aca0"), Color("877a74")]
		p.add(Paint.ball(0.042, 10, 7), Transform3D(Basis.from_scale(Vector3(0.95, 1.15, 1.0)), Vector3(0.0, 0.045, 0.0)), Pal.CLOTH["SKY"])
		p.add(Paint.ball(0.036, 10, 7), Transform3D(Basis.from_scale(Vector3(1.0, 0.92, 1.1)), Vector3(0.0, 0.110, 0.010)), fur)
		p.add(Paint.ball(0.010, 7, 5), Transform3D(Basis(), Vector3(0.0, 0.104, 0.050)), Pal.ROSE)
		for side: float in [-1.0, 1.0]:
			p.add(Paint.plate(Paint.round_edge(0.028, 12), 0.010, 0.003), Transform3D(Basis(), Vector3(side * 0.034, 0.145, 0.0)), fur)
			p.add(Paint.plate(Paint.round_edge(0.018, 10), 0.008, 0.002), Transform3D(Basis(), Vector3(side * 0.034, 0.145, 0.006)), Pal.ROSE)
			p.add(Paint.ball(0.0065, 6, 4), Transform3D(Basis(), Vector3(side * 0.015, 0.118, 0.043)), Pal.DARK), Transform3D.IDENTITY, _mouse, false)
	_mouse.visible = false
	spot(on_wall(2, 2.98, 0.0, 0.35), func() -> String: return "[E]  Koputa" if _peeks <= 0.0 else "", func(_who: Node) -> void:
		_peeks = 4.2
		Sfx.play("drawer", -8.0, 2.2), Vector2(0.08, 0.10), 0.75)


## Things she buys for this room.
func _floor_lamp(it: Node3D) -> void:
	part(func(p: Paint) -> void:
		p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.15, 0.0), Vector2(0.15, 0.022), Vector2(0.03, 0.045), Vector2(0.018, 0.10), Vector2(0.018, 1.18), Vector2(0.0, 1.18)], 12), Transform3D.IDENTITY, Join.BRASS)
		p.add(Paint.lathe([Vector2(0.24, 1.08), Vector2(0.225, 1.16), Vector2(0.135, 1.42), Vector2(0.0, 1.43)], 18), Transform3D.IDENTITY, [Color("ffe0a0")])
		for k in 12:
			var a := k * TAU / 12.0
			p.add(Paint.ball(0.016, 6, 4), Transform3D(Basis(), Vector3(cos(a) * 0.238, 1.068, sin(a) * 0.238)), Join.VELVET)
		for side: float in [-1.0, 1.0]:
			p.add(Paint.plate([Vector2(-0.055, -0.03), Vector2(0.055, -0.03), Vector2(0.0, 0.10)], 0.04, 0.012), Transform3D(Basis(Vector3.BACK, side * -0.35), Vector3(side * 0.085, 1.44, 0.0)), [Color("ffe0a0")]), Transform3D.IDENTITY, it)
	lamp(Vector3(0.0, 1.20, -0.25), Color(1.0, 0.84, 0.58), 0.55, 2.8, it)


func _big_plant(it: Node3D) -> void:
	part(func(p: Paint) -> void:
		p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.15, 0.0), Vector2(0.21, 0.24), Vector2(0.225, 0.25), Vector2(0.225, 0.30), Vector2(0.195, 0.30), Vector2(0.18, 0.26), Vector2(0.0, 0.26)], 16), Transform3D.IDENTITY, Pal.GINGER)
		for k in 9:
			var a := k * 2.4
			var tall := 0.55 + 0.35 * fposmod(k * 0.618, 1.0)
			var out := 0.20 + 0.16 * fposmod(k * 0.37, 1.0)
			var tip := Vector3(cos(a) * out, 0.26 + tall, sin(a) * out)
			p.add(Paint.tube([Vector3(cos(a) * 0.04, 0.26, sin(a) * 0.04), Vector3(cos(a) * out * 0.5, 0.26 + tall * 0.62, sin(a) * out * 0.5), tip], 0.010, 5, 2), Transform3D.IDENTITY, Pal.LEAF)
			var leaf := [Vector2(-0.02, 0.0), Vector2(0.02, 0.0), Vector2(0.085, 0.09), Vector2(0.075, 0.19), Vector2(0.0, 0.30), Vector2(-0.075, 0.19), Vector2(-0.085, 0.09)]
			p.add(Paint.plate(leaf, 0.014, 0.005), Transform3D(Basis(Vector3.UP, PI * 0.5 - a) * Basis(Vector3.RIGHT, 0.75), tip), Paint.tones(Pal.LEAF, 0.12, 4)[k % 4]), Transform3D.IDENTITY, it)


# ------------------------------------------------------------ what moves

func _drink(who: Node) -> void:
	if who.riding:
		return
	Sfx.play("sizzle", -14.0, 1.4)
	var cup: Node3D = Props.make("cup")
	who.girl.hold_thing(cup)
	who.girl.pose_as(func(t: float, _girl: Node3D) -> Dictionary:
		if t > 2.6:
			who.girl.pose_as()
			who.girl.hold_thing(null)
			who.girl.celebrate()
			return {}
		var up := smoothstep(0.35, 0.7, t) * (1.0 - smoothstep(1.9, 2.3, t))
		return {"pose": [0.0, 0.0, 0.0, 0.0, 0.3, 0.5 + up * 1.15, 0.1, -up * 0.30, 0.2, 0.6 + up * 0.7, 0.0, 0.0], "head": Vector3(up * 0.28, 0.0, 0.0), "eyes": 1.0 - up, "laugh": t > 2.3}, 0.2)


func _process(delta: float) -> void:
	_time += delta
	_fire.light_energy = 0.82 + 0.10 * sin(_time * 9.0) + 0.07 * sin(_time * 14.3 + 1.0) + 0.05 * sin(_time * 3.1)
	for k in _tongues.size():
		var tongue: Node3D = _tongues[k]
		var lick := 0.5 + 0.5 * sin(_time * (5.1 + k * 0.7) + k * 2.1)
		tongue.scale = Vector3(1.0 + 0.10 * sin(_time * 7.3 + k), 0.78 + 0.34 * lick, 1.0)
		tongue.rotation = Vector3(0.0, walls[3]["frame"].basis.get_euler().y + 0.25 * sin(_time * 1.3 + k * 1.7), 0.10 * sin(_time * (3.7 + k * 0.4) + k * 1.3))
	if _pendulum == null or _lid == null:
		return
	_pendulum.rotation.z = 0.13 * sin(_time * PI)
	var clock := Time.get_time_dict_from_system()
	var minutes := float(clock["minute"]) + float(clock["second"]) / 60.0
	if _hands.size() == 2:
		_hands[0].basis = walls[2]["frame"].basis * Basis(Vector3.BACK, -TAU * (float(clock["hour"] % 12) + minutes / 60.0) / 12.0)
		_hands[1].basis = walls[2]["frame"].basis * Basis(Vector3.BACK, -TAU * minutes / 60.0)
	# The pot boils: its lid rattles now and then, and steam comes out.
	var boil := maxf(0.0, sin(_time * 0.9)) * absf(sin(_time * 17.0))
	_lid.position = (_lid.get_meta("at") as Vector3) + Vector3.UP * boil * 0.012
	_lid.rotation.x = boil * 0.10
	for k in _steam.size():
		var u := fposmod(_time * 0.38 + k / 3.0, 1.0)
		var puff: Node3D = _steam[k]
		puff.position = (_lid.get_meta("at") as Vector3) + Vector3([-0.05, 0.0, 0.05][k] + 0.012 * sin(_time * 1.7 + k * 2.0), 0.03 + u * 0.34, 0.012 * cos(_time * 1.3 + k))
		var full := maxf(0.02, sin(PI * u))
		puff.basis = Basis(Vector3.UP, _time * 0.7 + k * 2.1).scaled_local(Vector3(full, 0.55 + 0.55 * u, full))
	if _runs > 0.0:
		_runs -= delta
		_water.scale = Vector3(1.0 + 0.12 * sin(_time * 31.0), 1.0, 1.0 + 0.12 * cos(_time * 27.0))
	_water.visible = _runs > 0.0 and not is_gone(0)
	if _swings != null:
		_swings.rotation.x = 0.05 * sin(_time * 1.1) * maxf(0.0, sin(_time * 0.17))
	if _mouse != null:
		_peeks = maxf(0.0, _peeks - delta)
		var t := 4.2 - _peeks
		var open := smoothstep(0.4, 0.7, t) * (1.0 - smoothstep(3.6, 3.95, t)) if _peeks > 0.0 else 0.0
		_mouse_door.basis = walls[2]["frame"].basis * Basis(Vector3.UP, -1.9 * open)
		_mouse.visible = open > 0.02
		var out := smoothstep(0.7, 1.05, t) * (1.0 - smoothstep(3.1, 3.5, t))
		_mouse.position = (_mouse.get_meta("at") as Vector3) + (walls[2]["frame"].basis.z as Vector3) * out * 0.14
		_mouse.basis = walls[2]["frame"].basis * Basis(Vector3.UP, 0.35 * sin(t * 5.0) * out)
		if t > 0.95 and t - delta <= 0.95 and _peeks > 0.0:
			Sfx.play("squeak", -10.0, 1.3)
