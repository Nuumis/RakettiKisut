extends "res://scripts/shop_house.gd"
## Huonekalukauppa: a house of honey-coloured logs with a giant red chair on its ridge, on which one can sit and see the whole village.
## Its sign is a saw as long as a boat. The way up is a chest of drawers whose drawers stand open like stairs, then the roof
## of the open workshop beside the house. Inside there is a bed to jump on, a rocking chair at the window, and a wall full of
## clocks: whoever pulls the cord hears all the cuckoos sing one song together.

const Wares := preload("res://scripts/wares.gd")
const Sweets := preload("res://scripts/sweets.gd")
const Wood := preload("res://scripts/shop_wood.gd")
const Touchable := preload("res://scripts/touchable.gd")
const Props := preload("res://scripts/props.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Mat := preload("res://scripts/mat.gd")
const Swing := preload("res://scripts/props/swing.gd")
const SmallBirds := preload("res://scripts/small_birds.gd")

const LOGS := [Color("e8b76c"), Color("b98a4c")]
const ROOF := [Color("8d6250"), Color("654539")]
const TRIM := Building.CORNER
const TEAL := Wood.TEAL
const PLASTER := [Color("f4e3bd"), Color("d2b98d")]
const PANEL := [Color("d79a62"), Color("a87148")]
const PLANK := [Color("c99a66"), Color("9a7048")]
const BRICK := [Color("cf7d5b"), Color("9c5642")]

const BACK := 0.2
const X := 3.4
const FRONT := BACK - 2.3
const Z1 := BACK + 2.3
const FLOOR_Y := 0.3
const TOP := 2.62
const RIDGE := 4.85
const DOOR := 0.98
const DOOR_WIDE := 2.1
const TERRACE := FRONT - 1.25
const BED := Vector3(2.4, FLOOR_Y, 1.36)
## The chest of drawers that is a stair, and the open workshop.
const CHEST := Vector2(5.3, -2.62)
const SWING := 1.25                        # where the swing hangs along it
const SHED := Vector3(2.7, 3.7, 0.62)      # how far it reaches out, how long it is, how much its roof falls
const POUF := Vector2(4.35, -0.95)          # a footstool on its roof
const CORD := 0.72                          # where the cord of the clocks hangs (z)

## The clocks on the wall: z, height, kind, size, its colours.
const CLOCKS := [
	[0.72, 1.92, "house", 1.15, Wood.OAK, Pal.RED], [-0.02, 1.42, "mushroom", 0.95, Pal.CREAM, Pal.RED], [0.05, 2.12, "sun", 0.8, Pal.YELLOW, Pal.YELLOW],
	[1.45, 1.55, "heart", 0.95, Pal.RED, Pal.CREAM], [1.38, 2.32, "house", 0.72, Pal.CREAM, Wood.TEAL], [-0.55, 1.8, "tower", 0.85, Wood.TEAL, Wood.NUT]]
## What the cuckoos sing, a song everybody knows: [half tones over C, how many beats, which clock (-1: all of them)].
const SONG := [[7, 1, 0], [4, 2, 0], [7, 1, 4], [4, 2, 4], [2, 1, 1], [0, 1, 3], [2, 1, 5], [0, 3, 2],
		[7, 1, 0], [4, 2, 0], [7, 1, 4], [4, 2, 4], [5, 1, 1], [4, 1, 3], [2, 1, 5], [0, 3, -1]]
const BEAT := 0.27

var dice := RandomNumberGenerator.new()
## How often the clocks have been set going.
var rings := 0

var _where: Array = []            # of each clock: what Wood.clock() gives, and its frame
var _birds: MultiMesh
var _swings: MultiMesh
var _hands: Array[MultiMesh] = []
var _singing := -1.0
var _notes: Array = []            # [from, until, half tones, clock]
var _note := -1
var _watching := false
var _together := 0.0              # how far all clocks agree what time it is
var _whirl := 0.0
var _tall_door: Node3D
var _cord: Node3D
var _pull := 0.0
var _rocker: Node3D
var _rock := 0.03
var _rocking := false
var _time := 0.0
var _saw: Node3D
var _birds_of_saw: SmallBirds
var _stump: Node3D
var _sawing := -1.0
var _sawn := 0
var _falls := -1.0
var _by_the_log := false          # one looks at her sawing from the side
var _rested := 0.0


func _build() -> void:
	dice.seed = 21
	b = Building.new(21)
	b.crook = Vector4(0.005, 0.003, -0.003, 0.003)
	bouncy = 0.85
	b.room(X * 2.0, Z1 - FRONT, FLOOR_Y, TOP, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, BACK)))
	b.gable_roof(RIDGE, ROOF, {"along": "x", "over": 0.52, "ends": 0.42, "ears": "none", "tile": "square", "verge": TRIM, "bell": 0.1, "sag": 0.07})
	_house_walls()
	_front()
	_giant_chair()
	_workshop()
	_yard()
	_inside()
	keeper_at(Vector3(0.0, 0.88, 1.8))
	spots = [Vector3(0.0, 0.4, 0.42)]
	yard = [CHEST, CHEST + Vector2(0.0, -0.8), Vector2(5.9, 2.9), Vector2(-3.8, 1.55), Vector2(0.5, 3.0), Vector2(2.0, 3.0)]
	room = AABB(Vector3(-X, 0.0, FRONT), Vector3(X * 2.0, 4.2, Z1 - FRONT))
	plot = Rect2(-4.3, -4.4, 10.7, 7.9)
	porches = [AABB(Vector3(X + 0.2, -0.6, BACK - SHED.y * 0.5), Vector3(SHED.x, 2.9, SHED.y))]
	cut_room({"front": ["porch"], "right": ["porch"]})
	cuts.append([Vector3.UP, TOP - 0.05, [Building.PART["roof"]], []])
	door_bell(Vector3(DOOR, 2.42, FRONT + 0.3))
	lamps = [[Vector3(0.4, 2.3, 0.0), 3.6]]


func _house_walls() -> void:
	# First what one sees through, then the inside, then what only shines.
	var door := b.hole("front", DOOR, FLOOR_Y, DOOR_WIDE, 2.18, 0.42)
	var show := b.hole("front", -1.72, 0.98, 1.95, 1.32, 0.18)
	var side := b.hole("right", -1.05, 1.05, 1.05, 1.1, 0.3)
	for it: String in ["front", "back", "left", "right"]:
		b.inside(it, PLASTER, 0.92, PANEL, 0.2, Building.TIMBER)
	var small := [b.hole("back", 2.3, 1.1, 0.85, 0.95, 0.4), b.hole("back", -2.35, 1.1, 0.85, 0.95, 0.4), b.hole("left", -1.15, 1.15, 0.8, 0.9, 0.4)]
	var round_ones := [b.hole("left", 0.0, 3.15, 0.66, 0.66, 1.0, 1.0), b.hole("right", 0.0, 3.3, 0.66, 0.66, 1.0, 1.0)]
	var back_door := b.hole("back", 0.75, FLOOR_Y, 0.82, 1.68, 0.4)
	b.foot(Building.STONE_WARM, 0.75, 0.05)
	b.walls("logs", LOGS, TRIM)
	b.window(show, [], TRIM, {"through": true, "down": 2, "across": 1, "frame": 0.13})
	b.window(side, [], TRIM, {"through": true, "down": 1, "across": 0, "frame": 0.12})
	b.window(small[0], TEAL, TRIM, {"curtains": Pal.YELLOW, "cut": "heart", "flowers": [0, 1, 3]})
	b.window(small[1], TEAL, TRIM, {"curtains": Pal.YELLOW, "cut": "heart"})
	b.window(small[2], TEAL, TRIM, {"curtains": Pal.YELLOW, "cut": "heart", "flowers": [1, 0, 4]})
	b.window(round_ones[0], [], TRIM, {"frame": 0.1, "cat": 0.0})
	b.window(round_ones[1], [], TRIM, {"frame": 0.1})
	b.door(back_door, TEAL, TRIM, {"cut": "heart"})
	b.part("front")
	var at := b.on("front")
	b.casing(at, door, 0.17, 0.1, TRIM, false)
	for s: float in [-1.0, 1.0]:
		# Its leaves stand open inside: teal, with a heart cut into each.
		b.part("up")
		var hinge := b.shift(at, DOOR + s * (DOOR_WIDE * 0.5 + 0.02), FLOOR_Y, 0.02, Vector3(0.0, s * 99.0, 0.0))
		b.door_leaf(hinge, -s * DOOR_WIDE * 0.5, 2.0, TEAL, 0.0, 0.0, "heart", TRIM)
		b.solid(hinge, Vector3(DOOR_WIDE * 0.5, 2.0, 0.08), Vector3(-s * DOOR_WIDE * 0.25, 1.0, 0.0), "thing")


## A leaf of the door that stands between her and the one who looks goes too.
func _more_cuts(want: Array, at: Vector3, eye: Vector3) -> void:
	var hide: float = want[Building.PART["front"]]
	for s: float in [-1.0, 1.0]:
		var x := DOOR + s * (DOOR_WIDE * 0.5 + 0.08)
		if absf(eye.x - x) < 0.45 and eye.z < FRONT + 1.4:
			hide = 1.0
		elif (at.x - x) * (eye.x - x) < 0.0 and lerpf(at.z, eye.z, (x - at.x) / (eye.x - at.x)) < FRONT + 1.2:
			hide = 1.0
	want[Building.PART["up"]] = hide


# ------------------------------------------------------------ the front

func _front() -> void:
	b.part("middle")
	# A terrace of boards with a log for its edge: half of it is a living room out of doors.
	b.deck(-X - 0.1, DOOR + 1.35, TERRACE, FRONT + 0.03, FLOOR_Y, PLANK, 0.3, false, b.out)
	b.solid(Transform3D.IDENTITY, Vector3(X + DOOR + 1.45, 1.0, FRONT - TERRACE), Vector3((DOOR + 1.25 - X) * 0.5, FLOOR_Y - 0.5, (FRONT + TERRACE) * 0.5), "floor")
	b.solid_kerb(Rect2(-X - 0.1, TERRACE, X + DOOR + 1.45, FRONT - TERRACE), FLOOR_Y)
	b.caster.add(Painted._box(Vector3(X + DOOR + 1.45, 0.1, FRONT - TERRACE)), Transform3D(Basis.IDENTITY, Vector3((DOOR + 1.25 - X) * 0.5, FLOOR_Y - 0.06, (FRONT + TERRACE) * 0.5)), PLANK)
	Wood.log_of(b.out, Transform3D(Basis.IDENTITY, Vector3((DOOR + 1.25 - X) * 0.5, FLOOR_Y - 0.15, TERRACE + 0.02)), X + DOOR + 1.62, 0.13, LOGS)
	Wood.log_of(b.out, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-X - 0.1, FLOOR_Y - 0.16, (FRONT + TERRACE) * 0.5)), 1.4, 0.12, LOGS, 8)
	Wood.log_of(b.out, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(DOOR + 1.35, FLOOR_Y - 0.16, (FRONT + TERRACE) * 0.5)), 1.4, 0.12, LOGS, 8)
	b.steps(Transform3D(Basis.IDENTITY, Vector3(DOOR - 0.02, 0.0, TERRACE)), FLOOR_Y, 2.1, Building.STONE_WARM)
	_great_sign()
	# An armchair, a lamp, a rug and a little table in the open air.
	b.part("porch")
	var place := Vector3(-1.45, FLOOR_Y, FRONT - 0.62)
	var rug := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-1.55, FLOOR_Y + 0.004, FRONT - 0.66))
	b.out.add(Painted.relief(Painted.round_edge(0.58, 18, 18, 0.05), 0.012, 0.008), rug, Pal.RED)
	b.out.add(Painted.relief(Painted.round_edge(0.44, 18), 0.017, 0.004), rug, Pal.CREAM)
	b.out.add(Painted.relief(Painted.round_edge(0.3, 18), 0.021, 0.004), rug, Wood.TEAL)
	var chair := Transform3D(Basis(Vector3.UP, 0.16), place + Vector3(0.0, 0.0, 0.18))
	Wood.armchair(b.out, chair, 0.92, [Color("6f9fc4"), Color("4c7298")], Pal.YELLOW)
	b.solid(chair, Vector3(0.9, 0.42, 0.7), Vector3(0.0, 0.21, 0.02), "thing")
	b.solid(chair, Vector3(0.9, 0.9, 0.2), Vector3(0.0, 0.5, 0.32), "thing")
	a_seat(b.shift(chair, 0.0, 0.0, 0.1), 0.46)
	Wares.floor_lamp(b.out, Transform3D(Basis.IDENTITY, Vector3(-2.32, FLOOR_Y, FRONT - 0.36)), 1.5, Color("ffdf9c"), Building.TIMBER)
	b.solid_post(Transform3D(Basis.IDENTITY, Vector3(-2.32, FLOOR_Y, FRONT - 0.36)), 0.12, 1.3, "thing")
	Wood.stool(b.out, Transform3D(Basis.IDENTITY, Vector3(-2.28, FLOOR_Y, FRONT - 0.86)), 0.17, 0.36, Wood.OAK, Pal.CREAM)
	Wares.mug(b.out, Transform3D(Basis.IDENTITY, Vector3(-2.28, FLOOR_Y + 0.4, FRONT - 0.86)), 0.1, Pal.RED)
	Wares.plant(b.out, Transform3D(Basis.IDENTITY, Vector3(-3.1, FLOOR_Y, FRONT - 0.42)), 0.85, "monstera", BRICK, dice)
	b.solid_post(Transform3D(Basis.IDENTITY, Vector3(-3.1, FLOOR_Y, FRONT - 0.42)), 0.2, 0.7, "thing")
	# Chairs hang on the wall, as if one could sit there too.
	b.part("front")
	var wall := b.on("front")
	for it: Array in [[2.82, 1.62, "heart", Pal.RED, Pal.CREAM, 0.0], [2.78, 0.72, "cat", TEAL, Pal.YELLOW, 6.0]]:
		var there := b.shift(wall, it[0], it[1], 0.33, Vector3(0.0, 0.0, it[5]))
		Wood.chair(b.out, there, 0.44, 0.3, it[3], it[4], it[2])
		b.out.add(Painted.tube([Vector3(0.0, 0.62, 0.3), Vector3(0.0, 0.66, 0.16), Vector3(0.0, 0.74, 0.14)], 0.02, 5, 1), there, Building.IRON)


## A saw as long as a boat, with the name of the shop on its blade.
func _great_sign() -> void:
	b.part("roof")
	var at := Transform3D(Basis(Vector3.RIGHT, -0.05), Vector3(0.25, 3.05, FRONT - 0.63))
	Wood.great_saw(b.out, at, 5.35, 0.76)
	b.caster.add(Painted._box(Vector3(5.35, 0.7, 0.05)), at, Wood.STEEL)
	b.out.add(Painted.letters("HUONEKALUKAUPPA", 0.39, 0.05), b.shift(at, 0.08, -0.17, 0.027), Pal.RED)
	for x: float in [-1.9, 0.0, 1.9]:
		b.out.add(Painted.bar([Vector3(x, -0.02, 0.03), Vector3(x, -0.3, 0.42)], 0.08, 0.08, Vector3.RIGHT, 0.0), at, Building.TIMBER)


	# Three small birds live on the saw. When somebody runs in under them they flee to the top of the giant chair.
	_birds_of_saw = SmallBirds.new()
	var back := Vector3(-0.3, RIDGE + 2.88, BACK + 0.9)
	for i in 3:
		_birds_of_saw.perches.append(b.crooked(at * Vector3([-2.15, -1.8, 1.3][i], 0.37, 0.0)))
		_birds_of_saw.away.append(b.crooked(back + Vector3([-0.45, 0.0, 0.4][i], 0.0, 0.0)))
	add_child(_birds_of_saw)


# ------------------------------------------------------------ the giant chair

## It stands astride the ridge.
func _giant_chair() -> void:
	b.part("roof")
	var w := 1.95
	var seat := 0.92
	var at := Transform3D(Basis.IDENTITY, Vector3(-0.3, RIDGE - 0.02, BACK))
	var foot := func(z: float) -> float: return RIDGE - 0.02 - float(b.under.call(-0.3, z))
	Wood.chair(b.out, at, w, seat, Pal.RED, Pal.CREAM, "panel", 0.98, Vector2(foot.call(-w * 0.43), foot.call(w * 0.45)), 1.4)
	Wood.chair(b.caster, at, w, seat, Pal.RED, Pal.CREAM, "panel", 0.98, Vector2(foot.call(-w * 0.43), foot.call(w * 0.45)))
	b.solid(at, Vector3(w, 0.22, w * 0.95), Vector3(0.0, seat + 0.03, 0.0), "floor")
	b.solid(at, Vector3(w, 1.9, 0.16), Vector3(0.0, seat + 1.0, w * 0.47), "thing")
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			b.solid(at, Vector3(0.16, 1.7, 0.16), Vector3(x * w * 0.44, 0.0, z * w * 0.43), "thing")
	a_seat(b.shift(at, 0.28, seat + 0.13, -0.18), 0.0)
	a_cat(at * Vector3(-0.42, seat + 0.16, 0.02), 150.0, {"build": "round", "fur": Pal.GINGER, "belly": Pal.WHITE, "stripes": Cast.TABBY, "tail_tip": Pal.WHITE}, "sleep", "roof")


# ------------------------------------------------------------ the open workshop beside the house

func _workshop() -> void:
	b.part("porch")
	var roof := b.lean_to("right", 0.0, 2.72, SHED.y, SHED.x, SHED.z, ROOF, {"tile": "square", "verge": TRIM})
	var at := b.on("right")
	# Posts and beams; from the rafters hang chairs that have no colour yet.
	for u: float in [0.04, 0.96]:
		var top: Vector3 = roof.call(u, 0.94)
		var foot := at * Vector3(top.x, 0.0, top.z)
		var ground := Building.ground(foot.x, foot.z)
		b.post(Vector3(foot.x, ground, foot.z), top.y - ground - 0.1, 0.15, Building.TIMBER_PALE)
		b.solid_post(Transform3D(Basis.IDENTITY, Vector3(foot.x, ground, foot.z)), 0.11, 2.2, "thing")
		b.out.add(Painted.bar([(roof.call(u, 0.02) as Vector3) - Vector3(0.0, 0.13, 0.0), top - Vector3(0.0, 0.13, 0.0)], 0.11, 0.13, Vector3.UP, 0.02), at, Building.TIMBER_PALE, 0.8)
	b.out.add(Painted.bar([(roof.call(0.0, 0.94) as Vector3) - Vector3(0.0, 0.12, 0.0), (roof.call(1.0, 0.94) as Vector3) - Vector3(0.0, 0.12, 0.0)], 0.13, 0.14, Vector3.UP, 0.02), at, Building.TIMBER_PALE, 0.8)
	b.out.add(Painted.bar([(roof.call(0.0, 0.5) as Vector3) - Vector3(0.0, 0.14, 0.0), (roof.call(1.0, 0.5) as Vector3) - Vector3(0.0, 0.14, 0.0)], 0.07, 0.07, Vector3.UP, 0.01), at, Building.TIMBER, 0.8)
	for i in 3:
		var p: Vector3 = roof.call(0.22 + i * 0.28, 0.5)
		Wood.chair(b.out, at * Transform3D(Basis(Vector3.UP, 0.4 + i * 0.3) * Basis(Vector3.RIGHT, PI), p - Vector3(0.0, 0.06, 0.0)), 0.36, 0.3, Wood.PINE, Wood.PINE, ["slats", "heart", "round"][i])
	# A fat footstool on the roof: it throws her up on the house.
	var pouf := Painted.new()
	pouf.add(Painted.lathe([Vector2(0.3, 0.0), Vector2(0.42, 0.06), Vector2(0.47, 0.2), Vector2(0.42, 0.35), Vector2(0.28, 0.42), Vector2(0.0, 0.43)], 14), Transform3D.IDENTITY, Pal.YELLOW)
	for k in 7:
		var a := k * TAU / 7.0
		pouf.add(Painted.tube([Vector3(sin(a) * 0.43, 0.06, cos(a) * 0.43), Vector3(sin(a) * 0.48, 0.2, cos(a) * 0.48), Vector3(sin(a) * 0.43, 0.35, cos(a) * 0.43), Vector3(0.0, 0.445, 0.0)], 0.016, 5, 1), Transform3D.IDENTITY, Pal.RED)
	pouf.put(Painted.ball(0.05, 8, 5), Vector3(0.0, 0.445, 0.0), Pal.RED)
	var lies: Vector3 = at * (roof.call((POUF.y - BACK) / SHED.y + 0.5, (POUF.x - X) / SHED.x) as Vector3)
	var soft := a_springy(Transform3D(Basis(Vector3.BACK, -0.2), lies), Vector3(0.86, 0.44, 0.86), pouf)
	soft.get_child(1).set_meta("bounce", 0.8)
	soft.sound = "foomp"
	soft.set_meta("side", Building.PART["porch"])
	_swing_seat(at * ((roof.call((SWING - BACK) / SHED.y + 0.5, 0.94) as Vector3) - Vector3(0.0, 0.19, 0.0)))
	b.part("middle")
	# A log on two trestles, and a saw in it.
	var z := BACK + 0.15
	var x := X + 1.35
	var ground := Building.ground(x, z)
	for k: float in [-0.42, 0.42]:
		Wood.trestle(b.out, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x + k, ground, z)), 0.5, 0.56)
	Wood.log_of(b.out, Transform3D(Basis.IDENTITY, Vector3(x - 0.14, ground + 0.68, z)), 1.32, 0.13)
	b.solid(Transform3D.IDENTITY, Vector3(1.5, 0.85, 0.5), Vector3(x, ground + 0.42, z), "thing")
	Wood.shavings(b.out, Transform3D(Basis.IDENTITY, Vector3(x + 0.3, ground, z - 0.35)), 0.7, 14, dice)
	_stump = Node3D.new()
	var piece := Painted.new()
	Wood.log_of(piece, Transform3D.IDENTITY, 0.34, 0.13)
	_stump.add_child(piece.shown(true))
	_stump.position = Vector3(x + 0.7, ground + 0.68, z)
	add_child(_stump)
	_saw = Node3D.new()
	var blade := Painted.new()
	Wood.saw(blade, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(0.0, 0.0, -0.3)), 0.72)
	_saw.add_child(blade.shown(true))
	_saw.position = Vector3(x + 0.525, ground + 0.86, z)
	_saw.set_meta("at", _saw.position)
	_saw.set_meta("stump", _stump.position)
	add_child(_saw)
	var touch := Touchable.new()
	touch.word = "Sahaa tukkia"
	touch.near = 0.95
	touch.rest = 0.3
	touch.done = _saw_it
	touch.position = Vector3(x + 0.45, ground + 0.2, z - 0.62)
	add_child(touch)
	# A bench along the wall of the house, with tools over it.
	b.part("right")
	var bench := b.shift(at, BACK - 1.2 - BACK, 0.0, 0.34)
	var low := Building.ground(X + 0.4, BACK + 1.2)
	bench.origin.y = 0.0
	_bench(b.out, Transform3D(bench.basis, Vector3(X + 0.42, low, BACK + 1.05)), 1.3)
	Wood.saw(b.out, b.shift(at, 0.85, 1.72, 0.09, Vector3(0.0, 0.0, -20.0)), 0.44, Pal.YELLOW)
	Wood.hammer(b.out, b.shift(at, 1.45, 1.6, 0.09, Vector3(0.0, 0.0, 12.0)), 0.3)
	# Boards against the wall, a stack of them behind, a barrel of laths.
	b.part("middle")
	Wood.boards(b.out, Transform3D(Basis(Vector3.UP, 0.05), Vector3(X + 1.3, Building.ground(X + 1.3, Z1 + 0.35), Z1 + 0.35)), 2.0, 0.6, 5, dice)
	b.solid(Transform3D.IDENTITY, Vector3(2.0, 0.6, 0.62), Vector3(X + 1.3, Building.ground(X + 1.3, Z1 + 0.35) + 0.25, Z1 + 0.35), "thing")
	var tub := Transform3D(Basis.IDENTITY, Vector3(X + 2.3, Building.ground(X + 2.3, BACK - 1.35), BACK - 1.35))
	Wares.barrel(b.out, tub, 0.22, 0.5, Building.TIMBER_PALE)
	for i in 6:
		b.out.add(Painted.block(Vector3(0.05, dice.randf_range(0.9, 1.35), 0.03), 0.004), tub * Transform3D(Basis.from_euler(Vector3(dice.randf_range(-0.14, 0.14), i * 1.1, dice.randf_range(-0.14, 0.14))), Vector3(sin(i * 1.7) * 0.08, 0.75, cos(i * 1.7) * 0.08)), Painted.tone(Wood.PINE, dice.randf_range(-0.08, 0.06)))
	b.solid_post(tub, 0.24, 1.0, "thing")
	_chest()


## A swing for two hangs on ropes from the outer beam, ready but for its paint: she looks out over the meadow from it.
func _swing_seat(from: Vector3) -> void:
	var long := from.y - Building.ground(from.x, from.z) - 0.4
	var hook := Node3D.new()
	hook.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), from)
	hook.set_meta("side", Building.PART["porch"])
	var swing := Swing.new()
	swing.far = 0.27
	swing.seconds = 2.5
	var w := 0.56
	var p := Painted.new()
	for k in 3:
		p.put(Painted.block(Vector3(w * 2.0, 0.035, 0.13), 0.012), Vector3(0.0, -long - 0.02, -0.15 + k * 0.14), Wood.PINE, Vector3.ZERO, 1.0, 0.8)
	for s: float in [-1.0, 1.0]:
		p.put(Painted.block(Vector3(0.05, 0.05, 0.44), 0.014), Vector3(s * w * 0.84, -long - 0.06, -0.01), Wood.OAK)
		p.put(Painted.block(Vector3(0.05, 0.5, 0.04), 0.012), Vector3(s * w * 0.84, -long + 0.2, 0.2), Wood.OAK, Vector3(10, 0, 0))
		p.put(Painted.block(Vector3(0.055, 0.03, 0.4), 0.012), Vector3(s * w * 0.98, -long + 0.2, 0.0), Wood.PINE)
		for z: float in [-0.17, 0.2]:
			p.add(Painted.tube([Vector3(s * w * 0.98, -0.02, 0.0), Vector3(s * w * 0.98, -long * 0.72, z * 0.55), Vector3(s * w * 0.98, -long - 0.02, z)], 0.017, 6, 2), Transform3D.IDENTITY, Wares.STRAW)
		p.put(Painted.ball(0.04, 8, 5), Vector3(s * w * 0.98, -0.02, 0.0), Wares.STRAW_DARK)
	# The back: a wide board with a cat's two ears.
	var edge := PackedVector2Array([Vector2(-w * 0.9, 0.0), Vector2(w * 0.9, 0.0), Vector2(w * 0.94, 0.2), Vector2(w * 0.82, 0.4), Vector2(w * 0.5, 0.24), Vector2(0.0, 0.27), Vector2(-w * 0.5, 0.24), Vector2(-w * 0.82, 0.4), Vector2(-w * 0.94, 0.2)])
	p.add(Painted.plate(edge, 0.035, 0.01), Transform3D(Basis(Vector3.RIGHT, 0.17), Vector3(0.0, -long + 0.14, 0.19)), Wood.PINE, 0.8)
	for it: Array in [[-0.27, Pal.RED, 5.0], [0.27, Wood.TEAL, -8.0]]:
		p.put(Painted.ball(0.5, 12, 7), Vector3(it[0], -long + 0.022, 0.0), it[1], Vector3(0, it[2], 0), Vector3(0.47, 0.075, 0.38))
	swing.add_child(p.shown(true))
	var seat := Node3D.new()  # (Whoever looks for a place to sit looks near where this is, not up at the beam.)
	seat.position = Vector3(0.0, -long + 0.05, -0.04)
	swing.add_child(seat)
	swing.rest = Props.rest(seat, "swing")
	swing.rest.word = "Istu keinuun"  # ("Keinu" is the one of the playground, which she can jump off and fly.)
	hook.add_child(swing)
	add_child(hook)


## The workbench: a thick top on two trestles, a vice, a plane among its shavings.
func _bench(to: Painted, at: Transform3D, wide: float) -> void:
	to.add(Painted.block(Vector3(wide, 0.09, 0.55), 0.02), b.shift(at, 0.0, 0.72), Wood.PINE, 0.8)
	for x: float in [-1.0, 1.0]:
		to.add(Painted.block(Vector3(0.1, 0.68, 0.46), 0.02), b.shift(at, x * wide * 0.4, 0.34), Wood.OAK, 0.7)
	to.add(Painted.block(Vector3(wide * 0.8, 0.05, 0.4), 0.012), b.shift(at, 0.0, 0.2), Wood.OAK, 0.7)
	Wood.plane(to, b.shift(at, -0.2, 0.765, 0.0, Vector3(0.0, 24.0, 0.0)), 0.26)
	Wood.shavings(to, b.shift(at, 0.05, 0.765), 0.22, 5, dice)
	Wood.paint_pot(to, b.shift(at, wide * 0.36, 0.765, -0.05), 0.075, Pal.RED)
	Wood.paint_pot(to, b.shift(at, wide * 0.26, 0.765, 0.13), 0.075, Wood.TEAL)
	b.solid(at, Vector3(wide, 0.8, 0.55), Vector3(0.0, 0.4, 0.0), "thing")


## The chest of drawers: each stands further out than the one over it, and so they are a stair.
func _chest() -> void:
	b.part("middle")
	var ground := Building.ground(CHEST.x, CHEST.y) - 0.03
	var at := Transform3D(Basis(Vector3.UP, 0.05), Vector3(CHEST.x, ground, CHEST.y))
	var size := Vector3(1.35, 1.78, 0.62)
	var open := [1.32, 0.92, 0.54, 0.16]
	Wood.drawers(b.out, at, size, open, TEAL, Pal.CREAM, Pal.RED)
	b.caster.add(Painted._box(size), b.shift(at, 0.0, size.y * 0.5), TEAL)
	var h := (size.y - 0.17) / 4.0
	Wood.folded(b.out, b.shift(at, 0.0, 0.19, -0.93), 1.1, 0.72, 5)
	Wood.folded(b.out, b.shift(at, 0.0, 0.19 + h, -0.78), 1.1, 0.4, 5, 2)
	for i in 4:
		var top := 0.11 + (i + 1) * h - 0.06
		b.solid(at, Vector3(size.x - 0.08, top, float(open[i]) + size.z), Vector3(0.0, top * 0.5, -float(open[i]) * 0.5), "floor")
	b.solid(at, Vector3(size.x + 0.1, 0.1, size.z + 0.08), Vector3(0.0, size.y - 0.05, 0.0), "floor")
	# What does not fit in: a lamp on it, and a sock over the edge.
	b.out.add(Painted.bar([Vector3(0.4, 0.06 + 3.0 * h, -0.86), Vector3(0.4, 0.06 + 3.0 * h - 0.02, -0.92), Vector3(0.41, -0.08 + 3.0 * h, -0.93), Vector3(0.36, -0.16 + 3.0 * h, -0.93)], [0.1, 0.1, 0.1, 0.13], 0.03, Vector3.FORWARD, 0.01, 0), at, Pal.RED)


func _yard() -> void:
	# A tall chimney of bricks at the side.
	b.part("left")
	var at := Transform3D(Basis(Vector3.BACK, 0.012), Vector3(-X - 0.52, Building.ground(-X - 0.52, BACK + 1.2) - 0.1, BACK + 1.2))
	var high := 6.1
	b.both(Painted.block(Vector3(0.84, 1.5, 0.98), 0.05), b.shift(at, 0.0, 0.75), Painted.tone(BRICK, -0.05))
	b.both(Painted.block(Vector3(0.64, high, 0.74), 0.04), b.shift(at, 0.04, high * 0.5), BRICK)
	for i in 46:
		var side := i % 4
		var y := 0.2 + fposmod(i * 0.618, 1.0) * (high - 0.45)
		var wide := y < 1.45
		var half := Vector2(0.42, 0.49) if wide else Vector2(0.32, 0.37)
		var face := at * Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3(0.0 if wide else 0.04, y, 0.0))
		var out_by := half.y if side % 2 == 0 else half.x
		var along := (half.x if side % 2 == 0 else half.y) - 0.14
		b.out.add(Painted.relief([Vector2(-0.12, -0.05), Vector2(0.12, -0.05), Vector2(0.12, 0.05), Vector2(-0.12, 0.05)], 0.02, 0.01), b.shift(face, lerpf(-along, along, fposmod(i * 0.382, 1.0)), 0.0, out_by), Painted.tone(BRICK, [-0.14, 0.1, -0.08, 0.14][(i / 4) % 4]))
	b.both(Painted.block(Vector3(0.82, 0.16, 0.92), 0.04), b.shift(at, 0.04, high - 0.16), Painted.tone(BRICK, -0.1))
	b.both(Painted.block(Vector3(0.7, 0.12, 0.8), 0.04), b.shift(at, 0.04, high), Building.STONE)
	for s: float in [-0.16, 0.16]:
		b.out.add(Painted.lathe([Vector2(0.1, 0.0), Vector2(0.09, 0.2), Vector2(0.12, 0.26), Vector2(0.0, 0.26)], 9), b.shift(at, 0.04, high + 0.05, s), Painted.tone(BRICK, 0.08))
	b.extra(Building.smoke(at * Vector3(0.04, high + 0.35, 0.16)))
	b.solid(at, Vector3(0.84, high, 0.98), Vector3(0.0, high * 0.5, 0.0), "wall")
	# Behind the house: firewood in a pile, a stump with an axe in it.
	b.part("back")
	var pile := Vector3(-1.2, Building.ground(-1.2, Z1 + 0.36), Z1 + 0.36)
	for row in 4:
		for i in 7 - row % 2:
			var r := 0.105 + 0.012 * ((i * 3 + row) % 3)
			var there := Transform3D(Basis(Vector3.UP, PI * 0.5), pile + Vector3((i - 3 + 0.5 * (row % 2)) * 0.235, 0.11 + row * 0.2, 0.0))
			Wood.log_of(b.out, there, 0.5, r, [Wood.NUT, Building.TIMBER][(i + row) % 2], 7)
	b.solid(Transform3D.IDENTITY, Vector3(1.7, 0.85, 0.5), pile + Vector3(0.0, 0.42, 0.0), "thing")
	var block := Vector3(-2.75, Building.ground(-2.75, Z1 + 0.75), Z1 + 0.75)
	b.out.add(Painted.lathe([Vector2(0.27, 0.0), Vector2(0.24, 0.08), Vector2(0.24, 0.4)], 11), Transform3D(Basis.IDENTITY, block), Wood.NUT, 0.8)
	b.out.add(Painted.relief(Painted.round_edge(0.24, 11), 0.01, 0.0), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), block + Vector3(0.0, 0.4, 0.0)), Wood.PINE)
	b.out.add(Painted.relief(Painted.round_edge(0.15, 11), 0.014, 0.0), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), block + Vector3(0.0, 0.4, 0.0)), Wood.OAK)
	b.solid_post(Transform3D(Basis.IDENTITY, block), 0.26, 0.42, "thing")
	b.out.add(Painted.tube([block + Vector3(0.02, 0.5, 0.0), block + Vector3(0.36, 0.88, 0.08)], 0.022, 6, 1), Transform3D.IDENTITY, Wood.OAK)
	b.out.add(Painted.plate([Vector2(-0.03, 0.04), Vector2(0.03, 0.05), Vector2(0.09, -0.12), Vector2(-0.07, -0.13)], 0.03, 0.01), Transform3D(Basis(Vector3.UP, 0.2) * Basis(Vector3.BACK, 0.0), block + Vector3(0.03, 0.5, 0.0)), Wood.STEEL)


# ------------------------------------------------------------ the inside

func _inside() -> void:
	b.part("middle")
	b.deck(-X - 0.05, X + 0.05, FRONT + 0.02, Z1 + 0.05, FLOOR_Y, PLANK, 0.3)
	b.solid_walls(0.24, 0.85)
	b.inside_roof(Wood.PINE, Building.TIMBER, 6)
	_counter()
	_tools()
	_clock_wall()
	_bed()
	_rocking_chair()
	_things_on_show()
	_things_for_her_home()
	cat_places = {
		"counter": Transform3D(Basis(Vector3.UP, PI - 0.3), Vector3(1.15, FLOOR_Y, 0.25)),
		"window": Transform3D(Basis(Vector3.UP, 0.4), Vector3(-1.35, FLOOR_Y, FRONT + 0.62)),
		"rug": Transform3D(Basis(Vector3.UP, 0.8), Vector3(-0.9, FLOOR_Y, -0.35)),
		"terrace": Transform3D(Basis(Vector3.UP, -0.2), Vector3(-0.6, FLOOR_Y, FRONT - 0.8)),
		"workshop": Transform3D(Basis(Vector3.UP, 0.2), Vector3(X + 0.75, Building.ground(X + 0.75, -0.9), -0.9)),
	}


## A long workbench is the counter.
func _counter() -> void:
	b.part("middle")
	var to := b.fine
	var z := 1.05
	var top := FLOOR_Y + 0.72
	var at := Transform3D(Basis.IDENTITY, Vector3(0.0, FLOOR_Y, z))
	to.add(Painted.block(Vector3(2.5, 0.11, 0.66), 0.025), b.shift(at, 0.0, 0.7), Wood.PINE, 0.9)
	to.add(Painted.block(Vector3(2.2, 0.6, 0.42), 0.02), b.shift(at, 0.0, 0.33, 0.04), Wood.OAK, 0.8)
	for x: float in [-1.12, 1.12]:
		to.add(Painted.block(Vector3(0.13, 0.66, 0.54), 0.025), b.shift(at, x, 0.33), Wood.NUT, 0.8)
	# Its front is a row of drawers in the colours of paints.
	for i in 5:
		var x := (i - 2) * 0.42
		to.add(Painted.block(Vector3(0.38, 0.36, 0.05), 0.016), b.shift(at, x, 0.4, -0.19), [Pal.RED, Pal.YELLOW, Wood.TEAL, [Color("6f9fc4"), Color("4c7298")], Wood.PATCHES[5]][i], 0.6)
		to.add(Painted.relief(Building.picture(["star", "moon", "heart", "fish", "cat"][i], 0.18), 0.012, 0.004), b.shift(at, x, 0.4 if i != 4 else 0.32, -0.215), Pal.CREAM)
	b.solid(at, Vector3(2.5, 0.78, 0.66), Vector3(0.0, 0.39, 0.0), "thing")
	# A vice at its end, and what lies on it.
	to.add(Painted.block(Vector3(0.12, 0.2, 0.36), 0.02), b.shift(at, 1.36, 0.64, -0.04), Wood.NUT, 0.7)
	to.add(Painted.tube([Vector3(1.2, 0.6, -0.04), Vector3(1.56, 0.6, -0.04)], 0.025, 7, 1), at, Building.IRON)
	to.add(Painted.tube([Vector3(1.54, 0.48, -0.04), Vector3(1.54, 0.72, -0.04)], 0.016, 6, 1), at, Building.IRON)
	var on := func(px: float, pz := 0.0, turn := 0.0) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), Vector3(px, top + 0.04, z + pz))
	Sweets.till(to, on.call(-0.95, 0.08, -12.0), 0.3, Pal.YELLOW)
	Wood.plane(to, on.call(0.88, -0.05, 16.0), 0.28)
	Wood.shavings(to, on.call(0.66, 0.02), 0.2, 6, dice)
	Wood.chair(to, on.call(-0.46, 0.05, 24.0), 0.15, 0.13, Wood.TEAL, Pal.YELLOW, "cat")
	Wood.paint_pot(to, on.call(-0.62, -0.18), 0.05, Wood.TEAL)
	Wares.bell(to, on.call(0.42, -0.16), 0.05)
	to.add(Painted.bar([Vector3(0.05, top + 0.05, z - 0.22), Vector3(-0.32, top + 0.05, z - 0.24)], 0.045, 0.008, Vector3.UP, 0.0), Transform3D.IDENTITY, Pal.YELLOW)


## Behind the counter: cupboards, over them every tool in its place, and paints in the order of the rainbow.
func _tools() -> void:
	b.part("back")
	var to := b.fine
	var z := Z1 - 0.2
	var at := Transform3D(Basis.IDENTITY, Vector3(0.05, 0.0, z))
	to.add(Painted.block(Vector3(2.7, 0.62, 0.32), 0.02), b.shift(at, 0.0, FLOOR_Y + 0.31, 0.16), Wood.TEAL, 0.7)
	to.add(Painted.block(Vector3(2.8, 0.06, 0.38), 0.015), b.shift(at, 0.0, FLOOR_Y + 0.65, 0.18), Wood.PINE, 0.8)
	for i in 4:
		to.add(Painted.relief([Vector2(-0.29, -0.23), Vector2(0.29, -0.23), Vector2(0.29, 0.23), Vector2(-0.29, 0.23)], 0.015, 0.012), b.shift(at, (i - 1.5) * 0.66, FLOOR_Y + 0.31, 0.32), Painted.tone(Wood.TEAL, 0.12))
		to.put(Painted.ball(0.028, 7, 4), at * Vector3((i - 1.5) * 0.66 + (0.2 if i % 2 == 0 else -0.2), FLOOR_Y + 0.31, -0.36), Building.GILT)
	b.solid(at, Vector3(2.7, 0.75, 0.34), Vector3(0.0, FLOOR_Y + 0.36, -0.16), "thing")
	var paints := [Pal.RED, Pal.GINGER, Pal.YELLOW, Pal.LEAF, Wood.TEAL, [Color("6f9fc4"), Color("4c7298")], [Color("9a7cb8"), Color("6f5690")], Pal.ROSE, Pal.WHITE]
	for i in paints.size():
		Wood.paint_pot(to, b.shift(at, 1.16 - i * 0.29, FLOOR_Y + 0.68, 0.18), 0.095, paints[i])
	# The board with the tools, painted dark so that one sees where each of them belongs.
	to.add(Painted.block(Vector3(2.7, 1.0, 0.04), 0.012), b.shift(at, 0.0, 1.98, 0.02), Building.TIMBER, 0.8)
	var on := func(x: float, y: float, turn := 0.0) -> Transform3D: return b.shift(at, x, y, 0.055, Vector3(0.0, 0.0, turn))
	Wood.saw(to, on.call(0.62, 2.2), 0.6, Pal.RED)
	Wood.saw(to, on.call(0.76, 1.86), 0.42, Pal.YELLOW)
	for i in 3:
		Wood.hammer(to, on.call(0.42 - i * 0.22, 1.72 + 0.02 * i), 0.42 - i * 0.07)
	for i in 5:
		# Chisels, from broad to narrow.
		var x := -0.28 - i * 0.12
		to.add(Painted.tube([Vector3(x, 1.76, -0.075), Vector3(x, 1.92, -0.075)], [0.024, 0.018], 7, 1), at, [Pal.RED, Pal.YELLOW, Wood.TEAL, Pal.GINGER, Pal.LEAF][i])
		to.add(Painted.bar([Vector3(x, 1.92, -0.075), Vector3(x, 2.16 - i * 0.015, -0.075)], 0.045 - i * 0.006, 0.01, Vector3.FORWARD, 0.0), at, Wood.STEEL)
	for i in 2:
		# Brushes.
		var x := -0.98 - i * 0.16
		to.add(Painted.bar([Vector3(x, 2.0, -0.07), Vector3(x, 2.24, -0.07)], 0.035, 0.02, Vector3.FORWARD, 0.006), at, Wood.OAK)
		to.add(Painted.bar([Vector3(x, 2.0, -0.07), Vector3(x, 1.94, -0.07)], 0.1, 0.035, Vector3.FORWARD, 0.006), at, Wood.STEEL)
		to.add(Painted.bar([Vector3(x, 1.94, -0.07), Vector3(x, 1.82, -0.07)], [0.1, 0.075], 0.03, Vector3.FORWARD, 0.006), at, [Pal.RED, Wood.TEAL][i])
	to.add(Painted.bar([Vector3(0.62, 2.41, -0.06), Vector3(-1.15, 2.41, -0.06)], 0.05, 0.012, Vector3.FORWARD, 0.0), at, Pal.YELLOW)
	for i in 12:
		to.add(Painted._box(Vector3(0.008, 0.03 if i % 3 == 0 else 0.018, 0.004)), b.shift(at, 0.55 - i * 0.15, 2.42, 0.069), Pal.DARK)


## Two dozen things that tick, and a cord that sets them all going.
func _clock_wall() -> void:
	b.part("left")
	var to := b.fine
	var wall := Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-X + 0.2, 0.0, 0.0))
	for it: Array in CLOCKS:
		var frame := b.shift(wall, it[0], it[1])
		var where: Dictionary = Wood.clock(to, frame, it[2], it[3], it[4], it[5])
		where["frame"] = frame
		where["size"] = it[3]
		where["off"] = dice.randf() * TAU
		_where.append(where)
	# The tall one in the corner, with somebody living in it.
	var tall := Transform3D(Basis(Vector3.UP, -PI * 0.5 + 0.62), Vector3(-X + 0.4, FLOOR_Y, Z1 - 0.42))
	var its: Dictionary = Wood.tall_clock(to, tall, 1.95, Wood.NUT, Wood.OAK)
	its["frame"] = tall * Transform3D(Basis.IDENTITY, Vector3(0.0, its["up"], 0.0))
	its["swing"] = (its["swing"] as Vector3) - Vector3(0.0, its["up"], 0.0)
	its["size"] = 0.0
	its["off"] = dice.randf() * TAU
	_where.append(its)
	b.solid(tall, Vector3(0.7, 1.95, 0.5), Vector3(0.0, 0.97, 0.24), "thing")
	_tall_door = Node3D.new()
	var leaf := Painted.new()
	var w: float = its["wide"] * 0.82
	var h: float = its["high"]
	leaf.add(Painted.block(Vector3(w, h, 0.035), 0.01), Transform3D(Basis.IDENTITY, Vector3(-w * 0.5, 0.0, 0.0)), Wood.NUT, 0.7)
	leaf.add(Painted.relief(Building.picture("heart", w * 0.5), 0.012, 0.004), Transform3D(Basis.IDENTITY, Vector3(-w * 0.5, h * 0.18, -0.017)), Pal.RED)
	leaf.put(Painted.ball(0.02, 7, 4), Vector3(-w * 0.88, 0.0, -0.03), Building.GILT)
	_tall_door.add_child(leaf.shown(false))
	_tall_door.transform = tall * Transform3D(Basis.IDENTITY, Vector3(w * 0.5, 1.95 * 0.455, -(its["wide"] as float) * 0.8))
	_tall_door.position = b.crooked(_tall_door.position)
	_tall_door.set_meta("side", Building.PART["left"])
	add_child(_tall_door)
	a_cat(tall * Vector3(0.0, 0.44, -0.2), 180.0 - 54.0, {"build": "kitten", "fur": Pal.GREY, "belly": Pal.WHITE, "stripes": Cast.TABBY_GREY, "socks": Pal.WHITE}, "sit", "left")
	# What moves: all birds, all pendulums and all hands in one draw each.
	var bird := Painted.new()
	Wood.cuckoo(bird)
	_birds = _many(bird, CLOCKS.size())
	var swing := Painted.new()
	Wood.pendulum(swing)
	_swings = _many(swing, _where.size())
	for k in 2:
		var hand := Painted.new()
		Wood.hand(hand, [0.1, 0.16][k])
		_hands.append(_many(hand, _where.size()))
	_move_clocks()
	# The cord, with a wooden ring at its end.
	_cord = Node3D.new()
	var cord := Painted.new()
	cord.add(Painted.tube([Vector3.ZERO, Vector3(0.0, -0.42, 0.0)], 0.012, 5, 1), Transform3D.IDENTITY, Pal.RED)
	var ring := []
	for i in 11:
		ring.append(Vector3(sin(i * TAU / 10.0) * 0.055, -0.475 + cos(i * TAU / 10.0) * 0.055, 0.0))
	cord.add(Painted.tube(ring, 0.016, 6, 1), Transform3D.IDENTITY, Pal.YELLOW)
	_cord.add_child(cord.shown(false))
	_cord.transform = b.shift(wall, CORD, 1.52, 0.3)
	_cord.position = b.crooked(_cord.position)
	_cord.set_meta("side", Building.PART["left"])
	_cord.set_meta("at", _cord.position)
	add_child(_cord)
	var touch := Touchable.new()
	touch.word = "Vedä narusta"
	touch.near = 1.0
	touch.rest = 0.8
	touch.done = _pull_the_cord
	touch.position = Vector3(-X + 0.85, FLOOR_Y + 0.2, CORD)
	add_child(touch)


func _many(paint: Painted, count: int) -> MultiMesh:
	var one := paint.shown(false)
	var all := MultiMesh.new()
	all.transform_format = MultiMesh.TRANSFORM_3D
	all.mesh = one.mesh
	all.instance_count = count
	all.custom_aabb = AABB(Vector3(-X - 0.5, 0.0, -2.0), Vector3(2.0, 3.5, 5.0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = all
	node.material_override = one.material_override
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 24.0
	node.set_meta("side", Building.PART["left"])
	add_child(node)
	one.free()
	return all


## A bed one may jump on, or lie down in.
func _bed() -> void:
	b.part("right")
	var at := Transform3D(Basis.IDENTITY, BED)
	Wood.bed_frame(b.inner, at, 1.5, 2.0, TEAL, Pal.YELLOW)
	b.solid(at, Vector3(1.55, 1.3, 0.1), Vector3(0.0, 0.65, 1.02), "thing")
	b.solid(at, Vector3(1.55, 0.62, 0.1), Vector3(0.0, 0.31, -1.02), "thing")
	b.solid(at, Vector3(1.5, 0.3, 2.0), Vector3(0.0, 0.15, 0.0), "thing")
	var soft := Painted.new()
	Wood.bedding(soft, Transform3D.IDENTITY, 1.44, 1.94, 0.52)
	var bed := a_springy(b.shift(at, 0.0, 0.1), Vector3(1.4, 0.56, 1.9), soft)
	bed.get_child(1).set_meta("bounce", 0.74)
	bed.sound = "foomp"
	bed.stiff = 170.0
	bed.still = 6.0
	bed.give = 0.75
	bed.bits = Pal.WHITE
	bed.set_meta("side", Building.PART["right"])
	var rest: Node3D = Props.rest(bed, "lie", [[Vector3(0.0, 0.5, -0.12), 0.0]])
	rest.sat.connect(func(_seat: int) -> void: world.player.rig.show_from(_from_the_foot, 0.9, true))
	rest.rose.connect(func(_seat: int) -> void: world.player.rig.stop_showing(0.8))
	# Beside it a little cupboard with a lamp and a book, over its head a picture of the moon.
	var by := Transform3D(Basis.IDENTITY, Vector3(1.38, FLOOR_Y, Z1 - 0.42))
	Wood.drawers(b.inner, by, Vector3(0.4, 0.55, 0.36), [0.0, 0.0], Pal.CREAM, Pal.YELLOW, Pal.RED)
	Wood.lamp(b.inner, b.shift(by, 0.04, 1.04), 0.02, 0.17, "bell", Pal.RED, Pal.CREAM)
	b.inner.add(Painted.lathe([Vector2(0.09, 0.0), Vector2(0.06, 0.03), Vector2(0.03, 0.1), Vector2(0.05, 0.18), Vector2(0.02, 0.24), Vector2(0.015, 0.36), Vector2(0.0, 0.36)], 9), b.shift(by, 0.04, 0.55), Pal.CREAM)
	b.solid(by, Vector3(0.42, 0.56, 0.38), Vector3(0.0, 0.28, 0.0), "thing")
	b.part("back")
	Wood.framed(b.inner, Transform3D(Basis(Vector3.BACK, 0.03), Vector3(2.4, 2.14, Z1 - 0.21)), 0.7, 0.62, Pal.YELLOW, Sea_NIGHT, "moon", Pal.CREAM)


const Sea_NIGHT := [Color("4d6491"), Color("35466c")]


func _from_the_foot() -> Transform3D:
	return Transform3D(Basis.IDENTITY, to_global(Vector3(1.1, FLOOR_Y + 1.75, -0.75))).looking_at(to_global(BED + Vector3(0.0, 0.5, 0.25)), global_basis.y.normalized())


## The rocking chair at the show window: it always moves a little.
func _rocking_chair() -> void:
	b.part("front")
	var size := 1.28
	_rocker = Node3D.new()
	_rocker.transform = Transform3D(Basis(Vector3.UP, 0.3), b.crooked(Vector3(-2.28, FLOOR_Y + 0.72 * size, FRONT + 0.92)))
	var paint := Painted.new()
	Wares.rocking_chair(paint, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), Vector3(0.0, -0.72 * size, 0.0)), Pal.RED, Pal.CREAM)
	_rocker.add_child(paint.shown(true))
	add_child(_rocker)
	var rest: Node3D = Props.rest(_rocker, "sit", [[Vector3(0.0, (0.36 - 0.72) * size, -0.02), 0.0]])
	rest.sat.connect(func(_seat: int) -> void: _rocking = true)
	rest.rose.connect(func(_seat: int) -> void: _rocking = false)
	b.solid(Transform3D(Basis(Vector3.UP, 0.3), Vector3(-2.28, FLOOR_Y, FRONT + 0.92)), Vector3(0.62, 0.42, 0.6), Vector3(0.0, 0.21, 0.04), "thing")
	# In the window: a small table with a plant, a stool with a cushion.
	Wood.stool(b.inner, Transform3D(Basis.IDENTITY, Vector3(-1.2, FLOOR_Y, FRONT + 0.48)), 0.2, 0.46, Wood.OAK, Pal.YELLOW)
	Wares.plant(b.inner, Transform3D(Basis.IDENTITY, Vector3(-1.2, FLOOR_Y + 0.5, FRONT + 0.48)), 0.46, "daisies", Pal.RED, dice)
	b.solid_post(Transform3D(Basis.IDENTITY, Vector3(-1.2, FLOOR_Y, FRONT + 0.48)), 0.2, 0.9, "thing")


## The things she can buy for her home stand here as they are at home: [name in furniture.gd's MODELS, where, how much
## turned, size, how wide and tall it is in her way]. A knight keeps the door outside.
const FOR_HOME := [
	["knight", Vector3(2.55, FLOOR_Y, FRONT - 0.5), 0.25, 0.92, Vector2(0.24, 1.5)],
	["teddy", Vector3(-2.38, FLOOR_Y, 0.42), -1.15, 0.72, Vector2(0.4, 0.85)],
	["gramophone", Vector3(2.42, FLOOR_Y, -0.98), 1.35, 0.85, Vector2(0.34, 0.8)],
]

func _things_for_her_home() -> void:
	# (Her home's own models: the whole list is there only once the area "koti" has been joined.)
	var models: Dictionary = (load("res://scripts/furniture.gd") as GDScript).get_script_constant_map().get("MODELS", {})
	for outer: bool in [true, false]:
		var paint: RefCounted = (load("res://scripts/home/paint.gd") as GDScript).new()
		for it: Array in FOR_HOME:
			var at: Vector3 = it[1]
			if (at.z < FRONT) != outer or not models.has(it[0]):
				continue
			var script := "res://scripts/home/" + String(models[it[0]][0])
			if not ResourceLoader.exists(script):
				continue
			paint.call("take", Callable(load(script) as GDScript, models[it[0]][1]), Transform3D(Basis(Vector3.UP, it[2]).scaled(Vector3.ONE * float(it[3])), at))
			var wide: Vector2 = it[4]
			if wide.x > 0.0:
				b.solid_post(Transform3D(Basis.IDENTITY, at), wide.x, wide.y, "thing")
		if paint.call("is_empty"):
			continue
		var shown: MeshInstance3D = paint.call("shown", outer)
		shown.visibility_range_end = 30.0 if outer else 14.0
		add_child(shown)


## Chairs in a crooked tower, rolled rugs in a basket, lampshades under the roof, pictures.
func _things_on_show() -> void:
	b.part("front")
	var tower := Transform3D(Basis(Vector3.UP, -0.5), Vector3(2.78, FLOOR_Y, FRONT + 0.62))
	Wood.chair(b.inner, tower, 0.46, 0.4, Pal.YELLOW, Wood.TEAL, "slats", 0.9)
	Wood.chair(b.inner, tower * Transform3D(Basis.from_euler(Vector3(0.0, 0.5, 0.06)), Vector3(0.0, 0.47, 0.0)), 0.4, 0.36, Pal.RED, Pal.CREAM, "heart", 0.9)
	Wood.chair(b.inner, tower * Transform3D(Basis.from_euler(Vector3(0.0, -0.3, -0.07)), Vector3(-0.02, 0.89, 0.0)), 0.34, 0.31, [Color("6f9fc4"), Color("4c7298")], Pal.YELLOW, "cat", 0.9)
	Wood.stool(b.inner, tower * Transform3D(Basis.from_euler(Vector3(0.0, 0.4, 0.05)), Vector3(0.0, 1.25, 0.0)), 0.13, 0.26, Wood.OAK, Pal.RED)
	b.solid(tower, Vector3(0.5, 1.5, 0.5), Vector3(0.0, 0.75, 0.0), "thing")
	b.part("middle")
	# The rug in the middle: rings of all the colours of rags.
	var lying := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-0.72, FLOOR_Y + 0.004, -0.4))
	var rings_of := [Pal.RED, Pal.CREAM, Wood.TEAL, Pal.YELLOW, Wood.PATCHES[4], Pal.CREAM, Pal.RED]
	for i in rings_of.size():
		b.inner.add(Painted.relief(Painted.round_edge(0.98 - i * 0.135, 22), 0.008 + i * 0.003, 0.003), lying * Transform3D(Basis.IDENTITY.scaled(Vector3(1.12, 0.86, 1.0)), Vector3.ZERO), rings_of[i])
	b.part("right")
	Wares.basket(b.inner, Transform3D(Basis.IDENTITY, Vector3(X - 0.52, FLOOR_Y, -0.32)), 0.24, 0.34, Wares.STRAW, [], 0.05, null, false)
	for i in 3:
		Wares.rug_roll(b.inner, Transform3D(Basis.from_euler(Vector3(0.1 - i * 0.1, i * 2.1, 0.12 * (i - 1))), Vector3(X - 0.52 + 0.09 * (i - 1), FLOOR_Y + 0.08, -0.32 + 0.08 * (i % 2))) * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.0, 0.45, 0.0)), 0.95, 0.085, [Pal.RED, Wood.TEAL, Pal.YELLOW][i], Pal.CREAM)
	b.solid_post(Transform3D(Basis.IDENTITY, Vector3(X - 0.52, FLOOR_Y, -0.32)), 0.26, 0.9, "thing")
	# Lampshades of every kind at every height.
	b.part("roof")
	for it: Array in [[0.15, -0.55, 0.62, 0.26, "bell", Pal.RED, Pal.CREAM], [0.72, 0.1, 0.95, 0.2, "cone", Wood.TEAL, Pal.YELLOW], [1.35, -0.5, 0.5, 0.22, "drum", Pal.YELLOW, Pal.RED], [2.0, -0.15, 0.85, 0.19, "bell", Wood.PATCHES[4], Pal.CREAM], [-0.55, 0.75, 0.62, 0.2, "tulip", Pal.ROSE, Pal.CREAM]]:
		var y: float = float(b.under.call(it[0], it[1])) - 0.25
		Wood.lamp(b.inner, b.frame * Transform3D(Basis.IDENTITY, Vector3(it[0], y, it[1])), y - 2.62 + float(it[2]) * 0.35, it[3], it[4], it[5], it[6])


# ------------------------------------------------------------ what happens in it

## The cord: every cuckoo comes out, and together they sing.
func _pull_the_cord() -> void:
	_pull = 1.0
	Sfx.play("ratchet", -7.0, 0.8)
	if _singing >= 0.0:
		return
	rings += 1
	_notes.clear()
	var at := 0.85
	for it: Array in SONG:
		_notes.append([at, at + float(it[1]) * BEAT, int(it[0]), int(it[2])])
		at += float(it[1]) * BEAT
	_note = -1
	_singing = 0.0
	_watching = true
	var girl: Node3D = world.player
	girl.rig.show_from(_before_the_clocks, 0.8)
	girl.velocity = Vector3.ZERO
	girl.facing = -global_basis.x.normalized()
	girl.girl.global_basis = Basis.looking_at(girl.facing, global_basis.y.normalized())
	girl.girl.pose_as(_marvel, 0.25)


func _before_the_clocks() -> Transform3D:
	var far := sin(_singing * 0.25) * 0.3
	return Transform3D(Basis.IDENTITY, to_global(Vector3(-0.85 - far * 0.3, FLOOR_Y + 1.52, 0.2 + far))).looking_at(to_global(Vector3(-X + 0.2, FLOOR_Y + 1.36, CORD + 0.04)), global_basis.y.normalized())


## She looks from one bird to the next and claps in time.
func _marvel(_seconds: float, _girl: Node3D) -> Dictionary:
	var beat := maxf(0.0, _singing - 0.85) / BEAT
	var go := minf(beat, 1.0)
	var clap := absf(cos(beat * PI / 3.0)) * go
	var look := 0.0
	if _note >= 0 and int(_notes[_note][3]) >= 0:
		look = clampf(CORD - float(CLOCKS[_notes[_note][3]][0]), -1.0, 1.0)
	return {"pose": [0.0, 0.0, 0.05 * clap, 0.05 * clap, 1.2 * go, 1.2 * go, -0.12 + 0.36 * clap, -0.12 + 0.36 * clap, 0.9, 0.9, 0.08, -0.02],
			"up": 0.02 * clap, "head": Vector3(0.28, look * 0.5, 0.0), "laugh": beat > 2.0, "tail": 0.7, "ears": 0.2 * clap}


func _near(delta: float, at: Vector3) -> void:
	_time += delta
	_birds_of_saw.live(delta, at)
	var girl: Node3D = world.player
	if _singing >= 0.0:
		_singing += delta
		for i in _notes.size():
			if _singing >= float(_notes[i][0]) and i > _note:
				_note = i
				Sfx.play("kukkuu", -6.0, pow(2.0, float(_notes[i][2]) / 12.0))
				if int(_notes[i][3]) < 0:
					for more: int in [-12, 4, 7]:
						Sfx.play("kukkuu", -10.0, pow(2.0, more / 12.0))
					Sfx.play("meow2", -9.0, 1.25)
		if _singing > float(_notes[-1][1]) + 1.3:
			_singing = -1.0
	if _watching and (_singing < 0.0 or girl.riding or girl.girl.speed > 1.2 or not inside):
		_watching = false
		girl.girl.pose_as(Callable(), 0.25)
		girl.rig.stop_showing(0.8)
	_saw_on(delta)
	if at.length() > 14.0:
		return
	# The chair at the window.
	_rock = lerpf(_rock, 0.2 if _rocking else 0.035, 1.0 - exp(-delta * 1.6))
	_rocker.rotation = Vector3(_rock * sin(_time * 2.5), 0.3, 0.0)
	if at.length() > 10.0 and _singing < 0.0:
		return
	_together = move_toward(_together, 1.0 if _singing >= 0.0 else 0.0, delta * (1.4 if _singing >= 0.0 else 0.06))
	_whirl += delta * (9.0 if _singing >= 0.0 and _singing < 1.2 else 0.0)
	_pull = move_toward(_pull, 0.0, delta * 2.2)
	_cord.position = (_cord.get_meta("at") as Vector3) - Vector3(0.0, 0.16 * sin(_pull * PI), 0.0)
	_cord.rotation.z = 0.05 * sin(_time * 1.7)
	var last: float = _notes[-1][0] if _singing >= 0.0 else 0.0
	var wide := 1.9 if _singing >= last and _singing >= 0.0 else 0.0
	_tall_door.rotation.y = lerpf(_tall_door.rotation.y, _tall_turn() + wide, 1.0 - exp(-delta * (9.0 if wide > 0.0 else 3.0)))
	_move_clocks()


func _tall_turn() -> float:
	return -PI * 0.5 + 0.62


func _move_clocks() -> void:
	for i in _where.size():
		var it: Dictionary = _where[i]
		var frame: Transform3D = it["frame"]
		var size: float = it["size"]
		var r: float = it["r"]
		# Every clock has its own opinion about the time.
		var hour := lerpf(float(it["off"]) + _time * 0.004, 0.0, smoothstep(0.0, 1.0, _together))
		var turns := [hour + _whirl * 0.3, hour * 12.0 * (1.0 - smoothstep(0.0, 1.0, _together)) + _whirl]
		if _together >= 1.0:
			turns = [0.0, 0.0]
		for k in 2:
			var long: float = r * [0.52, 0.8][k]
			_hands[k].set_instance_transform(i, _bent(frame * Transform3D(Basis(Vector3.BACK, turns[k]).scaled_local(Vector3(long, long, 0.1)), Vector3(0.0, 0.0, float(it["face"]) - 0.004 * k))))
		var beat := sin(_time * (5.2 if size > 0.0 else 2.6) + i * 1.3) * (0.2 if size > 0.0 else 0.13)
		var length := 0.42 * size if size > 0.0 else 0.4
		_swings.set_instance_transform(i, _bent(frame * Transform3D(Basis(Vector3.BACK, beat).scaled_local(Vector3.ONE * length), it["swing"])))
		if i < CLOCKS.size():
			var out := 0.0
			var bow := 0.0
			if _singing >= 0.0 and _note >= 0:
				var note: Array = _notes[_note]
				if int(note[3]) == i or int(note[3]) < 0:
					var t := _singing - float(note[0])
					var long: float = float(note[1]) - float(note[0])
					out = smoothstep(0.0, 0.07, t) * (1.0 - smoothstep(long * 0.75, long, t) * (0.0 if _next_is(i) else 1.0))
					bow = 0.55 * sin(minf(t / 0.2, 1.0) * PI)
			var door: Vector3 = it["door"]
			_birds.set_instance_transform(i, _bent(frame * Transform3D(Basis(Vector3.RIGHT, -bow).scaled_local(Vector3.ONE * size * lerpf(0.7, 2.15, out)), door + Vector3(0.0, -0.02 + 0.03 * out, 0.06 - 0.32 * out) * size)))


## Whether the bird that sings now also sings the next note: then it stays out.
func _next_is(i: int) -> bool:
	return _note + 1 < _notes.size() and int(_notes[_note + 1][3]) == i


## The house is a little crooked, and so is all that hangs in it.
func _bent(at: Transform3D) -> Transform3D:
	return Transform3D(at.basis, _crook_of(at.origin))


func _crook_of(at: Vector3) -> Vector3:
	return at if b == null else b.crooked(at)


# ------------------------------------------------------------ sawing

## Three times to and fro each time she takes hold of it; at the third a piece falls off.
func _saw_it() -> void:
	if _sawing >= 0.0 or _falls >= 0.0:
		return
	_sawing = 0.0
	_sawn += 1
	var girl: Node3D = world.player
	girl.velocity = Vector3.ZERO
	var up := global_basis.y.normalized()
	var way := _saw.global_position - girl.global_position
	girl.facing = (way - up * way.dot(up)).normalized()
	girl.girl.global_basis = Basis.looking_at(girl.facing, up)
	girl.girl.pose_as(_pushing, 0.15)
	if not _by_the_log:
		_by_the_log = true
		girl.rig.show_from(_from_the_yard, 0.7, true)


func _from_the_yard() -> Transform3D:
	return Transform3D(Basis.IDENTITY, to_global(Vector3(X + 3.75, 1.4, -0.8))).looking_at(to_global(Vector3(X + 1.6, 0.42, 0.0)), global_basis.y.normalized())


func _pushing(_seconds: float, _girl: Node3D) -> Dictionary:
	var to_and_fro := sin(_sawing * TAU / 0.5)
	return {"pose": [0.25, -0.2, 0.2, 0.1, 1.05 + 0.35 * to_and_fro, 0.7 - 0.2 * to_and_fro, 0.1, 0.1, 0.5 - 0.4 * to_and_fro, 0.7, 0.2, 0.2 + 0.08 * to_and_fro], "up": 0.0, "head": Vector3(-0.2, -0.1, 0.0), "tail": 0.5}


func _saw_on(delta: float) -> void:
	var home: Vector3 = _saw.get_meta("at")
	_rested = 0.0 if _sawing >= 0.0 or _falls >= 0.0 else _rested + delta
	if _by_the_log and (_rested > 2.2 or world.player.riding or world.player.girl.speed > 1.2):
		_by_the_log = false
		world.player.rig.stop_showing(0.8)
	if _sawing >= 0.0:
		var before := int(_sawing / 0.25)
		_sawing += delta
		if int(_sawing / 0.25) != before:
			Sfx.play("dash", -15.0, 0.75 if before % 2 == 0 else 0.95)
			for i in 2:
				var from := _saw.global_position - global_basis.y * 0.15
				Puffs._fly(self, from, from + global_basis * Vector3(randf_range(-0.2, 0.2), randf_range(-0.6, -0.3), randf_range(-0.5, 0.1)), randf_range(0.02, 0.035), Mat.pair(Wood.PINE), 0.5)
		if _sawing > 1.5 or world.player.riding or world.player.girl.speed > 1.2:
			_sawing = -1.0
			world.player.girl.pose_as(Callable(), 0.2)
			if _sawn % 3 == 0:
				_falls = 0.0
	var deep := 0.07 * (float((_sawn - (1 if _sawing >= 0.0 else 0)) % 3) + (clampf(_sawing / 1.5, 0.0, 1.0) if _sawing >= 0.0 else 0.0))
	if _falls >= 0.0:
		_falls += delta
		deep = 0.2
		var t := minf(_falls / 0.4, 1.0)
		var stump: Vector3 = _stump.get_meta("home", _saw.get_meta("stump"))
		_stump.position = stump + Vector3(0.28 * t, -0.55 * t * t, 0.0)
		_stump.rotation.z = -1.35 * t
		if _falls >= 0.4 and _falls - delta < 0.4:
			Sfx.play("stick", -4.0, 0.6)
		_stump.scale = Vector3.ONE * (1.0 - smoothstep(2.6, 2.9, _falls))
		if _falls > 3.0:
			_falls = -1.0
			_stump.position = stump
			_stump.rotation = Vector3.ZERO
			_stump.scale = Vector3.ONE
			Sfx.play("pop", -14.0, 0.8)
	_saw.position = home + Vector3(0.0, -deep, 0.14 * sin(_sawing * TAU / 0.5) if _sawing >= 0.0 else 0.0)
