extends "res://scripts/woods/wood.gd"
## The birch grove (Koivikko): light, white and green, tall grass and spots of sun. Metres from its middle, x east, y south:
##
##   road (-5.8,0.9) ... trail to the library (5.4,-5.2) and to the south (-0.6,5.2)
##   xylophone (3.0,3.6)   library (6.6,-6.6)   hammock (-3.2,-4.6)   bee tree (-2.2,9.0)   boats at the river (-15,1)

const Xylophone := preload("res://scripts/woods/xylophone.gd")
const Library := preload("res://scripts/woods/library.gd")
const Hammock := preload("res://scripts/woods/hammock.gd")
const BeeTree := preload("res://scripts/woods/bee_tree.gd")
const BarkBoats := preload("res://scripts/woods/bark_boats.gd")

const HAMMOCK := Vector2(-3.2, -4.6)
const MUSIC := Vector2(2.8, 3.8)
const LIBRARY := Vector2(6.6, -6.6)
const BEES := Vector2(-2.2, 9.2)


func _ready() -> void:
	middle = world.BIRCHES_AT
	rng.seed = 21
	var music := Xylophone.new()
	music.name = "Xylophone"
	music.world = world
	stand(music, MUSIC.x, MUSIC.y, Vector2(-1.4, 0.4), 2.6, 1.2)
	world.note_thing(at(MUSIC.x, MUSIC.y), 2.3)
	var library := Library.new()
	library.name = "Library"
	library.world = world
	stand(library, LIBRARY.x, LIBRARY.y, Vector2(4.4, -4.2), 2.0, 6.0)
	world.note_thing(at(LIBRARY.x, LIBRARY.y), 1.5)
	var bench := Props.make("bench:log")
	stand(bench, 4.1, -7.4, LIBRARY, 0.9, 0.6)
	world.note_thing(at(4.1, -7.4), 0.8)
	var net := Hammock.new()
	net.name = "Hammock"
	net.world = world
	stand(net, HAMMOCK.x, HAMMOCK.y, HAMMOCK + Vector2(0.6, 3.0), 2.4, 1.4)
	world.note_thing(at(HAMMOCK.x, HAMMOCK.y), 1.4)
	for side: float in [-1.0, 1.0]:
		Nature.put(plants, "birch", net.to_global(Vector3(side * 2.28, 0.0, 0.0)).normalized(), rng, {"size": 1.08, "shape": "birch"})
	var bees := BeeTree.new()
	bees.name = "BeeTree"
	bees.world = world
	stand(bees, BEES.x, BEES.y, Vector2(-0.8, 5.4), 1.8, 6.5)
	world.note_thing(at(BEES.x, BEES.y), 0.9)
	_boats()
	world.herds.append(["ladybug", 4, [0, 1], at(0.0, 0.0), 6.0])
	world.herds.append(["hedgehog", 3, [0], at(7.2, 5.6), 2.5])
	_plant()
	birds().woodpecker(at(1.6, -4.0), 6.0)


## Where the bank of the river is nearest: from the grove westward.
func _boats() -> void:
	var x := -11.0
	while x > -22.0 and world.planet.bank_distance(at(x, 0.6)) > 0.55:
		x -= 0.2
	var boats := BarkBoats.new()
	boats.name = "BarkBoats"
	boats.world = world
	stand(boats, x, 0.6, Vector2(x - 6.0, 0.6), 1.2, 0.6)
	var edge := 0.2
	while edge < 4.0 and world.planet.water_depth(boats.to_global(Vector3(0.0, 0.0, -edge)).normalized()) < 0.05:
		edge += 0.1
	boats.shore = Vector3(0.0, 0.0, -edge)
	world.note_thing(at(x, 0.6), 1.2)


func _plant() -> void:
	spare_mushrooms()
	glade(MUSIC.x, MUSIC.y, 3.4, 2.7)
	glade(LIBRARY.x, LIBRARY.y, 2.9, 2.0)
	glade(4.1, -7.4, 1.5)
	glade(HAMMOCK.x, HAMMOCK.y, 2.7)
	lane(HAMMOCK, HAMMOCK + Vector2(0.8, 3.6), 1.4)
	glade(BEES.x, BEES.y, 2.3, 1.2)
	lane(BEES, Vector2(-0.6, 5.2), 1.4)
	Nature.grove(world, plants, at(0.0, 0.0), 12.6, {"birch": 34, "sapling": 4, "rowan": 0.6, "grass_tall": 12, "buttercup": 8, "stone": 1.2, "stump": 0.8}, 2.45, rng, 1.2, may)
	sunshine([[-3.0, 0.6, 3, 0.26], [1.4, 2.6, 2, 0.22], [5.6, -4.6, 3, 0.26], [-0.6, -7.0, 2, 0.22], [7.0, 3.0, 3, 0.22]], 1.1, Color("fffbd8"))
	Nature.drift(world, plants, at(BEES.x + 2.2, BEES.y - 1.4), 2.4, {"clover": 3, "buttercup": 2, "harebell": 2, "grass_tall": 1}, rng)
