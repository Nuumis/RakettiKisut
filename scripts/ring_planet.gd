extends "res://scripts/world.gd"
## The ringed planet (Rengasplaneetta): the red one with a pale ring that can
## be seen from home. The ring is a sledding hill that never ends: it goes all
## the way round the planet, over HILLS hills, and then starts again. A sled
## under a balloon waits at the hill station on the ground and takes her up
## (sled.gd).
##
## The ground is red, with patches of snow, frosty pines and snow cats. Her
## house is here too.
##
## Places on the ring are given by `angle` (how far round it, in radians) and
## `aside` (metres from the middle of the track; + is outward, away from the
## planet). ring_point() and ring_height() turn them into real places.

const Sled := preload("res://scripts/sled.gd")
const RaceQuest := preload("res://scripts/race_quest.gd")

## The ring lies at right angles to this arrow, as it does in the picture from home.
const RING_AXIS := Vector3(-0.208, 0.894, 0.398)
## From the planet's middle to the middle of the track, and half its width.
const RING_MIDDLE := 67.0
const RING_HALF := 9.0
## She cannot sled further aside than this: there the snow banks begin.
const TRACK_HALF := 7.3
## The hills: how many there are round the ring, how high they are, and how
## much of each is the long way down (the rest is the short climb that throws
## her into the air).
const HILLS := 6
const HILL_HEIGHT := 6.0
const DOWN_PART := 0.78
const BANK_HEIGHT := 1.7
const THICKNESS := 2.2

## The rocket must not land under the ring: it would fly through it taking off.
const UNDER_RING := 11.0

## Where things are, in metres from the middle of the landing place. South (+y)
## is toward the ring.
const SLED_AT := Vector2(8.5, 5.0)
const LUMI_AT := Vector2(5.2, 3.2)
const FIRE_AT := Vector2(-3.5, 7.0)
## The sled factory (sled_factory.gd), and how much room it needs round it.
const FACTORY_AT := Vector2(-18.0, 9.0)
const FACTORY_SIZE := 9.5
const CLEAR := 15.0

const RED_GROUND := [Color("dd3a42"), Color("a82335")]
const RED_PATCH := [Color("ea5a56"), Color("bb3040")]

var sled: Sled

## The directions, at right angles to RING_AXIS, where the angle is 0 and a quarter turn.
var _ring_start: Vector3
var _ring_side: Vector3


func _init() -> void:
	title = "Rengasplaneetta"
	house_at = Vector2(-10.0, -8.0)
	sky = {
		"day_horizon": Color("fff4e4"), "day_zenith": Color("f6cdbb"),
		"dusk_horizon": Color("ee8a6a"), "dusk_zenith": Color("8c3f55"),
		"night_horizon": Color("5a2740"), "night_zenith": Color("26121f"),
		"cloud_day": Pal.WHITE[0], "cloud_day_under": Color("f0c9b4"),
		"cloud_dusk": Color("f7b79a"), "cloud_night": Color("6a3a52"),
		"sun_color": Pal.WHITE[0], "star_color": Pal.LEMON,
		"space_edge": Color("e0708a"),
	}
	dusk_tint = Vector3(1.0, 0.86, 0.8)
	night_tint = Vector3(0.52, 0.42, 0.6)
	mote_color = Pal.WHITE[0]


func _ready() -> void:
	var axis := RING_AXIS.normalized()
	# The angle 0 is where the sun shines best.
	_ring_start = (sun_dir - axis * sun_dir.dot(axis)).normalized()
	_ring_side = axis.cross(_ring_start)
	_build_red_planet()
	await rest()
	var rng := RandomNumberGenerator.new()
	rng.seed = 808
	_build_house()
	await rest()
	_build_ring()
	await rest()
	_build_ring_scenery(rng)
	await rest()
	_build_station()
	await rest()
	await _build_red_nature(rng)
	await rest()
	quest = add_part(RaceQuest.new(), "RaceQuest")
	await rest()
	await _add_life()
	await rest()
	await preload("res://scripts/far/far_places.gd").build(self, preload("res://scripts/far/ring_places.gd").new())
	add_part(preload("res://scripts/far/far_digs.gd").new(), "Digs")  # (there are things in the ground here too)
	await rest()
	built = true


func _add_life() -> void:
	var life := Wildlife.new()
	life.add_herd("penguin", 5, [0, 1, 2], planet.pond_dir, 8.0)
	life.add_herd("penguin", 4, [0, 2, 1], village(Vector2(-38.0, 14.0)), 9.0)
	life.add_herd("penguin", 4, [1, 2, 0], night(Vector2(6.0, -8.0)), 8.0)
	life.add_herd("seal", 2, [0], village(Vector2(22.5, -12.0)), 2.0)
	life.add_herd("fox", 2, [1], village(Vector2(20.0, 14.0)), 5.0)
	life.add_herd("fox", 2, [1], night(Vector2(-18.0, 12.0)), 5.0)
	for at in [Vector2(10.0, -8.0), Vector2(-8.0, 22.0), Vector2(34.0, 6.0), Vector2(-26.0, -24.0)]:
		life.add_herd("rabbit", 3, [1, 1, 0], village(at), 4.0)
	life.add_herd("doe", 3, [1, 1, 0], village(Vector2(6.0, -30.0)), 5.0)
	life.add_herd("bird", 4, [1, 0], village(Vector2(2.0, 8.0)), 5.0)
	life.add_herd("bird", 4, [0, 1], night(Vector2(0.0, 0.0)), 8.0)
	preload("res://scripts/critters/more_life.gd").add(life, self, "ring")  # (area elaimet2)
	wildlife = add_part(life, "Wildlife")
	await rest()
	var hidden := Secrets.new()
	hidden.number = 3
	hidden.hide_thing("telescope", village(Vector2(5.0, -13.0)))
	hidden.hide_thing("mitten", village(Vector2(-25.0, 2.5)))
	hidden.hide_thing("robot", village(Vector2(-22.5, 17.0)))
	hidden.hide_thing("snow_globe")
	hidden.hide_thing("meteorite", night(Vector2(-6.0, 5.0)))
	secrets = add_part(hidden, "Secrets")
	await rest()


func may_walk(dir: Vector3) -> bool:
	for place in [[FACTORY_AT, FACTORY_SIZE - 1.0], [SLED_AT, 5.5], [FIRE_AT, 1.6], [LUMI_AT, 1.0]]:
		if planet.arc(dir, village(place[0])) < place[1]:
			return false
	return super(dir)


func rocket_home() -> Vector3:
	return village(Vector2.ZERO)


func hello() -> String:
	return "Tervetuloa takaisin Rengasplaneetalle!"


func may_land(dir: Vector3) -> bool:
	return absf(dir.dot(RING_AXIS.normalized())) * Planet.RADIUS > UNDER_RING


## The rocket goes round the ring, not through it: out by the shortest way.
func push_out(at: Vector3) -> Vector3:
	var up := ring_up()
	var high := at.dot(up)
	var flat := at - up * high
	var out := flat.length()
	var top := HILL_HEIGHT + BANK_HEIGHT + 4.0
	var bottom := -THICKNESS - 3.0
	var inner := RING_MIDDLE - RING_HALF - 2.5
	var outer := RING_MIDDLE + RING_HALF + 2.5
	if high > top or high < bottom or out < inner or out > outer:
		return Vector3.ZERO
	var ways: Array[Vector3] = [up * (top - high), up * (bottom - high), flat / out * (inner - out), flat / out * (outer - out)]
	var best := ways[0]
	for way in ways:
		if way.length() < best.length():
			best = way
	return best


# ------------------------------------------------------------ the ring

## Which way the ring's surface faces.
func ring_up() -> Vector3:
	return RING_AXIS.normalized()


## The arrow from the planet's middle outward to the ring at `angle`.
func ring_out(angle: float) -> Vector3:
	return _ring_start * cos(angle) + _ring_side * sin(angle)


## The way downhill at `angle`.
func ring_ahead(angle: float) -> Vector3:
	return _ring_side * cos(angle) - _ring_start * sin(angle)


## How high the snow is here, in metres above the plane of the ring.
func ring_height(angle: float, aside: float) -> float:
	var part := fposmod(angle / TAU * HILLS, 1.0)
	var high: float
	if part < DOWN_PART:
		# Gently over the top, down, and gently out at the bottom.
		var t := part / DOWN_PART
		high = HILL_HEIGHT * (1.0 - t + sin(TAU * t) / TAU)
	else:
		high = HILL_HEIGHT * smoothstep(DOWN_PART, 1.0, part)
	var rim := smoothstep(TRACK_HALF - 0.8, RING_HALF, absf(aside))
	return high + BANK_HEIGHT * rim


## A place on the ring, `lift` metres above the snow.
func ring_point(angle: float, aside: float, lift := 0.0) -> Vector3:
	return ring_out(angle) * (RING_MIDDLE + aside) + ring_up() * (ring_height(angle, aside) + lift)


## Which way the snow faces here: straight up on the flat, leaning on a slope.
func ring_normal(angle: float, aside: float) -> Vector3:
	var ahead := ring_point(angle + 0.006, aside) - ring_point(angle - 0.006, aside)
	var out := ring_point(angle, aside + 0.3) - ring_point(angle, aside - 0.3)
	return out.cross(ahead).normalized() if out.cross(ahead).dot(ring_up()) > 0.0 else ahead.cross(out).normalized()


func _build_ring() -> void:
	# The top is made of strips side by side, each with its own colour: a pale
	# bank, the track with two thin lines along it, and a bank again.
	var snow := Mat.pair(Pal.WHITE)
	var edge := Mat.pair(Pal.CREAM)
	var line := Mat.pair(Pal.ROSE)
	_ring_strip([-9.0, -8.5, -8.0, -7.4], edge)
	_ring_strip([-7.4, -7.1], line)
	_ring_strip([-7.1, -5.0, -2.6], snow)
	_ring_strip([-2.6, -2.35], edge)
	_ring_strip([-2.35, 0.0, 2.35], snow)
	_ring_strip([2.35, 2.6], edge)
	_ring_strip([2.6, 5.0, 7.1], snow)
	_ring_strip([7.1, 7.4], line)
	_ring_strip([7.4, 8.0, 8.5, 9.0], edge)
	_ring_under()


const AROUND := 420

func _ring_strip(sides: Array, mat: Material) -> void:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var across := sides.size()
	for i in AROUND + 1:
		var angle := TAU * i / AROUND
		for aside in sides:
			vertices.append(ring_point(angle, aside))
			normals.append(ring_normal(angle, aside))
	for i in AROUND:
		for k in across - 1:
			var a := i * across + k
			indices.append_array([a, a + across, a + 1, a + 1, a + across, a + across + 1])
	_add_ring_mesh(vertices, normals, indices, mat)


## The two edges and the underside.
func _ring_under() -> void:
	var up := ring_up()
	for part in [[-RING_HALF, true, -RING_HALF, false], [RING_HALF, false, RING_HALF, true], [RING_HALF, false, -RING_HALF, false]]:
		var vertices := PackedVector3Array()
		var normals := PackedVector3Array()
		var indices := PackedInt32Array()
		for i in AROUND + 1:
			var angle := TAU * i / AROUND
			for k in 2:
				var aside: float = part[k * 2]
				var on_top: bool = part[k * 2 + 1]
				if on_top:
					vertices.append(ring_point(angle, aside))
				else:
					vertices.append(ring_out(angle) * (RING_MIDDLE + aside) - up * THICKNESS)
				var facing: Vector3 = -up if part[0] != part[2] else ring_out(angle) * signf(aside)
				normals.append(facing)
		for i in AROUND:
			var a := i * 2
			indices.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])
		_add_ring_mesh(vertices, normals, indices, Mat.pair(Pal.SAND))


func _add_ring_mesh(vertices: PackedVector3Array, normals: PackedVector3Array, indices: PackedInt32Array, mat: Material) -> void:
	# Godot wants triangles clockwise seen from outside. If the first one is not, turn them all.
	var turned := (vertices[indices[2]] - vertices[indices[0]]).cross(vertices[indices[1]] - vertices[indices[0]])
	if turned.dot(normals[indices[0]]) < 0.0:
		for t in range(0, indices.size(), 3):
			var swap := indices[t + 1]
			indices[t + 1] = indices[t + 2]
			indices[t + 2] = swap
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var shape := MeshInstance3D.new()
	shape.mesh = mesh
	shape.material_override = mat
	shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shape)


## A frame standing on the ring: its -Z is downhill and its +Y straight up from the ring.
func ring_frame(angle: float, aside: float, lift := 0.0) -> Transform3D:
	return Transform3D(Basis.looking_at(ring_ahead(angle), ring_up()), ring_point(angle, aside, lift))


## Trees and flags on the snow banks, so that she sees how fast she is going,
## and an arch over the top of every hill.
func _build_ring_scenery(rng: RandomNumberGenerator) -> void:
	var trees: Array[Transform3D] = []
	var poles: Array[Transform3D] = []
	for i in 150:
		var side := 1.0 if i % 2 == 0 else -1.0
		var frame := ring_frame(TAU * (i + rng.randf()) / 150.0, side * rng.randf_range(8.3, 8.8))
		frame.basis = frame.basis.scaled_local(Vector3.ONE * rng.randf_range(0.8, 1.5))
		trees.append(frame)
	for i in 84:
		for side in [-1.0, 1.0]:
			poles.append(ring_frame(TAU * i / 84.0, side * 7.85))
	_batch(_cone(0.0, 0.62, 0.95), Mat.pair(Pal.PINE), trees, Vector3(0.0, 0.75, 0.0))
	_batch(_cone(0.0, 0.46, 0.8), Mat.pair(Pal.CLOVER), trees, Vector3(0.0, 1.25, 0.0))
	_batch(_cone(0.0, 0.3, 0.6), Mat.pair(Pal.WHITE), trees, Vector3(0.0, 1.68, 0.0))
	_batch(_cone(0.08, 0.08, 0.5), Mat.pair(Pal.WOOD), trees, Vector3(0.0, 0.2, 0.0))
	_batch(_cone(0.035, 0.035, 1.3), Mat.pair(Pal.DARK), poles, Vector3(0.0, 0.55, 0.0))
	var cloth := BoxMesh.new()
	cloth.size = Vector3(0.03, 0.3, 0.5)
	_batch(cloth, Mat.pair(Pal.RED), poles, Vector3(0.0, 1.05, 0.26))
	for hill in HILLS:
		_arch(TAU * (hill + 0.02) / HILLS, hill)


func _arch(angle: float, number: int) -> void:
	var arch := Node3D.new()
	arch.transform = ring_frame(angle, 0.0)
	add_child(arch)
	var color := Mat.pair([Pal.RED, Pal.YELLOW, Pal.LEAF, Pal.ROSE, Pal.DENIM, Pal.PLUM][number % 6])
	var white := Mat.pair(Pal.WHITE)
	for side in [-1.0, 1.0]:
		for k in 5:
			Build.cylinder(arch, 0.28, 0.28, 1.0, color if k % 2 == 0 else white, Vector3(7.6 * side, 0.6 + k, 0.0), Vector3.ZERO, 10).visibility_range_end = 260.0
	Build.box(arch, Vector3(15.8, 1.3, 0.3), color, Vector3(0.0, 5.6, 0.0))
	Build.box(arch, Vector3(15.2, 0.9, 0.36), Mat.pair(Pal.CREAM), Vector3(0.0, 5.6, 0.0))
	var words := Label3D.new()
	words.text = "LOPUTON KELKKAMÄKI" if number == 0 else "· %d ·" % number
	words.font_size = 96
	words.pixel_size = 0.0085
	words.modulate = Pal.COFFEE
	words.outline_size = 0
	words.position = Vector3(0.0, 5.6, 0.2)
	arch.add_child(words)
	# Cat ears on the arch.
	for side in [-1.0, 1.0]:
		Build.cylinder(arch, 0.0, 0.8, 1.4, color, Vector3(5.2 * side, 6.9, 0.0), Vector3(0.0, 0.0, -12.0 * side), 10).scale.z = 0.5
	Build.no_shadows(arch)


func _cone(top: float, bottom: float, high: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = high
	mesh.radial_segments = 8
	mesh.rings = 1
	return mesh


## Draws the same shape at many places in one go, each `offset` from its place.
func _batch(mesh: Mesh, mat: Material, places: Array[Transform3D], offset: Vector3) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = places.size()
	for i in places.size():
		batch.set_instance_transform(i, places[i].translated_local(offset))
	var shapes := MultiMeshInstance3D.new()
	shapes.multimesh = batch
	shapes.material_override = mat
	shapes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shapes)


# ------------------------------------------------------------ the ground

func _build_red_planet() -> void:
	planet = Planet.new()
	planet.name = "Planet"
	# The landing place is on the sunny side, where the ring stands high in the
	# southern sky: 30 degrees round from the ring.
	var axis := ring_up()
	planet.plaza_dir = (axis * sin(deg_to_rad(30.0)) + _ring_start * cos(deg_to_rad(30.0))).normalized()
	planet.plaza_south = (planet.plaza_dir * axis.dot(planet.plaza_dir) - axis).normalized()
	planet.plaza_east = planet.plaza_dir.cross(planet.plaza_south).normalized()
	planet.hill_seed = 77
	planet.hill_height = 3.6
	planet.flat_spots = [[planet.plaza_dir, 19.0], [village(FACTORY_AT), FACTORY_SIZE]]
	planet.pond_dir = village(Vector2(17.0, -15.0))
	planet.pond_radius = 5.0
	planet.extra_pools = [
		[village(Vector2(-38.0, 14.0)), 6.5, 1.8, "lake"],
		[night(Vector2(6.0, -8.0)), 5.5, 1.6, "night"],
	]
	add_child(planet)
	planet.set_paths([
		[village(Vector2.ZERO), village(SLED_AT * 0.75)],
		[village(Vector2.ZERO), village(house_at - house_at.normalized() * 5.0)],
		[village(Vector2.ZERO), village(FIRE_AT * 0.8)],
		[village(Vector2(-1.5, 0.8)), village(FACTORY_AT * 0.62)],
	], [[village(Vector2.ZERO), 3.4]])
	var ground: ShaderMaterial = planet.ground_material
	for pair in [["grass", RED_GROUND], ["clover", RED_PATCH], ["sand", Pal.WHITE], ["path", Pal.CREAM]]:
		ground.set_shader_parameter(pair[0] + "_lit", pair[1][0])
		ground.set_shader_parameter(pair[0] + "_shade", pair[1][1])
	var water: ShaderMaterial = planet.water_material
	water.set_shader_parameter("water_lit", Color("8fc8d8"))
	water.set_shader_parameter("water_shade", Color("5f9ab4"))
	water.set_shader_parameter("patch_color", Color("b5e0e8"))
	water.set_shader_parameter("sparkle_color", Pal.WHITE[0])


func _build_station() -> void:
	# The hill station: a little hut with a sign, where the sled waits under its balloon.
	var toward := village(SLED_AT + Vector2(0.0, 12.0))
	var hut := Node3D.new()
	stand(hut, village(SLED_AT + Vector2(3.6, -0.4)), village(SLED_AT))
	Build.box(hut, Vector3(2.4, 2.6, 2.0), Mat.pair(Pal.CREAM), Vector3(0.0, 0.9, 0.0))
	for side in [-1.0, 1.0]:
		Build.box(hut, Vector3(1.75, 0.16, 2.7), Mat.pair(Pal.RED), Vector3(0.78 * side, 2.62, 0.0), Vector3(0.0, 0.0, -32.0 * side))
		Build.box(hut, Vector3(1.78, 0.1, 2.74), Mat.pair(Pal.WHITE), Vector3(0.78 * side, 2.73, 0.0), Vector3(0.0, 0.0, -32.0 * side))
	Build.box(hut, Vector3(1.4, 0.8, 0.08), Mat.pair(Pal.DARK), Vector3(0.0, 1.35, -1.0))
	Build.box(hut, Vector3(1.7, 0.1, 0.4), Mat.pair(Pal.WOOD), Vector3(0.0, 0.92, -1.15))
	Decor.solid_box(hut, Vector3(2.5, 3.0, 2.1), Vector3(0.0, 1.2, 0.0))
	var sign := Node3D.new()
	stand(sign, village(SLED_AT + Vector2(-2.6, 1.6)), village(Vector2.ZERO))
	for side in [-1.0, 1.0]:
		Build.box(sign, Vector3(0.12, 2.6, 0.12), Mat.pair(Pal.WOOD), Vector3(1.15 * side, 1.1, 0.0))
	Build.box(sign, Vector3(2.9, 1.0, 0.1), Mat.pair(Pal.DARK), Vector3(0.0, 2.1, 0.0))
	Build.box(sign, Vector3(2.76, 0.86, 0.13), Mat.pair(Pal.CREAM), Vector3(0.0, 2.1, 0.0))
	var words := Label3D.new()
	words.text = "KELKKAMÄKI\n↑ renkaalle"
	words.font_size = 80
	words.pixel_size = 0.0046
	words.line_spacing = -14.0
	words.modulate = Pal.COFFEE
	words.outline_size = 0
	words.double_sided = false
	words.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	words.position = Vector3(0.0, 2.1, -0.08)
	words.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	sign.add_child(words)
	Decor.solid_box(sign, Vector3(2.9, 2.6, 0.2), Vector3(0.0, 1.1, 0.0))

	sled = Sled.new()
	sled.name = "Sled"
	sled.world = self
	sled.station = Transform3D(planet.upright_basis(village(SLED_AT), toward), planet.ground_point(village(SLED_AT)))
	add_child(sled)

	stand(Campfire.new(), village(FIRE_AT), planet.plaza_dir)
	for at in [Vector2(3.4, -2.6), Vector2(-3.2, 3.0), Vector2(6.6, 8.6), Vector2(-5.4, -2.4)]:
		stand(Decor.lantern(), village(at), planet.plaza_dir)


func _build_red_nature(rng: RandomNumberGenerator) -> void:
	await _sprinkle(85, rng, func() -> Node3D: return _frosty_pine(rng), 9.0, 4.0, true)
	await rest()
	await _sprinkle(70, rng, func() -> Node3D: return _red_rock(rng), 8.0, 2.5, false)
	await rest()
	await _sprinkle(16, rng, func() -> Node3D: return snow_cat(), 6.0, 7.0, false)
	await rest()
	await _sprinkle(70, rng, func() -> Node3D:
		# A patch of snow, nearly flat.
		var patch := Node3D.new()
		var wide := rng.randf_range(0.9, 2.6)
		Build.sphere(patch, wide, Mat.pair(Pal.WHITE), Vector3(0.0, -0.03, 0.0), Vector3(1.0, 0.07, rng.randf_range(0.6, 1.0)), 14)
		Build.no_shadows(patch)
		return patch, 6.0, 4.5, false)
	await rest()
	var tuft_spots := _spots(1500, rng, 0.0, 1.2)
	await rest()
	_tufts_in(tuft_spots, Mat.cel(Color("f08a7c"), Color("c24a52")))
	await rest()


func _frosty_pine(rng: RandomNumberGenerator) -> Node3D:
	var t := Node3D.new()
	var s := rng.randf_range(0.85, 1.4)
	var needles := Mat.pair(Pal.PINE)
	var snow := Mat.pair(Pal.WHITE)
	Build.cylinder(t, 0.11, 0.17, 1.3 * s, Mat.pair(Pal.WOOD), Vector3(0.0, 0.5 * s, 0.0), Vector3.ZERO, 8)
	for layer in [[1.15, 1.5, 1.55], [0.9, 1.3, 2.4], [0.6, 1.1, 3.2]]:
		var wide: float = layer[0] * s
		var high: float = layer[1] * s
		Build.cylinder(t, 0.0, wide, high, needles, Vector3(0.0, layer[2] * s, 0.0), Vector3.ZERO, 9)
		# Snow on the upper half of every layer.
		Build.cylinder(t, 0.0, wide * 0.6, high * 0.52, snow, Vector3(0.0, layer[2] * s + high * 0.27, 0.0), Vector3.ZERO, 9)
	Decor.solid_cylinder(t, 0.3, 3.0)
	return t


func _red_rock(rng: RandomNumberGenerator) -> Node3D:
	var k := Node3D.new()
	var r := rng.randf_range(0.3, 0.8)
	var squash := Vector3(rng.randf_range(1.0, 1.4), rng.randf_range(0.6, 0.9), 1.0)
	Build.sphere(k, r, Mat.cel(Color("8f2a3a"), Color("6a1c2e")), Vector3(0.0, r * 0.3, 0.0), squash, 7)
	Build.sphere(k, r * 0.7, Mat.pair(Pal.WHITE), Vector3(0.0, r * 0.3 + r * squash.y * 0.52, 0.0), squash * Vector3(1.0, 0.75, 1.0), 7)
	return k


## A snowman with a cat's ears and whiskers.
static func snow_cat() -> Node3D:
	var c := Node3D.new()
	var snow := Mat.pair(Pal.WHITE)
	var dark := Mat.glow(Pal.COFFEE)
	Build.sphere(c, 0.45, snow, Vector3(0.0, 0.35, 0.0), Vector3(1.0, 0.9, 1.0), 12)
	Build.sphere(c, 0.32, snow, Vector3(0.0, 0.92, 0.0), Vector3.ONE, 12)
	Build.torus(c, 0.2, 0.31, Mat.pair(Pal.RED), Vector3(0.0, 0.7, 0.0))
	for side in [-1.0, 1.0]:
		Build.cylinder(c, 0.0, 0.13, 0.24, snow, Vector3(0.18 * side, 1.23, 0.0), Vector3(0.0, 0.0, -18.0 * side), 8)
		Build.sphere(c, 0.035, dark, Vector3(0.11 * side, 0.98, -0.29), Vector3.ONE, 6)
		for k in 2:
			Build.box(c, Vector3(0.2, 0.012, 0.012), dark, Vector3(0.24 * side, 0.88 - k * 0.05, -0.27), Vector3(0.0, 0.0, 8.0 * side * (1 - 2 * k)))
	Build.sphere(c, 0.03, Mat.pair(Pal.ROSE), Vector3(0.0, 0.91, -0.32), Vector3.ONE, 6)
	for y in [0.3, 0.5]:
		Build.sphere(c, 0.035, dark, Vector3(0.0, y, -0.42), Vector3.ONE, 6)
	return c


## True if a big thing may stand at `dir`: not at the landing place, the house
## or the station, and not by the water.
func is_free(dir: Vector3, from_day_plaza: float, _from_path: float) -> bool:
	if planet.arc(dir, village(house_at)) < House.SIZE + 1.5 or planet.arc(dir, village(SLED_AT)) < 7.0:
		return false
	if planet.arc(dir, village(FACTORY_AT)) < FACTORY_SIZE:
		return false
	if planet.arc(dir, village(FIRE_AT)) < 3.5 or planet.path_distance(dir) < 1.6:
		return false
	return planet.arc(dir, planet.plaza_dir) > from_day_plaza and planet.bank_distance(dir) > 1.4


func is_plantable(dir: Vector3, _from_path: float) -> bool:
	return planet.bank_distance(dir) > 0.4 and planet.path_distance(dir) > 1.0
