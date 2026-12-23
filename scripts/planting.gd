extends Node3D
## Trees, bushes, flowers, stones and other small things in great numbers. All copies
## of one model on the same piece of ground (about 19 metres wide) are drawn in one go,
## so a thousand flowers cost no more to draw than ten. What is behind the edge of the
## planet is not drawn at all (horizon.gd).
##
##     var plants := Planting.new()
##     world.add_part(plants, "WoodsPlants")
##     plants.put("birch", dir, 1.1, rng.randf() * TAU, {"solid": 0.22, "sway": 0.01})
##     plants.finish()                              # (when all are planted; forgotten, it happens at the end of the frame)
##
## `model` is the name of a sculpted model (models/*.res, see clay.gd) or a [mesh, material]
## pair. `size` is a number or a Vector3. These words may be in the last argument:
##   colors   the model's paints, as for Clay.paint()
##   sway     how much it moves in the wind (Clay.paint())
##   solid    the radius of its trunk: she and the animals go round it
##   high     how high the trunk is (3 metres)
##   shadow   false: it casts no shadow (small plants should not)
##   far      it is not drawn from further away than this many metres (small plants: 30 to 45)
##   lift     metres above the ground (less than 0 sinks it)
##   lean     true: it stands at right angles to the slope, not straight up
##   tilt     it leans over this many degrees
##   some     true: only every second one is planted in the browser version
## and for the plants and stones of the nature kit (nature.gd, which knows all these for each kind):
##   tint     Vector2: a little lighter or darker (x), warmer or cooler (y), about -0.1 to 0.1
##   solids   what she bumps into, or can climb on, when it is not only a trunk: see solids()
##   far      it is drawn only so near (metres), and ducks where the camera would run into it, like a flower
##   through  true: it does not push the camera up to her when it stands between them; its leaves and its trunk open
##            there instead. (All trees and bushes of the kit do this, but not the old oak and big willows, which are too
##            thick: a camera that jumps at every tree is hard to look at.)
## (Grass takes the colour of the ground it grows from, unless it is given `colors`.)
##
## Everything that covers the whole planet, grass above all, should be planted only when she
## comes near: plants.grow_later(func(dir, wide, rng): ...), or easier: Nature.carpet().

const Clay := preload("res://scripts/clay.gd")
const Garden := preload("res://scripts/garden.gd")

const PATCH := 19.0
const THICK := 0.45  # the camera goes round a trunk with a larger radius, whatever `through` says

## Set by add_part().
var world

var _batches := {}  # [mesh, material, patch, shadow, far] -> list of Transform3D
var _hard := {}     # (patch, does the camera go through) -> list of [Shape3D, Transform3D]: the trunks that are not solid yet
var _count := 0
var _waiting := false


func put(model: Variant, dir: Vector3, size: Variant = 1.0, turn := 0.0, how := {}) -> void:
	_count += 1
	if how.get("some", false) and Controls.light and _count % 2 == 0:
		return
	if not _waiting:
		_waiting = true
		_finish_waiting.call_deferred()
	var planet: Node3D = world.planet
	var up := dir
	if how.get("lean", false):
		var toward: Vector3 = planet.upright_basis(dir, planet.plaza_dir).x * 0.5 / planet.ground_radius
		var aside: Vector3 = dir.cross(toward.normalized()) * 0.5 / planet.ground_radius
		var a: Vector3 = planet.ground_point((dir + toward).normalized()) - planet.ground_point((dir - toward).normalized())
		var b: Vector3 = planet.ground_point((dir + aside).normalized()) - planet.ground_point((dir - aside).normalized())
		up = a.cross(b).normalized()
		if up.dot(dir) < 0.0:
			up = -up
	var frame: Basis = planet.upright_basis(dir, planet.plaza_dir)
	if up != dir:
		frame = Basis(Quaternion(dir, up)) * frame
	frame = frame.rotated(up, turn)
	if how.has("tilt"):
		frame = frame.rotated(frame.x, -deg_to_rad(float(how["tilt"])))
	var scl: Vector3 = size if size is Vector3 else Vector3.ONE * float(size)
	var at: Vector3 = planet.ground_point(dir) + dir * float(how.get("lift", 0.0))
	var place := Transform3D(frame.scaled_local(scl), at)
	var through: bool = how.get("through", false) and model is String and Garden.has(model) and float(how.get("solid", 0.0)) * scl.x < THICK
	if model is String and Garden.has(model):
		var garden: Node3D = Garden.of(world)
		var colors: Dictionary = how.get("colors", {})
		var over: Color = garden.tone(model, dir) if colors.is_empty() else Color.WHITE
		garden.add(model, colors, place, how.get("tint", Vector2.ZERO), -maxf(float(how.get("solid", 0.0)) * scl.x, 0.3 if how.has("solids") else 0.05) if through and not how.has("far") else float(how.get("far", 0.0)), how.get("shadow", true), over)
	else:
		var shape: Mesh
		var paint: Material
		if model is Array:
			shape = model[0]
			paint = model[1]
		else:
			shape = Clay.mesh(model)
			paint = Clay.paint(model, how.get("colors", {}), how.get("sway", 0.0))
		var key := [shape, paint, _patch(dir), how.get("shadow", true), float(how.get("far", 0.0))]
		if not _batches.has(key):
			_batches[key] = []
		_batches[key].append(place)
	if how.has("solid") and float(how["solid"]) > 0.0:
		var thick := float(how["solid"]) * scl.x
		_make_solid(dir, frame, at, [["post", float(how["solid"]), float(how.get("high", 3.0))]], scl, "", through)
		world.note_thing(dir, maxf(thick + 0.45, 0.8))
		if float(how.get("high", 3.0)) >= 3.0 and thick > 0.10 and thick < 0.55 and not (model is String and model.begins_with("magic")):
			world.trunks.append([dir, at, frame.y.normalized(), thick * 0.88, float(how.get("high", 3.0)) * scl.y])  # (elaimet1: squirrels climb these)
	if how.has("solids"):
		_make_solid(dir, frame, at, how["solids"], scl, model if model is String else "", through)
		world.note_thing(dir, float(how.get("room", 1.0)) * maxf(scl.x, scl.z))


## `grow(dir, wide, rng)` is called once for each piece of ground, the first time she comes near it, and may put small
## plants within `wide` metres of `dir`. They cost nothing before that. `rng` gives the same numbers every time. If it is
## much work, give back a function that does a little each time and says false when all is done (as Nature.carpet() does).
func grow_later(grow: Callable) -> void:
	Garden.of(world).grow_later(grow)


func _finish_waiting() -> void:
	if _waiting:
		finish()


## Draws everything that has been put here, and makes the trunks solid. New things can be put
## after this and finish() called again, but each call makes batches of its own.
func finish() -> void:
	_waiting = false
	for key: Vector2i in _hard:
		# All shapes first, then into the world: adding them one by one to a body that is there already is slow.
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		for one: Array in _hard[key]:
			var part := body.create_shape_owner(body)
			body.shape_owner_set_transform(part, one[1])
			body.shape_owner_add_shape(part, one[0])
		add_child(body)
		if key.y == 1:
			Garden.let_through(body)
	_hard.clear()
	for key: Array in _batches:
		var list: Array = _batches[key]
		var shape: Mesh = key[0]
		var middle := Vector3.ZERO
		for place: Transform3D in list:
			middle += place.origin
		middle /= list.size()
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = shape
		batch.instance_count = list.size()
		var reach := 0.0
		var big := shape.get_aabb().size.length()
		for i in list.size():
			var place: Transform3D = list[i]
			reach = maxf(reach, place.origin.distance_to(middle) + big * place.basis.x.length() * 0.5)
			place.origin -= middle
			batch.set_instance_transform(i, place)
		var shown := MultiMeshInstance3D.new()
		shown.multimesh = batch
		shown.material_override = key[1]
		shown.position = middle
		if not key[3]:
			shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if key[4] > 0.0:
			shown.visibility_range_end = float(key[4]) + PATCH * 0.5
		add_child(shown)
		if world.get("horizon") != null:
			world.horizon.watch(shown, middle.normalized(), reach, big * 1.2, false, big)
	_batches.clear()


## Which piece of ground `dir` is on.
func _patch(dir: Vector3) -> int:
	var a := dir.abs()
	var face: int
	var u: float
	var v: float
	if a.x >= a.y and a.x >= a.z:
		face = 0 if dir.x > 0.0 else 1
		u = dir.y / a.x
		v = dir.z / a.x
	elif a.y >= a.z:
		face = 2 if dir.y > 0.0 else 3
		u = dir.x / a.y
		v = dir.z / a.y
	else:
		face = 4 if dir.z > 0.0 else 5
		u = dir.x / a.z
		v = dir.y / a.z
	var many := maxi(roundi(world.planet.ground_radius * PI * 0.5 / PATCH), 1)
	# (atan makes the pieces about equally wide everywhere)
	var i := clampi(int((atan(u) / (PI * 0.5) + 0.5) * many), 0, many - 1)
	var j := clampi(int((atan(v) / (PI * 0.5) + 0.5) * many), 0, many - 1)
	return (face * many + j) * many + i


func _make_solid(dir: Vector3, frame: Basis, at: Vector3, list: Array, scl: Vector3, model: String, through: bool) -> void:
	var key := Vector2i(_patch(dir), int(through))
	if not _hard.has(key):
		_hard[key] = []
	var place := Transform3D(frame.orthonormalized(), at)
	for one: Array in solids(list, scl, model):
		_hard[key].append([one[0], place * (one[1] as Transform3D)])


static var _shapes := {}  # (trunks of the same thickness are one shape, and stones of about the same size)


## What is hard in a thing, as [Shape3D, Transform3D] pairs. `list` tells it, in the model's own metres:
##   ["post", radius, high]            a trunk standing on the ground
##   ["roll", from, to, radius]        a log or a branch between two places
##   ["slab", middle, size, turn]      a box, turned by so many degrees round x, y and z
##   ["hull"]                          the shape of the model itself, without its hollows (stones)
static func solids(list: Array, scl := Vector3.ONE, model := "") -> Array:
	var made := []
	for one: Array in list:
		match one[0]:
			"post":
				var thick := snappedf(float(one[1]) * scl.x, 0.01)
				var high := snappedf(float(one[2]) * scl.y, 0.1)
				var key := Vector2(thick, high)
				if not _shapes.has(key):
					var post := CylinderShape3D.new()
					post.radius = thick
					post.height = high
					_shapes[key] = post
				made.append([_shapes[key], Transform3D(Basis.IDENTITY, Vector3.UP * (high * 0.5 - 0.2))])
			"roll":
				var a: Vector3 = (one[1] as Vector3) * scl
				var b: Vector3 = (one[2] as Vector3) * scl
				var roll := CapsuleShape3D.new()
				roll.radius = float(one[3]) * minf(scl.x, scl.y)
				roll.height = a.distance_to(b) + roll.radius * 2.0
				made.append([roll, Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) * 0.5)])
			"slab":
				var slab := BoxShape3D.new()
				slab.size = (one[2] as Vector3) * scl
				var turn: Vector3 = one[3] if one.size() > 3 else Vector3.ZERO
				made.append([slab, Transform3D(Basis.from_euler(turn * PI / 180.0), (one[1] as Vector3) * scl)])
			"hull":
				var rough := scl.snapped(Vector3.ONE * 0.05)
				var key := [model, rough]
				if not _shapes.has(key):
					var hull := ConvexPolygonShape3D.new()
					hull.points = Transform3D(Basis.from_scale(rough), Vector3.ZERO) * Garden.outline(model)
					_shapes[key] = hull
				made.append([_shapes[key], Transform3D.IDENTITY])
	return made
