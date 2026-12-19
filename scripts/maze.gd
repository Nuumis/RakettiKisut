extends RefCounted
## The plan of the giant hedge maze (maze_planet.gd): which ways are open, where
## the hedges stand, and the way from any place in it to any other.
##
## The maze covers nearly a whole planet. In the middle of it is its heart, a
## round garden. Round that lie RINGS rings of passages, one outside the other,
## each cut into cells. Outside the last ring is the open garden. A cell is a
## number: HEART_CELL is the heart, `outside` the garden, the rest lie between.
##
## The same maze is grown every time, so that she can learn it, and so that two
## players see the same one.

const HEART_CELL := 0
## From the middle to the first hedge, and from one hedge to the next, in metres.
const HEART := 9.0
const PITCH := 5.2
const RINGS := 17
## A ring is cut into twice as many cells as the one before when they would get longer than this.
const LONGEST := 11.0
const THICK := 1.1
## How wide a way through a long hedge is.
const DOOR := 4.3
## Hedges are planted in pieces about this long.
const PIECE := 2.4
## How many of the dead ends are opened up again, so that there is more than one way.
const BRAID := 0.5
const SEED := 24

## The middle of the heart, and two ways along the ground from there.
var middle := Vector3.DOWN
var east := Vector3.RIGHT
var south := Vector3.FORWARD
var ball := 40.0

var cells := 0
var outside := 0
## Every hedge there could be: {a, b: the cells on its sides, open, and either
## radial: true, ring, angle or radial: false, edge (the ring outside it), from, to (angles)}.
var walls: Array[Dictionary] = []

var _count: Array[int] = []   # cells in each ring
var _first: Array[int] = []   # the number of the first cell in each ring
var _of_cell: Array = []      # the walls round each cell
var _turn := 0.0              # where the first cell of every ring begins


## `gate` is the angle, seen from the heart, where the way in is.
func _init(planet_radius: float, gate: float) -> void:
	ball = planet_radius
	var many := 12
	for ring in RINGS:
		var round_it := length_round(middle_of_ring(ring))
		if ring > 0:
			if round_it / many > LONGEST:
				many *= 2
			elif round_it / many < LONGEST * 0.36:
				many /= 2
		_count.append(many)
		_first.append(1 if ring == 0 else _first[-1] + _count[ring - 1])
	outside = _first[-1] + _count[-1]
	cells = outside + 1
	_turn = gate - PI / _count[-1]
	_list_walls()
	_grow()


func length_round(r: float) -> float:
	return TAU * ball * sin(r / ball)


func middle_of_ring(ring: int) -> float:
	return HEART + (ring + 0.5) * PITCH


## How far from the middle the last hedge is.
func edge() -> float:
	return HEART + RINGS * PITCH


# ------------------------------------------------------------ growing it

func _list_walls() -> void:
	for k in cells:
		_of_cell.append([])
	for border in RINGS + 1:
		var inner := 1 if border == 0 else _count[border - 1]
		var outer := 1 if border == RINGS else _count[border]
		var many := maxi(inner, outer)
		for k in many:
			var a := HEART_CELL if border == 0 else _first[border - 1] + k * inner / many
			var b := outside if border == RINGS else _first[border] + k * outer / many
			_add_wall({"a": a, "b": b, "radial": false, "ring": border, "from": _turn + TAU * k / many, "to": _turn + TAU * (k + 1) / many})
	for ring in RINGS:
		for k in _count[ring]:
			_add_wall({"a": _first[ring] + k, "b": _first[ring] + (k + 1) % _count[ring], "radial": true, "ring": ring, "angle": _turn + TAU * (k + 1) / _count[ring]})


func _add_wall(wall: Dictionary) -> void:
	wall["open"] = false
	walls.append(wall)
	_of_cell[wall["a"]].append(wall)
	_of_cell[wall["b"]].append(wall)


func _grow() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	# One way to everywhere: usually on from the newest cell, sometimes from an older one.
	var seen := {}
	var line: Array[int] = [_first[5]]
	seen[line[0]] = true
	while not line.is_empty():
		var at := line.size() - 1 if rng.randf() < 0.8 else rng.randi() % line.size()
		var cell := line[at]
		var ways: Array[Dictionary] = []
		for wall: Dictionary in _of_cell[cell]:
			var next := other(wall, cell)
			if next != HEART_CELL and next != outside and not seen.has(next):
				ways.append(wall)
		if ways.is_empty():
			line.remove_at(at)
			continue
		var way := ways[rng.randi() % ways.size()]
		way["open"] = true
		seen[other(way, cell)] = true
		line.append(other(way, cell))
	# The gate, and two ways into the heart on opposite sides of it.
	for wall in walls:
		if wall["radial"]:
			continue
		if wall["ring"] == RINGS and wall["a"] == _first[-1]:
			wall["open"] = true
		if wall["ring"] == 0 and (wall["b"] == _first[0] + 2 or wall["b"] == _first[0] + 8):
			wall["open"] = true
	# Some of the dead ends are opened up.
	for cell in range(1, outside):
		if openings(cell) > 1 or rng.randf() > BRAID:
			continue
		var ways: Array[Dictionary] = []
		for wall: Dictionary in _of_cell[cell]:
			var next := other(wall, cell)
			if not wall["open"] and next != HEART_CELL and next != outside:
				ways.append(wall)
		ways[rng.randi() % ways.size()]["open"] = true


func other(wall: Dictionary, cell: int) -> int:
	return wall["b"] if wall["a"] == cell else wall["a"]


func openings(cell: int) -> int:
	var count := 0
	for wall: Dictionary in _of_cell[cell]:
		if wall["open"]:
			count += 1
	return count


## The cells with only one way in.
func dead_ends() -> Array[int]:
	var list: Array[int] = []
	for cell in range(1, outside):
		if openings(cell) == 1:
			list.append(cell)
	return list


# ------------------------------------------------------------ places

## The place `r` metres from the middle of the heart, at `angle`.
func point(r: float, angle: float) -> Vector3:
	return (middle * cos(r / ball) + (east * cos(angle) + south * sin(angle)) * sin(r / ball)).normalized()


## How far from the middle of the heart a place is (x, in metres), and at which angle (y).
func measure(dir: Vector3) -> Vector2:
	return Vector2(ball * dir.angle_to(middle), atan2(dir.dot(south), dir.dot(east)))


func ring_of(cell: int) -> int:
	for ring in RINGS:
		if cell < _first[ring] + _count[ring]:
			return ring
	return RINGS


func cell_at(dir: Vector3) -> int:
	var at := measure(dir)
	if at.x < HEART:
		return HEART_CELL
	var ring := int((at.x - HEART) / PITCH)
	if ring >= RINGS:
		return outside
	return _first[ring] + mini(int(fposmod(at.y - _turn, TAU) / TAU * _count[ring]), _count[ring] - 1)


func angle_of(cell: int) -> float:
	var ring := ring_of(cell)
	return _turn + TAU * (cell - _first[ring] + 0.5) / _count[ring]


## The middle of a cell.
func place(cell: int) -> Vector3:
	if cell == HEART_CELL:
		return middle
	if cell == outside:
		return point(edge() + 3.0, _turn + PI / _count[-1])
	return point(middle_of_ring(ring_of(cell)), angle_of(cell))


## The middle of the gate.
func gate() -> Vector3:
	return point(edge(), _turn + PI / _count[-1])


## True in a passage, at least `room` metres from the hedges. (Animals may walk there.)
func in_passage(dir: Vector3, room := 1.2) -> bool:
	var at := measure(dir)
	if at.x < HEART - room or at.x > edge() + room:
		return true
	var deep := fposmod(at.x - HEART, PITCH)
	if at.x < HEART or at.x > edge() or deep < room or deep > PITCH - room:
		return false
	var cell := cell_at(dir)
	for wall: Dictionary in _of_cell[cell]:
		if wall["radial"] and not wall["open"] and absf(angle_difference(at.y, wall["angle"])) * ball * sin(at.x / ball) < room:
			return false
	return true


## The shortest way from one cell to another, as the list of cells from the first to the last.
func way(from: int, to: int) -> Array[int]:
	var came := {to: -1}
	var line: Array[int] = [to]
	var at := 0
	while at < line.size() and not came.has(from):
		var cell := line[at]
		at += 1
		for wall: Dictionary in _of_cell[cell]:
			if wall["open"] and not came.has(other(wall, cell)):
				came[other(wall, cell)] = cell
				line.append(other(wall, cell))
	var list: Array[int] = []
	var cell := from
	while came.has(cell) and cell != -1:
		list.append(cell)
		cell = came[cell]
	return list


## The places to walk through to follow such a list of cells, along the middle of the passages.
func trail(list: Array[int]) -> Array[Vector3]:
	var places: Array[Vector3] = [place(list[0])]
	for i in range(1, list.size()):
		var a := list[i - 1]
		var b := list[i]
		for wall: Dictionary in _of_cell[a]:
			if not wall["open"] or other(wall, a) != b:
				continue
			if wall["radial"]:
				places.append(point(middle_of_ring(wall["ring"]), wall["angle"]))
			else:
				# Along the passage to the way through, through it, and on.
				var angle: float = (wall["from"] + wall["to"]) * 0.5
				for out: float in [-0.5, 0.0, 0.5] if ring_of(b) > ring_of(a) or b == outside else [0.5, 0.0, -0.5]:
					places.append(point(HEART + (wall["ring"] + out) * PITCH, angle))
			break
		places.append(place(b))
	# (No stops on top of one another.)
	var clean: Array[Vector3] = [places[0]]
	for spot in places:
		if ball * spot.angle_to(clean[-1]) > 0.4:
			clean.append(spot)
	return clean


# ------------------------------------------------------------ the hedges

## Every piece of hedge to plant: [its two ends as places, the ring it belongs to].
func pieces() -> Array:
	var list := []
	for wall in walls:
		if wall["radial"]:
			if not wall["open"]:
				var near: float = HEART + int(wall["ring"]) * PITCH
				_cut(list, near, near + PITCH, wall["angle"], wall["angle"], wall["ring"])
			continue
		var r: float = HEART + int(wall["ring"]) * PITCH
		if not wall["open"]:
			_cut(list, r, r, wall["from"], wall["to"], wall["ring"])
			continue
		# A way through in the middle of it.
		var half := DOOR * 0.5 / (ball * sin(r / ball))
		var mid: float = (wall["from"] + wall["to"]) * 0.5
		if mid - half - float(wall["from"]) > half * 0.2:
			_cut(list, r, r, wall["from"], mid - half, wall["ring"])
			_cut(list, r, r, mid + half, wall["to"], wall["ring"])
	return list


func _cut(list: Array, r0: float, r1: float, a0: float, a1: float, ring: int) -> void:
	var long := absf(r1 - r0) + absf(a1 - a0) * ball * sin(r0 / ball)
	var many := maxi(1, roundi(long / PIECE))
	for k in many:
		var s := float(k) / many
		var t := float(k + 1) / many
		list.append([point(lerpf(r0, r1, s), lerpf(a0, a1, s)), point(lerpf(r0, r1, t), lerpf(a0, a1, t)), ring])
