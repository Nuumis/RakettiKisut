extends Node3D
## The guests of a flower bed, a meadow or a pond: bees, bumblebees and butterflies that go from flower to flower and
## sit down on them, dragonflies that dart over the water. Any place can have some:
##
##   var guests := FlowerGuests.new()
##   guests.world = world
##   add_child(guests)                                    its parent must stand at the middle of the planet
##   guests.visit(flowers, {"bee": 3, "butterfly": 2})     flowers: where their tops are (points of the world): they sit on them
##   guests.roam({"bee": 2, "butterfly": 3})                they live wherever she is, among the flowers that grow round her (garden.gd)
##   guests.hover(dir, 4.0, {"dragonfly": 3}, 0.6)         within 4 m of dir, about 0.6 m above the ground or the water
##
## Each guest is one draw. Those farther than 26 m from her are not drawn and do nothing.
## A number may also be a list of variants: {"butterfly": [2, 5]}.

const Critter := preload("res://scripts/critter.gd")

const SEEN := 26.0
## How fast each flies (metres a second), and how long it stays (seconds, from and to).
const WAYS := {"bee": [1.5, 1.6, 4.0], "bumblebee": [1.0, 2.5, 6.0], "butterfly": [1.0, 3.0, 9.0], "dragonfly": [2.6, 0.8, 3.5]}

## The flowers of the nature kit they like.
const FLOWERS := ["daisy", "clover", "dandelion", "poppy", "cornflower", "buttercup", "harebell", "fireweed", "lupin", "heather", "anemone", "tulip", "sunflower"]
## Those that roam are at most this far from her.
const ROAMS := 15.0

var world: Node

class Guest:
	var body: Node3D
	var spots: Array[Vector3] = []
	var sits := true
	var at := Vector3.ZERO
	var to := Vector3.ZERO
	var by := Vector3.ZERO
	var k := 1.0            # how much of its way it has gone; 1: it is there
	var long := 1.0
	var wait := 1.0
	var fast := 1.0
	var facing := Vector3.FORWARD
	var awake := true
	var roams := false

var guests: Array[Guest] = []
var _middle := Vector3.ZERO
var _clock := 0.0
var _round_her: Array[Vector3] = []   # the flowers near her, for those that roam
var _count := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 77


func visit(flowers: Array, who: Dictionary) -> void:
	var spots: Array[Vector3] = []
	spots.assign(flowers)
	if not spots.is_empty():
		_invite(spots, who, true)


func hover(dir: Vector3, metres: float, who: Dictionary, high := 0.6) -> void:
	var spots: Array[Vector3] = []
	var planet: Node = world.planet
	var east := dir.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	var south := dir.cross(east).normalized()
	for i in 14:
		var a := _rng.randf() * TAU
		var r := sqrt(_rng.randf()) * metres / float(planet.ground_radius)
		var one := (dir + (east * cos(a) + south * sin(a)) * r).normalized()
		var level := maxf((planet.ground_point(one) as Vector3).length(), float(planet.water_level) if float(planet.water_depth(one)) > 0.0 else 0.0)
		spots.append(one * (level + high * _rng.randf_range(0.7, 1.35)))
	_invite(spots, who, false)


func roam(who: Dictionary) -> void:
	var first := guests.size()
	_invite([Vector3.UP * 1000.0] as Array[Vector3], who, true)
	for g: Guest in guests.slice(first):
		g.roams = true
		g.awake = false
		g.body.visible = false
		g.body.set_process(false)


## The flowers round her are looked up now and then, and guests that were left behind fly in from a little way off.
func _find_flowers() -> void:
	if not guests.any(func(g: Guest) -> bool: return g.roams):
		return
	var her: Vector3 = world.player.global_position
	var there: bool = world.player.is_visible_in_tree() and her.length() < float(world.planet.ground_radius) + 14.0 and world.has_meta(&"garden")
	_round_her = world.get_meta(&"garden").tops_near(her, ROAMS, FLOWERS, 30) if there else ([] as Array[Vector3])
	for g in guests:
		if not g.roams:
			continue
		g.spots = _round_her
		if _round_her.is_empty():
			g.awake = false
			g.body.visible = false
			g.body.set_process(false)
		elif not g.awake or g.body.global_position.distance_to(her) > ROAMS * 1.5:
			var from := _round_her[_rng.randi() % _round_her.size()]
			for one in _round_her:
				if _rng.randf() < 0.3 and one.distance_to(her) > ROAMS * 0.6:
					from = one
					break
			g.at = from
			g.to = from
			g.k = 1.0
			g.wait = _rng.randf_range(0.5, 5.0)
			g.awake = true
			g.body.visible = true
			g.body.set_process(true)
			g.body.mood = "sit"
			var up := from.normalized()
			g.facing = (g.facing - up * g.facing.dot(up)).normalized()
			g.body.global_transform = Transform3D(Basis.looking_at(g.facing, up), from)
			g.body.own.settle()


func _invite(spots: Array[Vector3], who: Dictionary, sits: bool) -> void:
	for kind: String in who:
		var coats: Array = who[kind] if who[kind] is Array else range(int(who[kind]))
		for coat: int in coats:
			var g := Guest.new()
			g.body = Critter.new()
			g.body.species = kind
			g.body.variant = coat
			g.spots = spots
			g.sits = sits
			g.fast = WAYS[kind][0]
			g.at = spots[_rng.randi() % spots.size()]
			g.to = g.at
			g.wait = _rng.randf_range(0.0, 3.0)
			add_child(g.body)
			var up := g.at.normalized()
			g.facing = up.cross(Vector3(0.3, 0.5, 0.8)).normalized().rotated(up, _rng.randf() * TAU)
			g.body.mood = "sit" if sits else ""
			g.body.transform = Transform3D(Basis.looking_at(g.facing, up), g.at)
			g.body.own.settle()
			guests.append(g)


func _process(delta: float) -> void:
	_clock -= delta
	var look := _clock <= 0.0
	if look:
		_clock = 0.4
		_count += 1
		if _count % 4 == 1:
			_find_flowers()
	for g in guests:
		if look and not g.roams:
			var near: bool = (world.player.global_position as Vector3).distance_to(g.body.global_position) < SEEN
			if near != g.awake:
				g.awake = near
				g.body.visible = near
				g.body.set_process(near)
		if g.awake:
			_go(g, delta)


func _go(g: Guest, delta: float) -> void:
	if g.k >= 1.0:
		g.wait -= delta
		# She comes close to one that sits: up it goes.
		if g.sits and g.body.mood == "sit" and world.player.velocity.length() > 3.0 and (world.player.global_position as Vector3).distance_to(g.at) < 1.6:
			g.wait = 0.0
		if g.wait > 0.0 or g.spots.is_empty():
			return
		var next: Vector3 = g.spots[_rng.randi() % g.spots.size()]
		for i in 4:
			if next.distance_to(g.at) > 0.25 and next.distance_to(g.at) < 5.0 and not guests.any(func(o: Guest) -> bool: return o != g and o.to.is_equal_approx(next)):
				break
			next = g.spots[_rng.randi() % g.spots.size()]
		if next.is_equal_approx(g.at):
			g.wait = 1.0
			return
		g.to = next
		var up := g.at.normalized()
		var over := g.at.distance_to(next)
		g.by = (g.at + next) * 0.5 + up * (0.35 + 0.15 * over) + up.cross(next - g.at) * _rng.randf_range(-0.35, 0.35)
		g.long = maxf(over / g.fast, 0.5) * 1.15
		g.k = 0.0
		g.body.mood = ""
		return
	g.k = minf(g.k + delta / g.long, 1.0)
	var t := g.k * g.k * (3.0 - 2.0 * g.k)
	var at := g.at.lerp(g.by, t).lerp(g.by.lerp(g.to, t), t)
	var up := at.normalized()
	var way := (g.by - g.at).lerp(g.to - g.by, t)
	way -= up * way.dot(up)
	if way.length() > 0.02:
		g.facing = g.facing.slerp(way.normalized(), 1.0 - exp(-5.0 * delta)).normalized() if g.facing.dot(way.normalized()) > -0.95 else way.normalized()
	g.facing = (g.facing - up * g.facing.dot(up)).normalized()
	g.body.transform = Transform3D(Basis.looking_at(g.facing, up), at)
	if g.k >= 1.0:
		g.at = g.to
		var way_of: Array = WAYS[g.body.species]
		g.wait = _rng.randf_range(way_of[1], way_of[2])
		g.body.mood = "sit" if g.sits else ""
