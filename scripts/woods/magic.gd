extends "res://scripts/woods/wood.gd"
## The magic forest (Taikametsä): always dusk, glow and wonder. Metres from its middle, x east, y south:
##
##   road (6,2.2)   trails to the singing stones (-1.6,-2.6) and to the magic pond (-3.4,18.6)
##   singing stones (-4.6,-5.0)   Huhu (3.6,-4.4)   wishing tree (-5.8,4.8)   little houses along the trail   mushrooms to bounce on (7.5,-3.5 ...)

const Seeds := preload("res://scripts/woods/seeds.gd")
const Huhu := preload("res://scripts/woods/huhu.gd")
const SingingStones := preload("res://scripts/woods/singing_stones.gd")
const Doors := preload("res://scripts/woods/doors.gd")
const WishingTree := preload("res://scripts/woods/wishing_tree.gd")
const MagicPond := preload("res://scripts/woods/magic_pond.gd")
const SpringMushrooms := preload("res://scripts/spring_mushrooms.gd")
const Fireflies := preload("res://scripts/fireflies.gd")

const STONES := Vector2(-4.6, -5.0)
const OWL := Vector2(3.4, -4.2)
const WISH := Vector2(-5.8, 4.8)
## Little houses: where, what they look at, who lives there.
const HOMES := [[Vector2(3.6, 3.6), Vector2(2.6, 1.0), "baker"], [Vector2(-2.6, 0.6), Vector2(0.6, -0.4), "frog"], [Vector2(2.0, 8.0), Vector2(-0.4, 7.2), "lights"], [Vector2(-3.4, 9.4), Vector2(-1.2, 9.6), "sleeper"], [Vector2(-0.2, 12.6), Vector2(-2.6, 12.8), "giggler"]]
## Mushrooms to bounce on, each higher than the last: x, y, how big, its tone.
const BOUGH := Vector2(-14.7, 7.2)
const STAIRS := [[-9.0, -0.6, 0.95, 5], [-10.6, 0.9, 1.35, 3], [-9.7, 3.2, 1.85, 2], [-12.2, 4.0, 2.6, 0]]


var _end: Transform3D  # where the bough ends


func _ready() -> void:
	middle = world.MAGIC_AT
	rng.seed = 33
	var owl := Huhu.new()
	owl.name = "Huhu"
	owl.world = world
	stand(owl, OWL.x, OWL.y, Vector2(1.2, -0.8), 1.4, 1.9)
	world.note_thing(at(OWL.x, OWL.y), 1.1)
	var stones := SingingStones.new()
	stones.name = "SingingStones"
	stones.world = world
	stones.middle = at(-1.0, 0.5)
	stand(stones, STONES.x, STONES.y, Vector2(-1.6, -2.6), 14.0, 2.0)
	world.note_thing(at(STONES.x, STONES.y), 3.4)
	var wish := WishingTree.new()
	wish.name = "WishingTree"
	wish.world = world
	stand(wish, WISH.x, WISH.y, Vector2(-0.6, 6.0), 2.6, 4.5)
	world.note_thing(at(WISH.x, WISH.y), 0.9)
	var homes: Array[Node3D] = []
	for it: Array in HOMES:
		var home := Doors.new()
		home.name = "Home" + String(it[2]).capitalize()
		home.world = world
		home.who = it[2]
		var where: Vector2 = it[0]
		stand(home, where.x, where.y, it[1], 1.0, 2.3)
		world.note_thing(at(where.x, where.y), 0.8)
		glade(where.x, where.y, 1.5)
		var front: Vector2 = where + ((it[1] as Vector2) - where).normalized() * 2.2
		glade(front.x, front.y, 1.9, 1.35)
		lane(where, it[1], 0.9)
		homes.append(home)
	homes[4].sisters.assign(homes.slice(0, 4))
	var stairs: Node3D = world.add_part(SpringMushrooms.new(), "MagicStairs")
	for it: Array in STAIRS:
		stairs.add(at(it[0], it[1]), it[2], it[3])
		glade(it[0], it[1], 1.2 * float(it[2]) + 0.5)
	stairs._all[-1].body.set_meta("bounce", 1.1)  # the biggest throws her as high as the bough
	stairs.finish()
	_bough()
	BusyCat.place(world, at(-1.4, -4.6), at(STONES.x, STONES.y), {"name": "Kuiske", "coat": "Kuiske", "work": "drink", "also": ["sit", "wash", "wave"],
			"lines": ["Hys... Kuuletko? Kivet laulavat unissaan.",
				"Kosketa kiviä yksi kerrallaan, koko piiri ympäri.",
				"Huhu tietää kaiken. Paitsi missä sen lasit ovat.",
				"Toivomuspuu kuulee kuiskauksenkin.",
				"Jos koputat oveen, muista odottaa. Pienillä on pitkä matka ovelle."]})
	world.note_thing(at(-1.4, -4.6), 0.5)
	var flies: Node3D = world.add_part(Fireflies.new(), "MagicFireflies")
	for it: Array in [[-1.0, 1.0, 10, 5.0], [-4.6, -5.0, 9, 3.5], [3.0, -5.0, 6, 2.5], [-1.5, 10.0, 9, 4.0], [-6.0, 5.0, 6, 3.0]]:
		flies.swarm(at(it[0], it[1]), it[2], it[3], 2.2)
	flies.finish()
	var seeds := Seeds.new()
	seeds.name = "Seeds"
	stand(seeds, -2.0, 2.0, Vector2(0.0, 0.0), 13.0, 5.0)
	_pond()
	_plant()
	var flock := birds()  # a violet owl lives at the end of the bough, for the one who gets up there
	flock.sit("owl", 2, _end)


## The branch one can only get to from the highest mushroom: a bench on it, and all of the forest to look at.
func _bough() -> void:
	var bough := Node3D.new()
	bough.name = "Bough"
	bough.add_child(Nature.shape("woods_bough"))
	var body := StaticBody3D.new()
	body.collision_mask = 0
	for it: Array in [[Vector3(0.8, 3.0, 0.8), Vector3(0.0, 1.4, 0.05)], [Vector3(0.92, 0.4, 5.0), Vector3(0.0, 3.40, -3.1)]]:
		var part := CollisionShape3D.new()
		part.shape = BoxShape3D.new()
		part.shape.size = it[0]
		part.position = it[1]
		body.add_child(part)
	bough.add_child(body)
	stand(bough, BOUGH.x, BOUGH.y, BOUGH + Vector2(0.0, -5.0), 6.0, 5.5)
	world.note_thing(at(BOUGH.x, BOUGH.y), 0.9)
	glade(BOUGH.x, BOUGH.y, 1.6)
	glade(BOUGH.x, BOUGH.y + 3.0, 2.6)
	glade(BOUGH.x, BOUGH.y - 3.4, 2.2)
	var lamp := Props.make("lantern")
	lamp.position = Vector3(0.18, 3.60, -5.2)
	bough.add_child(lamp)
	var spot := bough.global_transform * Transform3D(Basis(Vector3.UP, PI), Vector3(-0.1, 3.6, -4.85))
	_end = spot.orthonormalized()


func _pond() -> void:
	var dir: Vector3 = world.village(Vector2(-58.0, -17.0))
	var pond := MagicPond.new()
	pond.name = "MagicPond"
	pond.world = world
	pond.transform = Transform3D(world.planet.upright_basis(dir, at(-3.4, 18.6)), dir * world.planet.water_level)
	add_child(pond)
	world.horizon.watch(pond, dir, 5.5, 0.8)
	# Its shores shine: a little of the forest has come along with the water.
	var shining: Dictionary = load("res://scripts/wild.gd").SHINING
	for it: Array in [[-6.6, 2.6, 2.6], [5.2, 5.8, 2.2], [6.4, -3.6, 2.4], [-4.6, -6.2, 2.4]]:
		Nature.drift(world, plants, world.around(Vector2(-58.0, -17.0), Vector2(it[0], it[1])), it[2], {"glow_caps": 4, "harebell": [4, {"colors": shining.harebell}], "fern": [2, {"colors": Nature.MAGIC_GREEN}], "grass_tall": [1, {"colors": Nature.MAGIC_GREEN}]}, rng, 2.2)
	for it: Array in [[-7.4, 4.4, 0.5], [7.6, 3.2, 2.6], [2.4, -8.0, 4.4]]:
		var spot: Vector3 = world.around(Vector2(-58.0, -17.0), Vector2(it[0], it[1]))
		if world.is_open(spot, 1.2) and not world.is_taken(spot):
			Nature.put(plants, "lamp_mushroom", spot, rng, {"turn": it[2]})


func _plant() -> void:
	spare_mushrooms()
	glade(STONES.x, STONES.y, 6.2, 3.6)
	glade(OWL.x, OWL.y, 2.3, 1.9)
	lane(OWL, Vector2(1.2, -0.6), 1.3)
	glade(WISH.x, WISH.y, 3.1, 1.7)
	lane(WISH, Vector2(-0.6, 6.4), 1.3)
	lane(Vector2(-5.8, 0.4), Vector2(-9.0, -0.6), 1.2)
	glade(-1.4, -4.6, 1.2)
	var blue := {"colors": Nature.MAGIC_GREEN}
	var stems := Nature.grove(world, plants, at(0.0, 0.0), 13.5, {"magic_tree": 28, "sapling": [3, blue], "glow_caps": 34, "lamp_mushroom": 1.6,
			"stone": 1.6, "stump": 0.8, "toadstool": 5}, 2.8, rng, 1.3, may)
	wall(["magic_tree"], 8.0, 17.0, 3.1, stems)
	sunshine([[STONES.x, STONES.y, 3, 0.24], [WISH.x + 1.0, WISH.y + 1.4, 2, 0.24], [-0.4, 6.6, 2, 0.22], [2.6, -2.0, 2, 0.20]], 1.0, Color("f2d6ff"))
