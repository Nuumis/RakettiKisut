extends Node3D
## The Night Gate: where the steam train rolls from the day into the night, crooked branches bend over the rails and make a
## tunnel of leaves. Paper stars hang in it, and each one lights up with a small ring of its own as the train (or somebody on
## foot) comes under it: a scale that climbs into the evening. The first arches still have the green leaves and roses of
## the day, the last ones blue leaves and flowers of the night. On the day's end there is a moon over the way, and on the
## night's end a sun: they tell what is behind it. There are two, one on each side of the planet.
##
## train.gd makes them: gate.build(train, angle, into_night), then adds them. `angle` is the middle of the tunnel on the line.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Painted := preload("res://scripts/painted.gd")
const HALO := preload("res://shaders/halo.gdshader")
const Building := preload("res://scripts/building.gd")

const ARCHES := 9
const APART := 2.0
## Three over the rails and one at each side, as high as the windows of the wagon.
const STARS := 5
## Everything rests when she is further away than this.
const SEEN := 75.0
## So long the stars shine after the last one has gone by (seconds).
const STAYS := 14.0
## The scale they climb: half tones from the first.
const SCALE := [0, 2, 4, 7, 9, 12, 14, 16, 19]

const BARK_DAY := [Color("8a6048"), Color("5f4238")]
const BARK_NIGHT := [Color("6a5468"), Color("463a52")]
const LEAF_DAY := [Color("5fae5c"), Color("3a8157")]
const LEAF_NIGHT := [Color("4f8f98"), Color("335f78")]
const PAPER := [Color("d9b970"), Color("a98a58")]

## How many have lit up since the start, for the tests.
var lit := 0

static var _one_leaf := []
static var _one_petal := []

var _train
var _middle := Vector3.ZERO
var _along: Array[float] = []        # the angle of each arch on the line
var _spots: Array[Transform3D] = []  # three stars for each arch
var _is: Array[float] = []           # how bright each arch is, and what it is becoming
var _goal: Array[float] = []
var _quiet := 0.0
var _stars: MultiMesh
var _halos: MultiMesh
var _dust: CPUParticles3D


func build(train: Node3D, angle: float, into_night: bool) -> void:
	_train = train
	_middle = train._dir(angle) * train._r
	var rng := RandomNumberGenerator.new()
	rng.seed = 71 if into_night else 72
	var to := Painted.new()
	for i in ARCHES:
		var here := angle + (i - (ARCHES - 1) * 0.5) * APART / float(train._r)
		var night := float(i) / (ARCHES - 1)
		if not into_night:
			night = 1.0 - night
		var end := i == 0 or i == ARCHES - 1
		_along.append(here)
		_is.append(0.0)
		_goal.append(0.0)
		_arch(to, train._on_track(here, 0.0), night, 1.14 if end else 1.0 + 0.05 * sin(i * 2.3), rng, i)
	# A moon where the day ends, and a sun where the night does; each looks at the one who comes from there.
	var first: Transform3D = train._on_track(_along[0], 0.0)
	var last: Transform3D = train._on_track(_along[ARCHES - 1], 0.0)
	_face(to, first * Transform3D(Basis.IDENTITY, Vector3(0.0, 5.12, 0.34)), into_night)
	_face(to, last * Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 5.12, -0.34)), not into_night)
	var shown := to.shown(true)
	add_child(shown)
	train.world.horizon.watch(shown, _middle.normalized(), 10.0, 6.2)
	_stars = _many(_star_shape(), Mat.glow(Color("ffe08a")))
	var square := QuadMesh.new()
	square.size = Vector2.ONE
	var shine := ShaderMaterial.new()
	shine.shader = HALO
	shine.set_shader_parameter("glow_color", Color("ffb45c"))
	shine.set_shader_parameter("strength", 0.17)
	_halos = _many(square, shine)
	_dust = CPUParticles3D.new()
	var speck := SphereMesh.new()
	speck.radius = 0.028
	speck.height = 0.056
	speck.radial_segments = 6
	speck.rings = 3
	_dust.mesh = speck
	_dust.material_override = Mat.glow(Color("fff0b4"))
	_dust.amount = 46
	_dust.lifetime = 2.4
	_dust.local_coords = false
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.emission_box_extents = Vector3(1.7, 0.5, 0.5)
	_dust.direction = Vector3.UP
	_dust.spread = 180.0
	_dust.initial_velocity_min = 0.1
	_dust.initial_velocity_max = 0.45
	_dust.gravity = -_middle.normalized() * 0.55
	var fade := Curve.new()
	fade.add_point(Vector2(0.0, 0.0))
	fade.add_point(Vector2(0.15, 1.0))
	fade.add_point(Vector2(1.0, 0.0))
	_dust.scale_amount_curve = fade
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dust.emitting = false
	add_child(_dust)
	_show_all()


func _many(mesh: Mesh, mat: Material) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = ARCHES * STARS
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_train.world.horizon.watch(node, _middle.normalized(), 10.0, 6.2)
	node.custom_aabb = AABB(_middle - Vector3.ONE * 14.0, Vector3.ONE * 28.0)
	add_child(node)
	return many


# ------------------------------------------------------------ looks

## Two crooked trunks that lean over the rails and wind round each other, a vine on them, leaves, flowers and the stars.
func _arch(to: Painted, at: Transform3D, night: float, size: float, rng: RandomNumberGenerator, i: int) -> void:
	var bark := [BARK_DAY[0].lerp(BARK_NIGHT[0], night), BARK_DAY[1].lerp(BARK_NIGHT[1], night)]
	var green := [LEAF_DAY[0].lerp(LEAF_NIGHT[0], night), LEAF_DAY[1].lerp(LEAF_NIGHT[1], night)]
	var pale := Painted.tone(green, 0.10)
	var tops := []
	for s: float in [-1.0, 1.0]:
		var bend := rng.randf_range(-0.12, 0.12)
		var line := [Vector3(s * 2.18, -0.45, 0.0), Vector3(s * (2.30 + bend), 0.9, 0.05 * s), Vector3(s * (2.22 - bend), 2.1, bend), Vector3(s * 1.72, 3.25, 0.06 * s),
				Vector3(s * 0.80, 4.0, 0.10 * s), Vector3(-s * 0.35, 4.22 + 0.06 * s, 0.10 * s), Vector3(-s * 1.05, 4.02 + 0.30 * rng.randf(), -0.05 * s)]
		for k in line.size():
			line[k] = Vector3(line[k].x * (0.92 + 0.08 * size), line[k].y * size, line[k].z)
		to.add(Painted.tube(line, [0.155, 0.115, 0.10, 0.085, 0.07, 0.05, 0.015], 6, 2), at, bark, 0.7)
		# Roots.
		for k in 3:
			var a := PI * (0.5 * s - 0.5) + (k - 1) * 1.0
			var foot := Vector3(line[0].x, 0.0, 0.0)
			to.add(Painted.tube([foot + Vector3(0.0, 0.28, 0.0), foot + Vector3(cos(a) * 0.20, 0.09, sin(a) * 0.20), foot + Vector3(cos(a) * 0.42, -0.06, sin(a) * 0.42)], [0.07, 0.055, 0.02], 5, 2), at, bark, 0.5)
		# A side twig, and a vine that climbs round the trunk.
		var knee: Vector3 = line[2]
		to.add(Painted.tube([knee, knee + Vector3(s * 0.28, 0.30, 0.10), knee + Vector3(s * 0.36, 0.62, 0.02)], [0.05, 0.035, 0.01], 5, 2), at, bark)
		_leaves(to, at, knee + Vector3(s * 0.36, 0.60, 0.02), 7, 0.25, pale, rng)
		_leaves(to, at, knee + Vector3(s * 0.22, 0.26, 0.10), 4, 0.20, green, rng)
		var vine := []
		for k in 13:
			var t := k / 12.0
			var on := _on_line(line, t * 0.74)
			vine.append(on + Vector3(cos(t * 17.0 + i), 0.0, sin(t * 17.0 + i)) * (0.15 - 0.06 * t))
		to.add(Painted.tube(vine, 0.016, 4, 1), at, green)
		for k in 7:
			_leaves(to, at, vine[1 + k * 2 - (1 if k == 6 else 0)], 3, 0.20, pale if k % 2 == 0 else green, rng)
		tops.append(line)
	# The roof of leaves, thickest over the middle.
	for k in 15:
		var t := 0.40 + 0.041 * k
		var side: Array = tops[k % 2]
		var on := _on_line(side, minf(t, 0.97))
		_leaves(to, at, on + Vector3(0.0, 0.05, rng.randf_range(-0.14, 0.14)), 6, 0.33, [green, pale, Painted.tone(green, -0.07)][k % 3], rng)
	# Flowers: roses of the day, and those of the night that shine.
	for k in 9:
		var on := _on_line(tops[k % 2], rng.randf_range(0.12, 0.52 if i == 0 or i == ARCHES - 1 else 0.92)) + Vector3(rng.randf_range(-0.1, 0.1), rng.randf_range(-0.02, 0.14), rng.randf_range(-0.20, 0.20))
		if rng.randf() < night:
			_flower(to, at, on, 0.16, [[Color("d8f3ff")], [Color("cdbcff")], [Color("ffe9f6")]][k % 3], [Color("fff3b8")], rng)
		else:
			_flower(to, at, on, 0.17, [[Color("f2a0a8"), Color("cf6f7f")], [Color("fff4dc"), Color("e2cdb0")], [Color("e2554f"), Color("b03a44")]][k % 3], [Color("f7cf62"), Color("cf9a3c")], rng)
	# The stars on their threads; they are of plain paper until they are lit.
	for k in 3:
		var x := (k - 1) * 1.18 + rng.randf_range(-0.08, 0.08)
		var y := (4.05 if k == 1 else 3.52) * size
		var long := (0.46 if k == 1 else 0.40) + 0.10 * rng.randf()
		to.add(Painted.tube([Vector3(x, y, 0.0), Vector3(x, y - long, 0.0)], 0.008, 3, 1), at, [Color("e9dcc0"), Color("b5a58c")])
		var spot := at * Transform3D(Basis(Vector3.UP, rng.randf_range(-0.35, 0.35)) * Basis(Vector3.BACK, rng.randf_range(-0.2, 0.2)), Vector3(x, y - long - 0.19, 0.0))
		_spots.append(spot)
		to.add(_star_raw(), spot, PAPER)
	for s: float in [-1.0, 1.0]:
		# These hang on a cord that goes on to the next arch, where one who sits in the train sees them go by.
		var half := APART * 0.5
		var trunk: Vector3 = _on_line(tops[0 if s < 0.0 else 1], 0.40)
		var low := 1.62 + 0.10 * sin(i * 1.9 + s)
		if i < ARCHES - 1:
			to.add(Painted.tube([trunk, Vector3(s * 2.0, 2.02, -half * 0.5), Vector3(s * 1.98, 1.95, -half), Vector3(s * 2.0, 2.02, -half * 1.5), Vector3(trunk.x, trunk.y, -APART)], 0.011, 3, 2), at, Building.TIMBER)
		var hang := Vector3(s * 1.98, low + 0.18, -half if i < ARCHES - 1 else 0.0)
		to.add(Painted.tube([Vector3(hang.x, 1.97 if i < ARCHES - 1 else 2.3, hang.z), hang], 0.008, 3, 1), at, [Color("e9dcc0"), Color("b5a58c")])
		var spot := at * Transform3D(Basis(Vector3.UP, PI * 0.5 + rng.randf_range(-0.3, 0.3)) * Basis.from_scale(Vector3.ONE * 0.85), Vector3(hang.x, low, hang.z))
		_spots.append(spot)
		to.add(_star_raw(), spot, PAPER)


static func _on_line(line: Array, t: float) -> Vector3:
	var f := clampf(t, 0.0, 0.999) * (line.size() - 1)
	return (line[int(f)] as Vector3).lerp(line[int(f) + 1], fposmod(f, 1.0))


func _leaves(to: Painted, at: Transform3D, where: Vector3, many: int, big: float, colors: Array, rng: RandomNumberGenerator) -> void:
	for k in many:
		var a := TAU * k / many + rng.randf() * 1.2
		var turn := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, rng.randf_range(-1.25, -0.35))
		var size := big * rng.randf_range(0.75, 1.25)
		to.add(_leaf(), at * Transform3D(turn * Basis.from_scale(Vector3.ONE * size), where + turn * Vector3(0.0, size * 0.12, 0.0)), colors)


## One leaf, folded a little along its middle: eight triangles, for there are hundreds of them.
static func _leaf() -> Array:
	if _one_leaf.is_empty():
		_one_leaf = _blade([Vector2(0.0, 0.0), Vector2(0.31, 0.30), Vector2(0.31, 0.68), Vector2(0.0, 1.15), Vector2(-0.31, 0.68), Vector2(-0.31, 0.30)], 0.13)
	return _one_leaf


static func _petal() -> Array:
	if _one_petal.is_empty():
		_one_petal = _blade([Vector2(0.0, 0.0), Vector2(0.42, 0.55), Vector2(0.30, 1.0), Vector2(0.0, 1.10), Vector2(-0.30, 1.0), Vector2(-0.42, 0.55)], 0.16)
	return _one_petal


## A flat shape round the line from its first corner to its fourth, bent along that line, seen from both sides.
static func _blade(edge: Array, bend: float) -> Array:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var along := PackedVector2Array()
	var corners := PackedInt32Array()
	for side: float in [1.0, -1.0]:
		var first := points.size()
		for p: Vector2 in edge:
			points.append(Vector3(p.x, p.y, bend if absf(p.x) > 0.01 else 0.0))
			normals.append(Vector3(-signf(p.x) * 0.35, 0.0, 1.0).normalized() * side)
			along.append(p)
		for face: Array in [[0, 2, 1], [0, 3, 2], [0, 4, 3], [0, 5, 4]]:
			for k: int in (face if side > 0.0 else [face[0], face[2], face[1]]):
				corners.append(first + k)
	return [points, normals, along, corners]


func _flower(to: Painted, at: Transform3D, where: Vector3, big: float, colors: Array, heart: Array, rng: RandomNumberGenerator) -> void:
	# It looks down at the one who comes, or to the side.
	var turn := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.2, 0.7))
	for k in 5:
		to.add(_petal(), at * Transform3D(turn * Basis(Vector3.BACK, TAU * k / 5.0) * Basis.from_scale(Vector3.ONE * big), where), colors)
	to.add(Painted.ball(1.0, 6, 4), at * Transform3D(turn * Basis.from_scale(Vector3(0.30, 0.30, 0.26) * big), where), heart)


static func _star_raw() -> Array:
	var line := []
	for k in 10:
		line.append(Vector2.from_angle(PI * 0.5 + k * PI / 5.0) * 0.20 * (1.0 if k % 2 == 0 else 0.52))
	return Painted.plate(line, 0.085, 0.0)


static func _star_shape() -> Mesh:
	var to := Painted.new()
	to.add(_star_raw(), Transform3D.IDENTITY, [Color.WHITE])
	var it: MeshInstance3D = to.shown(false)
	var mesh := it.mesh
	it.free()
	return mesh


## A round face that looks along +Z: a sun with rays, or a full moon with a nightcap.
func _face(to: Painted, at: Transform3D, moon: bool) -> void:
	var gold := [Color("ffdf86")] if moon else [Color("ffc54d")]
	var dark := [Color("5b3d3a"), Color("43302f")]
	var rose := [Color("f4a08c")]
	if not moon:
		for k in 12:
			var long := 0.74 if k % 2 == 0 else 0.62
			to.add(Painted.plate([Vector2(-0.10, 0.36), Vector2(0.10, 0.36), Vector2(0.03, long), Vector2(-0.03, long)], 0.07, 0.02), at * Transform3D(Basis(Vector3.BACK, TAU * k / 12.0), Vector3(0.0, 0.0, -0.03)), [Color("ff9f3f")] if k % 2 == 0 else [Color("ffd873")])
	to.add(Painted.plate(Painted.round_edge(0.45, 26), 0.14, 0.05), at, gold)
	to.add(Painted.tube(_circle(0.45, 24), 0.035, 6, 1), at, Building.GILT)
	for s: float in [-1.0, 1.0]:
		# Eyes that are shut with a smile (the moon sleeps, so its lids hang the other way).
		var lid := []
		for k in 6:
			var a := PI * k / 5.0
			lid.append(Vector3(s * 0.17 + cos(a) * 0.075, 0.06 + sin(a) * (-0.05 if moon else 0.06), 0.085))
		to.add(Painted.tube(lid, 0.015, 5, 1), at, dark)
		to.add(Painted.ball(1.0, 8, 5), at * Transform3D(Basis.from_scale(Vector3(0.065, 0.045, 0.02)), Vector3(s * 0.27, -0.07, 0.07)), rose)
	var smile := []
	for k in 6:
		var a := PI + PI * k / 5.0
		smile.append(Vector3(cos(a) * 0.09, -0.09 + sin(a) * 0.055, 0.085))
	to.add(Painted.tube(smile, 0.014, 5, 1), at, dark)
	if moon:
		to.add(Painted.tube([Vector3(-0.02, 0.33, 0.0), Vector3(0.14, 0.62, 0.0), Vector3(0.38, 0.72, 0.02), Vector3(0.56, 0.58, 0.03)], [0.30, 0.20, 0.10, 0.03], 9, 3), at, [Color("c4514a"), Color("93343f")])
		to.add(Painted.tube([Vector3(-0.31, 0.29, 0.02), Vector3(0.0, 0.40, 0.09), Vector3(0.31, 0.29, 0.02)], 0.055, 7, 3), at, Building.CORNER)
		to.add(Painted.ball(0.075, 8, 6), at * Transform3D(Basis.IDENTITY, Vector3(0.58, 0.53, 0.03)), Building.CORNER)


static func _circle(r: float, many: int) -> Array:
	var line := []
	for k in many + 1:
		line.append(Vector3(cos(TAU * k / many) * r, sin(TAU * k / many) * r, 0.0))
	return line


# ------------------------------------------------------------ what it does

func _process(delta: float) -> void:
	var player: Node3D = _train.world.player
	var at := player.global_position
	var near := at.distance_to(_middle)
	if near > SEEN:
		return
	var before := lit
	_wake(_train._engine.global_position, near)
	_wake(at, near)
	_quiet = 0.0 if lit != before else _quiet + delta
	_dust.emitting = _quiet < 0.9 and lit > 0
	if _quiet > STAYS:
		for i in ARCHES:
			_goal[i] = 0.0
	var moved := false
	for i in ARCHES:
		if _is[i] != _goal[i]:
			_is[i] = move_toward(_is[i], _goal[i], delta * (2.2 if _goal[i] > 0.0 else 0.5))
			moved = true
	if moved:
		_show_all()


## Something is there: the arches over it light up.
func _wake(at: Vector3, near: float) -> void:
	if at.distance_to(_middle) > ARCHES * APART or at.length() > float(_train._r) + 4.6:
		return
	var up := at.normalized()
	for i in ARCHES:
		if _goal[i] > 0.0:
			continue
		var arch: Vector3 = _train._dir(_along[i])
		if up.distance_to(arch) * float(_train._r) < 1.15:
			_goal[i] = 1.0
			lit += 1
			_dust.global_transform = _train._on_track(_along[i], 3.4)
			_dust.gravity = -arch * 0.55
			Sfx.play("tube", clampf(-7.0 - near * 0.45, -40.0, -7.0), 0.75 * pow(2.0, SCALE[i] / 12.0))


## A star pops up, a little too big, and settles; its halo grows with it.
func _show_all() -> void:
	for i in ARCHES:
		var on := _is[i]
		var big := 0.0 if on <= 0.0 else 1.10 * (1.0 + 0.45 * sin(on * PI) * (1.0 if _goal[i] > 0.0 else 0.0)) * smoothstep(0.0, 0.45, on)
		for k in STARS:
			var spot := _spots[i * STARS + k]
			_stars.set_instance_transform(i * STARS + k, spot.scaled_local(Vector3.ONE * maxf(big, 0.001)))
			_halos.set_instance_transform(i * STARS + k, Transform3D(Basis.from_scale(Vector3.ONE * maxf(big * 0.95, 0.001)), spot.origin))
