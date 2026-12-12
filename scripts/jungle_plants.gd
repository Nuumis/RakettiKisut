extends RefCounted
## The plants of the jungle planet. Only a few of each kind are made, the
## "molds", and the planet is filled with copies of them: that is quick to load
## and quick to draw.
##
##   var plants := Plants.new(rng)
##   var palms := plants.copies("palm", 5)   # five different ones
##   world.scatter(palms.call(), ...)        # one of the five, picked at random

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Decor := preload("res://scripts/decor.gd")
const Critter := preload("res://scripts/critter.gd")

## The colours of the jungle, each as [lit, shade].
const DEEP := [Color("3f9a5f"), Color("23694a")]
const FRESH := [Color("7cc85c"), Color("4a9448")]
const LIME := [Color("b4dc62"), Color("7fae48")]
const TEAL := [Color("3fae93"), Color("26796c")]
const BARK := [Color("9c7450"), Color("6d4d38")]
const CANE := [Color("cfd27a"), Color("9aa552")]
const STONE := [Color("cbc6a4"), Color("979377")]
const MOSS := [Color("8fb765"), Color("5f8a4c")]
const HIBISCUS := [Color("ff7f93"), Color("cf5670")]
const ORCHID := [Color("d59af0"), Color("a06cc0")]
const MANGO := [Color("ffb555"), Color("d5853a")]
const GLOW := Color("8dffcf")

var _rng: RandomNumberGenerator
var _molds: Array[Node3D] = []


func _init(rng: RandomNumberGenerator) -> void:
	_rng = rng


## Makes `kinds` different plants of one sort, and returns a function that gives
## a copy of one of them each time it is called.
func copies(sort: String, kinds: int) -> Callable:
	var molds: Array[Node3D] = []
	for k in kinds:
		var mold: Node3D = call(sort)
		Build.melt(mold)
		if Controls.light and sort in ["palm", "bamboo", "banana_plant"]:
			# Not drawn from the other planets on a slower machine. (The giants are.)
			for shape in mold.find_children("*", "MeshInstance3D", true, false):
				(shape as MeshInstance3D).visibility_range_end = 150.0
		molds.append(mold)
	_molds.append_array(molds)
	return func() -> Node3D: return molds[_rng.randi() % molds.size()].duplicate()


## When all copies have been made.
func free_molds() -> void:
	for mold in _molds:
		mold.free()
	_molds.clear()


## A long flat leaf from `a` to `b`.
func leaf(parent: Node3D, a: Vector3, b: Vector3, wide: float, mat: Material) -> void:
	var blade := Build.add(parent, Build._sphere_mesh(1.0, 6, 2), mat)  # (few corners: there are thousands of these)
	var way := (b - a).normalized()
	var side := way.cross(Vector3.UP)
	side = Vector3.RIGHT if side.length() < 0.01 else side.normalized()
	blade.transform = Transform3D(Basis(side * wide, side.cross(way) * 0.035, -way * a.distance_to(b) * 0.56), (a + b) * 0.5)


## A giant of the jungle: roots like walls, a thick trunk, a wide flat crown and vines.
func giant() -> Node3D:
	var t := Node3D.new()
	var bark := Mat.pair(BARK)
	var tall := _rng.randf_range(6.2, 8.6)
	var lean := Vector3(_rng.randf_range(-0.6, 0.6), tall, _rng.randf_range(-0.6, 0.6))
	Critter.stick(t, Vector3(0.0, -0.4, 0.0), lean * 0.55, 0.62, 0.46, bark)
	Critter.stick(t, lean * 0.53, lean, 0.46, 0.4, bark)
	for k in 5:
		var a := k * TAU / 5.0 + _rng.randf() * 0.4
		Critter.stick(t, Vector3(cos(a) * 1.45, -0.35, sin(a) * 1.45), Vector3(cos(a) * 0.3, 1.7, sin(a) * 0.3), 0.3, 0.16, bark)
	var greens := [Mat.pair(DEEP), Mat.pair(FRESH), Mat.pair(TEAL)]
	Build.sphere(t, 2.3, greens[_rng.randi() % 2], lean + Vector3(0.0, 0.5, 0.0), Vector3(1.15, 0.5, 1.15), 12)
	for k in 5:
		var a := k * TAU / 5.0 + _rng.randf()
		var out := _rng.randf_range(1.6, 2.3)
		Build.sphere(t, _rng.randf_range(1.2, 1.7), greens[(k + 1) % 3 if k % 2 == 0 else 0], lean + Vector3(cos(a) * out, _rng.randf_range(-0.4, 0.7), sin(a) * out), Vector3(1.0, 0.5, 1.0), 10)
	for k in 5:
		var a := k * TAU / 5.0 + _rng.randf()
		var down := _rng.randf_range(1.6, 3.6)
		var top := lean + Vector3(cos(a) * 1.9, 0.0, sin(a) * 1.9)
		Build.cylinder(t, 0.03, 0.03, down, greens[0], top - Vector3(0.0, down * 0.5, 0.0), Vector3.ZERO, 4)
		Build.sphere(t, 0.17, Mat.pair([HIBISCUS, MANGO, FRESH][k % 3]), top - Vector3(0.0, down, 0.0), Vector3(1.0, 1.3, 1.0), 7)
	Decor.solid_cylinder(t, 0.62, 5.0)
	return t


func palm() -> Node3D:
	var p := Node3D.new()
	var bark := Mat.pair(BARK)
	var ring := Mat.pair([BARK[0].lightened(0.2), BARK[1].lightened(0.12)])
	var tall := _rng.randf_range(3.6, 5.6)
	var lean := _rng.randf_range(0.4, 1.3)
	var at := Vector3(0.0, -0.3, 0.0)
	for k in 6:
		var part := (k + 1.0) / 6.0
		var to := Vector3(lean * part * part, tall * part, 0.0)
		Critter.stick(p, at, to, 0.21 - k * 0.018, 0.19 - k * 0.018, bark if k % 2 == 0 else ring)
		at = to
	var green := Mat.pair([FRESH, DEEP, LIME][_rng.randi() % 3])
	var other := Mat.pair(DEEP)
	for k in 9:
		var turn := Build.pivot(p, at, Vector3(0.0, k * 40.0 + _rng.randf() * 14.0, 0.0))
		var up := 0.75 if k % 2 == 0 else 0.35
		var mat: Material = green if k % 2 == 0 else other
		leaf(turn, Vector3.ZERO, Vector3(0.0, up, -0.95), 0.24, mat)
		leaf(turn, Vector3(0.0, up, -0.8), Vector3(0.0, up * 0.7, -1.75), 0.3, mat)
		leaf(turn, Vector3(0.0, up * 0.75, -1.6), Vector3(0.0, up - 0.95, -2.35), 0.22, mat)
	for k in 3:
		var a := k * TAU / 3.0
		Build.sphere(p, 0.14, Mat.pair(Pal.DARK), at + Vector3(cos(a) * 0.2, -0.14, sin(a) * 0.2), Vector3.ONE, 7)
	Decor.solid_cylinder(p, 0.22, 2.4)
	return p


## A low plant with huge leaves and a bunch of bananas.
func banana_plant() -> Node3D:
	var p := Node3D.new()
	var tall := _rng.randf_range(1.1, 1.7)
	Build.cylinder(p, 0.11, 0.17, tall + 0.2, Mat.pair(LIME), Vector3(0.0, tall * 0.5 - 0.1, 0.0), Vector3.ZERO, 8)
	for k in 7:
		var turn := Build.pivot(p, Vector3(0.0, tall, 0.0), Vector3(0.0, k * 51.0 + _rng.randf() * 20.0, 0.0))
		var mat := Mat.pair([FRESH, LIME, DEEP][k % 3])
		var up := _rng.randf_range(0.7, 1.2)
		leaf(turn, Vector3(0.0, -0.1, 0.0), Vector3(0.0, up, -0.75), 0.24, mat)
		leaf(turn, Vector3(0.0, up * 0.9, -0.6), Vector3(0.0, up * 0.75, -1.6), 0.34, mat)
	var peel := Mat.cel(Color("ffe14d"), Color("e0aa2e"))
	for k in 8:
		var a := k * TAU / 8.0
		Build.sphere(p, 0.07, peel, Vector3(0.32 + cos(a) * 0.12, tall - 0.28 - (k % 2) * 0.17, -0.1 + sin(a) * 0.12), Vector3(0.9, 2.1, 0.9), 6)
	Critter.stick(p, Vector3(0.0, tall, 0.0), Vector3(0.32, tall - 0.1, -0.1), 0.05, 0.04, Mat.pair(LIME))
	Decor.solid_cylinder(p, 0.2, 1.8)
	return p


func bamboo() -> Node3D:
	var b := Node3D.new()
	var cane := Mat.pair(CANE)
	var knot := Mat.pair([CANE[0].darkened(0.16), CANE[1].darkened(0.14)])
	for k in 7:
		var a := k * 2.4
		var foot := Vector3(cos(a), 0.0, sin(a)) * (0.16 + k * 0.1) + Vector3(0.0, -0.3, 0.0)
		var top := foot + Vector3(cos(a) * 0.5, _rng.randf_range(3.4, 5.4), sin(a) * 0.5)
		Critter.stick(b, foot, top, 0.085, 0.06, cane)
		for n in 4:
			Build.sphere(b, 0.095, knot, foot.lerp(top, (n + 1) / 5.0), Vector3(1.0, 0.35, 1.0), 6)
		for n in 4:
			var from := foot.lerp(top, 0.62 + n * 0.12)
			var way := Vector3(cos(a + n * 2.1), 0.15, sin(a + n * 2.1))
			leaf(b, from, from + way * _rng.randf_range(0.5, 0.85), 0.12, Mat.pair(FRESH if n % 2 == 0 else DEEP))
	Decor.solid_cylinder(b, 0.75, 3.0)
	return b


func fern() -> Node3D:
	var f := Node3D.new()
	var mat := Mat.pair([FRESH, DEEP, TEAL, LIME][_rng.randi() % 4])
	var many := 8
	var size := _rng.randf_range(0.8, 1.2)
	for k in many:
		var turn := Build.pivot(f, Vector3.ZERO, Vector3(0.0, k * 360.0 / many + _rng.randf() * 16.0, 0.0))
		var up := _rng.randf_range(0.42, 0.7) * size
		leaf(turn, Vector3(0.0, -0.05, 0.0), Vector3(0.0, up, -0.4 * size), 0.09 * size, mat)
		leaf(turn, Vector3(0.0, up * 0.9, -0.32 * size), Vector3(0.0, up * 0.8, -0.9 * size), 0.12 * size, mat)
	if _rng.randf() < 0.4:
		Build.sphere(f, 0.11 * size, Mat.pair([HIBISCUS, ORCHID, MANGO][_rng.randi() % 3]), Vector3(0.0, 0.5 * size, 0.0), Vector3(1.0, 1.3, 1.0), 7)
	return f


## A round bush with big flowers.
func bush() -> Node3D:
	var b := Node3D.new()
	var mat := Mat.pair([DEEP, FRESH, TEAL][_rng.randi() % 3])
	for k in 4:
		var a := k * TAU / 4.0 + _rng.randf()
		Build.sphere(b, _rng.randf_range(0.4, 0.62), mat, Vector3(cos(a) * 0.38, 0.32, sin(a) * 0.38), Vector3(1.0, 0.9, 1.0), 9)
	Build.sphere(b, 0.55, mat, Vector3(0.0, 0.6, 0.0), Vector3.ONE, 10)
	var paint: Array = [HIBISCUS, MANGO, ORCHID][_rng.randi() % 3]
	for k in 6:
		var way := Vector3(cos(k * 2.4), _rng.randf_range(0.35, 1.0), sin(k * 2.4)).normalized()
		var flower := Build.pivot(b, Vector3(0.0, 0.42, 0.0) + way * 0.74)
		flower.basis = Basis(Quaternion(Vector3.UP, way))
		for n in 5:
			var a := n * TAU / 5.0
			Build.add(flower, Build._sphere_mesh(0.1, 6, 2), Mat.pair(paint), Vector3(cos(a) * 0.1, 0.0, sin(a) * 0.1), Vector3.ZERO, Vector3(1.1, 0.4, 1.1))
		Build.sphere(flower, 0.06, Mat.pair(Pal.YELLOW), Vector3(0.0, 0.04, 0.0), Vector3.ONE, 6)
	Decor.solid_cylinder(b, 0.6, 0.8)
	return b


func rock() -> Node3D:
	var r := Node3D.new()
	var size := _rng.randf_range(0.45, 1.0)
	Build.sphere(r, size, Mat.pair(STONE), Vector3(0.0, size * 0.3, 0.0), Vector3(1.25, 0.85, 1.0), 8)
	Build.sphere(r, size * 0.6, Mat.pair(Pal.ROCK), Vector3(size * 0.9, size * 0.15, size * 0.3), Vector3(1.0, 0.8, 1.0), 7)
	Build.sphere(r, size * 0.8, Mat.pair(MOSS), Vector3(-size * 0.1, size * 0.82, 0.0), Vector3(1.2, 0.35, 1.0), 8)
	Decor.solid_cylinder(r, size * 1.05, size * 1.1)
	return r


## A tall flower whose bell hangs down and shines. It grows where it is night.
func lamp_flower() -> Node3D:
	var f := Node3D.new()
	var light: Color = [GLOW, Color("ff9be0"), Color("ffe08a")][_molds.size() % 3]
	var stalk := Mat.pair(TEAL)
	Critter.stick(f, Vector3(0.0, -0.2, 0.0), Vector3(0.1, 1.5, 0.0), 0.07, 0.05, stalk)
	Critter.stick(f, Vector3(0.1, 1.5, 0.0), Vector3(0.45, 1.95, 0.0), 0.05, 0.04, stalk)
	Critter.stick(f, Vector3(0.45, 1.95, 0.0), Vector3(0.8, 1.8, 0.0), 0.04, 0.03, stalk)
	Build.cylinder(f, 0.1, 0.32, 0.4, Mat.glow(light), Vector3(0.82, 1.58, 0.0), Vector3.ZERO, 10)
	Build.sphere(f, 0.09, Mat.glow(Color("fffbe0")), Vector3(0.82, 1.35, 0.0), Vector3.ONE, 7)
	for k in 4:
		var turn := Build.pivot(f, Vector3.ZERO, Vector3(0.0, k * 90.0 + 20.0, 0.0))
		leaf(turn, Vector3.ZERO, Vector3(0.0, 0.35, -0.7), 0.16, stalk)
	Critter.halo(f, light, Vector3(0.82, 1.5, 0.0), 2.0)
	Decor.solid_cylinder(f, 0.12, 1.5)
	return f
