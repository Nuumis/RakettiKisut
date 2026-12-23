extends RefCounted
## Furnishes a place with many things of the props kit for few draws: all that stands still
## within some ten metres is sewn into two skins (the small things, which are not drawn from
## far away, and the big ones). Lamps, swings and fountains stay as they are, and seats and solids
## work as always. Props.start(world) makes one:
##
##     var set_out := Props.start(world)
##     var table := set_out.put("picnic_table", dir, toward)              # as world.stand(): its front toward a place
##     set_out.on(table, "cake", Vector2(0.2, -0.1), 30.0)                # on its top: metres to its right and to its back, and a turn
##     set_out.put("sack:flour", dir, toward, {"turn": 20, "size": 1.1, "colors": {"cloth": Pal.HAY}})
##     set_out.stand(Props.signpost([...]), dir, toward, 0.4)             # any node of your own, not sewn if it has a script
##     set_out.finish()                                                   # (once, at the end)
##
## These words may be in the last argument of put() and on():
##   colors   the model's paints, by name: see Props.paints()
##   turn     degrees more to the left (put() only: on() has its own)
##   size     1 is as it was made
##   lift     metres above the ground (less than 0 sinks it)
##   tilt     Vector3 in degrees: a ladder that leans, a barrel on its side
##   rests    false: nobody can sit on it
##   solid    false: she walks through it
##   lit      true: a lamp shines by day too; false: never

const Melt := preload("res://scripts/props/melt.gd")

## What stands within this many metres of the first one goes into the same skin.
const ROOM := 9.0
## Things no bigger than this are small: they are not drawn from further than this away.
const SMALL := 0.8
const SMALL_SEEN := 30.0
const BIG_SEEN := 120.0

var world: Node3D
var _make: Callable
var _radius: Callable
var _all: Node3D
var _put: Array = []  # [node, dir, radius]


func _init(on_world: Node3D, make: Callable, radius: Callable) -> void:
	world = on_world
	_make = make
	_radius = radius
	_all = Node3D.new()
	_all.name = "Props"
	world.add_child(_all)


## Stands a thing of the kit on the ground at `dir`, its front (-Z) toward the place `toward`.
func put(what: String, dir: Vector3, toward: Vector3, how := {}) -> Node3D:
	var node: Node3D = _make.call(what, how.get("colors", {}), how)
	return stand(node, dir, toward, float(_radius.call(what)) * float(how.get("size", 1.0)), how)


## The same for a node of your own that reaches `radius` metres. Its still models that come from
## the kit are sewn together with the others.
func stand(node: Node3D, dir: Vector3, toward: Vector3, radius: float, how := {}) -> Node3D:
	var planet: Node3D = world.planet
	var frame: Basis = planet.upright_basis(dir, toward)
	frame = frame * Basis(Vector3.UP, deg_to_rad(float(how.get("turn", 0.0)))) * tilted(how)
	node.transform = Transform3D(frame.scaled_local(Vector3.ONE * float(how.get("size", 1.0))), planet.ground_point(dir) + dir * float(how.get("lift", 0.0)))
	_all.add_child(node)
	_put.append([node, dir, radius])
	if radius > 0.1 and how.get("solid", true) and world.has_method("note_thing"):
		world.note_thing(dir, maxf(radius + 0.35, 0.6))
	return node


## Puts a thing on the top of another: a cake on a table. `at`: metres to the right and to the back of
## the middle of its top. (A Vector3 counts from where the other stands on the ground.)
func on(other: Node3D, what: String, at: Variant = Vector2.ZERO, turn := 0.0, how := {}) -> Node3D:
	var node: Node3D = _make.call(what, how.get("colors", {}), how)
	var place: Vector3 = at if at is Vector3 else (other.get_meta("top", Vector3.ZERO) as Vector3) + Vector3(at.x, 0.0, at.y)
	place.y += float(how.get("lift", 0.0))
	node.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(turn)) * tilted(how) * Basis.from_scale(Vector3.ONE * float(how.get("size", 1.0))), place)
	other.add_child(node)
	return node


static func tilted(how: Dictionary) -> Basis:
	var tilt: Vector3 = how.get("tilt", Vector3.ZERO)
	return Basis.from_euler(tilt * (PI / 180.0)) if tilt != Vector3.ZERO else Basis.IDENTITY


## Sews it all together and tells the horizon about it.
func finish() -> void:
	var patches := []  # [middle, [[node, dir, radius] ...]]
	for one: Array in _put:
		var at: Vector3 = (one[0] as Node3D).position
		var home: Array = []
		var best := ROOM
		for patch: Array in patches:
			var far: float = (patch[0] as Vector3).distance_to(at)
			if far < best:
				best = far
				home = patch
		if home.is_empty():
			home = [at, []]
			patches.append(home)
		home[1].append(one)
	for patch: Array in patches:
		_sew(patch[0], patch[1])
	_put.clear()


func _sew(middle: Vector3, things: Array) -> void:
	var back := Transform3D(Basis.IDENTITY, -middle)
	var small := []
	var big := []
	for one: Array in things:
		var found := []
		Melt.find(one[0], back * (one[0] as Node3D).transform, found)
		for piece: Array in found:
			var shape: MeshInstance3D = piece[0]
			var size: Vector3 = (piece[1] as Transform3D).basis.get_scale().x * shape.mesh.get_aabb().size
			(small if maxf(size.x, maxf(size.y, size.z)) < SMALL else big).append(piece)
	var horizon: Node = world.get("horizon")
	for skins: Array in [[small, SMALL_SEEN], [big, BIG_SEEN]]:
		if (skins[0] as Array).is_empty():
			continue
		var patch := Node3D.new()
		patch.name = "Sewn"
		patch.position = middle
		_all.add_child(patch)
		var reach := 1.0
		var high := 0.5
		for skin in Melt.sew(skins[0], patch):
			skin.visibility_range_end = skins[1]
			var box := skin.get_aabb()
			for k in 8:
				var corner := box.get_endpoint(k)
				var up := corner.dot(middle.normalized())
				high = maxf(high, up)
				reach = maxf(reach, (corner - middle.normalized() * up).length())
		if horizon != null:
			horizon.watch(patch, middle.normalized(), reach, high)
	# What moves or shines by itself rests while it is out of sight.
	if horizon != null:
		for one: Array in things:
			if _has_shapes(one[0]):
				horizon.watch(one[0], one[1], maxf(float(one[2]), 0.5), 3.2, true)


static func _has_shapes(node: Node) -> bool:
	for child in node.get_children():
		if child is VisualInstance3D or _has_shapes(child):
			return true
	return false
