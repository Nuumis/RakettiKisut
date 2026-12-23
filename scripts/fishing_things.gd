extends RefCounted
## (kalastus) The models of lures, of what lies at the bottom of the water, and of what a
## good fisher wins (gear.gd). Each function gives a new one; their fronts are toward -Z and
## they stand on y = 0. Also their pictures are taken from these.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Clay := preload("res://scripts/clay.gd")

const GLASS := Color("8fd3bb")


# ------------------------------------------------------------ lures

static func worm() -> Node3D:
	return _clay("fishing_worm")


static func cheese() -> Node3D:
	return _clay("fishing_cheese")


static func shrimp() -> Node3D:
	return _clay("fishing_shrimp")


static func moon() -> Node3D:
	return _clay("fishing_moon")


static func magnet() -> Node3D:
	return _clay("fishing_magnet")


static func feather() -> Node3D:
	return _clay("fishing_feather")


static func spoon() -> Node3D:
	return _clay("fishing_spoon")


static func gold() -> Node3D:
	return _clay("fishing_gold")


# ------------------------------------------------------------ what comes up

static func boot() -> Node3D:
	return _clay("fishing_boot")


static func frog(leaping := false) -> Node3D:
	return _clay("fishing_frog_leap" if leaping else "fishing_frog")


static func duck() -> Node3D:
	return _clay("fishing_duck", 1.35)


static func shell() -> Node3D:
	return _clay("fishing_shell", 1.25)


static func chest() -> Node3D:
	return _clay("fishing_chest", 1.2)


static func crown() -> Node3D:
	return _clay("fishing_crown", 1.2)


static func fallen_star() -> Node3D:
	return _clay("fishing_star", 1.3)


## A bottle of green glass with a letter in it, tied with a red thread.
static func bottle() -> Node3D:
	var all := Node3D.new()
	var paper := Mat.pair(Pal.CREAM)
	# The letter, rolled up.
	Build.lathe(all, [Vector3(0.0, 0.158, 0.0), Vector3(0.021, 0.158, 0.0), Vector3(0.026, 0.152, 0.0), Vector3(0.026, 0.03, 0.0), Vector3(0.021, 0.024, 0.0), Vector3(0.0, 0.024, 0.0)], paper, Vector3(0.006, 0.0, 0.0), Vector3(0.0, 0.0, 6.0), 14)
	Build.torus(all, 0.0245, 0.0315, Mat.pair(Pal.RED), Vector3(-0.004, 0.092, 0.0), Vector3(0.0, 0.0, 6.0))
	for side: float in [-1.0, 1.0]:
		Build.rope(all, [Vector3(-0.002, 0.092, -0.03), Vector3(0.014 * side, 0.1, -0.034), Vector3(0.02 * side, 0.086, -0.033), Vector3(0.0, 0.09, -0.031)], [0.003, 0.0036, 0.0036, 0.003], Mat.pair(Pal.RED), 6, 2)
	# Cork.
	Build.lathe(all, [Vector3(0.0, 0.302, 0.0), Vector3(0.016, 0.3, 0.0), Vector3(0.0195, 0.294, 0.0), Vector3(0.018, 0.262, 0.0)], Mat.pair(Pal.SAND), Vector3.ZERO, Vector3.ZERO, 12)
	# The glass: its far side dark, its near side clear, and a shine down one side.
	var outline := [Vector3(0.0185, 0.276, 0.0), Vector3(0.0235, 0.274, 0.0), Vector3(0.0235, 0.262, 0.0), Vector3(0.0195, 0.258, 0.0), Vector3(0.0195, 0.224, 0.0), Vector3(0.027, 0.204, 0.0), Vector3(0.0465, 0.186, 0.0),
			Vector3(0.053, 0.166, 0.0), Vector3(0.053, 0.02, 0.0), Vector3(0.048, 0.006, 0.0), Vector3(0.036, 0.0, 0.0), Vector3(0.0, 0.004, 0.0)]
	var back := Build.lathe(all, outline, _glass(Color("4f9f88"), 0.5, BaseMaterial3D.CULL_FRONT, 1), Vector3.ZERO, Vector3.ZERO, 20)
	back.set_meta("keep", true)
	var front := Build.lathe(all, outline, _glass(GLASS, 0.3, BaseMaterial3D.CULL_BACK, 2), Vector3.ZERO, Vector3.ZERO, 20)
	front.set_meta("keep", true)
	for at: Array in [[Vector3(-0.0385, 0.16, -0.037), Vector3(-0.0385, 0.05, -0.037), 0.0042], [Vector3(-0.0145, 0.25, -0.0142), Vector3(-0.0145, 0.226, -0.0142), 0.0024]]:
		var shine := Build.rope(all, [at[0], (at[0] as Vector3).lerp(at[1], 0.5), at[1]], [0.001, at[2], 0.001], Mat.glow(Color("f7fff4")), 5, 2)
		shine.set_meta("keep", true)
	Build.torus(all, 0.0205, 0.0265, Mat.pair([Color("8fd3bb"), Color("5aa58f")]), Vector3(0.0, 0.268, 0.0))
	return all


static func _glass(color: Color, thick: float, side: BaseMaterial3D.CullMode, later: int) -> StandardMaterial3D:
	var m := Mat.glow(color).duplicate() as StandardMaterial3D
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color.a = thick
	m.cull_mode = side
	m.render_priority = later
	return m


# ------------------------------------------------------------ lines, and what is won

static func spool() -> Node3D:
	return _spool(Pal.WOOD, [Color("bfe3dc"), Color("7fb3ae")])


static func spool_red() -> Node3D:
	return _spool(Pal.YELLOW, Pal.RED)


## A reel of line: wound round and round, with a loose end.
static func _spool(wood: Array, thread: Array) -> Node3D:
	var all := Node3D.new()
	var frame := Mat.pair(wood)
	var line := Mat.pair(thread)
	for y: float in [0.0, 0.092]:
		Build.lathe(all, [Vector3(0.014, 0.02, 0.0), Vector3(0.05, 0.02, 0.0), Vector3(0.055, 0.015, 0.0), Vector3(0.055, 0.005, 0.0), Vector3(0.05, 0.0, 0.0), Vector3(0.014, 0.0, 0.0)], frame, Vector3(0.0, y, 0.0), Vector3.ZERO, 22)
	Build.cylinder(all, 0.018, 0.018, 0.11, frame, Vector3(0.0, 0.056, 0.0))
	var rows := []
	for k in 19:
		rows.append(Vector3(0.0385 + 0.0032 * float(k % 2) + 0.003 * sin(k * 0.55), 0.0915 - k * 0.00395, 0.0))
	Build.lathe(all, rows, line, Vector3.ZERO, Vector3.ZERO, 20)
	Build.rope(all, [Vector3(0.03, 0.05, -0.028), Vector3(0.062, 0.048, -0.02), Vector3(0.086, 0.022, 0.004), Vector3(0.078, 0.004, 0.034), Vector3(0.1, 0.003, 0.05)], [0.0026, 0.0026, 0.0026, 0.0026, 0.002], line, 6, 4)
	Build.cylinder(all, 0.009, 0.009, 0.004, Mat.pair(Pal.DARK), Vector3(0.0, 0.1125, 0.0))
	Build.bake(all)
	return all


static func trophy() -> Node3D:
	return _clay("fishing_trophy")


## The cup of the fishing contest: gold, with a fish on it and two round handles.
static func cup() -> Node3D:
	var all := Node3D.new()
	var gold := Mat.pair([Color("fad45c"), Color("cb9330")])
	var deep := Mat.pair([Color("d9a236"), Color("a87124")])
	Build.lathe(all, [Vector3(0.0, 0.05, 0.0), Vector3(0.066, 0.05, 0.0), Vector3(0.072, 0.044, 0.0), Vector3(0.078, 0.008, 0.0), Vector3(0.076, 0.0, 0.0), Vector3(0.0, 0.0, 0.0)], Mat.pair(Pal.DARK), Vector3.ZERO, Vector3.ZERO, 24)
	Build.lathe(all, [Vector3(0.012, 0.142, 0.0), Vector3(0.022, 0.134, 0.0), Vector3(0.024, 0.126, 0.0), Vector3(0.0135, 0.116, 0.0), Vector3(0.014, 0.09, 0.0), Vector3(0.028, 0.07, 0.0), Vector3(0.05, 0.06, 0.0), Vector3(0.053, 0.049, 0.0)], gold, Vector3.ZERO, Vector3.ZERO, 22)
	Build.lathe(all, [Vector3(0.0, 0.244, 0.0), Vector3(0.076, 0.262, 0.0), Vector3(0.0835, 0.29, 0.0)], deep, Vector3.ZERO, Vector3.ZERO, 24)
	Build.lathe(all, [Vector3(0.0835, 0.29, 0.0), Vector3(0.0885, 0.293, 0.0), Vector3(0.091, 0.288, 0.0), Vector3(0.0885, 0.281, 0.0), Vector3(0.0845, 0.278, 0.0), Vector3(0.0815, 0.24, 0.0), Vector3(0.071, 0.2, 0.0),
			Vector3(0.05, 0.166, 0.0), Vector3(0.026, 0.146, 0.0), Vector3(0.012, 0.139, 0.0)], gold, Vector3.ZERO, Vector3.ZERO, 26)
	for side: float in [-1.0, 1.0]:
		Build.rope(all, [Vector3(0.082 * side, 0.262, 0.0), Vector3(0.116 * side, 0.272, 0.0), Vector3(0.136 * side, 0.244, 0.0), Vector3(0.122 * side, 0.206, 0.0), Vector3(0.09 * side, 0.186, 0.0), Vector3(0.064 * side, 0.186, 0.0)],
				[0.0085, 0.0095, 0.01, 0.0095, 0.0085, 0.008], gold, 8, 4)
	# The fish on its front.
	var outline := []
	for k in 14:
		var a := k * TAU / 14.0
		outline.append(Vector2(cos(a) * 0.03 + 0.006, sin(a) * 0.0165))
	Build.plate(all, outline, 0.012, Mat.pair(Pal.RED), Vector3(0.0, 0.232, -0.0775), Vector3(8.0, 0.0, 0.0), 0.005)
	Build.plate(all, [Vector2(-0.018, 0.0), Vector2(-0.043, 0.018), Vector2(-0.037, 0.0), Vector2(-0.043, -0.018)], 0.01, Mat.pair(Pal.RED), Vector3(0.0, 0.232, -0.0765), Vector3(8.0, 0.0, 0.0), 0.003)
	Build.sphere(all, 0.0042, Mat.pair(Pal.WHITE), Vector3(0.021, 0.237, -0.0835), Vector3.ONE, 8)
	Build.plate(all, Build.star(5, 0.017, 0.008), 0.008, gold, Vector3(0.0, 0.027, -0.0745), Vector3(-9.0, 0.0, 0.0), 0.003)
	Build.bake(all)
	return all


static func _clay(model: String, big := 1.0) -> Node3D:
	var all := Node3D.new()
	Clay.still(all, model, {}, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * big)
	return all


## All of them in a row (for scripts/studio.gd): "finds", "lures", "floats" or "prizes".
static func row(which := "finds") -> Dictionary:
	var all := {}
	match which:
		"finds":
			all = {"boot": boot(), "frog": frog(), "leap": frog(true), "duck": duck(), "shell": shell(), "bottle": bottle(), "chest": chest(), "crown": crown(), "star": fallen_star()}
		"lures":
			all = {"worm": worm(), "cheese": cheese(), "shrimp": shrimp(), "moon": moon(), "magnet": magnet(), "feather": feather(), "spoon": spoon(), "gold": gold()}
		"floats":
			for kind: String in load("res://scripts/fishing_floats.gd").KINDS:
				all[kind] = load("res://scripts/fishing_floats.gd").make(kind)
		"prizes":
			all = {"trophy": trophy(), "cup": cup(), "spool": spool(), "red": spool_red()}
	return all
