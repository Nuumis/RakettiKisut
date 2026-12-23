extends Node3D
## What every room of her home is made with (see plan.gd for where they are, and ../home.gd for
## what decides which of them are seen).
##
## A room is a flat shape on the plan with a wall on each side. Its walls, its floor and its
## ceiling can only be seen from inside: the camera may stand outside a room and look in. What
## stands or hangs against a wall belongs to the bunch (`group`) of that wall, and melts away
## when the camera goes behind it. So every shape needs the right group: against(i) sets it.
##
## A room's script says in _init() what the room is like, and in furnish() puts everything into
## it. `paint` (paint.gd) takes all that never moves, and becomes one mesh. What moves is made
## with a paint of its own: part(). Things in the room that can be bought are in things.gd.
##
## Everything here is measured in the same way as on the plan: x to the right, z to the back,
## and up from the floor of the front door.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Clay := preload("res://scripts/clay.gd")
const Paint := preload("res://scripts/home/paint.gd")
const Plan := preload("res://scripts/home/plan.gd")
const Spot := preload("res://scripts/home/spot.gd")
const Join := preload("res://scripts/home/joinery.gd")
const Cast := preload("res://scripts/cat_cast.gd")
const Samples := preload("res://scripts/home/samples.gd")
const SampleBook := preload("res://scripts/home/sample_book.gd")
const PAINT_OPEN := preload("res://shaders/home_paint_open.gdshader")
const WALL := preload("res://shaders/home_wall.gdshader")
const WALL_OPEN := preload("res://shaders/home_wall_open.gdshader")
const FLOOR := preload("res://shaders/home_floor.gdshader")
const FLOOR_OPEN := preload("res://shaders/home_floor_open.gdshader")

## What she bumps into but the camera does not (see player.gd).
const SOLID := 4
## The bunch of everything that hangs from the ceiling, those of the insides of the doorways this
## room owns (one for each, in the order of `doorways`), and that of what never goes away.
const CEILING := 8
const DOORWAYS := 9
const STAYS := 15
## How long it takes for a bunch of things to melt away, in seconds.
const MELT := 0.22

## The colours the wood of the house has everywhere.
const BEAM := [Color("7d5236"), Color("57362a")]
const FRAME := [Color("a8764c"), Color("7a5036")]
const PLASTER := [Color("f3e9bf"), Color("d3bf90")]

## Set by home.gd: her home, and what this room is called on the plan.
var home
var id := ""

## Its corners on the plan, going round it, how high its floor is, and how high its ceiling is above that.
var corners: Array = []
var ground := 0.0
var high := 3.4
## What the walls, the floor and the ceiling look like: parameters of home_wall and home_floor.
var walls_look := {}
var floor_look := {}
## Where stairs come up through the floor, and where they go through the ceiling: a line on the plan.
var floor_hole := PackedVector2Array()
var ceiling_hole := PackedVector2Array()
## The windows: {"wall": i, "u": metres to the right of its middle, "wide", "low", "top" (above this floor),
## "arch", "deep", "frost": how milky, "bars": [across, up]}.
var windows: Array = []

## Do the painted things in here throw shadows? (Not where the sun never comes: it costs.)
var casts := true

## One for each side: {"frame": Transform3D (x right as seen from inside, y up, z toward the room, its
## origin in the middle of the wall at floor height), "long", "openings"}.
var walls: Array[Dictionary] = []
## The doors (of Plan.DOORS) whose insides belong to this room.
var doorways: Array[Dictionary] = []
var paint := Paint.new()
var body: StaticBody3D
var shell: MeshInstance3D
## True when everything in it is there.
var done := false
## True while it is drawn, and how far it has melted away as a whole, 0 to 1.
var seen := false
var washed := 0.0

var _gone := PackedFloat32Array()
var _wanted := PackedFloat32Array()
var _open := false        # something in it is melting or gone
var _whole_open := false  # ...the walls and the floor too
var _changed := false
var hides_her := false     # something in it stands between the camera and her
var _hole := 0.0           # ...and how far the hole in it is open
var _looks := 0
var _paint_open: ShaderMaterial
var _wall_paint: ShaderMaterial
var _wall_open: ShaderMaterial
var _floor_paint: ShaderMaterial
var _floor_open: ShaderMaterial
var hole_low := -0.145                       # see look_past(): on the stairs the steps behind her stay whole
var _wall_mesh: MeshInstance3D
static var _blind_look: StandardMaterial3D
var _floor_mesh: MeshInstance3D
var _painted: Array[MeshInstance3D] = []   # everything made with paint.gd
var _buyable: Array[Dictionary] = []
var _loose := []                            # [what else belongs to a bunch, which]
var _fins := []                             # [darkness beside or below a wall, through which wall it is seen, which wall it carries on]
var _plugs := {}                            # other room -> what closes the doorway to it for those who look from outside
var _panes := []                            # the glass: [points, normals, uvs, frost], melted into one mesh
## A cat has come to see her in this room.
var invited := false
## (For pictures: a cat at every place for one.)
static var every_perch := false
var _perches: Array = []
## What comes far out of a wall up to the ceiling: which wall, u of its middle, half its width, how deep.
var bulges: Array[Vector4] = []
var _guests: Array[Node3D] = []
var _things := []                            # everything in it that is drawn, and which of it is not drawn just now (peep)
var _unseen := {}
var _peeps := 0
var _own := {}                              # its first wallpaper and floor
var _dressed := {}                          # what she has chosen in place of them (samples.gd)
var _curtains: Array[Dictionary] = []
var _shadows: Array = []                    # what darkens the floor: [Transform2D, half size, how much]


func _init() -> void:
	_gone.resize(16)
	_wanted.resize(16)


# ------------------------------------------------------------ building it

## Works out its walls. home.gd calls this for all rooms before any is built.
func lay_out(doors: Array) -> void:
	var middle := Vector2.ZERO
	for c: Vector2 in corners:
		middle += c / corners.size()
	for i in corners.size():
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i + 1) % corners.size()]
		var half := (a + b) * 0.5
		var out := (b - a).orthogonal().normalized()
		if out.dot(half - middle) < 0.0:
			out = -out
		var frame := Transform3D(Basis(Vector3(-out.y, 0.0, out.x), Vector3.UP, Vector3(-out.x, 0.0, -out.y)), Vector3(half.x, ground, half.y))
		walls.append({"frame": frame, "long": a.distance_to(b), "openings": []})
	for door: Dictionary in doors:
		if door["from"] != id and door["to"] != id:
			continue
		if door["from"] == id:
			doorways.append(door)
		var way: Vector2 = door["way"] if door["from"] == id else -(door["way"] as Vector2)
		for i in walls.size():
			var frame: Transform3D = walls[i]["frame"]
			var there: Vector3 = frame.affine_inverse() * Vector3(door["at"].x, ground, door["at"].y)
			if Vector2(-frame.basis.z.x, -frame.basis.z.z).dot(way) > 0.95 and absf(there.z) < 0.6 and absf(there.x) < walls[i]["long"] * 0.5:
				walls[i]["openings"].append({"kind": "door", "u": there.x, "wide": door["wide"], "low": maxf(float(door.get("low", -9.0)) - ground, 0.0),
						"top": float(door["top"]) - ground, "arch": door["arch"], "deep": door["deep"], "door": door})
	for window: Dictionary in windows:
		window["kind"] = "window"
		walls[window["wall"]]["openings"].append(window)
	body = StaticBody3D.new()
	body.collision_layer = SOLID
	body.collision_mask = 0
	add_child(body)
	_solid_floor()
	for wall in walls:
		(wall["openings"] as Array).sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["u"] < b["u"])
		_solid_wall(wall)


## Makes everything. It may take several frames: home.breathe() says when it is time for a pause.
func build() -> void:
	_own = {"wall": walls_look.duplicate(), "floor": floor_look.duplicate()}
	_dress(false)
	_build_walls()
	await home.breathe()
	for i in walls.size():
		_build_openings(i)
		await home.breathe()
	_build_trims()
	await home.breathe()
	await furnish()
	await home.breathe()
	_finish_paint()
	await home.breathe()
	_build_floor()
	_build_panes()
	done = true
	_ask_in()
	_show_open()


## What is in the room. Each room has its own.
func furnish() -> void:
	pass


## How high the ceiling is there (above the floor). A room may have a sloping one.
func ceiling_at(_x: float, _z: float) -> float:
	return high


func is_inside(at: Vector3, more := 0.0) -> bool:
	for wall in walls:
		var frame: Transform3D = wall["frame"]
		if (at - frame.origin).dot(frame.basis.z) < -more:
			return false
	return true


## How far behind the wall `i` a place is, in metres (less than 0 is in the room).
func behind(i: int, at: Vector3) -> float:
	var frame: Transform3D = walls[i]["frame"]
	return -(at - frame.origin).dot(frame.basis.z)


# ------------------------------------------------------------ for furnish()

## Where something stands with its back against the wall `i`, looking into the room (-Z): `u` metres to
## the right of the middle of the wall, `up` from the floor and `off` from the wall. What is painted
## after this belongs to that wall.
func against(i: int, u: float, up := 0.0, off := 0.0) -> Transform3D:
	paint.group = i
	var frame: Transform3D = walls[i]["frame"]
	return Transform3D(Basis(-frame.basis.x, frame.basis.y, -frame.basis.z), frame * Vector3(u, up, off))


## The same for a picture or anything else whose face is toward +Z.
func on_wall(i: int, u: float, up := 0.0, off := 0.0) -> Transform3D:
	paint.group = i
	return walls[i]["frame"] * Transform3D(Basis(), Vector3(u, up, off))


## A place on the floor, turned by `turn` degrees. What is painted after this belongs to no wall.
func on_floor(x: float, z: float, turn := 0.0, up := 0.0) -> Transform3D:
	paint.group = STAYS
	return Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), Vector3(x, ground + up, z))


## Something of its own that can move: a node at `at` whose shapes come from `make(paint)`.
func part(make: Callable, at := Transform3D.IDENTITY, parent: Node3D = null, shadow := true) -> MeshInstance3D:
	var own := Paint.new()
	own.group = paint.group
	make.call(own)
	var it := own.shown(shadow)
	if it.mesh.get_aabb().get_longest_axis_size() < 0.4:
		# (The shadow of so small a thing is hardly seen, and it is one more draw.)
		it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	it.transform = at
	(parent if parent != null else self).add_child(it)
	note_painted(it)
	return it


## A mesh made with paint.gd is in the room from now on, and melts away with its bunch.
func note_painted(it: MeshInstance3D) -> void:
	it.layers = 1 << layer_bit()
	_painted.append(it)
	it.material_override = _paint_open if _open else Paint.coat()


## Anything else (a cat, a lamp, a flame): it goes away and comes back with the bunch it belongs to.
func note_loose(it: Node3D, group := -1) -> void:
	_loose.append([it, paint.group if group < 0 else group])


## A thing she can buy for this room. `make` is given an empty node at `at` and fills it as soon as she has bought
## `item`; `size` is what she cannot walk through (its middle is over `at`). It belongs to the wall that was named last.
func for_sale(item: String, at: Transform3D, make: Callable, size := Vector3.ZERO) -> Node3D:
	var it := Node3D.new()
	it.name = item
	it.transform = at
	it.visible = false
	add_child(it)
	home._furniture[item] = it
	_buyable.append({"id": item, "it": it, "make": make, "size": size, "group": paint.group, "made": false, "solid": null})
	if not Game.changed.is_connected(_show_bought):
		Game.changed.connect(_show_bought)
	_show_bought()
	return it


## The same for a thing with a script of its own (goods/thing.gd: it sees to what she cannot walk through itself),
## or for one that only stands there: then `what` is a function that paints it.
func offer(item: String, at: Transform3D, what: Variant, size := Vector3.ZERO, shadow := true) -> void:
	for_sale(item, at, func(it: Node3D) -> void:
		if what is Callable:
			part(what, Transform3D.IDENTITY, it, shadow)
			return
		var one: Node3D = (what as GDScript).new()
		one.room = self
		it.add_child(one)
		one.set_up(), size)


## The ids of what she has bought for this room, as far as it stands here.
func bought() -> Array:
	return _buyable.filter(func(thing: Dictionary) -> bool: return thing["made"] and thing.get("shown", false)).map(func(thing: Dictionary) -> String: return thing["id"])


func _show_bought() -> void:
	var shades := _shadows.size()
	for thing: Dictionary in _buyable:
		var has: bool = Game.has(thing["id"])
		var it: Node3D = thing["it"]
		if has and not thing["made"]:
			thing["made"] = true
			paint.group = thing["group"]
			thing["make"].call(it)
			if thing["size"] != Vector3.ZERO:
				solid(thing["size"], it.transform)
				thing["solid"] = body.get_child(body.get_child_count() - 1)
		if has != thing.get("shown", false):
			thing["shown"] = has
			it.process_mode = Node.PROCESS_MODE_INHERIT if has else Node.PROCESS_MODE_DISABLED
			if thing["solid"] != null:
				(thing["solid"] as CollisionShape3D).set_deferred("disabled", not has)
			_loose = _loose.filter(func(entry: Array) -> bool: return entry[0] != it)
			if has:
				note_loose(it, thing["group"])
			it.visible = has and not is_gone(thing["group"])
	if done and _shadows.size() > shades:
		_build_floor()  # it is darker where the new things stand


## A cat that is at home here: it sits or lies on `at` and looks toward its -Z. `how`: the words of busy_cat.gd.
func cat(at: Transform3D, how := {}) -> Node3D:
	var under := Node3D.new()
	under.transform = at
	add_child(under)
	note_loose(under)
	var words := {"on": under, "moves": true}
	words.merge(how, true)
	return preload("res://scripts/busy_cat.gd").place(home.space.here, Vector3.UP, Vector3.FORWARD, words)


## A place where one of the cats may be that come to see her: home.gd asks some rooms, other ones each time.
func perch(at: Transform3D, how: Dictionary) -> void:
	_perches.append([at, how])


func invite(on: bool) -> void:
	invited = on
	for one: Node3D in _guests:
		_loose = _loose.filter(func(it: Array) -> bool: return it[0] != one)
		one.queue_free()
	_guests.clear()
	if done:
		_ask_in()


func _ask_in() -> void:
	if not (invited or every_perch) or _perches.is_empty():
		return
	for place: Array in (_perches if every_perch else [_perches.pick_random()]):
		var how: Dictionary = (place[1] as Dictionary).duplicate()
		how.merge({"coat": Cast.CROWD.pick_random(), "every": Vector2(25.0, 70.0)})
		_guests.append(cat(place[0], how).get_parent())


## A sculpted thing by itself (see models/home.py), when it must not be melted into the room.
func put_clay(node: Node3D, model: String, colors := {}) -> MeshInstance3D:
	var it: MeshInstance3D = preload("res://scripts/clay.gd").still(node, model, colors)
	it.layers = 1 << layer_bit()
	return it


## Lamps of a room shine only on that room, and on her: its meshes are on a layer of their own.
func layer_bit() -> int:
	return 4 + Plan.ROOMS.keys().find(id)


func lamp(at: Vector3, color: Color, energy: float, reach: float, parent: Node3D = null) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.shadow_enabled = false
	light.light_cull_mask = 1 | (1 << layer_bit())
	(parent if parent != null else self).add_child(light)
	return light


## A place where □ does something (see spot.gd): `text` "[E]  Peili" or a function that gives it, `does`
## is called with her, `half` how big the place is and `reach` from how far she can use it.
func spot(at: Transform3D, text: Variant, does: Callable, half := Vector2(0.2, 0.2), reach := 1.1) -> Spot:
	var it := Spot.new()
	it.transform = at
	it.text = text
	it.does = does
	it.half = half
	it.reach = reach
	it.room = self
	add_child(it)
	return it


## A shaft of light from an opening in the roof to the floor, with dust in it: from a ring round `from`
## to a ring round `to`. Its light is set with shine_down().
func shaft(from: Vector3, to: Vector3, wide_top: float, wide_low: float) -> MeshInstance3D:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var dust := PackedVector2Array()
	var corners := PackedInt32Array()
	for layer in 2:
		var first := points.size()
		var share := 1.0 - layer * 0.42
		for k in 25:
			var a := k * TAU / 24.0
			var out := Vector3(cos(a), 0.0, sin(a))
			points.append_array([to + out * wide_low * share, from + out * wide_top * share])
			normals.append_array([out, out])
			uvs.append_array([Vector2(k / 24.0, 0.0), Vector2(k / 24.0, 1.0)])
			dust.append_array([Vector2.ZERO, Vector2.ZERO])
			if k < 24:
				var b := first + k * 2
				corners.append_array([b, b + 1, b + 2, b + 2, b + 1, b + 3])
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for k in 34:
		var at := to.lerp(from, rng.randf_range(0.1, 0.8)) + Vector3(rng.randf_range(-0.7, 0.7), 0.0, rng.randf_range(-0.7, 0.7)) * wide_low
		var first := points.size()
		for corner: Vector3 in [Vector3(-1.0, -1.0, 0.0), Vector3(1.0, -1.0, 0.0), Vector3(1.0, 1.0, 0.0), Vector3(-1.0, 1.0, 0.0)]:
			points.append(at)
			normals.append(corner)
			uvs.append(Vector2(0.5, 0.5))
			dust.append(Vector2(0.02 + rng.randf() * 0.0 + k / 35.0, 1.0))
		corners.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = dust
	arrays[Mesh.ARRAY_INDEX] = corners
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var it := MeshInstance3D.new()
	it.mesh = mesh
	it.material_override = ShaderMaterial.new()
	(it.material_override as ShaderMaterial).shader = preload("res://shaders/home_shaft.gdshader")
	it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	it.layers = 1 << layer_bit()
	add_child(it)
	return it


## Warm by day, a little red in the evening, blue and faint by the moon.
func shine_down(it: MeshInstance3D, much := 1.0) -> void:
	var day: float = home.day
	var m := it.material_override as ShaderMaterial
	m.set_shader_parameter(&"light", Color("8fa6d8").lerp(Color("ffb877"), smoothstep(0.12, 0.4, day)).lerp(Color("ffe2a4"), smoothstep(0.45, 0.8, day)))
	m.set_shader_parameter(&"strong", much * lerpf(0.030, 0.062, smoothstep(0.2, 0.7, day)))


## Which rooms have to be drawn because they are seen in something in here (a mirror).
func looks_into() -> Array:
	return []


## Where she is, measured as on the plan.
func her() -> Vector3:
	return global_transform.affine_inverse() * home.space.player.global_position


## A few steps to the place where she uses something (metres on the plan), looking toward -Z of `at`.
func step_to(who: Node3D, at: Transform3D) -> void:
	var there := global_transform * Vector3(at.origin.x, ground, at.origin.z)
	who.face_toward(-(global_basis * at.basis).z)
	var way: Vector3 = there - who.global_position
	way -= global_basis.y * way.dot(global_basis.y)
	if way.length() < 0.05 or way.length() > 1.6:
		return
	var from: Vector3 = who.global_position
	var walk := create_tween()
	walk.tween_method(func(k: float) -> void:
		if not who.riding:
			who.global_position = from + way * k, 0.0, 1.0, clampf(way.length() * 0.45, 0.12, 0.45)).set_trans(Tween.TRANS_SINE)


## She cannot walk through this box. `at` is the middle of its underside.
func solid(size: Vector3, at: Transform3D) -> CollisionShape3D:
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.transform = at * Transform3D(Basis(), Vector3(0.0, size.y * 0.5, 0.0))
	body.add_child(shape)
	return shape


func solid_round(radius: float, tall: float, at: Vector3) -> CollisionShape3D:
	var drum := CylinderShape3D.new()
	drum.radius = radius
	drum.height = tall
	var shape := CollisionShape3D.new()
	shape.shape = drum
	shape.position = at + Vector3(0.0, tall * 0.5, 0.0)
	body.add_child(shape)
	return shape


## The floor is darker under this (`size` across and deep, round `at`): it stands on it.
func ground_under(size: Vector2, at: Transform3D, much := 0.75) -> void:
	var turn := at.basis.get_euler().y
	_shadows.append([Transform2D(-turn, Vector2(at.origin.x, at.origin.z)), size * 0.5, much])


# ------------------------------------------------------------ the walls and the ceiling

func _build_walls() -> void:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var ends := PackedVector2Array()
	var parts := PackedColorArray()
	var index := PackedInt32Array()
	for i in walls.size():
		var wall := walls[i]
		var frame: Transform3D = wall["frame"]
		var half: float = wall["long"] * 0.5
		var inward := frame.basis.z
		# The wall in upright strips: wherever an opening begins or ends or bends, and every half metre.
		var cuts := [-half, half]
		for k in range(1, int(half * 4.0)):
			if _opening_at(wall, -half + k * 0.5).is_empty():
				cuts.append(-half + k * 0.5)
		for opening: Dictionary in wall["openings"]:
			# (The same places as in outline_of(): between two lines round an arch there would be cracks.)
			for k in 15:
				cuts.append(clampf(opening["u"] - cos(PI * k / 14.0) * opening["wide"] * 0.5, -half, half))
		cuts.sort()
		for k in cuts.size() - 1:
			var u0: float = cuts[k]
			var u1: float = cuts[k + 1]
			if u1 - u0 < 0.0005:
				continue
			var tops := []
			for u: float in [u0, u1]:
				var at := frame * Vector3(u, 0.0, 0.0)
				tops.append(ceiling_at(at.x, at.z))
			var spans := [[0.0, 0.0, tops[0], tops[1]]]
			var hole := _opening_at(wall, (u0 + u1) * 0.5)
			if not hole.is_empty():
				spans = [[0.0, 0.0, float(hole["low"]), float(hole["low"])], [arch_at(hole, u0), arch_at(hole, u1), tops[0], tops[1]]]
			for span: Array in spans:
				if span[2] - span[0] < 0.001 and span[3] - span[1] < 0.001:
					continue
				var first := points.size()
				for corner: Array in [[u0, span[0], 0], [u1, span[1], 1], [u1, span[3], 1], [u0, span[2], 0]]:
					points.append(frame * Vector3(corner[0], corner[1], 0.0))
					normals.append(inward)
					uvs.append(Vector2(corner[0], corner[1]))
					ends.append(Vector2(half - absf(corner[0]), tops[corner[2]] - corner[1]))
					parts.append(Color(0.0, 0.0, 0.0))
				index.append_array([first, first + 2, first + 1, first, first + 3, first + 2])
	_build_ceiling(points, normals, uvs, ends, parts, index)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = ends
	arrays[Mesh.ARRAY_COLOR] = parts
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_wall_paint = _look(WALL, walls_look)
	_wall_mesh = MeshInstance3D.new()
	_wall_mesh.mesh = mesh
	_wall_mesh.material_override = _wall_paint
	_wall_mesh.layers = 1 << layer_bit()
	_wall_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_wall_mesh)
	_build_blind(points, index)
	# From outside the room is a dark shape: only what shows through its doorways is seen of it.
	# (Not while she is in it: see home.gd.)
	index.reverse()
	arrays[Mesh.ARRAY_INDEX] = index
	for k: int in [Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_COLOR]:
		arrays[k] = null
	mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	shell = MeshInstance3D.new()
	shell.mesh = mesh
	shell.material_override = home.darkness
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shell)
	_build_fins()


## The sun comes in only through the windows, although the walls cannot be seen from outside: this throws
## their shadow. It reaches a little past every corner and edge, so that no thin ray slips in between.
func _build_blind(of_points: PackedVector3Array, of_index: PackedInt32Array) -> void:
	var points := of_points.duplicate()
	var index := of_index.duplicate()
	for wall in walls:
		var frame: Transform3D = wall["frame"]
		var half: float = wall["long"] * 0.5
		var left := frame * Vector3(-half, 0.0, 0.0)
		var right := frame * Vector3(half, 0.0, 0.0)
		var a := ceiling_at(left.x, left.z)
		var b := ceiling_at(right.x, right.z)
		const PAST := 0.10
		for four: Array in [[Vector2(-half - PAST, -PAST), Vector2(-half, -PAST), Vector2(-half, a + PAST), Vector2(-half - PAST, a + PAST)],
				[Vector2(half, -PAST), Vector2(half + PAST, -PAST), Vector2(half + PAST, b + PAST), Vector2(half, b + PAST)],
				[Vector2(-half, a), Vector2(half, b), Vector2(half, b + PAST), Vector2(-half, a + PAST)],
				[Vector2(-half, -PAST), Vector2(half, -PAST), Vector2(half, 0.0), Vector2(-half, 0.0)]]:
			var first := points.size()
			for p: Vector2 in four:
				points.append(frame * Vector3(p.x, p.y, 0.0))
			index.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if _blind_look == null:
		_blind_look = StandardMaterial3D.new()
		_blind_look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_blind_look.cull_mode = BaseMaterial3D.CULL_DISABLED
	var blind := MeshInstance3D.new()
	blind.name = "Blind"
	blind.mesh = mesh
	blind.material_override = _blind_look
	blind.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(blind)


## Darkness that carries every wall on past its corners, for when she is in here and the camera looks
## in from outside: it hides all that is behind the walls. From inside it cannot be seen.
func _build_fins() -> void:
	for i in walls.size():
		var frame: Transform3D = walls[i]["frame"]
		var half: float = walls[i]["long"] * 0.5
		for side: float in [-1.0, 1.0]:
			var near := frame * Vector3(side * half, 0.0, 0.0)
			var up := ceiling_at(near.x, near.z) + (0.6 if ceiling_hole.is_empty() else 0.15)
			var a := frame * Vector3(side * half, -2.0, 0.0)
			var b := frame * Vector3(side * (half + 5.0), -2.0, 0.0)
			var c := b + Vector3.UP * (up + 2.0)
			var d := a + Vector3.UP * (up + 2.0)
			var one := posmod(i - 1, walls.size())
			var two := (i + 1) % walls.size()
			var beside := one if near.distance_to(walls[one]["frame"].origin) < near.distance_to(walls[two]["frame"].origin) else two
			_fin([a, c, b, a, d, c, a, b, c, a, c, d], beside, i)
		# ...and down below its floor.
		var l := frame * Vector3(-half, -0.16, 0.0)
		var r := frame * Vector3(half, -0.16, 0.0)
		var down := Vector3.DOWN * 1.84
		_fin([l, r, r + down, l, r + down, l + down, l, r + down, r, l, l + down, r + down], i, -1)


## `through`: it is there while one looks in through this wall. `of`: ...but not when that one is gone too,
## for then it would stand between the camera and the room.
func _fin(points: Array, through: int, of: int) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array(points)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var fin := MeshInstance3D.new()
	fin.mesh = mesh
	fin.material_override = home.darkness
	fin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fin.visible = false
	add_child(fin)
	_fins.append([fin, through, of])


## While the camera (`eye`) stands in the darkness behind a wall of this room and looks in, the walls beside
## that one go on a little toward it, and hide what of the other rooms would stand out there.
func close_sides(eye: Vector3, in_the_dark: bool) -> void:
	for it: Array in _fins:
		it[0].visible = in_the_dark and (behind(it[1], eye) > 0.0 or is_gone(it[1])) and (it[2] < 0 or behind(it[2], eye) < 0.0)


static func _look(shader: Shader, look: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	for name: String in look:
		if look[name] is Array:
			# A [lit, shade] pair: "color" -> lit_color and shade_color, "a" -> lit_a and shade_a.
			m.set_shader_parameter("lit_" + name, look[name][0])
			m.set_shader_parameter("shade_" + name, look[name][1])
		else:
			m.set_shader_parameter(name, look[name])
	return m


# ------------------------------------------------------------ the wallpaper, the floor and the curtains she has chosen

## Puts up what she has chosen for this room (samples.gd), where it is not up already.
func _dress(now := true) -> void:
	for piece: String in Samples.PARTS:
		var id := Samples.chosen(self.id, piece)
		if id == _dressed.get(piece, ""):
			continue
		_dressed[piece] = id
		if piece == "cloth":
			for it: Dictionary in _curtains:
				it["on"].mesh = _sewn(it)
			continue
		var look: Dictionary = _own[piece].duplicate()
		look.merge(Samples.all(piece).get(id, {}), true)
		look.erase("name")
		if piece == "wall":
			walls_look = look
			if now:
				_wall_paint = _look(WALL, look)
				_wall_open = null
		else:
			floor_look = look
			if now:
				_floor_paint = _look(FLOOR, look)
				_floor_open = null
	if now:
		_show_open()


## Curtains whose colour she can change: `make` is called with a Paint, the colours of the cloth and
## those of the cord. They hang in the bunch that is chosen in paint.group.
func curtains(make: Callable, cloth: Array, tie: Array = Join.GOLD_CLOTH) -> void:
	var it := {"make": make, "color": cloth, "tie": tie, "group": paint.group}
	var on := part(func(_p: Paint) -> void: pass)
	on.mesh = _sewn(it)
	it["on"] = on
	_curtains.append(it)


func _sewn(it: Dictionary) -> ArrayMesh:
	var look: Dictionary = Samples.CLOTHS.get(_dressed.get("cloth", ""), it)
	var own := Paint.new()
	own.group = it["group"]
	it["make"].call(own, look["color"], look["tie"])
	return own.mesh()


func has_curtains() -> bool:
	return not _curtains.is_empty()


## What the room had to begin with, for the pictures of the samples.
func own_look(piece: String) -> Dictionary:
	return _own[piece] if piece != "cloth" else _curtains[0]


## The bunch of samples on the wall, at about her height. While she chooses, the room is seen from
## `eye` looking at `toward` (metres in the room, as on the plan).
func sample_book(at: Transform3D, eye: Vector3, toward: Vector3) -> void:
	var book: Node3D = SampleBook.new()
	book.transform = at
	add_child(book)
	book.set_up(self)
	spot(Transform3D(at.basis, at.origin + Vector3(0.0, ground - at.origin.y, 0.0) + at.basis.z * 0.15), "[E]  Sisusta", func(_who: Node) -> void:
		book.stir()
		Sfx.play("cloth", -12.0, 1.7)
		home.space.rig.show_from(func() -> Transform3D:
			return Transform3D(Basis(), global_transform * eye).looking_at(global_transform * toward, global_basis.y.normalized()), 0.7)
		Game.page_requested.emit("res://scripts/ui_samples.gd", {"room": self}), Vector2(0.25, 0.2), 0.85)


static func _opening_at(wall: Dictionary, u: float) -> Dictionary:
	for opening: Dictionary in wall["openings"]:
		if absf(u - opening["u"]) < opening["wide"] * 0.5:
			return opening
	return {}


## How high the round top of an opening is there.
static func arch_at(opening: Dictionary, u: float) -> float:
	var side := clampf((u - opening["u"]) / (opening["wide"] * 0.5), -1.0, 1.0)
	return opening["top"] - opening["arch"] * (1.0 - sqrt(1.0 - side * side))


## The line round an opening, from its lower left corner over the top to the lower right one (u, up).
static func outline_of(opening: Dictionary, more := 0.0, steps := 14) -> Array:
	var half: float = opening["wide"] * 0.5 + more
	var out := []
	if opening["low"] < opening["top"] - opening["arch"] - 0.02:
		out.append(Vector2(opening["u"] - half, opening["low"] - (more if opening["low"] > 0.0 else 0.0)))
	for k in steps + 1:
		var a := PI - PI * k / steps
		out.append(Vector2(opening["u"] + cos(a) * half, opening["top"] - opening["arch"] + sin(a) * (opening["arch"] + more)))
	if opening["low"] < opening["top"] - opening["arch"] - 0.02:
		out.append(Vector2(opening["u"] + half, opening["low"] - (more if opening["low"] > 0.0 else 0.0)))
	return out


func _build_ceiling(points: PackedVector3Array, normals: PackedVector3Array, uvs: PackedVector2Array, ends: PackedVector2Array, parts: PackedColorArray, index: PackedInt32Array) -> void:
	for face: Array in grid(0.5, 0.5, ceiling_hole):
		var first := points.size()
		for at: Vector2 in face:
			points.append(Vector3(at.x, ground + ceiling_at(at.x, at.y), at.y))
			var slope := Vector2(ceiling_at(at.x + 0.05, at.y) - ceiling_at(at.x - 0.05, at.y), ceiling_at(at.x, at.y + 0.05) - ceiling_at(at.x, at.y - 0.05)) * 10.0
			normals.append(Vector3(slope.x, -1.0, slope.y).normalized())
			uvs.append(Vector2(at.y, at.x) if corners.size() == 4 else at)
			ends.append(Vector2.ONE)
			parts.append(Color(1.0, 0.0, 0.0))
		var three := threes(face)
		for k in range(0, three.size(), 3):
			index.append_array([first + three[k], first + three[k + 2], first + three[k + 1]])


## The shape of the room on the plan cut into squares: lists of corners, going round each the same way.
## `hole`: without what is inside this line.
func grid(wide: float, deep: float, hole := PackedVector2Array()) -> Array:
	var low: Vector2 = corners[0]
	var top: Vector2 = corners[0]
	for c: Vector2 in corners:
		low = low.min(c)
		top = top.max(c)
	var across := ceili((top.x - low.x) / wide - 0.01)
	var along := ceili((top.y - low.y) / deep - 0.01)
	var out := []
	var rim := PackedVector2Array(corners)
	var plain := corners.size() == 4 and hole.is_empty()
	for i in across:
		for j in along:
			var a := low + Vector2(i * wide, j * deep)
			var b := (a + Vector2(wide, deep)).min(top)
			var square := PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)])
			if plain:
				out.append(Array(square))
				continue
			for part: PackedVector2Array in Geometry2D.intersect_polygons(square, rim):
				for piece: PackedVector2Array in ([part] if hole.is_empty() else Geometry2D.clip_polygons(part, hole)):
					if Geometry2D.is_polygon_clockwise(piece) != Geometry2D.is_polygon_clockwise(square):
						piece.reverse()
					out.append(Array(piece))
	return out


## A flat shape cut into triangles: three corners after three corners, which go round it as the shape's do.
static func threes(face: Array) -> PackedInt32Array:
	if face.size() <= 4:
		return PackedInt32Array([0, 1, 2]) if face.size() == 3 else PackedInt32Array([0, 1, 2, 0, 2, 3])
	var flat := PackedVector2Array(face)
	var out := Geometry2D.triangulate_polygon(flat)
	var way := not Geometry2D.is_polygon_clockwise(flat)
	for k in range(0, out.size(), 3):
		var a := flat[out[k]]
		if ((flat[out[k + 1]] - a).cross(flat[out[k + 2]] - a) > 0.0) != way:
			var swap := out[k + 1]
			out[k + 1] = out[k + 2]
			out[k + 2] = swap
	return out


## The wall is solid beside and above its doorways; in the windows she can climb onto the sill.
func _solid_wall(wall: Dictionary) -> void:
	var frame: Transform3D = wall["frame"]
	var half: float = wall["long"] * 0.5
	# (Where stairs go up through the ceiling the walls end at the floor above, or they would stand in that room.)
	var tall := high + (1.6 if ceiling_hole.is_empty() else 0.2)
	var from := -half - 0.2
	for opening: Dictionary in wall["openings"]:
		var left: float = opening["u"] - opening["wide"] * 0.5
		var right: float = opening["u"] + opening["wide"] * 0.5
		if left > from:
			_solid_part(frame, from, left, 0.0, tall)
		_solid_part(frame, left, right, opening["top"] - 0.1, tall)
		if opening["kind"] == "window" or opening["low"] > 0.0:
			_solid_part(frame, left, right, 0.0, opening["low"])
			if opening["kind"] == "window":  # (the slide comes through the other one)
				_solid_part(frame, left, right, 0.0, tall, opening["deep"])
		elif not opening["door"].get("walk", true):
			_solid_part(frame, left, right, 0.0, tall)
		from = right
	if half + 0.2 > from:
		_solid_part(frame, from, half + 0.2, 0.0, tall)


func _solid_part(frame: Transform3D, left: float, right: float, low: float, top: float, back := 0.0) -> void:
	if top - low > 0.02 and right - left > 0.01:
		solid(Vector3(right - left, top - low, 0.4), frame * Transform3D(Basis(), Vector3((left + right) * 0.5, low, -0.2 - back)))


# ------------------------------------------------------------ doorways and windows

## The thickness of the wall round its openings, with frames, sills, bars and glass.
func _build_openings(i: int) -> void:
	var frame: Transform3D = walls[i]["frame"]
	for opening: Dictionary in walls[i]["openings"]:
		paint.group = i
		var door: Dictionary = opening.get("door", {})
		if not door.is_empty():
			_build_plug(frame, opening, door["to"] if door["from"] == id else door["from"])
			_door_frame(frame, opening)
			if door["from"] != id:
				continue
			paint.group = DOORWAYS + doorways.find(door)
		var line := outline_of(opening)
		var deep: float = opening["deep"]
		# The inside of the opening, seen from in it.
		var rows := [[], []]
		if door.has("to") and not door.has("low"):
			# Down to the floor of the other room, when that is lower.
			var under := minf(0.0, Plan.FLOORS[door["to"]] - ground)
			line = [Vector2(line[0].x, under)] + line.slice(1, -1) + [Vector2(line[-1].x, under)]
		for p: Vector2 in line:
			rows[0].append(frame * Vector3(p.x, p.y, 0.0))
			rows[1].append(frame * Vector3(p.x, p.y, -deep))
		paint.skin([rows[1], rows[0]], opening.get("color", PLASTER))
		if door.is_empty():
			_window(frame, opening, line)
		elif not door.has("low"):
			_steps(frame, opening)


## The wooden frame round a doorway, on this room's side of it.
func _door_frame(frame: Transform3D, opening: Dictionary) -> void:
	var line := []
	for p: Vector2 in outline_of(opening, 0.055):
		line.append(frame * Vector3(p.x, p.y, 0.03))
	paint.add(Paint.bar(line, 0.15, 0.09, frame.basis.z, 0.02), Transform3D.IDENTITY, FRAME, 0.9)


## Darkness in a doorway, for when the room is seen from outside and the one behind the doorway is not.
func _build_plug(frame: Transform3D, opening: Dictionary, other: String) -> void:
	var points := PackedVector3Array()
	var line := outline_of(opening, 0.02)
	for k in range(1, line.size() - 1):
		for p: Vector2 in [line[0], line[k], line[k + 1], line[0], line[k + 1], line[k]]:
			points.append(frame * Vector3(p.x, p.y, -0.01))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var plug := MeshInstance3D.new()
	plug.mesh = mesh
	plug.material_override = home.darkness
	plug.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plug.visible = false
	add_child(plug)
	_plugs[other] = plug


## Closes the doorways to rooms that are not drawn. `outside`: she is not in this room.
func plug(outside: bool, drawn: Dictionary) -> void:
	shell.visible = outside
	for other: String in _plugs:
		_plugs[other].visible = outside and not drawn.has(other)


## The floor of a doorway, with a step or two if the rooms are not equally high.
func _steps(frame: Transform3D, opening: Dictionary) -> void:
	var door: Dictionary = opening["door"]
	var rise: float = Plan.FLOORS[door["to"]] - ground
	var deep: float = opening["deep"]
	var wide: float = opening["wide"]
	var count := maxi(1, roundi(absf(rise) / 0.1) - 1)
	var tones := Paint.tones(FRAME, 0.08)
	var turn := Vector3(0.0, rad_to_deg(frame.basis.get_euler().y), 0.0)
	for k in count:
		var up := rise * (k + 1.0) / (count + 1.0) + 0.006
		var each := deep / count
		paint.put(Paint.block(Vector3(wide + 0.02, 0.3, each + 0.03), 0.018), frame * Vector3(opening["u"], up - 0.15, -each * (k + 0.5)), tones[(k * 2 + 1) % 4], turn, 1.0, 0.8)
	if rise != 0.0:
		# The edge of the higher floor.
		paint.put(Paint.block(Vector3(wide + 0.02, 0.2, 0.05), 0.012), frame * Vector3(opening["u"], maxf(rise, 0.0) - 0.099, -deep + 0.02 if rise > 0.0 else -0.02), tones[2], turn, 1.0, 0.8)
	# One slope to walk on, that reaches a little into both rooms.
	var run := deep + 0.2
	var slope := atan2(rise, run)
	var plank := Transform3D(Basis(Vector3.RIGHT, slope), Vector3(opening["u"], rise * 0.5, -deep * 0.5)) * Transform3D(Basis(), Vector3(0.0, -0.2, 0.0))
	solid(Vector3(wide + 0.4, 0.2, run / cos(slope) + 0.02), frame * plank)


func _window(frame: Transform3D, opening: Dictionary, line: Array) -> void:
	var deep: float = opening["deep"]
	var wide: float = opening["wide"]
	var low: float = opening["low"]
	var turn := Vector3(0.0, rad_to_deg(frame.basis.get_euler().y), 0.0)
	# The glass, at the outer edge.
	var at := []
	for p: Vector2 in line:
		at.append(p)
	_panes.append([frame, deep - 0.03, at, opening.get("frost", 0.0), opening["u"], (low + opening["top"]) * 0.5])
	# The frame round it, and its bars.
	var ring := []
	for p: Vector2 in outline_of(opening, -0.03):
		ring.append(frame * Vector3(p.x, p.y, -deep + 0.05))
	paint.add(Paint.bar(ring, 0.08, 0.07, frame.basis.z, 0.015), Transform3D.IDENTITY, FRAME, 0.7)
	var bars: Array = opening.get("bars", [1, 1])
	for k in int(bars[0]):
		var u: float = opening["u"] + wide * ((k + 1.0) / (bars[0] + 1.0) - 0.5)
		paint.add(Paint.bar([frame * Vector3(u, low, -deep + 0.05), frame * Vector3(u, arch_at(opening, u), -deep + 0.05)], 0.05, 0.045, frame.basis.z, 0.01, 0), Transform3D.IDENTITY, FRAME, 0.7)
	for k in int(bars[1]):
		var up: float = lerpf(low, opening["top"], (k + 1.0) / (bars[1] + 1.0) * 0.92)
		var reach := wide * 0.5
		if up > opening["top"] - opening["arch"]:
			var t: float = (up - (opening["top"] - opening["arch"])) / opening["arch"]
			reach *= sqrt(maxf(0.0, 1.0 - t * t))
		paint.add(Paint.bar([frame * Vector3(opening["u"] - reach, up, -deep + 0.05), frame * Vector3(opening["u"] + reach, up, -deep + 0.05)], 0.05, 0.045, frame.basis.z, 0.01, 0), Transform3D.IDENTITY, FRAME, 0.7)
	# The sill.
	paint.put(Paint.block(Vector3(wide + 0.22, 0.07, deep + 0.14), 0.02), frame * Vector3(opening["u"], low - 0.035, -deep * 0.5 + 0.06), Paint.tone(FRAME, 0.08), turn, 1.0, 0.8)


func _build_panes() -> void:
	if _panes.is_empty():
		return
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var milk := PackedColorArray()  # how milky, and how deep in the wall
	var inward := PackedVector3Array()
	var index := PackedInt32Array()
	for pane: Array in _panes:
		var frame: Transform3D = pane[0]
		var first := points.size()
		points.append(frame * Vector3(pane[4], pane[5], -pane[1]))
		uvs.append(Vector2(pane[4], pane[5]))
		milk.append(Color(pane[3], pane[1], 0.0))
		var line: Array = pane[2]
		for k in line.size() + 1:
			inward.append(frame.basis.z)
		for p: Vector2 in line:
			points.append(frame * Vector3(p.x, p.y, -pane[1]))
			uvs.append(p)
			milk.append(Color(pane[3], pane[1], 0.0))
		for k in line.size():
			index.append_array([first, first + 1 + k, first + 1 + (k + 1) % line.size()])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = inward
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = milk
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var glass := MeshInstance3D.new()
	glass.name = "Glass"
	glass.mesh = mesh
	glass.material_override = home.outside.glass
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glass)


# ------------------------------------------------------------ trims

## The skirting board, the rail on top of the panel, and the moulding under the ceiling.
func _build_trims() -> void:
	var dado: float = walls_look.get("dado", 0.0)
	for i in walls.size():
		paint.group = i
		var wall := walls[i]
		var frame: Transform3D = wall["frame"]
		var half: float = wall["long"] * 0.5
		var from := -half
		var stretches := []
		for opening: Dictionary in wall["openings"]:
			if opening["low"] > 0.05:
				continue
			stretches.append([from, opening["u"] - opening["wide"] * 0.5 - 0.12])
			from = opening["u"] + opening["wide"] * 0.5 + 0.12
		stretches.append([from, half])
		for s: Array in stretches:
			if s[1] - s[0] < 0.08:
				continue
			paint.add(Paint.bar([frame * Vector3(s[0], 0.07, 0.02), frame * Vector3(s[1], 0.07, 0.02)], 0.14, 0.045, frame.basis.z, 0.014, 0), Transform3D.IDENTITY, walls_look.get("trim", FRAME), 0.6)
		if dado > 0.0:
			from = -half
			stretches = []
			for opening: Dictionary in wall["openings"]:
				if opening["low"] >= dado - 0.02:
					continue
				stretches.append([from, opening["u"] - opening["wide"] * 0.5 - 0.12])
				from = opening["u"] + opening["wide"] * 0.5 + 0.12
			stretches.append([from, half])
			for s: Array in stretches:
				if s[1] - s[0] < 0.08:
					continue
				paint.add(Paint.bar([frame * Vector3(s[0], dado, 0.03), frame * Vector3(s[1], dado, 0.03)], 0.075, 0.07, frame.basis.z, 0.018, 0), Transform3D.IDENTITY, walls_look.get("trim", FRAME), 0.6)
		var top := []
		for k in 9:
			var u := lerpf(-half, half, k / 8.0)
			var at := frame * Vector3(u, 0.0, 0.0)
			top.append(frame * Vector3(u, ceiling_at(at.x, at.z) - 0.05, 0.035))
		paint.add(Paint.bar(top, 0.11, 0.08, frame.basis.z, 0.025, 0), Transform3D.IDENTITY, walls_look.get("trim", FRAME), 0.6)


# ------------------------------------------------------------ the floor

func _build_floor() -> void:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var dark := PackedColorArray()
	var index := PackedInt32Array()
	var known := {}
	for face: Array in grid(0.3, 0.3, floor_hole):
		var ids := []
		for at: Vector2 in face:
			var key := Vector2i((at * 500.0).round())
			if not known.has(key):
				known[key] = points.size()
				points.append(Vector3(at.x, ground, at.y))
				normals.append(Vector3.UP)
				uvs.append(at)
				dark.append(Color(_dark_at(at), 0.0, 0.0))
			ids.append(known[key])
		for k: int in threes(face):
			index.append(ids[k])
	# From outside one sees how thick the floor is, as in a doll's house.
	for wall in walls:
		var frame: Transform3D = wall["frame"]
		var half: float = wall["long"] * 0.5
		var first := points.size()
		for corner: Array in [[-half, 0.0, 0.2], [half, 0.0, 0.2], [half, -0.16, 0.8], [-half, -0.16, 0.8]]:
			points.append(frame * Vector3(corner[0], corner[1], 0.0))
			normals.append(-frame.basis.z)
			uvs.append(Vector2(corner[0], corner[1]).rotated(-float(floor_look.get("turned", 0.0))))
			dark.append(Color(corner[2], 0.0, 0.0))
		index.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = dark
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if _floor_mesh != null:
		_floor_mesh.mesh = mesh
		return
	_floor_paint = _look(FLOOR, floor_look)
	_floor_mesh = MeshInstance3D.new()
	_floor_mesh.mesh = mesh
	_floor_mesh.material_override = _floor_paint
	_floor_mesh.layers = 1 << layer_bit()
	_floor_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	add_child(_floor_mesh)


func _dark_at(at: Vector2) -> float:
	var much := 0.0
	for wall in walls:
		var frame: Transform3D = wall["frame"]
		var off := (Vector3(at.x, 0.0, at.y) - frame.origin).dot(frame.basis.z)
		much = maxf(much, 0.5 * exp(-maxf(off, 0.0) / 0.3))
	for blot: Array in _shadows:
		var p: Vector2 = (blot[0] as Transform2D).affine_inverse() * at
		var edge := (p.abs() - (blot[1] as Vector2)).max(Vector2.ZERO).length()
		much = maxf(much, blot[2] * clampf(1.0 - edge / 0.34, 0.0, 1.0))
	return much


func _solid_floor() -> void:
	if floor_hole.is_empty():
		_solid_slab(ground - 0.4, ground)
	else:
		var faces := PackedVector3Array()
		# (In squares smaller than the hole: one that has all of it inside would come back whole.)
		for face: Array in grid(0.9, 0.9, floor_hole):
			for k: int in threes(face):
				faces.append(Vector3(face[k].x, ground, face[k].y))
		solid_faces(faces)
	# ...and the ceiling, however high she jumps.
	if ceiling_hole.is_empty():
		_solid_slab(ground + high + 1.2, ground + high + 1.5)


func _solid_slab(low: float, top: float) -> void:
	var slab := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	for c: Vector2 in corners:
		points.append(Vector3(c.x, low, c.y))
		points.append(Vector3(c.x, top, c.y))
	slab.points = points
	var shape := CollisionShape3D.new()
	shape.shape = slab
	body.add_child(shape)


## Three corners after three corners of something solid from both sides.
func solid_faces(faces: PackedVector3Array) -> void:
	var skin := ConcavePolygonShape3D.new()
	skin.backface_collision = true
	skin.set_faces(faces)
	var shape := CollisionShape3D.new()
	shape.shape = skin
	body.add_child(shape)


func _finish_paint() -> void:
	_paint_open = ShaderMaterial.new()
	_paint_open.shader = PAINT_OPEN
	if not paint.is_empty():
		var it := paint.shown(casts)
		it.name = "Still"
		add_child(it)
		move_child(it, 0)
		note_painted(it)


# ------------------------------------------------------------ melting away

## The bunch `group` should be gone (true) or there (false); `at_once`: without melting.
func want_gone(group: int, on: bool, at_once := false) -> void:
	_wanted[group] = 1.0 if on else 0.0
	if at_once and _gone[group] != _wanted[group]:
		_gone[group] = _wanted[group]
		_changed = true


func is_gone(group: int) -> bool:
	return _wanted[group] > 0.5


## One step of melting, every frame while the room is seen. `whole` is how far all of it is gone.
func melt(delta: float, whole: float) -> void:
	var some := whole > 0.0 or _hole > 0.0
	var changed := _changed or whole != washed
	_changed = false
	washed = whole
	for k in 16:
		if _gone[k] != _wanted[k]:
			_gone[k] = move_toward(_gone[k], _wanted[k], delta / MELT)
			changed = true
		if _gone[k] > 0.0:
			some = true
	if hides_her != (_hole > 0.0) or (_hole > 0.0 and _hole < 1.0):
		_hole = move_toward(_hole, 1.0 if hides_her else 0.0, delta / MELT)
		some = some or _hole > 0.0
		_paint_open.set_shader_parameter(&"hole", _hole)
	if not changed and some == _open:
		return
	if some != _open or (whole > 0.0) != _whole_open:
		_open = some
		_whole_open = whole > 0.0
		_show_open()
	if some:
		var much := _gone.duplicate()
		for k in 16:
			much[k] = maxf(much[k], whole)
		_paint_open.set_shader_parameter(&"gone", much)
		if _wall_open != null:
			_wall_open.set_shader_parameter(&"all_gone", whole)
			_floor_open.set_shader_parameter(&"all_gone", whole)
	for entry: Array in _loose:
		var it: Node3D = entry[0]
		if is_instance_valid(it):
			it.visible = maxf(_gone[entry[1]], whole) < 0.5 and not it.has_meta("away")


## Does something of this room stand between the camera and her? Then it gets a hole there. (All in the world.)
func look_past(eye: Vector3, feet: Vector3, head: Vector3) -> void:
	_looks += 1
	if _looks % 6 == 0:
		var hidden := 0
		for at: Vector3 in [feet.lerp(head, 0.35), head]:
			var asked := PhysicsRayQueryParameters3D.create(eye, at, SOLID)
			var hit := get_world_3d().direct_space_state.intersect_ray(asked)
			if (hit and (hit["position"] as Vector3).distance_to(at) > 0.4) or _painted.any(func(it: Variant) -> bool: return _is_between(it, eye, at)):
				hidden += 1
		hides_her = hidden > 0
	if hides_her or _hole > 0.0:
		_paint_open.set_shader_parameter(&"hole_eye", eye)
		_paint_open.set_shader_parameter(&"hole_feet", feet)
		_paint_open.set_shader_parameter(&"hole_head", head)
		_paint_open.set_shader_parameter(&"hole_low", hole_low)


func _is_between(it: Variant, eye: Vector3, at: Vector3) -> bool:
	if not is_instance_valid(it) or not it.is_visible_in_tree() or it.name == &"Still":
		return false
	var box: AABB = it.get_aabb()
	if box.get_longest_axis_size() > 4.0:
		return false
	var back: Transform3D = it.global_transform.affine_inverse()
	var hit: Variant = box.intersects_segment(back * eye, back * at)
	return hit != null and (it.global_transform * (hit as Vector3)).distance_to(at) > 0.4


func _show_open() -> void:
	if not done:
		return
	if _wall_open == null:
		_wall_open = _look(WALL_OPEN, walls_look)
		_floor_open = _look(FLOOR_OPEN, floor_look)
	if _floor_open == null:
		_floor_open = _look(FLOOR_OPEN, floor_look)
	for it in _painted:
		if is_instance_valid(it):
			it.material_override = _paint_open if _open else Paint.coat()
	_wall_mesh.material_override = _wall_open if _whole_open else _wall_paint
	_floor_mesh.material_override = _floor_open if _whole_open else _floor_paint


## Draws only those things of the room that may be seen in this part of the picture (from -1 to 1 both ways; the
## empty one is for all of it). `eye` is the camera. (The nodes themselves know nothing of it.)
func peep(eye: Transform3D, half_view: Vector2, through: Rect2) -> void:
	if not through.has_area():
		for it: Variant in _unseen:
			if is_instance_valid(it):
				RenderingServer.instance_set_visible(it.get_instance(), it.is_visible_in_tree())
		_unseen.clear()
		_peeps = 0
		return
	if _peeps % 40 == 0:
		# (What stands in a small world of its own, to have its picture taken, is not in the room.)
		var here := get_viewport()
		_things = find_children("*", "GeometryInstance3D", true, false).filter(func(it: Node) -> bool: return it.get_viewport() == here)
	_peeps += 1
	var to_eye := eye.orthonormalized().affine_inverse()
	for it: Variant in _things:
		if not is_instance_valid(it) or not it.is_visible_in_tree():
			continue
		var box: AABB = it.get_aabb()
		var frame: Transform3D = to_eye * it.global_transform
		var middle := frame * box.get_center()
		var big := box.size.length() * 0.5 * maxf(frame.basis.x.length(), maxf(frame.basis.y.length(), frame.basis.z.length()))
		var shown := true
		if middle.z > -big - 0.3:
			shown = middle.z < big
		else:
			var at := Vector2(middle.x, middle.y) / (half_view * -middle.z)
			var reach := Vector2(big, big) / (half_view * (-middle.z - big))
			shown = through.intersects(Rect2(at - reach, reach * 2.0))
		if shown and _unseen.has(it):
			RenderingServer.instance_set_visible(it.get_instance(), true)
			_unseen.erase(it)
		elif not shown:
			_unseen[it] = true
			RenderingServer.instance_set_visible(it.get_instance(), false)


# ------------------------------------------------------------ while she is at home

## The room comes into sight, or goes out of it.
func come(on: bool) -> void:
	seen = on
	visible = on
	process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
