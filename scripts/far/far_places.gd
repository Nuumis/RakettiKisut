extends Node3D
## What the small places on the ten other planets have in common (NAME_places.gd in this folder, one file for each planet):
## a few corners with furniture, some cats that do something, and something for her to do.
##
##     await FarPlaces.build(self, preload("res://scripts/far/mars_places.gd").new())      near the end of a planet's _ready()
##
## A planet's script says which corners there are, and each of them furnishes itself:
##
##     func corners() -> Array:
##         return [_camp, _jellies]                       each is built by itself, with a rest between them
##
##     func _camp() -> void:
##         var here := corner(world.village(Vector2(14, 14)), 4.0, world.village(Vector2.ZERO))
##         here.put("tent:tipi", Vector2(-2.0, 1.5), Vector2.ZERO)            a thing of props.gd; its front toward a place
##         here.cat(Vector2(0.6, 0.8), Vector2.ZERO, {"work": "drink"})       a cat of busy_cat.gd
##         here.stand(toy, Vector2(1.0, 0.0))                                 any node of your own
##         here.finish()
##
## All places in a corner are metres to its right (x) and to its back (y) from its middle, seen by one who looks where its
## front is turned. What is in a corner is asleep and not drawn while she is further from it than SEEN: these planets
## have no horizon.gd. The rocket and the places to dig (far_digs.gd) keep off all of it.

const Props := preload("res://scripts/props.gd")
const BusyCat := preload("res://scripts/busy_cat.gd")
const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Spot := preload("res://scripts/games/spot.gd")

## Further away than this, along the ground, a corner sleeps.
const SEEN := 46.0

## Set by add_part().
var world: Node3D
var all: Array[Nook] = []

var _look_again := 0.0


## Adds the places to a planet and builds them, one corner after the other. (`await` it.)
static func build(on_world: Node3D, places: Node3D) -> void:
	on_world.add_part(places, "Places")
	for one: Callable in places.corners():
		one.call()
		await on_world.rest()


## The corners of this planet: functions that build them. (Each planet has its own.)
func corners() -> Array:
	return []


## A new corner round `middle`, `size` metres to each side, its front toward the place `toward`.
func corner(middle: Vector3, size: float, toward: Vector3) -> Nook:
	var here := Nook.new()
	here.world = world
	here.middle = middle
	here.size = size
	here.toward = toward
	all.append(here)
	add_child(here)
	# The rocket does not land on it, also while it is asleep.
	var clear := Node3D.new()
	clear.position = world.planet.ground_point(middle)
	clear.set_meta("radius", size)
	clear.add_to_group("keep_clear")
	add_child(clear)
	return here


func _process(delta: float) -> void:
	_look_again -= delta
	if _look_again > 0.0 or world.player == null:
		return
	_look_again = 0.35
	var at: Vector3 = (world.player.global_position - world.global_position).normalized()
	for here in all:
		here.wake(world.planet.arc(at, here.middle) < SEEN)


## Metres from her to a place on this planet; far when she is not on foot here.
func from_her(point: Vector3) -> float:
	return (world.player.global_position as Vector3).distance_to(point) if world.space.here == world else INF


# ------------------------------------------------------------ one corner

class Nook extends Node3D:
	var world: Node3D
	var middle := Vector3.UP
	var size := 4.0
	var toward := Vector3.ZERO
	var cats: Array = []
	var _frame := Transform3D.IDENTITY
	var _kit: Props.Kit
	var _awake := true

	func _ready() -> void:
		name = "Nook"
		_frame = Transform3D(world.planet.upright_basis(middle, toward), world.planet.ground_point(middle))
		_kit = Props.start(world)

	## A place in this corner, as a direction from the middle of the planet.
	func at(place: Vector2) -> Vector3:
		return (_frame * Vector3(place.x, 0.0, place.y)).normalized()

	## The same as a point on the ground, `high` metres above it, seen from the planet.
	func point(place: Vector2, high := 0.0) -> Vector3:
		var on_ground: Vector3 = world.planet.ground_point(at(place))
		return on_ground + world.planet.up_at(on_ground) * high

	## Lying on the ground as it slopes there, its front toward `look`: for what she walks up on.
	func lying(place: Vector2, look := Vector2.ZERO) -> Transform3D:
		var ahead := (look - place).normalized() * 0.5
		var aside := Vector2(-ahead.y, ahead.x)
		var z := (point(place - ahead) - point(place + ahead)).normalized()
		var x := (point(place + aside) - point(place - aside)).normalized()
		var up := z.cross(x).normalized()
		return Transform3D(Basis(up.cross(z).normalized(), up, z), point(place))

	## A thing of the props kit; the last argument as in props/kit.gd.
	func put(what: String, place: Vector2, look := Vector2.ZERO, how := {}) -> Node3D:
		return _kit.put(what, at(place), at(look), how)

	func on(other: Node3D, what: String, place: Variant = Vector2.ZERO, turn := 0.0, how := {}) -> Node3D:
		return _kit.on(other, what, place, turn, how)

	## A node of your own that stands still and is sewn together with the rest.
	func model(node: Node3D, place: Vector2, look := Vector2.ZERO, radius := 0.4) -> Node3D:
		return _kit.stand(node, at(place), at(look), radius)

	## A node of your own that moves or can be used.
	func stand(node: Node3D, place: Vector2, look := Vector2.ZERO) -> Node3D:
		node.transform = Transform3D(world.planet.upright_basis(at(place), at(look)), point(place))
		add_child(node)
		return node

	func cat(place: Vector2, look: Vector2, how: Dictionary) -> Node3D:
		how["parent"] = self
		var one := BusyCat.place(world, at(place), at(look), how)
		cats.append(one)
		return one

	## A cat that sells: it stands on a crate behind the counter of a market stall, so that one sees it.
	func seller(stall: Node3D, how: Dictionary) -> Node3D:
		var stool := Node3D.new()
		stool.position = Vector3(0.0, 0.30, 0.05)
		var behind := Node3D.new()
		add_child(behind)
		behind.transform = stall.transform
		behind.add_child(stool)
		how.merge({"on": stool, "solid": false, "pet": false})
		var one := BusyCat.place(world, middle, toward, how)
		cats.append(one)
		return one

	## A string of paper lanterns between two poles of the kit.
	func lights(from: Vector2, to: Vector2, sag := 0.4) -> void:
		add_child(Props.lights(point(from, 2.42), point(to, 2.42), sag))

	func bunting(from: Vector2, to: Vector2, sag := 0.35) -> void:
		add_child(Props.bunting(point(from, 2.42), point(to, 2.42), sag))

	## A place with a button: "Soita", and what happens when she presses it.
	func button(word: String, place: Vector2, done: Callable, near := 1.5, high := 0.3) -> Spot:
		var spot := Spot.new()
		spot.line = "[E]  " + word
		spot.near = near
		spot.position = point(place, high)
		spot.used.connect(done)
		add_child(spot)
		return spot

	func finish() -> void:
		var sewn := _kit._all
		_kit.finish()
		sewn.reparent(self)
		wake(false)

	func wake(yes: bool) -> void:
		if yes == _awake:
			return
		_awake = yes
		visible = yes
		process_mode = Node.PROCESS_MODE_INHERIT if yes else Node.PROCESS_MODE_DISABLED
