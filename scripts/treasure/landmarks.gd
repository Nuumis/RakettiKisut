extends RefCounted
## The landmarks of the home planet: what stands where, and how it is drawn on the maps
## (map_pictures.gd). The maps, the treasures and the captain's hints all ask here.
##
## Somebody who builds a landmark can tell exactly where it stands: put its node in the
## group "landmark" and give it a meta "landmark" with the name used here:
##
##     oak.add_to_group("landmark")
##     oak.set_meta("landmark", "oak")
##
## Those of the areas that were built meanwhile are found by the script that makes them, or by the constant that says where
## they stand (MADE_BY, WRITTEN), or by a node that has their name. On the map of the whole planet everything is drawn that may
## be there (maybe()). On a treasure map only that of which it is certain (sure()): the child looks for it.

const Home := preload("res://scripts/home_planet.gd")

## name: [drawing, place (village metres), metres east and south from there, how large it is
## drawn (1: as in life), metres round it that are left free of trees, how good a landmark
## it is for a treasure map (0: not at all, 3: seen from far away)]
const LIST := {
	"fountain": ["fountain", Vector2.ZERO, Vector2.ZERO, 1.0, 2.6, 2],
	"tower": ["tower", Vector2.ZERO, Vector2(-5.6, -11.2), 1.0, 2.0, 3],
	"goods": ["goods", Home.GOODS_AT, Vector2.ZERO, 1.0, 4.5, 2],
	"kiosk": ["kiosk", Home.KIOSK_AT, Vector2.ZERO, 1.0, 3.6, 2],
	"clothes": ["clothes", Home.CLOTHES_AT, Vector2.ZERO, 1.0, 4.0, 2],
	"fishing": ["fishing", Home.FISHING_SHOP_AT, Vector2.ZERO, 1.0, 4.0, 2],
	"furniture": ["furniture", Home.FURNITURE_SHOP_AT, Vector2.ZERO, 1.0, 4.2, 2],
	"rocket": ["rocket", Home.ROCKET_AT, Vector2.ZERO, 0.95, 3.0, 0],
	"station": ["station", Home.STATION_AT, Vector2(0.0, 2.6), 0.95, 5.0, 2],
	"home": ["home", Home.HOME_AT, Vector2.ZERO, 1.0, 6.0, 3],
	"playground": ["playground", Home.PLAYGROUND_AT, Vector2.ZERO, 1.0, 5.0, 3],
	"ship": ["ship", Home.SHIP_AT, Vector2.ZERO, 0.9, 4.5, 3],
	"bandstand": ["bandstand", Home.PARK_AT, Vector2(-6.5, -6.0), 1.0, 4.0, 3],
	"maze": ["maze", Home.PARK_AT, Vector2(-5.5, 6.0), 1.0, 4.2, 2],
	"statue": ["statue", Home.PARK_AT, Vector2(4.0, 2.0), 0.9, 1.8, 1],
	"oak": ["oak", Home.MEADOW_AT, Vector2(-5.0, 1.5), 0.95, 5.0, 3],
	"haystack": ["haystack", Home.MEADOW_AT, Vector2(-9.0, 4.5), 0.9, 2.0, 1],
	"barn": ["barn", Home.FARM_AT, Vector2(-5.5, -3.0), 1.0, 5.5, 3],
	"farmhouse": ["farmhouse", Home.FARM_AT, Vector2(5.0, -5.5), 0.95, 4.5, 2],
	"windmill": ["windmill", Home.MILL_AT, Vector2.ZERO, 1.0, 4.0, 3],
	"balloon": ["balloon", Home.MILL_AT, Vector2(-4.4, -7.0), 0.8, 2.0, 1],
	"lighthouse": ["lighthouse", Home.ISLET_AT, Vector2(0.6, -0.7), 0.9, 2.4, 3],
	"sauna": ["sauna", Home.LAKE_AT, Vector2(16.9, 3.6), 0.95, 3.4, 2],
	"jetty": ["jetty", Home.LAKE_AT, Vector2(-5.3, -10.6), 0.9, 1.0, 1],
	"parasol": ["parasol", Home.BEACH_AT, Vector2(-0.5, 1.0), 0.95, 2.0, 0],
	"tents": ["tents", Home.CAMP_AT, Vector2(1.5, -1.5), 0.95, 4.4, 3],
	"campfire": ["campfire", Home.CAMP_AT, Vector2(-2.8, 2.6), 0.8, 1.4, 1],
	"goal": ["goal", Home.FIELD_AT, Vector2(0.0, 0.0), 0.95, 3.0, 1],
	"treehouse": ["treehouse", Home.SPRUCES_AT, Vector2(-3.0, 1.0), 0.95, 3.0, 3],
	"boulder": ["boulder", Home.SPRUCES_AT, Vector2(-12.2, 4.2), 1.0, 3.2, 2],
	"stones": ["stones", Home.MAGIC_AT, Vector2(-2.0, 3.0), 1.0, 3.2, 2],
	"owl": ["owl", Home.MAGIC_AT, Vector2(5.5, 1.0), 0.9, 1.5, 1],
	# The night side: metres from the middle of the night town, for the night maps alone (their worth is less than 0).
	"night_fire": ["campfire", Home.CAMPFIRE_AT, Vector2.ZERO, 1.5, 3.0, -2],
	"night_kiosk": ["moon_kiosk", Home.NIGHT_KIOSK_AT, Vector2.ZERO, 1.0, 3.6, -3],
	"night_station": ["station", Home.STATION_AT, Vector2(0.0, 2.6), 0.95, 5.0, -2],
	"night_observatory": ["observatory", Vector2(-16.6, 2.4), Vector2.ZERO, 1.0, 3.6, -3],
	"night_frogs": ["frogs", Vector2(17.0, -15.0), Vector2.ZERO, 1.0, 5.6, -2],
}


## These stand from the first day, where the table says.
const ALWAYS := ["night_fire", "night_kiosk", "night_station", "night_frogs", "home", "station", "rocket", "ship", "goods", "kiosk", "clothes", "fishing", "furniture"]
## The script whose node is the landmark.
const MADE_BY := {"treehouse": "woods/tree_house.gd", "stones": "woods/singing_stones.gd", "barn": "farm/barn.gd", "farmhouse": "farm/farmhouse.gd", "sauna": "lake/sauna.gd",
	"tower": "village/bell_tower.gd", "station": "rail/station_house.gd", "night_observatory": "night/observatory.gd"}
## A script of which some node is there, its constant (metres from the middle of the place), and the place.
const WRITTEN := {"bandstand": ["town_park.gd", "HILL", Home.PARK_AT], "maze": ["town_park.gd", "MAZE", Home.PARK_AT], "statue": ["town_park.gd", "STATUE", Home.PARK_AT],
	"oak": ["meadow.gd", "OAK", Home.MEADOW_AT], "haystack": ["meadow.gd", "HAY", Home.MEADOW_AT], "owl": ["woods/magic.gd", "OWL", Home.MAGIC_AT], "boulder": ["woods/spruces.gd", "DEN", Home.SPRUCES_AT],
	"lighthouse": ["lake/islet.gd", "TOWER", Home.ISLET_AT], "goal": ["games/football.gd", "", Home.FIELD_AT],
	"jetty": ["lake_side.gd", "JETTY", Home.LAKE_AT], "tents": ["lake/camp.gd", "TENT", Home.CAMP_AT], "campfire": ["lake/camp.gd", "", Home.CAMP_AT]}
## Seconds until the world is looked through once more.
const AGAIN := 15.0
## A thing that only has the right name must stand at most so many metres from where the table says: there is more than one campfire.
const BY_NAME := 16.0

static var _known := {}       # id -> direction from the middle of the planet
static var _known_of := 0     # the world it is about
static var _known_at := -1.0


## Where a landmark stands, as a direction from the middle of the planet.
static func dir_of(world: Node3D, id: String) -> Vector3:
	var known := _look(world)
	if known.has(id):
		return known[id]
	var row: Array = LIST[id]
	if id.begins_with("night_"):
		return world.night(row[1] + row[2])
	return world.around(row[1], row[2])  # (as those who build there do)


## The place `at` metres east and south from the village position `middle`, with true lengths.
static func near(world: Node3D, middle: Vector2, at: Vector2) -> Vector3:
	var planet: Node3D = world.planet
	var dir: Vector3 = world.village(middle)
	var south: Vector3 = (planet.plaza_south - dir * planet.plaza_south.dot(dir)).normalized()
	return planet.offset_dir(dir, dir.cross(south).normalized(), south, at)


## True if it is certain that it stands there: somebody has told so, or it was found.
static func sure(world: Node3D, id: String) -> bool:
	return id in ALWAYS or (id == "playground" and world.has_node("Playground")) or _look(world).has(id)


## True if something stands where it should be.
static func maybe(world: Node3D, id: String) -> bool:
	return sure(world, id) or world.is_taken(dir_of(world, id))


## All that can be found in the world by a tag, a script or a name.
static func _look(world: Node3D) -> Dictionary:
	var now := Time.get_ticks_msec() * 0.001
	if _known_of == world.get_instance_id() and now - _known_at < AGAIN:
		return _known
	if not world.is_inside_tree():
		return {}
	_known_of = world.get_instance_id()
	_known_at = now
	_known = {}
	var makers := {}
	for id: String in MADE_BY:
		makers["res://scripts/" + MADE_BY[id]] = id
	var written := {}
	for id: String in WRITTEN:
		var from := "res://scripts/" + String(WRITTEN[id][0])
		if not written.has(from):
			written[from] = []
		written[from].append(id)
	var list: Array = [world]
	for depth in 4:
		var next := []
		for node: Node in list:
			for child: Node in node.get_children():
				if child.get_child_count() > 0:
					next.append(child)
				var script: Script = child.get_script()
				var path := script.resource_path if script != null else ""
				if written.has(path):
					for id: String in written[path]:
						var at: Variant = script.get_script_constant_map().get(WRITTEN[id][1], Vector2.ZERO if WRITTEN[id][1] == "" else null)
						if at is Array and at.size() > 1 and at[0] is Vector2 and at[1] is Vector2:
							at = (at[0] as Vector2).lerp(at[1], 0.5)
						if at is Vector2:
							_known[id] = world.around(WRITTEN[id][2], at)
				if not child is Node3D:
					continue
				var id: String = makers.get(path, "")
				var by_name := id == ""
				if by_name:
					id = String(child.name).to_lower()
					if not LIST.has(id) or LIST[id][5] == 0 or id in ALWAYS or id == "playground":
						continue
				# (Some nodes that hold a whole place have their own zero in the middle of the planet.)
				var there: Vector3 = (child as Node3D).global_position - world.global_position
				if id == "station" and there.dot(world.planet.plaza_dir) < 0.0:
					id = "night_station"
				if there.length() > 5.0 and not _known.has(id):
					if by_name and world.planet.arc(there.normalized(), world.around(LIST[id][1], LIST[id][2])) > BY_NAME:
						continue
					_known[id] = there.normalized()
		list = next
	if _known.has("tower"):
		_known["fountain"] = world.village(Vector2.ZERO)  # (they were built together)
	for node in world.get_tree().get_nodes_in_group("landmark"):
		var id := String(node.get_meta("landmark", ""))
		if node is Node3D and LIST.has(id) and world.is_ancestor_of(node):
			var there: Vector3 = (node as Node3D).global_position - world.global_position
			if there.length() > 5.0:
				_known[id] = there.normalized()
	return _known
