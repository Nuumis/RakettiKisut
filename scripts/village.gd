extends Node3D
## The village on the day side of the home planet. This script puts down the square with its cobbles, the shops round
## it, what stands between them, the fishing pond and its campfire. Where each shop stands is in home_planet.gd (KIOSK_AT,
## GOODS_AT and so on). The bigger things have scripts of their own in scripts/village/:
##
##     bell_tower.gd      the landmark, with a stair to climb and a bell to ring
##     wishes.gd          coins into the fountain
##     cafe.gd            the café under the parasols, and its waiter
##     notices.gd         the notice board and the map
##     life.gd            the cats who sweep, knit, paint and play here
##     roof_birds.gd      small birds on the ridges, who fly round the tower when the bell rings
##     cottages.gd        the houses round the village, their gardens and who lives there
##
## home_planet.gd makes this part, sets `world` and adds it to the world.
##
## The square is open for six metres round the fountain: she runs there and cats stroll. What stands on it stands
## in the wedges between the roads, never in one. All places are village metres (x east, y south).

const Pal := preload("res://scripts/pal.gd")
const Props := preload("res://scripts/props.gd")
const Nature := preload("res://scripts/nature.gd")
const Planting := preload("res://scripts/planting.gd")
const ShopHouse := preload("res://scripts/shop_house.gd")
const Pond := preload("res://scripts/pond.gd")
const Campfire := preload("res://scripts/campfire.gd")
const BellTower := preload("res://scripts/village/bell_tower.gd")

## Beside the road to her home, between the goods shop and the kiosk.
const Thrift := preload("res://scripts/village/thrift.gd")
const TOWER_AT := Vector2(-7.2, -18.2)
## Smaller rounds of cobbles: the café, the place before the notice board, and at the foot of the tower.
const YARDS := [[Vector2(7.1, 10.1), 3.5], [Vector2(-4.6, 8.4), 2.0], [Vector2(-6.4, -15.4), 1.6]]
## Left open for the golden statue of the feast (treasure/feast.gd finds this place by itself): 5 metres across, south side.
const STATUE_AT := Vector2(0.0, 6.6)
## The two tall lindens on the way to the station.
const GATE := [Vector2(3.7, 14.3), Vector2(-4.5, 13.2)]
const PARTS := ["wishes", "cafe", "notices", "life", "cottages", "roof_birds"]

var world
var tower: BellTower
var fountain: Node3D
var plants: Planting
var rng := RandomNumberGenerator.new()
## All that the village has put into the world, without the shops (thrift.gd).
var own: Array[Node] = []


func _ready() -> void:
	rng.seed = 7
	_pave()
	for entry: Array in [["kiosk", world.KIOSK_AT], ["goods", world.GOODS_AT], ["clothes", world.CLOTHES_AT],
			["fishing", world.FISHING_SHOP_AT], ["furniture", world.FURNITURE_SHOP_AT]]:
		_put_shop(entry[0], world.village(entry[1]))
	var before: int = world.get_child_count()

	world.pond = Pond.new()
	world.pond.planet = world.planet
	world.pond.world = world
	world.add_child(world.pond)
	world.stand(Campfire.new(), world.village(world.DAY_CAMPFIRE_AT), world.pond.dir)

	tower = BellTower.new()
	tower.world = world
	put(tower, TOWER_AT, Vector2(-1.0, 0.0), 3.4, 13.5)
	plants = world.add_part(Planting.new(), "VillagePlants")
	_furnish()
	_plant()
	for part: String in PARTS:
		var path := "res://scripts/village/%s.gd" % part
		if ResourceLoader.exists(path):
			var it: Node3D = load(path).new()
			it.set("village", self)
			world.add_part(it, "Village" + part.to_pascal_case())
	plants.finish()
	_hang()
	_hang_in_trees()
	# Taimi's hens and their chicks, on the grass before the farmhouse (not on the way to the rocket).
	world.herds.append(["hen", 3, [3, 0, 1], world.village(Vector2(-4.9, 14.6)), 1.8])
	for k in range(before, world.get_child_count()):
		own.append(world.get_child(k))
	var thrift := Thrift.new()
	thrift.village = self
	add_child(thrift)


## Little flags and paper lanterns from roof to roof, high over the roads.
func _hang() -> void:
	# Places to tie a rope to, in the metres of each shop.
	var hooks := {
		"kiosk": [Vector3(2.6, 3.7, -4.0), Vector3(-2.6, 3.7, -4.0)],
		"goods": [Vector3(4.55, 3.2, -3.4), Vector3(-4.55, 3.2, -3.4)],
		"clothes": [Vector3(4.55, 3.1, -2.5), Vector3(-4.4, 5.1, -1.8)],
		"fishing": [Vector3(4.55, 3.8, 0.0), Vector3(-4.45, 5.1, 2.2)],
		"furniture": [Vector3(3.9, 4.7, 0.0), Vector3(-3.9, 4.7, 0.0)]}
	for rope: Array in [["kiosk", "goods", true], ["goods", "clothes", true], ["clothes", "fishing", false], ["furniture", "kiosk", false]]:
		if world.shops.get(rope[0]) == null or world.shops.get(rope[1]) == null:
			continue
		var best := [INF]
		for a: Vector3 in hooks[rope[0]]:
			for b: Vector3 in hooks[rope[1]]:
				var from: Vector3 = (world.shops[rope[0]] as Node3D).to_global(a)
				var to: Vector3 = (world.shops[rope[1]] as Node3D).to_global(b)
				if from.distance_to(to) < best[0]:
					best = [from.distance_to(to), from, to]
		var string: Node3D = Props.bunting(best[1], best[2], 0.55) if rope[2] else Props.lights(best[1], best[2], 0.6)
		string.name = "Rope"
		Thrift.no_shadow(string)
		add_child(string)
		var middle: Vector3 = ((best[1] + best[2]) * 0.5 as Vector3).normalized()
		world.horizon.watch(string, middle, float(best[0]) * 0.5, 6.0)


## Between the two lindens hangs a rope of lanterns over the road, with wind chimes in the middle of it that ring when she runs by.
func _hang_in_trees() -> void:
	var tie := func(at: Vector2, high: float) -> Vector3:
		var dir: Vector3 = world.village(at)
		return world.planet.ground_point(dir) + dir * high
	var from: Vector3 = tie.call(GATE[1] + Vector2(0.35, 0.0), 3.15)
	var to: Vector3 = tie.call(GATE[0] - Vector2(0.4, 0.0), 3.35)
	var string: Node3D = Props.lights(from, to, 0.55)
	string.name = "Rope"
	Thrift.no_shadow(string)
	add_child(string)
	var middle := (from + to) * 0.5
	world.horizon.watch(string, middle.normalized(), 4.5, 5.0)
	var chimes: Node3D = Props.make("wind_chimes")
	chimes.name = "Chimes"
	var up := middle.normalized()
	add_child(chimes)
	chimes.transform = Transform3D(world.planet.upright_basis(up, from.normalized()), middle - up * 0.58).scaled_local(Vector3.ONE * 1.4)
	world.horizon.watch(chimes, up, 0.5, 4.0, true)


## Stands a thing of its own on the ground at `at`, its front toward `toward`, and tells the animals and the horizon of it.
func put(node: Node3D, at: Vector2, toward: Vector2, radius: float, high: float, rests := false) -> void:
	var dir: Vector3 = world.village(at)
	world.stand(node, dir, world.village(toward))
	world.note_thing(dir, radius)
	world.horizon.watch(node, dir, radius, high, rests)


## A shop with its front to the square: a house she can walk into, or a stall (shop_house.gd knows which).
func _put_shop(kind: String, dir: Vector3) -> void:
	var shop: Node3D = ShopHouse.make(kind)
	if shop is ShopHouse:
		shop.settle(world, dir, world.planet.plaza_dir)
	else:
		world.stand(shop, dir, world.planet.plaza_dir)
	world.shops[kind] = shop


## Cobbles in rings round the fountain, and worn slabs from them to the doors of the shops (ground.gdshader).
func _pave() -> void:
	var m: ShaderMaterial = world.planet.ground_material
	var middle: Vector3 = world.planet.plaza_dir
	m.set_shader_parameter("paving", Vector4(middle.x, middle.y, middle.z, 7.9))
	m.set_shader_parameter("paving_south", world.planet.plaza_south)
	var ways := PackedVector4Array()
	for at: Vector2 in [world.GOODS_AT, world.KIOSK_AT, world.CLOTHES_AT, world.FISHING_SHOP_AT, world.FURNITURE_SHOP_AT]:
		var way := at.normalized()
		ways.append(Vector4(way.x, way.y, 6.0, at.length() - 3.6))
	while ways.size() < 8:
		ways.append(Vector4.ZERO)
	m.set_shader_parameter("paving_way", ways)
	var yards := PackedVector3Array()
	for yard: Array in YARDS:
		yards.append(Vector3(yard[0].x, yard[0].y, yard[1]))
		world.mown.append([world.village(yard[0]), float(yard[1]) + 0.4])
	while yards.size() < 4:
		yards.append(Vector3.ZERO)
	m.set_shader_parameter("paving_yard", yards)
	# Short grass round the campfire and on the field for ball games.
	world.mown.append([world.village(world.DAY_CAMPFIRE_AT), 2.7])
	for x: float in [-3.4, 0.0, 3.4]:
		world.mown.append([world.village(world.FIELD_AT + Vector2(x, 0.0)), 4.3])


# ------------------------------------------------------------ what stands on the square

func _furnish() -> void:
	var out := Props.start(world)
	var middle := Vector2.ZERO
	var at := func(p: Vector2) -> Vector3: return world.village(p)
	var here := func(what: String, p: Vector2, toward := Vector2.ZERO, how := {}) -> Node3D:
		return out.put(what, world.village(p), world.village(toward), how)

	# Crates and barrels by the walls of the shops.
	here.call("crate", Vector2(5.35, -12.0), middle, {"turn": 12.0})
	here.call("crate", Vector2(5.95, -11.5), middle, {"turn": -20.0, "size": 0.85})
	here.call("barrel", Vector2(-6.75, -13.4))
	here.call("crate", Vector2(-11.35, 4.9), middle, {"turn": 30.0})
	here.call("barrel", Vector2(11.9, -5.2))

	# The fountain. One sits on its rim, but not at its south and north sides: from there one throws a coin (wishes.gd).
	fountain = here.call("fountain", middle, Vector2(0.0, 20.0), {"rests": false})
	var seats := Props.seats_of("prop_fountain")
	seats = seats.filter(func(seat: Array) -> bool: return absf((seat[0] as Vector3).normalized().z) < 0.86)
	if not seats.is_empty():
		Props.rest(fountain, "sit", seats)

	# Lamps where the roads leave, in the wedges between them.
	for p: Vector2 in [Vector2(-1.95, -8.4), Vector2(1.95, -8.4), Vector2(-9.7, -1.2), Vector2(9.7, -1.0), Vector2(8.4, 2.6), Vector2(-9.9, 3.2), Vector2(-2.0, 14.0), Vector2(2.0, 12.4)]:
		here.call("lamp", p)

	# Signposts.
	for post: Array in [
			[Vector2(-4.75, -7.5), [["Koti", world.HOME_AT], ["Leikkipuisto", world.PLAYGROUND_AT]]],
			[Vector2(4.85, -7.6), [["Puisto", world.PARK_AT], ["Metsä", world.SPRUCES_AT]]],
			[Vector2(8.1, 4.0), [["Järvi", world.LAKE_AT], ["Mylly", world.MILL_AT], ["Pelikenttä", world.FIELD_AT]]],
			[Vector2(-1.7, 11.1), [["Asema", world.STATION_AT], ["Niitty", world.MEADOW_AT], ["Maatila", world.FARM_AT]]]]:
		var arms := []
		for arm: Array in post[1]:
			arms.append([arm[0], world.village(arm[1])])
		out.stand(Props.signpost(arms), at.call(post[0]), at.call(middle), 0.35)

	# Beside the goods shop and the kiosk: what they sell.
	here.call("handcart", Vector2(4.6, -9.6), Vector2(2.0, -4.0), {"turn": 25.0})
	here.call("flower_bucket", Vector2(4.0, -8.9))
	here.call("flower_pot:2", Vector2(2.6, -9.4))
	here.call("flower_pot:4", Vector2(-2.6, -9.4))
	here.call("planter_box", Vector2(-3.1, -8.3), middle, {"turn": 8.0})
	here.call("bicycle", Vector2(-9.7, -2.0), Vector2(-9.0, 4.0), {"turn": 8.0})
	here.call("flower_pot:1", Vector2(-8.9, -4.3))
	here.call("planter_box", Vector2(-9.3, 4.4), Vector2(-3.0, 0.0))
	here.call("planter_box", Vector2(9.4, -2.4), Vector2(3.0, -1.0))
	here.call("flower_pot:3", Vector2(9.0, -4.4))
	here.call("bench", Vector2(8.45, -3.15), middle)
	# Birds bathe where it is quiet.
	here.call("bird_bath", Vector2(10.9, 4.2))
	# The linden on the south side, in a ring of stone one sits on.
	here.call("planter_round", Vector2(-6.4, 10.6))
	out.finish()


func _plant() -> void:
	var at := func(p: Vector2) -> Vector3: return world.village(p)
	Nature.put(plants, "linden", at.call(Vector2(-6.4, 10.6)), rng, {"size": 0.72})
	# Two tall ones like a gate on the way to the station: they close the square to the south, behind the statue to come.
	for tree: Vector2 in GATE:
		Nature.put(plants, "linden", at.call(tree), rng, {"size": 1.2 if tree.x > 0.0 else 1.08})
		world.note_thing(at.call(tree), 1.0)
	Nature.put(plants, "apple_blossom", at.call(Vector2(10.6, -2.0)), rng, {"size": 0.85})
	Nature.put(plants, "rowan", at.call(Vector2(-10.9, 4.4)), rng, {"size": 0.85})
	# Flowers in the grass of the wedges, thick at the posts and lamps.
	for bed: Array in [
			[Vector2(-3.9, -8.7), 1.0, {"tulip": 3, "daisy": 2, "marigold": 2}],
			[Vector2(4.0, -9.2), 0.9, {"poppy": 3, "daisy": 3}],
			[Vector2(9.4, -1.6), 1.1, {"cornflower": 3, "daisy": 3, "poppy": 1}],
			[Vector2(-9.4, -1.5), 1.0, {"lupin": 1, "daisy": 3, "buttercup": 2}],
			[Vector2(9.2, 3.2), 1.1, {"lupin": 2, "daisy": 3, "marigold": 2}],
			[Vector2(-9.0, 3.6), 1.2, {"tulip": 2, "daisy": 3, "cornflower": 2}],
			[Vector2(-2.6, 10.6), 1.2, {"poppy": 2, "daisy": 3, "cornflower": 2}]]:
		world.mown.append([at.call(bed[0]), float(bed[1]) + 0.9])  # (tall grass would hide the flowers and who waters them)
		Nature.drift(world, plants, at.call(bed[0]), bed[1], bed[2], rng, 4.0, 0.3)
	# The shore of the pond, most of it open for a line.
	Nature.shore(world, plants, world.pond.dir, 9.0, rng, {"reeds": 2, "bulrush": 3, "iris": 3, "marsh_marigold": 3, "water_lily": 3}, 0.4)
