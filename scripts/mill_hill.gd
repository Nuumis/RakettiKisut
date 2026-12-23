extends Node3D
## The hill with the windmill, east of the river: Jauho's mill with its bakery, a bench with the best view of the planet,
## long grass that goes in waves, a slope to roll down, and a balloon on a rope.
## (home_planet.gd MILL_AT)
##
## home_planet.gd makes this part, sets `world` and adds it to the world.
## Everything is placed in metres east (x) and south (y) of MILL_AT: at(). The road comes from the west.

const Props := preload("res://scripts/props.gd")
const Pal := preload("res://scripts/pal.gd")
const Mill := preload("res://scripts/mill/mill.gd")
const Grinding := preload("res://scripts/mill/grinding.gd")
const Baking := preload("res://scripts/mill/baking.gd")
const Rolling := preload("res://scripts/mill/rolling_down.gd")
const SkyBalloon := preload("res://scripts/mill/sky_balloon.gd")
const Nature := preload("res://scripts/nature.gd")
const Planting := preload("res://scripts/planting.gd")
const BusyCat := preload("res://scripts/busy_cat.gd")

const HOUSE_AT := Vector2(0.5, -1.3)
const BALLOON_AT := Vector2(-4.4, -7.0)
# (South of the mill is the obstacle course of the games; the hill is rolled down on its other side.)
const ROLL_FROM := Vector2(5.2, -5.6)
const ROLL_TO := Vector2(10.0, -11.2)

var world
var mill: Node3D
var grinding: Node3D
var baking: Node3D
var rolling: Node3D
var balloon: Node3D
var _later: Array[Callable] = []


func at(place: Vector2) -> Vector3:
	return world.around(world.MILL_AT, place)


func _ready() -> void:
	world.mown.append_array([[at(Vector2(-2.6, -1.4)), 2.6], [at((ROLL_FROM + ROLL_TO) * 0.5), 3.2]])
	mill = Mill.new()
	mill.name = "Mill"
	mill.settle(world, at(HOUSE_AT), at(Vector2(-10.0, -1.3)), 10.5)
	# (The treasure maps draw them where they stand: see treasure/landmarks.gd.)
	mill.add_to_group("landmark")
	mill.set_meta("landmark", "windmill")
	_tell("bakery", at(HOUSE_AT + Vector2(0.0, -2.4)))
	_tell("balloon", at(BALLOON_AT))
	var s := Props.start(world)
	s.put("bench", at(Vector2(-4.6, -4.2)), at(Vector2(-13.0, -2.0)))
	s.finish()
	world.note_thing(at(BALLOON_AT), 1.5)
	# Long grass on the slopes, with poppies and cornflowers in it: it goes in waves with the wind.
	var rng := RandomNumberGenerator.new()
	rng.seed = 57
	var plants: Node3D = world.add_part(Planting.new(), "MillPlants")
	for it: Array in [[Vector2(7.6, 6.2), 2.6], [Vector2(8.4, 0.8), 3.2], [Vector2(1.0, -8.0), 2.8], [Vector2(-8.0, -4.6), 2.2]]:
		Nature.drift(world, plants, at(it[0]), it[1], {"grass_tall": 9, "hay": 2, "poppy": 2, "cornflower": 2, "daisy": 1}, rng, 4.0)
	plants.finish()
	_later = [_work, _cat, _sky]


func _tell(what: String, dir: Vector3) -> void:
	var mark := Marker3D.new()
	mark.add_to_group("landmark")
	mark.set_meta("landmark", what)
	world.stand(mark, dir, at(HOUSE_AT))


## What she does in the mill, made a frame later.
func _work() -> void:
	grinding = Grinding.new()
	grinding.world = world
	grinding.mill = mill
	mill.add_child(grinding)
	baking = Baking.new()
	baking.world = world
	baking.mill = mill
	baking.position = Mill.TABLE + Vector3(0.0, Mill.LOW, 0.0)
	mill.add_child(baking)
	rolling = Rolling.new()
	rolling.world = world
	rolling.way = [at(ROLL_FROM), at(ROLL_TO)]
	world.stand(rolling, at(ROLL_FROM), at(ROLL_TO))


func _sky() -> void:
	balloon = SkyBalloon.new()
	balloon.name = "SkyBalloon"
	balloon.world = world
	world.stand(balloon, at(BALLOON_AT), at(Vector2(-12.0, -3.0)))


func _cat() -> void:
	var spot := Node3D.new()
	spot.position = Vector3(-0.1, Mill.LOW, 0.55)
	spot.rotation.y = 0.35
	mill.add_child(spot)
	BusyCat.place(world, Vector3.ZERO, Vector3.ZERO, {"name": "Jauho", "on": spot, "moves": true, "work": "sweep", "also": ["drink", "sit", "wash"],
			"coat": {"build": "round", "fur": Pal.WHITE, "belly": Pal.CREAM, "patches": [Pal.CREAM, Pal.GREY, Pal.CREAM]}, "gear": "leaf", "solid": false,
			"lines": ["Kun siivet pyörivät, kivet jauhavat.", "Uuni on lämmin. Mitä leivotaan?", "Jos jotain puuttuu, minä lainaan."]})


func _process(_delta: float) -> void:
	if not _later.is_empty():
		_later.pop_front().call()
