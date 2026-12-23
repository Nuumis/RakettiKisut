extends RefCounted
## More of what cats wear (cat_gear.gd sews it onto them; the names and how to put them on are there):
## hats that let the ears through, things for the face, and what is worn round the body: an apron, a belt
## with tools, a backpack, a satchel, a swimming ring.
##
## What sits on the head is measured from the middle of the head of an ordinary cat, as in cat_gear.gd: the
## crown is at 0.094, the ears stand at 0.061 to either side, the brow is at (0, 0.05, -0.09). What is round
## the body lies on the fur of the standing cat of this build, and each point of it goes where that fur goes.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Shape := preload("res://scripts/cat_shape.gd")

const Bone := Shape.Bone
const BRASS := [Color("f0c75e"), Color("c4953a")]
const NAVY := [Color("4f6d94"), Color("344a6c")]
const STRAW := [Color("efcf87"), Color("c79a52")]
const LEATHER := [Color("a9744a"), Color("774a2f")]
const FELT := [Color("b9b3a8"), Color("8b8479")]
const GLASS := [Color("4a3f52"), Color("332a3c")]


## True when it knew the thing. `color` is what was named after "_", or red.
static func wear(what: String, cat: Node3D, head: Node3D, body: Node3D, color: Array, said: bool) -> bool:
	match what:
		"straw": _straw(head, color)
		"chef": _chef(head)
		"captain": _captain(head)
		"beret": _beret(head, color)
		"miller": _miller(head)
		"visor": _visor(head, color)
		"shades": _shades(head, color)
		"headscarf": _headscarf(head, color)
		"towel": _towel(head, color if said else Pal.WHITE)
		"felt": _felt(head, color if said else FELT)
		"wreath": _wreath(head)
		"crown": _crown(head, color if said else Pal.YELLOW)
		"phones": _phones(head, color)
		"bobble": _bobble(head, color)
		"rainhat": _rainhat(head, color if said else Pal.YELLOW)
		"flour": _flour(head)
		"apron": _apron(cat, body, color if said else Pal.WHITE)
		"belt": _belt(cat, body)
		"backpack": _backpack(cat, body, color)
		"satchel": _satchel(cat, body, color if said else LEATHER)
		"ring": _ring(cat, body, color)
		_: return false
	return true


# ------------------------------------------------------------ on the head

## A straw hat with a ribbon; the ears come through the brim.
static func _straw(head: Node3D, color: Array) -> void:
	var hat := Build.pivot(head, Vector3(0.0, 0.082, -0.002), Vector3(-7.0, 0.0, 4.0))
	var straw := Mat.pair(STRAW)
	Build.lathe(hat, [Vector3(0.0, 0.062, 0.0), Vector3(0.030, 0.061, 0.0), Vector3(0.047, 0.052, 0.0), Vector3(0.053, 0.030, 0.0), Vector3(0.056, 0.006, 0.0),
			Vector3(0.085, 0.003, 0.0), Vector3(0.115, -0.006, 0.0), Vector3(0.127, -0.006, 0.0), Vector3(0.127, -0.011, 0.0), Vector3(0.085, -0.005, 0.0), Vector3(0.050, -0.004, 0.0)], straw, Vector3.ZERO, Vector3.ZERO, 22)
	Build.pipe(hat, 0.050, 0.0585, 0.015, Mat.pair(color), Vector3(0.0, 0.015, 0.0), Vector3.ZERO, 20)
	for side: float in [-1.0, 1.0]:
		Build.rope(hat, [Vector3(0.0, 0.016, 0.056), Vector3(0.012 * side, 0.004, 0.090), Vector3(0.024 * side, -0.016, 0.130)], [0.006, 0.011, 0.012], Mat.pair(color), 6, 3, 0.3)


## A cook's hat, high and soft.
static func _chef(head: Node3D) -> void:
	var hat := Build.pivot(head, Vector3(0.0, 0.086, -0.010), Vector3(-6.0, 0.0, 5.0))
	var white := Mat.pair(Pal.WHITE)
	Build.lathe(hat, [Vector3(0.046, 0.038, 0.0), Vector3(0.050, 0.032, 0.0), Vector3(0.049, 0.004, 0.0), Vector3(0.050, -0.008, 0.0), Vector3(0.044, -0.008, 0.0)], white, Vector3.ZERO, Vector3.ZERO, 18)
	for k in 7:
		var a := k * TAU / 7.0
		Build.sphere(hat, 0.031, white, Vector3(sin(a) * 0.036, 0.057 + 0.004 * sin(k * 2.0), cos(a) * 0.036), Vector3(1.0, 1.05, 1.0), 9)
	Build.sphere(hat, 0.040, white, Vector3(0.004, 0.073, 0.0), Vector3(1.0, 0.75, 1.0), 10)


## A captain's cap: white, a black peak, a gold anchor of sorts.
static func _captain(head: Node3D) -> void:
	var hat := Build.pivot(head, Vector3(0.0, 0.086, -0.012), Vector3(-9.0, 0.0, 0.0))
	Build.cylinder(hat, 0.052, 0.051, 0.022, Mat.pair(NAVY), Vector3(0.0, 0.006, 0.0), Vector3.ZERO, 20)
	Build.lathe(hat, [Vector3(0.0, 0.044, 0.0), Vector3(0.050, 0.041, 0.0), Vector3(0.072, 0.031, 0.0), Vector3(0.066, 0.022, 0.0), Vector3(0.050, 0.016, 0.0)], Mat.pair(Pal.WHITE), Vector3.ZERO, Vector3.ZERO, 20)
	var peak := Build.cylinder(hat, 0.045, 0.050, 0.006, Mat.pair(NAVY), Vector3(0.0, -0.003, -0.031), Vector3(-16.0, 0.0, 0.0), 16)
	peak.scale = Vector3(1.0, 1.0, 0.85)
	Build.torus(hat, 0.0505, 0.0555, Mat.pair(BRASS), Vector3(0.0, 0.000, 0.0))
	Build.sphere(hat, 0.0105, Mat.pair(BRASS), Vector3(0.0, 0.017, -0.052), Vector3(1.0, 1.2, 0.5), 8)
	for side: float in [-1.0, 1.0]:
		Build.sphere(hat, 0.0080, Mat.pair(BRASS), Vector3(0.013 * side, 0.012, -0.050), Vector3(1.5, 0.6, 0.5), 6)


static func _beret(head: Node3D, color: Array) -> void:
	var hat := Build.pivot(head, Vector3(0.012, 0.090, -0.008), Vector3(-8.0, 0.0, -13.0))
	Build.lathe(hat, [Vector3(0.0, 0.034, 0.0), Vector3(0.036, 0.032, 0.0), Vector3(0.066, 0.022, 0.0), Vector3(0.074, 0.012, 0.0), Vector3(0.064, 0.003, 0.0), Vector3(0.046, -0.003, 0.0), Vector3(0.044, -0.010, 0.0)], Mat.pair(color), Vector3.ZERO, Vector3.ZERO, 20)
	Build.rope(hat, [Vector3(0.0, 0.032, 0.0), Vector3(0.002, 0.042, 0.0), Vector3(0.006, 0.049, 0.0)], [0.004, 0.0035, 0.0035], Mat.pair(color), 6, 2)


## The miller's soft cap: it has flour on it, and is tied up behind.
static func _miller(head: Node3D) -> void:
	var hat := Build.pivot(head, Vector3(0.0, 0.086, -0.008), Vector3(-8.0, 0.0, 7.0))
	var linen := Mat.pair([Color("f4ead0"), Color("cdb994")])
	Build.pipe(hat, 0.046, 0.054, 0.018, Mat.pair(NAVY), Vector3(0.0, 0.004, 0.0), Vector3.ZERO, 20)
	Build.lathe(hat, [Vector3(0.0, 0.052, 0.0), Vector3(0.030, 0.050, 0.0), Vector3(0.056, 0.038, 0.0), Vector3(0.064, 0.024, 0.0), Vector3(0.052, 0.012, 0.0)], linen, Vector3.ZERO, Vector3.ZERO, 16)
	Build.sphere(hat, 0.030, linen, Vector3(-0.046, 0.026, 0.010), Vector3(1.0, 0.7, 1.0), 9)
	for spot: Array in [[Vector3(0.020, 0.048, -0.026), 0.013], [Vector3(-0.016, 0.050, -0.012), 0.010], [Vector3(0.040, 0.034, -0.036), 0.009]]:
		Build.sphere(hat, spot[1], Mat.pair(Pal.WHITE), spot[0], Vector3(1.0, 0.4, 1.0), 7)


## A peaked cap with a white front: for the lifeguard, the coach, the one who drives.
static func _visor(head: Node3D, color: Array) -> void:
	var hat := Build.pivot(head, Vector3(0.0, 0.083, -0.012), Vector3(-10.0, 0.0, 0.0))
	Build.lathe(hat, [Vector3(0.0, 0.048, 0.0), Vector3(0.026, 0.044, 0.0), Vector3(0.045, 0.030, 0.0), Vector3(0.053, 0.008, 0.0), Vector3(0.053, -0.004, 0.0)], Mat.pair(color), Vector3.ZERO, Vector3.ZERO, 20)
	var front := Build.sphere(hat, 0.030, Mat.pair(Pal.WHITE), Vector3(0.0, 0.018, -0.030), Vector3(1.05, 0.85, 0.80), 12)
	front.rotation_degrees.x = 24.0
	var peak := Build.cylinder(hat, 0.046, 0.052, 0.006, Mat.pair(color), Vector3(0.0, -0.001, -0.044), Vector3(-10.0, 0.0, 0.0), 18)
	peak.scale = Vector3(1.0, 1.0, 1.05)
	Build.sphere(hat, 0.0065, Mat.pair(Pal.WHITE), Vector3(0.0, 0.049, 0.0), Vector3(1.0, 0.7, 1.0), 7)


## Dark glasses, as round as can be.
static func _shades(head: Node3D, color: Array) -> void:
	for side: float in [-1.0, 1.0]:
		var eye := Build.pivot(head, Vector3(0.048 * side, 0.002, -0.106), Vector3(-6.0, -20.0 * side, 0.0))
		Build.cylinder(eye, 0.0415, 0.0435, 0.009, Mat.pair(color), Vector3.ZERO, Vector3(90.0, 0.0, 0.0), 18)
		Build.cylinder(eye, 0.0350, 0.0360, 0.004, Mat.pair(GLASS), Vector3(0.0, 0.0, -0.0055), Vector3(90.0, 0.0, 0.0), 16)
		Build.box(eye, Vector3(0.005, 0.020, 0.002), Mat.pair(Pal.WHITE), Vector3(-0.009, 0.008, -0.0082), Vector3(0.0, 0.0, -32.0))
		Build.box(head, Vector3(0.005, 0.006, 0.060), Mat.pair(color), Vector3(0.0935 * side, 0.002, -0.062), Vector3(0.0, 17.0 * side, 0.0))
	Build.box(head, Vector3(0.022, 0.007, 0.006), Mat.pair(color), Vector3(0.0, 0.006, -0.114))


## A scarf over the head, tied under the chin; the ears come through it. White dots.
static func _headscarf(head: Node3D, color: Array) -> void:
	var cloth := Mat.pair(color)
	var hood := Build.pivot(head, Vector3(0.0, -0.002, 0.012), Vector3(52.0, 0.0, 0.0))
	hood.scale = Vector3(1.10, 1.0, 1.02)
	Build.lathe(hood, [Vector3(0.0, 0.106, 0.0), Vector3(0.042, 0.098, 0.0), Vector3(0.074, 0.076, 0.0), Vector3(0.096, 0.044, 0.0), Vector3(0.104, 0.012, 0.0), Vector3(0.105, -0.004, 0.0), Vector3(0.098, -0.004, 0.0)], cloth, Vector3.ZERO, Vector3.ZERO, 22)
	for k in 9:
		var a := k * 2.4
		var tip := 0.35 + 0.125 * k
		var way := Vector3(sin(a) * sin(tip), cos(tip), cos(a) * sin(tip))
		var dot := Build.sphere(hood, 0.0088, Mat.pair(Pal.WHITE), way * Vector3(0.105, 0.105, 0.105), Vector3(1.0, 0.30, 1.0), 7)
		dot.basis = Basis(Quaternion(Vector3.UP, way)) * Basis.from_scale(Vector3(1.0, 0.30, 1.0))
	var chin := Vector3(0.0, -0.086, -0.046)
	for side: float in [-1.0, 1.0]:
		Build.rope(head, [Vector3(0.107 * side, -0.004, -0.020), Vector3(0.090 * side, -0.052, -0.034), Vector3(0.040 * side, -0.082, -0.044), chin], [0.007, 0.010, 0.009, 0.007], cloth, 6, 3, 0.45)
		Build.sphere(head, 0.017, cloth, chin + Vector3(0.018 * side, -0.004, -0.006), Vector3(1.1, 0.7, 0.45), 8)
		Build.rope(head, [chin, chin + Vector3(0.010 * side, -0.022, -0.006), chin + Vector3(0.019 * side, -0.040, -0.004)], [0.006, 0.010, 0.012], cloth, 6, 2, 0.35)


## A towel wound round the head after the bath, with a stripe; the ears look out.
static func _towel(head: Node3D, color: Array) -> void:
	var wound := Build.pivot(head, Vector3(0.0, 0.066, -0.006), Vector3(-14.0, 0.0, 6.0))
	var cloth := Mat.pair(color)
	var stripe := Mat.pair(Pal.DENIM if color != Pal.DENIM else Pal.WHITE)
	for k in 3:
		var one := Build.torus(wound, 0.044 - 0.008 * k, 0.086 - 0.014 * k, cloth if k != 1 else stripe, Vector3(0.0, 0.019 * k, 0.0), Vector3(9.0 * (k - 1), 0.0, 11.0 * (1 - k)))
		one.scale = Vector3(1.0, 0.95, 0.98)
	Build.sphere(wound, 0.034, cloth, Vector3(0.004, 0.056, 0.0), Vector3(1.0, 0.75, 1.0), 10)
	Build.rope(wound, [Vector3(0.0, 0.062, 0.0), Vector3(-0.024, 0.086, 0.004), Vector3(-0.056, 0.080, 0.010), Vector3(-0.072, 0.052, 0.014)], [0.018, 0.016, 0.014, 0.011], cloth, 8, 3)


## The felt hat for the sauna: a bell with a loop on top.
static func _felt(head: Node3D, color: Array) -> void:
	var hat := Build.pivot(head, Vector3(0.0, 0.074, -0.004), Vector3(-8.0, 0.0, 6.0))
	var felt := Mat.pair(color)
	Build.lathe(hat, [Vector3(0.0, 0.096, 0.0), Vector3(0.017, 0.092, 0.0), Vector3(0.038, 0.070, 0.0), Vector3(0.052, 0.042, 0.0), Vector3(0.063, 0.014, 0.0), Vector3(0.079, -0.004, 0.0), Vector3(0.074, -0.008, 0.0), Vector3(0.056, 0.002, 0.0)], felt, Vector3.ZERO, Vector3.ZERO, 20)
	Build.pipe(hat, 0.056, 0.0665, 0.007, Mat.pair(Pal.RED), Vector3(0.0, 0.018, 0.0), Vector3.ZERO, 20)
	Build.torus(hat, 0.0075, 0.0125, Mat.pair(Pal.RED), Vector3(0.0, 0.104, 0.0), Vector3(90.0, 0.0, 30.0))


## A wreath of summer flowers.
static func _wreath(head: Node3D) -> void:
	var ring := Build.pivot(head, Vector3(0.0, 0.052, -0.002), Vector3(17.0, 0.0, 0.0))
	var round_ := Vector3(0.104, 0.0, 0.093)
	var green := Mat.pair(Pal.GRASS)
	var stalks := Build.torus(ring, 0.94, 1.06, green)
	stalks.scale = Vector3(round_.x, 0.075, round_.z)
	var kinds := [Pal.WHITE, Pal.ROSE, Pal.WHITE, Pal.YELLOW, Pal.ROSE]
	for k in 13:
		var a := k * TAU / 13.0 + 0.2
		var way := Vector3(sin(a), 0.0, -cos(a))
		var at := way * round_
		var flower := Build.pivot(ring, at + way * 0.004 + Vector3(0.0, 0.005 * (k % 2), 0.0))
		flower.basis = Basis(Quaternion(Vector3.UP, (way + Vector3(0.0, 0.9, 0.0)).normalized()))
		var color: Array = kinds[k % 5]
		# (five petals: a round thing with five folds)
		Build.lathe(flower, [Vector3(0.0, 0.0050, 0.0), Vector3(0.0135, 0.0068, 0.0045), Vector3(0.0110, 0.0005, 0.0035)], Mat.pair(color), Vector3.ZERO, Vector3.ZERO, 10, 5)
		Build.sphere(flower, 0.0060, Mat.pair(Pal.YELLOW if color != Pal.YELLOW else Pal.WHITE), Vector3(0.0, 0.0065, 0.0), Vector3(1.0, 0.8, 1.0), 5)
		var leaf := Build.sphere(ring, 0.012, green, (Vector3(sin(a + 0.24), 0.0, -cos(a + 0.24)) * (round_ + Vector3(0.006, 0.0, 0.006))), Vector3(0.6, 0.35, 1.5), 4)
		leaf.rotation = Vector3(0.0, -a, 0.5)


## A crown cut out of paper, a little too small.
static func _crown(head: Node3D, color: Array) -> void:
	var hat := Build.pivot(head, Vector3(0.0, 0.088, -0.010), Vector3(-7.0, 0.0, 6.0))
	var paper := Mat.pair(color)
	Build.pipe(hat, 0.046, 0.050, 0.022, paper, Vector3(0.0, 0.010, 0.0), Vector3.ZERO, 14)
	for k in 7:
		var a := k * TAU / 7.0
		var tip := Build.pivot(hat, Vector3(sin(a) * 0.0478, 0.019, -cos(a) * 0.0478))
		tip.rotation.y = -a
		Build.plate(tip, [Vector2(-0.0205, 0.0), Vector2(0.0205, 0.0), Vector2(0.0, 0.034)], 0.0036, paper, Vector3.ZERO, Vector3(-6.0, 0.0, 0.0), 0.0008)
		Build.sphere(tip, 0.0058, Mat.pair(Pal.RED if k % 2 else Pal.DENIM), Vector3(0.0, 0.034, -0.002), Vector3.ONE, 6)


## Headphones over the crown, the cups on the cheeks under the ears.
static func _phones(head: Node3D, color: Array) -> void:
	var arc := []
	for k in 9:
		var a := lerpf(-1.75, 1.75, k / 8.0)
		arc.append(Vector3(sin(a) * 0.113, 0.004 + cos(a) * 0.100, 0.010))
	Build.rope(head, arc, [0.0075, 0.0075, 0.0085, 0.0100, 0.0105, 0.0100, 0.0085, 0.0075, 0.0075], Mat.pair(Pal.DARK), 7, 2, 0.6)
	for side: float in [-1.0, 1.0]:
		var cup := Build.pivot(head, Vector3(0.108 * side, -0.014, 0.008), Vector3(0.0, 0.0, -90.0 * side))
		Build.cylinder(cup, 0.026, 0.030, 0.016, Mat.pair(color), Vector3(0.0, 0.010, 0.0), Vector3.ZERO, 16)
		Build.cylinder(cup, 0.031, 0.030, 0.012, Mat.pair(Pal.CREAM), Vector3(0.0, -0.002, 0.0), Vector3.ZERO, 16)
		Build.cylinder(cup, 0.012, 0.013, 0.005, Mat.pair(Pal.CREAM), Vector3(0.0, 0.019, 0.0), Vector3.ZERO, 12)


## A knitted hat with a bobble; the ears stick out of it.
static func _bobble(head: Node3D, color: Array) -> void:
	var hat := Build.pivot(head, Vector3(0.0, 0.050, 0.006), Vector3(-13.0, 0.0, 3.0))
	hat.scale = Vector3(1.0, 1.0, 0.94)
	var wool := Mat.pair(color)
	var light := Mat.pair(Pal.CREAM)
	Build.lathe(hat, [Vector3(0.0, 0.088, 0.0), Vector3(0.032, 0.082, 0.0), Vector3(0.062, 0.060, 0.0), Vector3(0.082, 0.030, 0.0), Vector3(0.090, 0.004, 0.0)], wool, Vector3.ZERO, Vector3.ZERO, 22)
	Build.torus(hat, 0.083, 0.107, light, Vector3(0.0, 0.004, 0.0)).scale.y = 1.15
	for k in 16:
		var a := k * TAU / 16.0
		Build.sphere(hat, 0.0065, light, Vector3(sin(a) * 0.104, 0.004, cos(a) * 0.104), Vector3(0.8, 2.0, 0.8), 4)
	for k in 4:
		var a := k * 1.57
		Build.sphere(hat, 0.022, light, Vector3(sin(a) * 0.010, 0.098 + 0.006 * (k % 2), cos(a) * 0.010), Vector3.ONE, 8)


## A yellow hat for the rain, long behind.
static func _rainhat(head: Node3D, color: Array) -> void:
	var hat := Build.pivot(head, Vector3(0.0, 0.074, -0.002), Vector3(-6.0, 0.0, 0.0))
	var oil := Mat.pair(color)
	Build.lathe(hat, [Vector3(0.0, 0.062, 0.0), Vector3(0.028, 0.058, 0.0), Vector3(0.050, 0.042, 0.0), Vector3(0.060, 0.016, 0.0), Vector3(0.062, 0.004, 0.0)], oil, Vector3.ZERO, Vector3.ZERO, 20)
	var brim := Build.pivot(hat, Vector3(0.0, 0.000, 0.022), Vector3(13.0, 0.0, 0.0))
	brim.scale = Vector3(1.0, 1.0, 1.20)
	Build.lathe(brim, [Vector3(0.050, 0.010, 0.0), Vector3(0.080, 0.002, 0.0), Vector3(0.107, -0.014, 0.0), Vector3(0.105, -0.018, 0.0), Vector3(0.076, -0.005, 0.0), Vector3(0.050, 0.002, 0.0)], oil, Vector3.ZERO, Vector3.ZERO, 22)
	for k in 6:
		var a := k * TAU / 6.0 + 0.5
		Build.rope(hat, [Vector3(0.0, 0.063, 0.0), Vector3(sin(a) * 0.036, 0.056, cos(a) * 0.036), Vector3(sin(a) * 0.060, 0.018, cos(a) * 0.060)], [0.0035, 0.0035, 0.0035], Mat.pair(Pal.CREAM), 5, 3)


## Flour on the nose, the cheek and the brow.
static func _flour(head: Node3D) -> void:
	for spot: Array in [[Vector3(0.018, 0.070, -0.072), 0.022, 0.8], [Vector3(-0.012, 0.078, -0.058), 0.016, 0.9], [Vector3(-0.088, -0.026, -0.056), 0.020, 0.0], [Vector3(-0.094, -0.010, -0.044), 0.013, 0.1], [Vector3(0.030, 0.092, 0.002), 0.020, 1.4]]:
		var at: Vector3 = spot[0]
		var way := Vector3(at.x, at.y, at.z).normalized()
		var one := Build.sphere(head, spot[1], Mat.pair(Pal.WHITE), at, Vector3.ONE, 9)
		one.basis = Basis(Quaternion(Vector3.UP, way)) * Basis.from_scale(Vector3(1.0, 0.30, 0.8))


# ------------------------------------------------------------ round the body

## The skin of this build in small boxes, to find quickly what moves it at a place.
static func _boxes(cat: Node3D) -> Dictionary:
	if cat._made.has("boxes"):
		return cat._made["boxes"]
	var arrays: Array = (cat._made["mesh"] as Mesh).surface_get_arrays(0)
	var skin: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var all := {}
	for i in skin.size():
		var key := Vector3i((skin[i] / 0.03).floor())
		if not all.has(key):
			all[key] = PackedInt32Array()
		all[key].append(i)
	cat._made["boxes"] = {"all": all, "skin": skin, "bones": arrays[Mesh.ARRAY_BONES], "weights": arrays[Mesh.ARRAY_WEIGHTS], "each": arrays[Mesh.ARRAY_BONES].size() / skin.size()}
	return cat._made["boxes"]


## What moves the fur at this place: [four bones, how much each]. The legs do not pull at clothes.
static func _by(cat: Node3D, at: Vector3) -> Array:
	var b := _boxes(cat)
	var middle := Vector3i((at / 0.03).floor())
	var sum := {}
	for wide in [1, 2, 3]:
		for x in range(-wide, wide + 1):
			for y in range(-wide, wide + 1):
				for z in range(-wide, wide + 1):
					for i in b["all"].get(middle + Vector3i(x, y, z), PackedInt32Array()):
						var much := exp(-(b["skin"][i] as Vector3).distance_squared_to(at) / 0.0005)
						for w in b["each"]:
							var part: float = b["weights"][i * b["each"] + w] * much
							var bone: int = b["bones"][i * b["each"] + w]
							if part > 0.0 and bone <= Bone.CHEST:
								sum[bone] = float(sum.get(bone, 0.0)) + part
		if not sum.is_empty():
			break
	if sum.is_empty():
		sum[Bone.WAIST] = 1.0
	var order := sum.keys()
	order.sort_custom(func(p: int, q: int) -> bool: return sum[p] > sum[q])
	var whole := 0.0
	for w in mini(4, order.size()):
		whole += sum[order[w]]
	var ids := []
	var parts := []
	for w in 4:
		ids.append(order[w] if w < order.size() else 0)
		parts.append(float(sum[order[w]]) / whole if w < order.size() else 0.0)
	return [ids, parts]


## The line inside the body from hip to breast, at this z.
static func _axis(cat: Node3D, z: float) -> Vector3:
	var j: Array = cat._made["joints"]
	return Vector3(0.0, lerpf(j[Bone.WAIST].y, j[Bone.CHEST].y, 0.5) - 0.006, z)


## A place on the fur of the trunk (without the legs): `a` is 0 under the belly, PI on the back, + to the right.
static func _on(cat: Node3D, z: float, a: float, off := 0.0) -> Vector3:
	if not cat._made.has("trunk"):
		# Only the parts that lie along the middle of the cat: no leg gets in the way of a cloth.
		var trunk: Array[Shape.Lump] = []
		for lump: Shape.Lump in cat._made["clay"]:
			if absf(lump.at.x) < 0.004:
				trunk.append(lump)
		cat._made["trunk"] = trunk
	var way := Vector3(sin(a), -cos(a), 0.0)
	return Shape._reach(cat._made["trunk"], _axis(cat, z), way, 0.06) + way * off


## A cloth through rows of points, seen from both sides; it goes where the fur goes.
static func _sheet(cat: Node3D, body: Node3D, rows: Array, color: Array, thick := 0.004, closed := false) -> void:
	var wide: int = rows[0].size()
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var corners := PackedInt32Array()
	var each := []
	for face in 2:
		for r in rows.size():
			for c in wide:
				var at: Vector3 = rows[r][c]
				var along: Vector3 = rows[r][(c + 1) % wide if closed else mini(c + 1, wide - 1)] - rows[r][posmod(c - 1, wide) if closed else maxi(c - 1, 0)]
				var down: Vector3 = rows[mini(r + 1, rows.size() - 1)][c] - rows[maxi(r - 1, 0)][c]
				var out := along.cross(down).normalized()
				if out.dot(at - _axis(cat, at.z)) < 0.0:
					out = -out
				points.append(at + out * (thick if face == 0 else 0.0))
				normals.append(out if face == 0 else -out)
				each.append(_by(cat, at) if face == 0 else each[r * wide + c])
	var first := rows.size() * wide
	var flip: bool = _faces_in(cat, rows)
	for r in rows.size() - 1:
		for c in wide if closed else wide - 1:
			var p: int = r * wide + c
			var q: int = r * wide + (c + 1) % wide
			var face := [p, q, p + wide, q, q + wide, p + wide]
			if flip:
				face.reverse()
			corners.append_array(face)
			face.reverse()
			for i: int in face:
				corners.append(i + first)
	# The edges, so that it is a cloth and not a skin.
	var edge: Array = []
	if closed:
		for c in wide:
			edge.append([c, (c + 1) % wide])
			edge.append([(rows.size() - 1) * wide + (c + 1) % wide, (rows.size() - 1) * wide + c])
	else:
		for c in wide - 1:
			edge.append([c, c + 1])
			edge.append([(rows.size() - 1) * wide + c + 1, (rows.size() - 1) * wide + c])
		for r in rows.size() - 1:
			edge.append([(r + 1) * wide, r * wide])
			edge.append([(r + 1) * wide - 1, (r + 2) * wide - 1])
	for one: Array in edge:
		var side := [one[0], one[0] + first, one[1], one[1], one[0] + first, one[1] + first]
		if flip:
			side.reverse()
		corners.append_array(side)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = corners
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var cloth := MeshInstance3D.new()
	cloth.mesh = mesh
	cloth.material_override = Mat.pair(color)
	cloth.set_meta("each", each)
	body.add_child(cloth)


## Triangles are seen from the side where they go round with the clock.
static func _faces_in(cat: Node3D, rows: Array) -> bool:
	var a: Vector3 = rows[0][0]
	var b: Vector3 = rows[0][1]
	var c: Vector3 = rows[1][0]
	return (c - a).cross(b - a).dot(a - _axis(cat, a.z)) < 0.0


## A band round the body between two places, `off` from the fur.
static func _girdle(cat: Node3D, body: Node3D, z: float, wide: float, thick: float, color: Array, off := 0.001) -> void:
	var rows := []
	for r in 3:
		var row := []
		for c in 22:
			row.append(_on(cat, z + (r - 1) * wide * 0.5, c * TAU / 22.0, off + (0.0018 if r == 1 else 0.0)))
		rows.append(row)
	_sheet(cat, body, rows, color, thick, true)


## Something stiff on the fur at this place: the node to build it under. Its y is away from the body, its z is
## toward the tail; it goes with the fur.
static func _pin(cat: Node3D, body: Node3D, z: float, a: float, off := 0.0) -> Node3D:
	var at := _on(cat, z, a, off)
	var pin := Node3D.new()
	var up := (at - _axis(cat, z)).normalized()
	pin.transform = Transform3D(Basis(up.cross(Vector3.BACK).normalized(), up, Vector3.BACK), at)
	pin.set_meta("by", _by(cat, _on(cat, z, a)))
	body.add_child(pin)
	return pin


static func _along(cat: Node3D, s: float) -> float:
	# 0 is just behind the fore legs, 1 just before the hind legs.
	var j: Array = cat._made["joints"]
	return lerpf(j[Bone.ARM_L].z + 0.050, j[Bone.HIPS].z - 0.020, s)


## An apron with a bib and a pocket, tied behind with a bow.
static func _apron(cat: Node3D, body: Node3D, color: Array) -> void:
	var j: Array = cat._made["joints"]
	var chest: float = j[Bone.ARM_L].z
	var rows := []
	for r in 12:
		var s := r / 11.0
		var z := lerpf(chest - 0.030, _along(cat, 0.98), s)
		var half := lerpf(lerpf(0.40, 0.52, s / 0.42), lerpf(1.18, 1.36, (s - 0.42) / 0.58), smoothstep(0.34, 0.48, s))
		var row := []
		for c in 11:
			var u := c / 5.0 - 1.0
			row.append(_on(cat, z + 0.008 * (1.0 - u * u) * float(r == 11), half * u, 0.0065 + 0.012 * smoothstep(0.5, 1.0, s) * (1.0 + 0.35 * sin(u * 9.0))))
		rows.append(row)
	_sheet(cat, body, rows, color)
	var trim: Array = Pal.RED if color == Pal.WHITE else Pal.WHITE
	_girdle(cat, body, _along(cat, 0.10), 0.013, 0.006, trim, 0.004)
	var hem := []
	for r in 2:
		var row := []
		for c in 11:
			row.append((rows[11 - r][c] as Vector3).lerp(rows[10][c], 0.12) + ((rows[11][c] as Vector3) - _axis(cat, (rows[11][c] as Vector3).z)).normalized() * 0.0035)
		hem.append(row)
	_sheet(cat, body, hem, trim, 0.002)
	# A pocket with a pair of whiskers of thread.
	var pocket := []
	for r in 4:
		var row := []
		for c in 5:
			row.append(_on(cat, _along(cat, lerpf(0.46, 0.74, r / 3.0)), lerpf(-0.42, 0.42, c / 4.0), 0.0115 + 0.012 * smoothstep(0.5, 1.0, lerpf(0.70, 0.86, r / 3.0))))
		pocket.append(row)
	_sheet(cat, body, pocket, trim, 0.0025)
	var bow := _pin(cat, body, _along(cat, 0.10), PI, 0.010)
	for side: float in [-1.0, 1.0]:
		Build.sphere(bow, 0.019, Mat.pair(trim), Vector3(0.021 * side, 0.002, 0.0), Vector3(1.1, 0.42, 0.75), 9)
		Build.rope(bow, [Vector3(0.0, 0.002, 0.0), Vector3(0.012 * side, 0.004, 0.022), Vector3(0.020 * side, 0.002, 0.046)], [0.005, 0.007, 0.008], Mat.pair(trim), 6, 2, 0.35)
	Build.sphere(bow, 0.0085, Mat.pair(trim), Vector3(0.0, 0.004, 0.0), Vector3.ONE, 7)


## A belt with a hammer, a brush and a pouch.
static func _belt(cat: Node3D, body: Node3D) -> void:
	var z := _along(cat, 0.42)
	_girdle(cat, body, z, 0.020, 0.005, LEATHER, 0.002)
	var buckle := _pin(cat, body, z, 0.0, 0.009)
	Build.box(buckle, Vector3(0.026, 0.006, 0.024), Mat.pair(BRASS))
	var pouch := _pin(cat, body, z, 1.15, 0.016)
	Build.sphere(pouch, 0.022, Mat.pair(LEATHER), Vector3(0.0, 0.0, 0.012), Vector3(1.05, 0.65, 1.15), 10)
	Build.sphere(pouch, 0.0055, Mat.pair(BRASS), Vector3(0.0, 0.014, 0.010), Vector3.ONE, 6)
	var tool := _pin(cat, body, z, -1.15, 0.013)
	Build.cylinder(tool, 0.0052, 0.0062, 0.070, Mat.pair([Color("d9a566"), Color("a9743f")]), Vector3(0.0, 0.004, 0.018), Vector3(90.0, 0.0, 0.0), 8)
	Build.box(tool, Vector3(0.038, 0.015, 0.015), Mat.pair([Color("a9acb8"), Color("757a8c")]), Vector3(0.0, 0.005, -0.018))


## A pack on the back with a rolled blanket on top; the straps go round under the arms.
static func _backpack(cat: Node3D, body: Node3D, color: Array) -> void:
	var size: float = lerpf(1.0, float(cat._made["numbers"]["long"]), 0.7)
	var z := _along(cat, 0.0)
	_girdle(cat, body, z + 0.002, 0.012, 0.004, LEATHER, 0.002)
	var pack := _pin(cat, body, z + 0.012, PI, 0.0)
	pack.scale = Vector3.ONE * size
	var cloth := Mat.pair(color)
	Build.sphere(pack, 0.050, cloth, Vector3(0.0, 0.030, 0.006), Vector3(1.02, 0.80, 1.12), 14)
	Build.sphere(pack, 0.030, cloth, Vector3(0.0, 0.058, 0.014), Vector3(1.0, 0.65, 1.0), 10)
	Build.box(pack, Vector3(0.012, 0.004, 0.060), Mat.pair(LEATHER), Vector3(0.0, 0.071, 0.000), Vector3(-12.0, 0.0, 0.0))
	Build.sphere(pack, 0.0065, Mat.pair(BRASS), Vector3(0.0, 0.076, 0.022), Vector3.ONE, 7)
	Build.cylinder(pack, 0.0205, 0.0205, 0.104, Mat.pair(Pal.CREAM), Vector3(0.0, 0.034, -0.062), Vector3(0.0, 0.0, 90.0), 12)
	for side: float in [-1.0, 1.0]:
		Build.cylinder(pack, 0.0215, 0.0215, 0.010, Mat.pair(LEATHER), Vector3(0.028 * side, 0.034, -0.062), Vector3(0.0, 0.0, 90.0), 12)


## A bag at the side, for letters or papers, on a strap round the breast.
static func _satchel(cat: Node3D, body: Node3D, color: Array) -> void:
	var z := _along(cat, 0.05)
	_girdle(cat, body, z, 0.012, 0.004, color, 0.002)
	var bag := _pin(cat, body, z + 0.022, 1.45, 0.012)
	Build.box(bag, Vector3(0.062, 0.026, 0.074), Mat.pair(color), Vector3(0.0, 0.002, 0.0))
	Build.box(bag, Vector3(0.066, 0.008, 0.050), Mat.pair(color), Vector3(0.0, 0.016, -0.014), Vector3(5.0, 0.0, 0.0))
	Build.sphere(bag, 0.0065, Mat.pair(BRASS), Vector3(0.0, 0.021, 0.010), Vector3.ONE, 7)
	for k in 2:
		Build.box(bag, Vector3(0.050 - 0.010 * k, 0.006, 0.030), Mat.pair(Pal.WHITE), Vector3(0.006 * k - 0.002, -0.005 + 0.010 * k, -0.034 - 0.006 * k), Vector3(0.0, 8.0 * k - 5.0, 0.0))


## A swimming ring round the tummy, red and white.
static func _ring(cat: Node3D, body: Node3D, color: Array) -> void:
	var z := _along(cat, 0.48)
	const AROUND := 24
	for part in 2:
		# Two times three pieces, so that it has two colours.
		for piece in 3:
			var rows := []
			for r in 7:
				var b := r * TAU / 6.0
				var row := []
				for c in 5:
					var a := (piece * 8 + part * 4 + c) * TAU / AROUND
					row.append(_on(cat, z, a, 0.021 - 0.027 * cos(b)) + Vector3(0.0, 0.0, 0.027 * sin(b)))
				rows.append(row)
			_tube(cat, body, rows, color if part == 0 else Pal.WHITE, z)


static func _tube(cat: Node3D, body: Node3D, rows: Array, color: Array, z: float) -> void:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var corners := PackedInt32Array()
	var each := []
	var wide: int = rows[0].size()
	for c in wide:
		var middle := Vector3.ZERO
		for r in 6:
			middle += rows[r][c] / 6.0
		var by := _by(cat, _on(cat, z, atan2(middle.x, -(middle.y - _axis(cat, z).y))))
		for r in 7:
			points.append(rows[r][c])
			normals.append(((rows[r][c] as Vector3) - middle).normalized())
			each.append(by)
	for c in wide - 1:
		for r in 6:
			var p := c * 7 + r
			corners.append_array([p, p + 7, p + 1, p + 1, p + 7, p + 8])
	var a := points[corners[0]]
	if (points[corners[2]] - a).cross(points[corners[1]] - a).dot(normals[0]) < 0.0:
		corners.reverse()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = corners
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var shape := MeshInstance3D.new()
	shape.mesh = mesh
	shape.material_override = Mat.pair(color)
	shape.set_meta("each", each)
	body.add_child(shape)
