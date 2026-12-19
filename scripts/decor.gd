extends RefCounted
## Scenery builders: trees, bushes, rocks, lanterns, the rocket and so on.
## Each function returns a new model standing on its own origin with its front
## toward -Z. Nothing here is added to the world; world.gd decides where things go.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")


static func tree(rng: RandomNumberGenerator) -> Node3D:
	var t := Node3D.new()
	var trunk := rng.randf_range(1.5, 2.3)
	var r := rng.randf_range(1.0, 1.4)
	var leaf := Mat.pair(Pal.LEAF)
	var squash := Vector3(1.0, 0.85, 1.0)
	Build.cylinder(t, 0.13, 0.2, trunk + 0.4, Mat.pair(Pal.WOOD), Vector3(0.0, trunk * 0.5, 0.0), Vector3.ZERO, 8)
	Build.sphere(t, r, leaf, Vector3(0.0, trunk + r * 0.55, 0.0), squash, 12)
	Build.sphere(t, r * 0.7, leaf, Vector3(r * 0.55, trunk + r * 0.25, r * 0.2), squash, 10)
	Build.sphere(t, r * 0.62, leaf, Vector3(-r * 0.5, trunk + r * 0.35, -r * 0.3), squash, 10)
	solid_cylinder(t, 0.3, 3.0)
	return t


static func pine(rng: RandomNumberGenerator) -> Node3D:
	var t := Node3D.new()
	var s := rng.randf_range(0.85, 1.25)
	var needles := Mat.pair(Pal.PINE)
	Build.cylinder(t, 0.11, 0.17, 1.3 * s, Mat.pair(Pal.WOOD), Vector3(0.0, 0.5 * s, 0.0), Vector3.ZERO, 8)
	Build.cylinder(t, 0.0, 1.15 * s, 1.5 * s, needles, Vector3(0.0, 1.55 * s, 0.0), Vector3.ZERO, 9)
	Build.cylinder(t, 0.0, 0.9 * s, 1.3 * s, needles, Vector3(0.0, 2.4 * s, 0.0), Vector3.ZERO, 9)
	Build.cylinder(t, 0.0, 0.6 * s, 1.1 * s, needles, Vector3(0.0, 3.2 * s, 0.0), Vector3.ZERO, 9)
	solid_cylinder(t, 0.3, 3.0)
	return t


static func bush(rng: RandomNumberGenerator) -> Node3D:
	var b := Node3D.new()
	var leaf := Mat.pair(Pal.LEAF)
	var r := rng.randf_range(0.4, 0.62)
	Build.sphere(b, r, leaf, Vector3(0.0, r * 0.55, 0.0), Vector3(1.15, 0.8, 1.0), 10)
	Build.sphere(b, r * 0.7, leaf, Vector3(r * 0.75, r * 0.4, r * 0.1), Vector3(1.0, 0.8, 1.0), 8)
	if rng.randf() < 0.5:
		var berry := Mat.pair(Pal.RED)
		for i in 5:
			var a := rng.randf() * TAU
			var up := rng.randf_range(0.35, 0.9)
			Build.sphere(b, 0.055, berry, Vector3(cos(a) * r * 0.85, r * up, sin(a) * r * 0.75), Vector3.ONE, 6)
	return b


static func rock(rng: RandomNumberGenerator) -> Node3D:
	var k := Node3D.new()
	var r := rng.randf_range(0.28, 0.6)
	Build.sphere(k, r, Mat.pair(Pal.ROCK), Vector3(0.0, r * 0.3, 0.0),
			Vector3(rng.randf_range(1.0, 1.4), rng.randf_range(0.55, 0.8), 1.0), 7)
	return k


static func mushroom() -> Node3D:
	var m := Node3D.new()
	var cream := Mat.pair(Pal.CREAM)
	Build.cylinder(m, 0.045, 0.06, 0.18, cream, Vector3(0.0, 0.09, 0.0), Vector3.ZERO, 6)
	Build.sphere(m, 0.15, Mat.pair(Pal.RED), Vector3(0.0, 0.19, 0.0), Vector3(1.0, 0.6, 1.0), 8)
	for i in 4:
		var a := i * TAU / 4.0 + 0.4
		Build.sphere(m, 0.028, cream, Vector3(cos(a) * 0.085, 0.255, sin(a) * 0.085), Vector3(1.0, 0.5, 1.0), 6)
	Build.no_shadows(m)
	return m


static func lantern() -> Node3D:
	var l := Node3D.new()
	var dark := Mat.pair(Pal.DARK)
	Build.cylinder(l, 0.05, 0.07, 2.3, dark, Vector3(0.0, 1.15, 0.0), Vector3.ZERO, 8)
	Build.box(l, Vector3(0.06, 0.06, 0.5), dark, Vector3(0.0, 2.25, -0.22))
	Build.box(l, Vector3(0.26, 0.05, 0.26), dark, Vector3(0.0, 2.12, -0.45))
	Build.box(l, Vector3(0.2, 0.26, 0.2), Mat.glow(Pal.GOLD), Vector3(0.0, 1.97, -0.45))
	Build.box(l, Vector3(0.24, 0.04, 0.24), dark, Vector3(0.0, 1.83, -0.45))
	solid_cylinder(l, 0.12, 2.3)
	return l


## A bench; whoever sits on it looks toward -Z.
static func bench() -> Node3D:
	var b := Node3D.new()
	var wood := Mat.pair(Pal.WOOD)
	var dark := Mat.pair(Pal.DARK)
	Build.box(b, Vector3(1.6, 0.08, 0.46), wood, Vector3(0.0, 0.46, 0.0))
	Build.box(b, Vector3(1.6, 0.36, 0.07), wood, Vector3(0.0, 0.8, 0.24), Vector3(12.0, 0.0, 0.0))
	for x in [-0.68, 0.68]:
		Build.box(b, Vector3(0.08, 0.6, 0.08), dark, Vector3(x, 0.2, -0.17))
		Build.box(b, Vector3(0.08, 1.1, 0.08), dark, Vector3(x, 0.45, 0.2))
	solid_box(b, Vector3(1.6, 0.9, 0.5), Vector3(0.0, 0.45, 0.02))
	return b


## A little arched footbridge of planks, `length` metres from end to end, for
## walking over the river. It runs along its own Z axis. Put its origin at the
## height of the smooth ground, in the middle of the river.
static func bridge(length: float, width := 1.5, planet_radius := 40.0) -> Node3D:
	var b := Node3D.new()
	var planks := [Mat.pair(Pal.WOOD), Mat.cel(Pal.WOOD[0].lightened(0.12), Pal.WOOD[1].lightened(0.08))]
	var dark := Mat.pair(Pal.DARK)
	var pieces := 11
	var piece := length / pieces
	var solid := StaticBody3D.new()
	b.add_child(solid)
	for i in pieces:
		var from := i * piece - length * 0.5
		var to := from + piece
		var low := _bridge_height(from, length, planet_radius)
		var high := _bridge_height(to, length, planet_radius)
		var centre := Vector3(0.0, (low + high) * 0.5, (from + to) * 0.5)
		# Tip each plank so that together they follow the arch.
		var tilt := Vector3(rad_to_deg(-atan2(high - low, piece)), 0.0, 0.0)
		Build.box(b, Vector3(width, 0.08, piece + 0.03), planks[i % 2], centre, tilt)
		for side in [-1.0, 1.0]:
			var edge: float = (width * 0.5 - 0.05) * side
			Build.box(b, Vector3(0.06, 0.06, piece + 0.03), dark, centre + Vector3(edge, 0.66, 0.0), tilt)
			if i % 2 == 0:
				Build.box(b, Vector3(0.07, 0.7, 0.07), dark, Vector3(edge, low + 0.33, from))
		var shape := CollisionShape3D.new()
		var walkway := BoxShape3D.new()
		walkway.size = Vector3(width, 0.1, piece + 0.06)
		shape.shape = walkway
		shape.position = centre - Vector3(0.0, 0.01, 0.0)
		shape.rotation_degrees = tilt
		solid.add_child(shape)
	# Two posts at the far end to finish the railing.
	for side in [-1.0, 1.0]:
		var edge: float = (width * 0.5 - 0.05) * side
		Build.box(b, Vector3(0.07, 0.7, 0.07), dark,
				Vector3(edge, _bridge_height(length * 0.5, length, planet_radius) + 0.33, length * 0.5))
	return b


## How high the bridge deck is at `along` metres from its middle: an arch,
## less the amount the round ground has curved away by then.
static func _bridge_height(along: float, length: float, planet_radius: float) -> float:
	var arch := 0.42 * (1.0 - pow(2.0 * along / length, 2.0))
	return 0.05 + arch - along * along / (2.0 * planet_radius)


## The round flower bed in the middle of the plaza. Kept low so it hides nothing.
static func planter(rng: RandomNumberGenerator) -> Node3D:
	var p := Node3D.new()
	Build.cylinder(p, 1.1, 1.15, 0.6, Mat.pair(Pal.ROCK), Vector3(0.0, 0.1, 0.0), Vector3.ZERO, 14)
	Build.cylinder(p, 0.94, 0.94, 0.62, Mat.pair(Pal.DARK), Vector3(0.0, 0.1, 0.0), Vector3.ZERO, 14)
	var stem := Mat.pair(Pal.LEAF)
	var heads := [Mat.pair(Pal.RED), Mat.pair(Pal.WHITE), Mat.pair(Pal.ROSE)]
	for i in 16:
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.1, 0.8)
		var h := rng.randf_range(0.22, 0.42)
		var at := Vector3(cos(a) * d, 0.41, sin(a) * d)
		Build.cylinder(p, 0.02, 0.02, h, stem, at + Vector3(0.0, h * 0.5, 0.0), Vector3.ZERO, 5)
		Build.sphere(p, 0.085, heads[i % 3], at + Vector3(0.0, h, 0.0), Vector3(1.0, 0.7, 1.0), 7)
	Build.sphere(p, 0.3, stem, Vector3(0.0, 0.5, 0.0), Vector3(1.2, 0.8, 1.2), 9)
	solid_cylinder(p, 1.15, 0.75)
	return p


## The rocket. For now it is only something lovely to look at.
static func rocket() -> Node3D:
	var r := Node3D.new()
	var cream := Mat.pair(Pal.CREAM)
	var red := Mat.pair(Pal.RED)
	var dark := Mat.pair(Pal.DARK)
	# Three fins: one at the back and two at the front corners, so none hides the window.
	for i in 3:
		var arm := Build.pivot(r, Vector3.ZERO, Vector3(0.0, i * 120.0, 0.0))
		Build.box(arm, Vector3(0.12, 1.5, 0.9), cream, Vector3(0.0, 0.7, 0.98), Vector3(-18.0, 0.0, 0.0))
	Build.cylinder(r, 0.45, 0.62, 0.55, dark, Vector3(0.0, 0.55, 0.0), Vector3.ZERO, 12)
	# A red body with pale bands: pale alone would vanish against the pale sky.
	Build.cylinder(r, 0.78, 0.78, 2.4, red, Vector3(0.0, 2.0, 0.0), Vector3.ZERO, 16)
	Build.cylinder(r, 0.8, 0.8, 0.26, cream, Vector3(0.0, 1.05, 0.0), Vector3.ZERO, 16)
	Build.cylinder(r, 0.8, 0.8, 0.16, cream, Vector3(0.0, 3.12, 0.0), Vector3.ZERO, 16)
	Build.cylinder(r, 0.0, 0.78, 1.3, red, Vector3(0.0, 3.85, 0.0), Vector3.ZERO, 16)
	Build.sphere(r, 0.12, cream, Vector3(0.0, 4.5, 0.0), Vector3.ONE, 8)
	Build.cylinder(r, 0.38, 0.38, 0.1, cream, Vector3(0.0, 2.3, -0.76), Vector3(90.0, 0.0, 0.0), 16)
	Build.cylinder(r, 0.28, 0.28, 0.12, Mat.pair(Pal.WATER), Vector3(0.0, 2.3, -0.78), Vector3(90.0, 0.0, 0.0), 16)
	solid_cylinder(r, 1.0, 4.2)
	return r


## What each kind of fish looks like: body, belly, stripes (or none), fins,
## and how long it is compared with a perch.
const FISH_LOOKS := {
	"fish": [["3d8b68", "226f54"], ["87c38f", "549971"], ["2e7d5c", "1a5a44"], ["da2c38", "a31f33"], 1.0],
	"roach": [["c9ccc0", "9a9d92"], ["f4f0bb", "d9c88f"], [], ["da2c38", "a31f33"], 0.9],
	"ruffe": [["9a7a52", "6b5236"], ["d9c88f", "b0a070"], ["5a3a2c", "43291f"], ["9a7a52", "6b5236"], 0.75],
	"trout": [["c8a07a", "9a7656"], ["f4dcc0", "d9b89a"], [], ["ee8a8a", "c9606a"], 1.2],
	"bream": [["c09a4a", "8f7034"], ["e8d49a", "c4ae70"], [], ["8f7034", "6b5226"], 1.15],
	"pike": [["5f8f4a", "3f6a32"], ["d9d8a0", "b0ae78"], ["2e5a2a", "1f4220"], ["8f7034", "6b5226"], 1.8],
	"glowfish": [["7fe0d0", "4fb8a8"], ["e0fff8", "b8e8e0"], [], ["b47fe0", "8a5cb8"], 1.0],
	"goldfish": [["f2b33d", "cf8e26"], ["fff0a0", "f0d070"], [], ["ee8a3c", "c86a26"], 0.95],
	"herring": [["8fb4c8", "6488a0"], ["f4f6ee", "cfd8d4"], [], ["6488a0", "466a84"], 0.8],
	"mackerel": [["3f8fa0", "2a6a7c"], ["eef4e8", "c4d4cc"], ["1f5468", "173f50"], ["2a6a7c", "1f5468"], 1.2],
	"flounder": [["a8885a", "7e6440"], ["e8d8b0", "c4b088"], [], ["8f6f48", "6b5236"], 0.9],
	"marsfish": [["f08a5c", "c05f3c"], ["ffe0b8", "e0b488"], ["8fdcb4", "5fae8a"], ["8fdcb4", "5fae8a"], 1.1],
	"piranha": [["5f7f8f", "405a6c"], ["f0663c", "bf4628"], [], ["da2c38", "a31f33"], 0.95],
	"neonfish": [["3fd0e8", "2a9cc0"], ["ff6f9a", "cc4a78"], ["f4f6ee", "cfd8d4"], ["ff6f9a", "cc4a78"], 0.6],
	"salmon": [["b8bcc0", "8a9098"], ["f6d4c8", "dcae9e"], [], ["e88a78", "c0604e"], 1.6],
}


## A fish of kind `id` (see FISH_LOOKS), nose toward -Z. A perch is about 38 cm long.
static func fish(id := "fish") -> Node3D:
	var look: Array = FISH_LOOKS.get(id, FISH_LOOKS["fish"])
	var f := Node3D.new()
	var body: Material = Mat.cel(Color(look[0][0]), Color(look[0][1]))
	var fins := Mat.cel(Color(look[3][0]), Color(look[3][1]))
	if id in ["glowfish", "neonfish"]:
		body = Mat.glow(Color(look[0][0]))
	Build.sphere(f, 0.1, body, Vector3.ZERO, Vector3(0.75, 1.0, 1.9), 10)
	Build.sphere(f, 0.085, Mat.cel(Color(look[1][0]), Color(look[1][1])), Vector3(0.0, -0.03, -0.01), Vector3(0.62, 0.7, 1.7), 8)
	if not look[2].is_empty():
		for z in [-0.05, 0.03, 0.1]:
			Build.sphere(f, 0.102, Mat.cel(Color(look[2][0]), Color(look[2][1])), Vector3(0.0, 0.012, z), Vector3(0.76, 0.9, 0.13), 8)
	var tail := Build.cylinder(f, 0.0, 0.1, 0.13, fins, Vector3(0.0, 0.0, 0.235), Vector3(-90.0, 0.0, 0.0), 4)
	tail.scale = Vector3(0.3, 1.0, 1.0)
	var fin := Build.cylinder(f, 0.0, 0.06, 0.09, fins, Vector3(0.0, 0.115, 0.0), Vector3.ZERO, 4)
	fin.scale = Vector3(0.3, 1.0, 1.4)
	if id == "trout":
		for spot in [Vector3(0.07, 0.03, -0.04), Vector3(-0.07, 0.04, 0.03), Vector3(0.07, -0.01, 0.07)]:
			Build.sphere(f, 0.012, Mat.pair(Pal.RED), spot, Vector3.ONE, 5)
	if id == "piranha":
		# Two little teeth in a smile.
		for side: float in [-1.0, 1.0]:
			Build.cylinder(f, 0.011, 0.0, 0.026, Mat.pair(Pal.WHITE), Vector3(0.022 * side, -0.045, -0.165), Vector3.ZERO, 4)
	for side in [-1.0, 1.0]:
		Build.sphere(f, 0.017, Mat.glow(Pal.COFFEE), Vector3(0.06 * side, 0.025, -0.115), Vector3.ONE, 6)
	f.scale = Vector3(1.0, 1.0, float(look[4])) * (0.85 + 0.15 * float(look[4]))
	if id == "flounder":
		f.scale *= Vector3(0.5, 1.7, 1.15)  # flat and broad
	elif id == "piranha":
		f.scale *= Vector3(0.9, 1.35, 0.95)  # short and high
	Build.no_shadows(f)
	return f


## A fishing rod with its line and float, about 1.4 m: the goods shop's sign.
static func rod() -> Node3D:
	var r := Node3D.new()
	var stick := Build.pivot(r, Vector3(-0.4, -0.55, 0.0), Vector3(0.0, 0.0, -35.0))
	Build.cylinder(stick, 0.02, 0.05, 1.5, Mat.pair(Pal.WOOD), Vector3(0.0, 0.75, 0.0), Vector3.ZERO, 6)
	Build.cylinder(stick, 0.1, 0.1, 0.08, Mat.pair(Pal.RED), Vector3(0.0, 0.3, 0.07), Vector3(90.0, 0.0, 0.0), 10)
	# The line hangs straight down from the tip, with a red and white float on the end.
	Build.cylinder(r, 0.014, 0.014, 0.75, Mat.pair(Pal.DARK), Vector3(0.46, 0.3, 0.0), Vector3.ZERO, 4)
	Build.sphere(r, 0.11, Mat.pair(Pal.RED), Vector3(0.46, -0.1, 0.0), Vector3.ONE, 8)
	Build.sphere(r, 0.095, Mat.pair(Pal.WHITE), Vector3(0.46, -0.19, 0.0), Vector3.ONE, 8)
	return r


## A big round lollipop on a stick, about 1.2 m tall: the night kiosk's sign.
static func lollipop() -> Node3D:
	var l := Node3D.new()
	var red := Mat.pair(Pal.RED)
	var cream := Mat.pair(Pal.CREAM)
	Build.cylinder(l, 0.03, 0.03, 0.9, cream, Vector3(0.0, -0.4, 0.0), Vector3.ZERO, 6)
	Build.cylinder(l, 0.38, 0.38, 0.1, red, Vector3(0.0, 0.25, 0.0), Vector3(90.0, 0.0, 0.0), 14)
	Build.cylinder(l, 0.26, 0.26, 0.12, cream, Vector3(0.0, 0.25, 0.0), Vector3(90.0, 0.0, 0.0), 12)
	Build.cylinder(l, 0.13, 0.13, 0.14, red, Vector3(0.0, 0.25, 0.0), Vector3(90.0, 0.0, 0.0), 10)
	return l


## A small model of an item for her to hold in her hand, about 15 cm big.
## It hangs from the hand, so it points down (-Y) from its origin.
static func held(id: String) -> Node3D:
	var h := Node3D.new()
	match id:
		"banana":
			var yellow := Mat.cel(Color("f2d24c"), Color("c9a52e"))
			for k in 4:
				var a := lerpf(-0.9, 0.9, k / 3.0)
				Build.sphere(h, 0.032, yellow, Vector3(sin(a) * 0.06, -0.06 - cos(a) * 0.05, 0.0), Vector3(1.0, 1.25, 1.0), 6)
			Build.sphere(h, 0.014, Mat.pair(Pal.DARK), Vector3(-0.055, -0.02, 0.0), Vector3.ONE, 5)
		"soda":
			Build.cylinder(h, 0.03, 0.035, 0.11, Mat.pair(Pal.RED), Vector3(0.0, -0.06, 0.0), Vector3.ZERO, 8)
			Build.cylinder(h, 0.014, 0.025, 0.05, Mat.pair(Pal.RED), Vector3(0.0, 0.015, 0.0), Vector3.ZERO, 8)
		"blaster":
			# A chunky toy blaster held out in front.
			var blue := Mat.cel(Color("4a8fd0"), Color("2f6aa0"))
			var orange := Mat.cel(Color("f08a3c"), Color("c86a26"))
			Build.box(h, Vector3(0.08, 0.1, 0.26), blue, Vector3(0.0, -0.02, -0.08))
			Build.cylinder(h, 0.035, 0.035, 0.16, orange, Vector3(0.0, 0.0, -0.28), Vector3(90.0, 0.0, 0.0), 8)
			Build.box(h, Vector3(0.05, 0.12, 0.06), orange, Vector3(0.0, -0.09, 0.0))
		"snow_cannon":
			# Like the blaster, but ice blue, with a wide white mouth.
			var ice := Mat.cel(Color("8fd3ea"), Color("5f9fc0"))
			Build.box(h, Vector3(0.09, 0.11, 0.26), ice, Vector3(0.0, -0.02, -0.08))
			Build.sphere(h, 0.075, Mat.pair(Pal.WHITE), Vector3(0.0, 0.07, -0.05), Vector3.ONE, 9)
			Build.cylinder(h, 0.04, 0.065, 0.18, Mat.pair(Pal.WHITE), Vector3(0.0, 0.0, -0.28), Vector3(90.0, 0.0, 0.0), 10)
			Build.box(h, Vector3(0.05, 0.12, 0.06), Mat.cel(Color("4a8fd0"), Color("2f6aa0")), Vector3(0.0, -0.09, 0.0))
		"grapple":
			# A plum-coloured launcher with a reel of rope, and the paw hook at its end.
			Build.cylinder(h, 0.035, 0.045, 0.24, Mat.pair(Pal.PLUM), Vector3(0.0, 0.0, -0.1), Vector3(90.0, 0.0, 0.0), 10)
			Build.torus(h, 0.035, 0.052, Mat.pair(Pal.YELLOW), Vector3(0.0, 0.0, -0.2), Vector3(90.0, 0.0, 0.0))
			Build.cylinder(h, 0.065, 0.065, 0.06, Mat.pair(Pal.WHITE), Vector3(0.0, -0.05, -0.04), Vector3(0.0, 0.0, 90.0), 12)
			Build.cylinder(h, 0.075, 0.075, 0.015, Mat.pair(Pal.PLUM), Vector3(0.037, -0.05, -0.04), Vector3(0.0, 0.0, 90.0), 12)
			Build.cylinder(h, 0.075, 0.075, 0.015, Mat.pair(Pal.PLUM), Vector3(-0.037, -0.05, -0.04), Vector3(0.0, 0.0, 90.0), 12)
			var paw: Node3D = load("res://scripts/hook.gd").head()
			paw.position = Vector3(0.0, 0.0, -0.27)
			paw.scale = Vector3.ONE * 0.8
			h.add_child(paw)
		"rover_remote":
			# A little box with a big red button and a feeler.
			Build.box(h, Vector3(0.1, 0.035, 0.15), Mat.pair(Pal.WHITE), Vector3(0.0, -0.03, -0.05), Vector3(14.0, 0.0, 0.0))
			Build.cylinder(h, 0.025, 0.025, 0.02, Mat.pair(Pal.RED), Vector3(0.0, -0.008, -0.03), Vector3(14.0, 0.0, 0.0), 10)
			for side in [-1.0, 1.0]:
				Build.cylinder(h, 0.011, 0.011, 0.02, Mat.pair(Pal.YELLOW), Vector3(0.025 * side, 0.004, -0.085), Vector3(14.0, 0.0, 0.0), 7)
			Build.cylinder(h, 0.005, 0.006, 0.13, Mat.pair(Pal.GREY), Vector3(0.035, 0.06, -0.12), Vector3(-10.0, 0.0, 0.0), 5)
			Build.sphere(h, 0.016, Mat.glow(Color("ffe98a")), Vector3(0.035, 0.13, -0.132), Vector3.ONE, 7)
		"magic_yarn":
			Build.sphere(h, 0.06, Mat.pair(Pal.RED), Vector3(0.0, -0.02, -0.05), Vector3.ONE, 12)
			for k in 5:
				Build.torus(h, 0.055, 0.063, Mat.pair(Pal.ROSE), Vector3(0.0, -0.02, -0.05), Vector3(k * 51.0, k * 77.0, k * 23.0))
		"builder_hammer":
			# A toy hammer with a big square head, held up.
			Build.box(h, Vector3(0.035, 0.035, 0.34), Mat.pair(Pal.GINGER), Vector3(0.0, -0.02, -0.1))
			Build.box(h, Vector3(0.1, 0.22, 0.1), Mat.pair(Pal.DENIM), Vector3(0.0, -0.01, -0.28))
			for side: float in [-1.0, 1.0]:
				Build.box(h, Vector3(0.115, 0.035, 0.115), Mat.pair(Pal.WHITE), Vector3(0.0, -0.01 + 0.1 * side, -0.28))
			Build.box(h, Vector3(0.045, 0.045, 0.08), Mat.pair(Pal.RED), Vector3(0.0, -0.02, 0.05))
		"bike_remote":
			# A little pair of handlebars with a button between them.
			Build.cylinder(h, 0.011, 0.011, 0.22, Mat.pair(Pal.DARK), Vector3(0.0, -0.02, -0.05), Vector3(0.0, 0.0, 90.0), 8)
			for side: float in [-1.0, 1.0]:
				Build.cylinder(h, 0.018, 0.018, 0.06, Mat.pair(Pal.ROSE), Vector3(0.09 * side, -0.02, -0.05), Vector3(0.0, 0.0, 90.0), 9)
			Build.box(h, Vector3(0.085, 0.034, 0.11), Mat.pair(Pal.YELLOW), Vector3(0.0, -0.028, -0.06), Vector3(14.0, 0.0, 0.0))
			Build.cylinder(h, 0.022, 0.022, 0.02, Mat.pair(Pal.RED), Vector3(0.0, -0.006, -0.05), Vector3(14.0, 0.0, 0.0), 10)
			Build.cylinder(h, 0.005, 0.006, 0.12, Mat.pair(Pal.GREY), Vector3(0.0, 0.05, -0.11), Vector3(-10.0, 0.0, 0.0), 5)
			Build.sphere(h, 0.016, Mat.glow(Color("ffe98a")), Vector3(0.0, 0.115, -0.121), Vector3.ONE, 7)
		"lollipop":
			Build.cylinder(h, 0.006, 0.006, 0.12, Mat.pair(Pal.CREAM), Vector3(0.0, 0.0, 0.0), Vector3.ZERO, 5)
			Build.cylinder(h, 0.05, 0.05, 0.02, Mat.pair(Pal.RED), Vector3(0.0, 0.07, 0.0), Vector3(90.0, 0.0, 0.0), 10)
		"candy":
			Build.sphere(h, 0.035, Mat.pair(Pal.RED), Vector3(0.0, -0.03, 0.0), Vector3.ONE, 8)
		"fish", "cooked_fish":
			var little := fish()
			little.scale = Vector3.ONE * 0.45
			little.position = Vector3(0.0, -0.06, 0.0)
			little.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			h.add_child(little)
		"magic_mushroom":
			Build.sphere(h, 0.045, Mat.cel(Color("9b5fc0"), Color("6f3f92")), Vector3(0.0, -0.02, 0.0), Vector3(1.0, 0.65, 1.0), 8)
			Build.cylinder(h, 0.015, 0.018, 0.06, Mat.pair(Pal.CREAM), Vector3(0.0, -0.06, 0.0), Vector3.ZERO, 6)
		_:
			# Any other mushroom.
			Build.cylinder(h, 0.045, 0.012, 0.04, Mat.cel(Color("f2b33d"), Color("cf8e26")), Vector3(0.0, -0.02, 0.0), Vector3.ZERO, 8)
			Build.cylinder(h, 0.012, 0.012, 0.05, Mat.cel(Color("f2b33d"), Color("cf8e26")), Vector3(0.0, -0.06, 0.0), Vector3.ZERO, 6)
	Build.no_shadows(h)
	return h


## A wrapped sweet, about 80 cm wide: the kiosk's sign.
static func candy() -> Node3D:
	var c := Node3D.new()
	var cream := Mat.pair(Pal.CREAM)
	Build.sphere(c, 0.28, Mat.pair(Pal.RED), Vector3.ZERO, Vector3.ONE, 12)
	Build.torus(c, 0.2, 0.3, cream, Vector3.ZERO, Vector3(0.0, 0.0, 90.0), Vector3(1.0, 0.5, 1.0))
	for side in [-1.0, 1.0]:
		var wrap := Build.cylinder(c, 0.22, 0.03, 0.26, cream, Vector3(0.36 * side, 0.0, 0.0),
				Vector3(0.0, 0.0, -90.0 * side), 8)
		wrap.scale = Vector3(1.0, 1.0, 0.6)
	return c


## A big red bow, about 90 cm wide: the clothes shop's sign.
static func bow() -> Node3D:
	var b := Node3D.new()
	var red := Mat.pair(Pal.RED)
	for side in [-1.0, 1.0]:
		var loop := Build.cylinder(b, 0.3, 0.05, 0.42, red, Vector3(0.23 * side, 0.0, 0.0),
				Vector3(0.0, 0.0, -90.0 * side), 8)
		loop.scale = Vector3(1.0, 1.0, 0.5)
		var tail := Build.box(b, Vector3(0.14, 0.4, 0.06), red, Vector3(0.1 * side, -0.26, 0.0),
				Vector3(0.0, 0.0, 22.0 * side))
		tail.name = "Tail"
	Build.sphere(b, 0.1, Mat.cel(Pal.RED[1], Pal.RED[1].darkened(0.25)), Vector3.ZERO, Vector3.ONE, 8)
	return b


static func lily(rng: RandomNumberGenerator) -> Node3D:
	var l := Node3D.new()
	var r := rng.randf_range(0.26, 0.4)
	Build.cylinder(l, r, r, 0.03, Mat.pair(Pal.GRASS), Vector3.ZERO, Vector3.ZERO, 9)
	if rng.randf() < 0.6:
		var petal := Mat.pair(Pal.ROSE) if rng.randf() < 0.5 else Mat.pair(Pal.WHITE)
		Build.sphere(l, 0.09, petal, Vector3(r * 0.3, 0.06, 0.0), Vector3(1.0, 0.7, 1.0), 6)
		Build.sphere(l, 0.04, Mat.pair(Pal.CREAM), Vector3(r * 0.3, 0.11, 0.0), Vector3.ONE, 6)
	Build.no_shadows(l)
	return l


static func reeds(rng: RandomNumberGenerator) -> Node3D:
	var g := Node3D.new()
	var stalk := Mat.pair(Pal.LEAF)
	var head := Mat.pair(Pal.DARK)
	for i in 4:
		var at := Vector3(rng.randf_range(-0.3, 0.3), 0.0, rng.randf_range(-0.3, 0.3))
		var h := rng.randf_range(1.2, 1.8)
		var lean := Vector3(rng.randf_range(-7.0, 7.0), 0.0, rng.randf_range(-7.0, 7.0))
		var stem := Build.pivot(g, at, lean)
		Build.cylinder(stem, 0.02, 0.025, h, stalk, Vector3(0.0, h * 0.5, 0.0), Vector3.ZERO, 5)
		Build.capsule(stem, 0.045, 0.26, head, Vector3(0.0, h, 0.0))
	return g


## Makes something solid so the girl cannot walk through it.
## A big golden coin with a paw on both sides, standing on its edge round its middle.
static func paw_coin() -> Node3D:
	var gold := Mat.cel(Color("ffd75a"), Color("d59a2c"))
	var pale := Mat.cel(Color("fff0b0"), Color("eec25a"))
	var node := Node3D.new()
	Build.cylinder(node, 0.34, 0.34, 0.07, gold, Vector3.ZERO, Vector3(90.0, 0.0, 0.0), 20)
	for face: float in [-1.0, 1.0]:
		Build.sphere(node, 0.11, pale, Vector3(0.0, -0.06, 0.035 * face), Vector3(1.15, 0.9, 0.25), 10)
		for k in 3:
			Build.sphere(node, 0.045, pale, Vector3((k - 1) * 0.11, 0.1 - absf(k - 1) * 0.03, 0.035 * face), Vector3(1.0, 1.1, 0.4), 8)
	Build.bake(node)
	return node


static func solid_cylinder(parent: Node3D, radius: float, height: float) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = radius
	cyl.height = height
	shape.shape = cyl
	shape.position = Vector3(0.0, height * 0.5 - 0.3, 0.0)
	body.add_child(shape)
	parent.add_child(body)


static func solid_box(parent: Node3D, size: Vector3, centre: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	shape.shape = box_shape
	shape.position = centre
	body.add_child(shape)
	parent.add_child(body)
