extends RefCounted
## Hats, collars and other things that cats wear, so that each of those who have
## a name or a job has something of its own. The names are for the variable
## `gear` in walking_cat.gd; several can be put on at once: "collar_red,glasses".
##
## What sits on the head is measured from the middle of the head of an ordinary
## cat: the crown is at 0.094, the ears stand at 0.061 to either side.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Shape := preload("res://scripts/cat_shape.gd")

const BRASS := [Color("f0c75e"), Color("c4953a")]
const NAVY := [Color("4f6d94"), Color("344a6c")]


static func put_on(cat: Node3D, list: String) -> void:
	for what in list.split(",", false):
		var parts := what.split("_", true, 1)
		var color: Array = Pal.pair_named(parts[1].to_upper()) if parts.size() > 1 else Pal.RED
		var head: Node3D = cat._head
		match parts[0]:
			"collar": _collar(cat, color)
			"scarf": _scarf(cat, color)
			"tape": _tape(cat)
			"bowtie": _bowtie(cat, color)
			"bow": _bow(head, color)
			"glasses": _glasses(head)
			"goggles": _goggles(head, color)
			"candyhat": _candy_hat(head)
			"nightcap": _nightcap(head, color)
			"shroomhat": _shroom_hat(head)
			"flower": _flower(head, color)
			"leaf": _leaf(head)
			"cap": _cap(head, color)
			"sailor": _sailor(head)
	Build.bake(cat._bones)


## A ring round the neck, `wide` metres outside the fur. Its children lie in a
## frame where the throat is at -z and the head is up.
static func _round_neck(cat: Node3D) -> Node3D:
	var neck: Dictionary = cat._made["neck"]
	var ring := Build.pivot(cat.hang_on(Shape.Bone.NECK), neck["at"])
	ring.basis = neck["frame"]
	return ring


## A band round the neck: `up` and `down` are its edges, seen along the neck.
static func _band(cat: Node3D, ring: Node3D, color: Array, thick: float, high: float) -> void:
	var neck: Dictionary = cat._made["neck"]
	var r: Vector3 = neck["wide"]
	var band := Build.torus(ring, 1.0, 1.0 + thick / r.x * 2.0, Mat.pair(color))
	band.scale = Vector3(r.x * 1.05, high * r.x / thick * 0.5, r.z)


static func _collar(cat: Node3D, color: Array) -> void:
	var ring := _round_neck(cat)
	_band(cat, ring, color, 0.008, 0.013)
	var front := Vector3(0.0, -0.010, -Vector3(cat._made["neck"]["wide"]).z - 0.012)
	var brass := Mat.pair(BRASS)
	Build.sphere(ring, 0.0185, brass, front, Vector3.ONE, 12)
	Build.box(ring, Vector3(0.022, 0.003, 0.004), Mat.pair(Pal.DARK), front + Vector3(0.0, -0.005, -0.0165))


static func _scarf(cat: Node3D, color: Array) -> void:
	var ring := _round_neck(cat)
	_band(cat, ring, color, 0.019, 0.042)
	var r: Vector3 = cat._made["neck"]["wide"]
	# Its end hangs down in front, to one side.
	Build.rope(ring, [Vector3(0.030, -0.004, -r.z - 0.010), Vector3(0.036, -0.040, -r.z - 0.018), Vector3(0.040, -0.082, -r.z - 0.004)],
			[0.016, 0.019, 0.023], Mat.pair(color), 8, 3, 0.4)


## A tape measure round the neck of the one who sells clothes.
static func _tape(cat: Node3D) -> void:
	var ring := _round_neck(cat)
	_band(cat, ring, Pal.YELLOW, 0.010, 0.030)
	var r: Vector3 = cat._made["neck"]["wide"]
	for side: float in [-1.0, 1.0]:
		Build.box(ring, Vector3(0.019, 0.085, 0.004), Mat.pair(Pal.YELLOW), Vector3(0.026 * side, -0.045, -r.z - 0.010), Vector3(6.0, 0.0, 6.0 * side))
		for k in 3:
			Build.box(ring, Vector3(0.011, 0.003, 0.003), Mat.pair(Pal.DARK), Vector3(0.0285 * side + 0.004, -0.028 - 0.020 * k, -r.z - 0.013))


static func _bowtie(cat: Node3D, color: Array) -> void:
	var ring := _round_neck(cat)
	_band(cat, ring, color, 0.008, 0.012)
	_knot(ring, color, Vector3(0.0, -0.008, -Vector3(cat._made["neck"]["wide"]).z - 0.018), 1.1)


## Two loops and a knot.
static func _knot(parent: Node3D, color: Array, at: Vector3, size: float) -> Node3D:
	var bow := Build.pivot(parent, at)
	for side: float in [-1.0, 1.0]:
		Build.sphere(bow, 0.026 * size, Mat.pair(color), Vector3(0.027 * side, 0.0, 0.0) * size, Vector3(1.0, 0.78, 0.42), 10)
	Build.sphere(bow, 0.012 * size, Mat.pair(color), Vector3(0.0, 0.0, -0.006) * size, Vector3.ONE, 8)
	return bow


static func _bow(head: Node3D, color: Array) -> void:
	var bow := _knot(head, color, Vector3(0.058, 0.094, -0.034), 1.25)
	bow.rotation_degrees = Vector3(0.0, -14.0, -24.0)


## Round glasses low on the nose.
static func _glasses(head: Node3D) -> void:
	var rim := Mat.pair(BRASS)
	for side: float in [-1.0, 1.0]:
		Build.torus(head, 0.0325, 0.0375, rim, Vector3(0.047 * side, -0.010, -0.106), Vector3(90.0, 0.0, 0.0)).rotation_degrees.y = -20.0 * side
		Build.box(head, Vector3(0.004, 0.004, 0.056), rim, Vector3(0.0915 * side, -0.004, -0.066), Vector3(0.0, 17.0 * side, 0.0))
	Build.box(head, Vector3(0.022, 0.004, 0.004), rim, Vector3(0.0, -0.002, -0.116))


## Goggles pushed up on the forehead.
static func _goggles(head: Node3D, color: Array) -> void:
	var top := Build.pivot(head, Vector3.ZERO, Vector3(34.0, 0.0, 0.0))
	var strap := Build.torus(top, 0.98, 1.05, Mat.pair(Pal.DARK), Vector3(0.0, 0.010, -0.002))
	strap.scale = Vector3(0.1085, 0.26, 0.096)
	for side: float in [-1.0, 1.0]:
		var at := Vector3(0.030 * side, 0.012, -0.096)
		Build.cylinder(top, 0.027, 0.030, 0.020, Mat.pair(color), at, Vector3(-90.0, 0.0, 0.0), 14)
		Build.cylinder(top, 0.021, 0.021, 0.006, Mat.pair([Color("bfe9ee"), Color("8cc3cf")]), at + Vector3(0.0, 0.0, -0.010), Vector3(-90.0, 0.0, 0.0), 14)


## A folded paper hat with red stripes, for selling sweets.
static func _candy_hat(head: Node3D) -> void:
	var hat := Build.pivot(head, Vector3(0.0, 0.088, -0.026), Vector3(-10.0, 0.0, 0.0))
	hat.scale = Vector3.ONE * 1.25
	for k in 5:
		Build.box(hat, Vector3(0.0156, 0.046 - 0.004 * absf(k - 2.0), 0.056), Mat.pair(Pal.RED if k % 2 == 1 else Pal.WHITE), Vector3((k - 2) * 0.0156, 0.018, 0.0))
	Build.box(hat, Vector3(0.086, 0.014, 0.064), Mat.pair(Pal.WHITE), Vector3(0.0, 0.002, 0.0))


## A soft nightcap that hangs to one side, with a star at its end.
static func _nightcap(head: Node3D, color: Array) -> void:
	Build.lathe(head, [Vector3(0.0, 0.066, 0.0), Vector3(0.020, 0.060, 0.0), Vector3(0.040, 0.036, 0.0), Vector3(0.052, 0.006, 0.0)], Mat.pair(color), Vector3(0.0, 0.080, -0.004), Vector3(0.0, 0.0, 0.0), 16)
	Build.torus(head, 0.044, 0.060, Mat.pair(Pal.WHITE), Vector3(0.0, 0.084, -0.004))
	Build.rope(head, [Vector3(0.0, 0.130, -0.004), Vector3(0.040, 0.152, 0.004), Vector3(0.082, 0.138, 0.012), Vector3(0.112, 0.092, 0.014)], [0.026, 0.022, 0.016, 0.009], Mat.pair(color), 8, 3)
	Build.plate(head, Build.star(5, 0.021, 0.010), 0.012, Mat.glow(Pal.GOLD), Vector3(0.116, 0.072, 0.010), Vector3.ZERO, 0.004)


## A mushroom on its head.
static func _shroom_hat(head: Node3D) -> void:
	var cap := Mat.pair([Color("ef476f"), Color("b83a68")])
	var hat := Build.pivot(head, Vector3(0.0, 0.092, -0.004), Vector3(-6.0, 0.0, 0.0))
	Build.cylinder(hat, 0.026, 0.032, 0.030, Mat.pair(Pal.WHITE), Vector3(0.0, 0.002, 0.0), Vector3.ZERO, 12)
	Build.lathe(hat, [Vector3(0.0, 0.066, 0.0), Vector3(0.026, 0.061, 0.0), Vector3(0.050, 0.044, 0.0), Vector3(0.064, 0.020, 0.0), Vector3(0.060, 0.011, 0.0), Vector3(0.030, 0.014, 0.0)], cap, Vector3.ZERO, Vector3.ZERO, 18)
	for spot: Array in [[Vector3(0.0, 0.054, -0.034), 0.0125], [Vector3(0.040, 0.044, -0.018), 0.010], [Vector3(-0.040, 0.046, -0.014), 0.011], [Vector3(0.006, 0.062, 0.018), 0.011],
			[Vector3(-0.030, 0.048, 0.030), 0.009], [Vector3(0.038, 0.044, 0.026), 0.009]]:
		Build.sphere(hat, spot[1], Mat.pair(Pal.WHITE), spot[0], Vector3(1.0, 0.7, 1.0), 8)


## A big flower by one ear.
static func _flower(head: Node3D, color: Array) -> void:
	var flower := Build.pivot(head, Vector3(0.060, 0.076, -0.054), Vector3(-58.0, 0.0, -24.0))
	for k in 5:
		var a := k * TAU / 5.0
		Build.sphere(flower, 0.018, Mat.pair(color), Vector3(sin(a) * 0.020, 0.004, cos(a) * 0.020), Vector3(1.0, 0.4, 1.0), 8)
	Build.sphere(flower, 0.0105, Mat.pair(Pal.YELLOW), Vector3(0.0, 0.009, 0.0), Vector3.ONE, 8)
	for side: float in [-1.0, 1.0]:
		Build.sphere(flower, 0.018, Mat.pair(Pal.LEAF), Vector3(0.026 * side, -0.004, 0.026), Vector3(0.8, 0.25, 1.4), 8)


## Two fresh leaves on a stalk, for the gardener.
static func _leaf(head: Node3D) -> void:
	var stalk := Build.pivot(head, Vector3(0.0, 0.090, -0.016))
	Build.rope(stalk, [Vector3(0.0, -0.006, 0.0), Vector3(0.002, 0.022, -0.002), Vector3(0.0, 0.040, -0.004)], [0.005, 0.004, 0.003], Mat.pair(Pal.LEAF), 6, 2)
	for side: float in [-1.0, 1.0]:
		var leaf := Build.sphere(stalk, 0.024, Mat.pair(Pal.GRASS), Vector3(0.024 * side, 0.050, -0.004), Vector3(1.25, 0.28, 0.75), 10)
		leaf.rotation_degrees = Vector3(0.0, 0.0, 24.0 * side)


## The cap of an engine driver.
static func _cap(head: Node3D, color: Array) -> void:
	var hat := Build.pivot(head, Vector3(0.0, 0.086, -0.014), Vector3(-9.0, 0.0, 0.0))
	Build.cylinder(hat, 0.050, 0.052, 0.022, Mat.pair(color), Vector3(0.0, 0.006, 0.0), Vector3.ZERO, 18)
	Build.lathe(hat, [Vector3(0.0, 0.040, 0.0), Vector3(0.040, 0.037, 0.0), Vector3(0.060, 0.028, 0.0), Vector3(0.050, 0.016, 0.0)], Mat.pair(color), Vector3.ZERO, Vector3.ZERO, 18)
	var peak := Build.cylinder(hat, 0.044, 0.048, 0.006, Mat.pair(Pal.DARK), Vector3(0.0, -0.002, -0.030), Vector3(-14.0, 0.0, 0.0), 16)
	peak.scale = Vector3(1.0, 1.0, 0.85)
	Build.sphere(hat, 0.0095, Mat.pair(BRASS), Vector3(0.0, 0.016, -0.052), Vector3(1.0, 1.0, 0.5), 8)


## The round white hat of a sailor, with a ribbon.
static func _sailor(head: Node3D) -> void:
	var hat := Build.pivot(head, Vector3(0.0, 0.086, -0.008), Vector3(-6.0, 0.0, 8.0))
	Build.cylinder(hat, 0.050, 0.048, 0.020, Mat.pair(NAVY), Vector3(0.0, 0.006, 0.0), Vector3.ZERO, 18)
	Build.lathe(hat, [Vector3(0.0, 0.046, 0.0), Vector3(0.038, 0.043, 0.0), Vector3(0.063, 0.032, 0.0), Vector3(0.060, 0.022, 0.0), Vector3(0.048, 0.016, 0.0)], Mat.pair(Pal.WHITE), Vector3.ZERO, Vector3.ZERO, 18)
	Build.sphere(hat, 0.012, Mat.pair(Pal.RED), Vector3(0.0, 0.050, 0.0), Vector3(1.0, 0.8, 1.0), 10)
	for side: float in [-1.0, 1.0]:
		Build.rope(hat, [Vector3(0.008 * side, 0.004, 0.048), Vector3(0.014 * side, -0.016, 0.066), Vector3(0.020 * side, -0.044, 0.074)], [0.006, 0.009, 0.010], Mat.pair(NAVY), 6, 3, 0.35)
