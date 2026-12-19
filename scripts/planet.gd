extends StaticBody3D
## The little round planet. It builds its own ground and water, and answers
## questions like "where is the ground over there?" and "is that water?".
##
## A place on the planet is described by a direction: an arrow of length 1
## pointing from the planet's centre out to that place. The centre of the
## planet she is on is the centre of everything (0, 0, 0); see space.gd for how
## the other planets wait their turn.
##
## One planet is a cube with rounded edges (cube_edge). There "up" is not away
## from the middle but straight away from the side she is on, and it turns
## smoothly as she walks over an edge. So ask up() which way is up, and use
## the direction from the middle only for saying where something is.
##
## The shape of the ground is one sum, height(): a smooth ball, plus rolling
## hills away from the towns, minus whatever has been scooped out for the pond,
## the other pools and the river. The water is a slightly smaller ball hidden
## inside the planet; it shows wherever the ground is scooped out below it.
## shaders/shapes.gdshaderinc repeats the scooping sums so the picture matches.

const Pal := preload("res://scripts/pal.gd")
const GROUND_SHADER := preload("res://shaders/ground.gdshader")
const WATER_SHADER := preload("res://shaders/water.gdshader")

## How big most of the planets are, in metres from the middle to the ground. A
## planet can be bigger: see ground_radius.
const RADIUS := 40.0
## How far the water level lies below the smooth ball, everywhere.
const WATER_DROP := 0.35
const WATER_LEVEL := RADIUS - WATER_DROP
## Ground detail: squares along each side of the six patches a ball of that size is made of.
const CELLS := 88
const MAX_PATHS := 16
const MAX_RIVER := 24
const MAX_POOLS := 10
const MAX_PLAZAS := 4
const PATH_HALF_WIDTH := 0.8
## How wide the slope from an island's beach down to the sea bed is, in metres.
const SEA_SLOPE := 5.0
## The bottom of a crater lies this high. (Lower than -WATER_DROP would show the water.)
const CRATER_FLOOR := -0.2

# ---- Set all of these before adding the planet to the world. ----

## How far the smooth ball of ground is from the planet's middle, and the water
## level inside it. Code that works on every planet asks these, not ground_radius.
var ground_radius := RADIUS
var water_level: float:
	get:
		return ground_radius - WATER_DROP

## More than 0 makes the planet a cube: how round its edges are, in metres. Then
## `ground_radius` is how far the sides are from the middle. A cube has no hills and no water.
var cube_edge := 0.0
## The planet she is on, for up(). space.gd sets it.
static var under: Node3D = null


## Middle of the first town. Its positions are measured from here, in metres:
## x is east (+) or west (-), y is south (+) or north (-).
var plaza_dir := Vector3.UP
var plaza_east := Vector3.RIGHT
var plaza_south := Vector3.BACK

## If set, this gives how many metres a place is from a strip of ground that is
## kept smooth, e.g. under a race track; less than 0 is on it.
var flat_strip := Callable()

## Places where the ground is kept smooth (the towns): [direction, radius in metres] each.
## Everywhere else there are rolling hills.
var flat_spots: Array = []

## Which hills this planet has, and how high the highest are, in metres.
var hill_seed := 11
var hill_height := 2.6

## Craters, as [direction, radius of the rim, how high the rim is] each: a round
## hollow with a raised edge. The bottom stays above the water, so it is dry.
var craters: Array = []
## How strongly the planet pulls things down: 1 is as at home, less makes her
## jump higher and fall slower.
var pull := 1.0

## A planet can be all sea except for one round island. Give the island's
## middle, how far from it the beach begins to slope into the sea (0 means there
## is no sea), and how deep the sea is.
var island_dir := Vector3.UP
var island_radius := 0.0
var sea_depth := 2.6

## The fishing pond: where, how far from its middle to the top of its bank, and
## how deep. Radius 0 means there is no pond.
var pond_dir := Vector3.UP
var pond_radius := 5.6
var pond_depth := 1.5
## More pools and lakes, as [direction, radius, depth, kind] each. The kind
## ("pond", "lake", "night" ...) decides which fish live there.
var extra_pools: Array = []

## The main river, as the chain of places it flows through.
var river_course: Array[Vector3] = []
## More rivers, as [chain of places, kind] each.
var more_rivers: Array = []
## From the middle of the river to the top of its bank, how wide the sloping bank is, and how deep.
var river_half_width := 2.8
var river_bank := 2.0
var river_depth := 1.1

## The train track is the circle of all places at right angles to this arrow.
## Leave it at zero for no track. `track_start` is the place on it where angle 0 is.
var track_axis := Vector3.ZERO
var track_start := Vector3.UP
## The same for a second line that runs high above the ground (bridge_train.gd).
var high_axis := Vector3.ZERO
var high_start := Vector3.UP
## Half the width of the flat strip the track runs on.
var track_half_width := 2.4

var ground_material: ShaderMaterial
var water_material: ShaderMaterial

var _noise := FastNoiseLite.new()
var _pools: Array = []    # [direction, radius, bank width, depth]
var _river: Array = []    # [a, b, n] for each straight piece of every river
var _river_kinds: Array[String] = []  # the kind of water of each piece
var _wet_centre := Vector3.UP  # all water lies within _wet_reach of this place
var _wet_reach := -1.0         # as a cosine; -1 means "anywhere"
var _paths: Array = []    # [a, b, n]
var _plazas: Array = []   # [direction, radius]
var _ripple_age := 100.0
## The waves on the sea, if there are any (waves.gd).
var waves: Node3D


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_noise.seed = hill_seed
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 1.0
	_noise.fractal_octaves = 2
	_prepare_water()
	_build_ground()
	_build_water()
	if cube_edge > 0.0:
		get_node("Water").queue_free()  # (its corners would show the ball)


func _process(delta: float) -> void:
	if _ripple_age < 3.0:
		_ripple_age += delta
		water_material.set_shader_parameter("ripple_age", _ripple_age)


## Starts a ring of ripples spreading on the water from `point` (anywhere in
## space; the ring appears where the water surface is nearest).
func splash(point: Vector3) -> void:
	_ripple_age = 0.0
	water_material.set_shader_parameter("ripple_pos", point.normalized() * water_level)
	water_material.set_shader_parameter("ripple_age", 0.0)


# ------------------------------------------------------------ questions

## Which way is up at `point`, on the planet she is on.
static func up(point: Vector3) -> Vector3:
	return under.up_at(point) if is_instance_valid(under) and under.cube_edge > 0.0 else point.normalized()


## Which way is up at `point`, seen from the middle of this planet.
func up_at(point: Vector3) -> Vector3:
	if cube_edge <= 0.0:
		return point.normalized()
	var inner := ground_radius - cube_edge
	var out := (point.abs() - Vector3.ONE * inner).max(Vector3.ZERO)
	if out == Vector3.ZERO:
		out[point.abs().max_axis_index()] = 1.0  # deep inside
	return (out * point.sign()).normalized()


## How high `point` is above the smooth ball (or the cube), in metres.
func high(point: Vector3) -> float:
	if cube_edge <= 0.0:
		return point.length() - ground_radius
	var out := point.abs() - Vector3.ONE * (ground_radius - cube_edge)
	return out.max(Vector3.ZERO).length() + minf(out[out.max_axis_index()], 0.0) - cube_edge


## The place on the ground straight below `point`, as a direction from the middle.
func beneath(point: Vector3) -> Vector3:
	return (point - up_at(point) * high(point)).normalized() if cube_edge > 0.0 else point.normalized()


## How high `point` is above the ground itself.
func over_ground(point: Vector3) -> float:
	return high(point) if cube_edge > 0.0 else point.length() - height(point.normalized())


## How far the cube reaches in this direction: to a flat side, a rounded edge or a corner.
func _cube_height(dir: Vector3) -> float:
	var a := dir.abs()
	var parts := [a.x, a.y, a.z]
	parts.sort()
	var inner := ground_radius - cube_edge
	var flat: float = ground_radius / parts[2]
	if parts[1] * flat <= inner:
		return flat
	var far := 0.0
	for count in [2, 3]:
		var sum := 0.0
		var squares := 0.0
		for k: int in count:
			sum += parts[2 - k]
			squares += parts[2 - k] * parts[2 - k]
		far = (inner * sum + sqrt(maxf(0.0, inner * inner * sum * sum - squares * (count * inner * inner - cube_edge * cube_edge)))) / squares
		if count == 2 and parts[0] * far <= inner:
			break
	return far


## How far the ground is from the planet's centre in this direction.
func height(dir: Vector3) -> float:
	if cube_edge > 0.0:
		return _cube_height(dir)
	return ground_radius + _hills(dir) + _craters(dir) - scoop(dir)


## How deep the ground has been scooped out here for a pool or the river, in metres.
func scoop(dir: Vector3) -> float:
	if dir.dot(_wet_centre) < _wet_reach:
		return 0.0
	var deepest := 0.0
	if island_radius > 0.0:
		deepest = sea_depth * smoothstep(island_radius, island_radius + SEA_SLOPE, (dir - island_dir).length() * ground_radius)
	for pool in _pools:
		var centre: Vector3 = pool[0]
		var radius: float = pool[1]
		var from_middle := (dir - centre).length() * ground_radius
		if from_middle < radius:
			var bank: float = pool[2]
			var depth: float = pool[3]
			deepest = maxf(deepest, depth * (1.0 - smoothstep(radius - bank, radius, from_middle)))
	if not _river.is_empty():
		var from_river := river_distance(dir)
		if from_river < river_half_width:
			deepest = maxf(deepest, river_depth * (1.0 - smoothstep(
					river_half_width - river_bank, river_half_width, from_river)))
	return deepest


## What kind of water is here ("pond", "river", "lake", "night" ...), or ""
## on dry land. Fish are chosen by this.
func water_kind(dir: Vector3) -> String:
	if not is_water(dir):
		return ""
	for pool in _pools:
		var radius: float = pool[1]
		if (dir - pool[0]).length() * ground_radius < radius:
			return pool[4]
	if island_radius > 0.0:
		return "sea"
	var best := 1000.0
	var kind := ""
	for i in _river.size():
		var piece: Array = _river[i]
		var d := _piece_distance(dir, piece[0], piece[1], piece[2])
		if d < best:
			best = d
			kind = _river_kinds[i]
	return kind


## How deep the water is here, in metres. Zero means dry land.
func water_depth(dir: Vector3) -> float:
	return maxf(0.0, scoop(dir) - WATER_DROP)


## How high the waves lift the water above its usual level at `dir`, in metres.
func swell(dir: Vector3) -> float:
	return waves.swell(dir) if waves != null else 0.0


func is_water(dir: Vector3) -> bool:
	return scoop(dir) > WATER_DROP + 0.02


## Distance in metres to the middle of the river (1000 if there is none nearby).
func river_distance(dir: Vector3) -> float:
	var best := 1000.0
	for piece in _river:
		best = minf(best, _piece_distance(dir, piece[0], piece[1], piece[2]))
	return best


## Distance in metres to the top of the nearest bank of a pool or the river.
## Negative means inside the bank, on the slope or in the water.
func bank_distance(dir: Vector3) -> float:
	var best := 1000.0
	if dir.dot(_wet_centre) < _wet_reach:
		return best
	if island_radius > 0.0:
		best = island_radius - (dir - island_dir).length() * ground_radius
	for pool in _pools:
		var radius: float = pool[1]
		best = minf(best, (dir - pool[0]).length() * ground_radius - radius)
	if not _river.is_empty():
		best = minf(best, river_distance(dir) - river_half_width)
	return best


## Distance in metres to the middle of the train track (1000 if there is none).
func track_distance(dir: Vector3) -> float:
	if track_axis == Vector3.ZERO:
		return 1000.0
	return absf(dir.dot(track_axis)) * ground_radius


## Distance in metres to the place right under the high line (1000 if there is none).
func high_distance(dir: Vector3) -> float:
	return absf(dir.dot(high_axis)) * ground_radius if high_axis != Vector3.ZERO else 1000.0


## The place on the track at `angle` radians along it from track_start, going east.
func track_dir(angle: float) -> Vector3:
	return (track_start * cos(angle) + track_axis.cross(track_start) * sin(angle)).normalized()


## The way the track runs at that place (the direction a train travels).
func track_forward(angle: float) -> Vector3:
	return (track_axis.cross(track_start) * cos(angle) - track_start * sin(angle)).normalized()


## Distance along the ground between two directions, in metres.
func arc(a: Vector3, b: Vector3) -> float:
	if cube_edge > 0.0:
		return ground_point(a).distance_to(ground_point(b))
	return ground_radius * a.angle_to(b)


## The point on the ground in this direction.
func ground_point(dir: Vector3) -> Vector3:
	var d := dir.normalized()
	return d * height(d)


## Turns a first-town position (metres east and south of the plaza) into a direction.
func plaza_to_dir(at: Vector2) -> Vector3:
	return offset_dir(plaza_dir, plaza_east, plaza_south, at)


## The direction `at` metres away from `centre`, measured along the two given
## ground directions (which must be at right angles to `centre` and each other).
func offset_dir(centre: Vector3, east: Vector3, south: Vector3, at: Vector2) -> Vector3:
	var distance := at.length()
	if distance < 0.001:
		return centre
	if cube_edge > 0.0:
		var from := ground_point(centre)
		var out := up_at(from)
		var x := (east - out * east.dot(out)).normalized()
		var y := (south - out * south.dot(out) - x * south.dot(x)).normalized()
		return (from + x * at.x + y * at.y).normalized()
	var along := (east * at.x + south * at.y) / distance
	var angle := distance / ground_radius
	return (centre * cos(angle) + along * sin(angle)).normalized()


## A rotation that stands something upright at `dir` with its front (-Z)
## turned toward the place `toward`.
func upright_basis(dir: Vector3, toward: Vector3) -> Basis:
	if cube_edge > 0.0:
		var from := ground_point(dir)
		var out := up_at(from)
		var ahead := (ground_point(toward) if toward.length() > 0.001 else Vector3.ZERO) - from
		ahead -= out * ahead.dot(out)
		if ahead.length() < 0.01:
			ahead = out.cross(Vector3.RIGHT if absf(out.x) < 0.7 else Vector3.UP)
		return Basis.looking_at(ahead.normalized(), out)
	var forward := toward - dir * toward.dot(dir)
	if forward.length() < 0.001:
		forward = dir.cross(Vector3.RIGHT)
		if forward.length() < 0.001:
			forward = dir.cross(Vector3.UP)
	return Basis.looking_at(forward.normalized(), dir)


## Where the pond's water meets its bank, in metres from the middle of the pond.
func shore_radius() -> float:
	var bank: float = _pools[0][2]
	var still_dry := 1.0 - WATER_DROP / pond_depth
	# Find where the bank has dropped exactly to the water level.
	var low := 0.0
	var high := 1.0
	for i in 20:
		var mid := (low + high) * 0.5
		if smoothstep(0.0, 1.0, mid) < still_dry:
			low = mid
		else:
			high = mid
	return pond_radius - bank + bank * low


## Tells the ground where to draw sandy paths and round plazas.
## `pieces` holds [from, to] pairs of directions; `plazas` holds [direction, radius] pairs.
func set_paths(pieces: Array, plazas: Array) -> void:
	_paths.clear()
	_plazas = plazas.slice(0, MAX_PLAZAS)
	var a_list := PackedVector3Array()
	var b_list := PackedVector3Array()
	var n_list := PackedVector3Array()
	for piece in pieces:
		if _paths.size() >= MAX_PATHS:
			push_warning("Too many paths; only the first %d are drawn." % MAX_PATHS)
			break
		var a: Vector3 = piece[0]
		var b: Vector3 = piece[1]
		var n := a.cross(b).normalized()
		_paths.append([a, b, n])
		a_list.append(a)
		b_list.append(b)
		n_list.append(n)
	while a_list.size() < MAX_PATHS:
		a_list.append(Vector3.UP)
		b_list.append(Vector3.UP)
		n_list.append(Vector3.RIGHT)
	var plaza_dirs := PackedVector3Array()
	var plaza_radii := PackedFloat32Array()
	for plaza in _plazas:
		plaza_dirs.append(plaza[0])
		plaza_radii.append(plaza[1])
	while plaza_dirs.size() < MAX_PLAZAS:
		plaza_dirs.append(Vector3.UP)
		plaza_radii.append(0.0)
	ground_material.set_shader_parameter("path_count", _paths.size())
	ground_material.set_shader_parameter("path_a", a_list)
	ground_material.set_shader_parameter("path_b", b_list)
	ground_material.set_shader_parameter("path_n", n_list)
	ground_material.set_shader_parameter("plaza_count", _plazas.size())
	ground_material.set_shader_parameter("plaza_dir", plaza_dirs)
	ground_material.set_shader_parameter("plaza_radius", plaza_radii)


## Distance in metres from a place to the middle of the nearest path or to the
## edge of the nearest plaza. Used to keep trees and flowers off the paths.
func path_distance(dir: Vector3) -> float:
	var best := 1000.0
	for plaza in _plazas:
		var radius: float = plaza[1]
		if cube_edge > 0.0:
			var off := (ground_point(dir) - ground_point(plaza[0])).abs()  # square ones
			best = minf(best, off[off.max_axis_index()] - radius)
			continue
		best = minf(best, arc(dir, plaza[0]) - radius)
	for path in _paths:
		best = minf(best, _piece_distance(dir, path[0], path[1], path[2]))
	return best


# ------------------------------------------------------------ inner workings

## Distance in metres from `dir` to the piece of great circle from a to b
## (n is the arrow at right angles to both). The same sum as in the shaders.
func _piece_distance(dir: Vector3, a: Vector3, b: Vector3, n: Vector3) -> float:
	if cube_edge > 0.0:
		var at := ground_point(dir)
		return at.distance_to(Geometry3D.get_closest_point_to_segment(at, ground_point(a), ground_point(b)))
	var q := (dir - n * dir.dot(n)).normalized()
	if a.cross(q).dot(n) >= 0.0 and q.cross(b).dot(n) >= 0.0:
		return absf(dir.dot(n)) * ground_radius
	return minf((dir - a).length(), (dir - b).length()) * ground_radius


## Rolling hills: none in the towns, on the track or by the water; gentle elsewhere.
func _hills(dir: Vector3) -> float:
	var keep := 1.0
	for spot in flat_spots:
		var radius: float = spot[1]
		keep = minf(keep, smoothstep(radius, radius + 16.0, arc(dir, spot[0])))
		if keep <= 0.0:
			return 0.0
	if flat_strip.is_valid():
		keep = minf(keep, smoothstep(0.0, 9.0, flat_strip.call(dir)))
		if keep <= 0.0:
			return 0.0
	if track_axis != Vector3.ZERO:
		keep = minf(keep, smoothstep(track_half_width, track_half_width + 7.0, track_distance(dir)))
		if keep <= 0.0:
			return 0.0
	if high_axis != Vector3.ZERO:
		keep = minf(keep, lerpf(0.35, 1.0, smoothstep(1.0, 9.0, high_distance(dir))))  # only low hills under the bridge
	if island_radius > 0.0:
		keep = minf(keep, 1.0 - smoothstep(island_radius - 8.0, island_radius, (dir - island_dir).length() * ground_radius))
		if keep <= 0.0:
			return 0.0
	if dir.dot(_wet_centre) >= _wet_reach:
		for pool in _pools:
			var radius: float = pool[1]
			keep = minf(keep, smoothstep(radius, radius + 7.0, (dir - pool[0]).length() * ground_radius))
		if not _river.is_empty():
			keep = minf(keep, smoothstep(river_half_width, river_half_width + 7.0, river_distance(dir)))
		if keep <= 0.0:
			return 0.0
	var n := _noise.get_noise_3dv(dir * (2.4 * ground_radius / RADIUS)) * 0.5 + 0.5
	return keep * n * n * hill_height


## How much higher (or lower, in the middle) the craters make the ground here.
func _craters(dir: Vector3) -> float:
	var lift := 0.0
	for crater in craters:
		var rim: float = crater[1]
		var out: float = (dir - (crater[0] as Vector3)).length() * ground_radius / rim  # 1 is right on the edge
		if out < 1.0:
			lift += lerpf(CRATER_FLOOR, float(crater[2]), smoothstep(0.42, 1.0, out))
		elif out < 1.65:
			lift += float(crater[2]) * (1.0 - smoothstep(1.0, 1.65, out))
	return lift


## Gathers the pond, the other pools and the river into the lists the sums use.
func _prepare_water() -> void:
	_pools.clear()
	if pond_radius > 0.0:
		_pools.append([pond_dir, pond_radius, minf(3.0, pond_radius * 0.55), pond_depth, "pond"])
	for pool in extra_pools:
		if _pools.size() >= MAX_POOLS:
			push_warning("Too many pools; only the first %d exist." % MAX_POOLS)
			break
		var radius: float = pool[1]
		var kind: String = pool[3] if pool.size() > 3 else "pond"
		_pools.append([pool[0], radius, minf(3.0, radius * 0.55), pool[2], kind])
	_river.clear()
	_river_kinds.clear()
	var all_rivers: Array = [[river_course, "river"]]
	all_rivers.append_array(more_rivers)
	for river in all_rivers:
		var course: Array = river[0]
		for i in range(1, course.size()):
			if _river.size() >= MAX_RIVER:
				push_warning("Too much river; only the first %d pieces exist." % MAX_RIVER)
				break
			var a: Vector3 = course[i - 1]
			var b: Vector3 = course[i]
			_river.append([a, b, a.cross(b).normalized()])
			_river_kinds.append(river[1])

	# A cap that holds all the water, so the sums can skip the rest of the planet quickly.
	var all_water: Array[Vector3] = []
	for pool in _pools:
		all_water.append(pool[0])
	for piece in _river:
		all_water.append(piece[0])
		all_water.append(piece[1])
	var middle := Vector3.ZERO
	for place in all_water:
		middle += place
	_wet_centre = middle.normalized() if middle.length() > 0.001 else pond_dir
	var widest := 0.0
	for place in all_water:
		widest = maxf(widest, _wet_centre.angle_to(place))
	_wet_reach = cos(minf(PI, widest + 20.0 / ground_radius))
	if island_radius > 0.0:
		_wet_reach = -1.0


func _build_ground() -> void:
	# The ball is made like a cube whose six faces are pushed out into a sphere.
	# Each entry is [outward, across, along] for one face.
	var faces := [
		[Vector3.RIGHT, Vector3.UP, Vector3.BACK],
		[Vector3.LEFT, Vector3.BACK, Vector3.UP],
		[Vector3.UP, Vector3.BACK, Vector3.RIGHT],
		[Vector3.DOWN, Vector3.RIGHT, Vector3.BACK],
		[Vector3.BACK, Vector3.RIGHT, Vector3.UP],
		[Vector3.FORWARD, Vector3.UP, Vector3.RIGHT],
	]
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var cells := roundi(CELLS * ground_radius / RADIUS)
	var side := cells + 3  # one extra row all round, used only to work out slopes
	var points := PackedVector3Array()
	points.resize(side * side)

	for face in faces:
		var out: Vector3 = face[0]
		var across: Vector3 = face[1]
		var along: Vector3 = face[2]
		for j in side:
			var v := tan((float(j - 1) / cells * 2.0 - 1.0) * PI * 0.25)
			for i in side:
				var u := tan((float(i - 1) / cells * 2.0 - 1.0) * PI * 0.25)
				var dir := (out + across * u + along * v).normalized()
				points[j * side + i] = dir * height(dir)

		var base := vertices.size()
		for j in range(1, cells + 2):
			for i in range(1, cells + 2):
				var k := j * side + i
				vertices.append(points[k])
				var slope_u := points[k + 1] - points[k - 1]
				var slope_v := points[k + side] - points[k - side]
				normals.append(slope_u.cross(slope_v).normalized() if cube_edge <= 0.0 else up_at(points[k]))

		var row := cells + 1
		for j in cells:
			for i in cells:
				var a := base + j * row + i
				var b := a + 1
				var c := a + row + 1
				var d := a + row
				indices.append(a)
				indices.append(c)
				indices.append(b)
				indices.append(a)
				indices.append(d)
				indices.append(c)

	# Make sure the triangles face outward (Godot wants them clockwise seen
	# from outside). If the first one faces inward, flip them all.
	var p0 := vertices[indices[0]]
	var p1 := vertices[indices[1]]
	var p2 := vertices[indices[2]]
	if (p2 - p0).cross(p1 - p0).dot(p0) < 0.0:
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

	ground_material = ShaderMaterial.new()
	ground_material.shader = GROUND_SHADER
	ground_material.set_shader_parameter("grass_lit", Pal.GRASS[0])
	ground_material.set_shader_parameter("grass_shade", Pal.GRASS[1])
	ground_material.set_shader_parameter("clover_lit", Pal.CLOVER[0])
	ground_material.set_shader_parameter("clover_shade", Pal.CLOVER[1])
	ground_material.set_shader_parameter("path_lit", Pal.SAND[0])
	ground_material.set_shader_parameter("path_shade", Pal.SAND[1])
	ground_material.set_shader_parameter("sand_lit", Pal.SAND[0])
	ground_material.set_shader_parameter("sand_shade", Pal.SAND[1])
	ground_material.set_shader_parameter("gravel_lit", Pal.ROCK[0])
	ground_material.set_shader_parameter("gravel_shade", Pal.ROCK[1])
	ground_material.set_shader_parameter("path_half_width", PATH_HALF_WIDTH)
	_share_shapes(ground_material)

	var ground := MeshInstance3D.new()
	ground.name = "Ground"
	ground.mesh = mesh
	ground.material_override = ground_material
	add_child(ground)

	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	add_child(shape)


func _build_water() -> void:
	water_material = ShaderMaterial.new()
	water_material.shader = WATER_SHADER
	water_material.set_shader_parameter("water_lit", Pal.WATER[0])
	water_material.set_shader_parameter("water_shade", Pal.WATER[1])
	water_material.set_shader_parameter("patch_color", Pal.WATER_PATCH)
	water_material.set_shader_parameter("sparkle_color", Pal.LEMON)
	_share_shapes(water_material)

	var ball := SphereMesh.new()
	ball.radius = water_level
	ball.height = water_level * 2.0
	ball.radial_segments = 96
	ball.rings = 48
	var water := MeshInstance3D.new()
	water.name = "Water"
	water.mesh = ball
	water.material_override = water_material
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)


## Hands the pools, the river and the track to a shader (see shaders/shapes.gdshaderinc).
func _share_shapes(material: ShaderMaterial) -> void:
	var pool_dirs := PackedVector3Array()
	var pool_radii := PackedFloat32Array()
	var pool_banks := PackedFloat32Array()
	var pool_depths := PackedFloat32Array()
	for pool in _pools:
		pool_dirs.append(pool[0])
		pool_radii.append(pool[1])
		pool_banks.append(pool[2])
		pool_depths.append(pool[3])
	while pool_dirs.size() < MAX_POOLS:
		pool_dirs.append(Vector3.UP)
		pool_radii.append(0.0)
		pool_banks.append(1.0)
		pool_depths.append(0.0)
	var a_list := PackedVector3Array()
	var b_list := PackedVector3Array()
	var n_list := PackedVector3Array()
	for piece in _river:
		a_list.append(piece[0])
		b_list.append(piece[1])
		n_list.append(piece[2])
	while a_list.size() < MAX_RIVER:
		a_list.append(Vector3.UP)
		b_list.append(Vector3.UP)
		n_list.append(Vector3.RIGHT)
	material.set_shader_parameter("planet_radius", ground_radius)
	material.set_shader_parameter("water_drop", WATER_DROP)
	material.set_shader_parameter("island_dir", island_dir)
	material.set_shader_parameter("island_radius", island_radius)
	material.set_shader_parameter("sea_slope", SEA_SLOPE)
	material.set_shader_parameter("sea_depth", sea_depth)
	material.set_shader_parameter("pool_count", _pools.size())
	material.set_shader_parameter("pool_dir", pool_dirs)
	material.set_shader_parameter("pool_radius", pool_radii)
	material.set_shader_parameter("pool_bank", pool_banks)
	material.set_shader_parameter("pool_depth", pool_depths)
	material.set_shader_parameter("river_count", _river.size())
	material.set_shader_parameter("river_a", a_list)
	material.set_shader_parameter("river_b", b_list)
	material.set_shader_parameter("river_n", n_list)
	material.set_shader_parameter("river_half_width", river_half_width)
	material.set_shader_parameter("river_bank", river_bank)
	material.set_shader_parameter("river_depth", river_depth)
	material.set_shader_parameter("track_axis", track_axis)
