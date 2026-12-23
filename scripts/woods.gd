extends Node3D
## The three forests of the home planet: the spruces north of the village, the birch grove in the east and the magic
## forest, where it is always dusk. (home_planet.gd SPRUCES_AT, BIRCHES_AT, MAGIC_AT; their trails: WOOD_TRAILS)
##
## Each has a script of its own in the folder woods/: spruces.gd, birches.gd, magic.gd. It says what stands where (in metres from
## the middle of its wood, x east, y south) and what grows between; the things to do there are scripts of their own beside it.
##
## home_planet.gd makes this part, sets `world` and adds it to the world.

const Planting := preload("res://scripts/planting.gd")
# (What the scripts of the woods use themselves, told here first: as long as this script is being read the engine remembers
# them all, and need not read each of them again for every one of the twenty scripts below. The game starts sooner so.)
const KNOWN := [preload("res://scripts/pal.gd"), preload("res://scripts/mat.gd"), preload("res://scripts/build.gd"), preload("res://scripts/garden.gd"), preload("res://scripts/nature.gd"),
		preload("res://scripts/painted.gd"), preload("res://scripts/props.gd"), preload("res://scripts/busy_cat.gd"), preload("res://scripts/critter.gd"), preload("res://scripts/wildlife.gd"),
		preload("res://scripts/puffs.gd"), preload("res://scripts/eating.gd"), preload("res://scripts/decor.gd"), preload("res://scripts/playground/puppet.gd"), preload("res://scripts/playground/act.gd"),
		preload("res://scripts/touchable.gd"), preload("res://scripts/voices.gd"), preload("res://scripts/woods/gesture.gd"), preload("res://scripts/woods/wood.gd")]
const Spruces := preload("res://scripts/woods/spruces.gd")
const Birches := preload("res://scripts/woods/birches.gd")
const Magic := preload("res://scripts/woods/magic.gd")
const Air := preload("res://scripts/woods/air.gd")
const WOODS := {"Spruces": Spruces, "Birches": Birches, "Magic": Magic}

var world
var plants: Planting


func _ready() -> void:
	plants = world.add_part(Planting.new(), "WoodsPlants")
	for named: String in WOODS:
		var wood: Node3D = WOODS[named].new()
		wood.name = named
		wood.world = world
		wood.plants = plants
		add_child(wood)
	plants.finish()
	var air := Air.new()
	air.world = world
	add_child(air)
