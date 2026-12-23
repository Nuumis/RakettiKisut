extends Node3D
## What the three forests have in common: places in metres from the middle of the wood, and ground that is kept open among
## the trees.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Nature := preload("res://scripts/nature.gd")
const Props := preload("res://scripts/props.gd")
const Mushrooms := preload("res://scripts/mushrooms.gd")
const TreeBirds := preload("res://scripts/critters/tree_birds.gd")
const Shafts := preload("res://scripts/woods/shafts.gd")
const BusyCat := preload("res://scripts/busy_cat.gd")

var world
var plants: Node3D
var middle := Vector2.ZERO   # the wood's own, in village metres
var rng := RandomNumberGenerator.new()

var _glades: Array = []      # [where, the cosine of how far no tree stands]
var _lanes: Array = []       # [from, to, metres to each side]


## A place in this wood: metres east and south of its middle.
func at(x: float, y: float) -> Vector3:
	return world.around(middle, Vector2(x, y))


## No tree, bush or stone comes here. (Ferns, flowers and moss do, but not where `bare` metres are given; animals may walk there.)
func glade(x: float, y: float, metres: float, bare := 0.0) -> void:
	var dir := at(x, y)
	_glades.append([dir, cos(metres / world.planet.ground_radius)])
	if bare > 0.0:
		world.mown.append([dir, bare])


## Nor within `metres` of the line from `a` to `b`.
func lane(a: Vector2, b: Vector2, metres: float) -> void:
	_lanes.append([at(a.x, a.y), at(b.x, b.y), metres])


## No trunk stands in the rings of mushrooms (mushrooms.gd). To be called when `middle` is set.
func spare_mushrooms() -> void:
	for it: Array in Mushrooms.IN_WOODS:
		if world.get(it[0]) == middle:
			glade(it[1], it[2], 1.4)


func may(dir: Vector3) -> bool:
	for spot: Array in _glades:
		if dir.dot(spot[0]) > spot[1]:
			return false
	for way: Array in _lanes:
		var a: Vector3 = way[0]
		var b: Vector3 = way[1]
		var along := clampf((dir - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		if dir.distance_to(a.lerp(b, along)) * world.planet.ground_radius < way[2]:
			return false
	return true


func put(kind: String, x: float, y: float, how := {}) -> float:
	return Nature.put(plants, kind, at(x, y), rng, how)


## One thing on the ground here, turned toward another place, that the horizon knows.
func stand(node: Node3D, x: float, y: float, toward: Vector2, radius: float, high: float, rests := false) -> Node3D:
	var dir := at(x, y)
	world.stand(node, dir, at(toward.x, toward.y))
	world.horizon.watch(node, dir, radius, high, rests)
	return node


## Birds in the trunks of this wood (critters/tree_birds.gd).
func birds() -> Node3D:
	var flock := TreeBirds.new()
	flock.name = "TreeBirds"
	flock.world = world
	add_child(flock)
	return flock


## More trees between `from` and `to` metres from the middle, as near to each other as `gap`, wherever there is room: the
## wall of the wood behind which nothing is seen. `stems`: where trees stand already (Nature.grove() gives them).
func wall(kinds: Array, from: float, to: float, gap: float, stems: Array, how := {}, from_road := 2.0) -> void:
	var here := Vector2.ZERO
	var close := cos(gap / world.planet.ground_radius)
	var a := rng.randf() * TAU
	var out := from
	while out <= to:
		a += gap * 0.62 / out
		if a > TAU * 1.5:
			a -= TAU
			out += gap * 0.8
		here = Vector2.from_angle(a) * (out + rng.randf_range(-0.6, 0.6))
		var dir := at(here.x, here.y)
		if not may(dir) or world.is_taken(dir) or not world.is_open(dir, from_road) or stems.any(func(stem: Vector3) -> bool: return stem.dot(dir) > close):
			continue
		var words := {"size": rng.randf_range(0.92, 1.18)}
		words.merge(how, true)
		put(kinds[rng.randi() % kinds.size()], here.x, here.y, words)
		stems.append(dir)


## Shafts of sunlight at these places: [x, y, how many beside each other, how strong].
func sunshine(places: Array, wide := 0.8, light := Color("fff2b8")) -> void:
	var shafts := Shafts.new()
	shafts.name = "Shafts"
	shafts.world = world
	shafts.light = light
	for it: Array in places:
		shafts.fall(at(it[0], it[1]), it[2], it[3], wide)
	add_child(shafts)
	world.horizon.watch(shafts, at(0.0, 0.0), 14.0, 9.0)
