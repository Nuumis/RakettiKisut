extends Node3D
## The farm beyond the high line: Hilla's and Kaura's red barn and yellow house, their animals in paddocks one can jump
## into, the ponies one can ride all over the planet, a cow to milk, eggs to find and a garden that grows.
## (home_planet.gd FARM_AT)
##
## home_planet.gd makes this part, sets `world` and adds it to the world.
##
## Everything is placed in metres east (x) and south (y) of FARM_AT: at(). The road comes from the east, under the high
## line, through the gate into the yard; the pond lies to the south-east. What can be done here is in scripts/farm/.
##
##       sheep            HOUSE      garden
##                 .                         (gate) ---- road
##        BARN with     . yard .     hen house
##        two sheds                pigs
##       cows      ponies' paddock         pond

const Props := preload("res://scripts/props.gd")
const Pal := preload("res://scripts/pal.gd")
const Nature := preload("res://scripts/nature.gd")
const Planting := preload("res://scripts/planting.gd")
const Barn := preload("res://scripts/farm/barn.gd")
const Farmhouse := preload("res://scripts/farm/farmhouse.gd")
const Pony := preload("res://scripts/farm/pony.gd")
const Course := preload("res://scripts/farm/course.gd")
const Milking := preload("res://scripts/farm/milking.gd")
const Shearing := preload("res://scripts/farm/shearing.gd")
const Coop := preload("res://scripts/farm/coop.gd")
const Nest := preload("res://scripts/farm/nest.gd")
const Bed := preload("res://scripts/farm/bed.gd")
const Mud := preload("res://scripts/farm/mud.gd")
const AppleTree := preload("res://scripts/farm/apple_tree.gd")
const Tractor := preload("res://scripts/farm/tractor.gd")
const BusyCat := preload("res://scripts/busy_cat.gd")
const Outfit := preload("res://scripts/outfit.gd")
const Items := preload("res://scripts/items.gd")
const Hop := preload("res://scripts/farm/hop.gd")
const Foal := preload("res://scripts/farm/foal.gd")
const News := preload("res://scripts/farm/news.gd")
const BrushBox := preload("res://scripts/farm/brush_box.gd")
const HayFork := preload("res://scripts/farm/hay_fork.gd")
const Springy := preload("res://scripts/farm/hay.gd")

## The roads in the farm: [half as wide as it is, whether it begins at the stairs of the high line, the places it goes through].
const ROADS := [
	[1.0, true, [Vector2(15.5, -9.0), Vector2(11.0, -6.8), Vector2(6.0, -5.2), Vector2(1.0, -4.0)]],
	[2.1, false, [Vector2(-1.2, -4.4), Vector2(-1.8, 1.2)]],
	[0.8, false, [Vector2(-1.4, -4.5), Vector2(-3.4, -7.4)]],
]

const BARN_AT := Vector2(-8.4, 0.4)
const HOUSE_AT := Vector2(-4.4, -11.0)
const GATE_AT := Vector2(9.2, -6.2)
const COOP_AT := Vector2(7.2, -2.1)
const WELL_AT := Vector2(-0.4, -7.1)

## The paddocks, each a ring of corners, and where their gates are.
const PONIES := [Vector2(-11.6, 6.8), Vector2(-5.2, 6.5), Vector2(1.6, 6.5), Vector2(3.6, 9.4), Vector2(3.0, 13.2), Vector2(-1.0, 15.2), Vector2(-7.5, 15.0), Vector2(-11.8, 13.4)]
const COWS := [Vector2(-12.6, 6.0), Vector2(-12.4, 13.2), Vector2(-16.5, 13.6), Vector2(-20.0, 10.0), Vector2(-20.5, 2.0), Vector2(-17.0, -2.4), Vector2(-12.6, -2.2)]
const SHEEP := [Vector2(-9.0, -5.6), Vector2(-8.6, -10.0), Vector2(-9.6, -14.4), Vector2(-14.0, -16.0), Vector2(-18.5, -12.5), Vector2(-18.2, -6.4), Vector2(-14.0, -4.2)]
const PIGS := [Vector2(1.8, -2.0), Vector2(5.1, -2.0), Vector2(5.6, 1.2), Vector2(4.5, 3.2), Vector2(1.5, 3.0), Vector2(0.9, 0.5)]
const GARDEN := [Vector2(0.6, -7.4), Vector2(5.4, -8.2), Vector2(5.0, -12.4), Vector2(0.6, -12.4)]

## The garden: the middles of its beds, and what grows in each (always the same, so that she learns where the carrots are).
const BEDS := ["carrot", "strawberry", "pumpkin", "carrot", "pea", "strawberry", "sunflower", "pumpkin"]
const ORCHARD := [Vector2(6.5, 11.6), Vector2(10.0, 12.0), Vector2(13.3, 13.2), Vector2(6.3, 15.4), Vector2(9.7, 16.0), Vector2(13.0, 17.2)]
## The jumps of the ponies: where, and what one looks at when riding over it.
const JUMPS := [[Vector2(-4.0, 8.5), Vector2(4.0, 8.6)], [Vector2(1.0, 11.0), Vector2(1.2, 19.0)], [Vector2(-4.2, 13.3), Vector2(-12.0, 13.4)], [Vector2(-9.2, 11.0), Vector2(-9.2, 3.0)]]
const WAGON_AT := Vector2(-3.05, 4.85)
const TRACTOR_AT := Vector2(-0.95, 4.55)
## The box with the brush, beside the gate of the ponies.
const BRUSH_AT := Vector2(1.55, 5.75)
const SHEARING_AT := Vector2(-11.3, -8.0)
const MUD_AT := Vector2(3.0, 1.3)
const SCARECROW := Vector2(2.95, -11.7)

## Where a hen may have hidden her eggs (and one more place in the loft).
const HIDDEN := [Vector2(0.0, -13.2), Vector2(-6.4, 5.6), Vector2(-17.9, -7.4), Vector2(9.9, -9.4), Vector2(3.9, 5.9), Vector2(-7.4, -5.3)]

var world
var rng := RandomNumberGenerator.new()
var barn: Node3D
var plants: Node3D
var ponies: Array = []
var house: Node3D
var milking: Node3D
var shearing: Node3D
var coop: Node3D
var beds: Array = []
var nests: Array = []
var tractor: Node3D
var foal: Node
var news: Node
var brushes: Node3D
var hay_fork: Node3D
var trees: Array = []
var _crowed := false
var _later: Array[Callable] = []


## A place of the farm as a direction from the planet's middle.
func at(place: Vector2) -> Vector3:
	return world.around(world.FARM_AT, place)


func _ready() -> void:
	rng.seed = 53
	plants = world.add_part(Planting.new(), "FarmPlants")
	# Short grass where one rides, in the pen of the pigs and in the garden.
	world.mown.append_array([[at(Vector2(-4.0, 10.8)), 6.6], [at(Vector2(3.2, 0.5)), 2.6], [at(Vector2(2.9, -10.2)), 3.4], [at(Vector2(-1.0, -2.0)), 4.6], [at(Vector2(4.6, -4.4)), 3.4], [at(Vector2(-11.0, -7.6)), 2.0], [at(Vector2(9.8, 14.0)), 4.6], [at(Vector2(-16.0, 5.2)), 2.6], [at(Vector2(-14.0, -9.4)), 2.2]])
	for piece: Callable in [_houses, _fences, _things, _animals]:
		piece.call()
	plants.finish()
	# What can wait is made one thing in a frame, so that the game begins sooner.
	for place: Vector2 in [COOP_AT, SHEARING_AT, TRACTOR_AT]:
		world.note_thing(at(place), 1.6)
	for i in BEDS.size():
		world.note_thing(at(_bed_at(i)), 0.9)
	for place: Vector2 in ORCHARD:
		world.note_thing(at(place), 0.9)
	for jump: Array in JUMPS:
		world.note_thing(at(jump[0]), 1.3)
	_later = [_farmhouse, _brushes, _pony.bind(0), _pony.bind(1), _jumps, _coop, _milk, _wool, _garden, _cats, _orchard, _tractor, _hay]


func _houses() -> void:
	barn = Barn.new()
	barn.name = "Barn"
	barn.settle(world, at(BARN_AT), at(BARN_AT + Vector2(8.0, -1.0)), 8.5)
	# (The farmhouse itself comes in a frame of its own: _farmhouse. Nothing grows where it will stand.)
	house = Node3D.new()
	house.name = "Farmhouse"
	world.stand(house, at(HOUSE_AT), at(Vector2(-2.6, -3.0)))
	for x: float in [-1.6, 0.0, 1.6]:
		for z: float in [-2.6, -0.6, 1.2]:
			world.note_thing(_of(house, Vector3(x, 0.0, z)), 1.5)
	# (The treasure maps draw them where they stand: see treasure/landmarks.gd.)
	for it: Array in [[barn, "barn"], [house, "farmhouse"]]:
		it[0].add_to_group("landmark")
		it[0].set_meta("landmark", it[1])
	# The haystack under the hatch: she lands softly in it.
	var stack := Springy.new()
	stack.name = "HayUnderHatch"
	stack.world = world
	stack.size = Vector3(2.0, 1.45, 2.2)
	stack.bounce = 0.55
	stack.stiff = 110.0
	stack.still = 11.0
	stack.bits = Barn.HAY_LIGHT
	stack.moving.add_child(Props.make("haystack", {}, {"solid": false, "rests": false}))
	var place := _of(barn, Barn.STACK)
	world.stand(stack, place, barn.position.normalized())
	world.note_thing(place, 1.4)


func _farmhouse() -> void:
	house.add_child(Farmhouse.make())
	world.horizon.watch(house, at(HOUSE_AT), 4.2, 7.0)


## The hen house with its hens, and the hidden nests.
func _coop() -> void:
	coop = Coop.new()
	coop.name = "Coop"
	coop.world = world
	world.stand(coop, at(COOP_AT), at(COOP_AT + Vector2(-4.0, -3.0)))
	world.horizon.watch(coop, at(COOP_AT), 1.6, 2.7)
	for i in 3:
		var nest := Nest.new()
		nest.hen_kind = i
		nest.hidden = false
		nest.high = Coop.box(i).y
		nest.stands = 0.60
		nest.position = Coop.box(i)
		nest.world = world
		coop.add_child(nest)
		nest.fill()
		nests.append(nest)
	for i in HIDDEN.size() + 1:
		var nest := Nest.new()
		nest.world = world
		if i < HIDDEN.size():
			world.stand(nest, at(HIDDEN[i]), at(Vector2(-1.0, -2.0)))
		else:
			nest.position = Vector3(-0.75, Barn.LOFT, -1.6)
			barn.add_child(nest)
		nests.append(nest)
	var some := range(3, nests.size())
	some.shuffle()
	for i in 3:
		nests[some[i]].fill()


func _bed_at(i: int) -> Vector2:
	return Vector2(1.75 if i % 2 == 0 else 4.1, -8.85 - 0.92 * int(i / 2.0))


## The garden behind its white fence: eight beds in two columns, and the scarecrow, who wears one of her own hats.
func _garden() -> void:
	for i in BEDS.size():
		var bed := Bed.new()
		bed.kind = BEDS[i]
		bed.which = i
		bed.name = "Bed%d" % i
		bed.world = world
		var place := _bed_at(i)
		world.stand(bed, at(place), at(place + Vector2(0.0, 5.0)))
		beds.append(bed)
	var s := Props.start(world)
	var crow: Node3D = s.put("scarecrow:bare", at(SCARECROW), at(SCARECROW + Vector2(0.0, 5.0)))
	s.finish()
	if crow != null and crow.has_meta("hat"):
		var mine: Array = Items.clothes_for("head").filter(func(id: String) -> bool: return Game.has(id) and not Game.is_wearing(id))
		var hat := Outfit.piece(mine[-1] if not mine.is_empty() else "hat_cowboy")
		hat.transform = Transform3D(crow.basis, crow.transform * (crow.get_meta("hat") as Vector3))
		crow.get_parent().add_child(hat)


## Hilla on her veranda, Kaura with his broom in the yard, and the cat of the farm, who does nothing at all.
func _cats() -> void:
	var porch := Node3D.new()
	porch.position = Vector3(-1.35, Farmhouse.LOW, -Farmhouse.DEEP * 0.5 - 0.75)
	porch.rotation.y = -0.3
	house.add_child(porch)
	var hilla: Node3D = BusyCat.place(world, Vector3.ZERO, Vector3.ZERO, {"name": "Hilla", "on": porch, "moves": true, "work": "knit", "also": ["drink", "sit", "wave"],
			"coat": {"build": "round", "fur": [Color("f0c98d"), Color("c4925f")], "belly": Pal.CREAM, "patches": [Pal.GINGER, Pal.DARK, Pal.GINGER]}, "gear": "scarf_red",
			"lines": ["Mansikki odottaa lypsäjää navetan vieressä."]})
	var kaura: Node3D = BusyCat.place(world, at(Vector2(1.2, -2.6)), at(Vector2(6.0, -4.0)), {"name": "Kaura", "solid": false, "work": "sweep", "also": ["drink", "sit", "stretch"],
			"coat": {"build": "cat", "fur": Pal.GREY, "belly": Pal.WHITE, "socks": Pal.WHITE, "bib": 0.7}, "gear": "bowtie_leaf",
			"lines": ["Kaneli pitää omenista. Tarjoa sille yksi!"]})
	# (What they really say: news.gd.)
	news = News.new()
	news.name = "News"
	news.world = world
	news.farm = self
	news.hilla = hilla
	news.kaura = kaura
	add_child(news)
	BusyCat.place(world, at(Vector2(-4.7, -3.7)), at(Vector2(2.0, -4.0)), {"solid": false, "work": "", "also": ["sleep", "loaf", "wash", "stretch"], "size": 0.92,
			"coat": {"build": "slim", "fur": Pal.DARK, "belly": Pal.WHITE, "socks": Pal.WHITE, "bib": 0.9}})


## The proud rooster crows once, when she comes to the farm for the first time in a game.
func _process(_delta: float) -> void:
	if not _later.is_empty():
		_later.pop_front().call()
		return
	if _crowed or world == null or world.player == null or not world.player.is_physics_processing():
		return
	if world.planet.arc(world.player.global_position.normalized(), at(Vector2(2.0, -4.0))) < 19.0:
		_crowed = true
		Sfx.play("crow", -9.0)


## The place on the ground at `spot`, given in the metres of a house.
func _of(house: Node3D, spot: Vector3) -> Vector3:
	return (house.transform * spot).normalized()


func _ring(places: Array) -> Array:
	var dirs := []
	for place: Vector2 in places + [places[0]]:
		dirs.append(at(place))
	return dirs


func _fences() -> void:
	for ring: Array in [PONIES, COWS, SHEEP, PIGS, GARDEN]:
		world.pens.append(ring.map(at))
	var hop := Hop.new()
	hop.name = "Hop"
	hop.world = world
	hop.middle = at(Vector2(-6.0, 0.0))
	hop.fences = [
		Props.fence(world, "rail", _ring(PONIES), [at(Vector2(0.3, 6.5))]),
		Props.fence(world, "rail", _ring(COWS), [at(Vector2(-13.6, -2.2))]),
		Props.fence(world, "rail", _ring(SHEEP), [at(Vector2(-10.4, -5.2))]),
		Props.fence(world, "woven", _ring(PIGS), []),
	]
	add_child(hop)
	Props.fence(world, "picket", _ring(GARDEN), [at(Vector2(2.4, -7.7))])


func _things() -> void:
	var s := Props.start(world)
	var yard := at(Vector2(-1.5, -2.0))
	# The gate, with the name of the farm.
	s.put("rose_arch", at(GATE_AT), at(GATE_AT + Vector2(4.0, -2.0)))
	s.put("milk_stand", at(Vector2(10.4, -8.7)), at(Vector2(9.6, -5.5)))
	# The yard.
	s.put("well", at(WELL_AT), yard)
	s.put("wagon:hay", at(WAGON_AT), at(WAGON_AT + Vector2(-4.0, 0.3)))
	s.put("bench", at(Vector2(4.2, -6.7)), at(Vector2(3.4, -3.0)))
	s.put("wheelbarrow", at(Vector2(0.4, 2.2)), at(Vector2(-3.0, 4.0)))
	s.put("tool_rack", at(Vector2(-0.35, -10.4)), at(Vector2(-4.0, -10.0)))
	s.put("bird_bath", at(Vector2(-6.9, -8.6)), yard)
	s.put("trough", at(Vector2(-1.8, 7.2)), at(Vector2(-1.8, 3.0)))
	var mud := Mud.new()
	mud.name = "Mud"
	mud.world = world
	world.stand(mud, at(MUD_AT), at(MUD_AT + Vector2(0.0, -3.0)))
	s.put("trough:feed", at(Vector2(4.4, -1.1)), at(Vector2(3.0, 1.0)))
	s.put("hay_bale:round", at(Vector2(-15.6, 8.6)), at(Vector2(-12.0, 9.0)))
	s.put("hay_bales", at(Vector2(-17.0, -8.2)), at(Vector2(-13.0, -9.0)))
	s.put("trough", at(Vector2(-13.4, -5.9)), at(Vector2(-13.0, -9.0)))
	s.put("beehives", at(Vector2(-1.6, -15.4)), yard)
	var line_a := at(Vector2(-7.9, -13.4))
	s.put("clothes_line", line_a, at(Vector2(-7.4, -9.0)), {"turn": 80})
	s.finish()


func _animals() -> void:
	world.herds.append_array([
		["cow", 1, [1], at(Vector2(-16.4, 5.0)), 3.2], ["calf", 1, [0], at(Vector2(-16.4, 5.0)), 3.2],
		["sheep", 3, [0, 1], at(Vector2(-13.8, -9.8)), 3.4], ["lamb", 2, [0], at(Vector2(-13.8, -9.8)), 3.2],
		["pig", 1, [0], at(Vector2(3.1, 0.9)), 1.2], ["piglet", 3, [0, 1], at(Vector2(3.1, 0.9)), 1.2],
		["hen", 1, [2], at(Vector2(4.4, -3.9)), 2.6], ["hen", 2, [3, 4], at(Vector2(5.0, -3.6)), 3.0], ["rooster", 1, [0], at(Vector2(2.0, -4.0)), 3.0],
		["foal", 1, [0], at(Vector2(-4.6, 11.6)), 1.6],
		["duck", 4, [0, 1], at(Vector2(9.3, 5.4)), 2.2],
	])


## Kaneli and Tuisku, each in a frame of its own, for a pony takes a while to make; then their jumps.
func _pony(i: int) -> void:
	var pony := Pony.new()
	pony.name = ["Kaneli", "Tuisku"][i]
	pony.called = pony.name
	pony.variant = i
	pony.world = world
	pony.home = at([Vector2(-3.0, 10.9), Vector2(-6.0, 11.0)][i])
	pony.roam = 2.2
	pony.brushes = brushes
	add_child(pony)
	ponies.append(pony)
	if i == 0:
		foal = Foal.new()
		foal.name = "Foal"
		foal.world = world
		foal.pony = pony
		foal.paddock = paddock_of
		add_child(foal)


func _brushes() -> void:
	brushes = BrushBox.new()
	brushes.name = "BrushBox"
	brushes.world = world
	world.stand(brushes, at(BRUSH_AT), at(BRUSH_AT + Vector2(-0.6, -3.0)))


func _jumps() -> void:
	var course := Course.new()
	course.name = "Course"
	course.world = world
	course.ponies = ponies
	add_child(course)
	course.build(JUMPS.map(func(jump: Array) -> Array: return [at(jump[0]), at(jump[1])]))


## Six apple trees beyond the pond, and two baskets under them.
func _orchard() -> void:
	for i in ORCHARD.size():
		var tree := AppleTree.new()
		tree.name = "AppleTree%d" % i
		tree.world = world
		tree.shape = "apple_old" if i % 3 == 1 else "apple"
		tree.size = [1.0, 0.92, 1.06, 0.95, 1.05, 0.9][i]
		world.stand(tree, at(ORCHARD[i]), at(ORCHARD[i] + Vector2(cos(i * 2.1), sin(i * 2.1))))
		trees.append(tree)
	var s := Props.start(world)
	s.put("basket_apples", at(Vector2(8.1, 13.4)), at(Vector2(4.0, 8.0)))
	s.put("basket", at(Vector2(8.7, 13.9)), at(Vector2(4.0, 8.0)))
	s.finish()


func _tractor() -> void:
	tractor = Tractor.new()
	tractor.name = "Tractor"
	tractor.world = world
	world.stand(tractor, at(TRACTOR_AT), at(TRACTOR_AT + Vector2(4.0, -0.9)))


## The hay fork at the wagon, and the three paddocks where hay is eaten.
func _hay() -> void:
	hay_fork = HayFork.new()
	hay_fork.name = "HayFork"
	hay_fork.world = world
	hay_fork.ponies = ponies
	hay_fork.paddock = paddock_of
	world.stand(hay_fork, at(WAGON_AT), at(WAGON_AT + Vector2(-0.3, -4.0)))


## A direction as metres east and south of the farm's middle: the other way round than at().
func metres(dir: Vector3) -> Vector2:
	var here := at(Vector2.ZERO)
	var way := Vector2(dir.dot((at(Vector2(0.1, 0.0)) - here).normalized()), dir.dot((at(Vector2(0.0, 0.1)) - here).normalized()))
	return way.normalized() * float(world.planet.arc(here, dir))


## In which paddock this direction is: "ponies", "cows", "sheep", or "" in none of them.
func paddock_of(dir: Vector3) -> String:
	var here := metres(dir)
	for it: Array in [["ponies", PONIES], ["cows", COWS], ["sheep", SHEEP]]:
		if Geometry2D.is_point_in_polygon(here, PackedVector2Array(it[1])):
			return it[0]
	return ""


## Mansikki, who waits for a milker in the shed beside the barn.
func _milk() -> void:
	milking = Milking.new()
	milking.name = "Milking"
	milking.world = world
	milking.position = barn.milking_place()
	barn.add_child(milking)


## Pilvi, who waits for the shears.
func _wool() -> void:
	shearing = Shearing.new()
	shearing.name = "Shearing"
	shearing.world = world
	world.stand(shearing, at(SHEARING_AT), at(Vector2(-7.0, -6.5)))
