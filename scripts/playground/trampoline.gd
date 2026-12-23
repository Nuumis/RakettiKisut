extends "res://scripts/playground/act.gd"
## The trampoline: the head of a big ginger cat, whose face is the mat. She walks up the two steps
## or jumps onto it, and it throws her up: the mat sinks under her, her knees bend, and off she
## goes. A press of the jump button while she touches it sends her higher every time (and in the air
## her usual tricks work). It shuts its eyes when somebody lands on its nose.
##
## Its body is in the group "trampoline", as all soft things (player.gd), but she never falls onto
## it: this catches her a moment before.

const Timber := preload("res://scripts/playground/timber.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Moves := preload("res://scripts/moves.gd")
const SHADER := preload("res://shaders/playground.gdshader")

const HIGH := 0.50            # how high the mat is (MAT in models/playground_toys.py)
const WIDE := 1.27
const ROUND := 1.74           # as far out as this it catches her, and draws her onto the mat
## How fast it throws her up at least and at most (metres per second), and what a press in time gives.
const LEAST := 8.2
const MOST := 14.0
const MORE := 2.6

var bounces := 0

var _paint: ShaderMaterial
var _since := 0.0
var _long := 0.25
var _deep := 0.2
var _fall := 0.0
var _along := Vector3.ZERO
var _pressed := false
var _at := Vector2.ZERO
var _ringing := 0.0           # how much the mat still swings after she has gone
var _clock := 0.0
var _rest := 0.0


func _ready() -> void:
	var mat := MeshInstance3D.new()
	mat.mesh = _weave()
	mat.position.y = HIGH
	mat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_paint = ShaderMaterial.new()
	_paint.shader = SHADER
	_paint.set_shader_parameter(&"what", 1)
	_paint.set_shader_parameter(&"dip", Vector4(0.0, 0.0, 0.0, WIDE))
	mat.material_override = _paint
	add_child(mat)
	var solid := StaticBody3D.new()
	solid.collision_layer = 4
	solid.collision_mask = 0
	solid.add_to_group("trampoline")
	solid.set_meta("bounce", 0.0)  # (this toy throws her up itself, not player.gd)
	var disc := CylinderShape3D.new()
	disc.radius = 1.64
	disc.height = 0.16
	var shape := CollisionShape3D.new()
	shape.shape = disc
	shape.position.y = HIGH - 0.05
	solid.add_child(shape)
	add_child(solid)
	# The steps are a slope for her feet.
	var steps := StaticBody3D.new()
	steps.collision_layer = 4
	steps.collision_mask = 0
	var slope := ConvexPolygonShape3D.new()
	slope.points = PackedVector3Array([Vector3(-0.32, -0.1, -2.42), Vector3(0.32, -0.1, -2.42), Vector3(-0.32, 0.52, -1.60), Vector3(0.32, 0.52, -1.60), Vector3(-0.32, -0.1, -1.6), Vector3(0.32, -0.1, -1.6)])
	var ramp := CollisionShape3D.new()
	ramp.shape = slope
	steps.add_child(ramp)
	add_child(steps)


func _weave() -> ArrayMesh:
	const RINGS := 9
	const SIDES := 30
	var points := PackedVector3Array([Vector3.ZERO])
	var uv := PackedVector2Array([Vector2.ZERO])
	var corners := PackedInt32Array()
	for r in range(1, RINGS + 1):
		for k in SIDES:
			var way := Vector2.from_angle(k * TAU / SIDES) * r / RINGS
			points.append(Vector3(way.x * WIDE, 0.0, way.y * WIDE))
			uv.append(Vector2(-way.x, way.y))
	for k in SIDES:
		var n := (k + 1) % SIDES
		corners.append_array([0, 1 + k, 1 + n])
		for r in RINGS - 1:
			var a := 1 + r * SIDES
			corners.append_array([a + k, a + SIDES + k, a + n, a + n, a + SIDES + k, a + SIDES + n])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = corners
	var normals := PackedVector3Array()
	normals.resize(points.size())
	normals.fill(Vector3.UP)
	arrays[Mesh.ARRAY_NORMAL] = normals
	var skin := ArrayMesh.new()
	skin.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	skin.custom_aabb = AABB(Vector3(-WIDE, -0.5, -WIDE), Vector3(WIDE * 2.0, 0.7, WIDE * 2.0))
	return skin


func _physics_process(delta: float) -> void:
	if not busy:
		var who := player()
		if who.riding or who.global_position.distance_squared_to(global_position) > 60.0:
			_settle(delta)
			return
		var at := to_local(who.global_position)
		var up := global_basis.y.normalized()
		var rising: float = who.velocity.dot(up)
		if who.is_on_floor() and at.z < -ROUND and at.z > -2.3 and absf(at.x) < 0.42 and at.y > 0.03 and who.velocity.dot(global_basis.z) > 0.8:
			# Up the steps: from the last one she hops onto it by herself.
			who.girl.jump()
			who.launch(global_basis * Vector3(-at.x * 1.4, 4.6, 2.6))
			Sfx.play("jump", -12.0, 1.3)
			return
		if Vector2(at.x, at.z).length() < ROUND and at.y > HIGH - 0.35 and (rising < 0.6 or who.is_on_floor()) and at.y + rising * delta < HIGH + 0.075:
			_catch(maxf(0.0, -rising))
	_settle(delta)
	super(delta)


func _catch(fall: float) -> void:
	var who := player()
	var up := global_basis.y.normalized()
	_along = who.velocity - up * who.velocity.dot(up)
	begin()
	_fall = fall
	_since = 0.0
	_pressed = Input.is_action_pressed("jump") and not Game.input_blocked()
	var hard := clampf(fall / MOST, 0.0, 1.0)
	_deep = lerpf(0.13, 0.36, hard)
	_long = lerpf(0.22, 0.30, hard)
	_at = Vector2(seat.position.x, seat.position.z)
	Sfx.play("boing", -11.0 + 5.0 * hard, lerpf(1.15, 0.86, hard) * randf_range(0.97, 1.03))


func _act(delta: float) -> void:
	_since += delta
	if Input.is_action_just_pressed("jump") and not Game.input_blocked():
		_pressed = true
	var k := clampf(_since / _long, 0.0, 1.0)
	# Down quickly, a moment at the bottom, and up.
	var sink := sin(PI * pow(k, 0.82))
	var inside := Vector2(seat.position.x, seat.position.z)
	seat.position += global_basis.inverse() * _along * 0.4 * delta
	if inside.length() > WIDE - 0.25:
		var onto := inside.normalized() * (inside.length() - (WIDE - 0.25)) * minf(1.0, delta * 14.0)
		seat.position -= Vector3(onto.x, 0.0, onto.y)
	seat.position.y = lerpf(seat.position.y, HIGH - _deep * sink * _edge(inside), 1.0 - exp(-60.0 * delta))
	_at = Vector2(seat.position.x, seat.position.z)
	var bend := sink * lerpf(0.55, 1.0, _deep / 0.36)
	body.up_goal = -0.13 * bend
	body.up_quick = 34.0
	body.want([0.95 * bend, 0.95 * bend, 1.75 * bend, 1.75 * bend, lerpf(0.9, -0.5, bend) + 2.0 * smoothstep(0.55, 1.0, k), lerpf(0.9, -0.5, bend) + 2.0 * smoothstep(0.55, 1.0, k), 0.45, 0.45, 0.5, 0.5, 0.05, -0.28 * bend])
	body.laugh = _fall > 6.0
	if k >= 1.0:
		_throw()


func _edge(at: Vector2) -> float:
	return clampf(1.15 - pow(at.length() / WIDE, 2.0), 0.35, 1.0)


func _throw() -> void:
	var rising := clampf(maxf(LEAST, _fall * 0.90), LEAST, MOST)
	if _pressed:
		rising = minf(rising + MORE, MOST)
	if Game.has_effect("jump"):
		rising *= 1.45
	bounces += 1
	var up := global_basis.y.normalized()
	var home := global_basis * Vector3(-_at.x, 0.0, -_at.y)
	_ringing = _deep
	_clock = 0.0
	player().girl.jump()
	Sfx.play("jump", -9.0, 1.1 + rising * 0.02)
	if _pressed and rising > 11.0:
		Puffs.ring(player(), seat.global_position, up, 7, 0.6)
		if bounces % 3 == 0:
			Sfx.play("wee", -9.0, randf_range(0.95, 1.1))
	let_go(_along + home * 0.35 + up * rising, 0.2)
	player()._rest_in_air()
	Moves.note("jump")


## The mat under her, or swinging by itself when she has gone.
func _settle(delta: float) -> void:
	var deep := 0.0
	if busy:
		deep = (HIGH - seat.position.y) / 1.37
		_rest = 0.0
	elif _ringing > 0.004:
		_clock += delta
		deep = -_ringing * 0.45 * sin(_clock * 24.0) * exp(-_clock * 4.6)
		if _clock > 1.4:
			_ringing = 0.0
	elif _rest > 0.4:
		return
	else:
		_rest += delta
	_paint.set_shader_parameter(&"dip", Vector4(_at.x, _at.y, deep, WIDE))
	_paint.set_shader_parameter(&"squeeze", 1.0 if busy or _ringing > 0.0 and _clock < 0.22 else 0.0)
