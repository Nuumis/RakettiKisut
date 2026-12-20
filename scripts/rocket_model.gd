extends RefCounted
## The rocket, as it looks: a round-bellied red hull with golden rings, a big
## porthole, three swept fins with a pod at the tip of each, and a star on its nose.
##
## Three parts are missing from it when the story begins (rocket.gd shows and
## hides them): engine(), window() and stone(). Each fits into a place of its
## own on the shell(), and holes() are what shows there meanwhile. Until it is
## fixed it also wears what wear_and_tear() makes: planks, a patch and ivy.
##
## It stands on its pods with its nose along +Y and its window toward -Z.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const FLAME := preload("res://shaders/flame.gdshader")

## The outline of the hull: [how high, how wide from its middle].
const HULL := [[4.62, 0.0], [4.56, 0.07], [4.4, 0.18], [4.15, 0.33], [3.8, 0.5], [3.5, 0.62], [3.2, 0.725], [2.9, 0.805], [2.6, 0.86],
		[2.3, 0.89], [2.0, 0.895], [1.7, 0.875], [1.4, 0.83], [1.15, 0.775], [0.9, 0.7], [0.7, 0.62], [0.52, 0.52]]
const WINDOW_AT := Vector3(0.0, 2.42, -0.86)
const STONE_AT := Vector3(0.0, 1.56, -0.85)
## Where the pods stand, and the round it all: how far out from the middle.
const POD_OUT := 1.42

const GOLD := [Color("f2c04a"), Color("c48a2c")]
const GLASS := [Color("8fd8f0"), Color("5aa8c0")]
const IRON := [Color("6e5a50"), Color("4a3830")]
const STONE := Color("8ff0ff")
const STAR_LIT := Color("ffd95c")


## The whole rocket with all its parts in place, melted into a few shapes:
## only to look at.
static func whole() -> Node3D:
	var r := shell()
	for part: Node3D in [engine(), window(), stone(), star(true)]:
		r.add_child(part)
	Build.melt(r)
	return r


## How wide the hull is `high` metres up.
static func wide(high: float) -> float:
	for i in HULL.size() - 1:
		if high <= HULL[i][0] and high >= HULL[i + 1][0]:
			return lerpf(HULL[i + 1][1], HULL[i][1], inverse_lerp(HULL[i + 1][0], HULL[i][0], high))
	return 0.0


## A piece of the hull from `top` down to `low`, `thick` metres outside it.
static func _band(r: Node3D, top: float, low: float, colors: Array, thick := 0.0) -> void:
	var rows := []
	if thick > 0.0:
		rows.append(Vector3(wide(top) - 0.03, top + thick * 0.6, 0.0))
	rows.append(Vector3(wide(top) + thick, top, 0.0))
	for step: Array in HULL:
		if step[0] < top - 0.02 and step[0] > low + 0.02:
			rows.append(Vector3(step[1] + thick, step[0], 0.0))
	rows.append(Vector3(wide(low) + thick, low, 0.0))
	if thick > 0.0:
		rows.append(Vector3(wide(low) - 0.03, low - thick * 0.6, 0.0))
	Build.lathe(r, rows, Mat.pair(colors), Vector3.ZERO, Vector3.ZERO, 28)


## A joint on the skin of the hull, `turn` degrees round from the back and `high`
## metres up, whose +Z points straight out of it.
static func _on_hull(r: Node3D, turn: float, high: float, out := 0.0) -> Node3D:
	var slope := rad_to_deg(atan2(wide(high + 0.08) - wide(high - 0.08), 0.16))
	var round_it := Build.pivot(r, Vector3(0.0, high, 0.0), Vector3(0.0, turn, 0.0))
	return Build.pivot(round_it, Vector3(0.0, 0.0, wide(high) + out), Vector3(slope, 0.0, 0.0))


static func shell() -> Node3D:
	var r := Node3D.new()
	var gold := Mat.pair(GOLD)
	var cream := Mat.pair(Pal.CREAM)
	var red := Mat.pair(Pal.RED)
	var green := Mat.pair(Pal.LEAF)
	# The hull, from the nose down. Mostly red: pale alone would vanish against the pale sky.
	_band(r, 4.62, 3.56, Pal.RED)
	_band(r, 3.6, 3.5, GOLD, 0.04)
	_band(r, 3.5, 3.16, Pal.CREAM)
	_band(r, 3.2, 3.12, GOLD, 0.035)
	_band(r, 3.14, 1.2, Pal.RED)
	_band(r, 1.24, 1.14, GOLD, 0.04)
	_band(r, 1.16, 0.84, Pal.CREAM)
	_band(r, 0.86, 0.52, Pal.LEAF, 0.02)
	_band(r, 0.6, 0.52, GOLD, 0.05)
	# A row of red points on the upper pale band, and of round rivets on the lower.
	for k in 14:
		var tooth := _on_hull(r, k * 360.0 / 14.0, 3.36, 0.008)
		Build.plate(tooth, [Vector2(-0.13, 0.17), Vector2(0.13, 0.17), Vector2(0.0, -0.1)], 0.03, red, Vector3.ZERO, Vector3.ZERO, 0.008)
	for k in 18:
		Build.sphere(_on_hull(r, k * 20.0 + 10.0, 1.0), 0.035, gold, Vector3.ZERO, Vector3(1.0, 1.0, 0.6), 8)
	# Seams down the red hull, and stars painted on the nose.
	for turn: float in [36.0, 84.0, 276.0, 324.0]:
		var seam := []
		for k in 8:
			var high := lerpf(3.08, 1.28, k / 7.0)
			seam.append(Vector3(sin(deg_to_rad(turn)), 0.0, cos(deg_to_rad(turn))) * (wide(high) + 0.002) + Vector3(0.0, high, 0.0))
		Build.rope(r, seam, [0.011, 0.011, 0.011, 0.011, 0.011, 0.011, 0.011, 0.011], Mat.cel(Color("b32434"), Color("851828")), 5, 2)
	for at: Array in [[180.0, 3.86, 0.13], [250.0, 3.98, 0.09], [300.0, 3.8, 0.12], [20.0, 3.95, 0.11], [75.0, 3.82, 0.1], [125.0, 4.04, 0.08]]:
		Build.plate(_on_hull(r, at[0], at[1], 0.01), Build.star(5, at[2], at[2] * 0.45), 0.04, cream, Vector3.ZERO, Vector3(0.0, 0.0, at[0]), 0.01)

	# The nose: a golden cap, and a star on a stalk.
	Build.lathe(r, [Vector3(0.0, 4.72, 0.0), Vector3(0.05, 4.7, 0.0), Vector3(0.085, 4.62, 0.0), Vector3(0.15, 4.5, 0.0), Vector3(0.175, 4.45, 0.0), Vector3(0.12, 4.43, 0.0)],
			gold, Vector3.ZERO, Vector3.ZERO, 16)
	Build.cylinder(r, 0.018, 0.026, 0.3, Mat.pair(IRON), Vector3(0.0, 4.8, 0.0), Vector3.ZERO, 8)

	_porthole(r)
	# A golden sun of a setting for the magic stone.
	Build.plate(r, Build.star(8, 0.31, 0.2), 0.12, gold, STONE_AT + Vector3(0.0, 0.0, -0.02), Vector3(-4.0, 0.0, 0.0), 0.03)
	Build.torus(r, 0.14, 0.21, cream, STONE_AT + Vector3(0.0, 0.0, -0.09), Vector3(86.0, 0.0, 0.0))
	# A small warm window on each side, and a paw on the back.
	for turn: float in [98.0, 262.0]:
		var side := _on_hull(r, turn, 2.5)
		Build.cylinder(side, 0.22, 0.25, 0.1, gold, Vector3(0.0, 0.0, 0.0), Vector3(90.0, 0.0, 0.0), 18)
		Build.sphere(side, 0.17, Mat.glow(Color("ffdf86")), Vector3(0.0, 0.0, 0.03), Vector3(1.0, 1.0, 0.35), 14)
		Build.box(side, Vector3(0.36, 0.032, 0.04), gold, Vector3(0.0, 0.0, 0.085))
		Build.box(side, Vector3(0.032, 0.36, 0.04), gold, Vector3(0.0, 0.0, 0.085))
	var badge := _on_hull(r, 0.0, 2.55)
	Build.cylinder(badge, 0.34, 0.36, 0.1, cream, Vector3.ZERO, Vector3(90.0, 0.0, 0.0), 24)
	Build.sphere(badge, 0.13, red, Vector3(0.0, -0.06, 0.05), Vector3(1.15, 0.9, 0.25), 14)
	for k in 4:
		var a := deg_to_rad(150.0 - k * 40.0)
		Build.sphere(badge, 0.058, red, Vector3(cos(a) * 0.2, sin(a) * 0.17 + 0.03, 0.05), Vector3(0.85, 1.15, 0.4), 10)

	for k in 3:
		_fin(Build.pivot(r, Vector3.ZERO, Vector3(0.0, k * 120.0, 0.0)), green, gold)
	Build.melt(r)
	_solid(r)
	return r


## The star on its nose. It shines once the rocket has its magic back.
static func star(lit: bool) -> Node3D:
	var s := Node3D.new()
	for turn: float in [0.0, 90.0]:
		Build.plate(s, Build.star(5, 0.21, 0.095), 0.08, Mat.glow(STAR_LIT) if lit else Mat.pair(Pal.GREY), Vector3(0.0, 5.02, 0.0), Vector3(0.0, turn, 0.0), 0.03)
	Build.bake(s)
	return s


## The frame of the big window. Its glass is a part of its own, window().
static func _porthole(r: Node3D) -> void:
	var frame := Build.pivot(r, WINDOW_AT)
	Build.cylinder(frame, 0.46, 0.5, 0.34, Mat.pair(Pal.CREAM), Vector3(0.0, 0.0, 0.08), Vector3(-90.0, 0.0, 0.0), 26)
	Build.torus(frame, 0.33, 0.47, Mat.pair(GOLD), Vector3(0.0, 0.0, -0.09), Vector3(90.0, 0.0, 0.0), Vector3(1.0, 1.0, 1.0))
	for k in 8:
		var a := deg_to_rad(k * 45.0 + 22.5)
		Build.sphere(frame, 0.032, Mat.pair(Pal.WOOD), Vector3(cos(a) * 0.4, sin(a) * 0.4, -0.155), Vector3(1.0, 1.0, 0.6), 8)
	# A little roof over it, like an eyelid.
	var lid := []
	var thick := []
	for k in 9:
		var a := deg_to_rad(lerpf(20.0, 160.0, k / 8.0))
		lid.append(Vector3(cos(a) * 0.49, sin(a) * 0.49, -0.06 - 0.09 * sin(a)))
		thick.append(0.025 + 0.04 * sin(a))
	Build.rope(frame, lid, thick, Mat.pair(Pal.RED), 8, 2)


## A fin that sweeps out and down along +Z, with a pod at its tip to stand on.
static func _fin(arm: Node3D, green: Material, gold: Material) -> void:
	# The outline of the blade as (out from the middle, up).
	var blade := [Vector2(0.78, 2.02), Vector2(0.93, 1.94), Vector2(1.09, 1.79), Vector2(1.24, 1.57), Vector2(1.36, 1.3), Vector2(1.44, 1.0),
			Vector2(1.44, 0.36), Vector2(1.28, 0.4), Vector2(1.08, 0.5), Vector2(0.88, 0.66), Vector2(0.66, 0.86), Vector2(0.7, 1.3)]
	# (A plate lies in X and Y; here its X is turned to point along +Z.)
	Build.plate(arm, blade, 0.15, green, Vector3.ZERO, Vector3(0.0, -90.0, 0.0), 0.045)
	var edge := []
	for k in 6:
		var at: Vector2 = blade[k]
		edge.append(Vector3(0.0, at.y, at.x + 0.005))
	Build.rope(arm, edge, [0.02, 0.05, 0.055, 0.055, 0.055, 0.05], gold, 8, 3)
	# Two pale stripes across the blade, on both sides.
	for side: float in [-1.0, 1.0]:
		for k in 2:
			var low := Vector3(0.071 * side, 0.74 + k * 0.23, 0.82 + k * 0.02)
			Build.rope(arm, [low, low + Vector3(0.0, 0.0, 0.2), low + Vector3(0.0, 0.05, 0.43 - 0.03 * k)], [0.026, 0.032, 0.022], Mat.pair(Pal.CREAM), 6, 2, 1.0)
	# The pod: a golden nose, a red belly, a pale ring and a dark nozzle.
	var pod := Build.pivot(arm, Vector3(0.0, 0.0, POD_OUT))
	Build.lathe(pod, [Vector3(0.0, 1.46, 0.0), Vector3(0.04, 1.43, 0.0), Vector3(0.1, 1.3, 0.0), Vector3(0.145, 1.16, 0.0), Vector3(0.15, 1.12, 0.0)], gold, Vector3.ZERO, Vector3.ZERO, 16)
	Build.lathe(pod, [Vector3(0.15, 1.12, 0.0), Vector3(0.185, 0.95, 0.0), Vector3(0.205, 0.72, 0.0), Vector3(0.195, 0.48, 0.0), Vector3(0.16, 0.3, 0.0)], Mat.pair(Pal.RED), Vector3.ZERO, Vector3.ZERO, 16)
	Build.lathe(pod, [Vector3(0.18, 0.64, 0.0), Vector3(0.22, 0.62, 0.0), Vector3(0.22, 0.54, 0.0), Vector3(0.18, 0.52, 0.0)], Mat.pair(Pal.CREAM), Vector3.ZERO, Vector3.ZERO, 16)
	Build.lathe(pod, [Vector3(0.13, 0.32, 0.0), Vector3(0.145, 0.24, 0.0), Vector3(0.185, 0.12, 0.0), Vector3(0.215, 0.0, 0.0), Vector3(0.18, 0.0, 0.0), Vector3(0.12, 0.12, 0.0)],
			Mat.pair(IRON), Vector3.ZERO, Vector3.ZERO, 16)
	Build.lathe(pod, [Vector3(0.2, 0.05, 0.0), Vector3(0.235, 0.04, 0.0), Vector3(0.235, 0.0, 0.0), Vector3(0.2, 0.0, 0.0)], gold, Vector3.ZERO, Vector3.ZERO, 16)
	Build.sphere(pod, 0.12, Mat.glow(Color("ffb050")), Vector3(0.0, 0.08, 0.0), Vector3(1.0, 0.4, 1.0), 10)


static func _solid(r: Node3D) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 1.0
	cylinder.height = 4.2
	shape.shape = cylinder
	shape.position = Vector3(0.0, 1.8, 0.0)
	body.add_child(shape)
	r.add_child(body)


# ------------------------------------------------------------ the parts that are missing at first

## The big bell under the hull, with a golden rim and fire inside.
static func engine() -> Node3D:
	var e := Node3D.new()
	var iron := Mat.pair(IRON)
	Build.lathe(e, [Vector3(0.3, 0.56, 0.0), Vector3(0.36, 0.5, 0.0), Vector3(0.34, 0.44, 0.0), Vector3(0.38, 0.36, 0.0), Vector3(0.46, 0.22, 0.0), Vector3(0.58, 0.04, 0.0),
			Vector3(0.53, 0.04, 0.0), Vector3(0.4, 0.22, 0.0), Vector3(0.2, 0.34, 0.0)], iron, Vector3.ZERO, Vector3.ZERO, 24)
	for ring: Array in [[0.37, 0.4], [0.47, 0.24], [0.595, 0.05]]:
		Build.torus(e, ring[0] - 0.035, ring[0] + 0.025, Mat.pair(GOLD), Vector3(0.0, ring[1], 0.0))
	for k in 12:
		var a := k * TAU / 12.0
		var out := Vector3(sin(a), 0.0, cos(a))
		Build.rope(e, [out * 0.39 + Vector3(0.0, 0.37, 0.0), out * 0.47 + Vector3(0.0, 0.23, 0.0), out * 0.58 + Vector3(0.0, 0.06, 0.0)], [0.014, 0.018, 0.018], Mat.pair(Pal.RED), 5, 2)
	Build.sphere(e, 0.34, Mat.glow(Color("ffb050")), Vector3(0.0, 0.2, 0.0), Vector3(1.0, 0.35, 1.0), 14)
	Build.sphere(e, 0.2, Mat.glow(Color("fff0a8")), Vector3(0.0, 0.12, 0.0), Vector3(1.0, 0.35, 1.0), 12)
	Build.bake(e)
	return e


## The glass of the big window: a round lens with the sky shining in it.
static func window() -> Node3D:
	var w := Build.pivot(Node3D.new(), WINDOW_AT + Vector3(0.0, 0.0, -0.1))
	w.get_parent().remove_child(w)
	Build.sphere(w, 0.345, Mat.pair(GLASS), Vector3.ZERO, Vector3(1.0, 1.0, 0.36), 24)
	var shine := Mat.glow(Color("f2fdff"))
	var arc := []
	for k in 6:
		var a := deg_to_rad(lerpf(105.0, 165.0, k / 5.0))
		arc.append(Vector3(cos(a) * -0.235, sin(a) * 0.235, -0.092))
	Build.rope(w, arc, [0.0, 0.022, 0.03, 0.03, 0.022, 0.0], shine, 6, 2)
	Build.sphere(w, 0.028, shine, Vector3(0.17, -0.14, -0.082), Vector3(1.0, 1.0, 0.5), 8)
	Build.bake(w)
	return w


## The magic stone: a cut crystal that shines.
static func stone() -> Node3D:
	var s := Node3D.new()
	s.position = STONE_AT + Vector3(0.0, 0.0, -0.1)
	var glow := Mat.glow(STONE)
	Build.cylinder(s, 0.16, 0.105, 0.07, glow, Vector3(0.0, 0.0, 0.0), Vector3(90.0, 0.0, 0.0), 6)
	Build.cylinder(s, 0.1, 0.16, 0.09, Mat.cel(Color("c8faff"), Color("6cdcf4")), Vector3(0.0, 0.0, -0.075), Vector3(-90.0, 0.0, 0.0), 6)
	Build.cylinder(s, 0.1, 0.1, 0.012, Mat.glow(Color("f4ffff")), Vector3(0.0, 0.0, -0.122), Vector3(90.0, 0.0, 0.0), 6)
	Build.bake(s)
	return s


## What shows where the engine, the window and the stone belong: [engine, window, stone].
static func holes() -> Array[Node3D]:
	var dark := Mat.cel(Color("33201a"), Color("261711"))
	var list: Array[Node3D] = []
	var below := Node3D.new()
	Build.cylinder(below, 0.5, 0.46, 0.06, dark, Vector3(0.0, 0.5, 0.0), Vector3.ZERO, 18)
	# Loose wires hang out where the engine was.
	for wire: Array in [[Vector3(0.16, 0.5, -0.2), 0.12, Pal.YELLOW], [Vector3(-0.2, 0.5, -0.1), -0.1, Pal.RED], [Vector3(0.02, 0.5, 0.18), 0.08, Pal.DENIM]]:
		var top: Vector3 = wire[0]
		var aside: float = wire[1]
		Build.rope(below, [top, top + Vector3(aside, -0.13, -0.05), top + Vector3(aside * 0.2, -0.25, 0.03), top + Vector3(aside * 1.5, -0.36, -0.04)], [0.02, 0.02, 0.02, 0.026], Mat.pair(wire[2]), 6, 4)
	list.append(below)
	var empty := Node3D.new()
	empty.position = WINDOW_AT
	Build.cylinder(empty, 0.36, 0.36, 0.04, dark, Vector3(0.0, 0.0, -0.1), Vector3(90.0, 0.0, 0.0), 22)
	# What is left of the old glass.
	for k in 3:
		var bit := Build.pivot(empty, Vector3(0.0, 0.0, -0.125), Vector3(0.0, 0.0, [200.0, 255.0, 20.0][k]))
		Build.plate(bit, [Vector2(-0.11, 0.36), Vector2(0.1, 0.36), Vector2([0.03, -0.05, 0.0][k], [0.19, 0.22, 0.24][k])], 0.02, Mat.pair(GLASS), Vector3.ZERO, Vector3.ZERO, 0.004)
	list.append(empty)
	var bare := Node3D.new()
	bare.position = STONE_AT
	Build.cylinder(bare, 0.15, 0.15, 0.04, dark, Vector3(0.0, 0.0, -0.1), Vector3(90.0, 0.0, 0.0), 6)
	list.append(bare)
	for hole in list:
		Build.bake(hole)
	return list


## How old it is before it has been fixed: planks nailed over a crack, a patch
## sewn on, and ivy that has climbed up one of its legs.
static func wear_and_tear() -> Node3D:
	var w := Node3D.new()
	var wood := Mat.pair(Pal.WOOD)
	var nail := Mat.pair(Pal.GREY)
	for plank: Array in [[214.0, 2.02, 12.0, 0.62], [216.0, 1.8, -8.0, 0.7]]:
		var board := _on_hull(w, plank[0], plank[1], 0.035)
		board.rotation_degrees.z = plank[2]
		Build.box(board, Vector3(plank[3], 0.15, 0.05), wood)
		for side: float in [-1.0, 1.0]:
			Build.sphere(board, 0.022, nail, Vector3(plank[3] * 0.42 * side, 0.02, 0.028), Vector3.ONE, 6)
	var patch := _on_hull(w, 146.0, 3.0, 0.012)
	patch.rotation_degrees.z = 14.0
	Build.box(patch, Vector3(0.34, 0.3, 0.035), Mat.pair(Pal.DENIM))
	for k in 4:
		var a := deg_to_rad(k * 90.0)
		for j in 3:
			var along := Vector2(-sin(a), cos(a)) * (j - 1) * 0.1
			var rim := Vector2(cos(a) * 0.17, sin(a) * 0.15)
			Build.box(patch, Vector3(0.05, 0.014, 0.02), Mat.pair(Pal.CREAM), Vector3(rim.x + along.x, rim.y + along.y, 0.018), Vector3(0.0, 0.0, rad_to_deg(a)))
	# The ivy goes round a pod, along the fin and up the hull.
	var stem := Mat.pair(Pal.PINE)
	var leaf := Mat.pair(Pal.GRASS)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var vine := []
	for k in 9:
		var t := k / 8.0
		vine.append(Vector3(sin(2.094 - 0.15) * POD_OUT, 0.0, cos(2.094 - 0.15) * POD_OUT) + Vector3(sin(t * 11.0) * lerpf(0.235, 0.19, t), t * 1.15, cos(t * 11.0) * lerpf(0.235, 0.19, t)))
	for k in 7:
		var high := lerpf(1.5, 2.95, k / 6.0)
		var turn := deg_to_rad(lerpf(116.0, 78.0, k / 6.0) + 8.0 * sin(k * 2.3))
		vine.append(Vector3(sin(turn), 0.0, cos(turn)) * (wide(high) + 0.03) + Vector3(0.0, high, 0.0))
	var thin := []
	for k in vine.size():
		thin.append(lerpf(0.03, 0.012, k / float(vine.size() - 1)))
	Build.rope(w, vine, thin, stem, 6, 4)
	for k in 46:
		var t := rng.randf() * (vine.size() - 1.001)
		var at: Vector3 = (vine[int(t)] as Vector3).lerp(vine[int(t) + 1], t - int(t))
		var out := Vector3(at.x, 0.0, at.z).normalized()
		var one := Build.sphere(w, rng.randf_range(0.07, 0.12), leaf if k % 3 != 0 else stem, at + out * 0.04 + Vector3(rng.randfn(0.0, 0.05), rng.randfn(0.0, 0.05), rng.randfn(0.0, 0.05)),
				Vector3(1.0, 0.75, 0.35), 8)
		one.rotation = Vector3(rng.randf_range(-0.5, 0.5), atan2(out.x, out.z), rng.randf_range(-0.9, 0.9))
	Build.melt(w)
	return w


# ------------------------------------------------------------ its fire

## The flames under the engine and the three pods. They hang down from this
## node, so resizing it along Y makes them longer and shorter.
static func flames() -> Node3D:
	var f := Node3D.new()
	_flame(f, 0.44, 2.6)
	for k in 3:
		var a := k * TAU / 3.0
		_flame(Build.pivot(f, Vector3(sin(a) * POD_OUT, 0.0, cos(a) * POD_OUT)), 0.17, 1.15)
	Build.no_shadows(f)
	return f


## One flame `size` wide and `long` metres long. Every rocket's fire is one material.
static func _flame(f: Node3D, size: float, long: float) -> void:
	Build.lathe(f, [Vector3(size * 0.7, 0.05, 0.0), Vector3(size * 0.95, -long * 0.06, 0.0), Vector3(size, -long * 0.15, 0.0), Vector3(size * 0.9, -long * 0.3, 0.0),
			Vector3(size * 0.66, -long * 0.5, 0.0), Vector3(size * 0.36, -long * 0.73, 0.0), Vector3(size * 0.12, -long * 0.92, 0.0), Vector3(0.0, -long, 0.0)],
			fire(), Vector3.ZERO, Vector3.ZERO, 16)


static var _fire: ShaderMaterial


static func fire() -> ShaderMaterial:
	if _fire == null:
		_fire = ShaderMaterial.new()
		_fire.shader = FLAME
	return _fire
