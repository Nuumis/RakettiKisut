extends Node3D
## The games field (Pelikenttä) between the fishing pond and the windmill: a small football
## pitch of mown grass with two goals, the house of the balls (a giant football with a cat's
## ears), a stand with a striped roof, a board for the goals, flags and bunting. The game
## itself is in football.gd, which makes this.
##
## Everything is placed in metres from the middle of the field: x east, y south. The long
## side lies east and west; the road comes in from the north through a gate, and those who
## watch sit in the south. Free for other games: the strip from the gate to the corners of
## the pitch (y from -7.4 to -4.6), and the ring outside the fences.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Clay := preload("res://scripts/clay.gd")
const Planting := preload("res://scripts/planting.gd")
const Cloth := preload("res://scripts/games/cloth.gd")
const Goal := preload("res://scripts/games/goal.gd")
const PITCH_SHADER := preload("res://shaders/game_pitch.gdshader")

## The pitch from its middle to its edges.
const PITCH := Vector2(6.0, 3.75)
const HOUSE_AT := Vector2(0.0, 6.0)
const STAND_AT := Vector2(4.05, 5.35)
const BOARD_AT := Vector2(-3.35, 5.25)
const GATE_AT := Vector2(0.1, -6.35)

## Set before it is added.
var world
var middle: Vector3
## The goals in the west and in the east.
var west: Goal
var east: Goal
var house: Node3D
var stand: Node3D
var board: Node3D
## The wooden balls that count the goals: bones red0..2 and blue0..2.
var score: Skeleton3D
## The bell turns about this.
var bell: Node3D

var _plants: Planting


func _ready() -> void:
	middle = world.village(world.FIELD_AT)
	_build_pitch()
	west = _add_goal(Vector2(-PITCH.x, 0.0))
	east = _add_goal(Vector2(PITCH.x, 0.0))
	_build_house()
	_build_stand()
	_build_board()
	_build_fences()
	_build_cloth()


## A direction from the middle of the planet, `at` metres from the middle of the field.
func dir(at: Vector2) -> Vector3:
	return world.around(world.FIELD_AT, at)


## The place on the ground there, or `lift` metres above it.
func spot(at: Vector2, lift := 0.0) -> Vector3:
	var way := dir(at)
	return world.planet.ground_point(way) + way * lift


## Stands `node` there with its front toward `ahead` (metres too).
func stand_at(node: Node3D, at: Vector2, ahead: Vector2) -> void:
	var way := dir(at)
	node.transform = Transform3D(world.planet.upright_basis(way, dir(ahead)), world.planet.ground_point(way))
	add_child(node)


## Where a point is on the field, in metres (x east, y south).
func where(point: Vector3) -> Vector2:
	var out := point.normalized()
	var south: Vector3 = (world.planet.plaza_south - middle * world.planet.plaza_south.dot(middle)).normalized()
	var east_way := middle.cross(south).normalized()
	var angle := middle.angle_to(out)
	var flat := (out - middle * out.dot(middle))
	if flat.length() < 0.00001:
		return Vector2.ZERO
	flat = flat.normalized() * angle * world.planet.ground_radius
	return Vector2(flat.dot(east_way), flat.dot(south))


## The way along the ground (a Vector3 of length 1) at `point` for a way on the field.
func way_at(point: Vector3, on_field: Vector2) -> Vector3:
	var out := point.normalized()
	var south: Vector3 = (world.planet.plaza_south - out * world.planet.plaza_south.dot(out)).normalized()
	return (out.cross(south).normalized() * on_field.x + south * on_field.y).normalized()


## The other way round: a speed in the world as (east, up, south).
func flat(point: Vector3, speed: Vector3) -> Vector3:
	var out := point.normalized()
	var south: Vector3 = (world.planet.plaza_south - out * world.planet.plaza_south.dot(out)).normalized()
	return Vector3(speed.dot(out.cross(south).normalized()), speed.dot(out), speed.dot(south))


# ------------------------------------------------------------ the pitch

func _build_pitch() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := PITCH + Vector2(1.0, 1.0)
	var cols := 30
	var rows := 20
	for j in rows + 1:
		for i in cols + 1:
			var at := Vector2(lerpf(-half.x, half.x, float(i) / cols), lerpf(-half.y, half.y, float(j) / rows))
			var way := dir(at)
			tool.set_normal(way)
			tool.set_uv(at)
			tool.add_vertex(world.planet.ground_point(way) + way * 0.014)
	for j in rows:
		for i in cols:
			var a := j * (cols + 1) + i
			for k: int in [a, a + 1, a + cols + 1, a + 1, a + cols + 2, a + cols + 1]:
				tool.add_index(k)
	var paint := ShaderMaterial.new()
	paint.shader = PITCH_SHADER
	paint.set_shader_parameter(&"size", PITCH)
	for part: Array in [["grass", Pal.LAWN], ["strip", Pal.LAWN_PATCH], ["chalk", Pal.WHITE]]:
		paint.set_shader_parameter(StringName(part[0] + "_lit"), part[1][0])
		paint.set_shader_parameter(StringName(part[0] + "_shade"), part[1][1])
	var sheet := MeshInstance3D.new()
	sheet.name = "Pitch"
	sheet.mesh = tool.commit()
	sheet.material_override = paint
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet)


func _add_goal(at: Vector2) -> Goal:
	var goal := Goal.new()
	goal.name = "GoalWest" if at.x < 0.0 else "GoalEast"
	stand_at(goal, at, Vector2.ZERO)
	return goal


# ------------------------------------------------------------ those who stand round it

## For the studio as well: --make=res://scripts/games/field.gd:ball_house
static func ball_house() -> Node3D:
	var node := Node3D.new()
	node.name = "BallHouse"
	Clay.still(node, "game_ball_house")
	Clay.still(node, "game_ball_house_wood")
	return node


func _build_house() -> void:
	house = ball_house()
	stand_at(house, HOUSE_AT, Vector2.ZERO)
	var body := StaticBody3D.new()
	house.add_child(body)
	_ball_shape(body, Vector3(0.0, 1.16, 0.0), 1.5)
	_box_shape(body, Vector3(0.0, 0.6, -1.15), Vector3(1.03, 1.25, 0.65))
	body.set_meta("bounce", 0.8)
	_keep(HOUSE_AT, 2.0)


func _build_stand() -> void:
	stand = Node3D.new()
	stand.name = "Stand"
	Clay.still(stand, "game_stand")
	stand_at(stand, STAND_AT, STAND_AT + Vector2(-0.75, -2.0))
	var body := StaticBody3D.new()
	body.collision_layer = 1
	stand.add_child(body)
	_box_shape(body, Vector3(0.0, 0.14, -0.26), Vector3(2.75, 0.33, 0.38))
	_box_shape(body, Vector3(0.0, 0.28, 0.24), Vector3(2.75, 0.61, 0.38))
	var poles := StaticBody3D.new()
	poles.collision_layer = 4
	stand.add_child(poles)
	for x: float in [-1.45, 1.45]:
		for z: float in [-0.46, 0.50]:
			_box_shape(poles, Vector3(x, 1.0, z), Vector3(0.08, 2.0, 0.08))
	_keep(STAND_AT, 1.9)


func _build_board() -> void:
	board = Node3D.new()
	board.name = "Scoreboard"
	Clay.still(board, "game_scoreboard")
	stand_at(board, BOARD_AT, BOARD_AT + Vector2(0.55, -2.0))
	score = Clay.body("game_score_balls")
	board.add_child(score)
	bell = Node3D.new()
	bell.name = "Bell"
	bell.position = Clay.mark("game_scoreboard", "bell")
	board.add_child(bell)
	Clay.still(bell, "game_bell")
	var body := StaticBody3D.new()
	board.add_child(body)
	for x: float in [-0.86, 0.86]:
		_box_shape(body, Vector3(x, 1.0, 0.0), Vector3(0.12, 2.1, 0.12))
	_box_shape(body, Vector3(0.0, 1.36, 0.0), Vector3(1.7, 1.0, 0.09))
	_keep(BOARD_AT, 1.5)


## Woven fences behind the goals, the gate, and all the poles.
func _build_fences() -> void:
	_plants = Planting.new()
	world.add_part(_plants, "FieldFences")
	var body := StaticBody3D.new()
	body.name = "Fences"
	add_child(body)
	for s: float in [-1.0, 1.0]:
		for k in 4:
			var a := deg_to_rad((k - 1.5) * 15.4)
			var at := Vector2((2.4 + 5.15 * cos(a)) * s, 5.15 * sin(a))
			var way := dir(at)
			# (Its broad side looks toward the pitch.)
			var toward := dir(at - Vector2(cos(a) * s, sin(a)))
			var frame: Basis = world.planet.upright_basis(way, toward)
			_plants.put("game_wattle", way, 1.0, _turn_of(way, toward))
			var shape := CollisionShape3D.new()
			shape.shape = BoxShape3D.new()
			shape.shape.size = Vector3(1.36, 0.80, 0.11)
			shape.transform = Transform3D(frame, world.planet.ground_point(way) + way * 0.18)
			body.add_child(shape)
			world.note_thing(way, 0.8)
	var gate := Node3D.new()
	gate.name = "Gate"
	Clay.still(gate, "game_gate")
	stand_at(gate, GATE_AT, GATE_AT + Vector2(0.0, -3.0))
	var posts := StaticBody3D.new()
	posts.collision_layer = 4
	gate.add_child(posts)
	for s: float in [-1.0, 1.0]:
		_box_shape(posts, Vector3(1.02 * s, 0.9, 0.0), Vector3(0.14, 1.9, 0.14))
		_box_shape(posts, Vector3(1.42 * s, 0.2, 0.04), Vector3(0.80, 0.68, 0.10))


## The turn that Planting needs to make something at `way` look toward `toward`.
func _turn_of(way: Vector3, toward: Vector3) -> float:
	var usual: Vector3 = -world.planet.upright_basis(way, world.planet.plaza_dir).z
	var wanted: Vector3 = -world.planet.upright_basis(way, toward).z
	return usual.signed_angle_to(wanted, way)


# ------------------------------------------------------------ cloth

const LONG_POLES := [Vector2(5.95, 4.75), Vector2(-5.55, 4.85)]
const LONG_POLE := 3.7
const LINE_POLES := [Vector2(-3.0, -5.9), Vector2(-5.6, -5.15)]


func _build_cloth() -> void:
	var cloth := Cloth.new([Pal.RED, Pal.WHITE, Pal.YELLOW, Pal.LEAF, Pal.DENIM, Pal.CREAM])
	var out := middle
	var ropes := Node3D.new()
	add_child(ropes)
	# The striped roof over the stand.
	cloth.awning(stand.transform * Transform3D(Basis(), Vector3(0.0, 0.0, 0.02)), 3.14, 1.24, 1.66, 2.06, 9, 0, 5)
	# Long flags at both ends, and small ones in between.
	var wind := way_at(spot(Vector2.ZERO), Vector2(-1.0, -0.35))
	var tops: Array[Vector3] = []
	for at: Vector2 in LONG_POLES:
		_plants.put("game_pole", dir(at), Vector3(1.25, LONG_POLE, 1.25), 0.4)
		tops.append(spot(at, LONG_POLE - 0.10))
	cloth.pennant(tops[0], wind, out, 1.35, 0.42, 0, 1, true)
	cloth.pennant(tops[1], wind, out, 1.35, 0.42, 4, 1, true)
	var ears: Array[Vector3] = []
	for s: float in [1.0, -1.0]:
		ears.append(house.transform * Vector3(s * 1.03, 2.86, 0.02))
	var lines: Array = [cloth.bunting(tops[0] - out * 0.55, ears[0], 0.34, out, 0.36, 0.25, 0), cloth.bunting(ears[1], tops[1] - out * 0.55, 0.34, out, 0.36, 0.25, 2)]
	for line: PackedVector3Array in lines:
		Build.rope(ropes, Array(line), _even(line.size(), 0.009), Mat.pair(Pal.CREAM), 4, 1)
	# Little flags at the corners.
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			var at := Vector2(PITCH.x * x, PITCH.y * y)
			_plants.put("game_pole", dir(at), Vector3(0.62, 0.92, 0.62), 0.0)
			cloth.pennant(spot(at, 0.89), wind, out, 0.34, 0.21, 2 if x * y > 0.0 else 0)
	_hang_shirts(cloth, ropes)
	add_child(cloth.done())
	Build.bake(ropes)
	Build.no_shadows(ropes)
	_plants.finish()


func _even(count: int, thick: float) -> Array:
	var all := []
	all.resize(count)
	all.fill(thick)
	return all


## The shirts of both teams are drying on a line by the gate.
func _hang_shirts(cloth: Cloth, ropes: Node3D) -> void:
	var a := spot(LINE_POLES[0], 1.42)
	var b := spot(LINE_POLES[1], 1.42)
	for at: Vector2 in LINE_POLES:
		_plants.put("game_pole", dir(at), Vector3(0.95, 1.50, 0.95), 1.0)
		world.note_thing(dir(at), 0.5)
	var up := a.normalized()
	var line := []
	for k in 9:
		var t := k / 8.0
		line.append(a.lerp(b, t) - up * 0.16 * 4.0 * t * (1.0 - t))
	Build.rope(ropes, line, _even(9, 0.009), Mat.pair(Pal.CREAM), 4, 1)
	var way := (b - a).normalized()
	for k in 4:
		var t: float = [0.17, 0.39, 0.61, 0.83][k]
		var at := a.lerp(b, t) - up * (0.16 * 4.0 * t * (1.0 - t) + 0.01)
		cloth.shirt(at, way, up, 0.47, 0 if k % 2 == 0 else 4, 1)


# ------------------------------------------------------------ solid shapes

func _box_shape(body: Node3D, at: Vector3, size: Vector3) -> void:
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	shape.position = at
	body.add_child(shape)


func _ball_shape(body: Node3D, at: Vector3, radius: float) -> void:
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	shape.shape.radius = radius
	shape.position = at
	body.add_child(shape)


## Wild things and landing rockets keep off.
func _keep(at: Vector2, size: float) -> void:
	world.note_thing(dir(at), size)
