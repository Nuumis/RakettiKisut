extends "res://scripts/shop_house.gd"
## Kalakauppa: a boathouse of weathered blue boards on posts, and its roof is a whole boat, upturned: white and red, with
## portholes, a rudder and its name on its side. Buoys hang along its rail, a fish of cloth swims in the wind over it.
## Fish lie on ice under an awning, a boat is being painted behind the house. Inside one stands under the ribs of the
## boat. Whoever takes the helm sees the sea in the porthole, and the whole house sails; and on the wall there is a
## wooden fish that sings (singing_fish.gd).

const Wares := preload("res://scripts/wares.gd")
const Sweets := preload("res://scripts/sweets.gd")
const Wear := preload("res://scripts/shop_wear.gd")
const Sea := preload("res://scripts/shop_sea.gd")
const Touchable := preload("res://scripts/touchable.gd")
const SingingFish := preload("res://scripts/singing_fish.gd")
const Floats := preload("res://scripts/fishing_floats.gd")
const Things := preload("res://scripts/fishing_things.gd")
const Decor := preload("res://scripts/decor.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Mat := preload("res://scripts/mat.gd")

const WALL := [Color("a8c6cf"), Color("7698a9")]
const TRIM := Building.CORNER
const DOOR_PAINT := [Color("5d8fae"), Color("41698a")]
const PLANK := [Color("d8bd94"), Color("a98c68")]
const LIGHT_BOARD := [Color("eef0df"), Color("c4cbbb")]
const PANEL := [Color("9cc7c6"), Color("6d9ca3")]
const BOARD_IN := [Color("dfc49a"), Color("ad8d66")]
const NAVY := Sea.NAVY

const BACK := 0.3
const FRONT := BACK - 2.2
const FLOOR_Y := 0.35
const X := 3.1
const Z1 := BACK + 2.2
## The boat on the roof: half its length, its depth, half its breadth; and how high its rail is over the ground.
const BOAT := Vector3(4.9, 2.55, 2.85)
const RAIL := 2.85
const DOOR := 0.62
const DOOR_WIDE := 1.92
const PORT := Vector2(2.27, 1.66)     # the porthole where the sea is, and how wide it is
const PORT_WIDE := 1.08
const HELM := Vector3(2.27, FLOOR_Y, -0.9)
const TANK := Vector3(2.88, FLOOR_Y, 1.12)
const DECK_END := FRONT - 1.35
const NET := Vector2(-2.7, 4.05)

var dice := RandomNumberGenerator.new()
var singer: SingingFish
var _net: Node3D
## How often somebody has taken the helm.
var sails := 0

var _wheel: Node3D
var _waves: Array[Node3D] = []
var _ship: Node3D
var _jumper: Node3D          # a fish that leaps over the waves
var _lamps_hung: Array[Node3D] = []
var _shoal: Array = []       # the fish in the tank: [node, how far round, how fast, how high, how wide]
var _gull: Node3D
var _gull_head: Node3D
var _gull_hop := 0.0
var _gull_home := Vector3.ZERO
var _sailing := -1.0
var _dancing := false
var _songs := 0
var _roll := 0.0
var _time := 0.0
var _dip := 0


func _build() -> void:
	dice.seed = 8
	b = Building.new(12)
	b.crook = Vector4(-0.004, 0.004, 0.003, 0.002)
	bouncy = 0.9
	b.room(X * 2.0, Z1 - FRONT, FLOOR_Y, RAIL, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, BACK)))
	b.under = _under
	b.roof_at = b.frame
	b.slopes = [func(u: float, v: float) -> Vector3: return _skin(lerpf(-1.0, 1.0, u), 1.0 - v, 1.0),
			func(u: float, v: float) -> Vector3: return _skin(lerpf(1.0, -1.0, u), 1.0 - v, -1.0)]
	_house_walls()
	_boat_roof()
	_front()
	_sides()
	_yard()
	_inside()
	keeper_at(Vector3(0.45, 0.93, 1.74))
	spots = [Vector3(0.45, 0.45, 0.36)]
	yard = [Vector2(2.3, 4.2), Vector2(1.2, 4.3), Vector2(3.5, 4.1), Vector2(-0.4, 3.1), NET + Vector2(-0.5, 0.0), NET + Vector2(0.5, 0.0)]
	room = AABB(Vector3(-X, 0.0, FRONT), Vector3(X * 2.0, 4.4, Z1 - FRONT))
	plot = Rect2(-5.1, -3.7, 9.9, 7.4)
	porches = [AABB(Vector3(-X, 0.0, DECK_END), Vector3(X * 2.0, 2.7, 1.4))]
	cut_room({"front": ["porch"]})
	cuts.append([Vector3.UP, RAIL - 0.1, [Building.PART["roof"]], []])
	door_bell(Vector3(DOOR, 2.5, FRONT + 0.2))
	lamps = [[Vector3(-0.5, 2.5, 0.2), 3.6]]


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


# ------------------------------------------------------------ the boat on the roof

## A point of the upturned boat, in the metres of the room (its middle at 0): `t` along it from -1 to 1, `s` from its
## rail (0) to its keel (1), `side`: 1 for the front.
func _skin(t: float, s: float, side: float, off := 0.0) -> Vector3:
	var p: Vector3 = Sea.hull(BOAT, t, s, side, off)
	return Vector3(p.x, RAIL - p.y, -p.z)


## How high the boat is over the room at a place in it.
func _under(x: float, z: float) -> float:
	var k := clampf(absf(x) / BOAT.x, 0.0, 0.98)
	var beam := BOAT.z * pow(1.0 - pow(k, 4.0), 0.6)
	var a := acos(pow(clampf(absf(z) / beam, 0.0, 1.0), 1.0 / 0.85))
	return RAIL - BOAT.y * 0.28 * k * k * k + BOAT.y * (1.0 - 0.5 * pow(k, 2.6)) * pow(sin(a), 0.9) - 0.05


## A frame on its skin: -Z looks out of it, Y goes up along it.
func _on_boat(t: float, s: float, side := 1.0, off := 0.0) -> Transform3D:
	var p := _skin(t, s, side, off)
	var up := (_skin(t, minf(s + 0.03, 1.0), side) - _skin(t, maxf(s - 0.03, 0.0), side)).normalized()
	var along := Vector3.RIGHT * side
	return b.frame * Transform3D(Basis(along, up, along.cross(up).normalized()), p)


func _boat_roof() -> void:
	b.part("roof")
	var at := b.frame * Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0.0, RAIL, 0.0))
	var red := Sea.HULL
	Sea.boat(b.out, at, BOAT, [[0.0, 0.14, Painted.tone(TRIM, -0.04)], [0.14, 0.27, TRIM], [0.27, 0.32, NAVY], [0.32, 0.45, red], [0.45, 0.58, Painted.tone(red, 0.06)],
			[0.58, 0.72, Painted.tone(red, -0.05)], [0.72, 0.86, Painted.tone(red, 0.03)], [0.86, 1.0, Painted.tone(red, -0.03)]], Building.TIMBER, [], 4.0, 22)
	# What one sees of its inside from under its rail.
	for side: float in [-1.0, 1.0]:
		var strip := []
		for s: float in [0.0, 0.25, 0.5]:
			var row := []
			for i in 13:
				row.append(_skin(sin(lerpf(-1.0, 1.0, i / 12.0) * PI * 0.5), s, side, -0.07))
			strip.append(row)
		b.out.add(Painted.sheet(strip, false, side < 0.0), b.frame, Painted.tone(BOARD_IN, -0.14), 0.8)
		for i in 9:
			var t := lerpf(-0.86, 0.86, i / 8.0)
			b.out.add(Painted.bar([_skin(t, 0.0, side, -0.1), _skin(t, 0.2, side, -0.1), _skin(t, 0.42, side, -0.1)], 0.1, 0.07, Vector3.UP, 0.0, 0), b.frame, Building.TIMBER, 0.8)
	# Its keel, and the stems at both ends, which reach a little under the rail.
	var keel := []
	for i in 13:
		var t := lerpf(-1.0, 1.0, i / 12.0)
		keel.append(_skin(t, 1.0, 1.0) + Vector3(0.0, 0.1, 0.0))
	b.out.add(Painted.bar(keel, 0.17, 0.26, Vector3.UP, 0.03), b.frame, Building.TIMBER, 0.8)
	for s: float in [-1.0, 1.0]:
		b.out.add(Painted.bar([_skin(s, 1.0, 1.0) + Vector3(s * 0.05, 0.2, 0.0), _skin(s, 0.4, 1.0) + Vector3(s * 0.08, 0.0, 0.0), _skin(s, 0.0, 1.0) + Vector3(s * 0.04, -0.3, 0.0)], 0.16, 0.24, Vector3.RIGHT * s, 0.03), b.frame, Building.TIMBER, 0.8)
	# The rudder at the stern, upside down like all of it.
	var rudder := [Vector2(0.0, -0.25), Vector2(0.5, 0.1), Vector2(0.62, 0.62), Vector2(0.45, 1.05), Vector2(0.0, 1.12)]
	b.out.add(Painted.plate(rudder, 0.09, 0.02), b.frame * Transform3D(Basis.IDENTITY, _skin(1.0, 0.25, 1.0) + Vector3(0.18, 0.0, 0.0)), Painted.tone(NAVY, 0.08), 0.7)
	for y: float in [0.05, 0.75]:
		b.out.put(Painted.block(Vector3(0.36, 0.07, 0.15), 0.02), b.frame * (_skin(1.0, 0.25, 1.0) + Vector3(0.2, y, 0.0)), Building.IRON)
	# Its shadow, and what is solid of it.
	for flip in 2:
		var rows := []
		for j in 4:
			var row := []
			for i in 9:
				row.append(_skin(sin(lerpf(-1.0, 1.0, i / 8.0) * PI * 0.5), j / 3.0, 1.0 if flip == 0 else -1.0))
			rows.append(row)
		b.caster.add(Painted.sheet(rows), b.frame, red)
		b.caster.add(Painted.sheet(rows, false, true), b.frame, red)
	for piece: Array in [[-0.97, -0.55], [-0.55, 0.0], [0.0, 0.55], [0.55, 0.97]]:
		var points := PackedVector3Array()
		for t: float in piece:
			for s: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
				for side: float in [-1.0, 1.0]:
					points.append(_skin(t, s, side, 0.03))
		b.solids.append([points, b.frame, "wall"])
	# Portholes shine in its side, more of them behind.
	for it: Array in [[-0.42, 0.47, 1.0], [0.02, 0.47, 1.0], [0.46, 0.47, 1.0], [-0.3, 0.42, -1.0], [0.3, 0.42, -1.0]]:
		var there := _on_boat(it[0], it[1], it[2], 0.03)
		var hole := {"x": 0.0, "y": -0.27, "wide": 0.54, "high": 0.54, "arch": 1.0, "low": 1.0}
		b.casing(there, hole, 0.12, 0.13, TRIM, false)
		# Dark sea-blue glass with the sky in it: it must not be a yellow button on a red cap.
		b.out.add(Painted.relief(Painted.round_edge(0.28, 16), 0.03, 0.0), there, [Color("4f93ad"), Color("356f8b")])
		b.out.add(Painted.relief([Vector2(-0.2, -0.02), Vector2(-0.02, 0.2), Vector2(0.09, 0.2), Vector2(-0.18, -0.13)], 0.036, 0.0), there, [Color("cdeaf0"), Color("a4cdd8")])
		b.out.add(Painted.relief([Vector2(-0.06, -0.2), Vector2(0.19, 0.1), Vector2(0.21, 0.04), Vector2(0.0, -0.21)], 0.036, 0.0), there, [Color("8fc3d2"), Color("6aa3b6")])
		for k in 6:
			var a := k * TAU / 6.0 + 0.3
			b.out.put(Painted.ball(0.021, 6, 3), there * Vector3(cos(a) * 0.33, sin(a) * 0.33, -0.135), Building.GILT)
	_name_board()
	_buoys()
	# A crooked pipe behind.
	b.stove_pipe(b.frame * (_skin(-0.45, 0.72, -1.0) - Vector3(0.0, 0.2, 0.0)), 1.55, Vector3(-0.2, 0.0, 0.05))


## The name of the boat is that of the shop.
func _name_board() -> void:
	var there := _on_boat(0.0, 0.135, 1.0, 0.07)
	var wide := 4.1
	var tall := 0.66
	b.out.add(Painted.block(Vector3(wide, tall, 0.07), 0.02), there, NAVY, 0.8)
	b.caster.add(Painted._box(Vector3(wide, tall, 0.07)), there, NAVY)
	b.out.add(Painted.letters("KALAKAUPPA", 0.42, 0.055), b.shift(there, 0.0, -0.21, 0.035), TRIM)
	var rope := []
	for p: Vector2 in [Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1), Vector2(1, 1), Vector2(0, 1), Vector2(-1, 1), Vector2(-1, -1)]:
		rope.append(Vector3(p.x * (wide * 0.5 - 0.02), p.y * (tall * 0.5 - 0.02), -0.045))
	for i in rope.size() - 1:
		b.out.add(Painted.tube([rope[i], rope[i + 1]], 0.028, 6, 1), there, Sea.ROPE)
	for s: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			b.out.put(Painted.ball(0.06, 7, 5), there * Vector3(s * (wide * 0.5 - 0.02), y * (tall * 0.5 - 0.02), -0.05), Sea.ROPE)
		# A fish on each side of it.
		Sea.fish(b.out, b.shift(there, s * (wide * 0.5 + 0.52), 0.0, 0.08, Vector3(0.0, -90.0 * s, 0.0)), 0.78, 2 if s < 0.0 else 0, 9)


## Buoys on ropes along the rail.
func _buoys() -> void:
	var colors := [Pal.RED, Pal.YELLOW, NAVY, Pal.RED, Sea.SEA, Pal.YELLOW, Pal.RED]
	var places := [-0.93, -0.8, -0.69, 0.66, 0.76, 0.86, 0.95]
	for i in places.size():
		var p := _skin(places[i], 0.0, 1.0, 0.1)
		Sea.buoy(b.out, b.frame * Transform3D(Basis(Vector3.BACK, 0.05 * (i % 3 - 1)), p - Vector3(0.0, 0.03 + 0.1 * (i % 2), 0.0)), 0.125, colors[i], TRIM if i % 3 else Pal.YELLOW)


# ------------------------------------------------------------ walls, deck, stall

func _house_walls() -> void:
	var door := b.hole("front", DOOR, FLOOR_Y, DOOR_WIDE, 2.2, 0.35)
	var stall := b.hole("front", -1.76, 1.22, 1.62, 0.98)
	var port := b.hole("front", PORT.x, PORT.y - PORT_WIDE * 0.5, PORT_WIDE, PORT_WIDE, 1.0, 1.0)
	var pond := b.hole("left", 0.0, 1.05, 1.5, 1.1, 0.25)
	# Inside, the walls end at the rail of the boat: from there on one stands under its ribs.
	b.under = func(_x: float, _z: float) -> float: return RAIL + 0.05
	for side: String in ["front", "back", "left", "right"]:
		b.inside(side, LIGHT_BOARD, 0.95, PANEL, 0.2, Building.TIMBER_PALE)
		_boards_on(side)
	b.under = _under
	var holes := [b.hole("right", 0.62, 1.15, 1.05, 0.95, 0.35), b.hole("back", -1.5, 1.1, 0.9, 0.95, 0.35), b.hole("left", 0.0, 3.05, 0.7, 0.7, 1.0, 1.0), b.hole("right", 0.0, 3.05, 0.7, 0.7, 1.0, 1.0)]
	var back_door := b.hole("back", 0.9, FLOOR_Y, 0.8, 1.66, 0.4)
	b.foot(Building.STONE, 0.7, 0.02)
	b.walls("boards", WALL, TRIM)
	b.window(stall, [], TRIM, {"through": true, "down": 0, "across": 0})
	b.window(pond, DOOR_PAINT, TRIM, {"through": true, "down": 1, "across": 0, "cut": "fish"})
	b.window(holes[0], DOOR_PAINT, TRIM, {"curtains": Pal.WHITE, "cut": "fish", "flowers": [1, 4, 0]})
	b.window(holes[1], DOOR_PAINT, TRIM, {"curtains": Pal.WHITE, "cut": "fish"})
	b.window(holes[2], [], TRIM, {"frame": 0.09})
	b.window(holes[3], [], TRIM, {"frame": 0.09, "cat": 0.0})
	b.door(back_door, DOOR_PAINT, TRIM, {"cut": "round"})
	b.part("front")
	var at := b.on("front")
	b.casing(at, door, 0.16, 0.09, TRIM, false)
	# The porthole: from outside it only shines.
	b.casing(at, port, 0.12, 0.1, Building.GILT, false)
	b.bars(at, port, 1, 1, Building.GILT, 0.03, 0.02)
	b.pane(at, port, 0.05)
	b.out.add(Painted.relief(Building.picture("cat", 0.62), 0.008, 0.001), b.shift(at, PORT.x + 0.1, PORT.y - 0.16, 0.035), [Color("54332a")])
	# The two leaves of the door stand open, with a cross of boards on each. (They are the part "up": see _more_cuts.)
	b.part("up")
	for s: float in [-1.0, 1.0]:
		var hinge := b.shift(at, DOOR + s * (DOOR_WIDE * 0.5 + 0.03), FLOOR_Y, 0.02, Vector3(0.0, s * 98.0, 0.0))
		b.door_leaf(hinge, -s * 0.95, 2.05, DOOR_PAINT, 0.0, 0.0, "", TRIM)
		for flip: float in [0.0, 1.0]:
			for face: float in [-0.06, 0.05]:
				b.out.add(Painted.bar([Vector3(-s * 0.1, 0.16 + flip * 1.72, face), Vector3(-s * 0.86, 1.88 - flip * 1.72, face)], 0.1, 0.035, Vector3.FORWARD, 0.0), hinge, TRIM)
		b.solid(hinge, Vector3(0.95, 2.05, 0.08), Vector3(-s * 0.48, 1.02, 0.0), "thing")


func _front() -> void:
	b.part("middle")
	var low := Building.ground(0.0, DECK_END)
	b.deck(-X - 0.2, X + 0.25, DECK_END, FRONT + 0.03, FLOOR_Y, PLANK, 0.27, false, b.out)
	b.solid(Transform3D.IDENTITY, Vector3(X * 2.0 + 0.45, 1.0, FRONT - DECK_END), Vector3(0.02, FLOOR_Y - 0.5, (FRONT + DECK_END) * 0.5), "floor")
	b.out.add(Painted.bar([Vector3(-X - 0.22, FLOOR_Y - 0.1, DECK_END + 0.02), Vector3(X + 0.27, FLOOR_Y - 0.1, DECK_END + 0.02)], 0.16, 0.08, Vector3.FORWARD, 0.02), Transform3D.IDENTITY, Building.TIMBER, 0.8)
	b.caster.add(Painted._box(Vector3(X * 2.0 + 0.4, 0.1, FRONT - DECK_END)), Transform3D(Basis.IDENTITY, Vector3(0, FLOOR_Y - 0.06, (FRONT + DECK_END) * 0.5)), PLANK)
	# Its posts: some reach over it and carry a rope, with rings of tar and a cap of white.
	for it: Array in [[-3.2, 0.62], [-0.55, 0.62], [2.1, 0.62], [3.25, 0.62]]:
		var x: float = it[0]
		b.out.put(Painted.lathe([Vector2(0.11, low - 0.5), Vector2(0.1, FLOOR_Y + 0.4), Vector2(0.105, FLOOR_Y + 0.5)], 9), Vector3(x, 0.0, DECK_END + 0.1), Building.TIMBER, Vector3.ZERO, 1.0, 0.8)
		b.out.put(Painted.lathe([Vector2(0.115, FLOOR_Y + 0.5), Vector2(0.12, FLOOR_Y + 0.62), Vector2(0.08, FLOOR_Y + 0.68), Vector2(0.0, FLOOR_Y + 0.69)], 9), Vector3(x, 0.0, DECK_END + 0.1), TRIM)
		b.solid_post(Transform3D(Basis.IDENTITY, Vector3(x, FLOOR_Y, DECK_END + 0.1)), 0.12, 0.7, "thing")
	for it: Array in [[-3.2, -0.55, 0.2], [2.1, 3.25, 0.12]]:
		var line := []
		for i in 7:
			var u := i / 6.0
			line.append(Vector3(lerpf(it[0], it[1], u), FLOOR_Y + 0.5 - float(it[2]) * 4.0 * u * (1.0 - u), DECK_END + 0.1))
		b.out.add(Painted.tube(line, 0.03, 6, 1), Transform3D.IDENTITY, Sea.ROPE)
	b.steps(Transform3D(Basis.IDENTITY, Vector3(0.74, 0.0, DECK_END + 0.03)), FLOOR_Y, 2.35, Building.STONE_WARM)
	_stall()
	# At the other end: a barrel of oars and nets, crates to climb on.
	b.part("porch")
	var barrel := Transform3D(Basis.IDENTITY, Vector3(2.75, FLOOR_Y, FRONT - 0.38))
	Wares.barrel(b.out, barrel, 0.27, 0.62, Building.TIMBER_PALE)
	Sea.oar(b.out, barrel * Transform3D(Basis.from_euler(Vector3(0.05, 0.3, -0.1)), Vector3(0.06, 0.2, 0.05)), 1.75, TRIM, Pal.RED)
	Sea.oar(b.out, barrel * Transform3D(Basis.from_euler(Vector3(0.12, -0.5, 0.12)), Vector3(-0.07, 0.2, 0.0)), 1.6, TRIM, NAVY)
	b.solid_post(barrel, 0.28, 0.75, "thing")
	var pile := Vector2(-3.42, FRONT - 0.62)
	for k in 2:
		Wares.crate(b.out, Transform3D(Basis(Vector3.UP, [0.06, -0.12][k]), Vector3(pile.x, FLOOR_Y + k * 0.44, pile.y)), Vector3(0.74, 0.42, 0.6), [Building.TIMBER_PALE, DOOR_PAINT][k])
	b.solid(Transform3D(Basis.IDENTITY, Vector3(pile.x, FLOOR_Y, pile.y)), Vector3(0.74, 0.88, 0.62), Vector3(0.0, 0.44, 0.0), "floor")
	Wares.rope_coil(b.out, Transform3D(Basis.IDENTITY, Vector3(pile.x, FLOOR_Y + 0.87, pile.y)), 0.2, 4, Sea.ROPE)


## Fish on ice under an awning, before the window.
func _stall() -> void:
	b.part("porch")
	var at := Transform3D(Basis.IDENTITY, Vector3(-1.76, FLOOR_Y, FRONT - 0.42))
	b.out.add(Painted.block(Vector3(1.8, 0.5, 0.56), 0.02), b.shift(at, 0.0, 0.26), DOOR_PAINT, 0.8)
	for i in 6:
		b.out.add(Building.slat_shape(), b.sized(b.shift(at, -0.75 + i * 0.3, 0.04, 0.28), Vector3(0.14, 0.44, 0.02)), TRIM)
	b.out.add(Painted.relief(Building.picture("fish", 0.42), 0.02, 0.006), b.shift(at, 0.0, 0.27, 0.3), Pal.RED)
	var tray := b.shift(at, 0.0, 0.62, 0.02, Vector3(-17.0, 0.0, 0.0))
	b.out.add(Painted.block(Vector3(1.86, 0.09, 0.66), 0.02), b.shift(tray, 0.0, -0.05), Building.TIMBER_PALE, 0.8)
	Sea.on_ice(b.out, tray, 1.74, 0.58, 7, 0.4, dice, 1)
	for s: float in [-1.0, 1.0]:
		b.out.add(Painted.block(Vector3(0.05, 0.14, 0.66), 0.012), b.shift(tray, s * 0.91, 0.02), Building.TIMBER_PALE, 0.8)
	b.solid(at, Vector3(1.86, 0.8, 0.66), Vector3(0.0, 0.4, 0.0), "thing")
	b.awning(b.shift(b.on("front"), -1.76, 2.62, 0.02), 2.1, 1.12, 0.42, [NAVY, TRIM], 7, 0.18, Building.GILT)
	b.solid(b.on("front"), Vector3(2.1, 0.1, 1.2), Vector3(-1.76, 2.36, -0.58), "tent")


func _sides() -> void:
	# On the side of the pond a deck under the bow of the boat, with a bench: one sees the water from there.
	b.part("left")
	var x0 := -X - 1.75
	b.deck(x0, -X + 0.02, FRONT + 0.25, Z1 + 0.1, FLOOR_Y, PLANK, 0.27, true, b.out)
	b.solid(Transform3D.IDENTITY, Vector3(1.8, 1.0, Z1 - FRONT - 0.1), Vector3(x0 + 0.88, FLOOR_Y - 0.5, (Z1 + FRONT + 0.3) * 0.5), "floor")
	b.caster.add(Painted._box(Vector3(1.75, 0.1, Z1 - FRONT)), Transform3D(Basis.IDENTITY, Vector3(x0 + 0.88, FLOOR_Y - 0.06, BACK + 0.15)), PLANK)
	for z: float in [FRONT + 0.4, BACK + 0.2, Z1]:
		b.out.put(Painted.lathe([Vector2(0.11, -0.8), Vector2(0.1, FLOOR_Y + 0.42), Vector2(0.105, FLOOR_Y + 0.5)], 9), Vector3(x0 + 0.1, 0.0, z), Building.TIMBER, Vector3.ZERO, 1.0, 0.8)
		b.out.put(Painted.lathe([Vector2(0.115, FLOOR_Y + 0.5), Vector2(0.12, FLOOR_Y + 0.62), Vector2(0.08, FLOOR_Y + 0.68), Vector2(0.0, FLOOR_Y + 0.69)], 9), Vector3(x0 + 0.1, 0.0, z), TRIM)
		b.solid_post(Transform3D(Basis.IDENTITY, Vector3(x0 + 0.1, FLOOR_Y, z)), 0.12, 0.7, "thing")
	b.steps(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x0 + 0.03, 0.0, BACK - 0.85)), FLOOR_Y, 1.1, Building.STONE_WARM)
	b.steps(Transform3D(Basis(Vector3.UP, 0.0), Vector3(x0 + 0.85, 0.0, FRONT + 0.28)), FLOOR_Y, 1.0, Building.STONE_WARM)
	var bench := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-X - 0.34, FLOOR_Y, BACK + 1.35))
	for k in 3:
		b.out.add(Painted.block(Vector3(1.35, 0.04, 0.13), 0.012), b.shift(bench, 0.0, 0.4, -0.15 + k * 0.145), DOOR_PAINT, 0.7)
	for k in 2:
		b.out.add(Painted.block(Vector3(1.35, 0.13, 0.035), 0.012), b.shift(bench, 0.0, 0.62 + k * 0.17, -0.25, Vector3(-9.0, 0.0, 0.0)), DOOR_PAINT, 0.7)
	for s: float in [-0.55, 0.55]:
		b.out.add(Painted.block(Vector3(0.06, 0.4, 0.4), 0.014), b.shift(bench, s, 0.2, 0.0), Building.TIMBER)
		b.out.add(Painted.block(Vector3(0.06, 0.5, 0.05), 0.014), b.shift(bench, s, 0.62, -0.28, Vector3(-9.0, 0.0, 0.0)), Building.TIMBER)
	b.solid(bench, Vector3(1.35, 0.42, 0.45), Vector3(0.0, 0.21, 0.0), "thing")
	a_seat(b.shift(bench, 0.2, 0.0, 0.05), 0.42)
	a_cat(bench * Vector3(-0.45, 0.42, 0.0), 84.0, {"build": "cat", "fur": Pal.GREY, "belly": Pal.WHITE, "stripes": Cast.TABBY_GREY, "bib": 0.8}, "loaf", "left")
	# Under the stern on the other side: lobster pots, an anchor, a life ring on the wall.
	b.part("right")
	var at := b.on("right")
	var ground := Building.ground(X + 0.6, 0.0)
	Sea.pot(b.out, Transform3D(Basis(Vector3.UP, 1.45), Vector3(X + 0.62, ground, BACK + 1.45)), 0.86)
	Sea.pot(b.out, Transform3D(Basis(Vector3.UP, 1.7), Vector3(X + 0.6, ground + 0.4, BACK + 1.35)), 0.8)
	b.solid(Transform3D(Basis.IDENTITY, Vector3(X + 0.62, ground, BACK + 1.42)), Vector3(0.68, 0.86, 0.9), Vector3(0.0, 0.43, 0.0), "thing")
	Sea.life_ring(b.out, b.shift(at, -0.98, 1.72, 0.09), 0.34)
	Sea.anchor(b.out, Transform3D(Basis(Vector3.UP, -PI * 0.5 + 0.15) * Basis(Vector3.RIGHT, 0.2), Vector3(X + 0.5, ground - 0.04, BACK - 1.15)), 1.15, Building.IRON)
	b.solid(Transform3D(Basis.IDENTITY, Vector3(X + 0.42, ground, BACK - 1.15)), Vector3(0.4, 1.1, 0.9), Vector3(0.0, 0.5, 0.0), "thing")


func _yard() -> void:
	b.part("back")
	# A boat on trestles, half painted, and the paint beside it.
	var p := Vector2(2.35, 4.2)
	var ground := Building.ground(p.x, p.y)
	var at := Transform3D(Basis(Vector3.UP, 0.16), Vector3(p.x, ground + 0.92, p.y))
	var size := Vector3(1.75, 0.6, 0.66)
	var raw := [Building.LOG_END, Painted.tone(Building.LOG_END, -0.06)]
	Sea.boat(b.out, at, size, [[0.0, 0.25, raw[0]], [0.25, 0.5, raw[1]], [0.5, 0.75, raw[0]], [0.75, 1.0, raw[1]]], Building.TIMBER_PALE, Building.TIMBER_PALE, 2.4, 8, [-1.0, 1.0], -1.0, 0.1)
	Sea.boat(b.out, at, size, [[0.0, 0.25, TRIM], [0.25, 0.5, Pal.YELLOW], [0.5, 0.75, Sea.HULL], [0.75, 1.0, Painted.tone(Sea.HULL, -0.05)]], Building.TIMBER_PALE, Building.TIMBER_PALE, 2.4, 8, [-1.0, 1.0], 0.1, 1.0)
	b.out.add(Painted.block(Vector3(0.3, 0.05, 1.12), 0.012), b.shift(at, 0.25, -0.12), Building.TIMBER_PALE, 0.7)
	for x: float in [-0.8, 0.85]:
		b.out.add(Painted.block(Vector3(0.09, 0.09, 1.1), 0.02), b.shift(at, x, -0.6), Building.TIMBER, 0.7)
		for s: float in [-1.0, 1.0]:
			b.out.add(Painted.bar([Vector3(x - 0.14, -0.98, s * 0.4), Vector3(x, -0.55, s * 0.36)], 0.07, 0.06, Vector3.FORWARD, 0.0), at, Building.TIMBER)
			b.out.add(Painted.bar([Vector3(x + 0.14, -0.98, s * 0.4), Vector3(x, -0.55, s * 0.36)], 0.07, 0.06, Vector3.FORWARD, 0.0), at, Building.TIMBER)
	b.solid(at, Vector3(3.0, 1.0, 1.0), Vector3(0.0, -0.42, 0.0), "thing")
	var pot := Transform3D(Basis(Vector3.UP, 0.3), Vector3(p.x + 0.55, Building.ground(p.x + 0.55, p.y + 0.95), p.y + 0.95))
	Wares.bucket(b.out, pot, 0.14, 0.24, Wares.TIN)
	b.out.add(Painted.lathe([Vector2(0.125, 0.2), Vector2(0.0, 0.205)], 10), pot, Sea.HULL)
	b.out.add(Painted.bar([Vector3(0.1, 0.12, 0.02), Vector3(0.0, 0.42, 0.05)], 0.05, 0.03, Vector3.FORWARD, 0.006), pot, Building.TIMBER_PALE)
	# A barrel to smoke fish in.
	var smoker := Transform3D(Basis.IDENTITY, Vector3(-0.4, Building.ground(-0.4, 3.1), 3.1))
	Wares.barrel(b.out, smoker, 0.36, 0.95, Building.TIMBER)
	b.out.add(Painted.lathe([Vector2(0.4, 0.95), Vector2(0.38, 1.02), Vector2(0.1, 1.12), Vector2(0.0, 1.13)], 12), smoker, Building.IRON)
	b.out.add(Painted.tube([Vector3(0.12, 1.05, 0.0), Vector3(0.12, 1.4, 0.0)], 0.06, 7, 1), smoker, Building.IRON)
	b.extra(Building.smoke(smoker * Vector3(0.12, 1.45, 0.0), 0.7))
	b.solid_post(smoker, 0.38, 1.15, "thing")
	_net_to_jump_on()
	_fish_in_the_wind()
	_put_gull()


## A net spread over a frame to dry: from there one bounces up on the boat.
func _net_to_jump_on() -> void:
	var at := Transform3D(Basis(Vector3.UP, -0.08), Vector3(NET.x, Building.ground(NET.x, NET.y), NET.y))
	var half := Vector2(0.95, 0.82)
	var high := 0.86
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			b.out.add(Painted.tube([Vector3(x * half.x, -0.3, z * half.y), Vector3(x * half.x, high + 0.12, z * half.y)], 0.055, 7, 1), at, Building.TIMBER)
			b.out.put(Painted.ball(0.075, 8, 5), at * Vector3(x * half.x, high + 0.15, z * half.y), Pal.RED if x * z > 0.0 else TRIM)
			b.solid_post(at * Transform3D(Basis.IDENTITY, Vector3(x * half.x, 0.0, z * half.y)), 0.07, high, "thing")
		b.out.add(Painted.tube([Vector3(x * half.x, high, -half.y), Vector3(x * half.x, high, half.y)], 0.04, 6, 1), at, Building.TIMBER_PALE)
	for z: float in [-1.0, 1.0]:
		b.out.add(Painted.tube([Vector3(-half.x, high, z * half.y), Vector3(half.x, high, z * half.y)], 0.04, 6, 1), at, Building.TIMBER_PALE)
	var mesh := Painted.new()
	Sea.net(mesh, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.15, -half.y + 0.06)), half.x * 2.0 - 0.1, half.y * 2.0 - 0.12, 0.2, 0.0, 0.1)
	_net = a_springy(b.shift(at, 0.0, high - 0.14), Vector3(half.x * 2.0, 0.17, half.y * 2.0), mesh)
	_net.get_child(1).set_meta("bounce", 1.13)
	_net.sound = "boing"
	_net.stiff = 190.0
	_net.still = 5.0
	_net.give = 0.8
	b.solid(at, Vector3(half.x * 2.0, 0.1, half.y * 2.0), Vector3(0.0, high - 0.2, 0.0), "thing")


## A tall pole with a fish of cloth that swims in the wind, and flags from it to the stern.
func _fish_in_the_wind() -> void:
	b.part("left")
	var foot := Vector3(-X - 1.62, FLOOR_Y, Z1 - 0.02)
	var top := foot + Vector3(0.0, 6.1, 0.0)
	b.out.add(Painted.tube([foot - Vector3(0, 0.9, 0), foot + Vector3(0, 3.0, 0), top], [0.07, 0.055, 0.035], 7, 1), Transform3D.IDENTITY, TRIM)
	b.out.put(Painted.ball(0.09, 9, 6), top, Building.GILT)
	b.solid_post(Transform3D(Basis.IDENTITY, foot), 0.09, 3.0, "thing")
	var at := Transform3D(Basis(Vector3.UP, 0.5), top - Vector3(0.0, 0.5, 0.0))
	b.out.add(Painted.tube([Vector3(0, 0.26, 0), Vector3(-0.2, 0.0, 0), Vector3(0, -0.26, 0)], 0.012, 4, 1), at, Sea.ROPE)
	var bands := [[Pal.RED, 0.0, 0.2, 0.25], [TRIM, 0.2, 0.32, 0.29], [Pal.GINGER, 0.32, 0.55, 0.31], [Pal.YELLOW, 0.55, 0.78, 0.3], [Pal.GINGER, 0.78, 1.0, 0.26], [Pal.YELLOW, 1.0, 1.22, 0.2], [Pal.RED, 1.22, 1.45, 0.13], [Pal.RED, 1.45, 1.5, 0.08]]
	for i in bands.size() - 1:
		for flip in 2:
			var points := PackedVector3Array()
			var normals := PackedVector3Array()
			var weights := []
			for j in 2:
				var x: float = bands[i][1 + j]
				var r: float = bands[i + j][3]
				for k in 11:
					var a := k * TAU / 10.0
					var n := Vector3(0.0, cos(a), sin(a))
					points.append(Vector3(-0.2 - x, n.y * r * 1.1, n.z * r * 0.72))
					normals.append(n if flip == 0 else -n)
					weights.append(clampf(x / 1.4, 0.0, 1.0) * 0.9)
			b._cloth_piece(points, normals, weights, 2, 11, bands[i][0] if flip == 0 else Painted.tone(bands[i][0], -0.18), at, flip == 0)
	for flip in 2:
		# Its tail, a fin and its eyes.
		var n := Vector3(0, 0, -1.0 if flip == 0 else 1.0)
		b._cloth_piece(PackedVector3Array([Vector3(-1.62, 0.07, 0), Vector3(-1.62, -0.07, 0), Vector3(-2.0, 0.36, 0), Vector3(-1.88, 0.0, 0), Vector3(-1.62, -0.07, 0), Vector3(-1.62, 0.07, 0), Vector3(-1.88, 0.0, 0), Vector3(-2.0, -0.36, 0)]),
				PackedVector3Array([n, n, n, n, n, n, n, n]), [0.88, 0.88, 1.0, 1.0, 0.88, 0.88, 1.0, 1.0], 4, 2, Pal.RED, at, flip == 0)
		b._cloth_piece(PackedVector3Array([Vector3(-0.62, 0.33, 0), Vector3(-1.05, 0.27, 0), Vector3(-0.86, 0.52, 0), Vector3(-1.1, 0.44, 0)]), PackedVector3Array([n, n, n, n]), [0.3, 0.6, 0.6, 0.8], 2, 2, Pal.RED, at, flip == 0)
	for s: float in [-1.0, 1.0]:
		for it: Array in [[0.1, Pal.WHITE, 0.0], [0.055, Pal.DARK, 0.012]]:
			var disc := PackedVector3Array()
			var ns := PackedVector3Array()
			var ws := []
			for j in 2:
				for k in 9:
					var a := k * TAU / 8.0
					disc.append(Vector3(-0.44 + cos(a) * float(it[0]) * j, 0.07 + sin(a) * float(it[0]) * j, s * (0.2 + float(it[2]) - 0.004 * j)))
					ns.append(Vector3(0, 0.1, s))
					ws.append(0.15)
			b._cloth_piece(disc, ns, ws, 2, 9, it[1], at, s < 0.0)
	b.bunting(top - Vector3(0.0, 1.15, 0.0), b.frame * (_skin(0.42, 1.0, 1.0) + Vector3(0.0, 0.3, 0.0)), [Pal.RED, Pal.WHITE, NAVY, Pal.YELLOW], 0.35, 0.24)


## A gull on the keel, who looks at whoever comes.
func _put_gull() -> void:
	_gull = Node3D.new()
	var body := Painted.new()
	body.add(Painted.lathe([Vector2(0.03, -0.24), Vector2(0.09, -0.1), Vector2(0.125, 0.06), Vector2(0.1, 0.17), Vector2(0.0, 0.23)], 10), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5 + 0.22), Vector3(0, 0.27, 0)), Pal.WHITE)
	for s: float in [-1.0, 1.0]:
		body.add(Painted.ball(1.0, 8, 5), Transform3D(Basis.from_euler(Vector3(0.22, s * 0.1, 0.0)).scaled_local(Vector3(0.03, 0.085, 0.2)), Vector3(s * 0.105, 0.285, 0.06)), Pal.GREY)
		body.add(Painted.tube([Vector3(s * 0.045, 0.17, 0.0), Vector3(s * 0.05, 0.0, 0.0)], 0.011, 5, 1), Transform3D.IDENTITY, Pal.GINGER)
		body.put(Painted.block(Vector3(0.05, 0.014, 0.08), 0.005), Vector3(s * 0.05, 0.007, -0.02), Pal.GINGER)
	_gull.add_child(body.shown(true))
	_gull_head = Node3D.new()
	_gull_head.position = Vector3(0, 0.42, -0.13)
	var head := Painted.new()
	head.add(Painted.tube([Vector3(0, -0.12, 0.05), Vector3(0, 0.0, 0.0)], [0.07, 0.06], 8, 1), Transform3D.IDENTITY, Pal.WHITE)
	head.put(Painted.ball(0.085, 10, 6), Vector3(0, 0.04, -0.01), Pal.WHITE)
	head.add(Painted.lathe([Vector2(0.03, 0.0), Vector2(0.024, 0.07), Vector2(0.0, 0.11)], 7), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5 - 0.12), Vector3(0, 0.03, -0.08)), Pal.YELLOW)
	for s: float in [-1.0, 1.0]:
		head.put(Painted.ball(0.016, 6, 4), Vector3(s * 0.052, 0.06, -0.07), Pal.DARK)
	_gull_head.add_child(head.shown(true))
	_gull.add_child(_gull_head)
	_gull_home = b.crooked(b.frame * (_skin(0.24, 1.0, 1.0) + Vector3(0.0, 0.23, 0.0)))
	_gull.position = _gull_home
	_gull.rotation.y = 0.3
	_gull.set_meta("side", Building.PART["roof"])
	add_child(_gull)


# ------------------------------------------------------------ the inside

func _inside() -> void:
	b.part("middle")
	b.deck(-X - 0.05, X + 0.05, FRONT + 0.02, Z1 + 0.05, FLOOR_Y, PLANK, 0.27)
	b.solid_walls(0.24, 0.85)
	_vault()
	_rug()
	_counter()
	_shelves()
	_rods()
	_tank()
	_helm_corner()
	_wall_of_coats()
	_hanging()
	singer = SingingFish.new()
	singer.world = world
	singer.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), b.crooked(Vector3(-X + 0.23, FLOOR_Y + 1.05, -1.1)))
	singer.set_meta("side", Building.PART["left"])
	add_child(singer)
	# Under the window to the pond: nets in a crate, and somebody asleep in them.
	b.part("left")
	var bed := Vector3(-X + 0.56, FLOOR_Y, 0.34)
	Wares.crate(b.inner, Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.05), bed), Vector3(0.95, 0.34, 0.6), Building.TIMBER_PALE)
	for k in 6:
		b.inner.put(Painted.ball(1.0, 8, 5), bed + Vector3(0.1 * (k % 2 * 2 - 1), 0.27, 0.14 * (k - 2.5)), [Sea.NET, Painted.tone(Sea.NET, 0.1)][k % 2], Vector3(0, k * 40.0, 0), 0.19)
	b.solid(Transform3D.IDENTITY, Vector3(0.62, 0.45, 1.0), bed + Vector3(0.0, 0.2, 0.0), "thing")
	a_cat(bed + Vector3(0.0, 0.42, 0.0), 10.0, {"build": "round", "fur": Pal.WHITE, "belly": Pal.WHITE, "patches": [Pal.GINGER, Cast.SOOT], "tail_tip": Cast.SOOT}, "sleep", "left")
	cat_places = {
		"counter": Transform3D(Basis(Vector3.UP, PI - 0.3), Vector3(1.45, FLOOR_Y, 0.3)),
		"stall": Transform3D(Basis(Vector3.UP, 0.0), Vector3(-1.2, FLOOR_Y, FRONT - 0.95)).rotated_local(Vector3.UP, PI),
		"deck": Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-X - 1.2, FLOOR_Y, BACK + 0.6)),
		"boat": Transform3D(Basis(Vector3.UP, 0.3), Vector3(0.5, Building.ground(0.5, 4.3), 4.3)),
	}


## A rug like a fish.
func _rug() -> void:
	b.part("middle")
	var lying := Transform3D(Basis(Vector3.UP, 0.12) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.55, FLOOR_Y + 0.004, -0.72))
	b.inner.add(Painted.relief(Building.picture("fish", 1.72), 0.012, 0.01), lying, NAVY)
	b.inner.add(Painted.relief(Building.picture("fish", 1.45), 0.016, 0.004), lying, TRIM)
	b.inner.add(Painted.relief(Building.picture("fish", 1.24), 0.02, 0.004), lying, Sea.SEA)
	b.inner.add(Painted.relief(Painted.round_edge(0.07, 12), 0.024, 0.004), b.shift(lying, -0.46, 0.07), Pal.DARK)
	for x: float in [-0.14, 0.12, 0.34]:
		b.inner.add(Painted.bar([Vector3(x, 0.24 - x * 0.22, -0.021), Vector3(x + 0.07, 0.0, -0.021), Vector3(x, -0.24 + x * 0.22, -0.021)], 0.05, 0.004, Vector3.FORWARD, 0.0, 0), lying, TRIM)


## The counter is half a boat.
func _counter() -> void:
	b.part("middle")
	var to := b.fine
	var middle := 0.45
	var z := 1.0
	var top := FLOOR_Y + 0.74
	var at := Transform3D(Basis.IDENTITY, Vector3(middle, top - 0.03, z + 0.14))
	Sea.boat(to, at, Vector3(1.36, 0.72, 0.34), [[0.0, 0.2, TRIM], [0.2, 0.42, DOOR_PAINT], [0.42, 0.68, Painted.tone(DOOR_PAINT, -0.07)], [0.68, 1.0, Sea.HULL]], Building.TIMBER, [], 3.2, 14, [-1.0])
	to.add(Painted.block(Vector3(2.5, 0.7, 0.3), 0.02), Transform3D(Basis.IDENTITY, Vector3(middle, FLOOR_Y + 0.36, z + 0.42)), PANEL)
	var board := []
	for i in 17:
		var t := sin(lerpf(-1.0, 1.0, i / 16.0) * PI * 0.5)
		var p: Vector3 = Sea.hull(Vector3(1.42, 0.7, 0.42), t, 0.0, -1.0, 0.0, 3.2)
		board.append(Vector2(p.x, -p.z))
	board.append(Vector2(-1.42, -0.4))
	board.append(Vector2(1.42, -0.4))
	board.reverse()
	to.add(Painted.plate(board, 0.06, 0.014), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(middle, top + 0.03, z + 0.17)), Building.TIMBER_PALE, 0.9)
	for i in 4:
		var x := middle + (i - 1.5) * 0.6
		to.add(Painted.relief([Vector2(-0.25, -0.2), Vector2(0.25, -0.2), Vector2(0.25, 0.2), Vector2(-0.25, 0.2)], 0.016, 0.012), Transform3D(Basis(Vector3.UP, PI), Vector3(x, FLOOR_Y + 0.4, z + 0.57)), Painted.tone(PANEL, 0.1))
		to.put(Painted.ball(0.03, 7, 4), Vector3(x, FLOOR_Y + 0.4, z + 0.6), Building.GILT)
	Sea.life_ring(to, Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(middle, FLOOR_Y + 0.44, z - 0.24)), 0.2)
	b.solid(Transform3D.IDENTITY, Vector3(2.75, 0.84, 0.72), Vector3(middle, FLOOR_Y + 0.4, z + 0.2), "thing")
	var on := func(px: float, pz := 0.2, turn := 0.0) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), Vector3(px, top + 0.06, z + pz))
	Sweets.till(to, on.call(1.35, 0.24, 12.0), 0.3, Pal.RED)
	Wares.scales(to, on.call(-0.34, 0.26, -8.0), 0.36)
	Wares.jar(to, on.call(0.95, 0.3), 0.07, 0.17, Pal.ROSE, dice, NAVY, true)
	Wares.bell(to, on.call(0.8, 0.02), 0.05)
	to.pour(Floats.boat(), on.call(-0.68, 0.16, 40.0).scaled_local(Vector3.ONE * 2.1), 0.0, 0.5)
	to.put(Painted.lathe([Vector2(0.0, 0.0), Vector2(0.2, 0.0), Vector2(0.17, 0.06), Vector2(0.07, 0.12), Vector2(0.07, 0.38), Vector2(0.22, 0.5), Vector2(0.27, 0.54), Vector2(0.26, 0.58), Vector2(0.0, 0.58)], 12), Vector3(middle, FLOOR_Y, 1.74), NAVY)


## Behind the counter: a board with floats and lures, boxes, jars, a boat in a bottle.
func _shelves() -> void:
	b.part("back")
	var to := b.fine
	var x0 := -0.85
	var x1 := 1.75
	var deep := 0.3
	var z := Z1 - 0.2 - deep * 0.5
	var levels := [FLOOR_Y + 0.62, 1.42, 1.86]
	to.put(Painted.block(Vector3(x1 - x0 + 0.04, 0.6, deep), 0.02), Vector3((x0 + x1) * 0.5, FLOOR_Y + 0.3, z), DOOR_PAINT, Vector3.ZERO, 1.0, 0.7)
	for i in 4:
		var x := lerpf(x0, x1, (i + 0.5) / 4.0)
		to.add(Painted.relief([Vector2(-0.29, -0.22), Vector2(0.29, -0.22), Vector2(0.29, 0.22), Vector2(-0.29, 0.22)], 0.015, 0.012), Transform3D(Basis.IDENTITY, Vector3(x, FLOOR_Y + 0.3, z - deep * 0.5)), Painted.tone(DOOR_PAINT, 0.12))
		to.add(Painted.relief(Building.picture("fish", 0.2), 0.012, 0.004), Transform3D(Basis.IDENTITY, Vector3(x, FLOOR_Y + 0.3, z - deep * 0.5 - 0.015)), TRIM)
	to.put(Painted.block(Vector3(x1 - x0 + 0.1, 0.05, deep + 0.06), 0.014), Vector3((x0 + x1) * 0.5, levels[0], z - 0.02), Building.TIMBER_PALE, Vector3.ZERO, 1.0, 0.8)
	b.solid(Transform3D.IDENTITY, Vector3(x1 - x0, 0.7, deep), Vector3((x0 + x1) * 0.5, FLOOR_Y + 0.35, z), "thing")
	# A shelf hung on ropes, and over it the board where the floats hang.
	for k in [1, 2]:
		to.put(Painted.block(Vector3(x1 - x0, 0.04, deep * 0.85), 0.012), Vector3((x0 + x1) * 0.5, levels[k], z + 0.02), Building.TIMBER_PALE, Vector3.ZERO, 1.0, 0.8)
	for x: float in [x0 + 0.08, x1 - 0.08]:
		to.add(Painted.tube([Vector3(x, RAIL - 0.05, z + 0.1), Vector3(x, 1.42, z - 0.08)], 0.014, 5, 1), Transform3D.IDENTITY, Sea.ROPE)
	var put := func(level: int, x: float, turn := 0.0) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), Vector3(x, float(levels[level]) + 0.022, z))
	var kinds := ["heart", "berry", "mushroom", "star", "duck", "crown"]
	for i in 6:
		var float_it := Floats.make(kinds[i])
		if float_it != null:
			to.pour(float_it, (put.call(1, lerpf(x0 + 0.25, x1 - 0.25, i / 5.0), 20.0) as Transform3D).translated(Vector3(0, 0.1, 0)).scaled_local(Vector3.ONE * 1.65), 0.0, 0.4)
	for i in 3:
		Wares.jar(to, put.call(0, x0 + 0.2 + i * 0.24), 0.085, 0.2, [Pal.RED, Pal.YELLOW, Pal.LEAF][i], dice, NAVY)
	Wear.spool(to, put.call(0, x0 + 0.98), 0.08, 0.13, Pal.RED)
	Wear.spool(to, put.call(0, x0 + 1.16), 0.08, 0.13, Pal.LEAF)
	Wares.box(to, put.call(0, x0 + 1.5, 8.0), Vector3(0.36, 0.17, 0.22), Pal.GINGER)
	Wares.books(to, put.call(0, x0 + 1.95), 5, 0.25, dice)
	to.pour(Things.shell(), (put.call(0, x1 - 0.18, 10.0) as Transform3D).translated(Vector3(0, 0.08, 0)).scaled_local(Vector3.ONE * 1.3), 0.0, 0.5)
	# The ship in a bottle on the highest shelf, and hats of straw.
	var bottle: Transform3D = put.call(2, 0.45)
	to.add(Painted.lathe([Vector2(0.0, -0.3), Vector2(0.13, -0.28), Vector2(0.135, 0.12), Vector2(0.05, 0.22), Vector2(0.05, 0.36), Vector2(0.0, 0.36)], 12), bottle * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 0.15, 0.06)), [Color("cfe6e2"), Color("9fc4c6")])
	to.pour(Floats.boat(), bottle.translated(Vector3(0.05, 0.12, -0.07)).scaled_local(Vector3.ONE * 1.5), 0.0, 0.5)
	for x: float in [-0.5, 1.35]:
		Wear.on_stand(to, put.call(2, x), 0.14, "hat_bucket")
	Wares.tin(to, put.call(2, -0.05), 0.09, 0.2, NAVY, "fish")
	Wares.tin(to, put.call(2, 0.98), 0.09, 0.2, Pal.RED, "fish")


## The rods stand in a rack on the wall behind.
func _rods() -> void:
	b.part("back")
	var to := b.fine
	var at := Transform3D(Basis.IDENTITY, Vector3(-1.98, FLOOR_Y, Z1 - 0.36))
	var wide := 1.55
	to.add(Painted.block(Vector3(wide, 0.16, 0.3), 0.02), b.shift(at, 0.0, 0.08), Building.TIMBER, 0.8)
	to.add(Painted.block(Vector3(wide, 0.09, 0.05), 0.014), b.shift(at, 0.0, 0.98, -0.11), Building.TIMBER, 0.8)
	var looks := [[Pal.WOOD, Pal.SAND, Pal.WOOD], [Pal.DENIM, Pal.SAND, Pal.RED], [Pal.YELLOW, Pal.RED, Pal.YELLOW], [Pal.WOOD, Pal.SAND, Pal.RED], [Pal.LEAF, Pal.SAND, Pal.YELLOW], [Pal.RED, Pal.SAND, Pal.WHITE], [Pal.DENIM, Pal.SAND, Pal.WHITE]]
	for i in 7:
		var x := (i / 6.0 - 0.5) * (wide - 0.24)
		Sea.rod(to, b.shift(at, x, 0.15, 0.02, Vector3(5.0, 0.0, 0.0)), [1.75, 1.6, 1.85, 1.65, 1.8, 1.55, 1.7][i], looks[i][0], looks[i][1], looks[i][2])
	b.solid(at, Vector3(wide, 1.4, 0.34), Vector3(0.0, 0.7, 0.0), "thing")


## A tank with small fish of all waters, on the wall opposite the singing one.
func _tank() -> void:
	b.part("right")
	var to := b.fine
	var at := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(X - 0.2, FLOOR_Y, TANK.z))
	var w := 1.7
	var d := 0.5
	var y0 := 0.5
	var y1 := 1.3
	to.add(Painted.block(Vector3(w + 0.08, y0, d), 0.02), b.shift(at, 0.0, y0 * 0.5, d * 0.5), DOOR_PAINT, 0.8)
	for i in 3:
		to.add(Painted.relief(Building.picture("star", 0.2), 0.016, 0.005), b.shift(at, (i - 1) * 0.52, y0 * 0.5, d), TRIM)
	# The water behind the glass: light above, dark below, and the light of the sun in it.
	var hues := [[Color("a5dcdc"), Color("7dbcc6")], [Color("83c8d2"), Color("5fa3b6")], [Color("63aec2"), Color("4688a2")]]
	for k in 3:
		var a := lerpf(y1, y0, k / 3.0)
		var c := lerpf(y1, y0, (k + 1) / 3.0)
		to.add(Painted.sheet([[Vector3(-w * 0.5, a, -0.02), Vector3(w * 0.5, a, -0.02)], [Vector3(-w * 0.5, c, -0.02), Vector3(w * 0.5, c, -0.02)]]), at, hues[k])
		for s: float in [-1.0, 1.0]:
			to.add(Painted.sheet([[Vector3(s * w * 0.5, a, 0.0), Vector3(s * w * 0.5, a, -d)], [Vector3(s * w * 0.5, c, 0.0), Vector3(s * w * 0.5, c, -d)]], false, s < 0.0), at, Painted.tone(hues[k], -0.06))
	to.add(Painted.sheet([[Vector3(-w * 0.5, y0 + 0.06, 0.0), Vector3(0.0, y0 + 0.13, 0.0), Vector3(w * 0.5, y0 + 0.07, 0.0)], [Vector3(-w * 0.5, y0 + 0.03, -d), Vector3(0.0, y0 + 0.05, -d), Vector3(w * 0.5, y0 + 0.03, -d)]]), at, Pal.SAND)
	for it: Array in [[-0.66, 0.42, 0], [-0.55, 0.3, 1], [0.6, 0.5, 0], [0.7, 0.34, 1], [0.12, 0.24, 1]]:
		var line := []
		for k in 5:
			line.append(Vector3(float(it[0]) + 0.035 * sin(k * 1.9 + float(it[0]) * 9.0), y0 + 0.05 + float(it[1]) * k / 4.0, -0.14))
		to.add(Painted.bar(line, [0.05, 0.075, 0.07, 0.05, 0.015], 0.012, Vector3.FORWARD, 0.0), at, [Pal.LEAF, Pal.GRASS][it[2]])
	to.pour(Things.boot(), b.shift(at, 0.32, y0 + 0.08, 0.24, Vector3(0, 60, 0)).scaled_local(Vector3.ONE * 0.85), 0.0, 0.3)
	Sea.anchor(to, b.shift(at, -0.24, y0 + 0.07, 0.12, Vector3(0, 20, 14)), 0.3, Building.GILT)
	# Its frame, and two strokes of light on the glass.
	for s: float in [-1.0, 1.0]:
		to.add(Painted.block(Vector3(0.06, y1 - y0 + 0.08, 0.06), 0.014), b.shift(at, s * (w * 0.5 + 0.01), (y0 + y1) * 0.5, d), Building.TIMBER, 0.8)
	for y: float in [y0 + 0.01, y1 + 0.02]:
		to.add(Painted.block(Vector3(w + 0.1, 0.07, 0.07), 0.016), b.shift(at, 0.0, y, d), Building.TIMBER, 0.8)
	to.add(Painted.block(Vector3(w + 0.1, 0.05, d * 0.45), 0.014), b.shift(at, 0.0, y1 + 0.05, d * 0.24), Building.TIMBER, 0.8)
	for x: float in [0.46, 0.55]:
		to.add(Painted.bar([Vector3(x, y1 - 0.08, -d - 0.004), Vector3(x + 0.2, y0 + 0.4, -d - 0.004)], 0.03 if x < 0.5 else 0.014, 0.002, Vector3.FORWARD, 0.0), at, Sea.FOAM)
	b.solid(at, Vector3(w + 0.1, 1.5, d + 0.04), Vector3(0.0, 0.75, -d * 0.5), "thing")
	var kinds := ["clownfish", "goldfish", "neonfish"]
	for i in kinds.size():
		# (kalat: the fish have a skin of their own now, and swim by themselves.)
		var node := Decor.fish(kinds[i])
		node.scale = Vector3.ONE * [0.72, 0.8, 0.7, 0.78][i]
		if node.has_method("wiggle"):
			node.get("skin").visibility_range_end = 26.0
			node.call("wiggle", 1.0)
		node.set_meta("side", Building.PART["right"])
		add_child(node)
		_shoal.append([node, i * 1.9, [0.55, -0.42, 0.75, -0.6][i], [0.62, 0.42, 0.3, 0.52][i], [0.5, 0.58, 0.42, 0.34][i]])


## The helm before the porthole, and the sea of paper behind that.
func _helm_corner() -> void:
	b.part("middle")
	var to := b.fine
	var at := Transform3D(Basis.IDENTITY, HELM)
	to.add(Painted.lathe([Vector2(0.3, 0.0), Vector2(0.3, 0.05), Vector2(0.24, 0.08), Vector2(0.11, 0.14), Vector2(0.09, 0.4), Vector2(0.12, 0.62), Vector2(0.1, 0.7), Vector2(0.0, 0.7)], 12), at, Building.TIMBER, 0.6)
	to.add(Painted.block(Vector3(0.16, 0.2, 0.2), 0.03), b.shift(at, 0.0, 0.78, 0.04), Building.TIMBER, 0.6)
	# A compass on it.
	to.add(Painted.lathe([Vector2(0.1, 0.0), Vector2(0.1, 0.05), Vector2(0.085, 0.06), Vector2(0.0, 0.055)], 12), b.shift(at, 0.0, 0.88, 0.05), Building.GILT)
	to.add(Painted.relief([Vector2(0.0, 0.07), Vector2(0.018, 0.0), Vector2(0.0, -0.07), Vector2(-0.018, 0.0)], 0.004, 0.0), b.shift(at, 0.0, 0.945, 0.05) * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), Pal.RED)
	b.solid(at, Vector3(0.7, 1.2, 0.34), Vector3(0.0, 0.6, -0.02), "thing")
	var wheel := Painted.new()
	var rim := []
	for i in 21:
		var a := i * TAU / 20.0
		rim.append(Vector3(sin(a) * 0.33, cos(a) * 0.33, 0.0))
	wheel.add(Painted.bar(rim, 0.075, 0.05, Vector3.FORWARD, 0.012, 0), Transform3D.IDENTITY, Building.TIMBER_PALE, 0.7)
	for k in 8:
		var a := k * TAU / 8.0
		var way := Vector3(sin(a), cos(a), 0.0)
		wheel.add(Painted.tube([way * 0.05, way * 0.34, way * 0.39, way * 0.44, way * 0.5], [0.019, 0.017, 0.016, 0.026, 0.02], 6, 1), Transform3D.IDENTITY, Building.TIMBER if k > 0 else Pal.RED)
	wheel.add(Painted.lathe([Vector2(0.09, 0.0), Vector2(0.085, 0.035), Vector2(0.04, 0.06), Vector2(0.0, 0.065)], 12), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), Building.GILT)
	_wheel = Node3D.new()
	_wheel.add_child(wheel.shown(true))
	_wheel.position = b.crooked(HELM + Vector3(0.0, 0.86, 0.17))
	add_child(_wheel)
	var steer := Touchable.new()
	steer.word = "Tartu ruoriin"
	steer.near = 1.0
	steer.rest = 0.5
	steer.done = _take_the_helm
	steer.position = HELM + Vector3(0.0, 0.1, 0.55)
	add_child(steer)
	# The porthole from inside: a ring of brass, a sky, three rows of waves and a little ship.
	b.part("front")
	var middle := Vector3(PORT.x, PORT.y, 0.0)
	var inner_face := Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.0, FRONT + 0.2))
	var hole := {"x": -PORT.x, "y": PORT.y - PORT_WIDE * 0.5, "wide": PORT_WIDE, "high": PORT_WIDE, "arch": 1.0, "low": 1.0}
	b.casing(inner_face, hole, 0.1, 0.09, Building.GILT, false, to)
	for k in 8:
		var a := (k + 0.5) * TAU / 8.0
		to.put(Painted.ball(0.026, 6, 4), Vector3(PORT.x + cos(a) * 0.59, PORT.y + sin(a) * 0.59, FRONT + 0.3), Painted.tone(Building.GILT, -0.2))
	var sky := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), middle + Vector3(0, 0, FRONT + 0.05))
	to.add(Painted.lathe([Vector2(0.62, 0.0), Vector2(0.0, 0.0)], 18), sky, [Color("fbeec6"), Color("f2dca6")])
	to.add(Painted.lathe([Vector2(0.17, 0.004), Vector2(0.0, 0.004)], 14), sky.translated(Vector3(0.2, 0.0, -0.2)), [Color("ffd873")])
	for k in 3:
		var row := Painted.new()
		Sea.round_sea(row, Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), 0.62, 0.04 - 0.15 * k, 0.09 + 0.02 * k, [3.5, 3.0, 2.5][k], [Sea.DEEP, Sea.SEA, Painted.tone(Sea.SEA, 0.1)][k], Sea.FOAM)
		var node := row.shown(false)
		node.position = middle + Vector3(0.0, 0.0, FRONT + 0.075 + 0.03 * k)
		node.visibility_range_end = 14.0
		node.set_meta("side", Building.PART["front"])
		add_child(node)
		_waves.append(node)
	var ship := Painted.new()
	var facing := Basis(Vector3.UP, PI)
	ship.add(Painted.relief([Vector2(-0.1, -0.03), Vector2(0.1, -0.03), Vector2(0.15, 0.05), Vector2(-0.14, 0.05)], 0.008, 0.002), Transform3D(facing, Vector3.ZERO), Pal.RED)
	ship.add(Painted.relief([Vector2(-0.01, 0.06), Vector2(0.12, 0.08), Vector2(-0.01, 0.27)], 0.008, 0.002), Transform3D(facing, Vector3.ZERO), Pal.WHITE)
	ship.add(Painted.relief([Vector2(-0.03, 0.06), Vector2(-0.03, 0.22), Vector2(-0.11, 0.075)], 0.008, 0.002), Transform3D(facing, Vector3.ZERO), Pal.YELLOW)
	_ship = ship.shown(false)
	_ship.set_meta("side", Building.PART["front"])
	add_child(_ship)
	_ship.visible = false
	var jumper := Painted.new()
	jumper.add(Painted.relief(Building.picture("fish", 0.24), 0.008, 0.002), Transform3D(facing, Vector3.ZERO), Pal.GINGER)
	_jumper = jumper.shown(false)
	_jumper.set_meta("side", Building.PART["front"])
	add_child(_jumper)
	_jumper.visible = false


## Oilskins on hooks by the window to the pond, boots in a row under them.
func _wall_of_coats() -> void:
	b.part("left")
	var to := b.fine
	var at := Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-X + 0.22, 0.0, 1.5))
	to.add(Painted.block(Vector3(1.0, 0.1, 0.04), 0.012), b.shift(at, 0.0, 1.98, 0.02), Building.TIMBER, 0.7)
	for i in 3:
		var x := (i - 1) * 0.32
		to.add(Painted.tube([Vector3(x, 1.99, -0.03), Vector3(x, 1.95, -0.11), Vector3(x, 1.99, -0.13)], 0.012, 5, 1), at, Building.IRON)
		Wear.hung(to, b.shift(at, x, 1.94, 0.12, Vector3(0.0, 8.0 * (i - 1), 0.0)).scaled_local(Vector3.ONE * 1.12), "coat", [Pal.YELLOW, Pal.RED, NAVY][i], TRIM)
	var boots := ["boots_yellow", "boots_red", "boots_yellow"]
	for i in 3:
		Wear.real(to, b.shift(at, (i - 1) * 0.32, FLOOR_Y, 0.2, Vector3(0.0, 0.0, 0.0)), boots[i], 0.3)


## Boards on the upper part of a wall inside, and the plate of timber on top of it on which the boat rests.
func _boards_on(side: String) -> void:
	b.part(side)
	var at := b.on(side)
	var x := b.half(side)
	var top := PackedVector2Array([Vector2(-x, 99.0), Vector2(x, 99.0)])
	var y := FLOOR_Y + 1.24
	while y < RAIL - 0.2:
		for bit: Vector2 in b._free_along(side, y - 0.05, y + 0.05, top, x - 0.2, 0.12):
			b.inner.add(Painted.bar([Vector3(bit.x, y, 0.206), Vector3(bit.y, y, 0.206)], 0.017, 0.012, Vector3.BACK, 0.0, 0, false), at, Painted.tone(LIGHT_BOARD, -0.16))
		y += 0.27
	b.inner.add(Painted.bar([Vector3(-x + 0.2, RAIL - 0.07, 0.25), Vector3(x - 0.2, RAIL - 0.07, 0.25)], 0.17, 0.12, Vector3.BACK, 0.02, 0), at, Building.TIMBER_PALE, 0.8)


## The boat from below: boards, ribs and keel.
func _vault() -> void:
	b.part("roof")
	var size := Vector3(X + 0.36, 1.75, 2.24)
	var skin := func(t: float, s: float, side: float, off: float) -> Vector3:
		var p: Vector3 = Sea.hull(size, t, s, side, off, 14.0)
		return Vector3(p.x, RAIL - 0.02 - p.y, -p.z)
	var tones := Painted.tones(BOARD_IN, 0.06)
	for side: float in [-1.0, 1.0]:
		for j in 6:
			var strip := []
			for s: float in [j / 6.0, (j + 1) / 6.0]:
				var row := []
				for i in 13:
					row.append(skin.call(sin(lerpf(-1.0, 1.0, i / 12.0) * PI * 0.5), s, side, 0.0))
				strip.append(row)
			b.inner.add(Painted.sheet(strip, false, side < 0.0), b.frame, tones[(j * 3) % 4], 0.8)
		for i in 7:
			var t := lerpf(-0.78, 0.78, i / 6.0)
			var line := []
			for k in 6:
				line.append(skin.call(t, k / 5.0, side, -0.05))
			b.inner.add(Painted.bar(line, 0.12, 0.1, Vector3.UP, 0.02, 0), b.frame, Building.TIMBER_PALE, 0.8)
	b.inner.add(Painted.bar([skin.call(-0.9, 1.0, 1.0, -0.09), skin.call(0.0, 1.0, 1.0, -0.09), skin.call(0.9, 1.0, 1.0, -0.09)], 0.17, 0.16, Vector3.UP, 0.025), b.frame, Building.TIMBER, 0.8)
	# Beams from wall to wall, and on them a canoe with its paddles.
	for x: float in [-1.85, 0.0, 1.85]:
		b.inner.add(Painted.bar([Vector3(x, RAIL - 0.02, -2.0), Vector3(x, RAIL + 0.03, 0.0), Vector3(x, RAIL - 0.02, 2.0)], 0.13, 0.14, Vector3.UP, 0.02, 0), b.frame, Building.TIMBER, 0.8)
	Sea.boat(b.inner, b.frame * Transform3D(Basis(Vector3.UP, 0.05), Vector3(-0.1, RAIL + 0.55, 0.35)), Vector3(2.15, 0.44, 0.4), [[0.0, 0.22, Pal.YELLOW], [0.22, 0.4, TRIM], [0.4, 1.0, Sea.HULL]], Building.TIMBER, [], 2.2, 10)
	Sea.oar(b.inner, b.frame * Transform3D(Basis(Vector3.BACK, PI * 0.5) * Basis(Vector3.UP, 0.3), Vector3(1.0, RAIL + 0.13, -0.55)), 2.1, TRIM, NAVY)


## What hangs under the beams and on the walls: lanterns that swing, a net with floats in it, flags with which ships
## talk, a picture of every fish.
func _hanging() -> void:
	b.part("back")
	Sea.net(b.inner, Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0.45, RAIL - 0.15, Z1 - 0.55)), 3.0, 0.62, 0.2, 0.16, -0.1)
	for it: Array in [[Vector3(-1.85, RAIL - 0.06, 0.75), 0.42, 1.0], [Vector3(0.0, RAIL - 0.02, -0.75), 0.36, 0.95]]:
		var node := Node3D.new()
		var paint := Painted.new()
		paint.add(Painted.tube([Vector3.ZERO, Vector3(0, -float(it[1]) + 0.3, 0)], 0.012, 4, 1), Transform3D.IDENTITY, Sea.ROPE)
		b.lantern(Vector3(0, -float(it[1]) - 0.1, 0), it[2], Building.GILT, paint)
		node.add_child(paint.shown(false))
		node.position = b.crooked(it[0])
		node.set_meta("side", Building.PART["roof"])
		add_child(node)
		_lamps_hung.append(node)
	# The flags hang along the front and the side of the pond.
	_signal_flags("front", [Vector2(-2.7, 2.62), Vector2(-0.35, 2.68)], 6, 0)
	_signal_flags("front", [Vector2(-0.3, 2.68), Vector2(2.75, 2.62)], 8, 3)
	_signal_flags("left", [Vector2(-1.85, 2.66), Vector2(1.95, 2.6)], 9, 1)
	# A picture of the fish of these waters, over the tank.
	b.part("right")
	var chart := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(X - 0.22, 2.24, TANK.z - 0.05))
	b.inner.add(Painted.block(Vector3(1.62, 0.78, 0.03), 0.01), chart, Wares.PAPER)
	for y: float in [-1.0, 1.0]:
		b.inner.add(Painted.bar([Vector3(-0.86, y * 0.4, -0.01), Vector3(0.86, y * 0.4, -0.01)], 0.07, 0.06, Vector3.FORWARD, 0.012), chart, Building.TIMBER, 0.7)
	for i in 6:
		Sea.fish(b.inner, b.shift(chart, (i % 3 - 1) * 0.5, 0.17 - 0.34 * floorf(i / 3.0), 0.03, Vector3(0.0, 90.0, 0.0)).scaled_local(Vector3(0.35, 1.0, 1.0)), [0.42, 0.36, 0.44, 0.34, 0.46, 0.3][i], i, 7)


## A line of the flags of ships, hung in a bow on a wall inside.
func _signal_flags(side: String, ends: Array, many: int, first: int) -> void:
	b.part(side)
	var at := b.on(side)
	var from: Vector2 = ends[0]
	var to: Vector2 = ends[1]
	var line := []
	for i in many + 1:
		var u := i / float(many)
		line.append(Vector3(lerpf(from.x, to.x, u), lerpf(from.y, to.y, u) - 0.36 * u * (1.0 - u), 0.24))
	b.inner.add(Painted.tube(line, 0.008, 4, 1), at, Sea.ROPE)
	var looks := [[Pal.RED, Pal.WHITE], [Pal.YELLOW, NAVY], [NAVY, Pal.WHITE], [Pal.WHITE, Pal.RED], [Pal.YELLOW, Pal.RED]]
	for i in many:
		var a: Vector3 = line[i]
		var c: Vector3 = line[i + 1]
		var there := at * Transform3D(Basis(Vector3.BACK, atan2(c.y - a.y, c.x - a.x)) * Basis(Vector3.UP, PI), (a + c) * 0.5 + Vector3(0.0, -0.005, 0.0))
		var w := a.distance_to(c) * 0.36
		var colors: Array = looks[(i + first) % 5]
		var edge := [Vector2(-w, -0.24), Vector2(w, -0.24), Vector2(w, 0.0), Vector2(-w, 0.0)]
		b.inner.add(Painted.relief(edge, 0.006, 0.0), there, colors[0])
		match (i + first) % 4:
			0: b.inner.add(Painted.relief([Vector2(-w, -0.16), Vector2(w, -0.16), Vector2(w, -0.08), Vector2(-w, -0.08)], 0.009, 0.0), there, colors[1])
			1: b.inner.add(Painted.relief(Painted.round_edge(0.07, 10), 0.009, 0.0), there * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.12, 0.0)), colors[1])
			2: b.inner.add(Painted.relief([Vector2(-w, -0.24), Vector2(w, -0.24), Vector2(-w, 0.0)], 0.009, 0.0), there, colors[1])
			3: b.inner.add(Painted.relief([Vector2(0.0, -0.21), Vector2(w * 0.8, -0.12), Vector2(0.0, -0.03), Vector2(-w * 0.8, -0.12)], 0.009, 0.0), there, colors[1])


# ------------------------------------------------------------ what happens in it

const VOYAGE := 7.5


## She takes the helm: the sea rises in the porthole, a bell rings, and the whole house rolls like a ship.
func _take_the_helm() -> void:
	var girl: Node3D = world.player
	if _sailing < 0.0:
		sails += 1
		girl.rig.show_from(_from_the_deck, 0.9)
		Sfx.play("bell", -13.0, 1.9)
		_dip = 0
		_sailing = 0.0
	else:
		# Again: a sharp turn, and a wave over the bow.
		_sailing = minf(_sailing, 1.6)
		Sfx.play("whoosh", -14.0, 0.8)
	girl.velocity = Vector3.ZERO
	girl.facing = -global_basis.z.normalized()
	girl.girl.global_basis = Basis.looking_at(girl.facing, global_basis.y.normalized())
	girl.girl.pose_as(_steering, 0.2)
	Sfx.play("ratchet", -9.0, 0.7)


func _from_the_deck() -> Transform3D:
	var up := global_basis.y.normalized()
	var at := to_global(Vector3(2.0, FLOOR_Y + 1.74, 1.2))
	var look := Transform3D(Basis.IDENTITY, at).looking_at(to_global(Vector3(2.2, FLOOR_Y + 1.06, FRONT)), up)
	return Transform3D(look.basis.rotated(look.basis.z.normalized(), _roll), look.origin)


func _steering(_seconds: float, _girl: Node3D) -> Dictionary:
	var turn := sin(_sailing * 1.55) * 0.5
	return {"pose": [0.0, 0.0, 0.05, 0.05, 1.25 + turn * 0.5, 1.25 - turn * 0.5, 0.28, 0.28, 0.45 - turn * 0.3, 0.45 + turn * 0.3, 0.13, 0.06], "up": 0.0,
			"turn": Vector3(0.0, 0.0, -_roll * 1.3), "laugh": _sailing > 0.6, "tail": 0.8, "head": Vector3(-0.05, turn * 0.25, 0.0)}


## While the fish sings she dances, and one sees them both.
func _from_the_window() -> Transform3D:
	return Transform3D(Basis.IDENTITY, to_global(Vector3(-0.72, FLOOR_Y + 1.42, 0.1))).looking_at(to_global(Vector3(-2.66, FLOOR_Y + 0.82, -1.12)), global_basis.y.normalized())


func _dance(_seconds: float, _girl: Node3D) -> Dictionary:
	var beat := singer.beats()
	var go := minf(beat, 1.0)
	var sway := sin(beat * PI * 0.5) * go
	var hop := absf(sin(beat * PI * 0.5)) * go
	return {"pose": [0.18 * maxf(0.0, sway), 0.18 * maxf(0.0, -sway), 0.3 * maxf(0.0, sway), 0.3 * maxf(0.0, -sway), 0.5 + 0.5 * go + 0.5 * sway, 0.5 + 0.5 * go - 0.5 * sway, 0.5 * go, 0.5 * go, 0.8, 0.8, 0.14, 0.02],
			"up": 0.05 * hop, "turn": Vector3(0.0, 0.25 * sway, 0.1 * sway), "head": Vector3(-0.1, 0.0, -0.16 * sway), "laugh": go > 0.5, "tail": 0.6 + 0.4 * sway, "ears": 0.3 * hop}


func _near(delta: float, at: Vector3) -> void:
	_time += delta
	if singer.sung != _songs:
		_songs = singer.sung
		var she: Node3D = world.player
		_dancing = true
		she.rig.show_from(_from_the_window, 0.8)
		she.velocity = Vector3.ZERO
		she.facing = -global_basis.x.normalized()
		she.girl.global_basis = Basis.looking_at(she.facing, global_basis.y.normalized())
		she.girl.pose_as(_dance, 0.25)
	elif _dancing:
		var she: Node3D = world.player
		if not singer.singing() or she.riding or she.girl.speed > 1.2 or not inside:
			_dancing = false
			she.girl.pose_as(Callable(), 0.25)
			she.rig.stop_showing(0.8)
	var hard := 0.0
	if _sailing >= 0.0:
		_sailing += delta
		hard = smoothstep(0.0, 0.9, _sailing) * (1.0 - smoothstep(VOYAGE - 1.2, VOYAGE, _sailing))
		var girl: Node3D = world.player
		if int(_sailing / 1.02) != _dip:
			_dip = int(_sailing / 1.02)
			Sfx.play("splash", -9.0, randf_range(0.55, 0.8))
			if _dip in [2, 5]:
				Sfx.play("chirp", -13.0, 0.55)
			if _dip % 2 == 0 and hard > 0.4:
				_spray()
		if _sailing > VOYAGE or girl.riding or girl.girl.speed > 1.2 or not inside:
			_sailing = -1.0
			girl.girl.pose_as(Callable(), 0.25)
			girl.rig.stop_showing(0.8)
	_roll = lerpf(_roll, sin(_sailing * 1.55) * 0.12 * hard, 1.0 - exp(-delta * 8.0)) if _sailing >= 0.0 else move_toward(_roll, 0.0, delta * 0.2)
	if at.length() > 13.0:
		return
	_wheel.rotation.z = lerp_angle(_wheel.rotation.z, sin(_sailing * 1.55) * 2.2 if _sailing >= 0.0 else 0.0, 1.0 - exp(-delta * 5.0))
	for i in _lamps_hung.size():
		_lamps_hung[i].rotation = Vector3(sin(_time * 1.1 + i) * 0.02, 0.0, -_roll * 2.2 + sin(_time * 0.9 + i * 2.0) * 0.025)
	# The sea in the porthole: it hardly moves, but at the helm it rolls, a ship goes by, and a fish leaps.
	for k in 3:
		var node := _waves[k]
		node.position.x = PORT.x + sin(_time * (0.5 + 0.15 * k) + k * 2.0) * 0.035
		node.position.y = PORT.y + sin(_time * 1.3 + k * 1.4) * 0.015 + hard * 0.09 * sin(_sailing * (2.3 - 0.2 * k) + k * 1.1)
		node.rotation.z = _roll * 0.9 + sin(_time * 0.8 + k * 1.7) * 0.02
	_ship.visible = hard > 0.0
	_jumper.visible = false
	if hard > 0.0:
		var far := _sailing / VOYAGE
		_ship.position = Vector3(PORT.x + lerpf(0.46, -0.46, far), _waves[1].position.y - 0.06 + 0.15 * minf(1.0, 4.0 * sin(far * PI)) + 0.03 * sin(_sailing * 3.0), FRONT + 0.09)
		_ship.rotation.z = 0.2 * sin(_sailing * 2.2)
		var leap := fposmod(_sailing - 1.5, 2.4) / 0.85
		if leap < 1.0:
			_jumper.visible = true
			_jumper.position = Vector3(PORT.x + lerpf(-0.3, 0.26, leap), PORT.y - 0.2 + 0.42 * sin(leap * PI), FRONT + 0.12)
			_jumper.rotation.z = lerpf(0.9, -0.9, leap)
	# The fish go round and round.
	for it: Array in _shoal:
		it[1] += delta * float(it[2])
		var node: Node3D = it[0]
		var a: float = it[1]
		node.position = Vector3(X - 0.44 + 0.1 * sin(a), FLOOR_Y + 0.5 + float(it[3]) + 0.03 * sin(a * 2.3), TANK.z + float(it[4]) * cos(a))
		var way := Vector3(0.1 * cos(a), 0.0, -float(it[4]) * sin(a)) * signf(it[2])
		node.rotation.y = atan2(-way.x, -way.z)
	_look_round(delta, at)


## Water over the bow: through the porthole.
func _spray() -> void:
	var up := global_basis.y.normalized()
	for i in 7:
		var from := to_global(Vector3(PORT.x + randf_range(-0.3, 0.3), PORT.y - 0.1, FRONT + 0.25))
		var to := from + global_basis.z * randf_range(0.4, 0.95) + up * randf_range(-0.5, 0.35) + global_basis.x * randf_range(-0.35, 0.35)
		Puffs._fly(self, from, to, randf_range(0.02, 0.045), Mat.pair(Sea.FOAM if i % 2 else Sea.SEA), 0.6)


## The gull turns its head to her, and hops when she comes up to it.
func _look_round(delta: float, at: Vector3) -> void:
	var to := _gull.to_local(world.player.global_position) - _gull_head.position
	var turn := clampf(atan2(-to.x, -to.z), -1.5, 1.5) if at.length() < 11.0 else sin(_time * 0.4) * 0.9
	_gull_head.rotation.y = lerp_angle(_gull_head.rotation.y, turn, 1.0 - exp(-delta * 5.0))
	_gull_head.rotation.x = lerpf(_gull_head.rotation.x, clampf(to.y * 0.12, -0.6, 0.3) if at.length() < 11.0 else 0.0, 1.0 - exp(-delta * 5.0))
	if to.length() < 1.7 and _gull_hop <= 0.0:
		_gull_hop = 1.0
		Sfx.play("chirp", -6.0, 0.5)
	if _gull_hop > 0.0:
		_gull_hop = maxf(0.0, _gull_hop - delta * 0.9)
		_gull.position = _gull_home + Vector3(0.0, absf(sin(_gull_hop * PI * 3.0)) * 0.28 * _gull_hop, 0.0)
