extends Node3D
## Draws all the plants and stones of the nature kit that grow on one planet, whoever
## planted them: planting.gd gives them here. Use nature.gd and planting.gd, not this.
##
## The planet is divided into pieces about 9 metres wide. When the camera has moved or
## turned, the plants of the pieces that can be seen are gathered into lists, one for each
## model, and each list is drawn in one go. So a whole forest costs as many draws as it
## has different plants, wherever they are. A tree is drawn in one of two ways, closely
## when it is near and roughly when it is far away, and a third, very simple shape casts
## its shadow (the layers "near", "far" and "shade" of its model, see models/leafy.py).
## The shadows of the trees near the camera are cast by one single shape for each block of the ground, made of theirs.

const SHADER := preload("res://shaders/plant.gdshader")

const PIECE := 9.4
## Trees are drawn closely up to this far away, and bushes and stones; in the browser, too.
const NEAR := [27.0, 18.0]
const NEAR_LOW := [22.0, 14.0]
## Flowers: further away they are dabs of colour, but one sees them from far, also from the air.
const NEAR_SMALL := [15.0, 13.0]
## Shadows are cast up to this far away, and the shape that casts them is made anew when the camera has gone so many metres.
const SHADES := [31.0, 27.0]
const SHADES_STEP := 9.0
## (kyla: one shape for a block of ground this wide, so that the sun's near and far picture each draw only the blocks they show.)
const BLOCK := 24.0
## Small plants stop here if nobody says otherwise, and here if they have a far look (flowers, reeds, hay).
const SMALL := 30.0
const SMALL_FAR := [50.0, 42.0]
## The ground grows its grass and flowers when it is so near: a little before the first of them can be seen, for they rise
## out of it by and by (shaders/plant.gdshader), so nothing springs up before one's eyes.
const GROW := [57.0, 49.0]
## From the air: what is this many times its own height away is only a dot, and is left out.
const TOO_FAR := [80.0, 45.0]
const GLOW := 5
const GROUND := 8   # a paint that wears the colour of the ground, see tone()
const FLOATS := 20  # for each plant: where it stands (12), a colour over its own (white), and four numbers for the shader

static var _meshes := {}
static var _paints := {}

## Set by of().
var world

var _pieces: Array[Piece] = []
var _many := 1
var _kinds: Array[Kind] = []
var _by_model := {}       # model -> list of [colours, shadow, Kind]
var _growers: Array[Callable] = []
var _growing := false  # there was no time to finish it in this frame
var _hurry := false    # the camera has jumped: what does not lie before it grows quickly in the next frames
var _new := true          # something has been planted since the lists were made
var _grown := false       # and something small, too far away to be seen yet
var _eye := Vector3.INF
var _way := Vector3.ZERO
var _order := PackedInt32Array()
var _trail := Vector3.ZERO
var _shades := {}                    # all the shadows: block -> MeshInstance3D
var _blocks := {}                    # block -> its pieces of ground
var _shades_from := Vector3.INF      # where the camera was when they were gathered (INF: something new casts one)


class Piece:
	var dir: Vector3
	var plants := {}      # Kind -> PackedFloat32Array
	var high := 0.0       # the top of the highest one, above the ground
	var shades := PackedVector3Array()  # the shapes that cast the shadows of its plants, three corners for each triangle
	var shaded := true    # they are up to date
	var block := Vector3i.ZERO
	var grown := 0        # how many of _growers have been here
	var more := Callable()  # what is left of the next one


class Kind:
	var near: MultiMeshInstance3D
	var far: MultiMeshInstance3D
	var shade := PackedVector3Array()  # what casts its shadow (nothing: it has none)
	var near_to := 0.0
	var reach := 0.0      # not drawn from further away (0: it is)
	var high := 0.0
	var lists: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array()]


# ------------------------------------------------------------ models

static var _known := {}
static var _reaches := {}
static var _loaded := {}


static func _load(model: String) -> Resource:
	if not _loaded.has(model):
		_loaded[model] = load("res://models/%s.res" % model)
	return _loaded[model]


## True if there is a plant or a stone of the kit called `model`.
static func has(model: String) -> bool:
	if not _known.has(model):
		var path := "res://models/%s.res" % model
		_known[model] = ResourceLoader.exists(path) and _load(model).has_meta("near")
	return _known[model]


## How far a small plant is drawn, if nobody says otherwise.
static func usual_reach(model: String) -> float:
	if not _reaches.has(model):
		_reaches[model] = SMALL_FAR[1 if Controls.light else 0] if _load(model).has_meta("far") else SMALL
	return _reaches[model]


## The corners of the simple shape that casts the shadow of a model.
static func outline(model: String) -> PackedVector3Array:
	var all := _load(model)
	return all.get_meta("shade" if all.has_meta("shade") else "near")["points"]


## The shape of one layer of a model ("near", "far" or "shade"). `colors` changes its paints: name -> [lit, shade], or
## [lit, shade, Garden.GLOW]: it shines by itself.
static func mesh(model: String, colors := {}, layer := "near") -> ArrayMesh:
	var key := [model, colors, layer]
	if _meshes.has(key):
		return _meshes[key]
	var all: Resource = _load(model)
	var plant: Dictionary = all.get_meta(layer if all.has_meta(layer) else "near")
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = plant["points"]
	arrays[Mesh.ARRAY_NORMAL] = plant["normals"]
	arrays[Mesh.ARRAY_INDEX] = plant["corners"]
	var shape := ArrayMesh.new()
	if layer == "shade":
		shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	else:
		var lit: PackedColorArray = plant["colors"]
		var shades: PackedVector2Array = plant["shades"]
		if not colors.is_empty():
			# (Copies: the lists above are those of the model itself, and what is painted there would stay in all that are made later.)
			lit = lit.duplicate()
			shades = shades.duplicate()
			var paints: Array = all.get_meta("paints")
			var which: PackedByteArray = plant["paint"]
			for k in paints.size():
				if not colors.has(paints[k][0]):
					continue
				var pair: Array = colors[paints[k][0]]
				if pair.is_empty():
					arrays[Mesh.ARRAY_INDEX] = _without(arrays[Mesh.ARRAY_INDEX], which, k)
					continue
				var a: Color = pair[0]
				var b: Color = pair[1]
				var share := Color(minf(b.r / maxf(a.r, 0.01), 1.0), minf(b.g / maxf(a.g, 0.01), 1.0), minf(b.b / maxf(a.b, 0.01), 1.0))
				for i in which.size():
					if which[i] == k:
						lit[i] = Color(a.r, a.g, a.b, lit[i].a)
						var dark := share if int(shades[i].y) == GROUND and pair.size() < 3 else b
						shades[i] = Vector2(dark.r8 + dark.g8 * 256 + dark.b8 * 65536, float(pair[2]) if pair.size() > 2 else shades[i].y)
		arrays[Mesh.ARRAY_COLOR] = lit
		arrays[Mesh.ARRAY_TEX_UV2] = shades
		arrays[Mesh.ARRAY_TEX_UV] = plant["grain"]
		shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	for word in all.get_meta_list():
		if not ["near", "far", "shade"].has(String(word)):
			shape.set_meta(word, all.get_meta(word))
	_meshes[key] = shape
	return shape


## The triangles without those of the paint number `k`.
static func _without(corners: PackedInt32Array, which: PackedByteArray, k: int) -> PackedInt32Array:
	var left := PackedInt32Array()
	for i in range(0, corners.size(), 3):
		if which[corners[i]] != k:
			left.append_array(corners.slice(i, i + 3))
	return left


## The one material of all plants that are "near", of those that are "far", or of what casts the "shade"; and "single":
## near, for a tree of its own that the camera goes through.
static func paint(layer := "near") -> Material:
	if not _paints.has(layer):
		if layer == "shade":
			_paints[layer] = StandardMaterial3D.new()
		else:
			var m := ShaderMaterial.new()
			m.shader = SHADER
			m.set_shader_parameter(&"single", 0.25 if layer == "single" else 0.0)
			_paints[layer] = m
	return _paints[layer]


# ------------------------------------------------------------ planting

## The garden of this world: made when the first plant is put there.
static func of(for_world: Node3D) -> Node3D:
	if not for_world.has_meta(&"garden"):
		var garden: Node3D = (load("res://scripts/garden.gd") as GDScript).new()
		garden.world = for_world
		garden.name = "Garden"
		garden.process_priority = 1000  # (after the camera has moved)
		garden.process_mode = Node.PROCESS_MODE_ALWAYS  # (she may look at it from another planet)
		garden._divide()
		for_world.set_meta(&"garden", garden)
		for_world.add_child(garden)
	return for_world.get_meta(&"garden")


## `place`: where it stands, how it is turned and how big it is. `tint`: a little lighter or darker (x) and
## warmer or cooler (y). `reach`: how far it is drawn, 0 as far as one can see; less than 0: the same, but it is a tree the
## camera goes through (let_through()), and its trunk is so thick. `over`: a colour over all its colours.
func add(model: String, colors: Dictionary, place: Transform3D, tint := Vector2.ZERO, reach := 0.0, shadow := true, over := Color.WHITE) -> void:
	var kind := _kind(model, colors, shadow)
	var b := place.basis
	var o := place.origin
	var top := kind.high * b.y.length()
	var list := PackedFloat32Array([b.x.x, b.y.x, b.z.x, o.x, b.x.y, b.y.y, b.z.y, o.y, b.x.z, b.y.z, b.z.z, o.z, over.r, over.g, over.b, 1.0, tint.x, tint.y, reach, top])
	var piece := _pieces[piece_of(o.normalized())]
	piece.high = maxf(piece.high, top)
	if reach > kind.reach:
		kind.reach = reach
		if reach < 100.0:
			kind.near_to = NEAR_SMALL[1 if Controls.light else 0]
	if piece.plants.has(kind):
		piece.plants[kind].append_array(list)
	else:
		piece.plants[kind] = list
	if not kind.shade.is_empty():
		piece.shaded = false
		_shades_from = Vector3.INF
	_new = true


## The same on any planet, also on one that has no garden.
static func mow_on(on_world: Node3D, point: Vector3, metres: float) -> void:
	if on_world.has_meta(&"garden"):  # (some of the other planets have none)
		of(on_world).mow(point, metres)


## (area aarteet) Takes away the grass, flowers and low bushes within `metres` of `point`, where a hole is dug.
func mow(point: Vector3, metres: float) -> void:
	var pieces := {}
	for side: Vector3 in [Vector3.ZERO, Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
		pieces[piece_of((point + side * metres).normalized())] = true
	for number: int in pieces:
		_mow_piece(_pieces[number], point, metres)
	_new = true


func _mow_piece(piece: Piece, point: Vector3, metres: float) -> void:
	for kind: Kind in piece.plants:
		var list: PackedFloat32Array = piece.plants[kind]
		for k in range(0, list.size(), FLOATS):
			if list[k + 19] < 1.2 and Vector3(list[k + 3], list[k + 7], list[k + 11]).distance_to(point) < metres:
				for part: int in [0, 1, 2, 4, 5, 6, 8, 9, 10]:
					list[k + part] *= 0.001
		piece.plants[kind] = list


## (area elaimet2) Where the tops of the plants named in `models` are, within `metres` of `point`: a few of them, by chance.
## Bees and butterflies sit there (critters/flower_guests.gd).
func tops_near(point: Vector3, metres: float, models: Array, most := 24) -> Array[Vector3]:
	var found: Array[Vector3] = []
	var dir := point.normalized()
	var near := cos((metres + CORNER) / float(world.planet.ground_radius))
	for piece in _pieces:
		if piece.dir.dot(dir) < near:
			continue
		for model: String in models:
			for entry: Array in _by_model.get(model, []):
				var list: PackedFloat32Array = piece.plants.get(entry[2], PackedFloat32Array())
				var top := _head_of(model)
				for tried in mini(list.size() / FLOATS, 5):
					var i := (randi() % (list.size() / FLOATS)) * FLOATS
					var at := Vector3(list[i] * top.x + list[i + 1] * top.y + list[i + 2] * top.z + list[i + 3],
							list[i + 4] * top.x + list[i + 5] * top.y + list[i + 6] * top.z + list[i + 7],
							list[i + 8] * top.x + list[i + 9] * top.y + list[i + 10] * top.z + list[i + 11])
					if at.distance_to(point) < metres:
						found.append(at)
	found.shuffle()
	if found.size() > most:
		found.resize(most)
	return found


static var _heads := {}

## The middle of the highest flower of a model, on top.
static func _head_of(model: String) -> Vector3:
	if not _heads.has(model):
		var points: PackedVector3Array = _load(model).get_meta("near")["points"]
		var top := Vector3.ZERO
		for p in points:
			if p.y > top.y:
				top = p
		var sum := Vector3.ZERO
		var many := 0
		for p in points:
			if p.y > top.y - 0.035 and Vector2(p.x - top.x, p.z - top.z).length() < 0.09:
				sum += p
				many += 1
		_heads[model] = Vector3(sum.x / many, top.y, sum.z / many)
	return _heads[model]


## `grow(dir, wide, rng)` is called once for each piece of ground when the camera first comes near it. It may put
## small plants there, within `wide` metres of `dir`; `rng` always gives the same numbers for the same piece.
## If that is much work, it gives back a function that does a little of it each time it is called, and says false when
## all is done: the piece then grows over many frames, and nobody feels it.
func grow_later(grow: Callable) -> void:
	_growers.append(grow)
	_new = true


static var _open: Array[RID] = []

## This trunk or bush (its body) does not push the camera up to her when it comes between them: it opens there instead.
static func let_through(body: CollisionObject3D) -> void:
	_open.append(body.get_rid())
	# (There must be a garden in its world, even if nothing else grows there: it tells the leaves where she is.)
	var above := body.get_parent()
	while above != null and not above.has_method("add_part"):
		above = above.get_parent()
	if above != null and not above.has_meta(&"garden"):
		of.call_deferred(above)


func _kind(model: String, colors: Dictionary, shadow: bool) -> Kind:
	if not _by_model.has(model):
		_by_model[model] = []
	for entry: Array in _by_model[model]:
		if entry[1] == shadow and (is_same(entry[0], colors) or entry[0] == colors):
			return entry[2]
	var kind := _make(model, colors, shadow)
	_kinds.append(kind)
	_by_model[model].append([colors, shadow, kind])
	return kind


func _make(model: String, colors: Dictionary, shadow: bool) -> Kind:
	var kind := Kind.new()
	var all: Resource = _load(model)
	kind.near = _show(mesh(model, colors), "near")
	kind.high = kind.near.multimesh.mesh.get_aabb().end.y
	if all.has_meta("far"):
		kind.far = _show(mesh(model, colors, "far"), "far")
		kind.near_to = (NEAR if kind.high > 2.7 else NEAR_LOW)[1 if Controls.light else 0]
	if shadow and all.has_meta("shade"):
		kind.shade = _shade_of(model)
	return kind


static var _shade_shapes := {}

## The corners of the triangles that cast the shadow of a model, one triangle after another.
static func _shade_of(model: String) -> PackedVector3Array:
	if not _shade_shapes.has(model):
		var shape: Dictionary = _load(model).get_meta("shade")
		var points: PackedVector3Array = shape["points"]
		var corners := PackedVector3Array()
		for i: int in shape["corners"]:
			corners.append(points[i])
		_shade_shapes[model] = corners
	return _shade_shapes[model]


func _show(shape: Mesh, layer: String) -> MultiMeshInstance3D:
	var list := MultiMesh.new()
	list.transform_format = MultiMesh.TRANSFORM_3D
	list.use_colors = true  # (the browser's renderer mixes up the numbers of a list that has only the other)
	list.use_custom_data = true
	list.mesh = shape
	var wide: float = world.planet.ground_radius + 30.0
	list.custom_aabb = AABB(-Vector3.ONE * wide, Vector3.ONE * wide * 2.0)
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = list
	shown.material_override = paint(layer)
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shown.visible = false
	add_child(shown)
	return shown


# ------------------------------------------------------------ the colour of the ground

static var _wearing := {}
var _ground := {}            # a square metre of ground -> its colour
var _floor := {}             # and which of the planet's cover_kinds it has
var _painted: Array = []     # what the ground is painted with: grass, clover, and the zones


## Grass wears the colour of the ground it grows from, so that it belongs to it: this turns its own green into that.
## White for all other plants, and on bare earth and sand, where grass stays green.
func tone(model: String, dir: Vector3) -> Color:
	if not _wearing.has(model):
		var all: Resource = _load(model)
		_wearing[model] = Color.WHITE
		if all.has_meta("wears"):
			for paint: Array in all.get_meta("paints"):
				if paint[0] == all.get_meta("wears"):
					_wearing[model] = Color(String(paint[1]))
	var own: Color = _wearing[model]
	if own == Color.WHITE:
		return own
	var ground := ground_color(dir)
	if ground == Color.WHITE or ground.r > ground.g * 1.10 and ground.r > ground.b:
		return Color.WHITE  # (bare earth, or a planet that paints its ground in its own way)
	ground = ground.lerp(own, 0.18)
	return Color(ground.r / own.r, ground.g / own.g, ground.b / own.b)


## The colour of the ground at `dir` where the sun shines, one answer for each square metre. These are the same sums as
## in shaders/ground.gdshader: its grass, clover, covers and zones. (Roads, sand and gravel are left out: nothing grows there.)
func ground_color(dir: Vector3) -> Color:
	var planet: Node3D = world.planet
	var radius: float = planet.ground_radius
	var square := Vector3i((dir * radius).round())
	if _ground.has(square):
		return _ground[square]
	if _painted.is_empty():
		var m: ShaderMaterial = planet.ground_material
		for word: StringName in [&"grass_lit", &"clover_lit"]:
			var paint: Variant = m.get_shader_parameter(word)
			_painted.append(paint if paint is Color else Color("87c28f"))
		if float(m.get_shader_parameter(&"blocks") if m.get_shader_parameter(&"blocks") != null else 0.0) > 0.0:
			_painted = [Color.WHITE, Color.WHITE]  # (the cube has its own ways)
	var p := dir * radius
	var color: Color = _painted[1] if _noise(p * 0.22 + Vector3.ONE * 7.3) > 0.56 else _painted[0]
	var speck := -1.0
	var ragged := 0.0
	if not planet.covers.is_empty():
		speck = _noise(p * 0.31 + Vector3.ONE * 11.7)
		ragged = (_noise(p * 0.19 + Vector3.ONE * 3.1) - 0.5) * 2.0
		var floor_here: int = planet.cover(dir, ragged)
		_floor[square] = floor_here
		if floor_here >= 0:
			var kind: Array = planet.cover_kinds[floor_here]
			color = kind[1][0] if float(kind[2]) > 0.0 and speck < float(kind[2]) * 0.6 + 0.2 else kind[0][0]
	for zone: Array in planet.zones:
		var far: float = (dir - (zone[0] as Vector3)).length() * radius
		if far > float(zone[1]) + float(zone[5]) + 0.5:
			continue
		if speck < 0.0:
			speck = _noise(p * 0.31 + Vector3.ONE * 11.7)
			ragged = (_noise(p * 0.19 + Vector3.ONE * 3.1) - 0.5) * 2.0
		if far + ragged * float(zone[5]) < float(zone[1]):
			var much: float = zone[4]
			color = zone[3][0] if much > 0.0 and speck < much * 0.6 + 0.2 else zone[2][0]
	_ground[square] = color
	return color


## Which of the planet's `cover_kinds` the ground has here (a wood's floor, a field ...), or -1 where it is grass.
func ground_floor(dir: Vector3) -> int:
	var square := Vector3i((dir * float(world.planet.ground_radius)).round())
	if not _floor.has(square):
		ground_color(dir)
	return _floor.get(square, -1)


## paint_noise() of the shaders. (All in one piece, because it is asked for thousands of places while the grass grows: the
## eight corners of its cube share their numbers.)
static func _noise(at: Vector3) -> float:
	var i := at.floor()
	var f := at - i
	f = f * f * (Vector3(3.0, 3.0, 3.0) - 2.0 * f)
	var a := i * 0.3183099 + Vector3(0.1, 0.1, 0.1)
	var b := a + Vector3(0.3183099, 0.3183099, 0.3183099)
	a = (a - a.floor()) * 17.0
	b = (b - b.floor()) * 17.0
	var ab := a.x * a.y
	var bb := b.x * a.y
	var ac := a.x * b.y
	var bc := b.x * b.y
	var s := Vector4(a.x + a.y, b.x + a.y, a.x + b.y, b.x + b.y)
	var low := Vector4(ab * a.z * (s.x + a.z), bb * a.z * (s.y + a.z), ac * a.z * (s.z + a.z), bc * a.z * (s.w + a.z))
	var top := Vector4(ab * b.z * (s.x + b.z), bb * b.z * (s.y + b.z), ac * b.z * (s.z + b.z), bc * b.z * (s.w + b.z))
	low -= low.floor()
	top -= top.floor()
	low = low.lerp(top, f.z)
	return lerpf(lerpf(low.x, low.y, f.x), lerpf(low.z, low.w, f.x), f.y)


# ------------------------------------------------------------ pieces of ground

func _divide() -> void:
	_many = maxi(roundi(world.planet.ground_radius * PI * 0.5 / PIECE), 1)
	for face in 6:
		for j in _many:
			for i in _many:
				var piece := Piece.new()
				var u := tan(((i + 0.5) / _many - 0.5) * PI * 0.5)
				var v := tan(((j + 0.5) / _many - 0.5) * PI * 0.5)
				var way := 1.0 if face % 2 == 0 else -1.0
				piece.dir = (Vector3(way, u, v) if face < 2 else Vector3(u, way, v) if face < 4 else Vector3(u, v, way)).normalized()
				_pieces.append(piece)


## Which piece of ground `dir` is on.
func piece_of(dir: Vector3) -> int:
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
	var i := clampi(int((atan(u) / (PI * 0.5) + 0.5) * _many), 0, _many - 1)
	var j := clampi(int((atan(v) / (PI * 0.5) + 0.5) * _many), 0, _many - 1)
	return (face * _many + j) * _many + i


## How far a corner of a piece is from its middle at most.
const CORNER := 7.0


# ------------------------------------------------------------ what is seen now

func _process(delta: float) -> void:
	_follow_her(delta)
	var camera := get_viewport().get_camera_3d()
	if camera == null or not is_visible_in_tree():
		return
	_see(camera, camera.global_position - world.global_position, -camera.global_basis.z)


func _see(camera: Camera3D, eye: Vector3, way: Vector3) -> void:
	var ground: float = world.planet.ground_radius
	if _new or _growing or eye.distance_to(_eye) > 1.5 + 0.06 * maxf(eye.length() - ground, 0.0) or way.dot(_way) < 0.985:
		var jumped := eye.distance_to(_eye) > 12.0
		_eye = eye
		_way = way
		_look(camera, jumped)


func _look(camera: Camera3D, jumped: bool) -> void:
	var light := 1 if Controls.light else 0
	var ground: float = world.planet.ground_radius
	var up := _eye.normalized()
	var over_edge := acos(clampf((ground - 1.0) / maxf(_eye.length(), ground), -1.0, 1.0))
	var size := get_viewport().get_visible_rect().size
	var half := atan(tan(deg_to_rad(camera.fov) * 0.5) * sqrt(1.0 + pow(size.x / maxf(size.y, 1.0), 2.0))) + 0.21
	var order := PackedInt32Array()
	var to_grow: Array = []
	var gather := _eye.distance_to(_shades_from) > SHADES_STEP
	var shading: Array[Piece] = []
	for n in _pieces.size():
		var piece := _pieces[n]
		var angle := acos(clampf(piece.dir.dot(up), -1.0, 1.0)) - CORNER / ground
		if angle > over_edge + 0.60:
			continue
		var at := piece.dir * ground
		var off := at - _eye
		var far := off.length()
		if piece.grown < _growers.size() and far < GROW[light]:
			var before := far < CORNER + 4.0 or acos(clampf(off.dot(_way) / far, -1.0, 1.0)) < half + asin(clampf(CORNER / far, 0.0, 1.0))
			# (What lies before the camera grows first.)
			to_grow.append([far if before else far * 1.6 + 6.0, piece, n, jumped and before and far < 28.0])
		if piece.plants.is_empty():
			continue
		if gather and far < SHADES[light] + SHADES_STEP:
			shading.append(piece)
		if angle > over_edge + acos((ground - 1.0) / (ground + piece.high)):
			continue
		var ball := CORNER + piece.high * 0.5
		var seen := far < ball + 4.0
		if not seen:
			off += piece.dir * piece.high * 0.5
			seen = acos(clampf(off.dot(_way) / off.length(), -1.0, 1.0)) < half + asin(clampf(ball / off.length(), 0.0, 1.0))
		if seen:
			order.append(n)
			order.append(int(far * 0.5))
	if not to_grow.is_empty():
		_grow(to_grow, jumped)
	if gather:
		_gather_shades(shading)
	if not _new and not _grown and order == _order:
		return
	_order = order
	_new = false
	_grown = false
	for kind in _kinds:
		for list in kind.lists:
			list.clear()
	for k in range(0, order.size(), 2):
		var piece := _pieces[order[k]]
		var far := (piece.dir * ground).distance_to(_eye)
		for kind: Kind in piece.plants:
			if far > (kind.reach + CORNER if kind.reach > 0.0 else kind.high * TOO_FAR[light] + CORNER):
				continue
			kind.lists[0 if kind.far == null or far < kind.near_to else 1].append_array(piece.plants[kind])
	for kind in _kinds:
		_draw_list(kind.near, kind.lists[0])
		_draw_list(kind.far, kind.lists[1])


## The shapes that cast the shadows of these pieces of ground: one for each block, made again only when something new grows there.
func _gather_shades(pieces: Array[Piece]) -> void:
	_shades_from = _eye
	if _blocks.is_empty():
		for piece in _pieces:
			piece.block = Vector3i((piece.dir * float(world.planet.ground_radius) / BLOCK).round())
			if not _blocks.has(piece.block):
				_blocks[piece.block] = []
			_blocks[piece.block].append(piece)
	var near := {}
	for piece in pieces:
		near[piece.block] = near.get(piece.block, not _shades.has(piece.block)) or not piece.shaded
	for block: Vector3i in _shades:
		(_shades[block] as MeshInstance3D).visible = near.has(block) and (_shades[block] as MeshInstance3D).mesh != null
	for block: Vector3i in near:
		if near[block]:
			_make_shade(block)


func _make_shade(block: Vector3i) -> void:
	var all := PackedVector3Array()
	for piece: Piece in _blocks[block]:
		if not piece.shaded:
			piece.shaded = true
			piece.shades = PackedVector3Array()
			for kind: Kind in piece.plants:
				if kind.shade.is_empty():
					continue
				var list: PackedFloat32Array = piece.plants[kind]
				for i in range(0, list.size(), FLOATS):
					var place := Transform3D(Vector3(list[i], list[i + 4], list[i + 8]), Vector3(list[i + 1], list[i + 5], list[i + 9]), Vector3(list[i + 2], list[i + 6], list[i + 10]),
							Vector3(list[i + 3], list[i + 7], list[i + 11]))
					piece.shades.append_array(place * kind.shade)
		all.append_array(piece.shades)
	var shown: MeshInstance3D = _shades.get(block)
	if shown == null:
		shown = MeshInstance3D.new()
		shown.name = "Shades%d" % _shades.size()
		shown.material_override = paint("shade")
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		shown.visibility_range_end = 2000.0  # (or space.gd would take it for a small thing, as long as it is empty)
		_shades[block] = shown
		add_child(shown)
	shown.visible = not all.is_empty()
	if all.is_empty():
		shown.mesh = null
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = all
	var shape := ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	shown.mesh = shape


func _draw_list(shown: MultiMeshInstance3D, list: PackedFloat32Array) -> void:
	if shown == null:
		return
	var many := list.size() / FLOATS
	shown.visible = many > 0
	if many == 0:
		return
	var batch := shown.multimesh
	if many > batch.instance_count:
		batch.instance_count = many + many / 3 + 6
	list.resize(batch.instance_count * FLOATS)
	batch.buffer = list
	batch.visible_instance_count = many


static var grown := [0, 0]  # how many pieces of ground have grown, and how many millionths of a second it took

## The nearest pieces first, a little in each frame. When the camera has jumped, those that lie before it all at once.
func _grow(list: Array, jumped: bool) -> void:
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] if a[3] == b[3] else a[3])
	_hurry = _hurry or jumped
	var began := Time.get_ticks_usec()
	var enough := began + (8000 if _hurry else 4000 if float(list[0][0]) < 36.0 else 2500 if Controls.light else 1500)
	var before := _new
	_growing = false
	for entry: Array in list:
		var piece: Piece = entry[1]
		while piece.grown < _growers.size() and not _growing:
			if not piece.more.is_valid():
				var rng := RandomNumberGenerator.new()
				rng.seed = hash([entry[2], piece.grown + 1, 20261222])
				var more: Variant = _growers[piece.grown].call(piece.dir, CORNER, rng)
				if more is Callable:
					piece.more = more
			while piece.more.is_valid() and not _growing:
				if not piece.more.call():
					piece.more = Callable()
				_growing = not entry[3] and Time.get_ticks_usec() > enough
			if not piece.more.is_valid():
				piece.grown += 1
				grown[0] += 1
		if piece.grown < _growers.size():
			break
		if entry[0] < GROW[1] - CORNER:
			before = true  # it is to be seen at once
		else:
			_grown = true
		if _growing:
			break
	_hurry = _hurry and _growing
	_new = before
	grown[1] += Time.get_ticks_usec() - began


## Grass and leaves bend aside where she walks, and the leaves between her and the camera make room.
func _follow_her(delta: float) -> void:
	var her: Node3D = world.get("player")
	if her == null or her.get("planet") != world.planet:
		return  # she is on another planet, which has its own garden or none
	if not her.is_visible_in_tree():
		_tell(Vector4.ZERO, Vector4.ZERO)
		return
	var at := her.global_position
	if at.distance_to(_trail) > 4.0:
		_trail = at
	_trail = _trail.lerp(at, 1.0 - exp(-delta * 2.2))
	_tell(Vector4(at.x, at.y, at.z, 1.0), Vector4(_trail.x, _trail.y, _trail.z, 1.0))
	if not _open.is_empty() and her.get("rig") != null:
		for body in _open:
			her.rig.let_through(body, true)
		_open.clear()


func _tell(walker: Vector4, trail: Vector4) -> void:
	for layer: String in ["near", "single"]:
		if _paints.has(layer):
			_paints[layer].set_shader_parameter(&"walker", walker)
			_paints[layer].set_shader_parameter(&"trail", trail)
