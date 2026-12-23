extends Node3D
## Yökylä, the night town, on the far side of the planet where it is always dark: eight crooked cottages with warm windows
## close together round a small square with a fire in the middle (night_campfire.gd), ropes of paper lanterns over it, a
## market of three stalls on the road from the station, the kiosk that is a sleeping moon (night/moon_kiosk.gd), the
## observatory (night/observatory.gd), and the pool where frogs sing (night/frog_choir.gd) and where lanterns are let go
## (night/lantern_festival.gd). What flies there by night: night/night_life.gd.
##
## Places are written in night-town metres from the middle of the square: x is east (+) or west (-), y is toward the
## railway station (+) or away from it, toward the kiosk (-).
##
## LIGHT. The fire is the only real lamp; all others paint their pools on the ground (Props.shine with "lit": "painted"),
## so that the browser can draw as many as one likes.
##
## home_planet.gd creates this, sets `world` and adds it; everything is built once in _ready().

const Pal := preload("res://scripts/pal.gd")
const Building := preload("res://scripts/building.gd")
const Painted := preload("res://scripts/painted.gd")
const Props := preload("res://scripts/props.gd")
const Nature := preload("res://scripts/nature.gd")
const Planting := preload("res://scripts/planting.gd")
const Fireflies := preload("res://scripts/fireflies.gd")
const BusyCat := preload("res://scripts/busy_cat.gd")
const Campfire := preload("res://scripts/night_campfire.gd")
const Kiosk := preload("res://scripts/night/moon_kiosk.gd")
const Offer := preload("res://scripts/night/offer.gd")
const Festival := preload("res://scripts/night/lantern_festival.gd")
const Choir := preload("res://scripts/night/frog_choir.gd")
const Observatory := preload("res://scripts/night/observatory.gd")
const StarSigns := preload("res://scripts/night/star_signs.gd")
const Lit := preload("res://scripts/props/lit.gd")
const Lamplighter := preload("res://scripts/night/lamplighter.gd")
const NightLife := preload("res://scripts/night/night_life.gd")

const PAINTED := {"lit": "painted"}
const ROSE_WALL := [Color("e7a493"), Color("b67a78")]
const HONEY_WALL := [Color("f0cf8e"), Color("c39b63")]
const SKY_WALL := [Color("a9c3cc"), Color("7b98a8")]
const MINT_WALL := [Color("aed0a6"), Color("7fa787")]
const PLUM_ROOF := [Color("7f5f92"), Color("594269")]
const SEA_ROOF := [Color("4c8f8a"), Color("2f6a70")]
const BRICK_ROOF := [Color("b9533f"), Color("863a38")]
const BLUE_ROOF := [Color("57709f"), Color("3d4f79")]

## The cottages: where, which kind (Building.COTTAGES), how many degrees it is turned from looking at the square, colours.
const HOUSES := [
	[Vector2(-6.3, -7.9), "gable", 6.0, {"walls": BRICK_ROOF, "roof": BLUE_ROOF, "door": Pal.YELLOW, "shutters": Pal.LEAF}],
	[Vector2(-10.1, -2.7), "bay", -8.0, {"walls": HONEY_WALL, "roof": PLUM_ROOF, "door": Pal.RED, "shutters": Pal.DENIM}],
	[Vector2(-9.0, 6.2), "round", 10.0, {"walls": ROSE_WALL, "roof": SEA_ROOF, "door": Pal.RED}],
	[Vector2(6.2, -8.0), "tall", -4.0, {"walls": HONEY_WALL, "roof": BRICK_ROOF, "door": Pal.LEAF, "shutters": Pal.LEAF}],
	[Vector2(11.4, 1.7), "log", 6.0, {"roof": SEA_ROOF, "door": Pal.RED, "shutters": Pal.RED}],
	[Vector2(8.5, 7.2), "round", -12.0, {"walls": SKY_WALL, "roof": PLUM_ROOF, "door": Pal.YELLOW}],
	[Vector2(-4.4, -13.6), "tall", 8.0, {"walls": MINT_WALL, "roof": PLUM_ROOF, "door": Pal.RED, "shutters": Pal.ROSE}],
	[Vector2(4.2, -13.9), "gable", -9.0, {"walls": SKY_WALL, "roof": BRICK_ROOF, "door": Pal.LEAF, "shutters": Pal.CREAM}],
]
## The posts round the square that carry the ropes of lanterns: degrees (0 east, 90 the station), metres. None stands in a road.
const POSTS := [[58.0, 5.5], [122.0, 5.5], [196.0, 5.6], [240.0, 6.0], [300.0, 6.0], [12.0, 5.6]]
const POST_TOP := 3.75
## The market on the road from the station: where, which side it looks to (1: east), what it sells.
const STALLS := [[Vector2(-2.75, 9.4), 1.0, "star"], [Vector2(2.85, 10.9), -1.0, "cocoa"], [Vector2(-2.75, 13.1), 1.0, "lantern"]]
const TOWER := Vector2(-16.6, 2.4)
const POOL := Vector2(17.0, -15.0)
const SHORE := Vector2(13.4, -11.0)

## Set by home_planet.gd before this is added to the world.
var world

var festival: Node3D
var choir: Node3D

var _rng := RandomNumberGenerator.new()
var _wood := Painted.new()      # posts, signs and other things of its own, in one piece
var _solids: StaticBody3D
var _kit
var _plants


func _ready() -> void:
	_rng.seed = 2611
	_solids = StaticBody3D.new()
	add_child(_solids)
	_kit = Props.start(world)
	_plants = world.add_part(Planting.new(), "NightTownPlants")
	_square()
	_cottages()
	_lantern_ropes()
	_market()
	_pool()
	var tower := Observatory.new()
	tower.name = "Observatory"
	tower.settle(world, _at(TOWER), _at(Vector2(-4.0, 1.2)))
	world.mown.append([_at(TOWER), 4.3])
	world.add_part(StarSigns.new(), "StarSigns")
	_roads()
	_flowers()
	_cats()
	_kit.finish()
	_plants.finish()
	var shown := _wood.shown(false)
	add_child(shown)
	world.horizon.watch(shown, _at(Vector2(4.0, 0.0)), 24.0, 4.0)
	var life := NightLife.new()
	world.add_part(life, "NightLife")
	world.add_part(Lamplighter.new(), "Lamplighter")


## Turns night-town metres into a place on the planet.
func _at(metres: Vector2) -> Vector3:
	return world.night(metres)


## A frame on the ground there, its -Z toward another place.
func _frame(metres: Vector2, toward: Vector2, lift := 0.0) -> Transform3D:
	var dir := _at(metres)
	return Transform3D(world.planet.upright_basis(dir, _at(toward)), world.planet.ground_point(dir) + dir * lift)


func _solid(at: Transform3D, radius: float, high: float) -> void:
	var shape := CollisionShape3D.new()
	var drum := CylinderShape3D.new()
	drum.radius = radius
	drum.height = high
	shape.shape = drum
	shape.transform = at * Transform3D(Basis.IDENTITY, Vector3(0.0, high * 0.5 - 0.2, 0.0))
	_solids.add_child(shape)


# ------------------------------------------------------------ the square

func _square() -> void:
	var shop := Kiosk.new()
	shop.name = "NightKiosk"
	world.stand(shop, _at(world.NIGHT_KIOSK_AT), _at(Vector2.ZERO))
	shop.keeper.look_target = world.player
	world.shops["night"] = shop
	world.horizon.watch(shop, _at(world.NIGHT_KIOSK_AT), 3.0, 4.6)
	var fire := Campfire.new()
	fire.name = "Campfire"
	# Its front is toward the kiosk, so its three seats leave both paths open.
	world.stand(fire, _at(world.CAMPFIRE_AT), _at(world.NIGHT_KIOSK_AT))


func _cottages() -> void:
	for plan: Array in HOUSES:
		var at: Vector2 = plan[0]
		var house: Node3D = Building.cottage(_rng, plan[3], plan[1])
		world.stand(house, _at(at), _at(at + (-at).rotated(deg_to_rad(plan[2]))))
		world.note_thing(_at(at))
		world.horizon.watch(house, _at(at), 3.2, 5.6, true)
		world.mown.append([_at(at), 2.5])
		Props.shine(house, Vector3(0.3, 1.7, -2.5), 3.3, PAINTED)


## Posts round the square, each a little crooked, with a star on its top, and ropes of paper lanterns from one to the next.
func _lantern_ropes() -> void:
	var tops: Array[Vector3] = []
	for post: Array in POSTS:
		var at := Vector2.from_angle(deg_to_rad(post[0])) * float(post[1])
		tops.append(_post(at, Vector2.ZERO))
	for i in POSTS.size():
		var to := tops[(i + 1) % tops.size()]
		_rope(tops[i], to, 0.42 + 0.05 * (i % 3))
	# Two that cross the road through the market.
	var gate := [_post(Vector2(-1.75, 7.2), Vector2(0.0, 7.2)), _post(Vector2(1.75, 7.6), Vector2(0.0, 7.6)), _post(Vector2(-1.7, 11.2), Vector2(0.0, 11.2)), _post(Vector2(1.75, 13.0), Vector2(0.0, 13.0))]
	for pair: Array in [[0, 1], [1, 2], [2, 3]]:
		_rope(gate[pair[0]], gate[pair[1]], 0.38)


## A rope of paper lanterns. They hang close together: each has a smaller glow than one that is alone.
func _rope(from: Vector3, to: Vector3, sag: float) -> void:
	var it: Node3D = Props.lights(from, to, sag, [], PAINTED)
	for node: Node in it.find_children("*", "Node3D", true, false):
		if "halos" in node and "wide" in node:
			node.set("wide", 0.46)
	add_child(it)


## Returns where a rope is tied.
func _post(at: Vector2, toward: Vector2) -> Vector3:
	var frame := _frame(at, toward)
	var lean := _rng.randf_range(-0.05, 0.05)
	var top := Vector3(lean * 1.4, POST_TOP, _rng.randf_range(0.0, 0.10))
	_wood.add(Painted.tube([Vector3(0.0, -0.35, 0.0), Vector3(-lean * 0.8, 1.2, 0.02), Vector3(lean * 0.4, 2.6, -0.02), top], [0.075, 0.065, 0.058, 0.05], 7, 2), frame, Building.TIMBER, 0.8)
	for k in 3:
		_wood.add(Painted.lathe([Vector2(0.074, -0.03), Vector2(0.088, 0.0), Vector2(0.074, 0.03)], 9), frame * Transform3D(Basis.IDENTITY, Vector3(-lean * (0.3 + k * 0.1), 0.5 + k * 0.09, 0.012)), [Pal.RED, Building.CORNER, Pal.RED][k])
	Kiosk.star(_wood, frame * Transform3D(Basis(Vector3.BACK, 0.15), top + Vector3(0.0, 0.17, 0.0)), 0.15, [Color("ffdf8a")], 0.05)
	_solid(frame, 0.11, 2.6)
	world.note_thing(_at(at))
	return frame * (top + Vector3(0.0, -0.06, 0.0))


# ------------------------------------------------------------ the market

func _market() -> void:
	for stall: Array in STALLS:
		var at: Vector2 = stall[0]
		var look := at + Vector2(float(stall[1]), 0.0)
		var paints: Dictionary = {
			"star": {"one": Pal.YELLOW, "two": Pal.CREAM, "trim": Pal.RED, "front": Pal.DENIM},
			"cocoa": {"one": Pal.RED, "two": Pal.CREAM, "trim": Pal.YELLOW, "front": Pal.WOOD},
			"lantern": {"one": Pal.PLUM, "two": Pal.ROSE, "trim": Pal.YELLOW, "front": Pal.LEAF}}[stall[2]]
		var it: Node3D = _kit.put("stall:bare", _at(at), _at(look), {"colors": paints})
		world.mown.append([_at(at), 1.5])
		var frame := _frame(at, look)
		call("_stall_" + String(stall[2]), it, frame, at, look)


## Light on the ground before a stall, without a halo in the air: that would hang in front of the seller's face.
func _pool_of_light(node: Node3D, at: Vector3, reach: float) -> void:
	var light := Lit.new()
	light.paints = true
	light.lamps = [at] as Array[Vector3]
	light.reach = reach
	node.add_child(light)


## A round board over the roof of a stall, seen from both sides.
func _sign(frame: Transform3D, board: Array) -> Transform3D:
	for s: float in [-1.0, 1.0]:
		_wood.add(Painted.tube([Vector3(s * 0.22, 1.62, -0.30), Vector3(s * 0.20, 2.02, -0.32)], 0.02, 5, 1), frame, Building.TIMBER)
	var at := frame * Transform3D(Basis(Vector3.BACK, 0.05), Vector3(0.0, 2.24, -0.32))
	_wood.add(Painted.plate(Painted.round_edge(0.34, 22), 0.05, 0.015), at, board, 0.6)
	var ring := []
	for i in 21:
		ring.append(Vector3(cos(TAU * i / 20.0) * 0.34, sin(TAU * i / 20.0) * 0.34, 0.0))
	_wood.add(Painted.tube(ring, 0.028, 6, 1), at, Building.GILT)
	return at


## Star biscuits, still warm.
func _stall_star(it: Node3D, frame: Transform3D, at: Vector2, look: Vector2) -> void:
	var sign_at := _sign(frame, [Color("4a5a8c"), Color("333f69")])
	Kiosk.star(_wood, sign_at, 0.235, [Color("ffd98a")], 0.10)
	for i in 14:
		var x := -0.72 + (i % 7) * 0.17
		_kit.on(it, "star_cookie", Vector2(x, -0.05 + 0.13 * (i / 7) + 0.02 * sin(i * 2.0)), i * 40.0, {"size": 1.15})
	_kit.on(it, "cookies", Vector2(0.62, 0.05), 20.0)
	_kit.on(it, "flour", Vector2(0.62, -0.16), 0.0, {})
	for i in 5:
		# Some hang on a string under the roof.
		_kit.on(it, "star_cookie", Vector3(-0.72 + i * 0.36, 1.30 - 0.05 * (i % 2), -0.40), 0.0, {"tilt": Vector3(90.0, 0.0, 0.0), "size": 1.3})
		_wood.add(Painted.tube([Vector3(-0.72 + i * 0.36, 1.50, -0.41), Vector3(-0.72 + i * 0.36, 1.36, -0.40)], 0.004, 3, 1), frame, Building.CORNER)
	_pool_of_light(it, Vector3(0.0, 1.35, -0.75), 2.7)
	_offer(frame, "[E]  Ota tähtikeksi", _biscuit)
	_seller(it, {"work": "sell", "thing": "star", "spot": COUNTER, "also": ["wave"], "coat": {"build": "round", "fur": Pal.CREAM, "belly": Pal.WHITE, "ears": Pal.GINGER, "tail_tip": Pal.GINGER}, "gear": "chef,scarf_red"}, at, look)  # (kissat)


## Cocoa out of a big pot.
func _stall_cocoa(it: Node3D, frame: Transform3D, at: Vector2, look: Vector2) -> void:
	var sign_at := _sign(frame, Building.CORNER)
	var brown := [Color("7d5340"), Color("56382c")]
	for s: float in [-1.0, 1.0]:
		var face := sign_at * Transform3D(Basis(Vector3.UP, 0.0 if s < 0.0 else PI), Vector3(0.0, 0.0, s * 0.03))
		_wood.add(Painted.block(Vector3(0.24, 0.22, 0.05), 0.03), face * Transform3D(Basis.IDENTITY, Vector3(0.02, -0.05, 0.0)), Pal.RED)
		var ear := []
		for i in 6:
			var a := -PI * 0.5 + PI * i / 5.0
			ear.append(Vector3(-0.10 - cos(a) * 0.075, -0.05 + sin(a) * 0.065, 0.0))
		_wood.add(Painted.tube(ear, 0.018, 5, 1), face, Pal.RED)
		_wood.add(Painted.ball(0.05, 7, 5), face * Transform3D(Basis.from_scale(Vector3(2.0, 0.7, 0.6)), Vector3(0.02, 0.065, 0.0)), Building.CORNER)
		for k in 2:
			var x := -0.03 + k * 0.10
			_wood.add(Painted.tube([Vector3(x, 0.11, 0.0), Vector3(x + 0.03, 0.15, 0.0), Vector3(x - 0.01, 0.19, 0.0), Vector3(x + 0.02, 0.23, 0.0)], [0.012, 0.013, 0.011, 0.004], 5, 2), face, brown)
	# The pot on its iron, steaming.
	var pot := frame * Transform3D(Basis.IDENTITY, Vector3(0.46, 0.575, -0.27))
	_wood.add(Painted.lathe([Vector2(0.0, 0.0), Vector2(0.13, 0.0), Vector2(0.19, 0.05), Vector2(0.205, 0.14), Vector2(0.175, 0.225), Vector2(0.195, 0.245), Vector2(0.18, 0.255), Vector2(0.16, 0.235)], 14), pot, Pal.DENIM)
	_wood.add(Painted.lathe([Vector2(0.17, 0.215), Vector2(0.0, 0.225)], 14), pot, brown)
	for s: float in [-1.0, 1.0]:
		_wood.add(Painted.tube([Vector3(s * 0.19, 0.19, 0.0), Vector3(s * 0.25, 0.20, 0.0), Vector3(s * 0.25, 0.13, 0.0), Vector3(s * 0.20, 0.12, 0.0)], 0.014, 5, 2), pot, Building.GILT)
	_wood.add(Painted.tube([Vector3(0.05, 0.20, 0.03), Vector3(0.12, 0.36, 0.06), Vector3(0.17, 0.46, 0.08)], [0.016, 0.014, 0.018], 5, 1), pot, Building.TIMBER_PALE)
	for i in 8:
		_kit.on(it, "cocoa", Vector2(-0.76 + (i % 4) * 0.21, -0.06 + 0.15 * (i / 4)), i * 50.0)
	_kit.on(it, "cinnamon_bun", Vector2(0.10, -0.02), 30.0, {"size": 1.1})
	_kit.on(it, "cinnamon_bun", Vector2(0.12, 0.13), 100.0, {"size": 1.1})
	var steam := CPUParticles3D.new()
	var puff := SphereMesh.new()
	puff.radius = 0.055
	puff.height = 0.11
	puff.radial_segments = 7
	puff.rings = 4
	var swell := Curve.new()
	swell.add_point(Vector2(0.0, 0.3))
	swell.add_point(Vector2(0.4, 1.0))
	swell.add_point(Vector2(1.0, 0.0))
	steam.mesh = puff
	steam.material_override = preload("res://scripts/mat.gd").pair(Pal.WHITE)
	steam.amount = 5
	steam.lifetime = 2.2
	steam.preprocess = 2.0
	steam.local_coords = true
	steam.direction = Vector3.UP
	steam.spread = 12.0
	steam.gravity = Vector3.ZERO
	steam.initial_velocity_min = 0.22
	steam.initial_velocity_max = 0.32
	steam.scale_amount_curve = swell
	steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	steam.visibility_range_end = 22.0
	steam.transform = pot * Transform3D(Basis.IDENTITY, Vector3(-0.02, 0.27, 0.0))
	add_child(steam)
	_pool_of_light(it, Vector3(0.0, 1.35, -0.75), 2.7)
	_offer(frame, "[E]  Ota kaakaota", _cocoa)
	_seller(it, {"work": "drink", "also": ["wave"], "coat": {"build": "fluffy", "fur": [Color("7d5340"), Color("56382c")], "belly": Pal.CREAM, "bib": 0.8}, "gear": "scarf_leaf,apron_leaf"}, at, look)  # (kissat)
	# Where one drinks it.
	for place: Vector2 in [Vector2(4.6, 12.9)]:
		_kit.put("cafe_set", _at(place), _at(Vector2(0.0, 12.6)))


## Paper lanterns to take along: one carries it before one and lets it go wherever one likes.
func _stall_lantern(it: Node3D, frame: Transform3D, at: Vector2, look: Vector2) -> void:
	var sign_at := _sign(frame, [Color("f7d98a"), Color("d2a956")])
	var paper := [Color("ff8a5c")]
	var rib := [Color("c4453f"), Color("93323c")]
	for s: float in [-1.0, 1.0]:
		var flat := sign_at * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.30)), Vector3(0.0, 0.0, s * 0.03))
		_wood.add(Painted.lathe([Vector2(0.07, -0.15), Vector2(0.14, -0.11), Vector2(0.175, -0.04), Vector2(0.175, 0.03), Vector2(0.14, 0.10), Vector2(0.07, 0.14)], 20), flat, paper)
		for band: Array in [[-0.11, 0.142], [-0.04, 0.178], [0.03, 0.178], [0.10, 0.142]]:
			_wood.add(Painted.lathe([Vector2(float(band[1]) - 0.004, float(band[0]) - 0.008), Vector2(float(band[1]) + 0.012, band[0]), Vector2(float(band[1]) - 0.004, float(band[0]) + 0.008)], 20), flat, rib)
		for y: float in [-0.165, 0.155]:
			_wood.add(Painted.lathe([Vector2(0.0, y - 0.022), Vector2(0.085, y - 0.022), Vector2(0.085, y + 0.022), Vector2(0.0, y + 0.022)], 14), flat, Building.TIMBER)
		_wood.add(Painted.tube([Vector3(0.0, -0.18, s * 0.012), Vector3(0.0, -0.275, s * 0.012)], [0.012, 0.024], 6, 1), sign_at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, s * 0.03)), rib)
		_wood.add(Painted.tube([Vector3(0.0, 0.17, s * 0.012), Vector3(0.0, 0.27, s * 0.012)], 0.009, 5, 1), sign_at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, s * 0.03)), Building.TIMBER)
	var colours := [[Color("ffd58a")], [Color("f7a99c")], [Color("b9e0a8")], [Color("ffedb0")], [Color("c9b2ee")]]
	for i in 5:
		_paper_lantern(frame * Transform3D(Basis(Vector3.UP, i * 0.7), Vector3(-0.76 + i * 0.38, 1.44 - 0.05 * (i % 2), -0.42)), 0.62 + 0.08 * (i % 3), colours[i])
	for i in 3:
		_paper_lantern(frame * Transform3D(Basis(Vector3.UP, i * 1.3), Vector3(-0.60 + i * 0.52, 0.575 + 0.36, -0.28)), 0.85, colours[(i * 2 + 1) % 5])
	_pool_of_light(it, Vector3(0.0, 1.2, -0.75), 3.0)
	_offer(frame, "[E]  Ota lyhty", _lantern)
	_seller(it, {"work": "sell", "thing": "lantern", "spot": COUNTER, "also": ["wave"], "coat": {"build": "slim", "fur": Pal.PLUM, "belly": Pal.CREAM, "eyes_shine": true}, "gear": "bow_yellow"}, at, look)


## One that hangs from `at`, its top there.
func _paper_lantern(at: Transform3D, size: float, light: Array) -> void:
	var it := at.scaled_local(Vector3.ONE * size)
	var dark: Color = (light[0] as Color).darkened(0.16)
	_wood.add(Painted.tube([Vector3(0.0, 0.10, 0.0), Vector3(0.0, 0.0, 0.0)], 0.006, 3, 1), it, Building.IRON)
	# A round paper belly in five soft folds, a thin hoop in each valley, the light strongest at the foot.
	var folds := 5
	for k in folds:
		var line := []
		for j in 4:
			var v := (k + j / 3.0) / folds
			var belly := 0.062 + 0.108 * pow(sin(PI * clampf(v * 0.94 + 0.03, 0.0, 1.0)), 0.62)
			line.append(Vector2(belly + 0.010 * sin(PI * j / 3.0), -0.36 + 0.325 * v))
		_wood.add(Painted.lathe(line, 16), it, [(light[0] as Color).lerp(dark, float(k) / folds)])
		if k > 0:
			var hoop: Vector2 = line[0]
			_wood.add(Painted.lathe([hoop + Vector2(-0.004, -0.006), hoop + Vector2(0.007, 0.0), hoop + Vector2(-0.004, 0.006)], 16), it, [(light[0] as Color).darkened(0.34)])
	_wood.add(Painted.tube([Vector3(0.0, -0.39, 0.0), Vector3(0.0, -0.47, 0.0), Vector3(0.0, -0.52, 0.0)], [0.006, 0.020, 0.012], 6, 1), it, Pal.RED)
	for y: float in [-0.375, -0.02]:
		_wood.add(Painted.lathe([Vector2(0.0, y - 0.018), Vector2(0.07, y - 0.018), Vector2(0.07, y + 0.018), Vector2(0.0, y + 0.018)], 10), it, Building.GILT)


func _offer(frame: Transform3D, words: String, what: Callable) -> void:
	var it := Offer.new(words, 0.8, what)
	add_child(it)
	it.transform = frame * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.4, -0.95))


## The inner edge of the counter, seen from the cat behind it (kissat).
const COUNTER := Vector3(0.0, 0.26, -0.13)


func _seller(stall: Node3D, how: Dictionary, at: Vector2, _look: Vector2) -> void:
	var stool := Node3D.new()
	stool.position = Vector3(0.0, 0.30, 0.05)  # (kissat: so it can lean on the counter)
	stall.add_child(stool)
	how["on"] = stool
	how["pet"] = false
	how["solid"] = false
	BusyCat.place(world, _at(at), _at(at), how)


func _biscuit(who: Node) -> void:
	_give("star_cookie", who)


func _cocoa(who: Node) -> void:
	_give("cocoa", who)


## Something good into her bag, and it is what she eats next (△). Nobody carries more than three.
func _give(id: String, who: Node) -> void:
	if Game.count(id) >= 3:
		Sfx.play("meow", -8.0, 1.15)
		return
	Game.add(id)
	Game.set_treat(id)
	Sfx.play("pop", -5.0, 1.2)
	who.girl.celebrate()


func _lantern(who: Node) -> void:
	if not festival.has_one():
		festival.carry(who)


# ------------------------------------------------------------ the pool

func _pool() -> void:
	festival = world.add_part(Festival.new(), "LanternFestival")
	choir = world.add_part(Choir.new(), "FrogChoir")
	choir.build(_at(SHORE), _at(POOL))
	# On the shore beside the choir a rack with lanterns that wait to be lit, and three who have come for the festival.
	var rack := Vector2(11.4, -12.6)
	var frame := _frame(rack, POOL)
	for s: float in [-1.0, 1.0]:
		_wood.add(Painted.tube([Vector3(s * 0.75, -0.3, 0.0), Vector3(s * 0.72, 0.6, 0.02), Vector3(s * 0.70, 1.32, 0.0)], [0.045, 0.038, 0.032], 6, 2), frame, Building.TIMBER)
		_wood.add(Painted.tube([Vector3(s * 0.71, 0.9, 0.0), Vector3(s * 0.71, 0.35, 0.32), Vector3(s * 0.71, -0.2, 0.44)], 0.024, 5, 1), frame, Building.TIMBER)
		_solid(frame * Transform3D(Basis.IDENTITY, Vector3(s * 0.7, 0.0, 0.0)), 0.09, 1.3)
	_wood.add(Painted.tube([Vector3(-0.92, 1.26, 0.0), Vector3(0.0, 1.31, 0.0), Vector3(0.92, 1.26, 0.0)], 0.03, 6, 2), frame, Building.TIMBER_PALE)
	for i in 4:
		_paper_lantern(frame * Transform3D(Basis(Vector3.UP, i * 0.9), Vector3(-0.52 + i * 0.345, 1.18, 0.0)), 0.8 + 0.1 * (i % 2), [[Color("ffd58a")], [Color("f7a99c")], [Color("ffedb0")], [Color("ffb87f")]][i])
	var offer := Offer.new("[E]  Sytytä lyhty", 0.8, _lantern, func() -> bool: return not festival.has_one())
	add_child(offer)
	offer.transform = frame * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.5, 0.0))
	Props.shine(offer, Vector3(0.0, 0.7, 0.0), 2.8, PAINTED)
	for place: Vector2 in [Vector2(12.0, -16.4), Vector2(17.4, -8.9), Vector2(21.6, -11.0)]:
		festival.friends.append(world.planet.ground_point(_at(place)) + _at(place) * 0.9)
	_kit.put("bench:log", _at(Vector2(15.8, -8.6)), _at(POOL))
	_kit.put("blanket:striped", _at(Vector2(11.4, -16.0)), _at(POOL))
	Nature.shore(world, _plants, _at(POOL), 5.6, _rng)
	for at: Vector2 in [Vector2(22.4, -14.0), Vector2(14.8, -20.4)]:
		Nature.drift(world, _plants, _at(at), 1.6, {"glow_caps": 1, "fern": [2, {"colors": Nature.NIGHT_GREEN}]}, _rng, 2.0)
	var flies: Node3D = world.add_part(Fireflies.new(), "TownFireflies")
	flies.swarm(_at(POOL), 12, 6.0)
	flies.swarm(_at(Vector2(-13.0, 6.0)), 6, 3.0)
	flies.swarm(_at(Vector2(10.0, -4.5)), 6, 2.5)
	flies.finish()


# ------------------------------------------------------------ roads, flowers, cats

## Mushrooms like street lamps beside the two small roads.
func _roads() -> void:
	for lamp: Array in [[Vector2(6.6, -1.4), Vector2(6.9, -2.7), 0.92], [Vector2(9.0, -7.2), Vector2(10.2, -6.4), 1.02], [Vector2(13.4, -7.3), Vector2(12.2, -8.2), 0.9],
			[Vector2(-6.5, 4.0), Vector2(-6.7, 2.8), 0.95], [Vector2(-13.6, -0.5), Vector2(-12.7, 1.0), 0.95], [Vector2(-22.9, 1.0), Vector2(-21.6, 1.4), 1.0]]:
		var frame := _frame(lamp[0], lamp[1])
		var usual: Basis = world.planet.upright_basis(_at(lamp[0]), world.planet.plaza_dir)
		# (Its hat hangs toward its +X.)
		var turn: float = usual.x.signed_angle_to(-frame.basis.z, _at(lamp[0]))
		Nature.put(_plants, "lamp_mushroom", _at(lamp[0]), _rng, {"turn": turn, "size": lamp[2]})
		world.note_thing(_at(lamp[0]))
		var glow := Node3D.new()
		add_child(glow)
		glow.transform = _frame((lamp[0] as Vector2).lerp(lamp[1], 0.6), lamp[1])
		Props.shine(glow, Vector3(0.0, 1.6, 0.0), 3.0, PAINTED)


func _flowers() -> void:
	var shining: Dictionary = load("res://scripts/wild.gd").SHINING
	var bells := [1, {"colors": shining.harebell}]
	var lilies := [1, {"colors": shining.lily_of_the_valley}]
	var stars := [1, {"colors": shining.anemone}]
	var ferns := [1, {"colors": Nature.NIGHT_GREEN}]
	for bed: Array in [[Vector2(-3.7, -9.9), 1.3, {"harebell": bells, "fern": ferns}], [Vector2(3.8, -9.9), 1.3, {"lily_of_the_valley": lilies, "fern": ferns}], [Vector2(-7.4, 2.9), 1.1, {"anemone": stars, "harebell": bells}],
			[Vector2(7.7, 3.9), 1.3, {"harebell": bells, "anemone": stars}], [Vector2(-5.4, 9.6), 1.6, {"lily_of_the_valley": lilies, "fern": ferns}], [Vector2(5.9, 10.6), 1.3, {"anemone": stars, "fern": ferns}],
			[Vector2(-8.6, -10.6), 1.4, {"harebell": bells, "glow_caps": 1}], [Vector2(9.2, -9.7), 1.3, {"lily_of_the_valley": lilies, "glow_caps": 1}], [Vector2(-5.2, 12.8), 1.2, {"harebell": bells}], [Vector2(0.4, -11.4), 1.3, {"glow_caps": 2, "fern": ferns}]]:
		Nature.drift(world, _plants, _at(bed[0]), bed[1], bed[2], _rng, 3.2)
	# Along the way round the observatory: a bed under each of its back windows, and mushrooms that shine on the other side.
	for i in 5:
		var out := Vector2.from_angle(deg_to_rad(100.0 + 40.0 * i))
		for k in 4:
			var kind: String = ["harebell", "anemone", "lily_of_the_valley", "harebell", "anemone"][i]
			Nature.put(_plants, kind, _at(TOWER + out.rotated((k - 1.5) * 0.13) * (3.88 + 0.16 * (k % 2))), _rng, {"colors": shining[kind], "size": 0.9})
		Nature.put(_plants, "glow_caps", _at(TOWER + out.rotated(0.3) * 6.1), _rng)
	for tree: Array in [["spruce", Vector2(-9.4, -13.4)], ["spruce", Vector2(-0.4, -16.6)], ["tall_spruce", Vector2(7.8, -15.6)], ["birch", Vector2(13.6, 4.6)], ["birch", Vector2(-6.4, 16.0)], ["spruce", Vector2(12.4, 10.8)], ["young_spruce", Vector2(-12.9, -6.4)],
			["young_spruce", Vector2(7.6, 11.6)], ["lilac", Vector2(-12.6, 8.8)], ["bush", Vector2(6.0, 4.6)], ["bush", Vector2(-6.6, -4.8)], ["currant", Vector2(3.2, -10.9)]]:
		Nature.put(_plants, tree[0], _at(tree[1]), _rng, {"colors": Nature.NIGHT_GREEN} if tree[0] == "bush" else {})
		world.note_thing(_at(tree[1]))
	# What people have left beside their doors.
	for thing: Array in [["barrels", Vector2(-8.0, -5.3), Vector2(0.0, -3.0)], ["crate:bottles", Vector2(2.95, -6.9), Vector2(0.0, -4.0)], ["pots", Vector2(8.1, 4.7), Vector2(0.0, 0.0)], ["wheelbarrow:flowers", Vector2(-6.9, 5.0), Vector2(0.0, 6.0)],
			["cat_house", Vector2(11.8, -2.4), Vector2(8.0, -3.0)], ["gnome_cat", Vector2(5.0, -4.7), Vector2(0.0, 0.0)], ["bench:cat", Vector2(-6.4, -1.2), Vector2(0.0, 0.0)], ["sacks", Vector2(-4.2, 10.4), Vector2(0.0, 10.0)],
			["crate:apples", Vector2(4.35, 9.6), Vector2(0.0, 9.0)], ["notice_board", Vector2(2.1, 5.9), Vector2(0.0, 6.6)]]:
		_kit.put(thing[0], _at(thing[1]), _at(thing[2]))
		world.note_thing(_at(thing[1]))


## They have the best time of their day.
func _cats() -> void:
	# An old one tells three kittens a story by the fire. (Logs are 0.44 high, 2.3 m from the fire: night_campfire.gd.)
	var teller := BusyCat.place(world, _at(Vector2(2.5, -1.5)), _at(Vector2.ZERO), {"name": "Mummo", "work": "read", "coat": {"build": "fluffy", "fur": Pal.GREY, "belly": Pal.WHITE, "bib": 1.0}, "gear": "glasses,scarf_red", "every": Vector2(60, 120), "also": ["drink"]})
	var kittens := []
	for i in 3:
		kittens.append(BusyCat.place(world, _at(Vector2(2.5, 0.35) + Vector2(0.62 * (i % 2), 0.62 * i)), _at(Vector2(2.5, -1.5)), {"coat": [{"build": "kitten", "fur": Pal.GINGER, "belly": Pal.WHITE}, {"build": "kitten", "fur": Pal.CREAM, "belly": Pal.WHITE, "ears": Pal.WOOD}, {"build": "kitten", "fur": Pal.GREY, "belly": Pal.WHITE, "socks": Pal.WHITE}][i], "work": ""}))
	BusyCat.group([teller] + kittens, {"as": "story"})
	BusyCat.place(world, _at(Vector2(-5.2, 3.3)), _at(Vector2(-2.0, 0.6)), {"work": "fiddle", "gear": "bow_red", "every": Vector2(50, 90)})
	BusyCat.place(world, _at(Vector2(6.6, 2.1)), _at(Vector2(2.0, 0.6)), {"work": "lantern", "gear": "nightcap_plum", "coat": {"build": "slim", "fur": Pal.CREAM, "belly": Pal.WHITE, "stripes": Pal.GINGER}})
	# Those who let their lanterns go after hers.
	BusyCat.place(world, _at(Vector2(17.4, -8.7)), _at(POOL), {"work": "drink", "also": ["wave"], "coat": {"build": "round", "fur": Pal.GINGER, "belly": Pal.WHITE}, "gear": "scarf_leaf"})
	BusyCat.place(world, _at(Vector2(12.0, -16.7)), _at(POOL), {"work": "knit", "also": ["wash"], "coat": {"build": "fluffy", "fur": Pal.DENIM, "belly": Pal.WHITE}})
	BusyCat.place(world, _at(Vector2(21.8, -10.8)), _at(POOL), {"work": "paint", "also": ["sit"], "coat": {"build": "cat", "fur": Pal.PLUM, "belly": Pal.CREAM}, "gear": "cap_red"})
