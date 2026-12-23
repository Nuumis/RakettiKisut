extends "res://scripts/woods/wood.gd"
## The spruce forest (Kuusimetsä): deep, mossy, quiet.
##
##                 (zip line comes down here)
##                    forest pond
##      stream ~~~ fallen giant ~~~~  | jetty
##              ~~                    |
##        ~~~      hollow log         |        ring of mushrooms
##    statue            TREE HOUSE ===|=== lookout
##   DEN ------- ant hill ------------+        dead pine (owl, woodpecker)
##                                    |
##                               two old trees: the way in


const TreeHouse := preload("res://scripts/woods/tree_house.gd")

const Den := preload("res://scripts/woods/den.gd")
const Curious := preload("res://scripts/woods/curious.gd")
const Mist := preload("res://scripts/woods/mist.gd")
const Berries := preload("res://scripts/woods/berries.gd")

const TREE := Vector2(-2.6, 0.5)
const LOOKOUT := Vector2(5.8, -1.0)
const LANDING := Vector2(5.6, -26.4)
const DEN := Vector2(-12.2, 4.2)
const FALLEN := Vector2(-3.5, -16.5)


func _ready() -> void:
	middle = world.SPRUCES_AT
	rng.seed = 8
	var house := TreeHouse.new()
	house.name = "TreeHouse"
	house.settle(world, at(TREE.x, TREE.y), at(LOOKOUT.x, LOOKOUT.y), at(LANDING.x, LANDING.y))
	_den()
	_shore()
	_curious()
	_plant()
	var flock := birds()
	flock.woodpecker(at(-3.4, 5.6), 5.0)
	flock.woodpecker(at(6.4, -5.4), 6.0)


## The cave of the bear cub, and a log to sit on quite still, not too near.
func _den() -> void:
	var den := Den.new()
	den.name = "Den"
	den.world = world
	stand(den, DEN.x, DEN.y, Vector2(-7.0, 4.9), 2.6, 2.6)
	world.note_thing(at(DEN.x, DEN.y), 2.3)
	den.add_to_group("keep_clear")
	den.set_meta("radius", 3.5)
	stand(Props.make("bench:log"), -7.2, 7.1, DEN + Vector2(1.5, 0.0), 0.8, 0.5)
	world.note_thing(at(-7.2, 7.1), 0.8)
	glade(DEN.x, DEN.y, 3.2)
	glade(-8.8, 4.8, 2.4, 2.2)
	glade(-7.2, 7.1, 1.3, 0.9)


## The jetty on the forest pond, and the giant that fell over the stream: the way back from where the zip line ends.
func _shore() -> void:
	var from := at(3.0, -13.3)
	var jetty: Node3D = Props.jetty(world, from, at(3.7, -17.0), 1.3)
	var set_out := Props.start(world)
	set_out.put("bucket", at(2.35, -12.7), at(3.0, -18.0))
	set_out.finish()
	var lamp := Props.make("lantern")
	lamp.transform = jetty.spot(3.0, 0.48, 0.0)
	world.add_child(lamp)
	var mist := Mist.new()
	mist.wide = 4.6
	var pond: Vector3 = world.village(Vector2(4.0, -69.0))
	mist.transform = Transform3D(world.planet.upright_basis(pond, world.planet.plaza_dir), pond * world.planet.water_level)
	world.add_child(mist)
	world.horizon.watch(mist, pond, 6.0, 0.9)
	var fallen := Node3D.new()
	fallen.name = "FallenGiant"
	fallen.add_child(Nature.shape("woods_fallen"))
	var body := StaticBody3D.new()
	body.collision_mask = 0
	for it: Array in [[Vector3(0.0, -0.05, 7.0), Vector3(0.10, 0.48, 5.4), 1.5], [Vector3(0.10, 0.48, 5.4), Vector3(0.02, 0.76, 1.5), 0.86], [Vector3(0.02, 0.76, 1.5), Vector3(-0.05, 0.77, -1.4), 0.80],
			[Vector3(-0.05, 0.77, -1.4), Vector3(0.0, 0.42, -5.0), 0.74], [Vector3(0.0, 0.42, -5.0), Vector3(0.0, -0.1, -6.7), 1.3]]:
		var part := CollisionShape3D.new()
		var box := BoxShape3D.new()
		var a: Vector3 = it[0]
		var b: Vector3 = it[1]
		box.size = Vector3(it[2], 0.4, a.distance_to(b) + 0.08)
		part.shape = box
		var frame := Basis.looking_at(b - a, Vector3.UP)
		part.transform = Transform3D(frame, (a + b) * 0.5 - frame.y * 0.2)
		body.add_child(part)
	fallen.add_child(body)
	stand(fallen, FALLEN.x, FALLEN.y, FALLEN + Vector2(-1.6, -9.0), 6.5, 1.8)
	for z: float in [-5.8, -4.4, 4.4, 5.8]:  # (between them is the stream; the frogs of the pond need their way)
		world.note_thing(fallen.to_global(Vector3(0.0, 0.0, z)).normalized(), 0.8)
	lane(FALLEN + Vector2(1.2, 6.4), FALLEN + Vector2(-1.2, -6.4), 1.5)


## The statue, the dead pine, the ants, a trunk to walk through.
func _curious() -> void:
	var statue := Curious.Statue.new()
	statue.world = world
	statue.name = "Statue"
	stand(statue, -11.2, -3.6, Vector2(-8.0, -2.4), 1.0, 2.0)
	world.note_thing(at(-11.2, -3.6), 1.0)
	glade(-11.2, -3.6, 2.7)
	glade(-9.6, -3.1, 1.6, 1.7)
	var pine := Curious.OwlPine.new()
	pine.world = world
	pine.name = "OwlPine"
	stand(pine, 5.4, 4.6, Vector2(1.6, 6.4), 1.2, 6.3)
	world.note_thing(at(5.4, 4.6), 0.9)
	glade(5.4, 4.6, 2.7)
	lane(Vector2(5.4, 4.6), Vector2(1.2, 6.6), 1.1)
	var ants := Curious.Ants.new()
	ants.world = world
	ants.name = "Ants"
	stand(ants, -2.6, 8.6, Vector2(-1.4, 5.9), 2.0, 1.0)
	world.note_thing(at(-2.6, 8.6), 1.1)
	glade(-2.6, 8.6, 1.9, 1.6)
	put("hollow_log", -3.4, -7.6, {"turn": 0.25})
	glade(-3.4, -7.6, 2.0, 1.6)
	glade(-3.0, -10.0, 1.3, 1.3)
	glade(-3.7, -5.2, 1.3, 1.3)
	lane(Vector2(-3.4, -7.6), Vector2(-2.6, -11.6), 1.2)
	lane(Vector2(-3.4, -7.6), Vector2(-1.6, -3.4), 1.0)
	var berries := Berries.new()
	berries.name = "Berries"
	berries.world = world
	for it: Array in [["blueberry", 3.9, 2.0], ["blueberry", -0.9, -4.9], ["blueberry", 7.4, -6.2], ["blueberry", -5.6, 9.3], ["blueberry", 1.2, -22.6],
			["lingonberry", 5.0, -4.6], ["lingonberry", -7.0, -1.6], ["lingonberry", 0.6, -9.6]]:
		berries.add(it[0], at(it[1], it[2]))
		glade(it[1], it[2], 1.25)
	add_child(berries)


func _plant() -> void:
	spare_mushrooms()
	glade(TREE.x, TREE.y, 3.3)
	glade(LOOKOUT.x, LOOKOUT.y, 2.4)
	glade(LANDING.x, LANDING.y, 2.6, 1.4)
	lane(TREE, LOOKOUT, 1.6)
	lane(TREE, Vector2(0.4, 6.0), 1.5)
	lane(LOOKOUT, LANDING, 1.9)
	# The way in: two old trees that lean toward each other.
	put("tall_spruce", 6.3, 13.0, {"size": 1.12, "shape": "spruce_old"})
	put("tall_spruce", 1.5, 15.3, {"size": 1.05, "shape": "spruce_old"})
	var stems := Nature.grove(world, plants, at(0.0, 0.0), 15.5, {"tall_spruce": 11, "spruce": 11, "young_spruce": 5, "birch": 1, "moss": 44,
			"stump": 2, "log": 1.0, "root_plate": 0.5, "boulder": 1.4, "stone": 4, "toadstool": 8}, 2.7, rng, 1.25, may)
	wall(["tall_spruce", "tall_spruce", "spruce"], 11.5, 18.5, 2.5, stems)
	sunshine([[0.4, 3.4, 3, 0.36], [-1.6, 5.0, 2, 0.28], [4.2, -2.6, 2, 0.28], [-5.8, 1.6, 2, 0.26], [-8.6, 2.4, 3, 0.24], [1.6, -5.0, 3, 0.28], [-3.4, -4.6, 2, 0.24], [2.8, -9.6, 3, 0.28], [7.4, 0.8, 2, 0.24], [-7.4, -7.0, 3, 0.26], [3.6, 8.6, 2, 0.24]])
	# A ring of toadstools nobody has planted, and stones over the wet ground to the far shore.
	for k in 13:
		var a := TAU * k / 13.0
		put("toadstool", 9.6 + cos(a) * 1.25, -10.4 + sin(a) * 1.25, {"size": rng.randf_range(0.8, 1.25)})
