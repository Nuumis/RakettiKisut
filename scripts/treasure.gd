extends Node3D
## The treasure hunt: she has a paper map with a red cross (treasure/maps.gd, ui_map.gd), finds the
## place by the landmarks, sees the sign in the grass (crossed twigs, a ring of stones, blue
## flowers), her ears twitch, sparks rise from the ground, and she digs (treasure/dig.gd).
## The maps come from Kapteeni Kajuutta (treasure/captain.gd), out of bottles and from others:
##
##     var hunt: Node3D = world.get_node("Treasure")
##     hunt.give_map() -> Dictionary      a new map in her pocket ({}: she has five already)
##     hunt.found.connect(…)              found(treasure_id) after each chest
##     hunt.dig()                         she digs where she stands (△ with the spade)
##
## Anybody may ask from anywhere, on any planet: get_tree().call_group("treasure_hunt", "give_map").
##
## On the other planets there are no maps, but she digs there too: far/far_digs.gd is this same script with other places.

const Places := preload("res://scripts/treasure/places.gd")
const Maps := preload("res://scripts/treasure/maps.gd")
const Treasures := preload("res://scripts/treasures.gd")
const Tools := preload("res://scripts/treasure/tools.gd")
const Dig := preload("res://scripts/treasure/dig.gd")
const Noises := preload("res://scripts/treasure/noises.gd")
const Ship := preload("res://scripts/treasure/ship.gd")
const Home := preload("res://scripts/home_planet.gd")
const Bottle := preload("res://scripts/treasure/bottle.gd")
const Feast := preload("res://scripts/treasure/feast.gd")
const Wonders := preload("res://scripts/treasure/wonders.gd")
const Sets := preload("res://scripts/clothes_sets.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")

const Captain := preload("res://scripts/treasure/captain.gd")
## How often there is one more map at the bottom of a chest (when she has no other).
const ANOTHER := 0.45

signal found(treasure: String)

## Metres from the treasure: her ears twitch, sparks rise, she can dig it up.
const FEELS := 6.0
const SPARKS := 4.5
const DIGS := 2.2
## The sign lies this far east of the treasure, as it is drawn on the map.
const BESIDE := 0.82

const CHESTS := {
	"king": {"wood": [Color("b5404a"), Color("7e2732")], "wood2": [Color("a23440"), Color("6e1f2b")]},
	"space": {"wood": [Color("7468a8"), Color("4c4279")], "wood2": [Color("675b99"), Color("433a6c")], "iron": [Color("c9d6e2"), Color("8a9aae")]},
	"toys": {},
	"sea": {"wood": [Color("4f93a0"), Color("2f6675")], "wood2": [Color("44848f"), Color("295a68")]},
	"forest": {"wood": [Color("5f8f57"), Color("3e6641")], "wood2": [Color("54814d"), Color("365a3a")], "iron": [Color("d9a441"), Color("9c6c28")]},
}
## What lies in a wrong place, how likely it is.
const WRONG := {"worm": 1.0, "boot": 0.8, "potato": 0.9, "mole": 0.9, "": 0.35}

## The planet that this belongs to (set before _ready()).
var world: Node3D
var places: Places
var rng := RandomNumberGenerator.new()
var digging: Dig
var ship: Node3D
var bottle: Node3D
var wonders: Node3D

var _spots := {}          # number of a map -> Spot
var _look_again := 0.0
var _sparks: Array = []
var _next_spark := 0.0
var _hum := 0.0
var _felt: Spot
var _last_wrong := ""


func _ready() -> void:
	name = "Treasure"
	add_to_group("treasure_hunt")
	rng.randomize()
	places = Places.new(world)
	var there: Vector3 = world.village(Home.SHIP_AT)
	ship = Ship.lay(world, self, world.around(Home.SHIP_AT, Vector2(-0.8, 0.3)), world.village(Home.PLAYGROUND_AT))
	world.horizon.watch(ship, there, 5.5, 7.6)
	bottle = Bottle.lay(world, self)
	wonders = Wonders.lay(world, self)
	if Game.extra.get("statue") is Dictionary:
		# (When everything else stands in its place.)
		(func() -> void: Feast.statue_for(world, Game.extra["statue"])).call_deferred()
	_caller("treasure_spade", dig)
	_caller("treasure_maps", look_at_maps)


## The little stars that rise from the ground. (Made when they are needed first: what is there when the planet is built is hidden
## and shown by horizon.gd as well.)
func _make_sparks() -> void:
	var spark := Mat.glow(Color("ffe08a"))
	var star := Build.star(4, 0.115, 0.034)
	for k in 14:
		var one := Build.plate(self, star, 0.012, spark, Vector3.ZERO, Vector3.ZERO, 0.001)
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		one.visible = false
		_sparks.append([one, -1.0, Vector3.ZERO, 0.0])


## Something in the action bar asks its group to "call_here": one small node for each.
func _caller(group: String, what: Callable) -> void:
	var one := Caller.new()
	one.what = what
	one.add_to_group(group)
	add_child(one)


class Caller extends Node:
	var what: Callable

	func call_here() -> void:
		if can_process():
			what.call()


func _process(delta: float) -> void:
	if not places.ready:
		places.prepare(1200)
		return
	_look_again -= delta
	if _look_again <= 0.0:
		_look_again = 0.4
		_keep_spots()
	_feel(delta)


# ------------------------------------------------------------ the maps

## A new map in her pocket, and what she needs with it. {} if she has five already.
func give_map(kind := "") -> Dictionary:
	if Maps.all().size() >= Maps.MOST:
		return {}
	var map := Maps.make_new(places, rng, digs(), kind)
	if map.is_empty() or not Maps.add(map):
		return {}
	for thing: String in ["map_case", "spade"]:
		if not Game.has(thing):
			Game.add(thing)
	Game.changed.emit()
	Game.save_game()
	_look_again = 0.0
	return map


## The last map of all: the great treasure of the cat king. (She has it only once.)
func give_great() -> Dictionary:
	places.finish()
	var map := Maps.make_great(places)
	if not Maps.add(map):
		return {}
	Game.save_game()
	_look_again = 0.0
	return map


## How far she is with the great treasure: 0 not yet, 1 she has its map, 2 it is found.
func great() -> int:
	if Game.extra.get("statue") is Dictionary:
		return 2
	return 1 if Maps.all().any(func(map: Dictionary) -> bool: return map.get("kind") == "great") else 0


## How many treasures she has dug up.
func digs() -> int:
	var many: Variant = Game.extra.get("digs", 0)
	return int(many) if typeof(many) in [TYPE_INT, TYPE_FLOAT] else 0


## △ with the maps: the last one she got, or the planet when she has none.
func look_at_maps() -> void:
	Game.page_requested.emit("res://scripts/ui_map.gd", {"treasure": Maps.all().size() - 1} if not Maps.all().is_empty() else {})


## A torn map of which she has only one half yet.
func _is_half(map: Dictionary) -> bool:
	return map.get("kind") == "torn" and map.get("whole") != true and Maps.dir_of(map, "scrap") != Vector3.ZERO


## There is a sign in the grass for each of her maps, and for no others.
func _keep_spots() -> void:
	var here := {}
	for map: Dictionary in Maps.all():
		var number := int(map.get("number", 0))
		here[number] = true
		if _spots.has(number) or digging != null:
			continue
		var at := Maps.dir_of(map)
		if _is_half(map):
			at = Maps.dir_of(map, "scrap")
			var half := Scrap.new()
			half.hunt = self
			half.map = map
			half.dir = at
			_spots[number] = half
			add_child(half)
			continue
		if map.get("kind") != "great" and not places.is_good(at, 1.2):
			# Something stands there today: it lies in the nearest good place instead.
			var by_night := places.is_night(at)
			var other := places.pick_by_night(rng, {"near": at, "to": 9.0}) if by_night else places.pick(rng, {"near": at, "from": 0.0, "to": 9.0})
			if other.is_empty():
				other = places.pick_by_night(rng) if by_night else places.pick(rng)
			if other.is_empty():
				continue
			at = other["at"]
			if map.get("kind") in ["steps", "views"]:
				map["kind"] = "marks"
			map["at"] = [snappedf(at.x, 0.00001), snappedf(at.y, 0.00001), snappedf(at.z, 0.00001)]
			map["mark"] = other["mark"]
		var spot := Spot.new()
		spot.hunt = self
		spot.map = map
		spot.dir = at
		_spots[number] = spot
		add_child(spot)
	for number: int in _spots.keys():
		if not here.has(number) and (digging == null or digging.spot != _spots[number].dir):
			_spots[number].go()
			_spots.erase(number)


## The spot nearest to her: [Spot, metres]; [null, INF] when she has no map or is not here.
func nearest() -> Array:
	var best: Spot
	var near := INF
	var player: Node3D = world.player
	if player == null or world.space.here != world:
		return [null, INF]
	var at := (player.global_position - world.global_position).normalized()
	for spot: Spot in _spots.values():
		var far: float = world.planet.arc(at, spot.dir)
		if far < near:
			near = far
			best = spot
	return [best, near]


# ------------------------------------------------------------ close to it

func _feel(delta: float) -> void:
	var is_near := nearest()
	var spot: Spot = is_near[0]
	var far: float = is_near[1]
	var player: Node3D = world.player
	var walks: bool = spot != null and digging == null and not player.riding and not player.swimming and not Game.ui_open
	if far > FEELS + 1.5 or spot != _felt:
		_felt = null
	if walks and far < FEELS and _felt == null:
		_felt = spot
		_twitch(player.girl)
	# Tiny sparks out of the ground, more of them the nearer she is.
	_next_spark -= delta
	if spot != null and far < SPARKS and digging == null and _next_spark <= 0.0:
		if _sparks.is_empty():
			_make_sparks()
		_next_spark = lerpf(0.055, 0.22, far / SPARKS)
		for one: Array in _sparks:
			if one[1] < 0.0:
				one[1] = 0.0
				var a := rng.randf() * TAU
				one[2] = Vector3(cos(a), 0.0, sin(a)) * rng.randf_range(0.02, 0.30)
				one[3] = rng.randf_range(0.65, 1.1)
				break
	for one: Array in _sparks:
		if one[1] < 0.0:
			continue
		one[1] += delta * one[3]
		var node: Node3D = one[0]
		if one[1] >= 1.0 or spot == null:
			one[1] = -1.0
			node.visible = false
			continue
		var k: float = one[1]
		node.visible = true
		node.global_transform = Transform3D(Basis(spot.frame.basis.y, k * 3.0) * spot.frame.basis, spot.frame * (Vector3(one[2]) + Vector3(0.02 * sin(k * 9.0), 0.04 + 0.95 * k, 0.0)))
		node.scale = Vector3.ONE * (sin(k * PI) * 1.1 + 0.02)
	if walks and far < SPARKS and Controls.last_pad >= 0:
		_hum -= delta
		if _hum <= 0.0:
			_hum = 0.55
			Input.start_joy_vibration(Controls.last_pad, 0.0, lerpf(0.30, 0.10, far / SPARKS), 0.14)


## Her ears flap and she looks down at the grass: a second only, and she may walk on.
func _twitch(girl: Node3D) -> void:
	Noises.play("near", -14.0)
	if girl._posture.is_valid():
		return
	var how := func(t: float, _who: Node3D) -> Dictionary:
		var k := smoothstep(0.0, 0.2, t) * smoothstep(1.3, 1.0, t)
		return {"ears": k, "tail": k, "head": Vector3(-0.30 * k, 0.22 * sin(t * 5.0) * k, 0.0), "gaze": Vector2(0.0, -0.8 * k)}
	girl.pose_as(how, 0.2)
	get_tree().create_timer(1.3).timeout.connect(func() -> void:
		if is_instance_valid(girl) and girl._posture == how:
			girl.pose_as(Callable(), 0.25))


# ------------------------------------------------------------ digging

## Does the captain's flag need a lantern there?
func is_dark(dir: Vector3) -> bool:
	return places.is_night(dir)


## Is it ground one can dig in, open and soft?
func soft_ground(dir: Vector3) -> bool:
	var planet: Node3D = world.planet
	return planet.path_distance(dir) > 0.9 and planet.bank_distance(dir) > 0.5 and not world.is_taken(dir) and planet.track_distance(dir) > 1.6 and places.is_clear(dir)


## △ with the spade: the treasure if it is near, or else a hole where she stands.
func dig() -> void:
	var player: Node3D = world.player
	if digging != null or player == null or player.riding or player.swimming or player.indoors or not player.girl.on_floor:
		return
	if world.space.here != world:
		return  # (there she digs with far/far_digs.gd)
	var is_near := nearest()
	if is_near[0] is Scrap and is_near[1] < DIGS:
		is_near[0].interact(player)
		return
	if is_near[1] < DIGS + 0.4:
		dig_up(is_near[0])
		return
	var up := (player.global_position - world.global_position as Vector3).normalized()
	var ahead: Vector3 = player.facing
	var spot: Vector3 = (up + (ahead - up * ahead.dot(up)).normalized() * Dig.STAND / float(world.planet.ground_radius)).normalized()
	if not soft_ground(spot):
		Noises.play("tok", -9.0, 1.7)
		return
	_dig_there(spot, _something_funny())
	if _last_wrong == "mole" and is_near[0] != null:
		digging.point_at = is_near[0].dir
	elif _last_wrong == "mole" and digs() > 0 and Maps.all().is_empty():
		_one_more()  # (it has found one down there and has no use for it)
	add_child(digging)


## What lies where there is no treasure: never the same twice in a row.
func _something_funny() -> String:
	var chances := PackedFloat32Array()
	for what: String in WRONG:
		chances.append(0.0 if what == _last_wrong else float(WRONG[what]))
	_last_wrong = WRONG.keys()[rng.rand_weighted(chances)]
	return _last_wrong


func _dig_there(spot: Vector3, find: String) -> void:
	digging = Dig.new()
	digging.name = "Digging"
	digging.world = world
	digging.player = world.player
	digging.spot = spot
	digging.find = find
	digging.finished.connect(func() -> void:
		digging = null
		_look_again = 0.0)


func dig_up(spot: Spot) -> void:
	var player: Node3D = world.player
	if digging != null or player.riding or not player.girl.on_floor:
		return
	if spot.map.get("kind") == "great":
		_dig_up_the_great(spot)
		return
	# It is hers from the first stroke on, so that nothing can be lost.
	var id := Treasures.next(rng)
	var was_full := Treasures.is_full(Treasures.family_of(id))
	Treasures.take(id)
	Maps.remove(spot.map)
	Game.extra["digs"] = digs() + 1
	_dig_there(spot.dir, "chest")
	digging.treasure = id
	digging.coins = 8 + rng.randi() % 5 + 3 * int(Treasures.LIST[id][3])
	digging.chest_colors = CHESTS[Treasures.family_of(id)]
	digging.gift = _present(id, was_full)
	if digs() > 2 and Maps.all().is_empty() and not (digs() >= Captain.GREAT_AFTER and great() == 0) and rng.randf() < ANOTHER:
		_one_more()
	Game.save_game()
	spot.go()
	_spots.erase(int(spot.map.get("number", 0)))
	digging.finished.connect(func() -> void: found.emit(id))
	add_child(digging)


## What she digs up has a map with it, and she sees it as soon as she is on her feet again.
func _one_more() -> void:
	digging.another = true
	digging.finished.connect(func() -> void:
		if give_map().is_empty():
			return
		await get_tree().create_timer(0.7).timeout
		if world.space.here == world and digging == null and not Game.ui_open:
			look_at_maps())


## The chest of the cat king. The map is hers until the crown is, so she can always begin again.
func _dig_up_the_great(spot: Spot) -> void:
	_dig_there(spot.dir, "chest")
	digging.treasure = "great"
	digging.coins = 50
	digging.chest_colors = CHESTS["king"]
	var opened := [false]
	digging.opened.connect(func() -> void:
		opened[0] = true
		if not Game.has("hat_crown"):
			Game.add("hat_crown"))
	if not Game.has("hat_crown"):
		digging.gift = "hat_crown"
	digging.finished.connect(func() -> void:
		if opened[0]:
			Maps.remove(spot.map)
			found.emit("great")
			if world.space.here == world:
				Feast.begin(world, self))
	add_child(digging)


## Something to wear lies under the treasure when a family of eight is full.
func _present(id: String, was_full: bool) -> String:
	if was_full or not Treasures.is_full(Treasures.family_of(id)):
		return ""
	var gift := Sets.gift("treasure", String(Game.look().get("kind", "girl")), Game.has)
	if gift != "":
		Game.add(gift)
	return gift


# ------------------------------------------------------------ the sign in the grass

## A treasure in the ground: what lies beside it, and the button to dig it up.
class Spot extends Node3D:
	var hunt: Node3D
	var map := {}
	var dir := Vector3.UP
	var _pole: Node3D
	var _trodden := false
	var frame := Transform3D.IDENTITY   # the treasure's place in the world, up from the ground

	func _ready() -> void:
		add_to_group("interactable")
		var world: Node3D = hunt.world
		var planet: Node3D = world.planet
		var south: Vector3 = (planet.plaza_south - dir * planet.plaza_south.dot(dir)).normalized()
		var east := dir.cross(south).normalized()
		frame = Transform3D(Basis(east, dir, south), world.global_position + planet.ground_point(dir))
		var beside: Vector3 = (dir + east * hunt.BESIDE / float(planet.ground_radius)).normalized()
		global_transform = frame
		var sign_model := Tools.sign_of(String(map.get("sign", "twigs")))
		add_child(sign_model)
		sign_model.global_transform = Transform3D(Basis(east, beside, south).orthonormalized(), world.global_position + planet.ground_point(beside))
		# The captain's flag behind it.
		var behind: Vector3 = planet.offset_dir(dir, east, south, Vector2(float(hunt.BESIDE) + 0.42, -0.30))
		_pole = Tools.pole(hunt.is_dark(dir))
		add_child(_pole)
		_pole.global_transform = Transform3D(Basis(east, behind, south).orthonormalized().rotated(behind, 0.35), world.global_position + planet.ground_point(behind))
		if world.get("horizon") != null:
			world.horizon.watch(self, dir, 1.0, 1.8)

	## The wind turns the flag so that she sees it from its broad side.
	func _process(delta: float) -> void:
		if not _trodden:
			# Whoever hid it trod the grass down round the sign, so that she sees it between tall flowers too.
			_trodden = true
			var sign_at: Vector3 = get_child(0).global_position - hunt.world.global_position
			Dig.Garden.mow_on(hunt.world, sign_at, 0.7)
		var camera := get_viewport().get_camera_3d()
		if _pole == null or camera == null or not is_visible_in_tree():
			return
		var toward := _pole.global_transform.affine_inverse() * camera.global_position
		if toward.length() < 45.0:
			_pole.rotate_object_local(Vector3.UP, clampf(wrapf(atan2(toward.x, toward.z) + 0.45, -PI, PI), -1.0, 1.0) * minf(delta * 1.6, 0.2))

	func reach_distance(from: Vector3) -> float:
		if hunt.digging != null or not is_inside_tree() or hunt.world.space.here != hunt.world or not Game.has("spade"):
			return INF
		var far := from.distance_to(frame.origin)
		return far * 0.4 if far < hunt.DIGS else INF  # (metsat: digging comes before a swing or a dome that stands beside it)

	func prompt() -> String:
		return "[E]  Kaiva"

	func interact(_who: Node) -> void:
		hunt.dig_up(self)

	func go() -> void:
		remove_from_group("interactable")
		var tween := create_tween()
		tween.tween_interval(2.0 if hunt.digging != null else 0.0)
		tween.tween_property(self, "scale", Vector3.ONE * 0.001, 0.3)
		tween.tween_callback(queue_free)


# ------------------------------------------------------------ the other half of a torn map

## It lies in the grass and flutters; when she takes it up the map is whole and she sees it at once.
class Scrap extends Spot:
	var _paper: Node3D
	var _time := 0.0

	func _ready() -> void:
		super()
		for child in get_children():
			if child != _pole:
				child.queue_free()
		_paper = Tools.map_piece()
		add_child(_paper)
		_paper.scale = Vector3.ONE * 1.35

	func _process(delta: float) -> void:
		super(delta)
		_time += delta
		var gust := maxf(0.0, sin(_time * 1.3) * sin(_time * 0.47 + 1.0))
		_paper.rotation = Vector3(0.22 + 0.35 * gust * absf(sin(_time * 9.0)), 0.5 + 0.12 * sin(_time * 0.9), 0.10 * gust * sin(_time * 7.0))
		_paper.position.y = 0.05 + 0.05 * gust

	func reach_distance(from: Vector3) -> float:
		if hunt.digging != null or not is_inside_tree() or hunt.world.space.here != hunt.world:
			return INF
		var far := from.distance_to(frame.origin)
		return far * 0.8 if far < 1.9 else INF

	func prompt() -> String:
		return "[E]  Ota kartan pala"

	func interact(_who: Node) -> void:
		map["whole"] = true
		hunt._spots.erase(int(map.get("number", 0)))
		hunt._look_again = 0.6
		Game.save_game()
		Noises.play("paper", -5.0, 1.1)
		hunt.world.player.girl.react("laugh")
		remove_from_group("interactable")
		var which := Maps.all().find(map)
		var tween := create_tween()
		tween.tween_property(_paper, "position", Vector3(0.0, 1.1, 0.0), 0.4).set_ease(Tween.EASE_OUT)
		tween.tween_property(self, "scale", Vector3.ONE * 0.001, 0.15)
		tween.tween_callback(func() -> void:
			if not Game.ui_open:
				Game.page_requested.emit("res://scripts/ui_map.gd", {"treasure": which})
			queue_free())
