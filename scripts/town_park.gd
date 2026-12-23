extends Node3D
## The park of the village, with the duck pond (home_planet.gd PARK_AT, PARK_WALKS).
##
## Seen from above, in metres from its middle (east, south); the road from the village runs along its south side:
##
##          loop walk ................ rose tunnel (1.2, -7)
##    bandstand on its hill (-6.5, -6)      statue of the first cat in space (0, .8)     duck pond (10, -5): bread, boat
##    hedge maze (-9, 3.9), a sundial in it     ice cream (3.2, -.9)     paw of tulips (5.9, 5.3)     red bridge (11, 2.3)
##                                    gate (0, 8.6)
##
## The things that do something have files of their own in scripts/park/: band.gd, pond.gd, ice_cart.gd.
## home_planet.gd makes this part, sets `world` and adds it to the world.

const Pal := preload("res://scripts/pal.gd")
const Props := preload("res://scripts/props.gd")
const Nature := preload("res://scripts/nature.gd")
const Planting := preload("res://scripts/planting.gd")
const BusyCat := preload("res://scripts/busy_cat.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Band := preload("res://scripts/park/band.gd")
const Pond := preload("res://scripts/park/pond.gd")
const IceCart := preload("res://scripts/park/ice_cart.gd")
const Spot := preload("res://scripts/park/spot.gd")
const Cast := preload("res://scripts/cat_cast.gd")

const HILL := Vector2(-6.5, -6.0)
const MAZE := Vector2(-9.0, 3.9)
const MAZE_RINGS := [1.25, 2.38, 3.5]
const STATUE := Vector2(0.0, 0.8)
const POND := Vector2(10.0, -5.0)      # (the pond lies at village (37, -37))
const BRIDGE := Vector2(11.05, 2.35)
const LAWN := Vector2(-3.6, 6.5)       # kept open for a blanket, just inside the gate
const LINDENS := [Vector2(-4.3, 1.25), Vector2(3.7, 6.0), Vector2(4.0, -10.6)]
const HEDGE := {"leaf": [Color("66a95d"), Color("428356")]}

var world
var band: Band
var pond: Pond
var cart: IceCart

var _rng := RandomNumberGenerator.new()
var _plants: Planting
var _set_out


func _ready() -> void:
	_rng.seed = 2732
	_plants = Planting.new()
	world.add_part(_plants, "ParkPlants")
	_set_out = Props.start(world)
	_build_gate()
	_build_middle()
	_build_bandstand()
	_build_maze()
	_build_pond()
	_build_corners()
	_set_out.finish()
	_plants.finish()
	# (The treasure maps of treasure/landmarks.gd ask where these are.)
	for known: Array in [["bandstand", HILL], ["maze", MAZE], ["statue", STATUE]]:
		landmark(world, known[0], _at(known[1]))


## Tells the makers of treasure maps where a landmark really stands.
static func landmark(planet_: Node3D, called: String, dir: Vector3) -> void:
	var mark := Marker3D.new()
	mark.add_to_group("landmark")
	mark.set_meta("landmark", called)
	planet_.add_child(mark)
	mark.global_position = planet_.planet.ground_point(dir)


func at(east: float, south: float) -> Vector3:
	return world.around(world.PARK_AT, Vector2(east, south))


func _at(place: Vector2) -> Vector3:
	return at(place.x, place.y)


func _stand(what: String, where: Vector2, toward: Vector2, how := {}) -> Node3D:
	return _set_out.put(what, _at(where), _at(toward), how)


# ------------------------------------------------------------ the gate

func _build_gate() -> void:
	_stand("park_gate", Vector2(0.0, 8.7), Vector2(0.0, 14.0))
	for side: float in [-1.0, 1.0]:
		_stand("topiary_cat", Vector2(2.35 * side, 7.9), Vector2(0.6 * side, 12.0), {"size": 1.12})
		# A long bed of tulips on each side of the way in, one colour after the other.
		for row in 3:
			for k in 11:
				var spot := Vector2((1.42 + 0.27 * row) * side + _rng.randf_range(-0.04, 0.04), 7.3 - 0.29 * k + _rng.randf_range(-0.05, 0.05))
				var colors: Dictionary = [{}, Nature.YELLOW_TULIP, Nature.ROSE_TULIP, Nature.WHITE_TULIP][(k / 3 + row) % 4]
				Nature.put(_plants, "tulip", _at(spot), _rng, {"colors": colors, "size": 0.95} if not colors.is_empty() else {"size": 0.95})
		# The hedge along the road.
		var line: Array = []
		for x: float in ([2.2, 4.6, 7.0] if side > 0.0 else [2.2, 4.0]):
			line.append(at(x * side, 8.75 if side > 0.0 else 8.75 - (x - 2.2) * 0.25))
		Nature.hedge(world, _plants, line, _rng, 0.72, -1.0)
	for tree: Vector2 in LINDENS:
		var planted := Nature.put(_plants, "linden", _at(tree), _rng, {"size": _rng.randf_range(0.86, 0.96)})
		assert(planted >= 0.0)
		_stand("round_bench", tree, STATUE)
	# Little flags over the way in, from the lamp to the tree.
	var a := _at(Vector2(-1.25, 3.9))
	var b := _at(LINDENS[1] + Vector2(-0.35, 0.0))
	world.add_child(Props.bunting(world.planet.ground_point(a) + a * 2.2, world.planet.ground_point(b) + b * 2.55, 0.45))


# ------------------------------------------------------------ the middle

func _build_middle() -> void:
	var statue := _stand("statue", STATUE, Vector2(0.0, 9.0), {"size": 1.25})
	# Two rings of flowers round it.
	for ring in 2:
		var r := [1.02, 1.30][ring] as float
		var many := [17, 23][ring] as int
		for k in many:
			var a := TAU * k / many
			if absf(angle_difference(a, PI * 0.5)) < 0.32:
				continue  # (one can stand before it)
			Nature.put(_plants, "marigold" if ring == 1 else "tulip", _at(STATUE + Vector2.from_angle(a) * r), _rng, {"size": 0.85, "colors": Nature.YELLOW_MARIGOLD} if ring == 1 and k % 2 == 0 else {"size": 0.85})
	var salute := Spot.new()
	salute.reach = 0.9
	salute.words = func() -> String: return "" if world.player.riding else "Tervehdi"
	salute.does = _salute
	add_child(salute)
	salute.global_position = world.planet.ground_point(_at(STATUE + Vector2(0.0, 1.5))) + _at(STATUE) * 0.4
	statue.set_meta("who", "Tähti")
	cart = IceCart.new()
	cart.world = world
	world.stand(cart, at(3.75, -1.1), at(1.0, 0.7))
	world.note_thing(at(3.75, -1.1), 1.3)
	_stand("market_umbrella", Vector2(4.95, 0.35), STATUE, {"size": 0.95})
	_stand("cafe_chair", Vector2(4.7, 0.95), Vector2(3.0, 2.0))
	# A paw of tulips on the lawn: one sees it from the bandstand.
	var pads := [[Vector2(0.0, 0.35), Vector2(0.95, 0.72), 0], [Vector2(-1.05, -0.62), Vector2(0.34, 0.44), 1], [Vector2(-0.38, -1.08), Vector2(0.36, 0.46), 1], [Vector2(0.38, -1.08), Vector2(0.36, 0.46), 1], [Vector2(1.05, -0.62), Vector2(0.34, 0.44), 1]]
	for pad: Array in pads:
		var half: Vector2 = pad[1]
		var y := -half.y
		var odd := 0
		while y <= half.y:
			var x := -half.x + 0.13 * (odd % 2)
			while x <= half.x:
				if Vector2(x / half.x, y / half.y).length() < 1.02:
					Nature.put(_plants, "marigold" if pad[2] == 0 else "tulip", _at(Vector2(5.9, 5.0) + (pad[0] as Vector2) * 1.12 + Vector2(x, y) + Vector2(_rng.randf_range(-0.03, 0.03), _rng.randf_range(-0.03, 0.03))), _rng,
							{"size": 0.82} if pad[2] == 0 else {"size": 0.82, "colors": Nature.ROSE_TULIP})
				x += 0.25
			y += 0.23
			odd += 1
	for lamp: Vector2 in [Vector2(-1.25, 3.9), Vector2(2.6, -3.7), Vector2(-3.7, -2.1), Vector2(-9.4, -11.0), Vector2(7.1, 1.4)]:
		_stand("lamp", lamp, STATUE)


var _saluting := 9.0
var _pose: Callable


## She stands straight with her hand at her brow, and the statue's line comes.
func _salute() -> void:
	world.player.face_toward(_at(STATUE))
	_saluting = 0.0
	_pose = _at_brow
	world.player.girl.pose_as(_pose, 0.16)
	Sfx.play("chime", -10.0)
	Game.toast.emit("Tähti, ensimmäinen kissa avaruudessa. Hän palasi kotiin ajoissa päivälliselle.")
	var shine: Vector3 = world.planet.ground_point(_at(STATUE)) + _at(STATUE) * 2.0
	get_tree().create_timer(0.35).timeout.connect(func() -> void: Puffs.stars(self, shine, shine.normalized()))
	get_tree().create_timer(1.9).timeout.connect(func() -> void:
		if world.player.girl._posture == _pose:
			world.player.girl.pose_as())


func _at_brow(_seconds: float, _girl: Node) -> Dictionary:
	return {"pose": [0.0, 0.0, 0.0, 0.0, 0.0, 1.75, 0.04, 0.55, 0.05, 2.0, 0.02, 0.06], "up": 0.0, "turn": Vector3.ZERO, "head": Vector3(0.18, 0.0, 0.0), "tail": 0.6}


# ------------------------------------------------------------ the bandstand

func _build_bandstand() -> void:
	var stand := Props.make("bandstand")
	world.stand(stand, _at(HILL), _at(HILL + Vector2(0.0, 5.0)))
	world.note_thing(_at(HILL), 3.2)
	world.horizon.watch(stand, _at(HILL), 3.0, 4.6)
	# The floor, and a slope over the steps, so that she walks up without a jump.
	var solid := StaticBody3D.new()
	stand.add_child(solid)
	var floor_ := CollisionShape3D.new()
	floor_.shape = CylinderShape3D.new()
	floor_.shape.radius = 2.26
	floor_.shape.height = 0.7
	floor_.position.y = 0.36 - 0.35
	solid.add_child(floor_)
	var slope := CollisionShape3D.new()
	slope.shape = BoxShape3D.new()
	slope.shape.size = Vector3(1.45, 0.2, 2.6)
	slope.transform = Transform3D(Basis(Vector3.RIGHT, -atan2(0.47, 1.0)), Vector3(0.0, -0.265, -3.22))
	solid.add_child(slope)
	band = Band.new()
	band.world = world
	band.position.y = 0.36
	stand.add_child(band)
	for side: float in [-1.0, 1.0]:
		_stand("topiary_ball", HILL + Vector2(1.55 * side, 3.25), HILL + Vector2(1.55 * side, 9.0))
		_stand("bench", HILL + Vector2(3.3 * side, 5.0 - 0.35 * side), HILL)
	# Roses at the foot of the stage.
	for k in 16:
		var a := TAU * (k + 0.5) / 16.0
		if absf(angle_difference(a, PI * 0.5)) < 0.5:
			continue
		Nature.put(_plants, "rose_bush" if k % 3 == 0 else "marigold", _at(HILL + Vector2.from_angle(a) * 2.95), _rng, {"size": 0.55} if k % 3 == 0 else {})


# ------------------------------------------------------------ the maze

## Three rings of hedges, hip high, each with one gap, and a hedge across two of the ways round. In the middle there is a
## sundial, and a kitten who has waited to be found.
func _build_maze() -> void:
	var gaps := [0.0, PI, 0.0]                       # the inner one, the middle one, the outer one (toward the east)
	for ring in 3:
		var r: float = MAZE_RINGS[ring]
		var many := roundi(TAU * r / 0.98)
		for k in many:
			var a := TAU * (k + (0.0 if ring == 1 else 0.5)) / many  # (so that a gap is two pieces wide)
			if absf(angle_difference(a, gaps[ring])) < 0.52 / r + 0.05:
				continue
			_hedge(MAZE + Vector2.from_angle(a) * r, a + PI * 0.5, TAU * r / many)
	# Across the way: north of the entrance between the outer two, south in the inner ring.
	for wall: Array in [[-0.62, 1, 2], [2.25, 0, 1]]:
		var mid := (float(MAZE_RINGS[wall[1]]) + float(MAZE_RINGS[wall[2]])) * 0.5
		_hedge(MAZE + Vector2.from_angle(wall[0]) * mid, wall[0], 0.86)
	_stand("sundial", MAZE, MAZE + Vector2(0.0, 5.0))
	for k in 9:
		var a := TAU * (k + 0.5) / 9.0
		if absf(angle_difference(a, 0.0)) > 0.4:
			Nature.put(_plants, "daisy", _at(MAZE + Vector2.from_angle(a) * 0.52), _rng)
	var kitten := BusyCat.place(world, _at(MAZE + Vector2(-0.62, -0.28)), _at(MAZE + Vector2(1.5, 0.2)), {"name": "Nuppu", "coat": {"build": "kitten", "fur": Pal.CREAM, "belly": Pal.WHITE, "stripes": Pal.GINGER, "gear": "bow_rose"},
			"work": "read", "also": ["sit", "wash", "wave"], "lines": ["Löysit keskelle! Kukaan muu ei ole vielä löytänyt.", "Täällä on hiljaista lukea.", "Vinkki: ulos pääsee samaa reittiä kuin sisään."]})
	kitten.called.connect(func(how: String) -> void:
		if how == "talk" and not Game.extra.get("maze_found", false):
			Game.extra["maze_found"] = true
			get_tree().create_timer(0.6).timeout.connect(func() -> void:
				Game.coins += 15
				Sfx.play("coin", -5.0)
				Puffs.stars(self, kitten.global_position + kitten.global_position.normalized() * 0.6, kitten.global_position.normalized())))
	_stand("rose_arch", MAZE + Vector2(4.25, 0.0), MAZE + Vector2(9.0, 0.0), {"size": 0.94})


## A piece of hedge that lies along the angle `way` (seen from above), thin enough for a maze.
func _hedge(where: Vector2, way: float, long: float) -> void:
	var dir := _at(where)
	var ahead: Basis = world.planet.upright_basis(dir, _at(where + Vector2.from_angle(way)))
	var usual: Basis = world.planet.upright_basis(dir, world.planet.plaza_dir)
	_plants.put("hedge", dir, Vector3(long / 1.2 * 1.12, _rng.randf_range(0.56, 0.60), 0.52), usual.x.signed_angle_to(ahead.z, dir),
			{"solids": [["slab", Vector3(0.0, 0.45, 0.0), Vector3(1.2, 0.95, 0.62)]], "through": true, "tint": Vector2(_rng.randf_range(-0.04, 0.04), 0.0)})


# ------------------------------------------------------------ the pond

func _build_pond() -> void:
	pond = Pond.new()
	pond.world = world
	pond.middle = world.DAY_WATERS[1][0]
	pond.radius = 4.3
	pond.bread_at = Vector2(-4.9, 0.5)
	pond.boat_at = Vector2(-3.5, -3.6)
	world.add_part(pond, "ParkPond")
	_stand("bench:cat", POND + Vector2(-7.0, -2.2), POND)
	# The red bridge. Its ends lie on the ground, and she walks over the arch.
	var bridge := Props.make("arch_bridge")
	var here := _at(BRIDGE)
	var frame: Basis = world.planet.upright_basis(here, _at(BRIDGE + Vector2(0.0, 5.0)))
	var foot := minf((world.planet.ground_point(_at(BRIDGE + Vector2(2.7, 0.0))) as Vector3).length(), (world.planet.ground_point(_at(BRIDGE + Vector2(-2.7, 0.0))) as Vector3).length())
	bridge.transform = Transform3D(frame, here * (foot + 0.10))
	world.add_child(bridge)
	world.horizon.watch(bridge, here, 3.0, 1.8)
	world.note_thing(here, 2.4)
	var deck: Array = preload("res://scripts/clay.gd").mesh("prop_arch_bridge").get_meta("marks")["deck"]
	var solid := StaticBody3D.new()
	for i in deck.size() / 3:
		var piece := CollisionShape3D.new()
		piece.shape = BoxShape3D.new()
		piece.shape.size = Vector3(0.68, 0.12, 1.5)
		piece.transform = Transform3D(Basis(Vector3.BACK, deg_to_rad(deck[i * 3 + 2])), Vector3(deck[i * 3], deck[i * 3 + 1], 0.0))
		solid.add_child(piece)
		for side: float in [-1.0, 1.0]:
			var rail := CollisionShape3D.new()
			rail.shape = BoxShape3D.new()
			rail.shape.size = Vector3(0.68, 0.62, 0.08)
			rail.transform = Transform3D(piece.transform.basis, piece.position + Vector3(0.0, 0.32, 0.70 * side))
			solid.add_child(rail)
	bridge.add_child(solid)
	# What grows in the water and beside it.
	for spot: Vector2 in [Vector2(2.4, -2.6), Vector2(3.1, -1.7), Vector2(1.5, -3.3), Vector2(3.0, 1.9), Vector2(-1.8, 3.1)]:
		var dir: Vector3 = world.around(pond.middle, spot)
		if world.planet.is_water(dir):
			Nature.put(_plants, "water_lily" if spot.x != 1.5 else "lily_pads", dir, _rng, {"size": 1.1})
	Nature.shore(world, _plants, world.around(pond.middle, Vector2(3.4, -1.0)), 4.6, _rng)
	if (load("res://scripts/wildlife.gd").HABITS as Dictionary).has("swan"):
		world.herds.append(["swan", 2, [0], world.around(pond.middle, Vector2(1.5, 0.6)), 2.0])
	_stand("bench", Vector2(17.6, -5.0), POND)
	Nature.put(_plants, "willow", at(16.8, -9.6), _rng, {"size": 0.95})


# ------------------------------------------------------------ the corners

func _build_corners() -> void:
	# The rose tunnel over the walk on the east side.
	for k in 3:
		var t := k / 2.0
		var where := Vector2(1.62, -5.6).lerp(Vector2(1.05, -8.3), t)
		_stand("rose_arch", where, where + Vector2(0.26, 1.2), {"colors": [{}, {"rose": Nature.WHITE_ROSE["rose"]}, {}][k]} if "rose" in Props.paints("rose_arch") else {})
	# Tuisku on his bench, who feeds the small birds every day at this time.
	var bench := _stand("bench", Vector2(-2.9, -3.2), Vector2(-0.5, -4.4), {"rests": false})
	var seat := Node3D.new()
	seat.position = Vector3(0.38, 0.30, 0.0)
	bench.add_child(seat)
	BusyCat.place(world, Vector3.ZERO, Vector3.ZERO, {"name": "Tuisku", "coat": {"build": "fluffy", "fur": Cast.SMOKE, "belly": Pal.WHITE, "socks": Pal.WHITE, "bib": 1.0, "gear": "glasses,scarf_red"}, "seat": seat, "work": "drink", "also": ["sit", "wave"],
			"lines": ["Varpuset tietävät, mihin aikaan minä tulen.", "Tuo tuossa on Viuhti. Se syö aina ensin.", "Istu hetki. Puisto ei lopu kesken."]})
	world.herds.append(["bird", 4, [0, 1, 2], at(-1.8, -4.2), 1.3])
	_stand("bird_bath", Vector2(-1.0, -10.2), Vector2(0.0, -6.0))
	_stand("bench:cat", Vector2(-6.4, -13.2), HILL)
	_stand("planter_round", Vector2(-13.9, -9.9), HILL, {"size": 0.95})
	# Trees along the edge, and between them the long views.
	for tree: Vector2 in [Vector2(-11.9, -14.0), Vector2(-15.0, -5.2), Vector2(-1.4, -14.4), Vector2(9.0, -13.4), Vector2(16.6, 5.0)]:
		Nature.put(_plants, "linden", _at(tree), _rng)
	for bush: Vector2 in [Vector2(-14.6, -7.4), Vector2(-9.2, -14.4), Vector2(2.6, -13.2), Vector2(6.6, -12.2), Vector2(-13.6, -0.9)]:
		Nature.put(_plants, "lilac" if bush.y < -13.0 else "rose_bush", _at(bush), _rng)
	for spot: Array in [[Vector2(-4.6, 7.9), 0.6], [Vector2(6.9, -8.9), 1.4], [Vector2(-10.6, -7.0), 1.1], [Vector2(-3.4, -9.2), 1.2], [Vector2(3.3, 3.4), 0.7]]:
		Nature.drift(world, _plants, _at(spot[0]), spot[1], {"daisy": 4, "clover": 3, "buttercup": 1}, _rng, 5.0)
