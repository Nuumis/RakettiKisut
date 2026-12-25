extends RefCounted
## The models of her toys that shoot: the toy blaster (lelupyssy), the snow cannon (lumitykki),
## the ninja's grappling hook (tarttumakoukku) and the star cannon (tähtitykki).
## The same model is in her hand, in the other player's hand, and right in front
## of the camera when she takes aim (aiming.gd).
##
## The grip is at the origin, the barrel points along -Z and up is +Y. These
## nodes inside a model have a name:
##   Muzzle   where the shot comes out
##   Sight    the middle of the ring she looks through
##   Fore     where her other hand holds it
##   Drum     turns a step at every shot (blaster, snow cannon) or with the rope
##   Slide    jumps back at every shot
##   Load     what sits in the muzzle: gone while it flies

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")

const ALL := ["blaster", "snow_cannon", "grapple", "star_cannon"]

const GOLD := [Color("f2c94c"), Color("c9902e")]
const ICE := [Color("9edcf0"), Color("66a9cb")]
const DEEP_ICE := [Color("5a9fd0"), Color("3c74a4")]
const FROST := [Color("ffffff"), Color("c8e2ec")]
const HOLE := [Color("2e1c15"), Color("1e120e")]

## How far the drum turns at every shot: it has room for six.
const STEP := TAU / 6.0


## How far the Slide jumps, and how long it takes to come back, in seconds.
const JUMP := {"blaster": 0.04, "snow_cannon": 0.03, "grapple": -0.06, "star_cannon": 0.07}
const BACK := 0.2


static func model(id: String) -> Node3D:
	var gun: Node3D
	match id:
		"snow_cannon":
			gun = _snow_cannon()
		"grapple":
			gun = _grapple()
		"star_cannon":
			gun = _star_cannon()
		_:
			gun = _blaster()
	Build.bake(gun)
	gun.name = "Gun"
	gun.set_meta("kind", id)
	return gun


## Puts the moving parts where they are `since` seconds after the last of `shots`
## shots. With `away` the hook is out: its place is empty, and the reel turns.
static func pose(gun: Node3D, shots: int, since: float, away := false, reel := 0.0) -> void:
	var id: String = gun.get_meta("kind", "")
	var slide := gun.get_node_or_null(^"Slide") as Node3D
	var drum := gun.get_node_or_null(^"Drum") as Node3D
	var load := gun.get_node_or_null(^"Load") as Node3D
	if slide != null:
		if not slide.has_meta("rest"):
			slide.set_meta("rest", slide.position.z)
		var out := sin(clampf(since / BACK, 0.0, 1.0) * PI) if not away else 1.0
		slide.position.z = float(slide.get_meta("rest")) + float(JUMP[id]) * out
	match id:
		"blaster":
			drum.rotation.z = (shots - 1.0 + smoothstep(0.06, 0.24, since)) * STEP
		"snow_cannon":
			drum.rotation.y = (shots - 1.0 + smoothstep(0.04, 0.26, since)) * STEP
			load.scale = Vector3.ONE * maxf(0.01, smoothstep(0.1, 0.26, since))
		"star_cannon":
			drum.rotation.y = (shots - 1.0 + smoothstep(0.04, 0.36, since)) * TAU / 5.0
			load.scale = Vector3.ONE * maxf(0.01, smoothstep(0.16, 0.4, since))
		"grapple":
			drum.rotation.x = reel
			load.visible = not away


# ------------------------------------------------------------ the toy blaster

## Scarlet and cream like her rocket, with a drum of six soft darts that turns.
static func _blaster() -> Node3D:
	var g := Node3D.new()
	var red := Mat.pair(Pal.RED)
	var cream := Mat.pair(Pal.CREAM)
	var green := Mat.pair(Pal.LEAF)
	var mint := Mat.pair(Pal.CLOVER)
	var gold := Mat.pair(GOLD)
	var wood := Mat.pair(Pal.DARK)
	_grip(g, wood, gold)
	_trigger(g, gold, red)
	# The back half: a rounded body, with a cream plate and a star on each side.
	_side(g, [Vector2(-0.112, 0.075), Vector2(-0.104, 0.128), Vector2(-0.07, 0.152), Vector2(0.012, 0.152), Vector2(0.026, 0.14),
			Vector2(0.026, 0.03), Vector2(0.0, 0.022), Vector2(-0.06, 0.026), Vector2(-0.096, 0.045)], 0.078, red, 0.0, 0.016)
	_side(g, [Vector2(-0.092, 0.082), Vector2(-0.084, 0.12), Vector2(-0.062, 0.134), Vector2(0.006, 0.134), Vector2(0.014, 0.126),
			Vector2(0.014, 0.05), Vector2(-0.05, 0.048), Vector2(-0.078, 0.06)], 0.088, cream, 0.0, 0.006)
	for side: float in [-1.0, 1.0]:
		Build.plate(g, Build.star(5, 0.032, 0.015), 0.012, gold, Vector3(0.046 * side, 0.092, 0.036), Vector3(0.0, 90.0, 0.0), 0.004)
		_screw(g, Vector3(0.044 * side, 0.124, 0.074), gold)
		_screw(g, Vector3(0.044 * side, 0.062, -0.002), gold)
	# The drum with its six darts, held between a bar above it and one below.
	var drum := Build.pivot(g, Vector3(0.0, 0.092, -0.074))
	drum.name = "Drum"
	_along(drum, [Vector3(0.05, 0.043, 0.0), Vector3(0.06, 0.036, 0.0), Vector3(0.06, 0.014, 0.0), Vector3(0.054, 0.008, 0.0), Vector3(0.054, -0.008, 0.0),
			Vector3(0.06, -0.014, 0.0), Vector3(0.06, -0.036, 0.0), Vector3(0.05, -0.043, 0.0), Vector3(0.0, -0.043, 0.0)], mint, 0.0, 24)
	Build.cylinder(drum, 0.05, 0.05, 0.004, green, Vector3(0.0, 0.0, -0.043), Vector3(90.0, 0.0, 0.0), 24)
	_along(drum, [Vector3(0.0, 0.056, 0.0), Vector3(0.011, 0.054, 0.0), Vector3(0.014, 0.042, 0.0)], gold, 0.0, 12)
	for k in 6:
		var a := k * STEP
		var at := Vector3(sin(a) * 0.036, cos(a) * 0.036, 0.0)
		# The soft tip of a dart looks out of each hole.
		_along(drum, [Vector3(0.0, 0.052, 0.0), Vector3(0.011, 0.056, 0.0), Vector3(0.0145, 0.05, 0.0), Vector3(0.012, 0.042, 0.0)], red if k % 2 == 0 else cream, 0.0, 10, at)
		# And a groove between them on the outside.
		var b := a + STEP * 0.5
		Build.box(drum, Vector3(0.012, 0.006, 0.03), green, Vector3(sin(b) * 0.0585, cos(b) * 0.0585, 0.0), Vector3(0.0, 0.0, -rad_to_deg(b)))
	_side(g, [Vector2(-0.02, 0.15), Vector2(-0.01, 0.168), Vector2(0.2, 0.168), Vector2(0.218, 0.15)], 0.036, red, 0.0, 0.006)
	_side(g, [Vector2(0.0, 0.022), Vector2(0.0, 0.034), Vector2(0.17, 0.034), Vector2(0.17, 0.014), Vector2(0.03, 0.01)], 0.042, red, 0.0, 0.006)
	# The barrel: a red collar, a ribbed cream sleeve and a golden mouth.
	_along(g, [Vector3(0.0, 0.355, 0.0), Vector3(0.026, 0.355, 0.0), Vector3(0.026, 0.38, 0.0), Vector3(0.046, 0.38, 0.0), Vector3(0.05, 0.372, 0.0), Vector3(0.05, 0.352, 0.0),
			Vector3(0.044, 0.344, 0.0), Vector3(0.038, 0.336, 0.0)], gold, 0.102, 20)
	Build.cylinder(g, 0.0262, 0.0262, 0.004, Mat.pair(HOLE), Vector3(0.0, 0.102, -0.3575), Vector3(90.0, 0.0, 0.0), 16)
	_along(g, [Vector3(0.036, 0.34, 0.0), Vector3(0.036, 0.326, 0.0), Vector3(0.032, 0.322, 0.0), Vector3(0.032, 0.314, 0.0), Vector3(0.037, 0.31, 0.0), Vector3(0.037, 0.296, 0.0),
			Vector3(0.032, 0.292, 0.0), Vector3(0.032, 0.284, 0.0), Vector3(0.037, 0.28, 0.0), Vector3(0.037, 0.266, 0.0), Vector3(0.032, 0.262, 0.0), Vector3(0.032, 0.2, 0.0)], cream, 0.102, 20)
	_along(g, [Vector3(0.034, 0.24, 0.0), Vector3(0.05, 0.234, 0.0), Vector3(0.056, 0.22, 0.0), Vector3(0.056, 0.142, 0.0), Vector3(0.05, 0.13, 0.0), Vector3(0.0, 0.13, 0.0)], red, 0.102, 22)
	_along(g, [Vector3(0.0575, 0.2, 0.0), Vector3(0.0595, 0.196, 0.0), Vector3(0.0595, 0.184, 0.0), Vector3(0.0575, 0.18, 0.0)], gold, 0.102, 22)
	# The green handle under it for her other hand, with grooves for her fingers.
	var pump := Build.pivot(g)
	pump.name = "Slide"
	_side(pump, [Vector2(0.108, 0.02), Vector2(0.1, 0.0), Vector2(0.106, -0.024), Vector2(0.134, -0.03), Vector2(0.196, -0.026), Vector2(0.228, 0.0), Vector2(0.236, 0.03), Vector2(0.226, 0.044), Vector2(0.12, 0.044)],
			0.062, green, 0.0, 0.013)
	for k in 4:
		_side(pump, [Vector2(0.122 + k * 0.026, -0.018), Vector2(0.122 + k * 0.026, 0.028), Vector2(0.132 + k * 0.026, 0.028), Vector2(0.132 + k * 0.026, -0.018)], 0.07, mint, 0.0, 0.003)
	# What she looks through: a ring with two cat ears.
	_cat_sight(g, 0.212, 0.05, 0.146, gold, red)
	_mark(g, "Muzzle", Vector3(0.0, 0.102, -0.39))
	_mark(g, "Fore", Vector3(0.0, -0.012, -0.135))
	return g


# ------------------------------------------------------------ the snow cannon

## Ice blue, with a wide furry mouth, a globe full of snow and a little scarf.
static func _snow_cannon() -> Node3D:
	var g := Node3D.new()
	var ice := Mat.pair(ICE)
	var deep := Mat.pair(DEEP_ICE)
	var white := Mat.pair(FROST)
	var gold := Mat.pair(GOLD)
	var red := Mat.pair(Pal.RED)
	_grip(g, deep, white)
	_trigger(g, white, red)
	# The round body.
	_along(g, [Vector3(0.048, 0.2, 0.0), Vector3(0.058, 0.17, 0.0), Vector3(0.065, 0.12, 0.0), Vector3(0.07, 0.06, 0.0), Vector3(0.069, 0.0, 0.0), Vector3(0.06, -0.06, 0.0),
			Vector3(0.042, -0.1, 0.0), Vector3(0.02, -0.118, 0.0), Vector3(0.0, -0.122, 0.0)], ice, 0.096, 24)
	for at: float in [0.168, -0.052]:
		_along(g, [Vector3(0.056, at + 0.016, 0.0), Vector3(0.068, at + 0.011, 0.0), Vector3(0.07, at, 0.0), Vector3(0.067, at - 0.011, 0.0), Vector3(0.056, at - 0.016, 0.0)], white, 0.096, 24)
	_side(g, [Vector2(-0.06, 0.06), Vector2(0.06, 0.06), Vector2(0.05, 0.018), Vector2(-0.046, 0.022)], 0.056, deep, 0.0, 0.01)
	# A snowflake on each side.
	for side: float in [-1.0, 1.0]:
		var flake := Build.pivot(g, Vector3(0.071 * side, 0.1, -0.03), Vector3(0.0, 90.0 * side, 0.0))
		for k in 3:
			Build.box(flake, Vector3(0.009, 0.068, 0.008), white, Vector3.ZERO, Vector3(0.0, 0.0, k * 60.0))
		for k in 6:
			var a := k * TAU / 6.0
			for turn: float in [-1.0, 1.0]:
				Build.box(flake, Vector3(0.007, 0.018, 0.007), white, Vector3(sin(a) * 0.024 + sin(a + turn * 0.9) * 0.006, cos(a) * 0.024 + cos(a + turn * 0.9) * 0.006, 0.0), Vector3(0.0, 0.0, -rad_to_deg(a + turn * 0.9)))
	# The mouth: a wide bell, with fur round it.
	_along(g, [Vector3(0.0, 0.25, 0.0), Vector3(0.048, 0.25, 0.0), Vector3(0.066, 0.302, 0.0), Vector3(0.078, 0.302, 0.0), Vector3(0.08, 0.292, 0.0), Vector3(0.066, 0.25, 0.0), Vector3(0.052, 0.215, 0.0), Vector3(0.046, 0.19, 0.0)], deep, 0.096, 24)
	for k in 14:
		var a := k * TAU / 14.0
		Build.sphere(g, 0.0215 + 0.003 * sin(k * 2.4), white, Vector3(sin(a) * 0.074, 0.096 + cos(a) * 0.074, -0.298), Vector3.ONE, 9)
	_along(g, [Vector3(0.05, 0.232, 0.0), Vector3(0.06, 0.226, 0.0), Vector3(0.06, 0.214, 0.0), Vector3(0.05, 0.208, 0.0)], gold, 0.096, 24)
	# The snowball that is next.
	var load := Build.pivot(g, Vector3(0.0, 0.096, -0.27))
	load.name = "Load"
	Build.sphere(load, 0.044, white, Vector3.ZERO, Vector3.ONE, 14)
	for k in 4:
		Build.sphere(load, 0.014, white, Vector3(cos(k * 1.7) * 0.026, sin(k * 1.7) * 0.026, -0.03), Vector3.ONE, 7)
	# The globe under it: glass above, snow below, and a band of gold.
	var drum := Build.pivot(g, Vector3(0.0, -0.012, -0.13))
	drum.name = "Drum"
	Build.sphere(drum, 0.053, Mat.pair([Color("d4f1fa"), Color("a4d4e8")]), Vector3.ZERO, Vector3.ONE, 18)
	_turned(drum, [Vector3(0.054, 0.006, 0.0), Vector3(0.0555, -0.006, 0.0), Vector3(0.05, -0.026, 0.0), Vector3(0.034, -0.044, 0.0), Vector3(0.0, -0.056, 0.0)], white, 20)
	for k in 7:
		var a := k * 2.39996
		Build.sphere(drum, 0.0125, white, Vector3(cos(a) * 0.046, 0.008 + 0.005 * (k % 3), sin(a) * 0.046), Vector3.ONE, 8)
	Build.torus(g, 0.048, 0.06, gold, Vector3(0.0, 0.018, -0.13), Vector3.ZERO, Vector3(1.0, 1.2, 1.0))
	Build.cylinder(g, 0.044, 0.05, 0.03, deep, Vector3(0.0, 0.034, -0.13), Vector3.ZERO, 16)
	# Icicles.
	for drop: Array in [[-0.022, -0.215, 0.034], [0.016, -0.232, 0.046], [0.03, -0.2, 0.026], [-0.004, 0.076, 0.03], [0.02, 0.062, 0.022]]:
		Build.cylinder(g, 0.009, 0.0, drop[2], white, Vector3(drop[0], 0.04 - float(drop[2]) * 0.5 + (0.004 if drop[1] > 0.0 else 0.0), drop[1]), Vector3.ZERO, 7)
	# A little scarf, so that it does not get cold.
	for k in 2:
		_along(g, [Vector3(0.062, 0.124 - k * 0.026, 0.0), Vector3(0.0765, 0.118 - k * 0.026, 0.0), Vector3(0.0785, 0.108 - k * 0.026, 0.0), Vector3(0.0755, 0.1 - k * 0.026, 0.0), Vector3(0.062, 0.094 - k * 0.026, 0.0)],
				red if k == 0 else Mat.pair(Pal.CREAM), 0.096, 24)
	var tail := Build.pivot(g, Vector3(0.077, 0.1, -0.096), Vector3(6.0, 0.0, 12.0))
	Build.sphere(tail, 0.02, red, Vector3(0.0, 0.004, 0.0), Vector3(0.7, 1.0, 1.0), 9)
	_side(tail, [Vector2(-0.016, 0.0), Vector2(0.016, 0.0), Vector2(0.021, -0.084), Vector2(-0.015, -0.088)], 0.012, red, 0.0, 0.004)
	_side(tail, [Vector2(-0.016, -0.05), Vector2(0.0195, -0.048), Vector2(0.0205, -0.064), Vector2(-0.0155, -0.066)], 0.0135, Mat.pair(Pal.CREAM), 0.0, 0.002)
	# What she looks through: a ring with the points of a snowflake.
	var at := Vector3(0.0, 0.223, 0.03)
	Build.box(g, Vector3(0.016, 0.026, 0.03), deep, Vector3(0.0, 0.17, at.z))
	Build.torus(g, 0.03, 0.039, white, at, Vector3(90.0, 0.0, 0.0))
	for k in 6:
		var a := (k + 0.5) * TAU / 6.0
		if k == 2 or k == 3:
			continue
		Build.plate(g, [Vector2(-0.008, 0.0), Vector2(0.008, 0.0), Vector2(0.0, 0.02)], 0.008, white, at + Vector3(sin(a), cos(a), 0.0) * 0.036, Vector3(0.0, 0.0, -rad_to_deg(a)), 0.002)
	_mark(g, "Sight", at)
	# The little pin at the back jumps when it shoots.
	var pin := Build.pivot(g, Vector3(0.0, 0.096, 0.118))
	pin.name = "Slide"
	Build.cylinder(pin, 0.008, 0.008, 0.04, gold, Vector3.ZERO, Vector3(90.0, 0.0, 0.0), 8)
	Build.sphere(pin, 0.02, red, Vector3(0.0, 0.0, 0.026), Vector3.ONE, 11)
	_mark(g, "Muzzle", Vector3(0.0, 0.096, -0.33))
	_mark(g, "Fore", Vector3(0.0, -0.06, -0.135))
	return g


# ------------------------------------------------------------ the star cannon

## Short, round and wide, of midnight blue enamel and gold, like a piece of a telescope: a mouth like an open flower with a
## star in it, a glass ball full of little stars on its back that turns, and a handle in front for her other hand. It is
## twice as thick as the others.
static func _star_cannon() -> Node3D:
	var g := Node3D.new()
	var night := Mat.pair([Color("4a5aa8"), Color("323a78")])
	var deep := Mat.pair([Color("363f82"), Color("262a5c")])
	var gold := Mat.pair(GOLD)
	var cream := Mat.pair(Pal.CREAM)
	var shine := Mat.glow(Color("ffe07a"))
	_grip(g, deep, gold)
	_trigger(g, gold, cream)
	# The body: a fat barrel, wider toward its mouth.
	_along(g, [Vector3(0.062, 0.22, 0.0), Vector3(0.076, 0.17, 0.0), Vector3(0.084, 0.1, 0.0), Vector3(0.086, 0.02, 0.0), Vector3(0.078, -0.06, 0.0), Vector3(0.056, -0.112, 0.0),
			Vector3(0.026, -0.134, 0.0), Vector3(0.0, -0.138, 0.0)], night, 0.112, 26)
	for band: Array in [[0.196, 0.074], [0.02, 0.092], [-0.066, 0.082]]:
		_along(g, [Vector3(band[1] - 0.008, band[0] + 0.013, 0.0), Vector3(band[1], band[0] + 0.009, 0.0), Vector3(band[1] + 0.002, band[0], 0.0), Vector3(band[1], band[0] - 0.009, 0.0),
				Vector3(band[1] - 0.008, band[0] - 0.013, 0.0)], gold, 0.112, 26)
	_side(g, [Vector2(-0.07, 0.066), Vector2(0.07, 0.066), Vector2(0.05, 0.016), Vector2(-0.05, 0.02)], 0.058, deep, 0.0, 0.01)
	# Stars on its sides, as on a map of the sky, with thin lines between them.
	for side: float in [-1.0, 1.0]:
		for one: Array in [[0.128, 0.05, 0.023], [0.092, -0.02, 0.016], [0.138, -0.052, 0.018], [0.1, 0.104, 0.015]]:
			Build.plate(g, Build.star(5, one[2], one[2] * 0.48), 0.01, gold, Vector3(0.083 * side, one[0], -one[1]), Vector3(0.0, 90.0, 0.0), 0.003)
	# The mouth opens like a flower with five petals.
	_along(g, [Vector3(0.0, 0.25, 0.0), Vector3(0.05, 0.25, 0.0), Vector3(0.076, 0.3, 0.0), Vector3(0.09, 0.3, 0.0), Vector3(0.092, 0.288, 0.0), Vector3(0.074, 0.24, 0.0), Vector3(0.06, 0.2, 0.0)], gold, 0.112, 26)
	Build.cylinder(g, 0.05, 0.05, 0.004, Mat.pair(HOLE), Vector3(0.0, 0.112, -0.252), Vector3(90.0, 0.0, 0.0), 18)
	for k in 5:
		var a := k * TAU / 5.0
		Build.sphere(g, 0.034, night if k % 2 == 0 else cream, Vector3(sin(a) * 0.09, 0.112 + cos(a) * 0.09, -0.29), Vector3(1.0, 1.0, 0.55), 12)
	# The star that is next.
	var load := Build.pivot(g, Vector3(0.0, 0.112, -0.292))
	load.name = "Load"
	Build.plate(load, Build.star(5, 0.05, 0.026), 0.03, shine, Vector3.ZERO, Vector3.ZERO, 0.01)
	# The glass ball half sunk into its back, full of stars, on a golden collar: low enough to see over.
	Build.cylinder(g, 0.05, 0.058, 0.02, gold, Vector3(0.0, 0.198, -0.1), Vector3.ZERO, 18)
	var drum := Build.pivot(g, Vector3(0.0, 0.207, -0.1))
	drum.name = "Drum"
	Build.sphere(drum, 0.05, Mat.pair([Color("8f9fe0"), Color("6672b8")]), Vector3.ZERO, Vector3.ONE, 18)
	for k in 9:
		var y := 1.0 - (k + 0.5) * 2.0 / 9.0
		var out := Vector3(cos(k * 2.39996) * sqrt(1.0 - y * y), y, sin(k * 2.39996) * sqrt(1.0 - y * y))
		var turned := Basis.looking_at(out, Vector3.UP if absf(out.y) < 0.95 else Vector3.RIGHT)
		Build.plate(drum, Build.star(5, 0.019, 0.009), 0.007, shine, out * 0.05, turned.get_euler() * 180.0 / PI, 0.002)
	# A handle under its front end, like on a big torch.
	Build.rope(g, [Vector3(0.0, 0.036, -0.108), Vector3(0.0, -0.03, -0.116), Vector3(0.0, -0.05, -0.15), Vector3(0.0, -0.03, -0.184), Vector3(0.0, 0.044, -0.19)], [0.015, 0.016, 0.017, 0.016, 0.015], gold, 10, 4)
	# The ring she looks through stands behind the glass ball, high enough to see over it.
	var at := Vector3(0.0, 0.312, 0.048)
	Build.box(g, Vector3(0.014, 0.05, 0.022), gold, Vector3(0.0, 0.208, at.z))
	_cat_sight(g, at.y, at.z, 0.19, gold, cream)
	# The knob at the back jumps far when it shoots.
	var pin := Build.pivot(g, Vector3(0.0, 0.112, 0.142))
	pin.name = "Slide"
	Build.cylinder(pin, 0.012, 0.012, 0.05, gold, Vector3.ZERO, Vector3(90.0, 0.0, 0.0), 10)
	Build.plate(pin, Build.star(5, 0.034, 0.017), 0.016, shine, Vector3(0.0, 0.0, 0.034), Vector3.ZERO, 0.005)
	_mark(g, "Muzzle", Vector3(0.0, 0.112, -0.33))
	_mark(g, "Fore", Vector3(0.0, -0.046, -0.15))
	return g


# ------------------------------------------------------------ the grappling hook

## The ninja's own: a plum-coloured launcher like a crossbow, with a reel of
## rope and a cat's paw with golden claws in its mouth.
static func _grapple() -> Node3D:
	var g := Node3D.new()
	var plum := Mat.pair(Pal.PLUM)
	var night := Mat.pair(Pal.NIGHT)
	var gold := Mat.pair(GOLD)
	var rope := Mat.pair(Pal.SAND)
	var rose := Mat.pair(Pal.ROSE)
	_grip(g, night, rose)
	_trigger(g, gold, rose)
	# The stock: one long curved piece of wood.
	_side(g, [Vector2(-0.12, 0.052), Vector2(-0.126, 0.108), Vector2(-0.108, 0.128), Vector2(-0.04, 0.124), Vector2(0.06, 0.134), Vector2(0.24, 0.134), Vector2(0.26, 0.118),
			Vector2(0.256, 0.07), Vector2(0.2, 0.056), Vector2(0.14, 0.062), Vector2(0.08, 0.034), Vector2(0.0, 0.02), Vector2(-0.07, 0.03)], 0.066, plum, 0.0, 0.014)
	_side(g, [Vector2(-0.102, 0.07), Vector2(-0.1, 0.104), Vector2(-0.04, 0.104), Vector2(0.05, 0.114), Vector2(0.05, 0.062), Vector2(-0.01, 0.046), Vector2(-0.07, 0.05)], 0.074, night, 0.0, 0.004)
	for side: float in [-1.0, 1.0]:
		_paw_print(g, Vector3(0.039 * side, 0.079, 0.03), 90.0 * side, 1.0, rose)
	# The barrel the hook sits in, with bands of gold.
	_along(g, [Vector3(0.0, 0.272, 0.0), Vector3(0.03, 0.272, 0.0), Vector3(0.034, 0.296, 0.0), Vector3(0.05, 0.296, 0.0), Vector3(0.052, 0.286, 0.0), Vector3(0.042, 0.262, 0.0), Vector3(0.038, 0.2, 0.0), Vector3(0.038, 0.08, 0.0), Vector3(0.0, 0.08, 0.0)], plum, 0.118, 20)
	for at: float in [0.29, 0.19, 0.1]:
		var r := 0.05 if at > 0.28 else 0.039
		_along(g, [Vector3(r, at + 0.011, 0.0), Vector3(r + 0.006, at + 0.007, 0.0), Vector3(r + 0.006, at - 0.007, 0.0), Vector3(r, at - 0.011, 0.0)], gold, 0.118, 20)
	# Two springy horns with a string between them, like on a crossbow.
	for side: float in [-1.0, 1.0]:
		Build.rope(g, [Vector3(0.03 * side, 0.108, -0.226), Vector3(0.084 * side, 0.112, -0.236), Vector3(0.132 * side, 0.116, -0.212), Vector3(0.156 * side, 0.12, -0.168), Vector3(0.15 * side, 0.122, -0.142)],
				[0.017, 0.0155, 0.013, 0.0105, 0.008], night, 8, 4, 0.8)
		Build.sphere(g, 0.0135, gold, Vector3(0.15 * side, 0.122, -0.142), Vector3.ONE, 9)
		_turned(g, [Vector3(0.018, 0.009, 0.0), Vector3(0.021, 0.0, 0.0), Vector3(0.018, -0.009, 0.0)], gold, 12, Vector3(0.058 * side, 0.1095, -0.232), Vector3(0.0, 8.0 * side, 90.0))
	var slide := Build.pivot(g)
	slide.name = "Slide"
	for side: float in [-1.0, 1.0]:
		Build.rope(slide, [Vector3(0.15 * side, 0.122, -0.142), Vector3(0.07 * side, 0.15, -0.1), Vector3(0.0, 0.158, -0.082)], [0.0042, 0.0042, 0.0042], rope, 6, 3)
	Build.sphere(slide, 0.011, gold, Vector3(0.0, 0.158, -0.082), Vector3.ONE, 8)
	# The reel under it, full of rope, with a crank.
	var drum := Build.pivot(g, Vector3(0.0, 0.004, -0.128))
	drum.name = "Drum"
	Build.cylinder(drum, 0.02, 0.02, 0.1, night, Vector3.ZERO, Vector3(0.0, 0.0, 90.0), 12)
	for k in 5:
		Build.torus(drum, 0.02, 0.046 + 0.002 * (k % 2), rope, Vector3(-0.026 + k * 0.013, 0.0, 0.0), Vector3(0.0, 0.0, 90.0), Vector3(1.0, 0.62, 1.0))
	for side: float in [-1.0, 1.0]:
		_turned(drum, [Vector3(0.0, 0.007, 0.0), Vector3(0.052, 0.007, 0.0), Vector3(0.058, 0.0, 0.0), Vector3(0.052, -0.007, 0.0), Vector3(0.0, -0.007, 0.0)], gold, 20, Vector3(0.04 * side, 0.0, 0.0), Vector3(0.0, 0.0, 90.0))
		for k in 5:
			var a := k * TAU / 5.0
			Build.cylinder(drum, 0.011, 0.011, 0.018, night, Vector3(0.04 * side, cos(a) * 0.035, sin(a) * 0.035), Vector3(0.0, 0.0, 90.0), 9)
	Build.rope(drum, [Vector3(0.05, 0.0, 0.0), Vector3(0.062, 0.0, 0.0), Vector3(0.066, 0.026, 0.0), Vector3(0.066, 0.046, 0.0)], [0.008, 0.008, 0.007, 0.007], gold, 7, 2)
	_turned(drum, [Vector3(0.008, 0.02, 0.0), Vector3(0.012, 0.012, 0.0), Vector3(0.012, -0.012, 0.0), Vector3(0.008, -0.02, 0.0)], rose, 10, Vector3(0.082, 0.046, 0.0), Vector3(0.0, 0.0, 90.0))
	for side: float in [-1.0, 1.0]:
		_side(g, [Vector2(0.104, 0.066), Vector2(0.152, 0.066), Vector2(0.14, -0.008), Vector2(0.116, -0.008)], 0.009, plum, 0.0285 * side, 0.003)
	# A tassel on the grip.
	var tassel := Build.pivot(g, Vector3(0.0, -0.096, 0.036), Vector3(-10.0, 0.0, 0.0))
	Build.sphere(tassel, 0.0125, gold, Vector3(0.0, -0.008, 0.0), Vector3.ONE, 9)
	_turned(tassel, [Vector3(0.007, -0.012, 0.0), Vector3(0.0135, -0.024, 0.0), Vector3(0.0165, -0.066, 0.002), Vector3(0.0, -0.062, 0.0)], rose, 15)
	_cat_sight(g, 0.212, 0.045, 0.12, gold, rose)
	var load := Build.pivot(g, Vector3(0.0, 0.118, -0.315))
	load.name = "Load"
	var claw := paw()
	claw.scale = Vector3.ONE * 0.82
	claw.rotation_degrees.z = 180.0  # (so that no claw is in the way when she takes aim)
	load.add_child(claw)
	_mark(g, "Muzzle", Vector3(0.0, 0.118, -0.32))
	_mark(g, "Fore", Vector3(0.0, -0.05, -0.128))
	return g


## The hook itself: a cat's paw that points along -Z, with a golden ring for the
## rope at its back and three curved golden claws.
static func paw() -> Node3D:
	var paw := Node3D.new()
	var fur := Mat.pair(Pal.PLUM)
	var pale := Mat.pair(Pal.CREAM)
	var gold := Mat.pair(GOLD)
	var rose := Mat.pair(Pal.ROSE)
	Build.sphere(paw, 0.062, fur, Vector3.ZERO, Vector3(1.0, 0.94, 1.1), 14)
	_along(paw, [Vector3(0.034, -0.044, 0.0), Vector3(0.044, -0.052, 0.0), Vector3(0.044, -0.064, 0.0), Vector3(0.032, -0.072, 0.0), Vector3(0.0, -0.074, 0.0)], gold, 0.0, 16)
	Build.torus(paw, 0.011, 0.02, gold, Vector3(0.0, 0.0, 0.086), Vector3(0.0, 0.0, 90.0))
	# The soft pad in the middle of it.
	Build.sphere(paw, 0.028, rose, Vector3(0.0, 0.0, -0.052), Vector3(1.0, 1.0, 0.75), 11)
	for k in 3:
		var toe := Build.pivot(paw, Vector3.ZERO, Vector3(0.0, 0.0, k * 120.0))
		Build.sphere(toe, 0.033, fur, Vector3(0.0, 0.047, -0.045), Vector3(1.0, 1.0, 1.15), 11)
		Build.sphere(toe, 0.023, pale, Vector3(0.0, 0.053, -0.067), Vector3.ONE, 9)
		Build.rope(toe, [Vector3(0.0, 0.058, -0.074), Vector3(0.0, 0.078, -0.102), Vector3(0.0, 0.074, -0.13), Vector3(0.0, 0.054, -0.147)], [0.0135, 0.0125, 0.0095, 0.004], gold, 8, 4)
	Build.bake(paw)
	return paw


# ------------------------------------------------------------ parts they share

## The grip that her hand goes round, leaning back a little, with a medal on each side.
static func _grip(g: Node3D, mat: Material, pale: Material) -> void:
	_side(g, [Vector2(0.026, 0.044), Vector2(0.016, -0.012), Vector2(0.004, -0.08), Vector2(-0.008, -0.096), Vector2(-0.056, -0.09), Vector2(-0.062, -0.076), Vector2(-0.046, -0.01), Vector2(-0.044, 0.044)],
			0.046, mat, 0.0, 0.013)
	_side(g, [Vector2(0.002, -0.082), Vector2(-0.006, -0.1), Vector2(-0.058, -0.094), Vector2(-0.062, -0.076)], 0.054, pale, 0.0, 0.006)
	for side: float in [-1.0, 1.0]:
		Build.cylinder(g, 0.014, 0.014, 0.006, pale, Vector3(0.0235 * side, -0.052, 0.027), Vector3(0.0, 0.0, 90.0), 12)


static func _trigger(g: Node3D, guard: Material, lever: Material) -> void:
	Build.rope(g, [Vector3(0.0, 0.026, -0.018), Vector3(0.0, -0.018, -0.022), Vector3(0.0, -0.03, -0.046), Vector3(0.0, -0.02, -0.072), Vector3(0.0, 0.02, -0.078)], [0.0075, 0.0075, 0.0075, 0.0075, 0.0075], guard, 7, 3)
	Build.rope(g, [Vector3(0.0, 0.026, -0.04), Vector3(0.0, 0.006, -0.044), Vector3(0.0, -0.012, -0.036)], [0.0085, 0.0085, 0.0065], lever, 7, 3)


## The ring she looks through, at `height`, with the ears of a cat. Its post stands at `foot`.
static func _cat_sight(g: Node3D, height: float, behind: float, foot: float, mat: Material, inner: Material) -> void:
	var at := Vector3(0.0, height, behind)
	Build.box(g, Vector3(0.016, height - 0.034 - foot, 0.026), mat, Vector3(0.0, (height - 0.034 + foot) * 0.5, behind))
	Build.box(g, Vector3(0.028, 0.012, 0.044), mat, Vector3(0.0, foot + 0.006, behind))
	Build.torus(g, 0.029, 0.038, mat, at, Vector3(90.0, 0.0, 0.0))
	for side: float in [-1.0, 1.0]:
		var turn := -38.0 * side
		var root := at + Vector3(sin(deg_to_rad(-turn)), cos(deg_to_rad(turn)), 0.0) * 0.032
		Build.plate(g, [Vector2(-0.0155, 0.0), Vector2(0.0155, 0.0), Vector2(0.003 * side, 0.03)], 0.01, mat, root, Vector3(0.0, 0.0, turn), 0.002)
		Build.plate(g, [Vector2(-0.008, 0.005), Vector2(0.008, 0.005), Vector2(0.002 * side, 0.021)], 0.012, inner, root, Vector3(0.0, 0.0, turn), 0.001)
	_mark(g, "Sight", at)


static func _paw_print(g: Node3D, at: Vector3, turn: float, big: float, mat: Material) -> void:
	var p := Build.pivot(g, at, Vector3(0.0, turn, 0.0))
	Build.sphere(p, 0.013 * big, mat, Vector3(0.0, -0.005, 0.0) * big, Vector3(1.15, 0.95, 0.3), 10)
	for k in 3:
		Build.sphere(p, 0.0065 * big, mat, Vector3((k - 1) * 0.0135, 0.014 if k == 1 else 0.009, 0.0) * big, Vector3(0.9, 1.15, 0.35), 8)


static func _screw(g: Node3D, at: Vector3, mat: Material) -> void:
	Build.sphere(g, 0.0075, mat, at, Vector3(0.5, 1.0, 1.0), 8)


## A board cut to this side view: its corners as Vector2(forward, up).
static func _side(g: Node3D, outline: Array, thick: float, mat: Material, aside: float, bevel: float) -> MeshInstance3D:
	return Build.plate(g, outline, thick, mat, Vector3(aside, 0.0, 0.0), Vector3(0.0, 90.0, 0.0), bevel)


## Something turned on a lathe, lying along the barrel: its profile from the
## front to the back as Vector3(radius, how far forward, 0), `up` metres up.
static func _along(g: Node3D, profile: Array, mat: Material, up: float, sides: int, at := Vector3.ZERO) -> MeshInstance3D:
	return Build.lathe(g, profile, mat, at + Vector3(0.0, up, 0.0), Vector3(-90.0, 0.0, 0.0), sides)


static func _turned(g: Node3D, profile: Array, mat: Material, sides: int, at := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	return Build.lathe(g, profile, mat, at, rot, sides)


static func _mark(g: Node3D, what: String, at: Vector3) -> void:
	var mark := Build.pivot(g, at)
	mark.name = what
