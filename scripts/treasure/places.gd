extends RefCounted
## Where a treasure may lie, and how one walks there. The ground of the day side is looked
## through once, a little in each frame (prepare()), into a net of small squares: some can be
## walked, roads are the easiest, water is hard (she swims) and houses are not for walking.
##
##     var places := Places.new(world)
##     places.prepare(1500)                  # every frame, until it is true
##     places.pick(rng)                      # a good place: {"at": dir, "mark": "oak", "sign": "stones"}
##     places.way(world.village(…), at)      # the way there, as a list of places a step apart

const Landmarks := preload("res://scripts/treasure/landmarks.gd")
const Home := preload("res://scripts/home_planet.gd")

## Metres between the squares of the net, and how many of them there are from side to side.
const CELL := 1.6
const MANY := 97
## No treasure lies farther from the village than this.
const FAR := 73.0
## On the night side none lies farther than this from the middle of the night town.
const NIGHT_FAR := 27.0
## The places a child would guess first: [landmark, metres east and south of it].
const FAMOUS := [["oak", Vector2(2.4, 1.6)], ["barn", Vector2(0.5, -6.6)], ["lighthouse", Vector2(-1.5, 1.4)], ["maze", Vector2.ZERO], ["ship", Vector2(-1.5, -6.0)], ["windmill", Vector2(-3.0, -4.5)],
		["treehouse", Vector2(1.8, 1.8)], ["bandstand", Vector2(-1.0, -5.0)], ["home", Vector2(1.5, -8.5)], ["sauna", Vector2(1.0, -4.5)]]
## How hard a square is to walk: on a road, on grass, over the rails, in the water.
const ROAD := 1.0
const GRASS := 1.9
const RAILS := 4.0
const WATER := 15.0

var world: Node3D
var ready := false

var _net := AStarGrid2D.new()
var _next := 0


func _init(of_world: Node3D) -> void:
	world = of_world
	_net.region = Rect2i(0, 0, MANY, MANY)
	_net.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_net.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_net.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_net.update()


# ------------------------------------------------------------ the net

## Looks at some more of the ground, for this many microseconds. True when all of it is known.
func prepare(microseconds: int) -> bool:
	var until := Time.get_ticks_usec() + microseconds
	while not ready and Time.get_ticks_usec() < until:
		for k in 8:
			if _next >= MANY * MANY:
				ready = true
				break
			_look(Vector2i(_next % MANY, _next / MANY))
			_next += 1
	return ready


## All the rest at once, when somebody needs it now.
func finish() -> void:
	while not ready:
		prepare(100000)


func _look(cell: Vector2i) -> void:
	var at := _metres(cell)
	if at.length() > 79.0:
		_net.set_point_solid(cell)
		return
	var dir: Vector3 = world.village(at)
	var planet: Node3D = world.planet
	var road: float = planet.path_distance(dir)
	if planet.bank_distance(dir) < 0.4:
		_net.set_point_weight_scale(cell, ROAD if road < 1.5 and _on_bridge(dir) else WATER)
		return
	if world.is_taken(dir) or planet.arc(dir, world.village(world.house_at)) < 4.6:
		_net.set_point_solid(cell)
		return
	for shop: Node3D in world.shops.values():
		if planet.arc(dir, shop.position.normalized()) < 2.6:
			_net.set_point_solid(cell)
			return
	if planet.track_distance(dir) < 1.3:
		_net.set_point_weight_scale(cell, RAILS)
	else:
		_net.set_point_weight_scale(cell, ROAD if road < 1.35 else GRASS)


func _on_bridge(dir: Vector3) -> bool:
	for bridge: Vector3 in world.bridges:
		if world.planet.arc(dir, bridge) < 5.5:
			return true
	return false


func _metres(cell: Vector2i) -> Vector2:
	return (Vector2(cell) - Vector2.ONE * (MANY - 1) * 0.5) * CELL


func _cell(dir: Vector3) -> Vector2i:
	return Vector2i((metres_of(world, dir) / CELL + Vector2.ONE * (MANY - 1) * 0.5).round()).clamp(Vector2i.ZERO, Vector2i.ONE * (MANY - 1))


## The village metres (east and south) of a place: the opposite of world.village().
static func metres_of(of_world: Node3D, dir: Vector3) -> Vector2:
	var planet: Node3D = of_world.planet
	dir = dir.normalized()
	var along: Vector3 = dir - planet.plaza_dir * dir.dot(planet.plaza_dir)
	if along.length() < 0.00001:
		return Vector2.ZERO
	along = along.normalized()
	return Vector2(along.dot(planet.plaza_east), along.dot(planet.plaza_south)) * float(planet.arc(planet.plaza_dir, dir))


## The nearest square that can be walked.
func _free_cell(dir: Vector3) -> Vector2i:
	var cell := _cell(dir)
	if not _net.is_point_solid(cell):
		return cell
	for out in range(1, 6):
		var best := Vector2i(-1, -1)
		var near := INF
		for x in range(-out, out + 1):
			for y in range(-out, out + 1):
				var other := (cell + Vector2i(x, y)).clamp(Vector2i.ZERO, Vector2i.ONE * (MANY - 1))
				var far := Vector2(other - cell).length()
				if far < near and not _net.is_point_solid(other):
					near = far
					best = other
		if best.x >= 0:
			return best
	return cell


## The way from one place to another as places about a metre and a half apart; empty if there is none.
func way(from: Vector3, to: Vector3) -> Array[Vector3]:
	finish()
	var cells := _net.get_id_path(_free_cell(from), _free_cell(to))
	var out: Array[Vector3] = []
	if cells.is_empty():
		return out
	var line := PackedVector2Array([metres_of(world, from)])
	for i in range(1, cells.size() - 1):
		line.append(_metres(cells[i]))
	line.append(metres_of(world, to))
	# Nobody walks in corners.
	for turn in 4:
		var soft := line.duplicate()
		for i in range(1, line.size() - 1):
			soft[i] = (line[i - 1] + line[i] * 2.0 + line[i + 1]) * 0.25
		line = soft
	for at in line:
		out.append(world.village(at))
	return out


## How many metres a way is.
func length_of(list: Array[Vector3]) -> float:
	var sum := 0.0
	for i in range(1, list.size()):
		sum += world.planet.arc(list[i - 1], list[i])
	return sum


## True if one can come there from the village without swimming far.
func can_come(to: Vector3) -> bool:
	if is_night(to):
		return _can_come_by_night(to)
	var list := way(world.planet.plaza_dir, to)
	return list.size() > 1 and world.planet.arc(list[-2], to) < CELL * 4.5


## True for a place round the night town.
func is_night(dir: Vector3) -> bool:
	return world.planet.arc(dir, -world.planet.plaza_dir) < 60.0


## There one walks straight on from the fire, with no water in the way.
func _can_come_by_night(to: Vector3) -> bool:
	var from: Vector3 = world.night(Vector2.ZERO)
	for k in range(2, 25):
		if world.planet.bank_distance(from.slerp(to, k / 24.0)) < 0.3:
			return false
	return true


## A good place on the night side: {"at", "mark", "sign"} as pick() gives it.
func pick_by_night(rng: RandomNumberGenerator, how := {}) -> Dictionary:
	var marks := Landmarks.LIST.keys().filter(func(id: String) -> bool: return id.begins_with("night_") and Landmarks.sure(world, id))
	for turn in 160:
		var id: String = marks[rng.randi() % marks.size()]
		var middle := Landmarks.dir_of(world, id)
		var dir := _off(middle, Vector2.from_angle(rng.randf() * TAU) * (float(Landmarks.LIST[id][4]) + 0.6 + (5.0 + turn * 0.06) * rng.randf()))
		if how.has("near"):
			dir = _off(how["near"], Vector2.from_angle(rng.randf() * TAU) * float(how.get("to", 9.0)) * rng.randf())
		if how.get("away", []).any(func(other: Vector3) -> bool: return world.planet.arc(dir, other) < 7.0):
			continue
		if is_good(dir, 1.2) and can_come(dir):
			return {"at": dir, "mark": id, "sign": ["twigs", "stones", "flowers"][rng.randi() % 3]}
	return {}


# ------------------------------------------------------------ good places

## True if one can dig there: open ground where nothing stands, quite flat, with room for the hole,
## the heap and the chest. `edge` is how far from a road it must be.
func is_good(dir: Vector3, edge := 1.9) -> bool:
	var planet: Node3D = world.planet
	var far: float = planet.arc(dir, planet.plaza_dir)
	if (far > FAR and planet.arc(dir, -planet.plaza_dir) > NIGHT_FAR) or not world.is_open(dir, edge):
		return false
	# (The same limits as those of the spade, treasure.gd soft_ground, and a little more.)
	if planet.path_distance(dir) < 0.95 or planet.bank_distance(dir) < 0.6 or planet.track_distance(dir) < 1.7:
		return false
	var up := dir.normalized()
	var ahead: Vector3 = planet.upright_basis(up, planet.plaza_south).z
	var right := up.cross(ahead)
	var radius: float = planet.ground_radius
	var here: float = planet.height(up)
	for k in 9:
		var spot := up
		if k > 0:
			var out := (ahead * cos(k * TAU / 8.0) + right * sin(k * TAU / 8.0)) * 1.15 / radius
			spot = (up + out).normalized()
			if absf(float(planet.height(spot)) - here) > 0.24:
				return false
		if world.is_taken(spot):
			return false
	return is_clear(up)


## True if nothing that one can bump into stands there or hangs over it.
func is_clear(dir: Vector3) -> bool:
	return is_clear_on(world, dir)


## The same on any planet (far/far_digs.gd).
static func is_clear_on(on_world: Node3D, dir: Vector3) -> bool:
	var space: PhysicsDirectSpaceState3D = on_world.get_world_3d().direct_space_state
	if space == null:
		return true
	var foot: Vector3 = on_world.global_position + on_world.planet.ground_point(dir)
	var up: Vector3 = on_world.planet.up_at(foot - on_world.global_position)
	var out: Array[RID] = []
	var look := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.95
	look.shape = ball
	look.transform = Transform3D(Basis.IDENTITY, foot + up * 1.2)
	look.collide_with_areas = false
	for hit: Dictionary in space.intersect_shape(look, 8):
		if _in_the_way(on_world, hit["collider"]):
			return false
	# From the sky: a roof is in the way, the leaves of a tree are not.
	var ray := PhysicsRayQueryParameters3D.create(foot + up * 11.0, foot + up * 0.4)
	for turn in 4:
		ray.exclude = out
		var hit := space.intersect_ray(ray)
		if hit.is_empty():
			return true
		if _in_the_way(on_world, hit["collider"]):
			return false
		out.append(hit["rid"])
	return true


static func _in_the_way(on_world: Node3D, thing: Object) -> bool:
	return not (thing is CharacterBody3D or thing is Area3D) and not on_world.planet.is_ancestor_of(thing) and thing != on_world.planet


## A good place. `how` may have: "near" and "from", "to" (metres from that place), "but" (landmarks it
## must not be at), "away" (places it must not be near).
func pick(rng: RandomNumberGenerator, how := {}) -> Dictionary:
	var marks := []
	var chances := PackedFloat32Array()
	var but: Array = how.get("but", [])
	var famous := {}
	for row: Array in FAMOUS:
		famous[row[0]] = row[1]
	for id: String in Landmarks.LIST:
		var worth: int = Landmarks.LIST[id][5]
		if worth > 0 and not id in but and Landmarks.sure(world, id):
			marks.append(id)
			chances.append(1.0 + worth)
	for wide in 3:
		for turn in 90:
			var id: String = marks[rng.rand_weighted(chances)] if not marks.is_empty() else ""
			var middle: Vector3 = Landmarks.dir_of(world, id) if id != "" else world.village(Vector2.ZERO)
			if how.has("near") and wide < 2:
				# Somewhere round the place that was asked for.
				if turn % 2 == 0:
					middle = how["near"]
			var dir: Vector3 = middle
			if turn % 3 == 0 and famous.has(id) and not how.has("near"):
				dir = Landmarks.near(world, Vector2.ZERO, metres_of(world, middle)) if famous[id] == Vector2.ZERO else _off(middle, famous[id])
			else:
				var free: float = Landmarks.LIST[id][4] if id != "" else 5.0
				dir = _off(middle, Vector2.from_angle(rng.randf() * TAU) * (free + 0.6 + (6.0 + wide * 7.0) * rng.randf()))
			if how.has("near"):
				var far: float = world.planet.arc(dir, how["near"])
				if far < float(how.get("from", 0.0)) or far > float(how.get("to", 30.0)) * (1.0 + 0.4 * wide):
					continue
			var alone := true
			for other: Vector3 in how.get("away", []):
				alone = alone and world.planet.arc(dir, other) > (10.0 if wide < 2 else 4.0)
			if alone and is_good(dir) and can_come(dir):
				return {"at": dir, "mark": nearest_mark(dir, id), "sign": sign_for(dir, rng)}
	return {}


func _off(middle: Vector3, at: Vector2) -> Vector3:
	var planet: Node3D = world.planet
	var south: Vector3 = (planet.plaza_south - middle * planet.plaza_south.dot(middle)).normalized()
	return planet.offset_dir(middle, middle.cross(south).normalized(), south, at)


## The landmark that tells best where a place is.
func nearest_mark(dir: Vector3, otherwise := "") -> String:
	var best := otherwise
	var least := INF
	for id: String in Landmarks.LIST:
		var worth: int = Landmarks.LIST[id][5]
		if worth > 0 and Landmarks.sure(world, id):
			var far: float = world.planet.arc(dir, Landmarks.dir_of(world, id)) / (0.6 + 0.4 * worth)
			if far < least:
				least = far
				best = id
	return best


## What the pirates left beside the place, so that it can be told from the ground round it.
func sign_for(dir: Vector3, rng: RandomNumberGenerator) -> String:
	var kinds := ["twigs", "flowers", "stones"]
	if world.is_in("meadow", dir, 2.0) or world.is_in("park", dir) or world.planet.arc(dir, world.village(Home.BEACH_AT)) < 8.0:
		kinds = ["twigs", "stones"]
	elif world.is_in("spruces", dir) or world.is_in("birches", dir) or world.is_in("magic", dir):
		kinds = ["flowers", "stones"]
	return kinds[rng.randi() % kinds.size()]
