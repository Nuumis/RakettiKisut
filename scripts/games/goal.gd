extends Node3D
## A small goal for football: a white frame with a cat's ears, and a net that gives way to
## the ball, holds it, and trembles. Its mouth is at z = 0 and looks along -Z; the net is
## behind it (+Z). (The frame is the model game_goal in models/games.py.)

## The ball has gone in.
signal scored(goal: Node3D)

const Clay := preload("res://scripts/clay.gd")
const Noises := preload("res://scripts/games/noises.gd")
const SHADER := preload("res://shaders/game_net.gdshader")

## From the middle to a post, and up to the bar: where the net begins.
const WIDE := 1.25
const HIGH := 1.30
const DEEP := 0.95
## The ball must go in under the bar and between the posts.
const MOUTH := Vector2(1.20, 1.25)

const COLS := 18
const ROWS := 12

## [a point on it, the way out of the goal] for the back and the two sides, as they hang.
var _faces: Array = []
var _paint: ShaderMaterial
var _ago := 100.0
var _inside := 0.0
var _ball: Node3D       # the ball that is in the net now, or null
var _was := {}          # where each ball was a moment ago, seen from here
var _net_body: StaticBody3D


func _ready() -> void:
	Clay.still(self, "game_goal")
	var net := MeshInstance3D.new()
	net.name = "Net"
	net.mesh = _net()
	_paint = ShaderMaterial.new()
	_paint.shader = SHADER
	net.material_override = _paint
	net.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	net.extra_cull_margin = 0.5
	add_child(net)
	_build_solids()


## The wood stops everybody; the net stops her, and the ball only when it comes from outside.
## (Layer 4: the camera sees through it.)
func _build_solids() -> void:
	var frame := StaticBody3D.new()
	frame.name = "Frame"
	frame.collision_layer = 4
	frame.collision_mask = 0
	add_child(frame)
	for s: float in [-1.0, 1.0]:
		_roll(frame, Vector3(WIDE * s, -0.2, 0.0), Vector3(WIDE * s, HIGH + 0.05, 0.0), 0.055)
	_roll(frame, Vector3(-WIDE - 0.08, HIGH, 0.0), Vector3(WIDE + 0.08, HIGH, 0.0), 0.05)
	_net_body = StaticBody3D.new()
	_net_body.name = "NetBody"
	_net_body.collision_layer = 4
	_net_body.collision_mask = 0
	add_child(_net_body)
	var slope := Vector3(0.0, HIGH, 0.03) - Vector3(0.0, 0.0, DEEP)
	_panel(_net_body, [Vector3(-WIDE, HIGH, 0.05), Vector3(WIDE, HIGH, 0.05), Vector3(WIDE, -0.1, DEEP + 0.05), Vector3(-WIDE, -0.1, DEEP + 0.05)], slope.cross(Vector3.RIGHT).normalized() * 0.03)
	for s: float in [-1.0, 1.0]:
		_panel(_net_body, [Vector3(WIDE * s, HIGH, 0.05), Vector3(WIDE * s, -0.1, DEEP + 0.05), Vector3(WIDE * s, -0.1, 0.05)], Vector3(0.02, 0.0, 0.0))


func _roll(body: Node3D, a: Vector3, b: Vector3, r: float) -> void:
	var shape := CollisionShape3D.new()
	shape.shape = CylinderShape3D.new()
	shape.shape.radius = r
	shape.shape.height = a.distance_to(b)
	var y := (b - a).normalized()
	var x := y.cross(Vector3.BACK).normalized()
	shape.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)
	body.add_child(shape)


func _panel(body: Node3D, corners: Array, thick: Vector3) -> void:
	var points := PackedVector3Array()
	for corner: Vector3 in corners:
		points.append(corner - thick)
		points.append(corner + thick)
	var shape := CollisionShape3D.new()
	shape.shape = ConvexPolygonShape3D.new()
	shape.shape.points = points
	body.add_child(shape)


# ------------------------------------------------------------ the net

func _net() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := Vector3(0.0, HIGH - 0.02, 0.03)
	var low := Vector3(0.0, 0.03, DEEP + 0.02)
	var down := low - top
	var out := Vector3(0.0, down.z, -down.y).normalized()
	_faces = [[top, out], [Vector3(-WIDE, 0.0, 0.0), Vector3.LEFT], [Vector3(WIDE, 0.0, 0.0), Vector3.RIGHT]]
	var first := 0
	# The back: from the bar down to the pole on the ground. It hangs a little into the goal.
	for row in ROWS + 1:
		var v := float(row) / ROWS
		for col in COLS + 1:
			var u := float(col) / COLS
			var loose := sin(u * PI) * sin(v * PI)
			var at := top + down * v + Vector3((u * 2.0 - 1.0) * WIDE, 0.0, 0.0) - out * 0.075 * loose
			_knot(tool, at, out, Vector2((u * 2.0 - 1.0) * WIDE, v * down.length()), minf(loose * 1.3, 1.0))
	_weave(tool, first, COLS + 1, ROWS + 1)
	first += (COLS + 1) * (ROWS + 1)
	# The sides: between the post, the pole and the ground.
	for s: float in [-1.0, 1.0]:
		const ACROSS := 8
		for row in ROWS + 1:
			var v := float(row) / ROWS
			for col in ACROSS + 1:
				var u := float(col) / ACROSS
				var y := lerpf(HIGH - 0.02, 0.03, v)
				var z := lerpf(0.03, DEEP + 0.02, v) * u + 0.03 * (1.0 - u)
				var loose := sin(u * PI) * sin(v * PI)
				_knot(tool, Vector3(WIDE * s - s * 0.03 * loose, y, z), Vector3(s, 0.0, 0.0), Vector2(z, -y), minf(loose * 1.2, 1.0))
		_weave(tool, first, ACROSS + 1, ROWS + 1)
		first += (ACROSS + 1) * (ROWS + 1)
	return tool.commit()


func _knot(tool: SurfaceTool, at: Vector3, out: Vector3, uv: Vector2, loose: float) -> void:
	tool.set_normal(out)
	tool.set_uv(uv)
	tool.set_uv2(Vector2(loose, 0.0))
	tool.add_vertex(at)


func _weave(tool: SurfaceTool, first: int, wide: int, high: int) -> void:
	for row in high - 1:
		for col in wide - 1:
			var a := first + row * wide + col
			for k: int in [a, a + 1, a + wide, a + 1, a + wide + 1, a + wide]:
				tool.add_index(k)


## Is this place (seen from the goal) in the goal, behind its mouth?
func holds(at: Vector3, more := 0.0) -> bool:
	return absf(at.x) < WIDE + more and at.z > 0.0 and at.y < HIGH and (at - (_faces[0][0] as Vector3)).dot(_faces[0][1]) < more


## Called for every ball by itself, many times a second: the net gives way and stops it.
func slow(ball: Node3D, delta: float) -> void:
	var at := global_transform.affine_inverse() * ball.global_position
	var r: float = ball.RADIUS
	var before: Vector3 = _was.get(ball, at)
	_was[ball] = at
	var near := at.length_squared() < 16.0
	if not near:
		_let_go(ball)
		return
	if _ball != ball:
		# In through the mouth?
		if before.z <= r and at.z > r and before.distance_to(at) < 1.2 and absf(at.x) < MOUTH.x and at.y < MOUTH.y:
			_ball = ball
			ball.add_collision_exception_with(_net_body)
			scored.emit(self)
		return
	if at.z < -r * 0.5 or not holds(at, 0.75):
		_let_go(ball)
		return
	var turn := global_basis.orthonormalized()
	for face: Array in _faces:
		var out: Vector3 = face[1]
		var deep := (at - (face[0] as Vector3)).dot(out) + r
		if deep <= 0.0:
			continue
		var way := turn * out
		var leaving: float = ball.velocity.dot(way)
		if leaving > 2.2 and _ago > 0.25:
			_strike(at, leaving)
		ball.velocity -= way * (deep * 210.0 + maxf(leaving, 0.0) * 9.0 + 0.0) * delta
		ball.velocity *= exp(-3.2 * delta)
		if deep > 0.42:
			ball.global_position -= way * (deep - 0.42)


func _let_go(ball: Node3D) -> void:
	if _ball == ball:
		_ball = null
		ball.remove_collision_exception_with(_net_body)


func has_ball() -> bool:
	return is_instance_valid(_ball)


## The net trembles from a hit at `at` (seen from the goal).
func _strike(at: Vector3, speed: float) -> void:
	_ago = 0.0
	_paint.set_shader_parameter(&"hit", at)
	_paint.set_shader_parameter(&"hard", clampf(speed / 9.0, 0.2, 1.3))
	Noises.play("net", clampf(-14.0 + speed * 0.9, -14.0, -3.0), randf_range(0.92, 1.1))


func _process(delta: float) -> void:
	if _ago < 4.0 or _inside > 0.0 or _ball != null:
		_ago += delta
		_paint.set_shader_parameter(&"ago", _ago)
		_inside = move_toward(_inside, 1.0 if has_ball() else 0.0, delta * (30.0 if has_ball() else 5.0))
		_paint.set_shader_parameter(&"inside", _inside)
		if has_ball():
			_paint.set_shader_parameter(&"ball", global_transform.affine_inverse() * _ball.global_position)
