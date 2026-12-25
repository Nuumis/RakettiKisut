extends "res://scripts/treasure.gd"
## Digging on the ten other planets. She can dig anywhere on soft ground with the captain's spade (△), and finds the same
## funny things as at home. On each planet there are also four places with a sign and the captain's flag, and in each of
## them a small chest: a few coins, and a thing that is found only on that planet (far_finds.gd). The sparks, her ears and
## the digging itself are those of the treasure hunt at home (treasure.gd); there are no maps here.
##
##     add_part(FarDigs.new(), "Digs")        near the end of a planet's _ready()
##
## The four places are chosen anew on each real day, when she is there, in good open ground. Where they are and which of
## them she has dug is in Game.extra["far_digs"] = {"6": {"day": "2026-12-24", "at": [[x, y, z], ...], "dug": [0, 2]}}.

const Finds := preload("res://scripts/far/far_finds.gd")
const KEPT := "far_digs"
const MANY := 4
## From where the rocket stands when it comes: how near and how far each of the four lies. One is soon found.
const ZONES := [[8.0, 22.0], [16.0, 42.0], [28.0, 70.0], [40.0, 120.0]]
## The same on the island of the water planet.
const ISLAND := [[4.0, 24.0], [4.0, 24.0], [4.0, 24.0], [4.0, 24.0]]
## Metres between two of them, and from the rocket.
const APART := 9.0
const ISLAND_APART := 5.0
const FROM_ROCKET := 5.0
## After so many looks in vain there are fewer than four today.
const TRIES := 6000

## The number of the planet, 2 to 11.
var number := 0

var _dice: RandomNumberGenerator
var _tried := 0
var _day := ""
var _found: Array[Vector3] = []


func _ready() -> void:
	name = "Digs"
	number = world.space.lands.find(world) + 1
	rng.randomize()
	_caller("treasure_spade", dig)


## (She has just come here: what is solid is where it belongs only after a moment.)
func _notification(what: int) -> void:
	if what == NOTIFICATION_ENABLED:
		_look_again = 0.6


func _process(delta: float) -> void:
	_look_again -= delta
	if _look_again <= 0.0 and digging == null:
		_look_again = 0.05 if _dice != null else 1.5
		_keep_spots()
	_feel(delta)


# ------------------------------------------------------------ the four places of today

## What is kept of this planet, whole, whatever there was in the saved game; {} when it is not of today.
func today() -> Dictionary:
	var all: Variant = Game.extra.get(KEPT)
	var mine: Variant = all.get(str(number)) if all is Dictionary else null
	if not mine is Dictionary or not mine.get("day") is String or mine["day"] != Time.get_date_string_from_system():
		return {}
	if not mine.get("at") is Array or not mine.get("dug") is Array or (mine["at"] as Array).size() > MANY:
		return {}
	for at: Variant in mine["at"]:
		if not at is Array or at.size() != 3 or not at.all(func(one: Variant) -> bool: return typeof(one) in [TYPE_FLOAT, TYPE_INT]) \
				or absf(Vector3(at[0], at[1], at[2]).length() - 1.0) > 0.01:
			return {}
	return mine


func _has_dug(mine: Dictionary, k: int) -> bool:
	return (mine["dug"] as Array).any(func(one: Variant) -> bool: return typeof(one) in [TYPE_FLOAT, TYPE_INT] and int(one) == k)


func _keep_spots() -> void:
	var mine := today()
	if mine.is_empty():
		for k: int in _spots.keys():
			_spots[k].go()
		_spots.clear()
		_choose()
		return
	for k in (mine["at"] as Array).size():
		var at: Array = mine["at"][k]
		var dir := Vector3(at[0], at[1], at[2]).normalized()
		if _spots.has(k) or _has_dug(mine, k) or not soft_ground(dir):
			# (She may have built a house on it since: then it is not there.)
			if _spots.has(k) and not _has_dug(mine, k) and not world.may_walk(dir):
				_spots[k].go()
				_spots.erase(k)
			continue
		var spot := FarSpot.new()
		spot.hunt = self
		spot.map = {"number": k, "sign": ["twigs", "stones", "flowers"][k % 3]}
		spot.dir = dir
		_spots[k] = spot
		add_child(spot)


## Looks for them, a little in each frame; when all are found they are written down.
func _choose() -> void:
	var day := Time.get_date_string_from_system()
	if _dice == null or _day != day:
		_day = day
		_dice = RandomNumberGenerator.new()
		_dice.seed = hash("%s %d" % [day, number])
		_tried = 0
		_found.clear()
	var until := Time.get_ticks_usec() + 2500
	while _found.size() < MANY and _tried < TRIES and Time.get_ticks_usec() < until:
		for k in 6:
			_tried += 1
			var dir := _anywhere(_found.size())
			if _is_good(dir):
				_found.append(dir)
				break
	if _found.size() < MANY and _tried < TRIES:
		return
	var all: Variant = Game.extra.get(KEPT)
	if not all is Dictionary:
		all = {}
	var at := []
	for dir in _found:
		at.append([snappedf(dir.x, 0.00001), snappedf(dir.y, 0.00001), snappedf(dir.z, 0.00001)])
	all[str(number)] = {"day": day, "at": at, "dug": []}
	Game.extra[KEPT] = all
	_dice = null


## Some place in the zone of the one that is wanted next.
func _anywhere(k: int) -> Vector3:
	if world.has_method("on_side"):  # the cube: two on the side where she lands, the others on other sides
		return world.on_side(0 if k < 2 else _dice.randi_range(1, 5), Vector2(_dice.randf_range(-15.5, 15.5), _dice.randf_range(-15.5, 15.5)))
	var zone: Array = (ISLAND if world.planet.island_radius > 0.0 else ZONES)[k]
	var a := _dice.randf() * TAU
	var home: Vector3 = world.rocket_home()
	var east: Vector3 = home.cross(world.planet.plaza_south).normalized()
	return world.planet.offset_dir(home, east, east.cross(home), Vector2(cos(a), sin(a)) * sqrt(_dice.randf_range(zone[0] * zone[0], zone[1] * zone[1])))


## Flat, open and soft, not in anybody's way and not beside another one.
func _is_good(dir: Vector3) -> bool:
	var planet: Node3D = world.planet
	var island: bool = planet.island_radius > 0.0
	if planet.path_distance(dir) < 1.6 or planet.bank_distance(dir) < 1.2 or planet.track_distance(dir) < 2.0 or not world.may_walk(dir):
		return false
	if "maze" in world and planet.arc(dir, planet.plaza_dir) > world.GARDEN - 1.0 and not world.maze.in_passage(dir, 1.6):
		return false
	if world.has_method("round_dir") and planet.path_distance(dir) > 13.0:
		return false  # (the winter planet: not far from the way through the dark)
	for other: Vector3 in _found:
		if planet.arc(dir, other) < (ISLAND_APART if island else APART):
			return false
	var rocket: Vector3 = world.space.rocket.global_position - world.global_position
	if planet.arc(dir, world.rocket_home()) < FROM_ROCKET - 1.5 or planet.ground_point(dir).distance_to(rocket) < FROM_ROCKET:
		return false
	var here: Vector3 = planet.ground_point(dir)
	var up: Vector3 = planet.up_at(here)
	var frame: Basis = planet.upright_basis(dir, planet.plaza_south)
	for k in 8:
		var beside: Vector3 = (here + frame * Vector3(cos(k * TAU / 8.0), 0.0, sin(k * TAU / 8.0)) * 1.3).normalized()
		if absf((planet.ground_point(beside) as Vector3 - here).dot(up)) > 0.26 or world.is_taken(beside) or not world.may_walk(beside):
			return false
	for place: Node3D in get_tree().get_nodes_in_group("keep_clear"):
		if world.is_ancestor_of(place) and place.global_position.distance_to(here + world.global_position) < 1.2 + float(place.get_meta("radius")):
			return false
	return soft_ground(dir)


## Is it ground one can dig in, open and soft?
func soft_ground(dir: Vector3) -> bool:
	var planet: Node3D = world.planet
	if planet.path_distance(dir) < 0.9 or planet.bank_distance(dir) < 0.5 or planet.track_distance(dir) < 1.6 or world.is_taken(dir):
		return false
	if "blocks" in world and world.blocks.is_taken(dir) or "track" in world and world.track.distance(dir) < world.track.SKIRT + 0.8:
		return false
	return Places.is_clear_on(world, dir)


func is_dark(dir: Vector3) -> bool:
	return world.always < 0.7 if world.always >= 0.0 else world.has_method("round_dir") or dir.dot(world.sun_dir) < 0.1


# ------------------------------------------------------------ digging

## △ with the spade: the chest if she is beside a sign, or else a hole where she stands.
func dig() -> void:
	var player: Node3D = world.player
	if digging != null or player == null or player.riding or player.swimming or player.indoors or not player.girl.on_floor or world.space.here != world:
		return
	var is_near := nearest()
	if is_near[1] < DIGS + 0.4:
		dig_up(is_near[0])
		return
	var at: Vector3 = player.global_position - world.global_position
	var up: Vector3 = world.planet.up_at(at)
	var ahead: Vector3 = player.facing
	var spot := (at + (ahead - up * ahead.dot(up)).normalized() * Dig.STAND).normalized()
	# (High up on a cat tree, a roof or a rock there is no ground under her feet.)
	if (at - world.planet.ground_point(at.normalized()) as Vector3).dot(up) > 0.5 or not soft_ground(spot):
		Noises.play("tok", -9.0, 1.7)
		return
	_dig_there(spot, _something_funny())
	if _last_wrong == "mole" and is_near[0] != null and is_near[1] < 45.0:
		digging.point_at = is_near[0].dir
	add_child(digging)


func dig_up(spot: Spot) -> void:
	var player: Node3D = world.player
	var mine := today()
	if digging != null or player.riding or not player.girl.on_floor or mine.is_empty():
		return
	# It is hers from the first stroke on, so that nothing can be lost.
	var id := Finds.on_planet(number)
	(mine["dug"] as Array).append(int(spot.map["number"]))
	Game.add(id)
	_dig_there(spot.dir, "chest")
	digging.treasure = id
	digging.coins = rng.randi_range(4, 9)
	digging.chest_colors = Finds.CHESTS[number]
	Game.save_game()
	spot.go()
	_spots.erase(int(spot.map["number"]))
	digging.finished.connect(func() -> void: found.emit(id))
	add_child(digging)


## The same sign as at home, on ground where up may be another way than away from the middle.
class FarSpot extends Spot:
	func _ready() -> void:
		add_to_group("interactable")
		var world: Node3D = hunt.world
		var planet: Node3D = world.planet
		var foot: Vector3 = planet.ground_point(dir)
		frame = Transform3D(planet.upright_basis(dir, planet.plaza_dir), world.global_position + foot)
		global_transform = frame
		_put(Tools.sign_of(String(map["sign"])), Vector3(hunt.BESIDE, 0.0, 0.0), 0.0)
		_pole = Tools.pole(hunt.is_dark(dir))
		_put(_pole, Vector3(float(hunt.BESIDE) + 0.42, 0.0, -0.30), 0.35)

	func _put(node: Node3D, at: Vector3, turn: float) -> void:
		var planet: Node3D = hunt.world.planet
		var there: Vector3 = (frame * at - hunt.world.global_position).normalized()
		add_child(node)
		node.global_transform = Transform3D(frame.basis * Basis(Vector3.UP, turn), hunt.world.global_position + planet.ground_point(there))
