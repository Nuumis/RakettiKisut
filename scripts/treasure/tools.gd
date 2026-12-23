extends RefCounted
## The things of a treasure hunter, for her hand, for the little pictures and for the ground.

const Clay := preload("res://scripts/clay.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")

const Cloth := preload("res://scripts/cloth.gd")
const Pal := preload("res://scripts/pal.gd")

const FLAG := 0.64
const SIGNS := {"twigs": "treasure_twigs", "stones": "treasure_stones", "flowers": "treasure_flowers"}


## After the great treasure her spade is of gold.
const GOLDEN := {"iron": [Color("ffd75e"), Color("d1932f")], "edge": [Color("fff0a8"), Color("e8b84a")], "gold": [Color("da2c38"), Color("a31f33")]}


static func _spade_paint() -> Dictionary:
	return GOLDEN if Game.extra.get("statue") is Dictionary else {}


## The spade alone: it stands on the tip of its blade, 0.67 m high.
static func spade() -> Node3D:
	var node := Node3D.new()
	Clay.still(node, "treasure_spade", _spade_paint())
	return node


## The spade as she carries it, blade ahead: the hand is at (0, 0, 0).
static func spade_in_hand() -> Node3D:
	var node := Node3D.new()
	var tilt := Basis(Vector3.RIGHT, deg_to_rad(64.0))
	Clay.still(node, "treasure_spade", _spade_paint(), tilt * Vector3(0.0, -0.42, 0.0) + Vector3(0.0, -0.02, 0.0), Vector3(64.0, 0.0, 0.0))
	return node


static func map_in_hand() -> Node3D:
	var node := Node3D.new()
	Clay.still(node, "treasure_map", {}, Vector3(0.0, -0.02, -0.03), Vector3(0.0, 78.0, 0.0), Vector3.ONE * 0.92)
	return node


## The rolled map bigger, for its picture.
static func map_roll() -> Node3D:
	var node := Node3D.new()
	Clay.still(node, "treasure_map", {}, Vector3.ZERO, Vector3(0.0, 0.0, 24.0))
	return node


## A torn half of a map that lies on the ground, a little curled.
static func map_piece() -> Node3D:
	var node := Node3D.new()
	var paper := Mat.pair([Color("f6e4ae"), Color("cfa968")])
	var ink := Mat.pair([Color("da2c38"), Color("a31f33")])
	var sheet := [Vector2(-0.26, -0.17), Vector2(-0.10, -0.19), Vector2(0.20, -0.18), Vector2(0.14, -0.09), Vector2(0.22, -0.02), Vector2(0.13, 0.06), Vector2(0.19, 0.17), Vector2(-0.05, 0.19), Vector2(-0.24, 0.18), Vector2(-0.27, 0.02)]
	Build.plate(node, sheet, 0.012, paper, Vector3(0.0, 0.03, 0.0), Vector3(-90.0, 0.0, 0.0), 0.003)
	Build.cylinder(node, 0.022, 0.022, 0.35, paper, Vector3(-0.255, 0.045, 0.0), Vector3(90.0, 0.0, 0.0), 10)
	for turn: float in [-42.0, 42.0]:
		Build.plate(node, [Vector2(-0.075, -0.013), Vector2(0.075, -0.016), Vector2(0.078, 0.013), Vector2(-0.072, 0.015)], 0.006, ink, Vector3(-0.02, 0.038, 0.03), Vector3(-90.0, turn, 0.0), 0.001)
	for k in 3:
		Build.plate(node, [Vector2(-0.020, -0.008), Vector2(0.020, -0.008), Vector2(0.020, 0.008), Vector2(-0.020, 0.008)], 0.006, ink, Vector3(0.06 + 0.02 * k, 0.038, -0.02 - 0.05 * k), Vector3(-90.0, 60.0 - 14.0 * k, 0.0), 0.001)
	Build.bake(node, true)
	return node


## A bottle with a map in it, as the sea brings it: it lies along x with its neck to the right, 0.44 m long.
static func bottle() -> Node3D:
	var node := Node3D.new()
	Clay.still(node, "treasure_map", {}, Vector3(-0.045, 0.0, 0.0), Vector3(20.0, 0.0, 0.0), Vector3(0.86, 1.25, 1.25))
	var solid := Node3D.new()
	node.add_child(solid)
	Build.cylinder(solid, 0.027, 0.031, 0.060, Mat.pair([Color("d8b184"), Color("a97f56")]), Vector3(0.222, 0.0, 0.0), Vector3(0.0, 0.0, -90.0), 12)
	# A red ribbon tight round its neck, with a bow on top.
	var red := Mat.pair([Color("da2c38"), Color("a31f33")])
	Build.lathe(solid, [Vector3(0.030, -0.016, 0.0), Vector3(0.0385, -0.012, 0.0), Vector3(0.0375, 0.0, 0.0), Vector3(0.0385, 0.012, 0.0), Vector3(0.030, 0.016, 0.0)], red, Vector3(0.160, 0.0, 0.0), Vector3(0.0, 0.0, -90.0))
	Build.sphere(solid, 0.013, red, Vector3(0.160, 0.040, 0.0), Vector3.ONE, 8)
	for side: float in [-1.0, 1.0]:
		Build.sphere(solid, 0.024, red, Vector3(0.160, 0.050, 0.028 * side), Vector3(0.55, 0.62, 1.0), 10)
		Build.rope(solid, [Vector3(0.160, 0.040, 0.006 * side), Vector3(0.140, 0.034, 0.034 * side), Vector3(0.128, -0.004, 0.058 * side)], [0.009, 0.008, 0.010], red, 6, 3)
	Build.bake(solid, true)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/treasure_glass.gdshader")
	paint.set_shader_parameter("tint", Color(0.50, 0.80, 0.66))
	paint.set_shader_parameter("body", 0.34)
	paint.set_shader_parameter("outline", 1.0)
	var glass := Build.lathe(node, [Vector3(0.036, 0.215, 0.0), Vector3(0.036, 0.200, 0.0), Vector3(0.030, 0.190, 0.0), Vector3(0.031, 0.140, 0.0), Vector3(0.060, 0.105, 0.0), Vector3(0.078, 0.060, 0.0), Vector3(0.079, -0.165, 0.0),
			Vector3(0.066, -0.190, 0.0), Vector3(0.0, -0.182, 0.0)], paint)
	glass.rotation_degrees = Vector3(0.0, 0.0, -90.0)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## A crooked birch stick with the captain's little red flag, taller than she is: it is seen over the bushes and the high grass.
static func pole(by_night := false) -> Node3D:
	var node := Node3D.new()
	var bark := Mat.pair([Color("fbf4dc"), Color("cdbf9c")])
	var dark := Mat.pair([Color("5a3a2c"), Color("43291f")])
	var solid := Node3D.new()
	node.add_child(solid)
	var line := [Vector3(0.0, -0.08, 0.0), Vector3(0.022, 0.42, 0.008), Vector3(-0.012, 0.90, -0.010), Vector3(0.012, 1.34, 0.0), Vector3(0.0, 1.74, 0.0)]
	Build.rope(solid, line, [0.030, 0.026, 0.024, 0.021, 0.015], bark, 8, 4)
	for k in 5:
		var h: float = [0.18, 0.45, 0.66, 0.98, 1.22][k]
		Build.sphere(solid, 0.012, dark, Vector3(0.010 + 0.012 * sin(h * 9.0), h, 0.022 if k % 2 else -0.020), Vector3(1.5, 0.45, 0.8), 6)
	Build.torus(solid, 0.014, 0.030, Mat.pair(Pal.YELLOW), Vector3(0.002, 1.90, 0.0))
	Build.torus(solid, 0.016, 0.030, Mat.pair(Pal.YELLOW), Vector3(0.012, 1.40, 0.0))
	if by_night:
		# A small lantern on a bent twig, so that one sees it in the dark.
		Build.rope(solid, [Vector3(0.0, 1.32, 0.0), Vector3(-0.10, 1.44, 0.0), Vector3(-0.20, 1.43, 0.0), Vector3(-0.235, 1.36, 0.0)], [0.012, 0.010, 0.009, 0.007], bark, 6, 4)
		Build.lathe(solid, [Vector3(0.040, 0.0, 0.0), Vector3(0.105, 0.045, 0.0), Vector3(0.130, 0.14, 0.0), Vector3(0.105, 0.235, 0.0), Vector3(0.040, 0.28, 0.0)], Mat.glow(Color("ffd98a")), Vector3(-0.235, 1.05, 0.0))
		for h: float in [1.045, 1.335]:
			Build.torus(solid, 0.026, 0.048, dark, Vector3(-0.235, h, 0.0))
	Build.bake(solid, true)
	var flag := Cloth.flag("cat")
	flag.scale = Vector3.ONE * FLAG
	flag.position = Vector3(0.014, 1.905, 0.0)
	node.add_child(flag)
	return node


static func sign_of(kind: String) -> Node3D:
	var node := Node3D.new()
	Clay.still(node, SIGNS.get(kind, "treasure_twigs"))
	return node


## A chest; its lid is the child "Lid", which opens when it turns back (rotation.x).
static func chest(colors := {}) -> Node3D:
	var node := Node3D.new()
	Clay.still(node, "treasure_chest", colors)
	var lid := Node3D.new()
	lid.name = "Lid"
	lid.position = Vector3(0.0, 0.208, 0.146)
	node.add_child(lid)
	Clay.still(lid, "treasure_chest_lid", colors)
	return node


static func open_chest() -> Node3D:
	var node := chest()
	(node.get_node(^"Lid") as Node3D).rotation_degrees.x = 100.0
	return node


## The three signs and the bottle in a row, for a picture (studio.gd).
static func sample() -> Node3D:
	var node := Node3D.new()
	var x := -1.1
	for kind: String in SIGNS:
		var one := sign_of(kind)
		one.position.x = x
		node.add_child(one)
		x += 1.0
	var stick := pole()
	stick.position = Vector3(1.9, 0.0, 0.0)
	node.add_child(stick)
	var there := bottle()
	there.position = Vector3(0.35, 0.10, 0.75)
	node.add_child(there)
	return node
