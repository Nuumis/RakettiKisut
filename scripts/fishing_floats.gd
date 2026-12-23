extends RefCounted
## (kalastus) The shapes of floats that can hang on her line: the plain one is in
## fishing_tackle.gd, these are bought or won (gear.gd: "float": "paw"). Where the water
## comes to is y = 0. Each function here gives a new one, also for its picture.
##
##     Floats.make("duck")

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Clay := preload("res://scripts/clay.gd")

const KINDS := ["heart", "berry", "mushroom", "boat", "lamp", "duck", "paw", "star", "crown"]


## A float of this kind, or null if there is no such.
static func make(kind: String) -> Node3D:
	match kind:
		"heart":
			return heart()
		"berry":
			return berry()
		"mushroom":
			return mushroom()
		"boat":
			return boat()
		"lamp":
			return lamp()
		"duck":
			return duck()
		"paw":
			return paw()
		"star":
			return star()
		"crown":
			return crown()
	return null


## The one that comes with every rod (fishing_tackle.gd makes it), for its picture.
static func plain() -> Node3D:
	return load("res://scripts/fishing_tackle.gd").make_float("")


static func heart() -> Node3D:
	return _clay("fishing_heart", Vector3(0.0, 0.0, 0.0), 1.1)


static func berry() -> Node3D:
	return _clay("fishing_berry", Vector3(0.0, 0.01, 0.0), 1.12)


static func mushroom() -> Node3D:
	return _clay("fishing_mushroom", Vector3.ZERO, 1.05)


static func boat() -> Node3D:
	return _clay("fishing_boat", Vector3(0.0, 0.012, 0.0), 1.15)


static func duck() -> Node3D:
	return _clay("fishing_duck", Vector3(0.0, 0.004, 0.0), 1.1)


static func paw() -> Node3D:
	return _clay("fishing_paw", Vector3.ZERO, 1.12)


static func star() -> Node3D:
	return _clay("fishing_star_float", Vector3(0.0, -0.035, 0.0), 1.05)


static func crown() -> Node3D:
	return _clay("fishing_crown", Vector3(0.0, -0.02, 0.0), 1.02)


## A round paper lantern on a little raft; it glows, more so in the dark.
static func lamp() -> Node3D:
	var all := Node3D.new()
	var wood := Mat.pair(Pal.WOOD)
	var red := Mat.pair(Pal.RED)
	Build.lathe(all, [Vector3(0.0, 0.026, 0.0), Vector3(0.082, 0.024, 0.0), Vector3(0.09, 0.012, 0.0), Vector3(0.088, -0.012, 0.0), Vector3(0.06, -0.034, 0.0), Vector3(0.0, -0.04, 0.0)], wood, Vector3.ZERO, Vector3.ZERO, 18)
	Build.lathe(all, [Vector3(0.0, 0.196, 0.0), Vector3(0.03, 0.194, 0.0), Vector3(0.045, 0.182, 0.0), Vector3(0.045, 0.17, 0.0)], red, Vector3.ZERO, Vector3.ZERO, 16)
	Build.lathe(all, [Vector3(0.045, 0.044, 0.0), Vector3(0.05, 0.034, 0.0), Vector3(0.05, 0.022, 0.0)], red, Vector3.ZERO, Vector3.ZERO, 16)
	Build.torus(all, 0.011, 0.018, red, Vector3(0.0, 0.208, 0.0), Vector3(90.0, 0.0, 0.0))
	# The paper in its folds: the light inside shines through, most in the middle.
	for k in 9:
		var top := 0.174 - k * 0.0144
		var middle := 1.0 - absf(k - 4.0) / 4.0
		var rows := []
		for part: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
			var y := top - part * 0.0144
			var out := 0.083 * sqrt(maxf(0.0, 1.0 - pow((y - 0.109) / 0.092, 2.0)))
			rows.append(Vector3(out * (0.94 + 0.06 * sin(part * PI)), y, 0.0))
		Build.lathe(all, rows, Mat.glow([Color("f2a04a"), Color("f9b95a"), Color("ffd070"), Color("ffe594"), Color("fff3bd")][roundi(middle * 4.0)]), Vector3.ZERO, Vector3.ZERO, 20)
	Build.bake(all)
	return all


static func _clay(model: String, at: Vector3, big: float) -> Node3D:
	var all := Node3D.new()
	Clay.still(all, model, {}, at, Vector3.ZERO, Vector3.ONE * big)
	return all
