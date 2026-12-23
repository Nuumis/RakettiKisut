extends RefCounted
## The houses of the two railways, put together from the building kit (building.gd).
##
##   house()   the station of the steam train: red boards, white corners, a roof like the sea, a
##             ticket window under a canopy, and a clock tower one sees from far away.
##   shelter() the stop of the tram up on the high bridge: honey wood and cream, open toward the line.
##
## Both stand with their front (-Z) toward the line and with their floor at zero.

const Building := preload("res://scripts/building.gd")
const Painted := preload("res://scripts/painted.gd")
const Pal := preload("res://scripts/pal.gd")

const RED := [Color("d23b36"), Color("9c2a35")]
const SEA := [Color("5da491"), Color("34706b")]
const HONEY := [Color("d79a55"), Color("a56a3c")]

## The big room is this wide; the tower stands at its -X end.
const LONG := 3.7
const DEEP := 2.5
const FRONT := 0.08
## The middle of the tower, how wide it is, and where its clock is.
const TOWER := Vector3(-1.62, 0.0, 0.62)
const TOWER_WIDE := 1.56
const CLOCK_UP := 3.52
const CLOCK_WIDE := 0.40
## The ticket window, and where the cat behind it sits.
const TICKETS := Vector3(0.10, 0.80, 0.0)
const CANOPY := 1.72
const CANOPY_TOP := 2.62
const CANOPY_DROP := 0.40
## Where the lanterns under the canopy hang (they shine in the dark).
const LANTERNS := [Vector3(-0.62, 2.02, -1.46), Vector3(2.62, 2.02, -1.46)]
## The wall the bell hangs on: at the front of the tower.
const BELL := Vector3(-1.62, 1.92, -0.17)


static func house(seed_number := 11) -> Node3D:
	var b := Building.new(seed_number)
	b.crook = Vector4(0.005, 0.0, 0.0, 0.0)
	var white := Building.CORNER
	var mid := -0.84 + LONG * 0.5
	# The big room, its ridge along the line.
	b.room(LONG, DEEP, FRONT, 2.72, Transform3D(Basis.IDENTITY, Vector3(mid, 0.0, DEEP * 0.5)))
	var x := func(at: float) -> float: return at - mid
	var tickets := b.hole("front", x.call(TICKETS.x), TICKETS.y, 0.94, 0.98, 0.7)
	var way := b.hole("front", x.call(1.22), FRONT, 0.86, 1.62, 0.6)
	var window := b.hole("front", x.call(2.25), 0.92, 0.66, 0.80, 0.5)
	var east := b.hole("left", 0.0, 0.92, 0.84, 0.92, 0.5)
	var attic := b.hole("left", 0.0, 2.86, 0.52, 0.52, 1.0, 1.0)
	var backs := []
	for at: float in [0.62, 2.06]:
		backs.append(b.hole("back", -x.call(at), 0.92, 0.78, 0.92, 0.5))
	b.gable_roof(4.10, SEA, {"along": "x", "over": 0.30, "ends": 0.30, "bell": 0.12, "sag": 0.10, "curl": 0.12, "lace": true, "verge": white, "tile": "round"})
	b.foot(Building.STONE_WARM)
	b.walls("boards", RED, white, ["front", "back", "left"])
	b.window(window, [], white, {"flowers": [0, 1, 3], "curtains": Pal.WHITE})
	b.window(east, Pal.LEAF, white, {"flowers": [1, 2], "curtains": Pal.WHITE})
	b.window(attic, [], white)
	b.window(backs[0], Pal.LEAF, white, {"flowers": [0, 1, 0], "curtains": Pal.WHITE})
	b.window(backs[1], Pal.LEAF, white, {"flowers": [3, 1, 2], "curtains": Pal.WHITE})
	b.door(way, Pal.LEAF, white, {"cut": "round"})
	_ticket_window(b, tickets)
	b.part("back")
	b.sign_board(b.on("back", 0.0, 2.10, 0.03), "ASEMA", 0.30, Building.PLASTER, Building.TIMBER, Building.GILT)
	b.chimney(b.place(1.05, 2.9, 0.42), 1.65, 0.50)
	b.dormer("front", x.call(0.72), 2.72, -0.32, 0.86, 0.62, RED, SEA, {"deep": 1.2, "arch": 1.0})
	_canopy(b, x.call(1.0))
	# The tower.
	b.beside(func() -> void:
		b.room(TOWER_WIDE, TOWER_WIDE, FRONT, 4.28, Transform3D(Basis.IDENTITY, TOWER))
		var low := b.hole("back", 0.0, 1.05, 0.62, 0.92, 1.0)
		var side := b.hole("right", 0.0, 1.05, 0.62, 0.92, 1.0)
		b.hip_roof(6.05, SEA, 0.0, {"over": 0.26, "bell": 0.34, "sag": 0.02, "curl": 0.14, "each": 0.30})
		b.foot(Building.STONE_WARM)
		b.walls("boards", RED, white)
		b.window(low, [], white, {"curtains": Pal.WHITE})
		b.window(side, [], white, {"flowers": [0, 1], "curtains": Pal.WHITE})
		for face: String in ["front", "back", "left", "right"]:
			b.part(face)
			var on := b.on(face)
			# A white belt with a row of teeth under the clock, and another one under the roof.
			for up: float in [2.92, 4.20]:
				b.out.add(Painted.bar([Vector3(-0.86, up, -0.05), Vector3(0.86, up, -0.05)], 0.12, 0.10, Vector3.FORWARD, 0.02), on, white, 0.5)
				b.out.add(Painted.plate(_teeth(1.62, 0.12, 9), 0.035, 0.006), b.shift(on, 0.0, up - 0.06, 0.035), white, 0.4)
			_clock(b, b.shift(on, 0.0, CLOCK_UP, 0.02))
		b.weather_cat(TOWER + Vector3(0.0, 5.98, 0.0), 0.95)
		b.solid(Transform3D(Basis.IDENTITY, TOWER), Vector3(TOWER_WIDE, 4.3, TOWER_WIDE), Vector3(0.0, 2.15, 0.0)))
	# What is solid: the whole big room (one cannot go in).
	b.solid(b.frame, Vector3(LONG, 2.7, DEEP), Vector3(0.0, 1.35, 0.0))
	b.solid(b.frame, Vector3(1.2, 0.86, 0.42), Vector3(x.call(TICKETS.x), 0.43, -DEEP * 0.5 - 0.2), "thing")
	var node := b.finish()
	node.name = "StationHouse"
	return node


## A row of rounded teeth hanging from y = 0.
static func _teeth(long: float, deep: float, many: int) -> Array:
	var line := [Vector2(long * 0.5, 0.02), Vector2(-long * 0.5, 0.02)]
	var each := long / many
	for i in many:
		var x := -long * 0.5 + i * each
		line.append_array([Vector2(x + 0.004, -deep * 0.45), Vector2(x + each * 0.25, -deep * 0.9), Vector2(x + each * 0.5, -deep), Vector2(x + each * 0.75, -deep * 0.9), Vector2(x + each - 0.004, -deep * 0.45)])
	line.reverse()
	return line


static func _clock(b: Building, at: Transform3D) -> void:
	b.out.add(Painted.plate(Painted.round_edge(CLOCK_WIDE + 0.09, 28), 0.07, 0.02), b.shift(at, 0.0, 0.0, 0.01), Building.GILT)
	b.out.add(Painted.plate(Painted.round_edge(CLOCK_WIDE, 28), 0.04, 0.006), b.shift(at, 0.0, 0.0, 0.035), [Color("fff4cc")])  # (it shines at night)
	for k in 12:
		var a := k * TAU / 12.0
		var big := k % 3 == 0
		var way := Vector3(sin(a), cos(a), 0.0)
		b.out.add(Painted.bar([way * CLOCK_WIDE * (0.72 if big else 0.80), way * CLOCK_WIDE * 0.92], 0.035 if big else 0.018, 0.012, Vector3.FORWARD, 0.002), b.shift(at, 0.0, 0.0, 0.058), Building.TIMBER)
	# Two small ears on it: it is a cat's clock.
	for s: float in [-1.0, 1.0]:
		var ear := [Vector2(s * 0.42, 0.24), Vector2(s * 0.40, 0.56), Vector2(s * 0.14, 0.46)]
		if s < 0.0:
			ear.reverse()
		b.out.add(Painted.plate(ear, 0.05, 0.012), b.shift(at, 0.0, 0.0, 0.0), Building.GILT)


## An open window with a counter, a little brass bell and a shelf; dark and warm behind.
static func _ticket_window(b: Building, it: Dictionary) -> void:
	b.part("front")
	var at := b.on("front")
	b.casing(at, it, 0.12, 0.08, Building.CORNER, false)
	b.pane(at, it, 0.55, Building.LIGHT_LOW)
	var here := b.shift(at, it["x"], it["y"])
	var w: float = it["wide"]
	# The sides, floor and roof of the hole.
	for s: float in [-1.0, 1.0]:
		b.out.add(Painted.block(Vector3(0.04, 1.0, 0.55), 0.004), b.shift(here, s * (w * 0.5 + 0.015), 0.48, -0.27), HONEY)
	b.out.add(Painted.block(Vector3(w, 0.04, 0.55), 0.004), b.shift(here, 0.0, 0.0, -0.27), HONEY)
	b.out.add(Painted.block(Vector3(w, 0.05, 0.55), 0.004), b.shift(here, 0.0, 0.99, -0.27), HONEY)
	# Rows of pigeon holes for tickets at the back.
	for k in 3:
		b.out.add(Painted.bar([Vector3(-w * 0.5, 0.42 + k * 0.17, 0.50), Vector3(w * 0.5, 0.42 + k * 0.17, 0.50)], 0.022, 0.06, Vector3.UP, 0.004), here, HONEY)
	# The counter outside, on two brackets.
	b.out.add(Painted.block(Vector3(1.24, 0.06, 0.40), 0.02), b.shift(here, 0.0, 0.01, 0.17), Building.TIMBER_PALE, 0.8)
	for s: float in [-1.0, 1.0]:
		b.brace(here * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(s * 0.44, 0.0, 0.0)), Vector3(0.02, -0.42, 0.0), Vector3(0.30, -0.03, 0.0), 0.06, 0.06, 0.06, Building.CORNER)
	b.out.add(Painted.lathe([Vector2(0.0, 0.0), Vector2(0.055, 0.0), Vector2(0.06, 0.015), Vector2(0.05, 0.04), Vector2(0.022, 0.06), Vector2(0.008, 0.075), Vector2(0.0, 0.08)], 10), b.shift(here, 0.44, 0.04, 0.20), Building.GILT)
	# Tickets on the counter, a red one and a green one.
	for t: Array in [[-0.40, 14.0, Pal.RED], [-0.34, -20.0, Pal.LEAF]]:
		b.out.add(Painted.block(Vector3(0.13, 0.006, 0.07), 0.001), b.shift(here, t[0], 0.045 + 0.004 * float(t[1] < 0.0), 0.22, Vector3(0.0, t[1], 0.0)), t[2])
	# A board over it with a ticket carved on it.
	b.out.add(Painted.plate(_ticket(0.62, 0.24), 0.05, 0.014), b.shift(here, 0.0, 1.27, 0.05), Building.GILT)
	b.out.add(Painted.plate(_ticket(0.54, 0.17), 0.05, 0.006), b.shift(here, 0.0, 1.27, 0.062), Building.PLASTER)
	b.paw(b.shift(here, 0.0, 1.27, 0.09), 0.13, RED)


## The outline of a ticket: a round bite in each end.
static func _ticket(w: float, h: float) -> Array:
	var line := []
	for s: float in [1.0, -1.0]:
		line.append(Vector2(s * w * 0.5, -s * h * 0.5) if s > 0.0 else Vector2(-w * 0.5, h * 0.5))
		for k in 5:
			var a := (k - 2) * 0.62
			line.append(Vector2(s * (w * 0.5 - cos(a) * h * 0.24), s * sin(a) * h * 0.24))
		line.append(Vector2(s * w * 0.5, s * h * 0.5))
	return line


## The roof over the platform: on four carved posts, with a white hem of teeth.
static func _canopy(b: Building, along: float) -> void:
	var w := 3.62
	var solids := b.solids.size()
	b.lean_to("front", along, CANOPY_TOP, w, CANOPY, CANOPY_DROP, SEA, {"each": 0.32, "rows": 5, "curl": 0.10, "verge": Building.CORNER})
	b.solids.resize(solids)  # (the camera would bump into it; she cannot jump that high)
	b.part("porch")
	var at := b.on("front", along)
	var edge := CANOPY_TOP - CANOPY_DROP - 0.02
	b.out.add(Painted.bar([Vector3(-w * 0.5, edge - 0.03, -CANOPY + 0.02), Vector3(w * 0.5, edge - 0.03, -CANOPY + 0.02)], 0.10, 0.05, Vector3.FORWARD, 0.012), at, Building.CORNER, 0.4)
	b.out.add(Painted.plate(_teeth(w, 0.13, 19), 0.03, 0.006), b.shift(at, 0.0, edge - 0.07, CANOPY - 0.02), Building.CORNER, 0.4)
	for x: float in [-w * 0.5 + 0.17, w * 0.5 - 0.17]:
		var foot := Vector3(x, 0.0, -CANOPY + 0.30)
		b.post_on(at, foot, edge - 0.04, 0.13, Building.CORNER)
		b.out.add(Painted.bar([Vector3(x, edge - 0.02, -CANOPY + 0.1), Vector3(x, edge + 0.22, 0.0)], 0.10, 0.10, Vector3.UP, 0.016), at, Building.CORNER, 0.5)
		for s: float in [-1.0, 1.0]:
			if absf(x + s * 0.4) < w * 0.5:
				b.brace(at, Vector3(x, edge - 0.52, foot.z), Vector3(x + s * 0.44, edge - 0.06, foot.z), 0.10 * s, 0.065, 0.06, Building.CORNER)
		b.solid_post(b.shift(at, x, 0.0, -foot.z), 0.09, 2.0, "thing")
	b.out.add(Painted.bar([Vector3(-w * 0.5 + 0.1, edge - 0.06, -CANOPY + 0.30), Vector3(w * 0.5 - 0.1, edge - 0.06, -CANOPY + 0.30)], 0.11, 0.09, Vector3.UP, 0.016), at, Building.CORNER, 0.5)
	# The name of the place on the edge, to be read from the train.
	b.sign_board(b.shift(at, 0.0, edge + 0.02, CANOPY + 0.02), "ASEMA", 0.29, Building.PLASTER, Building.TIMBER, Building.GILT)
	for lamp: Vector3 in LANTERNS:
		b.lantern(lamp, 1.15)


# ------------------------------------------------------------ up on the bridge

## Where the lanterns of the shelter hang.
const SHELTER_LANTERNS := [Vector3(-1.52, 1.98, -0.98), Vector3(1.52, 1.98, -0.98)]
const SHELTER_LONG := 3.3
const SHELTER_DEEP := 1.15

static func shelter(seed_number := 5) -> Node3D:
	var b := Building.new(seed_number)
	b.crook = Vector4(0.004, 0.0, 0.0, 0.0)
	var white := Building.CORNER
	var dark := Building.TIMBER
	b.room(SHELTER_LONG, SHELTER_DEEP, 0.02, 2.05, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.0)))
	b.gable_roof(3.02, SEA, {"along": "x", "over": 0.42, "ends": 0.34, "bell": 0.16, "sag": 0.05, "curl": 0.16, "lace": true, "verge": white, "each": 0.32, "rafters": false})
	b.solids.clear()
	# The wall at the back: panels below, three round-topped windows above, open to the view.
	b.part("back")
	var back := b.on("back")
	var x := SHELTER_LONG * 0.5
	b.out.add(Painted.block(Vector3(SHELTER_LONG, 0.62, 0.07), 0.01), b.shift(back, 0.0, 0.36, -0.05), HONEY, 1.0)
	for k in 11:
		b.out.add(Painted.bar([Vector3(-x + 0.15 + k * 0.30, 0.06, -0.01), Vector3(-x + 0.15 + k * 0.30, 0.66, -0.01)], 0.03, 0.02, Vector3.FORWARD, 0.004), back, Painted.tone(HONEY, -0.08), 0.5)
	b.out.add(Painted.bar([Vector3(-x, 0.70, 0.0), Vector3(x, 0.70, 0.0)], 0.12, 0.14, Vector3.UP, 0.02), back, white, 0.5)
	for x0: float in [-x + 0.07, -x / 3.0, x / 3.0, x - 0.07]:
		b.out.add(Painted.bar([Vector3(x0, 0.0, 0.0), Vector3(x0, 2.10, 0.0)], 0.13, 0.13, Vector3.FORWARD, 0.02), back, white, 0.6)
	for k in 3:
		var from := -x + 0.07 + k * (SHELTER_LONG - 0.14) / 3.0
		var to := from + (SHELTER_LONG - 0.14) / 3.0
		for s: float in [0.0, 1.0]:
			var post: float = lerpf(from, to, s)
			var way := 1.0 if s == 0.0 else -1.0
			b.brace(back, Vector3(post, 1.50, 0.0), Vector3(post + way * 0.46, 1.95, 0.0), 0.10 * way, 0.07, 0.07, white)
	b.out.add(Painted.bar([Vector3(-x - 0.12, 2.04, 0.0), Vector3(x + 0.12, 2.04, 0.0)], 0.13, 0.15, Vector3.UP, 0.02), back, white, 0.6)
	# The two posts in front, the beams over them.
	b.part("porch")
	for s: float in [-1.0, 1.0]:
		var at := Vector3(s * (x - 0.07), 0.0, -SHELTER_DEEP * 0.5)
		b.post_on(b.frame, at, 2.0, 0.13, white)
		b.solid_post(b.shift(b.frame, at.x, 0.0, -at.z), 0.09, 2.0, "thing")
		b.brace(b.frame, Vector3(at.x, 1.46, at.z), Vector3(at.x - s * 0.52, 1.96, at.z), -0.12 * s, 0.07, 0.07, white)
		b.out.add(Painted.bar([Vector3(at.x, 2.04, -SHELTER_DEEP * 0.5 - 0.12), Vector3(at.x, 2.04, SHELTER_DEEP * 0.5 + 0.1)], 0.12, 0.13, Vector3.UP, 0.02), b.frame, white, 0.6)
		# The end is closed half way up, with a cat's face cut out of it.
		b.wall_gable("left" if s < 0.0 else "right", HONEY, "round")
	b.out.add(Painted.bar([Vector3(-x - 0.12, 2.04, -SHELTER_DEEP * 0.5), Vector3(x + 0.12, 2.04, -SHELTER_DEEP * 0.5)], 0.13, 0.15, Vector3.UP, 0.02), b.frame, white, 0.6)
	b.out.add(Painted.plate(_teeth(SHELTER_LONG + 0.5, 0.12, 17), 0.03, 0.006), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.97, -SHELTER_DEEP * 0.5 - 0.05)), white, 0.4)
	b.sign_board(Transform3D(Basis.IDENTITY, Vector3(0.0, 2.10, -SHELTER_DEEP * 0.5 - 0.42)), "SILTAJUNA", 0.27, Building.PLASTER, dark, Building.GILT)
	b.sign_board(Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 2.10, SHELTER_DEEP * 0.5 + 0.42)), "SILTAJUNA", 0.27, Building.PLASTER, dark, Building.GILT)
	for lamp: Vector3 in SHELTER_LANTERNS:
		b.out.add(Painted.bar([lamp + Vector3(0.0, 0.0, 0.42), lamp + Vector3(0.0, 0.0, -0.03)], 0.035, 0.035, Vector3.UP, 0.006), b.frame, dark)
		b.lantern(lamp, 1.1)
	b.solid(b.frame, Vector3(SHELTER_LONG, 0.75, 0.12), Vector3(0.0, 0.37, SHELTER_DEEP * 0.5), "thing")
	var node := b.finish()
	node.name = "Shelter"
	return node


## For the studio: --make=res://scripts/rail/station_house.gd:sample --with=house,shelter
static func sample(a := "house", b := "") -> Dictionary:
	var them := {}
	for word: String in [a, b]:
		if word == "house":
			them["house"] = house()
		elif word == "shelter":
			them["shelter"] = shelter()
	return them
