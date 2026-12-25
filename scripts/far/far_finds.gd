extends RefCounted
## What she digs up on the other planets (far_digs.gd): one kind on each. She may have many of them, and every kiosk
## buys them. items.gd takes ITEMS in with all other things.
##
##     const Finds := preload("res://scripts/far/far_finds.gd")
##     Finds.on_planet(6)            "mars_rock": what lies in the ground of Mars
##     Finds.model("mars_rock")      stands on y = 0, faces -Z, about 0.2 m high

const Build := preload("res://scripts/build.gd")
const Mat := preload("res://scripts/mat.gd")
const Pal := preload("res://scripts/pal.gd")

const ITEMS := {
	"glow_shroom": {"name": "Valosieni", "desc": "Hohtaa pimeässä kuin pieni lamppu.", "sell": 7, "stack": true, "photo": [20, -8, "res://scripts/far/far_finds.gd:glow_shroom"]},
	"ring_stone": {"name": "Rengaskivi", "desc": "Aivan kuin pikkuruinen planeetta.", "sell": 7, "stack": true, "photo": [15, -14, "res://scripts/far/far_finds.gd:ring_stone"]},
	"pearl": {"name": "Helmi", "desc": "Meri on hionut sen sileäksi.", "sell": 9, "stack": true, "photo": [0, -24, "res://scripts/far/far_finds.gd:pearl"]},
	"flower_stone": {"name": "Kukkakivi", "desc": "Kivi, joka halusi kukaksi.", "sell": 6, "stack": true, "photo": [12, -10, "res://scripts/far/far_finds.gd:flower_stone"]},
	"mars_rock": {"name": "Marsin kivi", "desc": "Sen sisällä kiiltää vihreää.", "sell": 7, "stack": true, "photo": [25, -12, "res://scripts/far/far_finds.gd:mars_rock"]},
	"monkey_idol": {"name": "Apinapatsas", "desc": "Se hymyilee aina yhtä leveästi.", "sell": 9, "stack": true, "photo": [16, -8, "res://scripts/far/far_finds.gd:monkey_idol"]},
	"old_key": {"name": "Vanha avain", "desc": "Mihinkähän oveen se käy?", "sell": 5, "stack": true, "photo": [10, -6, "res://scripts/far/far_finds.gd:old_key"]},
	"ice_crystal": {"name": "Jääkristalli", "desc": "Se ei sula edes taskussa.", "sell": 8, "stack": true, "photo": [20, -10, "res://scripts/far/far_finds.gd:ice_crystal"]},
	"gold_cube": {"name": "Kultakuutio", "desc": "Kaikki sivut ovat yhtä hienoja.", "sell": 8, "stack": true, "photo": [32, -24, "res://scripts/far/far_finds.gd:gold_cube"]},
	"wool_mouse": {"name": "Villahiiri", "desc": "Joku kissa on etsinyt tätä kauan.", "sell": 6, "stack": true, "photo": [60, -14, "res://scripts/far/far_finds.gd:wool_mouse"]},
	"frog_stone": {"name": "Sammakkokivi", "desc": "Istuu taskussa ihan hiljaa.", "sell": 7, "stack": true, "photo": [20, -12, "res://scripts/far/far_finds.gd:frog_stone"]},
	"amber": {"name": "Meripihka", "desc": "Sen sisällä nukkuu pieni lehti.", "sell": 8, "stack": true, "photo": [18, -10, "res://scripts/far/far_finds.gd:amber"]},
}

## The number of the planet (2: the mushroom planet ... 13: the forest planet): its find.
const PLANETS := {2: "glow_shroom", 3: "ring_stone", 4: "pearl", 5: "flower_stone", 6: "mars_rock", 7: "monkey_idol", 8: "old_key", 9: "ice_crystal", 10: "gold_cube", 11: "wool_mouse", 12: "frog_stone", 13: "amber"}

## The wood and the metal of the little chest on each planet (the paints of treasure/tools.gd, chest()).
const CHESTS := {
	2: {"wood": [Color("3f9c8c"), Color("256a68")], "wood2": [Color("378b7d"), Color("205d5c")], "iron": [Color("f4a9c0"), Color("c97690")]},
	3: {"wood": [Color("c9584f"), Color("93383a")], "wood2": [Color("b84d46"), Color("833133")], "iron": [Color("eef3f6"), Color("b7c6d4")]},
	4: {"wood": [Color("4f93a0"), Color("2f6675")], "wood2": [Color("44848f"), Color("295a68")]},
	5: {"wood": [Color("ee9fb4"), Color("c2708c")], "wood2": [Color("e18fa6"), Color("b1627e")], "iron": [Color("fff3e6"), Color("d9bfb4")]},
	6: {"wood": [Color("d9774a"), Color("a34d31")], "wood2": [Color("c96a40"), Color("93432a")], "iron": [Color("9fd48a"), Color("659a5c")]},
	7: {"wood": [Color("5f8f57"), Color("3e6641")], "wood2": [Color("54814d"), Color("365a3a")], "iron": [Color("f2c94c"), Color("c99a2e")]},
	8: {"wood": [Color("6b8f4e"), Color("466636")], "wood2": [Color("5f8145"), Color("3d5a2f")], "iron": [Color("ee8a8a"), Color("c9606a")]},
	9: {"wood": [Color("7fa9cf"), Color("4f749f")], "wood2": [Color("7199bf"), Color("466990")], "iron": [Color("f7fbff"), Color("bccfe2")]},
	10: {"wood": [Color("f2c94c"), Color("c99a2e")], "wood2": [Color("e3b83c"), Color("b58926")], "iron": [Color("da2c38"), Color("a31f33")]},
	11: {"wood": [Color("a98bd0"), Color("7559a0")], "wood2": [Color("9a7cc2"), Color("694e92")], "iron": [Color("f4f0bb"), Color("d9c88f")]},
	12: {"wood": [Color("6fb7b0"), Color("468887")], "wood2": [Color("63a7a1"), Color("3d7a7a")], "iron": [Color("fff3c4"), Color("d9c48a")]},
	13: {"wood": [Color("c9733c"), Color("935029")], "wood2": [Color("b96735"), Color("834624")], "iron": [Color("f2c94c"), Color("c99a2e")]},
}


static func on_planet(number: int) -> String:
	return PLANETS.get(number, "")


static func has(id: String) -> bool:
	return ITEMS.has(id)


## One of them to look at.
static func model(id: String) -> Node3D:
	match id:
		"glow_shroom": return glow_shroom()
		"ring_stone": return ring_stone()
		"pearl": return pearl()
		"flower_stone": return flower_stone()
		"mars_rock": return mars_rock()
		"monkey_idol": return monkey_idol()
		"old_key": return old_key()
		"ice_crystal": return ice_crystal()
		"gold_cube": return gold_cube()
		"frog_stone": return frog_stone()
		"amber": return amber()
	return wool_mouse()


static func glow_shroom() -> Node3D:
	var node := Node3D.new()
	Build.lathe(node, [Vector3(0.018, 0.115, 0.0), Vector3(0.020, 0.07, 0.0), Vector3(0.030, 0.02, 0.0), Vector3(0.022, 0.0, 0.0), Vector3(0.0, 0.0, 0.0)], Mat.pair(Pal.CREAM))
	Build.lathe(node, [Vector3(0.0, 0.190, 0.0), Vector3(0.045, 0.180, 0.0), Vector3(0.082, 0.145, 0.0), Vector3(0.094, 0.105, 0.0), Vector3(0.075, 0.098, 0.0), Vector3(0.0, 0.110, 0.0)], Mat.glow(Color("6fe0c4")))
	for spot: Array in [[Vector3(0.0, 0.186, -0.03), 0.020], [Vector3(0.055, 0.160, -0.045), 0.015], [Vector3(-0.058, 0.150, -0.042), 0.017], [Vector3(0.02, 0.170, 0.055), 0.017]]:
		Build.sphere(node, spot[1], Mat.glow(Color("fff6c8")), spot[0], Vector3(1.0, 0.6, 1.0), 8)
	return node


static func ring_stone() -> Node3D:
	var node := Node3D.new()
	Build.sphere(node, 0.075, Mat.pair([Color("d8604f"), Color("a03f3d")]), Vector3(0.0, 0.10, 0.0), Vector3(1.0, 0.95, 1.0), 14)
	Build.torus(node, 0.100, 0.138, Mat.pair([Color("fbeecb"), Color("d8c39a")]), Vector3(0.0, 0.10, 0.0), Vector3(20.0, 0.0, 16.0)).scale.y = 0.28
	return node


static func pearl() -> Node3D:
	var node := Node3D.new()
	var shell := Mat.pair([Color("f6c6b8"), Color("d1958d")])
	for k in 7:
		var a := deg_to_rad(-66.0 + 22.0 * k)
		Build.sphere(node, 0.05, shell, Vector3(sin(a) * 0.062, 0.020, 0.045 - cos(a) * 0.080), Vector3(0.42, 0.32, 1.05), 8).rotation.y = -a
	Build.sphere(node, 0.052, Mat.pair([Color("fffaf0"), Color("d9d2ea")]), Vector3(0.0, 0.072, -0.015), Vector3.ONE, 14)
	Build.sphere(node, 0.012, Mat.glow(Color("ffffff")), Vector3(-0.020, 0.100, -0.050), Vector3.ONE, 6)
	return node


static func flower_stone() -> Node3D:
	var node := Node3D.new()
	for k in 5:
		var a := TAU * k / 5.0
		Build.sphere(node, 0.052, Mat.pair([Color("f6aec4"), Color("cf7f9c")]), Vector3(sin(a) * 0.056, 0.10 + cos(a) * 0.056, 0.0), Vector3(1.0, 1.0, 0.52), 10)
	Build.sphere(node, 0.030, Mat.pair(Pal.YELLOW), Vector3(0.0, 0.10, -0.018), Vector3(1.0, 1.0, 0.7), 8)
	return node


static func mars_rock() -> Node3D:
	var node := Node3D.new()
	var red := Mat.pair([Color("d9693f"), Color("9c4129")])
	Build.sphere(node, 0.085, red, Vector3(0.0, 0.078, 0.0), Vector3(1.1, 0.92, 0.95), 6)
	Build.sphere(node, 0.050, red, Vector3(0.062, 0.045, -0.035), Vector3.ONE, 5)
	for spot: Vector3 in [Vector3(-0.030, 0.110, -0.062), Vector3(0.028, 0.080, -0.082), Vector3(-0.068, 0.062, -0.042), Vector3(0.020, 0.142, -0.030)]:
		Build.sphere(node, 0.015, Mat.glow(Color("a6f08c")), spot, Vector3.ONE, 5)
	return node


static func monkey_idol() -> Node3D:
	var node := Node3D.new()
	var gold := Mat.pair([Color("f0bd4a"), Color("b47a2a")])
	var pale := Mat.pair([Color("ffe3a0"), Color("d9ac5c")])
	Build.cylinder(node, 0.056, 0.066, 0.030, Mat.pair(Pal.MOSS), Vector3(0.0, 0.015, 0.0), Vector3.ZERO, 12)
	Build.sphere(node, 0.050, gold, Vector3(0.0, 0.066, 0.0), Vector3(1.0, 0.95, 0.85), 10)
	Build.sphere(node, 0.060, gold, Vector3(0.0, 0.150, 0.0), Vector3(1.05, 0.95, 0.9), 12)
	Build.sphere(node, 0.042, pale, Vector3(0.0, 0.134, -0.028), Vector3(1.15, 0.75, 0.85), 10)
	Build.rope(node, [Vector3(-0.030, 0.136, -0.058), Vector3(0.0, 0.120, -0.066), Vector3(0.030, 0.136, -0.058)], [0.004, 0.005, 0.004], Mat.pair(Pal.DARK), 6, 4)
	for side: float in [-1.0, 1.0]:
		Build.sphere(node, 0.026, pale, Vector3(0.066 * side, 0.156, 0.0), Vector3(1.0, 1.0, 0.45), 8)
		Build.sphere(node, 0.009, Mat.pair(Pal.DARK), Vector3(0.021 * side, 0.170, -0.052), Vector3.ONE, 6)
		Build.sphere(node, 0.018, gold, Vector3(0.036 * side, 0.074, -0.034), Vector3.ONE, 6)
	return node


static func old_key() -> Node3D:
	var node := Node3D.new()
	var brass := Mat.pair([Color("d9a441"), Color("96682a")])
	Build.torus(node, 0.030, 0.052, brass, Vector3(0.0, 0.162, 0.0), Vector3(90.0, 0.0, 0.0))
	Build.cylinder(node, 0.011, 0.011, 0.130, brass, Vector3(0.0, 0.065, 0.0), Vector3.ZERO, 8)
	Build.box(node, Vector3(0.040, 0.016, 0.014), brass, Vector3(0.024, 0.012, 0.0))
	Build.box(node, Vector3(0.028, 0.016, 0.014), brass, Vector3(0.018, 0.042, 0.0))
	Build.sphere(node, 0.017, Mat.pair(Pal.ROSE), Vector3(0.0, 0.162, 0.0), Vector3(1.0, 1.0, 0.6), 8)
	return node


static func ice_crystal() -> Node3D:
	var node := Node3D.new()
	var ice := Mat.pair([Color("dcf4ff"), Color("8fbfe6")])
	for one: Array in [[0.034, 0.21, 0.0, 0.0], [0.025, 0.145, 24.0, 0.030], [0.023, 0.125, -28.0, -0.030], [0.018, 0.09, 42.0, 0.042]]:
		var tall: float = one[1]
		var stem := Build.pivot(node, Vector3(one[3], 0.0, 0.0), Vector3(8.0 if one[2] > 0.0 else -8.0, 0.0, -float(one[2])))
		Build.cylinder(stem, one[0], one[0] * 0.8, tall * 0.7, ice, Vector3(0.0, tall * 0.35, 0.0), Vector3.ZERO, 6)
		Build.cylinder(stem, 0.0, one[0], tall * 0.3, ice, Vector3(0.0, tall * 0.85, 0.0), Vector3.ZERO, 6)
	Build.sphere(node, 0.010, Mat.glow(Color("ffffff")), Vector3(-0.012, 0.13, -0.032), Vector3(0.7, 2.2, 0.7), 6)
	return node


static func gold_cube() -> Node3D:
	var node := Node3D.new()
	var gold := Mat.pair([Color("ffd75e"), Color("cf9532")])
	Build.box(node, Vector3.ONE * 0.135, gold, Vector3(0.0, 0.070, 0.0))
	for k in 4:
		var turned := Build.pivot(node, Vector3(0.0, 0.070, 0.0), Vector3(0.0, 90.0 * k, 0.0))
		Build.box(turned, Vector3(0.066, 0.066, 0.012), Mat.pair(Pal.RED), Vector3(0.0, 0.0, -0.068))
	Build.box(node, Vector3(0.066, 0.012, 0.066), Mat.pair(Pal.RED), Vector3(0.0, 0.138, 0.0))
	return node


static func wool_mouse() -> Node3D:
	var node := Node3D.new()
	var wool := Mat.pair([Color("b7a5dc"), Color("8470b0")])
	Build.sphere(node, 0.062, wool, Vector3(0.0, 0.058, 0.012), Vector3(0.95, 0.90, 1.35), 12)
	Build.sphere(node, 0.040, wool, Vector3(0.0, 0.052, -0.076), Vector3(0.9, 0.9, 1.2), 10)
	Build.sphere(node, 0.010, Mat.pair(Pal.ROSE), Vector3(0.0, 0.056, -0.122), Vector3.ONE, 6)
	for side: float in [-1.0, 1.0]:
		Build.sphere(node, 0.030, Mat.pair(Pal.PINK), Vector3(0.036 * side, 0.108, -0.045), Vector3(1.0, 1.0, 0.35), 10)
		Build.sphere(node, 0.008, Mat.pair(Pal.DARK), Vector3(0.020 * side, 0.072, -0.104), Vector3.ONE, 6)
	Build.rope(node, [Vector3(0.0, 0.05, 0.09), Vector3(0.03, 0.035, 0.14), Vector3(-0.02, 0.045, 0.18), Vector3(0.02, 0.08, 0.21)], [0.010, 0.009, 0.008, 0.005], Mat.pair(Pal.ROSE), 6, 4)
	return node


## A smooth stone that looks like a frog.
static func frog_stone() -> Node3D:
	var node := Node3D.new()
	var green := Mat.pair([Color("86c08a"), Color("568a66")])
	Build.sphere(node, 0.085, green, Vector3(0.0, 0.060, 0.0), Vector3(1.1, 0.72, 1.0), 14)
	Build.rope(node, [Vector3(-0.042, 0.062, -0.076), Vector3(0.0, 0.050, -0.088), Vector3(0.042, 0.062, -0.076)], [0.004, 0.005, 0.004], Mat.pair(Pal.DARK), 6, 4)
	for side: float in [-1.0, 1.0]:
		Build.sphere(node, 0.028, green, Vector3(0.042 * side, 0.118, -0.034), Vector3.ONE, 10)
		Build.sphere(node, 0.014, Mat.pair(Pal.DARK), Vector3(0.044 * side, 0.122, -0.054), Vector3(1.0, 1.0, 0.7), 8)
		Build.sphere(node, 0.026, green, Vector3(0.074 * side, 0.020, -0.040), Vector3(1.1, 0.6, 1.3), 8)
	return node


## A drop of amber with a little leaf in it.
static func amber() -> Node3D:
	var node := Node3D.new()
	Build.lathe(node, [Vector3(0.0, 0.190, 0.0), Vector3(0.030, 0.165, 0.0), Vector3(0.062, 0.115, 0.0), Vector3(0.074, 0.070, 0.0), Vector3(0.060, 0.025, 0.0), Vector3(0.030, 0.004, 0.0), Vector3(0.0, 0.0, 0.0)], Mat.pair([Color("ffb63f"), Color("d07c24")]))
	Build.sphere(node, 0.030, Mat.glow(Color("a85a1f")), Vector3(0.004, 0.078, -0.062), Vector3(0.62, 1.2, 0.35), 8)
	Build.sphere(node, 0.012, Mat.glow(Color("fff1b8")), Vector3(-0.030, 0.118, -0.050), Vector3(0.7, 1.8, 0.6), 6)
	return node


## All of them, for a picture (studio.gd).
static func sample() -> Dictionary:
	var all := {}
	for id: String in ITEMS:
		all[id] = model(id)
	return all
