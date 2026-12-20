extends Node3D
## Builds the home planet: ground, water, the day town and scenery. The sky, the
## light, the girl, her camera and the rocket belong to space.gd, which holds
## all the planets and makes this one. The other planets are made with the same
## tools: mushroom_planet.gd, ring_planet.gd, water_planet.gd,
## sakura_planet.gd, mars_planet.gd and jungle_planet.gd build on this.
##
## While she is on this planet its centre is at (0, 0, 0). While she is on
## another one, all of this is moved far away and stands still.
##
## Bigger additions live in their own scripts, listed in PARTS below. Each part
## is a Node3D script with a `world` variable; this script creates it, sets
## `world` to itself and adds it as a child, and the part builds itself in
## _ready(). A part can use everything here: `planet`, `player`, `rig`, `day`,
## `sun_dir`, village(), night(), stand(), scatter() and the positions below.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Decor := preload("res://scripts/decor.gd")
const Planet := preload("res://scripts/planet.gd")
const Player := preload("res://scripts/player.gd")
const CameraRig := preload("res://scripts/camera_rig.gd")
const Shop := preload("res://scripts/shop.gd")
const Pond := preload("res://scripts/pond.gd")
const Fishing := preload("res://scripts/fishing.gd")
const Campfire := preload("res://scripts/campfire.gd")
const House := preload("res://scripts/house.gd")
const StoryCat := preload("res://scripts/story_cat.gd")
const Wildlife := preload("res://scripts/wildlife.gd")
const Secrets := preload("res://scripts/secrets.gd")
const BridgeTrain := preload("res://scripts/bridge_train.gd")

## Extra parts of the world. A script that does not exist yet is simply skipped.
const PARTS := [
	"res://scripts/night_town.gd",
	"res://scripts/train.gd",
	"res://scripts/bridge_train.gd",
	"res://scripts/wander_cats.gd",
	"res://scripts/park.gd",
	"res://scripts/mushrooms.gd",
	"res://scripts/lily_pads.gd",
	"res://scripts/meteor.gd",
	"res://scripts/quests.gd",
]

## Where things are in the DAY town, in metres from the middle of its plaza:
## x is east (+) or west (-), y is south (+) or north (-). Use village() to
## turn one of these into a place on the planet. She starts a little to one
## side, looking at the goods shop, so that walking straight ahead leads to
## its counter and not into the flower bed in the middle of the plaza.
const SPAWN := Vector2(3.0, 4.5)
## A new game starts here instead: on the path to the old rocket, which stands in
## full view a little to the right of her (see show_rocket()).
const FIRST_AT := Vector2(-6.4, 2.9)
const PLAZA_RADIUS := 3.6
const KIOSK_AT := Vector2(-6.0, -4.5)
const GOODS_AT := Vector2(0.0, -7.5)
const CLOTHES_AT := Vector2(6.0, -4.5)
const POND_AT := Vector2(14.5, 5.5)
const ROCKET_AT := Vector2(-13.0, 6.0)
## The river: from its spring in the hills, through the pond, to a small pool.
const RIVER_COURSE := [
	Vector2(34.0, -22.0), Vector2(28.0, -12.0), Vector2(22.0, -3.0), Vector2(14.5, 5.5),
	Vector2(20.0, 14.0), Vector2(22.0, 21.0), Vector2(21.5, 29.0),
]
const SMALL_POOL_AT := Vector2(21.5, 29.0)
## More water, each [where, radius, depth, kind]. The kind decides which fish
## live there (see items.gd). Day-town metres for these...
const DAY_WATERS := [
	[Vector2(38.0, -16.0), 9.0, 2.2, "lake"],
	[Vector2(-36.0, 0.0), 4.0, 1.4, "pond"],
	[Vector2(4.0, -36.0), 4.5, 1.4, "pond"],
	[Vector2(22.0, 54.0), 6.5, 1.9, "lake"],
]
## More rivers, each a chain of places in day-town metres. Together with the
## main one they go all the way round the town, from lake to pond to pond.
const NORTH_RIVER := [
	Vector2(35.0, -20.0), Vector2(27.0, -32.0), Vector2(15.0, -38.0), Vector2(4.0, -36.0), Vector2(-9.0, -37.0),
	Vector2(-21.0, -31.0), Vector2(-30.0, -20.0), Vector2(-35.0, -9.0), Vector2(-36.0, 0.0),
]
const SOUTH_RIVER := [
	Vector2(-36.0, 0.0), Vector2(-33.0, 18.0), Vector2(-25.0, 25.5), Vector2(-11.0, 30.5), Vector2(5.0, 33.0), Vector2(21.5, 29.0),
]
const LAKE_RIVER := [Vector2(21.5, 29.0), Vector2(22.0, 54.0)]
## Footbridges over them: [river, which piece, how far along it].
const FOOTBRIDGES := [
	["north", 1, 0.5], ["north", 4, 0.55], ["north", 6, 0.5], ["south", 1, 0.5], ["south", 3, 0.5], ["lake", 0, 0.36],
]
## ...and night-town metres for these.
const NIGHT_WATERS := [
	[Vector2(15.0, -13.0), 4.5, 1.6, "night"],
]
## A river on the night side, in night-town metres.
const NIGHT_RIVER := [
	Vector2(-38.0, -4.0), Vector2(-30.0, -14.0), Vector2(-22.0, -24.0), Vector2(-16.0, -36.0), Vector2(-14.0, -46.0),
]

## The footbridge crosses the river here, a little upstream of the pond.
const BRIDGE_AT := Vector2(20.8, -1.6)
## An open spot outside the night town, in its metres: where the meteor lies if
## there is no room for it to fall straight down (meteor.gd).
const METEOR_CRASH_AT := Vector2(-14.0, -15.0)
## Her house (house.gd), north-west of the plaza.
const HOME_AT := Vector2(-11.0, -14.5)
## The playground (park.gd), west of the plaza, and how far round it is kept clear.
const PARK_AT := Vector2(-19.0, -2.0)
const PARK_SIZE := 8.5
## A campfire by the pond, for cooking the catch straight away.
const DAY_CAMPFIRE_AT := Vector2(8.3, 8.6)

## Where things are in the NIGHT town, on the far side of the planet, in metres
## from the middle of its plaza. Use night() for these. x is the same world
## direction as in the day town; y is positive toward its railway station.
const NIGHT_PLAZA_RADIUS := 4.2
const NIGHT_KIOSK_AT := Vector2(0.0, -7.5)
const CAMPFIRE_AT := Vector2(0.0, 0.0)
## How far around each plaza is kept free of wild trees.
const DAY_TOWN_SIZE := 26.0
const NIGHT_TOWN_SIZE := 20.0

## Each town's railway station is here in that town's own metres. That puts the
## two stations exactly opposite each other on the planet, and the track is the
## circle that runs through both (east-west past each station).
const STATION_AT := Vector2(0.0, 14.0)

## The second railway runs on a high bridge at right angles to this arrow. The
## line keeps well clear of both towns, and crosses the first one twice.
const HIGH_LINE_AXIS := Vector3(0.21131, 0.86603, -0.45315)

## Which way the sun is. It never moves, so one side of the planet is always
## day and the far side is always night.
const SUN_DIR := Vector3(0.4, 0.67, 0.62)

## The sky's colours here: straight ahead and straight up, by day, at the
## sunset line and at night, and the clouds. space.gd hands them to the sky.
## By day it is pale, nearly white, so the cream clouds show against it.
var sky := {
	"day_horizon": Color("fdfbee"), "day_zenith": Color("faf5de"),
	"dusk_horizon": Color("f29a62"), "dusk_zenith": Color("7c4a5c"),
	"night_horizon": Color("4a2f3d"), "night_zenith": Color("21161f"),
	"cloud_day": Pal.LEMON, "cloud_day_under": Pal.CREAM[1],
	"cloud_dusk": Color("fac299"), "cloud_night": Color("5c4257"),
	"sun_color": Pal.WHITE[0], "star_color": Pal.LEMON,
	"space_edge": Color("6b80bd"),
}
## How everything is tinted by day, at the sunset line and at night.
var day_tint := Vector3(1.0, 1.0, 1.0)
var dusk_tint := Vector3(1.0, 0.84, 0.72)
var night_tint := Vector3(0.46, 0.42, 0.6)
## The most daylight there is anywhere on this planet: 1 is full day, 0.5 an
## everlasting sunset.
var most_day := 1.0
## Above 0 means that it is always this time of day, wherever she walks: 0.5
## is an everlasting twilight. The sun then hangs low in the sky all the time.
var always := -1.0
## How high the sun then stands above the edge of the world.
var sun_slope := deg_to_rad(24.0)
## True for petals that float by on the wind.
var petals := false
## The colour of the specks drifting in the air.
var mote_color := Pal.WHITE[0]
## What the planet is called on the arrow that points to it from space.
var title := "Kotiplaneetta"
## The same as in "Löysit Sieniplaneetan!". Empty for names that end in -ta: those just get an n.
var title_found := ""
## False where the jetpack does nothing at all.
var jetpack_works := true
## What is said when the rocket has to fly a long way to a landing place.
var no_landing_here := "Etsitään hyvä laskeutumispaikka…"

## Where her house is on this planet, and what its front is turned toward, in
## metres from the plaza.
var house_at := HOME_AT
var house_faces := Vector2.ZERO

## Everything the planets share (space.gd). Set before this is added to it.
var space
var sun_dir := SUN_DIR.normalized()
## 1 on the sunny side, 0.5 at the sunset line, 0 on the night side (where she is now).
var day := 1.0

var planet: Planet
var player: Player
var rig: CameraRig
var house: House
var pond: Pond
var fishing: Fishing
var shops := {}

## The story of this planet (planet_quest.gd), its wild animals and its hidden
## things, if it has them.
var quest: Node3D
var wildlife: Node3D
var secrets: Node3D

var _trees: Array[Vector3] = []
## Every tree, bush and stone, so that animals and hidden things do not stand in them.
var _things: Array[Vector3] = []


func _ready() -> void:
	_build_planet()
	_build_house()
	_build_village()
	_build_nature()
	for shop in shops.values():
		shop.keeper.look_target = player
	player.planet = planet
	fishing.planet = planet
	player.place(village(SPAWN), village(GOODS_AT))
	_build_parts()
	_add_life()


## Animals in the meadows, by the water and in the woods, and the hidden things.
func _add_life() -> void:
	var life := Wildlife.new()
	for at in [Vector2(-8.0, 21.5), Vector2(25.0, 8.0), Vector2(-24.0, -14.0), Vector2(8.0, -24.0), Vector2(-46.0, 30.0)]:
		life.add_herd("rabbit", 3, [0, 1, 2], village(at), 4.0)
	life.add_herd("fox", 2, [0], village(Vector2(-27.0, 33.5)), 5.0)
	life.add_herd("fox", 2, [0], village(Vector2(48.0, 10.0)), 6.0)
	life.add_herd("fox", 2, [0], night(Vector2(-25.0, 14.0)), 5.0)
	life.add_herd("doe", 3, [0, 1], village(Vector2(-18.0, -48.0)), 6.0)
	life.add_herd("doe", 3, [1, 0], village(Vector2(6.0, 54.0)), 6.0)
	for at in [Vector2(12.0, -20.0), Vector2(-28.0, 8.0), Vector2(34.0, 40.0)]:
		life.add_herd("hedgehog", 2, [0], village(at), 4.0)
	life.add_herd("hedgehog", 3, [0], night(Vector2(17.0, 24.0)), 5.0)
	life.add_herd("frog", 3, [0, 1], village(Vector2(9.2, 1.6)), 2.0)
	life.add_herd("frog", 3, [1, 0], village(Vector2(-2.0, -33.0)), 2.5)
	life.add_herd("frog", 3, [0, 2], village(Vector2(16.0, 25.5)), 2.5)
	life.add_herd("duck", 3, [0, 1], village(POND_AT), 3.0)
	life.add_herd("duck", 4, [1, 0, 0], village(DAY_WATERS[0][0]), 5.0)
	life.add_herd("duck", 3, [0, 1], village(DAY_WATERS[3][0]), 3.5)
	life.add_herd("bird", 4, [0, 1, 2], village(Vector2(2.0, 4.0)), 6.0)
	life.add_herd("bird", 4, [2, 0, 1], village(Vector2(-16.0, 14.0)), 6.0)
	life.add_herd("bird", 4, [1, 2, 0], village(Vector2(-3.0, -20.0)), 6.0)
	life.add_herd("butterfly", 8, [0, 1, 2, 3], village(Vector2(-4.0, 2.0)), 12.0)
	life.add_herd("butterfly", 12, [0, 1, 2, 3])
	life.add_herd("ladybug", 6, [0, 1])
	wildlife = add_part(life, "Wildlife")
	var hidden := Secrets.new()
	hidden.number = 1
	hidden.hide_thing("gnome", village(Vector2(-17.5, -19.5)))
	hidden.hide_thing("bottle", village(Vector2(29.8, 55.0)))
	hidden.hide_thing("chest", night(Vector2(24.0, -22.0)))
	hidden.hide_thing("music_box", village(Vector2(-27.0, 40.5)))
	hidden.hide_thing("mouse")
	secrets = add_part(hidden, "Secrets")


## Where the rocket stands when it has never been flown anywhere.
func rocket_home() -> Vector3:
	return village(ROCKET_AT)


## False where the rocket must not land although the ground is open.
func may_land(_dir: Vector3) -> bool:
	return true


## Where to look for a landing place when the rocket is above `dir`: right
## there, except on a planet that is mostly water.
func nearest_land(dir: Vector3) -> Vector3:
	return dir


## False where she must not fly yet, and what is said if she tries with the jetpack.
func may_fly() -> bool:
	return true


func why_no_flying() -> String:
	return ""


## If something big is in the rocket's way at `at`, how far to move the rocket
## so that it is beside it. Otherwise zero.
func push_out(_at: Vector3) -> Vector3:
	return Vector3.ZERO


## What is said when the game starts here.
func hello() -> String:
	return "Tervetuloa! Mennään katsomaan vanhaa rakettia." if is_new_game() else "Tervetuloa takaisin!"


## True until she has looked at the old rocket for the first time.
func is_new_game() -> bool:
	return int(Game.extra.get("story", 0)) == 0 and Game.best_rod() == "" and not Game.extra.get("rocket_fixed", false)


## The first picture of a new game: she stands on the path with the old rocket
## ahead, all of it in sight between the message and the ground.
func show_rocket() -> void:
	player.place(village(FIRST_AT), village(ROCKET_AT))
	var up := Planet.up(player.global_position)
	rig.pitch = deg_to_rad(-5.0)
	rig.global_basis = rig.global_basis.rotated(up, deg_to_rad(13.0)).orthonormalized()


# ------------------------------------------------------------ for parts to use

## Turns a day-town position (metres east and south of its plaza) into a place on the planet.
func village(at: Vector2) -> Vector3:
	return planet.plaza_to_dir(at)


## Turns a night-town position (metres from its plaza) into a place on the planet.
func night(at: Vector2) -> Vector3:
	return planet.offset_dir(-planet.plaza_dir, planet.plaza_east, -planet.plaza_south, at)


## Stands something on the ground at `dir`, with its front (-Z) turned toward
## the place `toward`, and adds it to the world.
func stand(node: Node3D, dir: Vector3, toward: Vector3) -> void:
	node.transform = Transform3D(planet.upright_basis(dir, toward), planet.ground_point(dir))
	if node.get_script() == null:
		Build.bake(node, true)
	add_child(node)


## Stands something on the ground at `dir`, turned by `turn` radians and resized.
func scatter(node: Node3D, dir: Vector3, turn: float, size := 1.0) -> void:
	var frame := planet.upright_basis(dir, planet.plaza_dir).rotated(dir, turn).scaled(Vector3.ONE * size)
	node.transform = Transform3D(frame, planet.ground_point(dir))
	if node.get_script() == null:
		Build.bake(node, true)
	add_child(node)


## Puts a cat with a name at `dir`. It sits there and watches her, and tells her
## `lines` when she talks to it.
func add_cat(cat_name: String, dir: Vector3, coat: Dictionary, lines: Array) -> StoryCat:
	var cat := StoryCat.new()
	cat.cat_name = cat_name
	cat.coat = coat
	cat.player = player
	cat.talk = func() -> void:
		var hud := get_tree().root.find_child("Hud", true, false)
		if hud != null:
			hud.say(cat_name, lines)
	stand(cat, dir, planet.plaza_dir)
	return cat


## Adds the planet's story, animals or hidden things: anything with a `world`.
## She goes to another planet (space.gd): what the story has under way ends here.
func left() -> void:
	if quest != null and quest.has_method("left"):
		quest.left()


func add_part(part: Node3D, part_name: String) -> Node3D:
	part.set("world", self)
	part.name = part_name
	add_child(part)
	return part


## True if an animal may walk at `dir`.
func may_walk(dir: Vector3) -> bool:
	if planet.bank_distance(dir) < 0.5 or planet.track_distance(dir) < 2.6:
		return false
	if planet.arc(dir, village(house_at)) < House.SIZE:
		return false
	if planet.high_distance(dir) < 1.8:
		return false  # the legs of the high bridge stand there
	for shop in shops.values():
		if planet.arc(dir, shop.position.normalized()) < 2.3:
			return false
	for thing in _things:
		if dir.dot(thing) > 0.99965:  # about a metre
			return false
	return true


## True if a big thing (tree, bush, rock) may stand at `dir`: not in a town,
## not on a path, not in or beside water, not on the track or at a station.
func is_free(dir: Vector3, from_day_plaza: float, from_path: float) -> bool:
	if planet.arc(dir, planet.plaza_dir) < from_day_plaza:
		return false
	if planet.arc(dir, -planet.plaza_dir) < NIGHT_TOWN_SIZE:
		return false
	if planet.bank_distance(dir) < 1.2:
		return false
	if planet.track_distance(dir) < 3.4 or planet.high_distance(dir) < 3.3:
		return false
	for which in 2:
		# Nothing in front of the stations of the high line.
		var station := planet.high_start * (1.0 - 2.0 * which)
		if planet.arc(dir, station) < 7.5 or planet.arc(dir, BridgeTrain.stairs_foot(planet.high_axis, planet.high_start, which)) < 4.5:
			return false
	for entry in FOOTBRIDGES:
		if planet.arc(dir, _footbridge_frame(entry).origin.normalized()) < 5.0:
			return false
	if planet.arc(dir, village(STATION_AT)) < 8.0 or planet.arc(dir, night(STATION_AT)) < 8.0:
		return false
	if planet.arc(dir, village(PARK_AT)) < PARK_SIZE:
		return false
	if planet.arc(dir, village(HOME_AT)) < House.SIZE + 1.5:
		return false
	if planet.arc(dir, night(METEOR_CRASH_AT)) < 5.0:
		return false
	if planet.arc(dir, village(DAY_CAMPFIRE_AT)) < 3.0 or planet.arc(dir, village(BRIDGE_AT)) < 5.0:
		return false
	return planet.path_distance(dir) > from_path


## True if a small plant (flower, grass tuft) may grow at `dir`.
func is_plantable(dir: Vector3, from_path: float) -> bool:
	if planet.bank_distance(dir) < 0.4:
		return false
	if planet.track_distance(dir) < 1.5:
		return false
	return planet.path_distance(dir) > from_path


# ------------------------------------------------------------ building

func _build_planet() -> void:
	planet = Planet.new()
	planet.name = "Planet"
	# Smooth ground under both towns; the night town is exactly opposite the day town.
	planet.flat_spots = [[planet.plaza_dir, DAY_TOWN_SIZE], [-planet.plaza_dir, NIGHT_TOWN_SIZE]]
	planet.pond_dir = planet.plaza_to_dir(POND_AT)
	var pools := [[planet.plaza_to_dir(SMALL_POOL_AT), 3.4, 1.3, "pond"]]
	for water in DAY_WATERS:
		pools.append([planet.plaza_to_dir(water[0]), water[1], water[2], water[3]])
	for water in NIGHT_WATERS:
		pools.append([night(water[0]), water[1], water[2], water[3]])
	planet.extra_pools = pools
	var night_course: Array[Vector3] = []
	for at in NIGHT_RIVER:
		night_course.append(night(at))
	planet.more_rivers = [[night_course, "night"]]
	for river in [NORTH_RIVER, SOUTH_RIVER, LAKE_RIVER]:
		var flow: Array[Vector3] = []
		for at in river:
			flow.append(planet.plaza_to_dir(at))
		planet.more_rivers.append([flow, "river"])
	var course: Array[Vector3] = []
	for at in RIVER_COURSE:
		course.append(planet.plaza_to_dir(at))
	planet.river_course = course
	# The track: the circle through both stations, running east-west past each.
	planet.track_start = planet.plaza_to_dir(STATION_AT)
	planet.track_axis = planet.track_start.cross(planet.plaza_east).normalized()
	# The high line, with one station at its place nearest to the day town and one opposite.
	planet.high_axis = HIGH_LINE_AXIS.normalized()
	planet.high_start = (planet.plaza_dir - planet.high_axis * planet.plaza_dir.dot(planet.high_axis)).normalized()
	add_child(planet)

	# Sandy paths from each plaza to the things around it.
	var hub := Vector2.ZERO
	var day_paths := [
		KIOSK_AT - KIOSK_AT.normalized() * 2.2,
		GOODS_AT - GOODS_AT.normalized() * 2.2,
		CLOTHES_AT - CLOTHES_AT.normalized() * 2.2,
		POND_AT - POND_AT.normalized() * (planet.pond_radius + 0.4),
		ROCKET_AT - ROCKET_AT.normalized() * 2.6,
		STATION_AT - STATION_AT.normalized() * 2.2,
		PARK_AT - PARK_AT.normalized() * 6.0,
		HOME_AT - HOME_AT.normalized() * 5.0,
	]
	var night_paths := [
		NIGHT_KIOSK_AT - NIGHT_KIOSK_AT.normalized() * 2.2,
		STATION_AT - STATION_AT.normalized() * 2.2,
	]
	var pieces := []
	for end in day_paths:
		pieces.append([village(hub), village(end)])
	for end in night_paths:
		pieces.append([night(hub), night(end)])
	# From both old stations to the stairs of the new ones. The one by day goes over a footbridge.
	var over := _footbridge_frame(FOOTBRIDGES[4])
	var side := over.basis.z if over.basis.z.dot(planet.plaza_dir) > 0.0 else -over.basis.z
	var up := over.origin.normalized()
	pieces.append([village(STATION_AT + Vector2(-0.6, 2.6)), (up + side * 3.9 / Planet.RADIUS).normalized()])
	pieces.append([(up - side * 3.9 / Planet.RADIUS).normalized(), BridgeTrain.stairs_foot(planet.high_axis, planet.high_start, 0)])
	pieces.append([night(STATION_AT + Vector2(0.6, 2.6)), BridgeTrain.stairs_foot(planet.high_axis, planet.high_start, 1)])
	planet.set_paths(pieces, [[village(hub), PLAZA_RADIUS], [night(hub), NIGHT_PLAZA_RADIUS]])


## Where one of FOOTBRIDGES stands: in the middle of the river, its Z axis across it.
func _footbridge_frame(entry: Array) -> Transform3D:
	var river: Array = {"north": NORTH_RIVER, "south": SOUTH_RIVER, "lake": LAKE_RIVER}[entry[0]]
	var a := village(river[entry[1]])
	var b := village(river[entry[1] + 1])
	var dir := a.slerp(b, entry[2]).normalized()
	var across := a.cross(b).normalized()
	return Transform3D(planet.upright_basis(dir, (dir + across * 0.1).normalized()), dir * Planet.RADIUS)


func _build_house() -> void:
	house = House.new()
	house.name = "House"
	house.space = space
	house.planet_radius = planet.ground_radius
	stand(house, village(house_at), village(house_faces))


func _build_village() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7

	for entry in [["kiosk", KIOSK_AT], ["goods", GOODS_AT], ["clothes", CLOTHES_AT]]:
		var shop := Shop.new()
		shop.kind = entry[0]
		stand(shop, village(entry[1]), planet.plaza_dir)
		shops[entry[0]] = shop

	pond = Pond.new()
	pond.planet = planet
	add_child(pond)

	stand(Decor.planter(rng), planet.plaza_dir, village(Vector2(0.0, -5.0)))
	for k in 6:
		_things.append(village(Vector2.from_angle(k * TAU / 6.0) * 0.5))  # animals go round the planter

	# The footbridge lies square across the river. It sits at the height of the
	# smooth ground, not down on the river bed.
	var flow: Vector2 = RIVER_COURSE[3] - RIVER_COURSE[2]
	var across := Vector2(-flow.y, flow.x).normalized()
	var bridge_dir := village(BRIDGE_AT)
	var bridge := Decor.bridge(7.0)
	bridge.transform = Transform3D(planet.upright_basis(bridge_dir, village(BRIDGE_AT + across * 6.0)),
			bridge_dir * Planet.RADIUS)
	Build.bake(bridge, true)
	add_child(bridge)
	for entry in FOOTBRIDGES:
		var other := Decor.bridge(7.0)
		other.transform = _footbridge_frame(entry)
		Build.bake(other, true)
		add_child(other)

	stand(Campfire.new(), village(DAY_CAMPFIRE_AT), pond.dir)

	# Lanterns beside the paths, each turned toward the plaza.
	for at in [Vector2(-3.4, -6.7), Vector2(3.4, -6.7), Vector2(7.4, 5.4), Vector2(-5.2, 5.2)]:
		stand(Decor.lantern(), village(at), planet.plaza_dir)


func _build_nature() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261128

	# Trees placed by hand around the day town, so the shops sit in a clearing.
	var by_hand := [
		Vector2(-10.5, -8.5), Vector2(-4.5, -12.0), Vector2(4.5, -12.5), Vector2(10.5, -9.0),
		Vector2(0.0, -14.5), Vector2(-14.5, -3.0), Vector2(13.0, -3.5), Vector2(-8.0, 9.5),
		Vector2(7.0, 10.0), Vector2(-17.0, -9.0), Vector2(17.0, -10.0), Vector2(-7.0, 19.0),
		Vector2(-19.0, 12.5), Vector2(8.0, 19.5), Vector2(-11.0, -15.0), Vector2(9.0, -16.0),
		Vector2(-22.0, 2.0),
	]
	for at in by_hand:
		var dir := village(at)
		if not is_free(dir, 0.0, 1.5):
			continue
		_trees.append(dir)
		_things.append(dir)
		var tree := Decor.pine(rng) if rng.randf() < 0.4 else Decor.tree(rng)
		scatter(tree, dir, rng.randf() * TAU)

	# The rest of the planet is wild: more trees, bushes, rocks and mushrooms.
	_sprinkle(46, rng, func() -> Node3D: return Decor.tree(rng), DAY_TOWN_SIZE + 1.0, 4.5, true)
	_sprinkle(46, rng, func() -> Node3D: return Decor.pine(rng), DAY_TOWN_SIZE + 1.0, 4.0, true)
	_sprinkle(60, rng, func() -> Node3D: return Decor.bush(rng), 16.0, 2.0, false)
	_sprinkle(45, rng, func() -> Node3D: return Decor.rock(rng), 14.0, 2.0, false)
	_sprinkle(50, rng, func() -> Node3D: return Decor.mushroom(), 18.0, 1.5, false)

	# Little tufts of grass everywhere, and flowers: thinly all over, thickly near the day town.
	_tufts(_spots(3400, rng, 0.0, 1.2))

	var stem := CylinderMesh.new()
	stem.top_radius = 0.015
	stem.bottom_radius = 0.015
	stem.height = 0.26
	stem.radial_segments = 4
	stem.rings = 1
	var head := SphereMesh.new()
	head.radius = 0.075
	head.height = 0.1
	head.radial_segments = 7
	head.rings = 4
	var petals := [Mat.pair(Pal.RED), Mat.pair(Pal.WHITE), Mat.pair(Pal.ROSE)]
	for i in 3:
		var spots := _spots(260, rng, 0.0, 1.6)
		spots.append_array(_spots(110, rng, 34.0, 1.6))
		_carpet(stem, Mat.pair(Pal.LEAF), spots, 0.13)
		_carpet(head, petals[i], spots, 0.28)


## Places `count` things made by `make` at random spots, at least `from_day_plaza`
## metres from the day plaza and `spacing` metres from each other.
func _sprinkle(count: int, rng: RandomNumberGenerator, make: Callable, from_day_plaza: float,
		spacing: float, is_tree: bool) -> void:
	var placed: Array[Vector3] = []
	var tries := 0
	while placed.size() < count and tries < count * 40:
		tries += 1
		var dir := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		if not is_free(dir, from_day_plaza, 2.0):
			continue
		var crowded := false
		for other in placed:
			if planet.arc(dir, other) < spacing:
				crowded = true
				break
		for trunk in _trees:
			if planet.arc(dir, trunk) < 1.6:
				crowded = true
				break
		if crowded:
			continue
		placed.append(dir)
		_things.append(dir)
		if is_tree:
			_trees.append(dir)
		scatter(make.call(), dir, rng.randf() * TAU, rng.randf_range(0.85, 1.2))


## Picks random spots for small plants as [direction, size, turn] entries.
## `near_plaza` 0 means anywhere on the planet; otherwise within that many metres of the day plaza.
func _spots(count: int, rng: RandomNumberGenerator, near_plaza: float, from_path: float) -> Array:
	var spots := []
	var tries := 0
	while spots.size() < count and tries < count * 30:
		tries += 1
		var dir: Vector3
		if near_plaza > 0.0:
			var bearing := rng.randf() * TAU
			dir = village(Vector2(cos(bearing), sin(bearing)) * sqrt(rng.randf()) * near_plaza)
		else:
			dir = Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		if not is_plantable(dir, from_path):
			continue
		spots.append([dir, rng.randf_range(0.8, 1.35), rng.randf() * TAU])
	return spots


## Draws one small shape at every spot in a single batch, lifted `lift` metres off the ground.
func _carpet(mesh: Mesh, mat: Material, spots: Array, lift: float) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = spots.size()
	for i in spots.size():
		var dir: Vector3 = spots[i][0]
		var size: float = spots[i][1]
		var turn: float = spots[i][2]
		var frame := planet.upright_basis(dir, planet.plaza_dir).rotated(dir, turn).scaled(Vector3.ONE * size)
		batch.set_instance_transform(i, Transform3D(frame, planet.ground_point(dir) + dir * lift * size))
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = batch
	instance.material_override = mat
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


## A tuft of grass at every spot: three thin blades leaning apart, all drawn in one batch.
func _tufts(spots: Array) -> void:
	_tufts_in(spots, Mat.cel(Pal.GRASS[1], Pal.LEAF[1]))


func _tufts_in(spots: Array, mat: Material) -> void:
	var blade := CylinderMesh.new()
	blade.top_radius = 0.0
	blade.bottom_radius = 0.034
	blade.height = 0.24
	blade.radial_segments = 4
	blade.rings = 1
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = blade
	batch.instance_count = spots.size() * 3
	for i in spots.size():
		var dir: Vector3 = spots[i][0]
		var size: float = spots[i][1]
		var turn: float = spots[i][2]
		var frame := planet.upright_basis(dir, planet.plaza_dir).rotated(dir, turn).scaled(Vector3.ONE * size)
		var clump := Transform3D(frame, planet.ground_point(dir))
		for b in 3:
			var lean := Basis.from_euler(Vector3(0.4, b * TAU / 3.0, 0.0))
			batch.set_instance_transform(i * 3 + b, clump * Transform3D(lean, lean * Vector3(0.0, 0.11, 0.0)))
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = batch
	instance.material_override = mat
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


## Loads the extra parts listed in PARTS.
func _build_parts() -> void:
	for path in PARTS:
		if not ResourceLoader.exists(path):
			continue
		var part: Node3D = load(path).new()
		part.set("world", self)
		part.name = String(path).get_file().get_basename().to_pascal_case()
		add_child(part)
