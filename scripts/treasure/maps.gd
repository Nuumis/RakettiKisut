extends RefCounted
## The treasure maps she carries, up to five. Each is a small dictionary in the save:
##
##     kind      what sort of map it is (KINDS)
##     at        where the treasure lies, as a direction from the middle of the planet
##     mark      the landmark nearest to it (treasure/landmarks.gd)
##     sign      what lies beside the place: "twigs", "flowers" or "stones"
##     number    a number that gives it blots, folds and burnt edges of its own
##     from      where the trail begins: "village" or "ship"
##     steps     [from landmark, toward landmark, how many steps] of a map that counts steps
##     views     the landmarks of a map with three pictures, in their order
##     scrap     where the other half of a torn map lies; whole: true when she has found it;
##               half: 1 when she has the left half, 2 when it is the right one
##
## Making a new one: Maps.draw_new(world.get_node("Treasure"), rng) gives the dictionary, and
## treasure.gd's give_map() puts it in her pocket. How it looks is worked out here as well
## (drawing()), for planet_map.gd to draw.

const Landmarks := preload("res://scripts/treasure/landmarks.gd")
const Places := preload("res://scripts/treasure/places.gd")
const Pictures := preload("res://scripts/treasure/map_pictures.gd")

const MOST := 5
## The kinds there are, the easiest first: [kind, how many treasures she has found before it comes,
## how likely it is then].
const KINDS := [["trail", 0, 1.0], ["marks", 2, 1.3], ["views", 3, 1.3], ["steps", 5, 1.1], ["torn", 7, 1.2], ["night", 9, 1.0]]
## How big a treasure map is on the screen (720 from top to bottom).
const SHEET := Vector2(960.0, 640.0)


# ------------------------------------------------------------ the maps she has

## Her maps, oldest first. (What cannot be right in an old or broken save is left out.)
static func all() -> Array:
	var list: Variant = Game.extra.get("maps")
	if not list is Array:
		return []
	var good := []
	for map: Variant in list:
		if map is Dictionary and dir_of(map) != Vector3.ZERO and good.size() < MOST:
			good.append(map)
	return good


static func dir_of(map: Dictionary, what := "at") -> Vector3:
	var at: Variant = map.get(what)
	if not at is Array or at.size() != 3:
		return Vector3.ZERO
	for part: Variant in at:
		if typeof(part) != TYPE_FLOAT and typeof(part) != TYPE_INT:
			return Vector3.ZERO
	var dir := Vector3(at[0], at[1], at[2])
	return dir.normalized() if dir.length() > 0.5 else Vector3.ZERO


static func add(map: Dictionary) -> bool:
	var list := all()
	if list.size() >= MOST:
		return false
	list.append(map)
	Game.extra["maps"] = list
	return true


static func remove(map: Dictionary) -> void:
	var list := all()
	list.erase(map)
	Game.extra["maps"] = list


# ------------------------------------------------------------ a new one

## Draws a new map for her: {} if no good place was found. `found` is how many treasures she has
## dug up; the first map of all is the easiest there can be, and leads a little way from the ship.
static func make_new(places: Places, rng: RandomNumberGenerator, found: int, kind := "") -> Dictionary:
	var best := {}
	var most := -INF
	for turn in 9:
		var map := _make_one(places, rng, found, kind)
		if map.is_empty():
			continue
		var worth := _worth(places, map)
		if worth >= 0.0:
			return map
		if worth > most:
			most = worth
			best = map
	return best


## 0 for a map by which one finds the place: some landmarks are on it, and one of them is not far from the cross. Less than 0: how bad it is.
static func _worth(places: Places, map: Dictionary) -> float:
	var kind: String = map["kind"]
	if kind in ["steps", "views", "night"]:
		return 0.0  # (they are made of landmarks)
	var whole := map.duplicate()
	whole["whole"] = true
	var on := marks_on(places.world, drawing(places, whole, 1.0))
	var near := INF
	for id: String in on:
		near = minf(near, places.world.planet.arc(Landmarks.dir_of(places.world, id), dir_of(map)))
	return minf(on.size() - (2 if kind == "trail" else 3), 0.0) * 10.0 - maxf(0.0, near - 17.0)


## The landmarks that can be seen well on a sheet.
static func marks_on(world: Node3D, how: Dictionary) -> Array:
	return how["show"].filter(func(id: String) -> bool: return Rect2(Vector2(60.0, 105.0), SHEET - Vector2(120.0, 125.0)).has_point(_place_on(world, how, Landmarks.dir_of(world, id))))


static func _make_one(places: Places, rng: RandomNumberGenerator, found: int, kind: String) -> Dictionary:
	var how := {"away": [], "but": []}
	var last := ""
	for map: Dictionary in all():
		how["away"].append(dir_of(map))
		how["but"].append(map.get("mark", ""))
		last = map.get("kind", "")
	var from := "village"
	if kind == "":
		if found == 0 and all().is_empty():
			kind = "trail"
			from = "ship"
			how["near"] = Landmarks.dir_of(places.world, "ship")
			how["from"] = 11.0
			how["to"] = 21.0  # (where it is crowded the place may be 1.4 times as far)
			how["but"] = []
		else:
			var sorts := []
			var chances := PackedFloat32Array()
			for row: Array in KINDS:
				if found >= int(row[1]):
					sorts.append(row[0])
					chances.append(float(row[2]) * (0.25 if row[0] == last else 1.0) * (3.0 if found == int(row[1]) else 1.0))
			kind = sorts[rng.rand_weighted(chances)]
	var place := {}
	var more := {}
	match kind:
		"steps":
			place = _count_steps(places, rng, how, more)
		"views":
			place = _three_views(places, rng, how, more)
		"torn":
			place = _tear(places, rng, how, more)
		"night":
			for turn in 12:
				place = places.pick_by_night(rng, how)
				if place.is_empty():
					break
				var part := {}
				_night_part(places.world, part)
				if hidden_by(places.world, place["at"]) == "" and Rect2(Vector2(80.0, 120.0), SHEET - Vector2(190.0, 190.0)).has_point(_place_on(places.world, part, place["at"])):
					break
				place = {}
	if place.is_empty():
		if kind in ["steps", "views", "torn", "night"]:
			kind = "marks"
		# (Not where the drawing of a landmark would lie under the cross: it would seem to be inside.)
		for turn in 14:
			place = places.pick(rng, how)
			if place.is_empty() or hidden_by(places.world, place["at"]) == "":
				break
	if place.is_empty():
		return {}
	var map := {"kind": kind, "at": written(place["at"]), "mark": place["mark"], "sign": place["sign"], "number": rng.randi() % 9000 + 1, "from": from}
	map.merge(more)
	return map


## The landmark on whose drawing a cross at this place would come; "" if there is none.
static func hidden_by(world: Node3D, at: Vector3) -> String:
	for id: String in _marks_to_show(world):
		var there := Landmarks.dir_of(world, id)
		if world.planet.arc(there, at) < 16.0:
			var row: Array = Landmarks.LIST[id]
			var one: Rect2 = Pictures.of(row[0], 10.0, 0, 1.0, 0.32).bounds()
			var much := 0.108 * float(row[3])
			var off := _place_on(world, {"centre": there, "metre": 1.0}, at) - SHEET * 0.5
			if Rect2(one.position * much, one.size * much).grow(0.9).has_point(off):
				return id
	return ""


## The map of the great treasure: it lies on the islet in the lake.
static func make_great(places: Places) -> Dictionary:
	var world := places.world
	var middle: Vector3 = world.village(Landmarks.Home.ISLET_AT)
	var best := Vector3.ZERO
	var most := -INF
	# (The builders of the islet have kept a place open for it.)
	if ResourceLoader.exists("res://scripts/lake/islet.gd"):
		var kept: Variant = (load("res://scripts/lake/islet.gd") as GDScript).get_script_constant_map().get("DIG")
		if kept is Vector2 and not world.is_taken(places._off(middle, kept)):
			best = places._off(middle, kept)
			most = INF
	for ring: float in [0.0, 0.5, 0.9, 1.3]:
		for k in 12:
			var dir := places._off(middle, Vector2.from_angle(k * TAU / 12.0) * ring)
			if world.is_taken(dir) or not places.is_clear(dir) or world.planet.bank_distance(dir) < 0.7:
				continue
			# (Room for her and for the chest, far from the lighthouse if there is one.)
			var worth: float = minf(world.planet.bank_distance(dir), 1.6) + 0.4 * minf(world.planet.arc(dir, Landmarks.dir_of(world, "lighthouse")), 2.0)
			if worth > most:
				most = worth
				best = dir
	if best == Vector3.ZERO:
		best = middle
	return {"kind": "great", "at": written(best), "mark": "lighthouse", "sign": "stones", "number": 41, "from": "village"}


static func written(at: Vector3) -> Array:
	return [snappedf(at.x, 0.00001), snappedf(at.y, 0.00001), snappedf(at.z, 0.00001)]


static func _good_marks(world: Node3D) -> Array:
	return _marks_to_show(world).filter(func(id: String) -> bool: return int(Landmarks.LIST[id][5]) > 1)


## How long one step on a map is, in metres.
const STEP := 0.9

## So and so many steps from the edge of one landmark straight toward another.
static func _count_steps(places: Places, rng: RandomNumberGenerator, how: Dictionary, more: Dictionary) -> Dictionary:
	var world := places.world
	var marks := _good_marks(world)
	if marks.size() < 2:
		return {}
	for turn in 160:
		var from: String = marks[rng.randi() % marks.size()]
		var to: String = marks[rng.randi() % marks.size()]
		if from == to or from in how["but"]:
			continue
		var start := Landmarks.dir_of(world, from)
		var goal := Landmarks.dir_of(world, to)
		var far: float = world.planet.arc(start, goal)
		var many := rng.randi_range(6, 12)
		var walk: float = float(Landmarks.LIST[from][4]) + many * STEP
		if far > 55.0 or far < walk + float(Landmarks.LIST[to][4]) + 1.5:
			continue
		var at := start.slerp(goal, walk / far)
		if _is_alone(world, at, how) and places.is_good(at, 1.3) and places.can_come(at):
			more["steps"] = [from, to, many]
			return {"at": at, "mark": from, "sign": places.sign_for(at, rng)}
	return {}


static func _is_alone(world: Node3D, at: Vector3, how: Dictionary) -> bool:
	for other: Vector3 in how.get("away", []):
		if world.planet.arc(at, other) < 8.0:
			return false
	return true


## Three landmarks, each not far from the one before it; the treasure lies beside the last.
static func _three_views(places: Places, rng: RandomNumberGenerator, how: Dictionary, more: Dictionary) -> Dictionary:
	var world := places.world
	var marks := _good_marks(world)
	if marks.size() < 4:
		return {}
	for turn in 40:
		var last: String = marks[rng.randi() % marks.size()]
		if last in how["but"] or last == "fountain":
			continue
		var there := Landmarks.dir_of(world, last)
		var near := marks.filter(func(id: String) -> bool: return id != last and world.planet.arc(Landmarks.dir_of(world, id), there) < 46.0)
		if near.size() < 2:
			continue
		var second: String = near[rng.randi() % near.size()]
		var here := Landmarks.dir_of(world, second)
		var before := marks.filter(func(id: String) -> bool: return not id in [last, second] and world.planet.arc(Landmarks.dir_of(world, id), here) < 46.0)
		if before.is_empty():
			continue
		var free: float = Landmarks.LIST[last][4]
		for q in 24:
			# Before it or beside it on the picture, so that the drawing does not hide the cross.
			var at := places._off(there, Vector2.from_angle(rng.randf_range(-0.12, PI + 0.12)) * (free + 0.8 + 3.2 * rng.randf()))
			if _is_alone(world, at, how) and places.is_good(at, 1.2) and places.can_come(at):
				more["views"] = [before[rng.randi() % before.size()], second, last]
				return {"at": at, "mark": last, "sign": places.sign_for(at, rng)}
	return {}


## Half of the map is gone: it lies at another place, which the half she has shows her.
static func _tear(places: Places, rng: RandomNumberGenerator, how: Dictionary, more: Dictionary) -> Dictionary:
	var world := places.world
	for turn in 12:
		var place := places.pick(rng, how)
		if place.is_empty():
			return {}
		var at: Vector3 = place["at"]
		if hidden_by(world, at) != "":
			continue
		for q in 14:
			var other := places.pick(rng, {"near": at, "from": 17.0, "to": 40.0})
			if other.is_empty():
				break
			var scrap: Vector3 = other["at"]
			var middle := (at + scrap).normalized()
			var trial := {"centre": middle, "metre": 1.0}
			var apart := _place_on(world, trial, scrap) - _place_on(world, trial, at)
			if hidden_by(world, scrap) == "" and absf(apart.x) > 15.0 and absf(apart.x) > absf(apart.y) * 0.9 and _is_alone(world, scrap, how):
				more["scrap"] = written(scrap)
				more["half"] = 1 if apart.x < 0.0 else 2
				more["whole"] = false
				return place
	return {}


# ------------------------------------------------------------ how it looks

## The words of planet_map.gd for one of her maps.
static func drawing(places: Places, map: Dictionary, fine: float) -> Dictionary:
	var world := places.world
	var number := int(map.get("number", 1))
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var at := dir_of(map)
	var how := {"size": SHEET, "fine": fine, "old": 1.0, "number": number % 97, "cross": at, "sign": "sign_" + String(map.get("sign", "twigs")), "grow": 1.08}
	match String(map.get("kind", "trail")):
		"steps" when _names_landmarks(map.get("steps"), 2) and typeof(map["steps"][-1]) in [TYPE_INT, TYPE_FLOAT]:
			how["steps"] = {"from": map["steps"][0], "to": map["steps"][1], "many": clampi(int(map["steps"][2]), 1, 14)}
			how["centre"] = at
			how["metre"] = 10.0
		"views" when _names_landmarks(map.get("views"), 3):
			how["centre"] = at
			how["metre"] = 10.0
			how["frames"] = _views(places, map, at, fine)
		"torn" when dir_of(map, "scrap") != Vector3.ZERO:
			_two_halves(world, how, map, at)
			how["woods"] = true
			how["ways"] = true
		"great":
			# The whole lake: the captain's own old map, mended at last.
			how["centre"] = places._off(at, Vector2(-13.0, -7.0))
			how["metre"] = 15.0
			how["tear"] = 3
			how["woods"] = true
			how["ways"] = true
		"night":
			# All of the night town, seen by the light of the moon.
			_night_part(world, how)
			how["old"] = 0.001  # (its paints are fresh: map_roll.gdshader makes them glow)
			how["woods"] = true
			how["ways"] = true
			how["grow"] = 1.2
		"marks":
			_near_part(places, how, at, rng)
			how["woods"] = true
			how["sparse"] = 2.1
			how["doodles"] = 2
			how["ways"] = false
		_:
			_with_trail(places, how, at, String(map.get("from", "village")))
			how["woods"] = true
			how["ways"] = true
	how["show"] = _marks_to_show(world)
	# (The rocket is no landmark, it flies away; it is left out where the trail runs through it.)
	for dir: Vector3 in how.get("trail", []):
		if world.planet.arc(dir, Landmarks.dir_of(world, "rocket")) < 6.0:
			how["show"].erase("rocket")
	# The mug has stood in a corner where the cross is not.
	var cross := _place_on(world, how, at)
	var corner := Vector2(0.18 if cross.x > SHEET.x * 0.5 else 0.82, 0.24 if rng.randf() < 0.5 else 0.74)
	how["ring"] = SHEET * corner + Vector2(rng.randf_range(-40.0, 40.0), rng.randf_range(-30.0, 30.0))
	# The compass stands in the corner that is farthest from the cross.
	var best := cross
	for x: float in [0.095, 0.905]:
		for y: float in [0.15, 0.85]:
			var spot := SHEET * Vector2(x, y)
			var free := true
			for id: String in how["show"]:
				var foot := _place_on(world, how, Landmarks.dir_of(world, id))
				free = free and Rect2(spot - Vector2(105.0, 60.0), Vector2(210.0, 210.0)).has_point(foot) == false
			if free and spot.distance_to(cross) > best.distance_to(cross):
				best = spot
	if best == cross:
		best = Vector2(-300.0, 0.0)
	how["compass"] = best
	if how.has("frames") or how.has("steps"):
		how["ring"] = Vector2(SHEET.x * 0.44, SHEET.y * (0.94 if how.has("frames") else 0.24))
		how["compass"] = Vector2(-1.0, 0.0)
	return how


static func _night_part(world: Node3D, how: Dictionary) -> void:
	how["centre"] = world.night(Vector2(0.0, 2.6))
	how["metre"] = 11.6
	how["night"] = true


## Are the first `many` things in a list from a save names of landmarks?
static func _names_landmarks(list: Variant, many: int) -> bool:
	if not list is Array or list.size() < many:
		return false
	for k in many:
		if not list[k] is String or not Landmarks.LIST.has(list[k]):
			return false
	return true


## Three small maps, each with one landmark as large as life can be; the last one with the cross.
static func _views(places: Places, map: Dictionary, at: Vector3, fine: float) -> Array:
	var world := places.world
	var frames := []
	var high := 416.0
	var left := 62.0
	for k in 3:
		var wide: float = [244.0, 244.0, 296.0][k]
		var id: String = map["views"][k]
		var there := Landmarks.dir_of(world, id)
		var one: Rect2 = Pictures.of(Landmarks.LIST[id][0], 10.0, 0, 1.0, 0.2).bounds()
		var last := k == 2
		# (So large that it fills the picture well; with the cross there must be room for both.)
		var large := 10.0 * minf(wide * 0.86 / one.size.x, high * (0.62 if last else 0.66) / one.size.y)
		var small := {"size": Vector2(wide, high), "fine": fine, "old": 0.45, "clean": true, "number": int(map.get("number", 1)) % 90 + k, "show": [id], "woods": true, "ways": true, "centre": there, "metre": 13.0,
				"middle": Vector2(wide * 0.5, high * 0.80)}
		if last:
			var trial := {"centre": there, "metre": 1.0}
			var off := _place_on(world, trial, at) - SHEET * 0.5
			var metre := clampf(minf((wide * 0.5 - 42.0) / maxf(absf(off.x) * 0.5, 1.0), 110.0 / maxf(off.y + 1.0, 1.0)), 11.0, 20.0)
			# The drawing whole on the picture, and the cross too.
			large = minf(large, 10.0 * 2.0 * maxf(wide * 0.5 - absf(off.x) * metre * 0.5 - 10.0, wide * 0.30) / one.size.x)
			var half := one.size.x * large * 0.05
			var stands := clampf(wide * 0.5 - off.x * metre * 0.5, half + 10.0, wide - half - 10.0)
			var room := (wide - 46.0 - stands) if off.x > 0.0 else stands - 46.0
			metre = clampf(room / maxf(absf(off.x), 0.1), 7.0, metre)
			small["metre"] = metre
			small["middle"] = Vector2(stands, high * 0.64)
			small["cross"] = at
			small["sign"] = "sign_" + String(map.get("sign", "twigs"))
			large = minf(large, maxf(metre, 11.0) * 1.7)
		small["grow"] = large / (float(small["metre"]) * float(Landmarks.LIST[id][3]))
		frames.append([Rect2(Vector2(left, 78.0 + (9.0 if k == 1 else 0.0)), Vector2(wide, high)), small])
		left += wide + 26.0
	return frames


## The scrap on the half she has, the cross on the other one.
static func _two_halves(world: Node3D, how: Dictionary, map: Dictionary, at: Vector3) -> void:
	var scrap := dir_of(map, "scrap")
	how["centre"] = (at + scrap).normalized()
	how["metre"] = 1.0
	var apart := (_place_on(world, how, scrap) - _place_on(world, how, at)).abs()
	how["metre"] = clampf(minf((SHEET.x - 330.0) / maxf(apart.x, 1.0), (SHEET.y - 260.0) / maxf(apart.y, 1.0)), 8.0, 17.0)
	if map.get("whole") == true:
		how["tear"] = 3
	else:
		how["tear"] = 2 if int(map.get("half", 1)) == 2 else 1
		how["scrap"] = scrap


## The landmarks of which it is certain where they stand.
static func _marks_to_show(world: Node3D) -> Array:
	var list := []
	for id: String in Landmarks.LIST:
		if Landmarks.sure(world, id):
			list.append(id)
	return list


## Where a place would come on a sheet that is not drawn yet.
static func _place_on(world: Node3D, how: Dictionary, dir: Vector3) -> Vector2:
	var middle: Vector3 = how["centre"]
	var planet: Node3D = world.planet
	var south: Vector3 = (planet.plaza_south - middle * planet.plaza_south.dot(middle)).normalized()
	var east: Vector3 = middle.cross(south).normalized()
	var along := dir - middle * dir.dot(middle)
	if along.length() < 0.00001:
		return SHEET * 0.5
	along = along.normalized()
	return SHEET * 0.5 + Vector2(along.dot(east), along.dot(south)) * float(planet.arc(middle, dir)) * float(how["metre"])


## A part of the planet with the way from the village (or from the ship) to the cross, all of it in sight.
static func _with_trail(places: Places, how: Dictionary, at: Vector3, from: String) -> void:
	var world := places.world
	var start := Landmarks.dir_of(world, "ship") if from == "ship" else world.planet.plaza_dir as Vector3
	var trail := places.way(start, at)
	if trail.size() < 2:
		trail = [start, at]
	# It begins beside the fountain, or the ship, and not in it.
	while trail.size() > 4 and world.planet.arc(trail[0], start) < 3.4:
		trail.remove_at(0)
	while trail.size() > 4 and world.planet.arc(trail[-1], at) < 1.6:
		trail.remove_at(trail.size() - 1)
	how["trail"] = trail
	var middle := (start + at).normalized()
	how["centre"] = middle
	how["metre"] = 1.0
	var box := Rect2(_place_on(world, how, at), Vector2.ZERO)
	box = box.expand(_place_on(world, how, start))
	for dir in trail:
		box = box.expand(_place_on(world, how, dir))
	# (Room for the drawings above, and for the burnt edges.)
	var room := Vector2(SHEET.x - 250.0, SHEET.y - 230.0)
	how["metre"] = clampf(minf(room.x / maxf(box.size.x, 1.0), room.y / maxf(box.size.y, 1.0)), 6.4, 17.0)
	var off := box.get_center() - SHEET * 0.5 + Vector2(0.0, -2.0)
	how["centre"] = places._off(middle, off)


## The country round the cross, which is not in the middle, with as many landmarks as there is room for.
static func _near_part(places: Places, how: Dictionary, at: Vector3, rng: RandomNumberGenerator) -> void:
	var world := places.world
	var best := -1.0
	for turn in 26:
		var metre := 17.0 if turn < 14 else 13.0
		var off := Vector2(rng.randf_range(-1.0, 1.0) * (SHEET.x * 0.5 - 150.0), rng.randf_range(-0.9, 1.0) * (SHEET.y * 0.5 - 120.0)) / metre
		var middle := places._off(at, off)
		var trial := {"centre": middle, "metre": metre}
		var worth := 0.0
		for id: String in Landmarks.LIST:
			if Landmarks.sure(world, id):
				var spot := _place_on(world, trial, Landmarks.dir_of(world, id))
				if Rect2(Vector2(95.0, 165.0), SHEET - Vector2(190.0, 215.0)).has_point(spot):
					worth += 1.0 + float(Landmarks.LIST[id][5])
		worth = minf(worth, 11.0) + (3.0 if turn < 14 else 0.0) - 1.2 * (off.length() * metre / 480.0)
		if worth > best:
			best = worth
			how["centre"] = middle
			how["metre"] = metre
