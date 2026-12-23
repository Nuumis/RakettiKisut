extends "res://scripts/open_house.gd"
## The windmill of Jauho: a white tower with a red cap and four great sails on a low white house, where the machine of
## the mill turns at one end and the oven of the bakery glows at the other. Its front (-Z) looks at the road and the
## village; the tower is over its left half (-X), the oven is at the right.
##
## The sails, the shafts and the wheels turn together, faster while there is grain between the stones: `busy_for`.

const Wares := preload("res://scripts/wares.gd")

const WIDE := 7.4
const DEEP := 5.4
const LOW := 0.16
const HIGH := 2.7
const RIDGE := 4.35
## The tower: where its middle is, its foot, its top and how wide it is there.
const TOWER := Vector3(-1.75, 0.0, 0.35)
const TOP := 7.5
const FOOT_WIDE := 2.05
const TOP_WIDE := 1.32
## The middle of the sails, seen from the tower, and how long they are.
const HUB := Vector3(0.0, 7.55, -1.95)
const SAIL := 3.35
## The machine: the great shaft, the spindle of the stones, and the heights of the wheels and of the stones.
const SHAFT := Vector2(-1.45, 1.15)
const SPINDLE := Vector2(-2.42, 1.15)
const WHEELS := 2.18
const STONES := 0.62
## The oven, its mouth looks toward the front; and the middle of the table.
const OVEN := Vector3(2.35, 0.0, 1.72)
const TABLE := Vector3(1.75, 0.0, -0.75)
const TABLE_HIGH := 0.45

const WHITE := [Color("f7efdf"), Color("cfc0b4")]
const RED := [Color("c1503b"), Color("8a3733")]
const FLOUR := [Color("fffaf0"), Color("ddd0c0")]
const GRAIN := [Color("e8bf66"), Color("b98a40")]

var sails: Node3D
var great: Node3D      # the shaft with the great wheel
var small: Node3D      # the spindle of the stones
var glow: MeshInstance3D
var speed := 0.35
var busy_for := 0.0
var _turned := 0.0


func _build() -> void:
	b = Building.new(41)
	b.room(WIDE, DEEP, LOW, HIGH)
	var way := b.hole("front", 0.35, LOW, 1.7, 2.05, 0.6)
	var panes := [b.hole("front", 2.55, 1.05, 0.85, 0.85), b.hole("front", -2.6, 1.05, 0.7, 0.85, 1.0), b.hole("left", 0.2, 1.05, 0.8, 0.85), b.hole("right", -0.9, 1.05, 0.95, 0.85), b.hole("back", 0.4, 1.1, 0.9, 0.8)]
	b.gable_roof(RIDGE, RED, {"along": "x", "bell": 0.13, "sag": 0.10, "over": 0.36, "ends": 0.4})
	b.foot(Building.STONE, 1.1)
	b.walls("plaster", WHITE)
	b.part("front")
	b.casing(b.on("front"), way, 0.15, 0.09, Building.TIMBER, false)
	b.steps(b.on("front", float(way["x"])), LOW, 2.1, Building.STONE_WARM)
	var red := [Color("a5402f"), Color("7a2b2b")]
	for s: float in [-1.0, 1.0]:
		var hinge := Building.shift(b.on("front"), float(way["x"]) - s * 0.92, LOW + 0.03, 0.07, Vector3(0.0, -s * 165.0, 0.0))
		b.door_leaf(hinge, s * 0.84, 1.92, red, 0.55, 1.7, "heart", Building.IRON)
	for i in panes.size():
		var it: Dictionary = panes[i]
		b.window(it, [], Building.TIMBER, {"through": true, "down": 1, "across": 1, "flowers": [i % 4, (i + 2) % 4]} if i < 2 else {"through": true, "down": 1, "across": 1})
	b.part("front")
	_tower()
	_oven()
	_inside()
	b.solid_walls(0.24, 1.6)
	plot = Rect2(-WIDE * 0.5 - 0.4, -DEEP * 0.5 - 1.1, WIDE + 0.8, DEEP + 1.6)
	room = AABB(Vector3(-WIDE * 0.5 + 0.2, 0.0, -DEEP * 0.5 + 0.1), Vector3(WIDE - 0.4, 3.6, DEEP - 0.2))
	room_camera = 4.0
	lamps = [[Vector3(0.4, 2.25, 0.4), 3.6]]
	cut_room()
	cut_roof()


## The tower stands on the walls of the house; everything of it belongs to the roof, and goes with it when she is inside.
func _tower() -> void:
	b.part("roof")
	var at := Transform3D(Basis.IDENTITY, TOWER)
	var from := 2.55
	var line := []
	for i in 7:
		var k := i / 6.0
		line.append(Vector2(lerpf(FOOT_WIDE, TOP_WIDE, k) - 0.10 * sin(k * PI), lerpf(from, TOP, k)))
	b.both(Painted.lathe(line, 28), at, WHITE)
	for row: Array in [[from + 1.55, FOOT_WIDE - 0.27, 0.09], [TOP - 0.02, TOP_WIDE + 0.05, 0.13]]:
		b.out.add(Painted.lathe([Vector2(float(row[1]) - 0.06, float(row[0]) - float(row[2])), Vector2(float(row[1]) + 0.05, float(row[0]) - float(row[2]) * 0.8), Vector2(float(row[1]) + 0.05, float(row[0]) + float(row[2]) * 0.8), Vector2(float(row[1]) - 0.06, float(row[0]) + float(row[2]))], 28), at, Building.TIMBER)
	# A gallery round it, to see far from.
	var ring := FOOT_WIDE + 0.20
	var y := from + 1.62
	b.out.add(Painted.drum(ring, ring, 0.10, 28), at * Transform3D(Basis.IDENTITY, Vector3(0.0, y, 0.0)), Building.TIMBER_PALE)
	for i in 14:
		var a := i * TAU / 14.0
		var b_ := (i + 1) * TAU / 14.0
		var p := Vector3(sin(a) * (ring - 0.08), y + 0.08, cos(a) * (ring - 0.08))
		var q := Vector3(sin(b_) * (ring - 0.08), y + 0.08, cos(b_) * (ring - 0.08))
		b.out.add(Painted.bar([p, p + Vector3(0.0, 0.52, 0.0)], 0.055, 0.055, Vector3.FORWARD, 0.008), at, WHITE)
		b.out.add(Painted.bar([p + Vector3(0.0, 0.5, 0.0), q + Vector3(0.0, 0.5, 0.0)], 0.07, 0.045, Vector3.UP, 0.008), at, RED)
		b.out.add(Painted.bar([p + Vector3(0.0, 0.26, 0.0), q + Vector3(0.0, 0.26, 0.0)], 0.04, 0.03, Vector3.UP, 0.006), at, WHITE)
		if i % 2 == 0:
			b.out.add(Painted.bar([Vector3(sin(a) * (ring - 0.55), y - 0.75, cos(a) * (ring - 0.55)), Vector3(sin(a) * (ring - 0.1), y - 0.03, cos(a) * (ring - 0.1))], 0.09, 0.09, Vector3.UP, 0.01), at, Building.TIMBER)
	# Round windows and a little door to the gallery.
	b.frame = at
	for it: Array in [[-38.0, 5.15, 0.55, 0.62], [38.0, 6.0, 0.5, 0.56], [150.0, 5.3, 0.55, 0.62], [-110.0, 5.9, 0.5, 0.56], [100.0, 5.0, 0.55, 0.62]]:
		var k: float = (float(it[1]) - from) / (TOP - from)
		b.round_window(it[0], it[1], it[2], it[3], lerpf(FOOT_WIDE, TOP_WIDE, k) - 0.10 * sin(k * PI) + 0.03, 1.0, 1.0 if it[3] < 0.6 else 0.0, {"trim": RED})
		b.part("roof")
	b.frame = Transform3D.IDENTITY
	# The cap: a boat turned upside down, with a tail and a little flag.
	b.beside(func() -> void:
		b.part("roof")
		b.round_roof(at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.05)), TOP_WIDE + 0.30, TOP, TOP + 1.55, RED, Vector2(0.0, 0.14), {"bell": -0.10}))
	b.part("roof")
	# The axle comes out of the cap, on a white block.
	b.out.add(Painted.block(Vector3(0.62, 0.62, 0.7), 0.07), at * Transform3D(Basis.IDENTITY, Vector3(0.0, HUB.y, -1.35)), WHITE)
	b.out.add(Painted.bar([Vector3(0.0, HUB.y, -1.3), Vector3(0.0, HUB.y, HUB.z + 0.1)], 0.2, 0.2, Vector3.UP, 0.04), at, Building.TIMBER)
	b.solid_post(at * Transform3D(Basis.IDENTITY, Vector3(0.0, from + 0.6, 0.0)), FOOT_WIDE * 0.9, TOP - from, "wall")
	sails = Node3D.new()
	sails.position = TOWER + HUB
	sails.rotation.x = 0.07
	var p := Painted.new()
	p.add(Painted.ball(0.24, 12, 8), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.10)), RED)
	for i in 4:
		var turn := Transform3D(Basis(Vector3.BACK, i * PI * 0.5), Vector3.ZERO)
		p.add(Painted.bar([Vector3(0.0, 0.0, 0.0), Vector3(0.0, SAIL * 0.5, -0.02), Vector3(0.0, SAIL, 0.0)], [0.15, 0.12, 0.08], [0.12, 0.10, 0.07], Vector3.FORWARD, 0.015), turn, Building.TIMBER, 0.6)
		# The lattice at one side of the arm, and the cloth on it, which stops a little before its end.
		for k in 8:
			var up := lerpf(0.72, SAIL - 0.08, k / 7.0)
			p.add(Painted.bar([Vector3(-0.10, up, -0.02), Vector3(0.72, up, 0.05)], 0.045, 0.035, Vector3.UP, 0.006), turn, WHITE)
		for x: float in [0.36, 0.71]:
			p.add(Painted.bar([Vector3(x, 0.68, 0.015 + x * 0.05), Vector3(x, SAIL - 0.04, 0.015 + x * 0.05)], 0.045, 0.035, Vector3.FORWARD, 0.006), turn, WHITE)
		var cloth := []
		for row in 6:
			var strip := []
			for col in 4:
				var u := col / 3.0
				var v := row / 5.0
				strip.append(turn * Vector3(0.05 + 0.64 * u, lerpf(0.78, SAIL - 0.42, v), -0.055 + 0.05 * u - 0.05 * sin(u * PI) * sin(v * PI)))
			cloth.append(strip)
		p.skin(cloth, [Color("fff6e2"), Color("dfcdb8")] if i % 2 else [Color("e58a76"), Color("b65b54")], false, 0.0, true)
	sails.add_child(p.shown(true))
	b.extra(sails).set_meta("side", Building.PART["roof"])


func _oven() -> void:
	b.part("back")
	var at := Transform3D(Basis.IDENTITY, OVEN + Vector3(0.0, LOW, 0.0))
	var brick := [Color("c98062"), Color("965745")]
	b.inner.add(Painted.block(Vector3(1.75, 0.62, 1.45), 0.05), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.31, 0.0)), WHITE)
	# The dome over the fire, whitewashed, with bricks round its mouth.
	b.inner.add(Painted.lathe([Vector2(0.86, 0.60), Vector2(0.88, 0.95), Vector2(0.74, 1.32), Vector2(0.46, 1.56), Vector2(0.0, 1.64)], 20), at * Transform3D(Basis.from_scale(Vector3(0.96, 1.0, 0.80)), Vector3(0.0, 0.0, 0.05)), WHITE)
	b.inner.add(Painted.block(Vector3(1.0, 0.72, 0.4), 0.05), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.96, -0.52)), WHITE)
	var mouth := []
	for i in 9:
		var a := PI * i / 8.0
		mouth.append(Vector2(cos(a) * 0.30, 0.18 + sin(a) * 0.24))
	mouth.append_array([Vector2(-0.30, 0.0), Vector2(0.30, 0.0)])
	var face := at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.66, -0.735))
	b.inner.add(Painted.relief(mouth, 0.006, 0.003), face, [Color("5b3227"), Color("3a211c")])
	for i in 9:
		var a := PI * (i + 0.5) / 9.0
		b.inner.add(Painted.block(Vector3(0.105, 0.15, 0.07), 0.015), face * Transform3D(Basis(Vector3.BACK, a - PI * 0.5), Vector3(cos(a) * 0.375, 0.18 + sin(a) * 0.315, 0.0)), Painted.tone(brick, 0.05 * (i % 3 - 1)))
	for s: float in [-1.0, 1.0]:
		for k in 2:
			b.inner.add(Painted.block(Vector3(0.15, 0.09, 0.07), 0.015), face * Transform3D(Basis.IDENTITY, Vector3(s * 0.375, 0.045 + 0.095 * k, 0.0)), Painted.tone(brick, 0.04 * k))
	b.inner.add(Painted.block(Vector3(1.05, 0.07, 0.34), 0.02), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.635, -0.80)), brick)
	# Where the wood waits, under it.
	b.inner.add(Painted.relief([Vector2(0.34, 0.06), Vector2(0.34, 0.42), Vector2(-0.34, 0.42), Vector2(-0.34, 0.06)], 0.006, 0.003), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.726)), [Color("5b3227"), Color("3a211c")])
	for k in 7:
		b.inner.add(Building.split_log_shape(true), at * Transform3D(Basis.from_euler(Vector3(0.0, 0.0, k * 0.9)).scaled_local(Vector3(0.07, 0.07, 0.24)), Vector3(-0.25 + 0.165 * (k % 4) + 0.08 * int(k / 4.0), 0.13 + 0.13 * int(k / 4.0), -0.70)), [Building.LOG_END, Building.LOG][k % 2])
	b.solid(at, Vector3(1.8, 1.5, 1.5), Vector3(0.0, 0.75, 0.0), "thing")
	b.part("roof")
	b.chimney(b.place(OVEN.x, 0.0, OVEN.z - 0.25), RIDGE + 0.7, 0.62)
	b.part("back")
	b.inner.add(Painted.bar([Vector3(0.0, 1.55, 0.1), Vector3(0.0, 2.1, 0.05), Vector3(0.0, 3.0, -0.1)], [0.6, 0.5, 0.46], 0.5, Vector3.FORWARD, 0.05, 1), at, WHITE)
	glow = Building.flames(0.34)
	glow.position = OVEN + Vector3(0.0, LOW + 0.68, -0.77)
	glow.set_meta("side", Building.PART["back"])
	b.extra(glow)


func _inside() -> void:
	var w := WIDE * 0.5
	var d := DEEP * 0.5
	for side: String in ["front", "back", "left", "right"]:
		b.inside(side, WHITE, 0.95, Building.TIMBER_PALE)
	b.inside_roof(Building.TIMBER_PALE, Building.TIMBER, 7)
	b.part("middle")
	b.deck(-w + 0.18, w - 0.18, -d + 0.02, d - 0.18, LOW, Building.TIMBER_PALE, 0.36)
	_machine()
	# The baking table, thick and floured, on four legs.
	var at := Transform3D(Basis.IDENTITY, TABLE + Vector3(0.0, LOW, 0.0))
	b.inner.add(Painted.block(Vector3(1.75, 0.08, 0.86), 0.025), at * Transform3D(Basis.IDENTITY, Vector3(0.0, TABLE_HIGH - 0.04, 0.0)), Building.TIMBER_PALE, 0.8)
	b.inner.add(Painted.block(Vector3(1.6, 0.10, 0.7), 0.02), at * Transform3D(Basis.IDENTITY, Vector3(0.0, TABLE_HIGH - 0.13, 0.0)), Building.TIMBER)
	for x: float in [-0.76, 0.76]:
		for z: float in [-0.32, 0.32]:
			b.inner.add(Painted.bar([Vector3(x, 0.0, z), Vector3(x, TABLE_HIGH - 0.1, z)], 0.09, 0.09, Vector3.FORWARD, 0.012), at, Building.TIMBER)
	b.solid(at, Vector3(1.75, TABLE_HIGH, 0.86), Vector3(0.0, TABLE_HIGH * 0.5, 0.0), "thing")
	# Shelves on the right wall: jars, a stack of plates, tins, and loaves.
	b.part("right")
	var wall := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(w - 0.24, 0.0, 0.55))
	for y: float in [1.15, 1.62]:
		b.inner.add(Painted.block(Vector3(1.3, 0.045, 0.26), 0.012), wall * Transform3D(Basis.IDENTITY, Vector3(0.0, y, -0.12)), Building.TIMBER, 0.6)
	var fills := [[Color("d95b4e"), Color("9b3c3f")], [Color("5b69a8"), Color("3c4579")], [Color("f3cf6a"), Color("c79a3f")], FLOUR]
	for i in 4:
		Wares.jar(b.inner, wall * Transform3D(Basis.IDENTITY, Vector3(-0.48 + 0.25 * i, 1.645, -0.12)), 0.085, 0.21, fills[i], b.rng, Pal.CREAM)
	Wares.plates(b.inner, wall * Transform3D(Basis.IDENTITY, Vector3(-0.42, 1.175, -0.12)), 0.12, 5, WHITE)
	Wares.mug(b.inner, wall * Transform3D(Basis.IDENTITY, Vector3(-0.12, 1.175, -0.12)), 0.11, RED)
	for i in 2:
		b.inner.add(Painted.lathe([Vector2(0.0, 0.0), Vector2(0.10, 0.01), Vector2(0.13, 0.05), Vector2(0.10, 0.11), Vector2(0.0, 0.13)], 12), wall * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.8)), Vector3(0.18 + 0.29 * i, 1.175, -0.12)), [Color("d9994f"), Color("a4653a")], 0.6)
	# Sacks of flour along the back wall, a broom, a barrel, and the bell of the oven.
	b.part("back")
	for i in 3:
		Wares.sack(b.inner, Transform3D(Basis(Vector3.UP, i * 1.3), Vector3(0.15 + i * 0.46, LOW, d - 0.48 - 0.12 * (i % 2))), 0.23, 0.48, [Color("f3e6cc"), Color("c9b395")], [], 0.03, b.rng)
	b.solid(b.frame, Vector3(1.5, 0.5, 0.6), Vector3(0.6, LOW + 0.25, d - 0.5), "thing")
	b.part("left")
	Wares.broom(b.inner, Transform3D(Basis(Vector3.BACK, -0.14), Vector3(-w + 0.42, LOW, -1.35)))
	b.part("up")
	b.lantern(Vector3(0.4, 2.55, 0.4), 1.2, Building.IRON, b.inner)


## The stones in their round box on a stage, the hopper over them, the chute to the sack; and the wheels above.
func _machine() -> void:
	b.part("middle")
	var at := Transform3D(Basis.IDENTITY, Vector3(SPINDLE.x, LOW, SPINDLE.y))
	b.inner.add(Painted.block(Vector3(1.45, 0.50, 1.35), 0.04), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.25, 0.0)), Building.TIMBER, 0.8)
	b.inner.add(Painted.block(Vector3(1.55, 0.06, 1.45), 0.02), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.51, 0.0)), Building.TIMBER_PALE, 0.8)
	b.inner.add(Painted.lathe([Vector2(0.60, 0.53), Vector2(0.60, 0.70), Vector2(0.0, 0.70)], 22), at, [Color("b9b0a6"), Color("857c7c")], 0.5)
	b.solid(at, Vector3(1.45, 1.0, 1.35), Vector3(0.0, 0.5, 0.0), "thing")
	# The chute, in front, and the sack that fills under it.
	b.inner.add(Painted.bar([Vector3(0.0, 0.58, -0.55), Vector3(0.0, 0.40, -0.98)], 0.20, 0.10, Vector3.UP, 0.012), at, Building.TIMBER_PALE)
	b.inner.add(Painted.bar([Vector3(0.0, 0.60, -0.55), Vector3(0.0, 0.425, -0.985)], 0.14, 0.09, Vector3.UP, 0.012), at, FLOUR)
	Wares.sack(b.inner, at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -1.12)), 0.20, 0.34, [Color("f3e6cc"), Color("c9b395")], [], 0.03, b.rng)
	# The hopper on its frame.
	for s: float in [-1.0, 1.0]:
		b.inner.add(Painted.bar([Vector3(s * 0.52, 0.53, 0.30), Vector3(s * 0.44, 1.12, 0.22)], 0.06, 0.06, Vector3.FORWARD, 0.01), at, Building.TIMBER)
		b.inner.add(Painted.bar([Vector3(s * 0.52, 0.53, -0.30), Vector3(s * 0.44, 1.12, -0.22)], 0.06, 0.06, Vector3.FORWARD, 0.01), at, Building.TIMBER)
	var rim := 0.46
	for i in 4:
		var side := at * Transform3D(Basis(Vector3.UP, i * PI * 0.5), Vector3.ZERO)
		b.inner.add(Painted.sheet([[Vector3(-0.10, 0.86, -0.10), Vector3(0.10, 0.86, -0.10)], [Vector3(-rim, 1.22, -rim), Vector3(rim, 1.22, -rim)]]), side, Building.TIMBER_PALE, 0.7)
		b.inner.add(Painted.sheet([[Vector3(0.09, 0.87, -0.09), Vector3(-0.09, 0.87, -0.09)], [Vector3(rim - 0.02, 1.21, -rim + 0.02), Vector3(-rim + 0.02, 1.21, -rim + 0.02)]]), side, Building.TIMBER, 0.7)
		b.inner.add(Painted.bar([Vector3(-rim - 0.03, 1.22, -rim), Vector3(rim + 0.03, 1.22, -rim)], 0.05, 0.05, Vector3.UP, 0.01), side, Building.TIMBER)
	b.inner.add(Painted.block(Vector3(0.70, 0.02, 0.70), 0.01), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.10, 0.0)), GRAIN)
	# Two steps beside it, for whoever fills it.
	for i in 2:
		b.inner.add(Painted.block(Vector3(0.62, 0.17 * (i + 1), 0.34), 0.02), Transform3D(Basis.IDENTITY, Vector3(SPINDLE.x + 1.62 - 0.36 * i, LOW + 0.085 * (i + 1), SPINDLE.y - 0.10)), Building.TIMBER_PALE, 0.6)
	b.solid_mound(Transform3D(Basis.IDENTITY, Vector3(SPINDLE.x + 1.30, 0.0, SPINDLE.y - 0.1)), 0.42, 0.24, LOW + 0.30, "floor")
	# A pile of grain sacks.
	for it: Array in [[0.0, 0.0, 0.0], [0.42, 0.05, 0.0], [0.2, 0.05, 0.40]]:
		Wares.sack(b.inner, Transform3D(Basis(Vector3.UP, float(it[0]) * 3.0), Vector3(-WIDE * 0.5 + 0.55 + it[0], LOW + it[2], -DEEP * 0.5 + 0.55 + it[1])), 0.22, 0.44, Wares.JUTE, [], 0.03, b.rng)
	b.solid(b.frame, Vector3(0.9, 0.8, 0.5), Vector3(-WIDE * 0.5 + 0.75, LOW + 0.4, -DEEP * 0.5 + 0.55), "thing")
	# What turns: the great shaft with its wheel of wooden teeth, and the lantern pinion on the spindle.
	great = Node3D.new()
	great.position = Vector3(SHAFT.x, 0.0, SHAFT.y)
	var p := Painted.new()
	p.add(Painted.bar([Vector3(0.0, LOW, 0.0), Vector3(0.0, 4.6, 0.0)], 0.19, 0.19, Vector3.FORWARD, 0.05), Transform3D.IDENTITY, Building.TIMBER, 0.8)
	_wheel(p, 0.66, WHEELS, 20)
	great.add_child(p.shown(false))
	b.extra(great)
	small = Node3D.new()
	small.position = Vector3(SPINDLE.x, 0.0, SPINDLE.y)
	p = Painted.new()
	p.add(Painted.tube([Vector3(0.0, LOW + 0.70, 0.0), Vector3(0.0, WHEELS + 0.32, 0.0)], 0.035, 8, 1), Transform3D.IDENTITY, Building.IRON)
	for y: float in [-0.11, 0.11]:
		p.add(Painted.drum(0.24, 0.24, 0.045, 14), Transform3D(Basis.IDENTITY, Vector3(0.0, WHEELS + 0.05 + y, 0.0)), Building.TIMBER_PALE)
	for i in 8:
		var a := i * TAU / 8.0
		p.add(Painted.tube([Vector3(cos(a) * 0.20, WHEELS - 0.05, sin(a) * 0.20), Vector3(cos(a) * 0.20, WHEELS + 0.15, sin(a) * 0.20)], 0.024, 6, 1), Transform3D.IDENTITY, Building.TIMBER)
	# The upper stone, with a red mark so that one sees it go round.
	p.add(Painted.lathe([Vector2(0.55, LOW + 0.71), Vector2(0.57, LOW + 0.74), Vector2(0.57, LOW + 0.86), Vector2(0.53, LOW + 0.89), Vector2(0.0, LOW + 0.89)], 22), Transform3D.IDENTITY, [Color("d6cdc0"), Color("9c9290")], 0.6)
	for i in 6:
		var a := i * TAU / 6.0
		p.add(Painted.bar([Vector3(cos(a) * 0.14, LOW + 0.892, sin(a) * 0.14), Vector3(cos(a + 0.3) * 0.52, LOW + 0.892, sin(a + 0.3) * 0.52)], 0.03, 0.012, Vector3.UP, 0.003), Transform3D.IDENTITY, RED if i == 0 else [Color("a89f98"), Color("7c7374")])
	small.add_child(p.shown(false))
	b.extra(small)
	b.solid_post(Transform3D(Basis.IDENTITY, Vector3(SHAFT.x, LOW, SHAFT.y)), 0.13, 2.0, "thing")
	b.inner.add(Painted.drum(0.24, 0.20, 0.14, 12), Transform3D(Basis.IDENTITY, Vector3(SHAFT.x, LOW + 0.07, SHAFT.y)), Building.STONE_DARK)


func _wheel(p: Painted, r: float, y: float, teeth: int) -> void:
	var line := []
	for i in 25:
		var a := i * TAU / 24.0
		line.append(Vector3(cos(a) * r, y, sin(a) * r))
	p.add(Painted.bar(line, 0.15, 0.10, Vector3.UP, 0.012, 0), Transform3D.IDENTITY, Building.TIMBER_PALE, 0.7)
	for i in 4:
		var a := i * PI * 0.25
		p.add(Painted.bar([Vector3(cos(a) * -r, y, sin(a) * -r), Vector3(cos(a) * r, y, sin(a) * r)], 0.09, 0.07, Vector3.UP, 0.01), Transform3D.IDENTITY, Building.TIMBER)
	for i in teeth:
		var a := i * TAU / teeth
		p.add(Painted.block(Vector3(0.12, 0.075, 0.07), 0.014), Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * (r + 0.09), y, sin(a) * (r + 0.09))), RED if i % 5 == 0 else Building.LOG)


func _process(delta: float) -> void:
	super(delta)
	busy_for = maxf(0.0, busy_for - delta)
	speed = move_toward(speed, 1.5 if busy_for > 0.0 else 0.35, delta * 0.8)
	_turned = fposmod(_turned + speed * delta, TAU * 20.0)
	if sails != null:
		sails.basis = Basis(Vector3.RIGHT, 0.07) * Basis(Vector3.BACK, _turned)
	if great != null:
		great.rotation.y = _turned * 1.2
		small.rotation.y = -_turned * 1.2 * 20.0 / 8.0


static func sample() -> Dictionary:
	return {"mill": load("res://scripts/mill/mill.gd").new()}
