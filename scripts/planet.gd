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
const GroundShape := preload("res://scripts/ground_shape.gd")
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
const PIECES := 3
const MAX_PATHS := 232  # (puisto: the walks of the park; metsat: the trails of the woods; the same number is in ground.gdshader)
const MAX_RIVER := 28
const MAX_POOLS := 12
const MAX_PLAZAS := 8
const MAX_ZONES := 14
const MAX_COVERS := 80
const MAX_ISLETS := 4
const PATH_HALF_WIDTH := 0.8
## Pools, rivers and paths are only looked for within this many metres: further
## from them than that, their distance is simply "far" (1000).
const NEAR := 24.0
## Each of the six sides of the planet is divided into this many patches a side,
## and every patch remembers what is near it (see _nearby).
const PATCHES := 24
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

## Hills made on purpose, also inside flat spots: [direction, radius, height] each,
## with a flat top about a quarter as wide.
var mounds: Array = []

## Dry land in the middle of a lake: [direction, radius] each.
var islets: Array = []

## Ground of another colour, such as the floor of a forest: [direction, radius,
## colours, colours of the patches on it, how much of it is patches (0 to 1), how
## ragged its edge is in metres] each. The colours are pairs, as in pal.gd.
var zones: Array = []

# luonto: the floors of the open country. Many woods and fields share a few kinds of floor; how far inside them a place is,
# is worked out at the corners of the ground's triangles, so sixty of them cost next to nothing to draw. Zones lie on top.
## Where they are: [direction, radius, which of `cover_kinds`] each.
var covers: Array = []
## The kinds, eight at most: [colours, colours of the patches, how much of it is patches, how ragged its edge is] each.
var cover_kinds: Array = []
var _covers_near := {}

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
## The ground is drawn in these pieces, PIECES * PIECES on each of the six sides.
var ground_pieces: Array[MeshInstance3D] = []
var water_material: ShaderMaterial

var _noise := FastNoiseLite.new()
var _pools: Array = []    # [direction, radius, bank width, depth]
var _river: Array = []    # [a, b, n] for each straight piece of every river
var _river_kinds: Array[String] = []  # the kind of water of each piece
var _paths: Array = []    # [a, b, n, half its width]
var _plazas: Array = []   # [direction, radius]
var _near: Array = []     # for each patch: what is near it (see _nearby), or null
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


## Every straight piece of the rivers, as [from, to, the arrow at right angles to both].
func rivers() -> Array:
	return _river


## How far the ground is from the planet's centre in this direction.
func height(dir: Vector3) -> float:
	if cube_edge > 0.0:
		return _cube_height(dir)
	var high := ground_radius + _hills(dir) + _craters(dir) + _mounds(dir)
	var near := _nearby(dir)
	return high if near[0].is_empty() and near[1].is_empty() and island_radius <= 0.0 else high - scoop(dir)


## How deep the ground has been scooped out here for a pool or the river, in metres.
func scoop(dir: Vector3) -> float:
	var near := _nearby(dir)
	var deepest := 0.0
	if island_radius > 0.0:
		deepest = sea_depth * smoothstep(island_radius, island_radius + SEA_SLOPE, (dir - island_dir).length() * ground_radius)
	for pool: Array in near[0]:
		var centre: Vector3 = pool[0]
		var radius: float = pool[1]
		var from_middle := (dir - centre).length() * ground_radius
		if from_middle < radius:
			var bank: float = pool[2]
			var depth: float = pool[3]
			deepest = maxf(deepest, depth * (1.0 - smoothstep(radius - bank, radius, from_middle)))
	if not near[1].is_empty():
		var from_river := river_distance(dir)
		if from_river < river_half_width:
			deepest = maxf(deepest, river_depth * (1.0 - smoothstep(
					river_half_width - river_bank, river_half_width, from_river)))
	if deepest > 0.0:
		for islet: Array in islets:
			var radius: float = islet[1]
			deepest *= smoothstep(radius, radius + 2.2, (dir - (islet[0] as Vector3)).length() * ground_radius)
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
	for piece: Array in _nearby(dir)[1]:
		best = minf(best, _piece_distance(dir, piece[0], piece[1], piece[2]))
	return best


## Distance in metres to the top of the nearest bank of a pool or the river.
## Negative means inside the bank, on the slope or in the water.
func bank_distance(dir: Vector3) -> float:
	var best := 1000.0
	var near := _nearby(dir)
	if island_radius > 0.0:
		best = island_radius - (dir - island_dir).length() * ground_radius
	for pool: Array in near[0]:
		var radius: float = pool[1]
		best = minf(best, (dir - pool[0]).length() * ground_radius - radius)
	if not near[1].is_empty():
		best = minf(best, river_distance(dir) - river_half_width)
	for islet: Array in islets:
		best = maxf(best, float(islet[1]) - (dir - (islet[0] as Vector3)).length() * ground_radius)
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


## Tells the ground where to draw sandy paths and round plazas. `pieces` holds
## [from, to] pairs of directions, or [from, to, half the width of the path] in
## metres; `plazas` holds [direction, radius] pairs.
func set_paths(pieces: Array, plazas: Array) -> void:
	_paths.clear()
	_plazas = plazas.slice(0, MAX_PLAZAS)
	var a_list := PackedVector4Array()
	var b_list := PackedVector3Array()
	_near.clear()
	_blocks.clear()
	for piece in pieces:
		if _paths.size() >= MAX_PATHS:
			push_warning("Too many paths; only the first %d are drawn." % MAX_PATHS)
			break
		var a: Vector3 = piece[0]
		var b: Vector3 = piece[1]
		var n := a.cross(b).normalized()
		_paths.append([a, b, n, float(piece[2]) if piece.size() > 2 else PATH_HALF_WIDTH])
		a_list.append(Vector4(a.x, a.y, a.z, _paths[-1][3]))
		b_list.append(b)
	while a_list.size() < MAX_PATHS:
		a_list.append(Vector4(0.0, 1.0, 0.0, 0.0))
		b_list.append(Vector3.UP)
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
	ground_material.set_shader_parameter("plaza_count", _plazas.size())
	ground_material.set_shader_parameter("plaza_dir", plaza_dirs)
	ground_material.set_shader_parameter("plaza_radius", plaza_radii)


## Distance in metres from a place to the middle of the nearest path (for a
## path of the usual width; others count from their edge in the same way) or to
## the edge of the nearest plaza. Used to keep trees and flowers off the paths.
func path_distance(dir: Vector3) -> float:
	var best := 1000.0
	for plaza in _plazas:
		var radius: float = plaza[1]
		if cube_edge > 0.0:
			var off := (ground_point(dir) - ground_point(plaza[0])).abs()  # square ones
			best = minf(best, off[off.max_axis_index()] - radius)
			continue
		best = minf(best, arc(dir, plaza[0]) - radius)
	for path: Array in _nearby(dir)[2]:
		best = minf(best, _piece_distance(dir, path[0], path[1], path[2]) - float(path[3]) + PATH_HALF_WIDTH)
	return best


# ------------------------------------------------------------ inner workings

## What is near `dir`: [pools, pieces of river, paths, flat spots]. Worked out
## once for each little patch of the planet, when somebody first asks.
func _nearby(dir: Vector3) -> Array:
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
	var i := clampi(int((u * 0.5 + 0.5) * PATCHES), 0, PATCHES - 1)
	var j := clampi(int((v * 0.5 + 0.5) * PATCHES), 0, PATCHES - 1)
	var k := (face * PATCHES + j) * PATCHES + i
	if _near.is_empty():
		_near.resize(6 * PATCHES * PATCHES)
	if _near[k] == null:
		_near[k] = _look_around(face, i, j)
	return _near[k]


func _look_around(face: int, i: int, j: int) -> Array:
	if cube_edge > 0.0:
		return [_pools, _river, _paths, flat_spots]
	# First for a block of many patches, then for each patch only among what is near its block: there are thousands of
	# patches, and more than a hundred pieces of road.
	var many := PATCHES / BLOCK
	var k := (face * many + j / BLOCK) * many + i / BLOCK
	if _blocks.is_empty():
		_blocks.resize(6 * many * many)
	if _blocks[k] == null:
		_blocks[k] = _things_near(face, i / BLOCK * BLOCK, j / BLOCK * BLOCK, BLOCK, [_pools, _river, _paths, flat_spots])
	return _things_near(face, i, j, 1, _blocks[k])


const BLOCK := 4
var _blocks: Array = []


## Those of `among` ([pools, pieces of river, paths, flat spots]) that are near the `size` x `size` patches from (i, j) on.
func _things_near(face: int, i: int, j: int, size: int, among: Array) -> Array:
	var spot := func(x: float, y: float) -> Vector3:
		var u := x / PATCHES * 2.0 - 1.0
		var v := y / PATCHES * 2.0 - 1.0
		var way := 1.0 if face % 2 == 0 else -1.0
		return (Vector3(way, u, v) if face < 2 else Vector3(u, way, v) if face < 4 else Vector3(u, v, way)).normalized()
	var middle: Vector3 = spot.call(i + size * 0.5, j + size * 0.5)
	var wide := 0.0  # from its middle to its furthest corner
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		wide = maxf(wide, middle.angle_to(spot.call(i + corner.x * size, j + corner.y * size)) * ground_radius)
	if size > 1:
		wide *= 1.5  # (so that nothing is missed that is near one of its patches)
	var reach := NEAR + wide
	var list := [[], [], [], []]
	for pool: Array in among[0]:
		if (middle - (pool[0] as Vector3)).length() * ground_radius - float(pool[1]) < reach:
			list[0].append(pool)
	for piece: Array in among[1]:
		if _piece_distance(middle, piece[0], piece[1], piece[2]) - river_half_width < reach:
			list[1].append(piece)
	for path: Array in among[2]:
		if _piece_distance(middle, path[0], path[1], path[2]) - float(path[3]) < reach:
			list[2].append(path)
	for flat: Array in among[3]:
		if arc(middle, flat[0]) - float(flat[1]) < 16.5 + wide:
			list[3].append(flat)
	return list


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
	var near := _nearby(dir)
	for spot: Array in near[3]:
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
	for pool: Array in near[0]:
		var radius: float = pool[1]
		keep = minf(keep, smoothstep(radius, radius + 7.0, (dir - pool[0]).length() * ground_radius))
	if not near[1].is_empty():
		keep = minf(keep, smoothstep(river_half_width, river_half_width + 7.0, river_distance(dir)))
	if keep <= 0.0:
		return 0.0
	var n := _noise.get_noise_3dv(dir * (2.4 * ground_radius / RADIUS)) * 0.5 + 0.5
	return keep * n * n * hill_height


## How much higher the hills made on purpose make the ground here.
func _mounds(dir: Vector3) -> float:
	var lift := 0.0
	for mound: Array in mounds:
		var out := (dir - (mound[0] as Vector3)).length() * ground_radius / float(mound[1])
		if out < 1.0:
			lift += float(mound[2]) * (1.0 - smoothstep(0.22, 1.0, out))
	return lift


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
	_near.clear()
	_blocks.clear()


## The corners of the ground's grid, as directions. The ball is made like a cube whose six faces are pushed out into a
## sphere; each face has `cells` squares a side, and one extra row all round that is used only to work out slopes.
static func _grid(cells: int) -> PackedVector3Array:
	if _grids.has(cells):
		return _grids[cells]
	# Each entry is [outward, across, along] for one face.
	var faces := [
		[Vector3.RIGHT, Vector3.UP, Vector3.BACK],
		[Vector3.LEFT, Vector3.BACK, Vector3.UP],
		[Vector3.UP, Vector3.BACK, Vector3.RIGHT],
		[Vector3.DOWN, Vector3.RIGHT, Vector3.BACK],
		[Vector3.BACK, Vector3.RIGHT, Vector3.UP],
		[Vector3.FORWARD, Vector3.UP, Vector3.RIGHT],
	]
	var side := cells + 3
	var ways := PackedVector3Array()
	ways.resize(6 * side * side)
	var k := 0
	for face: Array in faces:
		var out: Vector3 = face[0]
		var across: Vector3 = face[1]
		var along: Vector3 = face[2]
		for j in side:
			var line := out + along * tan((float(j - 1) / cells * 2.0 - 1.0) * PI * 0.25)
			for i in side:
				ways[k] = (line + across * tan((float(i - 1) / cells * 2.0 - 1.0) * PI * 0.25)).normalized()
				k += 1
	_grids[cells] = ways
	return ways


static var _grids := {}
## True when the shape of the ground was read from a file and not worked out now.
var ground_was_kept := false


## How far from the middle the ground is at each corner of the grid: from models/ground/ if it was worked out
## beforehand for just this planet (ground_shape.gd), and otherwise from the sums.
func _heights(ways: PackedVector3Array) -> PackedFloat32Array:
	if ResourceLoader.exists(_ground_file()):
		var kept: GroundShape = load(_ground_file())
		if kept != null and kept.heights.size() == ways.size() and kept.fits(_shape_numbers(ways)):
			ground_was_kept = true
			return kept.heights
	var heights := PackedFloat32Array()
	heights.resize(ways.size())
	for k in ways.size():
		heights[k] = height(ways[k])
	return heights


func _ground_file() -> String:
	return "res://models/ground/%s.res" % String(get_parent().name).to_snake_case()


## Everything the shape of the ground depends on, one number after the other.
func _shape_numbers(ways: PackedVector3Array) -> PackedFloat32Array:
	var all := PackedFloat32Array([ways.size(), ground_radius, cube_edge, hill_seed, hill_height, river_half_width, river_bank, river_depth,
			island_radius, sea_depth, track_half_width])
	for list: Array in [[[island_dir, track_axis, high_axis]], flat_spots, mounds, craters, islets, _pools, _river]:
		all.append(list.size())
		for entry: Array in list:
			for value: Variant in entry:
				if value is Vector3:
					all.append_array(PackedFloat32Array([value.x, value.y, value.z]))
				elif value is float or value is int:
					all.append(value)
	for k in range(7, ways.size(), ways.size() / 60):
		all.append(height(ways[k]))
	return all


## Keeps the shape of the ground for the next time (--grounds in dev.gd).
func keep_ground() -> String:
	var ways := _grid(roundi(CELLS * ground_radius / RADIUS))
	var shape := GroundShape.new()
	shape.numbers = _shape_numbers(ways)
	shape.heights.resize(ways.size())
	for k in ways.size():
		shape.heights[k] = snappedf(height(ways[k]), 1.0 / 8192.0)
	DirAccess.make_dir_recursive_absolute("res://models/ground")
	var trouble := ResourceSaver.save(shape, _ground_file(), ResourceSaver.FLAG_COMPRESS)
	return "%s: %d heights%s" % [_ground_file(), ways.size(), "" if trouble == OK else ", NOT SAVED (%s)" % error_string(trouble)]


## The corners of the triangles in a piece of ground that is `wide` x `long` squares.
static func _triangles(wide: int, long: int, turned: bool) -> PackedInt32Array:
	var key := Vector3i(wide, long, 1 if turned else 0)
	if not _patterns.has(key):
		var row := wide + 1
		var order := [0, 1, row + 1, 0, row + 1, row] if turned else [0, row + 1, 1, 0, row, row + 1]
		var list := PackedInt32Array()
		for j in long:
			for i in wide:
				for step: int in order:
					list.append(j * row + i + step)
		_patterns[key] = list
	return _patterns[key]


static var _patterns := {}


func _build_ground() -> void:
	var cells := roundi(CELLS * ground_radius / RADIUS)
	var side := cells + 3
	var ways := _grid(cells)
	var heights := _heights(ways)
	var points := PackedVector3Array()
	points.resize(ways.size())
	for k in ways.size():
		points[k] = ways[k] * heights[k]
	var normals := PackedVector3Array()
	normals.resize(ways.size())
	for face in 6:
		for j in range(1, cells + 2):
			var start := (face * side + j) * side
			if cube_edge > 0.0:
				for k in range(start + 1, start + cells + 2):
					normals[k] = up_at(points[k])
				continue
			for k in range(start + 1, start + cells + 2):
				normals[k] = (points[k + 1] - points[k - 1]).cross(points[k + side] - points[k - side]).normalized()
	# The triangles must face outward (Godot wants them clockwise seen from outside).
	var first := points[side + 1]
	var turned := (points[side + 2] - first).cross(points[2 * side + 2] - first).dot(first) < 0.0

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
	_share_zones()
	_share_covers()

	# It is drawn in pieces, so that those she does not see cost nothing.
	var ground := Node3D.new()
	ground.name = "Ground"
	add_child(ground)
	for face in 6:
		for j in PIECES:
			for i in PIECES:
				var from := Vector2i(cells * i / PIECES, cells * j / PIECES)
				var to := Vector2i(cells * (i + 1) / PIECES, cells * (j + 1) / PIECES)
				var wide := to.x - from.x + 1
				var some_points := PackedVector3Array()
				var some_normals := PackedVector3Array()
				for y in range(from.y, to.y + 1):
					var start := (face * side + y + 1) * side + from.x + 1
					some_points.append_array(points.slice(start, start + wide))
					some_normals.append_array(normals.slice(start, start + wide))
				var arrays := []
				arrays.resize(Mesh.ARRAY_MAX)
				arrays[Mesh.ARRAY_VERTEX] = some_points
				arrays[Mesh.ARRAY_NORMAL] = some_normals
				arrays[Mesh.ARRAY_INDEX] = _triangles(to.x - from.x, to.y - from.y, turned)
				var mesh := ArrayMesh.new()
				mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
				var piece := MeshInstance3D.new()
				piece.mesh = mesh
				piece.material_override = ground_material
				ground.add_child(piece)
				ground_pieces.append(piece)

	# The same triangles are what she walks on.
	var corners := PackedVector3Array()
	corners.resize(36 * cells * cells)
	var second := 1 if turned else side + 1
	var third := side + 1 if turned else 1
	var fifth := side + 1 if turned else side
	var sixth := side if turned else side + 1
	var n := 0
	for face in 6:
		for j in cells:
			var start := (face * side + j + 1) * side + 1
			for k in range(start, start + cells):
				var corner := points[k]
				corners[n] = corner
				corners[n + 1] = points[k + second]
				corners[n + 2] = points[k + third]
				corners[n + 3] = corner
				corners[n + 4] = points[k + fifth]
				corners[n + 5] = points[k + sixth]
				n += 6
	var solid := ConcavePolygonShape3D.new()
	solid.set_faces(corners)
	var shape := CollisionShape3D.new()
	shape.shape = solid
	add_child(shape)
	if cube_edge <= 0.0:
		_build_shadow(points, cells, side)


## (kevennys) The ground's own shadow, which keeps the sun off the night side, is thrown by a plain ball a little under it,
## with a sixteenth of the triangles: the ground itself was a third of all that is drawn for the shadows.
func _build_shadow(points: PackedVector3Array, cells: int, side: int) -> void:
	const STEP := 4
	var many := cells / STEP
	var plain := StandardMaterial3D.new()
	plain.cull_mode = BaseMaterial3D.CULL_DISABLED
	for face in 6:
		var at := PackedVector3Array()
		var index := PackedInt32Array()
		for j in many + 1:
			for i in many + 1:
				# As low as the lowest ground round it, so that it never comes up through a hollow.
				var middle := (face * side + j * STEP + 1) * side + 1 + i * STEP
				var low := INF
				for y: int in [-STEP / 2, 0, STEP / 2]:
					for x: int in [-STEP / 2, 0, STEP / 2]:
						if j * STEP + y >= 0 and j * STEP + y <= cells and i * STEP + x >= 0 and i * STEP + x <= cells:
							low = minf(low, points[middle + y * side + x].length())
				at.append(points[middle].normalized() * (low - 0.12))
				if i < many and j < many:
					var a := j * (many + 1) + i
					index.append_array([a, a + 1, a + many + 2, a, a + many + 2, a + many + 1])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = at
		arrays[Mesh.ARRAY_INDEX] = index
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var piece := MeshInstance3D.new()
		piece.name = "GroundShadow%d" % face
		piece.mesh = mesh
		piece.material_override = plain
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		add_child(piece)
	for piece in ground_pieces:
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_water() -> void:
	water_material = ShaderMaterial.new()
	water_material.shader = WATER_SHADER
	water_material.set_shader_parameter("water_lit", Pal.WATER[0])
	water_material.set_shader_parameter("water_shade", Pal.WATER[1])
	water_material.set_shader_parameter("deep_lit", Pal.WATER_DEEP[0])
	water_material.set_shader_parameter("deep_shade", Pal.WATER_DEEP[1])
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


## Hands the coloured patches of ground to its shader.
func _share_zones() -> void:
	if zones.size() > MAX_ZONES:
		push_warning("Too many zones; only the first %d are drawn." % MAX_ZONES)
	var at := PackedVector4Array()
	var how := PackedVector2Array()
	var colors := [PackedColorArray(), PackedColorArray(), PackedColorArray(), PackedColorArray()]
	for i in MAX_ZONES:
		var zone: Array = zones[i] if i < zones.size() else [Vector3.UP, 0.0, Pal.GRASS, Pal.GRASS, 0.0, 0.0]
		var dir: Vector3 = zone[0]
		at.append(Vector4(dir.x, dir.y, dir.z, zone[1]))
		how.append(Vector2(zone[4], zone[5]))
		for k in 4:
			colors[k].append(zone[2 + k / 2][k % 2])
	ground_material.set_shader_parameter("zone_count", mini(zones.size(), MAX_ZONES))
	ground_material.set_shader_parameter("zone_at", at)
	ground_material.set_shader_parameter("zone_how", how)
	for k in 4:
		ground_material.set_shader_parameter(["zone_lit", "zone_shade", "zone_patch_lit", "zone_patch_shade"][k], colors[k])


## The same with the floors of the open country (`covers`).
func _share_covers() -> void:
	ground_material.set_shader_parameter("cover_count", mini(covers.size(), MAX_COVERS))
	if covers.is_empty():
		return
	if covers.size() > MAX_COVERS:
		push_warning("Too many covers; only the first %d are drawn." % MAX_COVERS)
	var at := PackedVector4Array()
	var which := PackedInt32Array()
	for i in MAX_COVERS:
		var cover: Array = covers[i] if i < covers.size() else [Vector3.UP, 0.0, 0]
		var dir: Vector3 = cover[0]
		at.append(Vector4(dir.x, dir.y, dir.z, cover[1]))
		which.append(cover[2])
	var how := PackedVector2Array()
	var colors := [PackedColorArray(), PackedColorArray(), PackedColorArray(), PackedColorArray()]
	for i in 8:
		var kind: Array = cover_kinds[mini(i, cover_kinds.size() - 1)]
		how.append(Vector2(kind[2], kind[3]))
		for k in 4:
			colors[k].append(kind[k / 2][k % 2])
	ground_material.set_shader_parameter("cover_at", at)
	ground_material.set_shader_parameter("cover_which", which)
	ground_material.set_shader_parameter("cover_how", how)
	for k in 4:
		ground_material.set_shader_parameter(["cover_lit", "cover_shade", "cover_patch_lit", "cover_patch_shade"][k], colors[k])


## Which kind of floor the ground has at `dir`: a number in `cover_kinds`, or -1 where it is grass. `ragged` (-1 to 1) is
## what the noise says here (garden.gd ground_color() knows it). The same sums as in shaders/ground.gdshader.
func cover(dir: Vector3, ragged := 0.0) -> int:
	var cell := Vector3i((dir * ground_radius / 6.0).floor())
	if not _covers_near.has(cell):
		var middle := (Vector3(cell) + Vector3.ONE * 0.5) * 6.0 / ground_radius
		var list := []
		for one: Array in covers:
			if ((one[0] as Vector3) - middle).length() * ground_radius < float(one[1]) + float(cover_kinds[one[2]][3]) + 6.0:
				list.append([one[0], one[1], one[2], cover_kinds[one[2]][3]])
		_covers_near[cell] = list
	var best := -1
	for one: Array in _covers_near[cell]:
		if one[2] > best and (dir - (one[0] as Vector3)).length() * ground_radius + ragged * float(one[3]) < float(one[1]):
			best = one[2]
	return best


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
	var isles := PackedVector4Array()
	for i in MAX_ISLETS:
		var islet: Array = islets[i] if i < islets.size() else [Vector3.UP, 0.0]
		var dir: Vector3 = islet[0]
		isles.append(Vector4(dir.x, dir.y, dir.z, islet[1]))
	material.set_shader_parameter("islet_count", mini(islets.size(), MAX_ISLETS))
	material.set_shader_parameter("islets", isles)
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
