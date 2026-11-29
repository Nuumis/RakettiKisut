extends Node3D
## The night town, on the far side of the planet where it is always dark: the
## night kiosk, the campfire (scripts/campfire.gd), five cottages with shining
## windows, lantern posts that really light the ground, strings of little bulbs,
## and pines, bushes and benches round about.
##
## world.gd creates this, sets `world` and adds it; everything is built once in
## _ready(). Places are written in night-town metres from the middle of the
## plaza: x is east (+) or west (-), y is toward the railway station (+) or
## away from it, toward the kiosk (-).

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Decor := preload("res://scripts/decor.gd")
const Shop := preload("res://scripts/shop.gd")
const Campfire := preload("res://scripts/night_campfire.gd")

## The light of a lantern: its colour, how bright it is, and how far it reaches in metres.
const LAMP_COLOR := Color(1.0, 0.72, 0.4)
const LAMP_ENERGY := 1.7
const LAMP_RANGE := 3.9
## Below zero gives the pool of light a crisp edge, like the rest of the game's shading.
const LAMP_FALLOFF := -0.5

## Cottage roofs: how steep they are in degrees, how thick, and how far they
## stick out past the walls.
const ROOF_PITCH := 40.0
const ROOF_THICK := 0.16
const EAVE := 0.35
## How far walls and footings reach below the ground. The ground curves away
## under a wide house, and without this a gap would show under its corners.
const SINK := 0.35

## Room that must be left free, in metres: to either side of the middle of a
## path, all round the railway station (another part of the game builds it),
## and to either side of the middle of the railway. The round plaza is kept
## free too, apart from the campfire and its seats.
const PATH_CLEARANCE := 0.8
const STATION_CLEARANCE := 8.0
const TRACK_CLEARANCE := 3.5
## For whoever changes the layout: set this to true and every single thing
## placed here is checked against the rules above when the game starts, with a
## line printed for each one that breaks them.
const CHECK_LAYOUT := false

## Set by world.gd before this is added to the world.
var world

var _rng := RandomNumberGenerator.new()
## The shape of one puff of chimney smoke, and how it swells and fades; made when first needed.
var _puff: SphereMesh
var _puff_size: Curve
## Everything put down, as [name, place, radius in metres], for the layout check.
var _placed: Array = []


func _ready() -> void:
	_rng.seed = 2611
	_build_kiosk()
	_build_campfire()
	_build_cottages()
	_build_path_lanterns()
	_build_benches()
	_build_greenery()
	if CHECK_LAYOUT:
		_check_layout()


## Turns night-town metres into a place on the planet.
func _at(metres: Vector2) -> Vector3:
	return world.night(metres)


## Stands something on the ground at `spot` (a place, or any point above it)
## with its front turned toward the place `toward`.
func _stand(node: Node3D, spot: Vector3, toward: Vector3) -> void:
	world.stand(node, spot.normalized(), toward)
	_no_shadows(node)


## The sun never reaches this side of the planet, so nothing here ever throws
## a shadow. Saying so spares the game about a third of its drawing work in town.
func _no_shadows(node: Node3D) -> void:
	Build.no_shadows(node)


# ------------------------------------------------------------ kiosk and campfire

func _build_kiosk() -> void:
	var shop := Shop.new()
	shop.kind = "night"
	_stand(shop, _at(world.NIGHT_KIOSK_AT), _at(Vector2.ZERO))
	shop.keeper.look_target = world.player
	world.shops["night"] = shop


func _build_campfire() -> void:
	var fire := Campfire.new()
	fire.name = "Campfire"
	# Its front is toward the kiosk, so its three seats leave both paths open.
	_stand(fire, _at(world.CAMPFIRE_AT), _at(world.NIGHT_KIOSK_AT))


# ------------------------------------------------------------ cottages

func _build_cottages() -> void:
	# One line per cottage:
	#   at       where it stands
	#   size     how wide it is across the front, how high its walls are, how deep it is
	#   walls    wall colours
	#   roof     roof colours
	#   door     how far right of the middle the door is (0 = in the middle, a window each side)
	#   chimney  which side of the roof the chimney is on: -1 left, 1 right
	#   lamp     where its lantern stands: metres right of the middle, metres out from the front wall
	var plans := [
		{"at": Vector2(-6.95, -4.9), "size": Vector3(3.8, 2.2, 3.2), "walls": Pal.CREAM, "roof": Pal.RED,
				"door": 0.75, "chimney": -1.0, "lamp": Vector2(1.75, 1.0)},
		{"at": Vector2(-8.3, 3.5), "size": Vector3(4.2, 2.3, 3.3), "walls": Pal.SAND, "roof": Pal.PLUM,
				"door": 0.0, "chimney": 1.0, "lamp": Vector2(1.95, 1.0)},
		{"at": Vector2(7.0, -5.35), "size": Vector3(4.0, 2.2, 3.2), "walls": Pal.SAND, "roof": Pal.LEAF,
				"door": -0.8, "chimney": 1.0, "lamp": Vector2(-1.85, 1.0)},
		{"at": Vector2(9.05, 2.2), "size": Vector3(3.6, 2.1, 3.0), "walls": Pal.CREAM, "roof": Pal.RED,
				"door": 0.7, "chimney": -1.0, "lamp": Vector2(-1.65, 1.0)},
		{"at": Vector2(-4.9, -12.7), "size": Vector3(3.6, 2.2, 3.0), "walls": Pal.CREAM, "roof": Pal.DARK,
				"door": -0.7, "chimney": 1.0, "lamp": Vector2(-1.65, 1.0)},
	]
	var plaza := _at(Vector2.ZERO)
	for plan: Dictionary in plans:
		var size: Vector3 = plan["size"]
		var lamp: Vector2 = plan["lamp"]
		var door: float = plan["door"]
		var house := _cottage(size, plan["walls"], plan["roof"], door, plan["chimney"])
		_stand(house, _at(plan["at"]), plaza)
		# The corners of its roof and the middles of its sides, for the layout check.
		for x: float in [-1.0, 0.0, 1.0]:
			for z: float in [-1.0, 0.0, 1.0]:
				_note("cottage", house.transform * Vector3(x * (size.x * 0.5 + EAVE), 0.0, z * (size.z * 0.5 + EAVE)), 0.0)

		# A lantern out in front, and greenery: two pines behind and a bush by a front corner.
		_lantern(house.transform * Vector3(lamp.x, 0.0, -size.z * 0.5 - lamp.y), plaza)
		var back := size.z * 0.5 + 2.7
		_pine(house.transform * Vector3(_rng.randf_range(-1.9, -0.9), 0.0, back + _rng.randf_range(0.0, 0.8)))
		_pine(house.transform * Vector3(_rng.randf_range(0.9, 1.9), 0.0, back + _rng.randf_range(0.6, 1.6)))
		var far_side := -signf(lamp.x)
		_bush(house.transform * Vector3(far_side * (size.x * 0.5 + 0.75), 0.0, -size.z * 0.5 + 0.5))


## One cottage, standing on its own origin with its door toward -Z. Nobody can go in.
## `size` is its width across the front, the height of its walls and its depth.
## `door_x` is how far right of the middle the door is; `chimney_side` is -1 or 1.
func _cottage(size: Vector3, wall_colors: Array, roof_colors: Array, door_x: float,
		chimney_side: float) -> Node3D:
	var house := Node3D.new()
	var wall := Mat.pair(wall_colors)
	var roof := Mat.pair(roof_colors)
	var dark := Mat.pair(Pal.DARK)
	var stone := Mat.pair(Pal.ROCK)
	var half_w := size.x * 0.5
	var half_d := size.z * 0.5
	var wall_h := size.y
	var front := -half_d
	var pitch := deg_to_rad(ROOF_PITCH)
	# How far the ridge of the roof is above the top of the walls.
	var rise := half_w * tan(pitch)

	# A stone footing and the walls. Both go down into the ground (see SINK).
	Build.box(house, Vector3(size.x + 0.12, 0.22 + SINK, size.z + 0.12), stone, Vector3(0.0, (0.22 - SINK) * 0.5, 0.0))
	Build.box(house, Vector3(size.x, wall_h + SINK, size.z), wall, Vector3(0.0, (wall_h - SINK) * 0.5, 0.0))

	# The triangle of wall under the roof, front and back.
	var gable := PrismMesh.new()
	gable.size = Vector3(size.x, rise, size.z)
	Build.add(house, gable, wall, Vector3(0.0, wall_h + rise * 0.5, 0.0))

	# The roof: two sloping slabs that meet at the ridge, with a beam along the join.
	var slope := (half_w + EAVE) / cos(pitch)
	for side: float in [-1.0, 1.0]:
		var middle := Vector3(side * (half_w + EAVE) * 0.5, wall_h + (half_w - EAVE) * tan(pitch) * 0.5, 0.0)
		var outward := Vector3(side * sin(pitch), cos(pitch), 0.0)
		Build.box(house, Vector3(slope, ROOF_THICK, size.z + EAVE * 2.0), roof,
				middle + outward * ROOF_THICK * 0.5, Vector3(0.0, 0.0, -side * ROOF_PITCH))
	Build.box(house, Vector3(0.26, 0.26, size.z + EAVE * 2.0 + 0.08), dark,
			Vector3(0.0, wall_h + rise + ROOF_THICK * 0.75, 0.0), Vector3(0.0, 0.0, 45.0))

	# The door: a dark frame, the door itself, a shining knob and a stone step.
	Build.box(house, Vector3(1.04, 1.8, 0.14), dark, Vector3(door_x, 0.86, front - 0.05))
	Build.box(house, Vector3(0.84, 1.66, 0.12), Mat.pair(Pal.WOOD), Vector3(door_x, 0.81, front - 0.08))
	Build.sphere(house, 0.05, Mat.glow(Pal.GOLD), Vector3(door_x + 0.27, 0.84, front - 0.16), Vector3.ONE, 6)
	Build.box(house, Vector3(1.3, 0.12 + SINK, 0.5), stone, Vector3(door_x, (0.12 - SINK) * 0.5, front - 0.3))

	# Shining windows: beside the door (with shutters the colour of the roof),
	# one in each side wall and the back wall, and a small one up under the roof.
	if absf(door_x) < 0.1:
		for side: float in [-1.0, 1.0]:
			_window(house, Vector3(side * (half_w - 0.74), 1.25, front), Vector3.FORWARD, 0.62, 0.72, roof)
	else:
		_window(house, Vector3(-signf(door_x) * (half_w - 1.02), 1.25, front), Vector3.FORWARD, 0.9, 0.72, roof)
	for side: float in [-1.0, 1.0]:
		_window(house, Vector3(side * half_w, 1.3, 0.15), Vector3(side, 0.0, 0.0), 0.8, 0.66, null)
	_window(house, Vector3(-chimney_side * half_w * 0.3, 1.3, half_d), Vector3.BACK, 0.8, 0.66, null)
	var attic := Vector3(0.0, wall_h + rise * 0.4, front)
	Build.box(house, Vector3(0.5, 0.5, 0.08), dark, attic + Vector3(0.0, 0.0, -0.02), Vector3(0.0, 0.0, 45.0))
	Build.box(house, Vector3(0.36, 0.36, 0.08), Mat.glow(Pal.GOLD), attic + Vector3(0.0, 0.0, -0.04), Vector3(0.0, 0.0, 45.0))

	# The chimney, toward the back on one side of the roof, with a dark cap.
	var chimney := Vector3(chimney_side * half_w * 0.52, 0.0, half_d * 0.35)
	var top := wall_h + rise + 0.35
	var bottom := wall_h + rise * 0.3
	Build.box(house, Vector3(0.52, top - bottom, 0.52), stone, chimney + Vector3(0.0, (top + bottom) * 0.5, 0.0))
	Build.box(house, Vector3(0.64, 0.1, 0.64), dark, chimney + Vector3(0.0, top + 0.05, 0.0))
	house.add_child(_smoke(chimney + Vector3(0.0, top + 0.2, 0.0)))

	# Solid walls, and a solid roof to land on should she ever jump that high.
	Decor.solid_box(house, Vector3(size.x, wall_h + 0.6, size.z), Vector3(0.0, wall_h * 0.5 - 0.3, 0.0))
	var skin := ROOF_THICK / cos(pitch)
	var eave_x := half_w + EAVE
	var eave_y := wall_h - EAVE * tan(pitch) + skin
	var eave_z := half_d + EAVE
	var roof_shape := ConvexPolygonShape3D.new()
	roof_shape.points = PackedVector3Array([
		Vector3(-eave_x, eave_y, -eave_z), Vector3(eave_x, eave_y, -eave_z),
		Vector3(-eave_x, eave_y, eave_z), Vector3(eave_x, eave_y, eave_z),
		Vector3(0.0, wall_h + rise + skin, -eave_z), Vector3(0.0, wall_h + rise + skin, eave_z),
	])
	var shape := CollisionShape3D.new()
	shape.shape = roof_shape
	var body := StaticBody3D.new()
	body.add_child(shape)
	house.add_child(body)
	return house


## A thin thread of smoke puffs rising from a chimney top at `at`.
func _smoke(at: Vector3) -> CPUParticles3D:
	if _puff == null:
		# One small ball shared by every chimney, and how a puff swells and fades.
		_puff = SphereMesh.new()
		_puff.radius = 0.17
		_puff.height = 0.34
		_puff.radial_segments = 7
		_puff.rings = 4
		_puff_size = Curve.new()
		_puff_size.add_point(Vector2(0.0, 0.35))
		_puff_size.add_point(Vector2(0.35, 1.0))
		_puff_size.add_point(Vector2(1.0, 0.0))
	var smoke := CPUParticles3D.new()
	smoke.mesh = _puff
	smoke.material_override = Mat.pair(Pal.WHITE)
	smoke.amount = 5
	smoke.lifetime = 4.5
	smoke.preprocess = 4.5
	# "Local" keeps up meaning away from the planet, wherever the cottage stands.
	smoke.local_coords = true
	smoke.direction = Vector3.UP
	smoke.spread = 9.0
	smoke.gravity = Vector3.ZERO
	smoke.initial_velocity_min = 0.3
	smoke.initial_velocity_max = 0.42
	smoke.scale_amount_min = 0.8
	smoke.scale_amount_max = 1.15
	smoke.scale_amount_curve = _puff_size
	smoke.position = at
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return smoke


## A shining window on a wall of `house`. `at` is its middle on the wall and
## `out` is the way the wall faces. `shutters` is what the shutters and sill
## beside it are made of, or null for a plain window.
func _window(house: Node3D, at: Vector3, out: Vector3, wide: float, tall: float, shutters: Material) -> void:
	var dark := Mat.pair(Pal.DARK)
	var turn := Vector3(0.0, 90.0 if absf(out.x) > 0.5 else 0.0, 0.0)
	Build.box(house, Vector3(wide + 0.16, tall + 0.16, 0.08), dark, at + out * 0.02, turn)
	Build.box(house, Vector3(wide, tall, 0.08), Mat.glow(Pal.GOLD), at + out * 0.04, turn)
	# Two thin bars make four panes.
	Build.box(house, Vector3(0.06, tall, 0.06), dark, at + out * 0.07, turn)
	Build.box(house, Vector3(wide, 0.06, 0.06), dark, at + out * 0.07, turn)
	if shutters == null:
		return
	var along := out.cross(Vector3.UP)
	for side: float in [-1.0, 1.0]:
		Build.box(house, Vector3(0.24, tall + 0.12, 0.06), shutters,
				at + along * side * (wide * 0.5 + 0.21) + out * 0.03, turn)
	Build.box(house, Vector3(wide + 0.7, 0.07, 0.18), Mat.pair(Pal.WOOD),
			at + Vector3(0.0, -tall * 0.5 - 0.12, 0.0) + out * 0.08, turn)


# ------------------------------------------------------------ lanterns and bulbs

## A lantern post with a real warm light in it, at `spot` (a place, or any
## point above it), with its lamp hanging on the side toward `toward`.
func _lantern(spot: Vector3, toward: Vector3) -> Node3D:
	var post := Decor.lantern()
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.0, 1.9, -0.45)
	lamp.light_color = LAMP_COLOR
	lamp.light_energy = LAMP_ENERGY
	lamp.omni_range = LAMP_RANGE
	lamp.omni_attenuation = LAMP_FALLOFF
	lamp.shadow_enabled = false
	post.add_child(lamp)
	_stand(post, spot, toward)
	_note("lantern", spot, 0.15)
	return post


func _build_path_lanterns() -> void:
	var plaza := _at(Vector2.ZERO)
	# One each side of the way to the kiosk.
	var shopfront: Array[Node3D] = []
	for x: float in [-2.75, 2.75]:
		shopfront.append(_lantern(_at(Vector2(x, -5.5)), plaza))
	_bulb_string(shopfront[0].transform * Vector3(0.0, 2.3, 0.0), shopfront[1].transform * Vector3(0.0, 2.3, 0.0), 15, 0.4)
	# One each side of the path to the station, where it leaves the plaza, with
	# a string of little bulbs hung between their tops like a gateway.
	var gate: Array[Node3D] = []
	for x: float in [-1.45, 1.45]:
		gate.append(_lantern(_at(Vector2(x, 5.8)), plaza))
	_bulb_string(gate[0].transform * Vector3(0.0, 2.3, 0.0), gate[1].transform * Vector3(0.0, 2.3, 0.0), 11, 0.45)


## A string of `count` small glowing bulbs hanging between two points. The
## wire is one batch and each colour of bulb is one batch, so the whole string
## costs four things to draw however long it is.
func _bulb_string(from: Vector3, to: Vector3, count: int, sag: float) -> void:
	var down := -((from + to) * 0.5).normalized()
	# The wire hangs in a curve; these are the points along it, ends included.
	var points: Array[Vector3] = []
	for i in count + 2:
		var t := float(i) / float(count + 1)
		points.append(from.lerp(to, t) + down * sag * 4.0 * t * (1.0 - t))

	var thread := CylinderMesh.new()
	thread.top_radius = 0.012
	thread.bottom_radius = 0.012
	thread.height = 1.0
	thread.radial_segments = 4
	thread.rings = 1
	var wire := MultiMesh.new()
	wire.transform_format = MultiMesh.TRANSFORM_3D
	wire.mesh = thread
	wire.instance_count = points.size() - 1
	for i in points.size() - 1:
		# Each piece of wire is the thin cylinder stretched from one point to the next.
		var along := points[i + 1] - points[i]
		var x := along.cross(down).normalized()
		var z := x.cross(along).normalized()
		wire.set_instance_transform(i, Transform3D(Basis(x, along, z), (points[i] + points[i + 1]) * 0.5))
	_batch(wire, Mat.pair(Pal.DARK))

	var ball := SphereMesh.new()
	ball.radius = 0.07
	ball.height = 0.14
	ball.radial_segments = 8
	ball.rings = 4
	var colors := [Pal.GOLD, Pal.LEMON, Pal.ROSE[0]]
	for c in colors.size():
		var mine: Array[Vector3] = []
		for i in range(1, count + 1):
			if i % colors.size() == c:
				mine.append(points[i] + down * 0.07)
		var bulbs := MultiMesh.new()
		bulbs.transform_format = MultiMesh.TRANSFORM_3D
		bulbs.mesh = ball
		bulbs.instance_count = mine.size()
		for i in mine.size():
			bulbs.set_instance_transform(i, Transform3D(Basis.IDENTITY, mine[i]))
		_batch(bulbs, Mat.glow(colors[c]))


func _batch(batch: MultiMesh, mat: Material) -> void:
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = batch
	instance.material_override = mat
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


# ------------------------------------------------------------ benches and greenery

func _build_benches() -> void:
	# Just outside the plaza on either side, looking at the fire.
	for at: Vector2 in [Vector2(-5.25, -0.1), Vector2(5.25, -0.5)]:
		_stand(Decor.bench(), _at(at), _at(Vector2.ZERO))
		_note("bench", _at(at), 0.85)


func _build_greenery() -> void:
	# Pines that fill the gaps between the cottages' own trees, so the town sits in a clearing.
	for at: Vector2 in [
		Vector2(2.6, -11.6), Vector2(5.6, -10.4), Vector2(1.2, -13.9), Vector2(4.4, -13.3),
		Vector2(11.8, -0.6), Vector2(9.0, 8.4), Vector2(-8.8, 8.4), Vector2(-11.4, -1.2),
	]:
		_pine(_at(at))
	# Bushes beside the kiosk and where the station path leaves the plaza.
	for at: Vector2 in [Vector2(-3.0, -7.5), Vector2(3.1, -7.3), Vector2(-2.9, 5.2)]:
		_bush(_at(at))


func _pine(spot: Vector3) -> void:
	var tree := Decor.pine(_rng)
	world.scatter(tree, spot.normalized(), _rng.randf() * TAU, _rng.randf_range(0.9, 1.15))
	_no_shadows(tree)
	_note("pine", spot, 1.4)


func _bush(spot: Vector3) -> void:
	var bush := Decor.bush(_rng)
	world.scatter(bush, spot.normalized(), _rng.randf() * TAU, _rng.randf_range(0.9, 1.2))
	_no_shadows(bush)
	_note("bush", spot, 0.7)


# ------------------------------------------------------------ layout check

func _note(what: String, spot: Vector3, radius: float) -> void:
	_placed.append([what, spot.normalized(), radius])


## Prints every placed thing that is on the plaza or a path, too near the
## station or too near the railway. Only runs when CHECK_LAYOUT is true.
func _check_layout() -> void:
	var plaza := _at(Vector2.ZERO)
	var station := _at(world.STATION_AT)
	var kiosk_end: Vector2 = world.NIGHT_KIOSK_AT - world.NIGHT_KIOSK_AT.normalized() * 2.2
	var station_end: Vector2 = world.STATION_AT - world.STATION_AT.normalized() * 2.2
	var wrong := 0
	for entry: Array in _placed:
		var what: String = entry[0]
		var spot: Vector3 = entry[1]
		var radius: float = entry[2]
		var metres := _metres(spot)
		var from_plaza: float = world.planet.arc(spot, plaza) - radius - world.NIGHT_PLAZA_RADIUS
		var from_path := minf(_to_piece(metres, Vector2.ZERO, kiosk_end), _to_piece(metres, Vector2.ZERO, station_end)) \
				- radius - PATH_CLEARANCE
		var from_station: float = world.planet.arc(spot, station) - radius - STATION_CLEARANCE
		var from_track: float = world.planet.track_distance(spot) - radius - TRACK_CLEARANCE
		for rule: Array in [["plaza", from_plaza], ["path", from_path], ["station", from_station], ["railway", from_track]]:
			var room: float = rule[1]
			if room < 0.0:
				wrong += 1
				print("NIGHT TOWN LAYOUT: %s at (%.1f, %.1f) is %.2f m too close to the %s" % [
						what, metres.x, metres.y, -room, rule[0]])
	print("NIGHT TOWN LAYOUT: %d things checked, %d too close to something" % [_placed.size(), wrong])


## The opposite of _at(): a place on the planet as night-town metres.
func _metres(spot: Vector3) -> Vector2:
	var plaza := _at(Vector2.ZERO)
	var east := _at(Vector2(1.0, 0.0)) - plaza
	var south := _at(Vector2(0.0, 1.0)) - plaza
	var away: float = world.planet.arc(spot, plaza)
	var flat := spot - plaza * spot.dot(plaza)
	if flat.length() < 0.0001:
		return Vector2.ZERO
	flat = flat.normalized()
	return Vector2(flat.dot(east.normalized()), flat.dot(south.normalized())) * away


## Distance from point p to the straight piece from a to b, all in night-town metres.
func _to_piece(p: Vector2, a: Vector2, b: Vector2) -> float:
	var along := b - a
	var t := clampf((p - a).dot(along) / along.length_squared(), 0.0, 1.0)
	return p.distance_to(a + along * t)
