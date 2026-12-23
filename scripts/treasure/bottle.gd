extends Node3D
## A message in a bottle, by turns on the shore of the lake and by the river that runs past the village: it rocks at the edge of the water and glints now and then,
## and in it is a treasure map. The first one lies there when she has dug up her first treasure, a new one
## comes when she has dug up two more. While she has five maps there is none.

const Tools := preload("res://scripts/treasure/tools.gd")
const Maps := preload("res://scripts/treasure/maps.gd")
const Noises := preload("res://scripts/treasure/noises.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Home := preload("res://scripts/home_planet.gd")

const SIZE := 1.5
const EACH := 2

var hunt: Node3D
var world: Node3D
var dir := Vector3.UP

var _bottle: Node3D
var _rest := Transform3D.IDENTITY
var _time := 0.0
var _look := 0.0
var _glint := 3.0
var _taken := false
var _water := Vector3.UP       # which way the water is


static func lay(of_world: Node3D, of_hunt: Node3D) -> Node3D:
	var one := new()
	one.name = "Bottle"
	one.world = of_world
	one.hunt = of_hunt
	one.visible = false
	of_hunt.add_child(one)
	return one


func _ready() -> void:
	add_to_group("interactable")


## A new bottle, where it lies now. (Not in _ready(): horizon.gd looks through everything once when the planet is ready, would
## think that it is in the middle of the planet, and would never let it be drawn.)
func _make() -> void:
	if _bottle != null:
		_bottle.queue_free()
	_bottle = Tools.bottle()
	_bottle.scale = Vector3.ONE * SIZE
	add_child(_bottle)


## True when there should be one.
func is_time() -> bool:
	var last: Variant = Game.extra.get("washed", -1)
	var after: int = int(last) if typeof(last) in [TYPE_INT, TYPE_FLOAT] else -1
	return hunt.digs() >= (1 if after < 0 else after + EACH) and Maps.all().size() < Maps.MOST


## The first lies by the bathing beach; the others come by turns down the river and to the beach.
func _by_river() -> bool:
	return Game.extra.has("washed") and int(Game.extra.get("bottles", 0)) % 2 == 1


## At the edge of the water, where she can walk to it.
func _find_place() -> bool:
	return _by_river() and _find_by_river() or _find_on_beach()


## On the slope of a bank, just over the water, near the paths and the bridges.
func _find_by_river() -> bool:
	var best := INF
	var course: Array = world.planet.river_course
	for k in range(1, course.size()):
		var steps := maxi(1, int(world.planet.arc(course[k - 1], course[k]) / 1.2))
		for step in steps:
			var middle: Vector3 = (course[k - 1] as Vector3).slerp(course[k], float(step) / steps)
			var home: float = world.planet.arc(middle, world.village(Vector2.ZERO))
			if home > 48.0 or _by_pool(middle):  # (not in the ponds at its ends, where one fishes)
				continue
			var ahead: Vector3 = ((course[k] as Vector3) - course[k - 1])
			var side: Vector3 = middle.cross(ahead).normalized()
			for way: float in [-1.0, 1.0]:
				# From the grass down to where the water begins, and one step back.
				var far := 3.2
				while far > 0.5 and not world.planet.is_water((middle + side * way * far / world.planet.ground_radius).normalized()):
					far -= 0.1
				var at: Vector3 = (middle + side * way * (far + 0.22) / world.planet.ground_radius).normalized()
				if world.is_taken(at) or world.planet.is_water(at) or not hunt.places.can_come((middle + side * way * 3.6 / world.planet.ground_radius).normalized()) or not _is_quiet(at):
					continue
				var path: float = world.planet.path_distance(at)
				var worth := home * 0.3 + maxf(0.0, path - 3.0) * 1.5 + (8.0 if path < 2.2 else 0.0)
				if worth < best:
					best = worth
					dir = at
					_water = middle
	return best < INF


func _by_pool(at: Vector3) -> bool:
	for pool: Array in world.planet._pools:
		if (at - (pool[0] as Vector3)).length() * world.planet.ground_radius < float(pool[1]) + 5.0:
			return true
	return false


func _find_on_beach() -> bool:
	_water = world.village(Home.LAKE_AT)
	var middle: Vector3 = world.village(Home.BEACH_AT)
	var good := []
	for east in range(-15, 16):
		for south in range(-15, 16):
			var at: Vector3 = hunt.places._off(middle, Vector2(east, south) * 0.45)
			var edge: float = world.planet.bank_distance(at)
			if edge < 0.05 or edge > 0.45 or world.is_taken(at) or not hunt.places.can_come(at):
				continue
			good.append([world.planet.arc(at, middle) + 3.0 * absf(edge - 0.2), at])
	good.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for room: float in [2.4, 1.7, 1.2]:
		for one: Array in good:
			dir = one[1]
			if _is_quiet(dir, room):
				return true
	if not good.is_empty():
		dir = good[0][1]
	return not good.is_empty()


## Nothing else to do just there (a sand castle, somebody on a towel): the button is for the bottle.
func _is_quiet(at: Vector3, room := 2.4) -> bool:
	var point: Vector3 = world.global_position + world.planet.ground_point(at)
	for other: Node in get_tree().get_nodes_in_group("interactable"):
		if other == self or not other is Node3D:
			continue
		if (other as Node3D).global_position.distance_to(point) < room or other.has_method("reach_distance") and other.reach_distance(point) < room * 0.66:
			return false
	return true


func _process(delta: float) -> void:
	if _taken:
		return
	_look -= delta
	if _look <= 0.0:
		_look = 1.5
		var time := is_time()
		if time and not visible and hunt.places.ready and _find_place():
			# (It comes while nobody looks.)
			if world.player.global_position.distance_to(world.global_position + world.planet.ground_point(dir)) > 14.0 or hunt.digging == null and world.space.here != world:
				_rest = Transform3D(world.planet.upright_basis(dir, _water), world.global_position + world.planet.ground_point(dir))
				global_transform = _rest
				visible = true
				_make()
		elif not time:
			visible = false
	if not visible or world.player.global_position.distance_to(global_position) > 30.0:
		return
	_time += delta
	# A small wave lifts it, turns it a little and lets it down again.
	var wave := maxf(0.0, sin(_time * 1.15)) * (0.7 + 0.3 * sin(_time * 0.37))
	_bottle.position = Vector3(0.0, 0.080 + 0.035 * wave, 0.03 * wave)
	_bottle.rotation = Vector3(0.35 * wave, 0.45 + 0.16 * sin(_time * 1.15 - 0.7), 0.16 + 0.05 * wave)
	_glint -= delta
	if _glint <= 0.0:
		_glint = 5.5
		Puffs.stars(world, global_transform * Vector3(0.0, 0.18, 0.0), global_basis.y.normalized())


func reach_distance(from: Vector3) -> float:
	if _taken or not visible or hunt.digging != null or world.space.here != world:
		return INF
	var far := from.distance_to(global_position)
	return maxf(0.0, far * 0.4 - 0.2) if far < 1.9 else INF  # (shells and castles come after it)


func prompt() -> String:
	return "[E]  Avaa pullo"


## Pop goes the cork, the map comes out, and she sees it at once.
func interact(_who: Node) -> void:
	var map: Dictionary = hunt.give_map()
	if map.is_empty():
		return
	Game.extra["washed"] = hunt.digs()
	Game.extra["bottles"] = int(Game.extra.get("bottles", 0)) + 1
	Game.save_game()
	_taken = true
	Noises.play("pop_up", -5.0, 1.3)
	world.player.girl.react("hands")
	var tween := create_tween()
	tween.tween_property(_bottle, "position", Vector3(0.0, 0.75, 0.0), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_bottle, "rotation", Vector3(0.0, 0.4, 1.35), 0.45)
	tween.tween_callback(func() -> void:
		Puffs.stars(world, _bottle.global_position, global_basis.y.normalized())
		Noises.play("paper", -5.0, 1.1))
	tween.tween_interval(0.35)
	tween.tween_property(_bottle, "scale", Vector3.ONE * 0.001, 0.15)
	tween.tween_callback(func() -> void:
		visible = false
		_taken = false
		if not Game.ui_open and world.space.here == world:
			hunt.look_at_maps())
