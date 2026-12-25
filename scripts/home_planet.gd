extends "res://scripts/world.gd"
## The first planet, where she lives: a village of cats in the middle of the day
## side, and round it her home, the playground, the park, three forests, a
## meadow, the lake, the farm and the windmill hill. The night town lies right on
## the other side. This script says where everything is and shapes the ground,
## the waters and the roads; what stands in each place is in the scripts in PARTS.
##
## Places are in metres from the middle of the village square: x is east (+) or
## west (-), y is south (+) or north (-). village() turns them into places on the
## planet. Far from the village the ground curves away, so to put many things
## round one spot, measure from that spot with around(SPOT, metres).
##
##                         forest pond
##           magic             |          (north is the sunset line)
##           forest \\ stream   spruce forest
##       west          \\                  duck pond
##       pond    HOME     .   .   .    PARK  |    birch grove
##           PLAYGROUND  . village .         river
##                       .  square .  -road- | --  WINDMILL HILL
##         ====== first railway === station ===pond========
##                      MEADOW                |
##          high line //      \\_____       LAKE    CAMP
##               FARM  // farm pond ---stream--/

const VillagePart := preload("res://scripts/village.gd")
const Wild := preload("res://scripts/wild.gd")
const Horizon := preload("res://scripts/horizon.gd")
const Farm := preload("res://scripts/farm.gd")  # (maatila) its roads

## Extra parts of this planet, in the order they are built (after the village and
## before the wild plants, which grow only where there is room left: see is_plantable()).
## A script that does not exist yet is simply skipped.
const PARTS := [
	"res://scripts/night_town.gd",
	"res://scripts/train.gd",
	"res://scripts/bridge_train.gd",
	"res://scripts/woods.gd",
	"res://scripts/playground.gd",
	"res://scripts/town_park.gd",
	"res://scripts/meadow.gd",
	"res://scripts/lake_side.gd",
	"res://scripts/farm.gd",
	"res://scripts/mill_hill.gd",
	"res://scripts/wander_cats.gd",
	"res://scripts/mushrooms.gd",
	"res://scripts/lily_pads.gd",
	"res://scripts/meteor.gd",
	"res://scripts/picnic.gd",
	"res://scripts/games.gd",
	"res://scripts/treasure.gd",
	"res://scripts/order_board.gd",      # (kalastus) what the cats would like to eat
	"res://scripts/fishing_contest.gd",  # (kalastus) at the lake
	"res://scripts/quests.gd",
	"res://scripts/piilo_post.gd",       # Nöpö waits for a box from Piilo (after quests.gd, whose Nöpö it is)
]

## How far this ground is from the planet's middle.
const GROUND := 60.0
## Where the sun stands: high over the village and the lake. It is dusk in the
## north-west, in the magic forest, and night on the other side.
const HOME_SUN := Vector3(0.30, 0.83, 0.47)

# ---- the village

## She starts a little to one side of the square, looking at the goods shop.
const SPAWN := Vector2(2.6, 5.6)
## A new game starts here instead: on the path to the old rocket, which stands in
## full view a little to the right of her (see show_rocket()).
const FIRST_AT := Vector2(-9.0, 7.7)
const PLAZA_RADIUS := 7.0
## The middles of the shops. Their fronts are turned to the square, about 3 metres nearer to it.
const GOODS_AT := Vector2(0.0, -15.5)
const KIOSK_AT := Vector2(-11.9, -10.0)
const CLOTHES_AT := Vector2(11.9, -10.0)
const FISHING_SHOP_AT := Vector2(15.4, 1.3)
const FURNITURE_SHOP_AT := Vector2(-15.4, 1.3)
const ROCKET_AT := Vector2(-14.5, 12.5)
## How far around the square there are no wild trees.
const DAY_TOWN_SIZE := 25.0

# ---- round the village

## The fishing pond, and a campfire by it for cooking the catch straight away.
const POND_AT := Vector2(25.0, 9.0)
const DAY_CAMPFIRE_AT := Vector2(17.6, 13.6)
## Her house (house.gd), north-west of the square.
const HOME_AT := Vector2(-26.0, -22.0)
const PLAYGROUND_AT := Vector2(-34.5, -1.0)
const PARK_AT := Vector2(27.0, -32.0)
const SPRUCES_AT := Vector2(-3.0, -50.0)
const BIRCHES_AT := Vector2(57.0, -27.0)
const MAGIC_AT := Vector2(-47.0, -44.0)
const MEADOW_AT := Vector2(-6.0, 38.0)
const FARM_AT := Vector2(-41.0, 53.0)
const LAKE_AT := Vector2(30.0, 46.0)
const LAKE_SIZE := 13.0
## The sandy beach on the shore of the lake that is nearest to the village.
const BEACH_AT := Vector2(18.5, 38.5)
const CAMP_AT := Vector2(51.0, 41.0)
const MILL_AT := Vector2(57.0, -1.0)
## The field for ball games, between the fishing pond and the windmill.
const FIELD_AT := Vector2(41.0, 5.0)
## Where a ship lies in the grass, west of the playground: the captain with the treasure maps lives there.
const SHIP_AT := Vector2(-52.0, -4.0)
## A little island in the lake.
const ISLET_AT := Vector2(33.0, 49.0)
const ISLET_SIZE := 2.6

## Every place with a name: [its middle, how far round it is its own]. Nothing
## wild grows there: the script of that place plants what it wants. Also used by
## the developer flags (--at=farm, --at=farm:3,-4).
const AREAS := {
	"village": [Vector2.ZERO, DAY_TOWN_SIZE],
	"home": [HOME_AT, 9.5],
	"playground": [PLAYGROUND_AT, 11.5],
	"park": [PARK_AT, 14.0],
	"spruces": [SPRUCES_AT, 15.5],
	"birches": [BIRCHES_AT, 12.5],
	"magic": [MAGIC_AT, 13.5],
	"meadow": [MEADOW_AT, 13.0],
	"farm": [FARM_AT, 14.0],
	"lake": [LAKE_AT, 15.5],
	"camp": [CAMP_AT, 7.5],
	"mill": [MILL_AT, 9.5],
	"field": [FIELD_AT, 8.0],
	"ship": [SHIP_AT, 6.5],
	"pond": [POND_AT, 8.5],
}

# ---- the waters

## The ponds and lakes besides the fishing pond: [where, radius, depth, kind].
## The kind decides which fish live there (see fishes.gd).
const DAY_WATERS := [
	[LAKE_AT, LAKE_SIZE, 2.7, "lake"],
	[Vector2(37.0, -37.0), 5.0, 1.4, "pond"],
	[Vector2(-28.5, 55.0), 4.2, 1.3, "pond"],
	[Vector2(4.0, -69.0), 5.5, 1.7, "forest"],
	[Vector2(-58.0, -17.0), 4.8, 1.5, "magic"],
]
## The rivers, each a chain of places. The first comes from the duck pond in the
## park, runs through the fishing pond and into the lake.
const MAIN_RIVER := [
	Vector2(37.0, -37.0), Vector2(38.5, -25.0), Vector2(35.5, -13.0), Vector2(30.5, -1.5), POND_AT,
	Vector2(29.0, 21.0), Vector2(30.0, 33.0), LAKE_AT,
]
## From the lake past the meadow to the farm.
const SOUTH_RIVER := [LAKE_AT, Vector2(18.0, 55.5), Vector2(3.0, 59.0), Vector2(-14.0, 58.5), Vector2(-28.5, 55.0)]
## From the forest pond, between the spruces and the magic forest, to the west pond.
const NORTH_RIVER := [
	Vector2(4.0, -69.0), Vector2(-12.0, -64.5), Vector2(-24.0, -51.0), Vector2(-32.0, -38.0), Vector2(-44.0, -27.5), Vector2(-58.0, -17.0),
]

# ---- the roads

## How wide (from the middle to the edge) and through which places. The corners are
## rounded. Where one crosses a river there is a bridge.
const ROADS := [
	# From the square to the shops, the station and the rocket.
	[1.15, [Vector2.ZERO, Vector2(0.0, -11.5)]],
	[1.15, [Vector2.ZERO, Vector2(8.6, -7.2)]],
	[1.15, [Vector2.ZERO, Vector2(-8.6, -7.2)]],
	[1.15, [Vector2.ZERO, Vector2(11.0, 0.95)]],
	[1.15, [Vector2.ZERO, Vector2(-11.0, 0.95)]],
	[1.25, [Vector2.ZERO, Vector2(0.0, 17.4)]],
	[1.0, [Vector2(-4.0, 3.4), Vector2(-12.2, 10.5)]],
	# To her home, and on to the magic forest.
	[0.95, [Vector2(-3.0, -5.0), Vector2(-5.8, -11.8), Vector2(-10.0, -16.6), Vector2(-16.0, -18.3), Vector2(-22.4, -18.9)]],
	[0.75, [Vector2(-21.0, -19.0), Vector2(-21.5, -27.0), Vector2(-29.0, -34.0), Vector2(-37.0, -36.5), Vector2(-42.0, -40.0)]],
	# To the playground.
	[0.95, [Vector2(-5.0, -3.0), Vector2(-11.5, -4.4), Vector2(-17.5, -5.2), Vector2(-24.2, -2.6)]],
	# To the park, and on to the birches.
	[0.95, [Vector2(3.0, -5.0), Vector2(5.8, -11.8), Vector2(9.5, -17.5), Vector2(15.5, -21.5), Vector2(20.0, -23.6)]],
	[0.8, [Vector2(20.0, -23.6), Vector2(29.0, -21.5), Vector2(37.5, -20.0), Vector2(46.0, -23.0), Vector2(51.5, -25.0)]],
	# Into the spruce forest.
	[0.75, [Vector2(9.5, -17.5), Vector2(8.0, -25.5), Vector2(3.0, -32.0), Vector2(-1.0, -39.0)]],
	# To the pond, along the river to the beach.
	[0.95, [Vector2(5.0, 3.4), Vector2(9.0, 6.0), Vector2(14.0, 8.4), Vector2(18.8, 9.0)]],
	[0.75, [Vector2(16.6, 9.0), Vector2(20.4, 15.4), Vector2(20.6, 23.0), Vector2(18.0, 30.0), Vector2(16.4, 35.6)]],
	# To the windmill.
	[0.85, [Vector2(5.4, -2.6), Vector2(12.0, -4.6), Vector2(19.0, -5.4), Vector2(27.0, -4.4), Vector2(35.0, -5.6), Vector2(43.0, -4.4), Vector2(49.0, -2.4)]],
	# From it to the field.
	[0.75, [Vector2(39.6, -5.0), Vector2(40.6, -3.8), Vector2(40.9, -2.2)]],
	# From the playground to the ship.
	[0.75, [Vector2(-45.0, -2.2), Vector2(-47.0, -2.8), Vector2(-49.2, -3.2)]],
	# From the station over the rails to the meadow, the beach and the farm.
	[0.95, [Vector2(0.0, 23.0), Vector2(-1.5, 26.0), Vector2(-3.5, 28.5)]],
	[0.95, [Vector2(0.0, 23.0), Vector2(4.0, 28.0), Vector2(10.0, 32.6), Vector2(16.4, 35.6)]],
	[0.95, [Vector2(0.0, 23.0), Vector2(-6.0, 25.0), Vector2(-15.0, 26.0), Vector2(-22.5, 31.0), Vector2(-26.0, 36.0)]],
	# From the playground to the farm, and round the lake to the camp.
	[0.75, [Vector2(-27.5, 7.0), Vector2(-28.5, 14.0), Vector2(-27.0, 23.0), Vector2(-22.5, 31.0)]],
	[0.75, [Vector2(20.6, 23.0), Vector2(29.5, 26.6), Vector2(39.0, 30.0), Vector2(46.0, 36.0)]],
]
## (metsat) The trails inside the three woods, in metres from the middle of each: [half its width, the middle, through which places].
const WOOD_TRAILS := [
	# through the spruces to the forest pond, and aside to the den of the bear cub
	[0.62, SPRUCES_AT, [Vector2(2.2, 10.9), Vector2(0.2, 5.6), Vector2(1.7, -0.4), Vector2(2.9, -7.0), Vector2(3.0, -13.2)]],
	[0.5, SPRUCES_AT, [Vector2(0.2, 5.6), Vector2(-4.6, 6.2), Vector2(-9.2, 4.4)]],
	# round the glade of the birches, and to the hollow birch
	[0.6, BIRCHES_AT, [Vector2(-5.8, 0.9), Vector2(-1.4, 0.4), Vector2(2.8, -2.0), Vector2(5.4, -5.2)]],
	[0.5, BIRCHES_AT, [Vector2(-1.4, 0.4), Vector2(-0.6, 5.2)]],
	# to the ring of stones in the magic forest, and to the magic pond
	[0.6, MAGIC_AT, [Vector2(6.0, 2.2), Vector2(1.6, 0.6), Vector2(-1.6, -2.6)]],
	[0.5, MAGIC_AT, [Vector2(1.6, 0.6), Vector2(-0.6, 7.4), Vector2(-2.8, 13.6), Vector2(-3.4, 18.6)]],
]
## (puisto) The walks of the park and the mown paths of the meadow, in metres from the middle of each (east, south).
const PARK_WALKS := [
	[0.85, [Vector2(0.0, 11.0), Vector2(0.0, 6.0), Vector2(0.0, 2.6)]],
	[0.62, [Vector2(0.0, -1.0), Vector2(1.7, -4.6), Vector2(0.8, -9.0), Vector2(-3.6, -12.0), Vector2(-9.0, -12.0), Vector2(-12.4, -8.4), Vector2(-12.6, -3.6), Vector2(-9.8, -1.5),
			Vector2(-4.6, -1.0), Vector2(-1.6, 0.4)]],
	[0.62, [Vector2(-6.5, -1.2), Vector2(-6.5, -2.9)]],
	[0.55, [Vector2(-1.8, 1.8), Vector2(-3.6, 3.7), Vector2(-5.4, 3.9)]],
	[0.62, [Vector2(1.8, 1.4), Vector2(5.0, 2.5), Vector2(8.3, 2.3)]],
	[0.55, [Vector2(1.7, -4.6), Vector2(4.0, -4.4)]],
	[0.55, [Vector2(13.8, 2.3), Vector2(16.4, -0.6), Vector2(16.9, -5.0)]],
]
const MEADOW_WALKS := [
	[0.46, [Vector2(2.5, -9.6), Vector2(-2.6, -9.0), Vector2(-5.8, -5.6), Vector2(-5.0, -0.8), Vector2(-0.8, 1.6), Vector2(1.0, 5.4), Vector2(-3.4, 7.2), Vector2(-6.6, 5.2), Vector2(-5.0, -0.8)]],
]
const NIGHT_ROADS := [
	[0.9, [Vector2.ZERO, Vector2(0.0, -5.3)]],
	[0.9, [Vector2.ZERO, Vector2(0.0, 17.4)]],
	# (area yopuoli) From the square to the pool of the frogs, and to the observatory.
	[0.7, [Vector2.ZERO, Vector2(4.2, -1.3), Vector2(8.6, -3.9), Vector2(11.4, -7.6), Vector2(13.0, -10.4)]],
	[0.7, [Vector2.ZERO, Vector2(-4.4, 1.4), Vector2(-9.0, 1.7), Vector2(-13.2, 2.2)]],
	# Round the observatory: who comes out of the wild country behind it finds the way to its door.
	[0.6, [Vector2(-12.6, 2.1), Vector2(-12.2, 4.9), Vector2(-14.1, 6.8), Vector2(-16.6, 7.5), Vector2(-19.1, 6.8), Vector2(-21.0, 4.9), Vector2(-21.7, 2.4), Vector2(-21.0, -0.2), Vector2(-19.2, -2.0), Vector2(-16.6, -2.7), Vector2(-14.1, -2.0), Vector2(-12.2, -0.2), Vector2(-12.6, 2.1)]],
]

# ---- the night side, on the far side of the planet

## Where things are in the NIGHT town, in metres from the middle of its plaza. Use
## night() for these. x is the same world direction as in the day town; y is
## positive toward its railway station.
const NIGHT_PLAZA_RADIUS := 4.2
const NIGHT_KIOSK_AT := Vector2(0.0, -7.5)
const CAMPFIRE_AT := Vector2(0.0, 0.0)
const NIGHT_TOWN_SIZE := 21.0
const NIGHT_WATERS := [
	[Vector2(17.0, -15.0), 5.0, 1.6, "night"],
]
const NIGHT_RIVER := [
	Vector2(-38.0, -4.0), Vector2(-30.0, -14.0), Vector2(-22.0, -24.0), Vector2(-16.0, -36.0), Vector2(-14.0, -46.0),
]
## An open spot outside the night town: where the meteor lies if there is no room
## for it to fall straight down (meteor.gd).
const METEOR_CRASH_AT := Vector2(-15.0, -17.0)

# ---- the railways

## Each town's railway station is here in that town's own metres. That puts the
## two stations exactly opposite each other on the planet, and the track is the
## circle that runs through both (east-west past each station).
const STATION_AT := Vector2(0.0, 20.0)
## The second railway runs on a high bridge at right angles to this arrow: between
## the meadow and the farm, where its station is, past the lake and the west pond.
const HIGH_LINE_AXIS := Vector3(0.40714, 0.73822, -0.53783)

## Hides what is behind the edge of the planet: every part should tell it about its
## houses, trees and other big things (horizon.gd).
var horizon: Horizon
## Every bridge over a river, as the place in the middle of it.
var bridges: Array[Vector3] = []
var _bridge_nodes: Array[Node3D] = []
## Animals to let loose when everything is built: add [species, how many, variants,
## where (Vector3), how far they roam] in the script of a place. See wildlife.gd.
var herds: Array = []
## Things to hide (secrets.gd): add [id, where (Vector3)].
var hidden: Array = []
## Where no wild grass and flowers grow, for a lawn or a playing field: add [where (Vector3), how far round it (metres)].
var mown: Array = []
## (maatila) Fenced paddocks, each a ring of directions: an animal whose home is in one stays there, and the others stay out.
var pens: Array = []


func _init() -> void:
	sun_dir = HOME_SUN.normalized()
	house_at = HOME_AT
	# Night here is deep blue (area yopuoli), and the warm lights stand out against it.
	sky["night_horizon"] = Color("3d3f74")
	sky["night_zenith"] = Color("101a3e")
	sky["cloud_night"] = Color("3a3f70")


func _ready() -> void:
	_build_planet()
	_dress_night()
	horizon = add_part(Horizon.new(), "Horizon")
	for i in bridges.size():
		horizon.watch(_bridge_nodes[i], bridges[i], 4.0, 1.5)
	_build_house()
	add_part(VillagePart.new(), "Village")
	for shop in shops.values():
		shop.keeper.look_target = player
	player.planet = planet
	fishing.planet = planet
	player.place(village(SPAWN), village(GOODS_AT))
	for path: String in PARTS:
		if ResourceLoader.exists(path):
			add_part(load(path).new(), path.get_file().get_basename().to_pascal_case())
	add_part(Wild.new(), "Wild")
	_add_life()
	horizon.find_others.call_deferred()
	built = true


## Where the moon, the northern lights and the Milky Way are in the sky over the night
## town: the moon low over the pool, to the right as one comes from the station.
func _dress_night() -> void:
	var up: Vector3 = -planet.plaza_dir
	var north: Vector3 = (night(Vector2(0.0, -4.0)) - up).normalized()
	north = (north - up * north.dot(up)).normalized()
	var east: Vector3 = (night(Vector2(4.0, 0.0)) - up).normalized()
	east = (east - up * east.dot(up)).normalized()
	var toward := func(turn: float, high: float) -> Vector3:
		var way := north * cos(deg_to_rad(turn)) + east * sin(deg_to_rad(turn))
		return way * cos(deg_to_rad(high)) + up * sin(deg_to_rad(high))
	var foot: Vector3 = toward.call(-22.0, 0.0)
	night_sky = {
		"moon": toward.call(31.0, 17.0),
		"lights": toward.call(-85.0, 0.0),
		"milky": foot.cross(toward.call(68.0, 52.0)).normalized(),
	}
	planet.water_material.set_shader_parameter("moon_way", night_sky["moon"])


## The place `at` metres (east and south) from `centre`, which is a village position
## such as FARM_AT. Unlike village(centre + at) this keeps true lengths and angles.
func around(centre: Vector2, at: Vector2) -> Vector3:
	var dir := village(centre)
	var south := (planet.plaza_south - dir * planet.plaza_south.dot(dir)).normalized()
	return planet.offset_dir(dir, dir.cross(south).normalized(), south, at)


## True if `dir` is in the place called `area` or within `more` metres of it.
func is_in(area: String, dir: Vector3, more := 0.0) -> bool:
	return planet.arc(dir, village(AREAS[area][0])) < float(AREAS[area][1]) + more


func rocket_home() -> Vector3:
	return village(ROCKET_AT)


## The first picture of a new game: she stands on the path with the old rocket
## ahead, all of it in sight between the message and the ground.
func show_rocket() -> void:
	player.place(village(FIRST_AT), village(ROCKET_AT))
	var up := Planet.up(player.global_position)
	rig.pitch = deg_to_rad(-5.0)
	rig.global_basis = rig.global_basis.rotated(up, deg_to_rad(13.0)).orthonormalized()


# ------------------------------------------------------------ life

## Animals in the meadows, by the water and in the woods, and the hidden things.
func _add_life() -> void:
	var life := Wildlife.new()
	for at in [Vector2(-8.0, 24.5), Vector2(41.0, -10.0), Vector2(-14.0, -30.0), Vector2(14.0, -40.0)]:
		life.add_herd("rabbit", 3, [0, 1, 2], village(at), 4.0)
	life.add_herd("fox", 2, [0], village(Vector2(-14.0, 68.0)), 5.0)
	life.add_herd("fox", 2, [0], night(Vector2(-25.0, 14.0)), 5.0)
	# (elaimet1: the brown deer of these woods, a family with a buck, and another whose fawns play.)
	for at in [Vector2(-22.0, -62.0), Vector2(6.0, 70.0)]:
		life.add_herd("doe", 2, [2], village(at), 5.0)
		life.add_herd("fawn", 1 if at.y < 0.0 else 2, [2], village(at), 5.0)
	life.add_herd("deer", 1, [2], village(Vector2(-22.0, -62.0)), 5.0)
	for at in [Vector2(-38.0, -22.0), Vector2(24.0, -12.0), Vector2(-24.0, 44.0)]:
		life.add_herd("squirrel", 2, [0], village(at), 5.0)
	life.add_herd("bear", 2, [0, 1], village(Vector2(12.0, -78.0)), 6.0)
	life.add_herd("badger", 1, [0], village(Vector2(-30.0, -48.0)), 6.0)
	life.add_herd("mouse", 3, [0], village(Vector2(-36.0, 30.0)), 4.0)
	for at in [Vector2(14.0, -30.0), Vector2(-44.0, 12.0), Vector2(46.0, 54.0)]:
		life.add_herd("hedgehog", 2, [0], village(at), 4.0)
	life.add_herd("hedgehog", 3, [0], night(Vector2(17.0, 26.0)), 5.0)
	life.add_herd("frog", 3, [0, 1], village(POND_AT + Vector2(-3.6, 6.4)), 2.2)  # (kyla: the jetty is where they were)
	life.add_herd("frog", 3, [1, 0], village(Vector2(-3.0, -66.0)), 2.5)
	life.add_herd("duck", 3, [0, 1], village(POND_AT), 3.0)
	life.add_herd("duck", 4, [1, 0, 0], village(LAKE_AT), 7.0)
	life.add_herd("duck", 3, [0, 1], village(DAY_WATERS[1][0]), 3.0)
	life.add_herd("bird", 4, [0, 1, 2], village(Vector2(2.0, 6.0)), 7.0)
	life.add_herd("bird", 4, [2, 0, 1], village(Vector2(-20.0, 20.0)), 6.0)
	life.add_herd("bird", 4, [1, 2, 0], village(Vector2(-3.0, -28.0)), 6.0)
	life.add_herd("butterfly", 8, [0, 1, 2, 3], village(Vector2(-4.0, 3.0)), 14.0)
	life.add_herd("butterfly", 14, [0, 1, 2, 3])
	life.add_herd("ladybug", 6, [0, 1])
	for herd: Array in herds:
		life.add_herd(herd[0], herd[1], herd[2], herd[3], herd[4])
	preload("res://scripts/critters/more_life.gd").add(life, self, "home")  # (area elaimet2)
	var guests := preload("res://scripts/critters/flower_guests.gd").new()  # (area elaimet2: bees and butterflies that sit on the flowers round her)
	guests.world = self
	guests.name = "FlowerGuests"
	add_child(guests)
	guests.roam({"butterfly": [0, 1, 2], "bee": 2, "bumblebee": 1})
	wildlife = add_part(life, "Wildlife")
	var things := Secrets.new()
	things.number = 1
	var usual := {"gnome": village(Vector2(-17.5, -25.5)), "bottle": village(LAKE_AT + Vector2(-2.0, 14.6)), "chest": night(Vector2(26.0, -24.0)),
			"music_box": village(Vector2(-66.0, 6.0)), "mouse": Vector3.ZERO}
	for thing: Array in hidden:
		usual[thing[0]] = thing[1]
	for id: String in usual:
		things.hide_thing(id, usual[id])
	secrets = add_part(things, "Secrets")


# ------------------------------------------------------------ where things may be

## True if a big thing (tree, bush, rock) may stand at `dir`: not in any of AREAS,
## not on a road, not in or beside water, not on the track or at a station.
func is_free(dir: Vector3, from_day_plaza: float, from_path: float) -> bool:
	if planet.arc(dir, planet.plaza_dir) < from_day_plaza:
		return false
	if _named.is_empty():
		for area: Array in AREAS.values():
			_named.append([village(area[0]), cos(float(area[1]) / GROUND)])
	for area: Array in _named:
		if dir.dot(area[0]) > area[1]:
			return false
	return is_open(dir, from_path)


var _named: Array = []  # AREAS: [where, the cosine of how far it reaches]
var _shut: Array = []   # and the same of the places in is_shut()
var _crossed := -1


## The same, but also inside AREAS: for the scripts of those places.
func is_open(dir: Vector3, from_path: float) -> bool:
	return not is_shut(dir) and planet.bank_distance(dir) >= 1.2 and planet.path_distance(dir) > from_path


## Where nothing big may stand although there is no road and no water: the night town, both railways, the ground before
## the stations, the bridges, the home and the campfire. (Many thousand places are asked for while the planet is
## planted, so what is needed for it is worked out once.)
func is_shut(dir: Vector3) -> bool:
	if planet.track_distance(dir) < 3.4 or planet.high_distance(dir) < 3.3:
		return true
	if _crossed != bridges.size():
		_crossed = bridges.size()
		_shut.clear()
		var add := func(where: Vector3, metres: float) -> void: _shut.append([where, cos(metres / GROUND)])
		add.call(-planet.plaza_dir, NIGHT_TOWN_SIZE)
		add.call(night(METEOR_CRASH_AT), 5.0)
		for which in 2:
			add.call(planet.high_start * (1.0 - 2.0 * which), 7.5)
			add.call(BridgeTrain.stairs_foot(planet, which), 4.5)
		for bridge in bridges:
			add.call(bridge, 5.0)
		add.call(village(STATION_AT), 8.0)
		add.call(night(STATION_AT), 8.0)
		add.call(village(HOME_AT), House.SIZE + 1.5)
		add.call(village(DAY_CAMPFIRE_AT), 3.0)
	for place: Array in _shut:
		if dir.dot(place[0]) > place[1]:
			return true
	return false


# talot: the houses she can walk into (open_house.gd puts itself here), each [where it is, the cosine of how far it
# reaches, the house]. Grass and flowers do not grow under them, or they would come up through the floor.
var floors: Array = []


func is_plantable(dir: Vector3, from_path: float) -> bool:
	for it: Array in floors:
		if dir.dot(it[0]) > it[1]:
			var at: Vector3 = planet.ground_point(dir) * (it[2] as Node3D).transform
			if it[2].covers(Vector2(at.x, at.z)):
				return false
	return super(dir, from_path)


# ------------------------------------------------------------ the ground

func _build_planet() -> void:
	planet = Planet.new()
	planet.name = "Planet"
	planet.ground_radius = GROUND
	planet.hill_height = 3.2
	# Smooth ground in both towns and where much is going on.
	planet.flat_spots = [[planet.plaza_dir, 26.0], [-planet.plaza_dir, NIGHT_TOWN_SIZE + 1.0], [village(HOME_AT), 9.5], [village(PLAYGROUND_AT), 12.0],
			[village(PARK_AT), 13.0], [village(MEADOW_AT), 12.0], [village(FARM_AT), 14.0], [village(CAMP_AT), 6.0], [village(MILL_AT), 8.0], [village(Vector2(-28.0, 36.0)), 6.0],
			[village(FIELD_AT), 8.5], [village(SHIP_AT), 6.0],
			[around(LAKE_AT, Vector2(-15.2, -11.4)), 6.0]]  # (jarvi: the way down to the beach, so that one sees the water from the road)
	planet.mounds = [[village(MILL_AT), 10.5, 2.6], [village(PARK_AT + Vector2(-6.5, -6.0)), 7.5, 0.9],
			[village(MEADOW_AT + Vector2(-1.0, -5.4)), 5.6, 0.7],  # (puisto: the rise of the oak)
			[village(Vector2(9.8, 32.0)), 8.0, 1.8]]  # (jarvi: from here one sees the lake for the first time)
	planet.islets = [[village(ISLET_AT), ISLET_SIZE]]
	planet.pond_dir = village(POND_AT)
	for water: Array in DAY_WATERS:
		planet.extra_pools.append([village(water[0]), water[1], water[2], water[3]])
	for water: Array in NIGHT_WATERS:
		planet.extra_pools.append([night(water[0]), water[1], water[2], water[3]])
	planet.river_course = _places(MAIN_RIVER, village)
	planet.more_rivers = [[_places(SOUTH_RIVER, village), "river"], [_places(NORTH_RIVER, village), "river"], [_places(NIGHT_RIVER, night), "night"]]
	# The track: the circle through both stations, running east-west past each.
	planet.track_start = village(STATION_AT)
	planet.track_axis = planet.track_start.cross(planet.plaza_east).normalized()
	# The high line, with one station at its place nearest to the village and one opposite.
	planet.high_axis = HIGH_LINE_AXIS.normalized()
	planet.high_start = (planet.plaza_dir - planet.high_axis * planet.plaza_dir.dot(planet.high_axis)).normalized()
	_paint_ground()
	Wild.lay_floors(self)
	# (metsat) The three forests have the floors of their kind too: the carpet of ferns, moss and flowers is sown by them.
	planet.covers.append_array([[village(SPRUCES_AT), 16.5, Wild.SPRUCE], [village(BIRCHES_AT), 13.6, Wild.BIRCH], [village(MAGIC_AT), 14.6, Wild.MAGIC]])
	add_child(planet)
	_build_roads()


func _paint_ground() -> void:
	planet.zones = [
		[village(MEADOW_AT), 15.0, Pal.HAY, Pal.HAY_PATCH, 0.45, 2.5],
		[village(PARK_AT), 13.6, Pal.LAWN, Pal.LAWN_PATCH, 0.4, 0.6],
		[village(SPRUCES_AT), 18.5, Pal.WOOD_MOSS, Pal.WOOD_FLOOR, 0.42, 3.0],
		[village(BIRCHES_AT), 14.0, Pal.GROVE, Pal.GROVE_PATCH, 0.4, 3.0],
		[village(MAGIC_AT), 15.0, Pal.MAGIC_MOSS, Pal.MAGIC_PATCH, 0.24, 3.0],
		[village(FARM_AT), 15.0, Pal.PASTURE, Pal.HAY_PATCH, 0.3, 2.0],
		[village(BEACH_AT), 7.5, Pal.SAND, Pal.CREAM, 0.3, 1.5],
		[village(LAKE_AT), LAKE_SIZE + 2.0, Pal.SAND, Pal.CREAM, 0.3, 1.2],
		[village(CAMP_AT), 4.5, Pal.SAND, Pal.NEEDLES, 0.3, 1.0],
		[village(PLAYGROUND_AT), 9.0, Pal.LAWN, Pal.LAWN_PATCH, 0.4, 0.8],
	]


func _places(points: Array, where: Callable) -> Array[Vector3]:
	var list: Array[Vector3] = []
	for at: Vector2 in points:
		list.append(where.call(at))
	return list


## The sandy roads, and a bridge wherever one of them crosses a river.
func _build_roads() -> void:
	var pieces := []
	var roads := []  # each a chain of places
	for road: Array in ROADS:
		roads.append([_places(_rounded(road[1]), village), road[0]])
	for road: Array in WOOD_TRAILS:  # (metsat)
		roads.append([_places(_rounded(road[2]), func(at: Vector2) -> Vector3: return around(road[1], at)), road[0]])
	for road: Array in NIGHT_ROADS:
		roads.append([_places(_rounded(road[1]), night), road[0]])
	for walk: Array in PARK_WALKS:  # (puisto)
		roads.append([_places(_rounded(walk[1]), func(at: Vector2) -> Vector3: return around(PARK_AT, at)), walk[0]])
	for walk: Array in MEADOW_WALKS:
		roads.append([_places(_rounded(walk[1]), func(at: Vector2) -> Vector3: return around(MEADOW_AT, at)), walk[0]])
	# From the farm road up to the high line, and between the two stations by night.
	roads.append([[village(Vector2(-26.0, 36.0)), BridgeTrain.stairs_foot(planet, 0)] as Array[Vector3], 0.95])
	roads.append([[night(STATION_AT + Vector2(0.6, 2.6)), BridgeTrain.stairs_foot(planet, 1)] as Array[Vector3], 0.8])
	# (maatila) From the high line's stairs to the farm, its yard, and on to its paddock and its pond.
	for line: Array in Farm.ROADS:
		var way: Array[Vector3] = []
		if line[1]:
			way.append(village(Vector2(-26.0, 36.0)))
		for at: Vector2 in _rounded(line[2]):
			way.append(around(FARM_AT, at))
		roads.append([way, line[0]])
	for road: Array in roads:
		var line: Array[Vector3] = road[0]
		for i in range(1, line.size()):
			pieces.append([line[i - 1], line[i], road[1]])
	planet.set_paths(pieces, [[village(Vector2.ZERO), PLAZA_RADIUS], [night(Vector2.ZERO), NIGHT_PLAZA_RADIUS], [village(STATION_AT + Vector2(0.0, 3.0)), 1.6],
			[around(PARK_AT, Vector2(0.0, 0.8)), 2.5]])  # (puisto: round the statue)
	for piece: Array in pieces:
		for river: Array in planet.rivers():
			var at := _crossing(piece[0], piece[1], river[0], river[1])
			if at != Vector3.ZERO:
				_build_bridge(at, piece[0], piece[1], river[0], river[1])


## Where the way from a to b crosses the one from c to d, or zero.
static func _crossing(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> Vector3:
	var n := a.cross(b)
	var m := c.cross(d)
	var at := n.cross(m).normalized()
	for spot: Vector3 in [at, -at]:
		if a.cross(spot).dot(n) >= 0.0 and spot.cross(b).dot(n) >= 0.0 and c.cross(spot).dot(m) >= 0.0 and spot.cross(d).dot(m) >= 0.0:
			return spot
	return Vector3.ZERO


## A footbridge lies halfway between straight over the river and straight along the
## road, at the height of the smooth ground and not down on the river bed.
func _build_bridge(at: Vector3, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var along := (b - a).normalized()
	var over := c.cross(d).normalized()
	if over.dot(along) < 0.0:
		over = -over
	var bridge := Decor.bridge(7.4, 2.0, planet.ground_radius)
	bridge.transform = Transform3D(planet.upright_basis(at, (at + (along + over) * 0.1).normalized()), at * planet.ground_radius)
	Build.bake(bridge, true)
	add_child(bridge)
	bridges.append(at)
	_bridge_nodes.append(bridge)


## The same way with rounded corners: a smooth curve through all the points.
static func _rounded(points: Array) -> Array:
	if points.size() < 3:
		return points
	var line := []
	for i in points.size() - 1:
		var a: Vector2 = points[maxi(i - 1, 0)]
		var b: Vector2 = points[i]
		var c: Vector2 = points[i + 1]
		var d: Vector2 = points[mini(i + 2, points.size() - 1)]
		var steps := clampi(ceili(b.distance_to(c) / 4.2), 1, 4)
		for k in steps:
			line.append(b.cubic_interpolate(c, a, d, float(k) / steps))
	line.append(points[-1])
	return line
