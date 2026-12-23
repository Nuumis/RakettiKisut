extends Node3D
## Leija's kite in her hand (meadow.gd makes this, at the spool in the grass). She walks and runs with it wherever she likes:
## the wind always blows the way she looks, so she has it before her eyes. When she runs it climbs and takes more string, when
## she stands still it sinks and sways, and when she jumps it turns a loop. Each time it is another kite. □ winds it in;
## so does everything that needs her hands: sitting on something, swimming, going in.
##
##   flight.take()    she takes it          flight.give_back()    flight.flying

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Cloth := preload("res://scripts/cloth.gd")
const Paint := preload("res://scripts/props/paint.gd")
const Puffs := preload("res://scripts/puffs.gd")
const SKIN := preload("res://shaders/props.gdshader")
const LINE := preload("res://shaders/kite_line.gdshader")

const KITES := ["diamond", "fish", "cat"]
const LOW := 19.0          # how high it stands (degrees) and how much string is out, standing and running
const HIGH := 37.0
const SHORT := 4.4
const LONG := 9.5
const LOOP := 1.05         # seconds
const TAIL := 11
const LINK := 0.17

var world
var pegged: Node3D         # the kite on the spool, hidden meanwhile
var flying := false

var _kite: Node3D
var _which := -1
var _at := Vector3.ZERO
var _speed := Vector3.ZERO
var _ahead := Vector3.ZERO
var _long := SHORT
var _rise := 0.0
var _loop := -1.0
var _turns := 0
var _was_up := false
var _roll := 0.0
var _time := 0.0
var _tail: PackedVector3Array = []
var _tail_was: PackedVector3Array = []
var _lines: MeshInstance3D
var _drawn := ArrayMesh.new()
var _points := PackedVector3Array()
var _colors := PackedColorArray()
var _pose: Callable
var _rustle := 1.0

static var _sewn := {}


func _ready() -> void:
	add_to_group("interactable")
	set_process(false)


# ------------------------------------------------------------ the button

func reach_distance(from: Vector3) -> float:
	if flying:
		return 2.35  # (after everything else that is near)
	if world.player.riding or world.player.swimming:
		return INF
	return from.distance_to(global_position)


func prompt() -> String:
	if not flying:
		return "[E]  Lennätä leijaa"
	# (Only at first, and at home.)
	return "[E]  Kelaa leija" if _time < 5.0 or world.player.global_position.distance_to(global_position) < 4.0 else ""


func interact(_who: Node) -> void:
	if not flying:
		take()
	elif _time > 0.8:
		give_back()


func take() -> void:
	flying = true
	_which = (_which + 1) % KITES.size()
	_kite = make(KITES[_which])
	_kite.top_level = true
	add_child(_kite)
	# (The string is made only now: what is there when the planet is ready is thought to stand still, and an empty mesh to
	# be too small to be seen from anywhere.)
	_lines = MeshInstance3D.new()
	_lines.mesh = _drawn
	_lines.top_level = true
	_lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint := ShaderMaterial.new()
	paint.shader = LINE
	_lines.material_override = paint
	add_child(_lines)
	_time = 0.0
	_long = 1.6
	_rise = 0.2
	_loop = -1.0
	_speed = Vector3.ZERO
	_ahead = _look()
	var up: Vector3 = world.player.global_position.normalized()
	_at = world.player.global_position + up * 1.2 + _ahead * 1.2
	_kite.global_position = _at
	_tail.resize(TAIL)
	for k in TAIL:
		_tail[k] = _at - up * LINK * k
	_tail_was = _tail.duplicate()
	if is_instance_valid(pegged):
		pegged.visible = false
	var spool := Node3D.new()
	Build.cylinder(spool, 0.030, 0.030, 0.085, Mat.pair(Pal.WHITE), Vector3(0.0, -0.03, 0.0), Vector3(0.0, 0.0, 90.0))
	for side: float in [-1.0, 1.0]:
		Build.cylinder(spool, 0.046, 0.046, 0.018, Mat.pair(Pal.RED), Vector3(0.050 * side, -0.03, 0.0), Vector3(0.0, 0.0, 90.0))
	_pose = _holding
	world.player.girl.hold_thing(spool)
	world.player.girl.pose_as(_pose, 0.25)
	set_process(true)
	Sfx.play("whoosh", -13.0, 1.25)


func give_back() -> void:
	if not flying:
		return
	flying = false
	set_process(false)
	Sfx.play("ratchet", -16.0, 1.4)
	Sfx.play("cloth", -13.0, 1.2)
	Puffs.stars(self, _hand(), world.player.global_position.normalized())
	_kite.queue_free()
	_lines.queue_free()
	_drawn.clear_surfaces()
	if is_instance_valid(pegged):
		pegged.visible = true
	if is_instance_valid(world.player) and world.player.girl._posture == _pose:
		world.player.girl.pose_as()
		world.player.girl.hold_thing(null)


## Her right hand is up; all the rest of her walks, runs and jumps as always.
func _holding(_t: float, _girl: Node) -> Dictionary:
	var pull := 0.10 * sin(_time * 2.3) + 0.25 * maxf(0.0, sin(_loop * PI)) * float(_loop >= 0.0)
	return {"pose": [null, null, null, null, null, 1.75 + pull, null, 0.10, null, 0.55, null, null], "laugh": _loop >= 0.0}


func _hand() -> Vector3:
	return world.player.girl._own_r.global_position


## The way the camera looks, along the ground.
func _look() -> Vector3:
	var up: Vector3 = world.player.global_position.normalized()
	var way: Vector3 = -world.player.rig.camera.global_basis.z
	way -= up * way.dot(up)
	return way.normalized() if way.length() > 0.05 else -world.player.global_basis.z


# ------------------------------------------------------------ flying

func _process(delta: float) -> void:
	var player = world.player
	delta = minf(delta, 0.05)
	_time += delta
	if player.riding or player.swimming or player.indoors or not player.is_visible_in_tree() or player.girl._posture != _pose:
		give_back()
		return
	var up: Vector3 = player.global_position.normalized()
	var fast := clampf(player.velocity.slide(up).length() / 7.5, 0.0, 1.0)
	# The string runs out quickly and is wound in slowly; it climbs in the same way.
	_long = move_toward(_long, lerpf(SHORT, LONG, fast), delta * (3.2 if fast > 0.3 or _time < 2.0 else 0.9))
	_rise = move_toward(_rise, fast, delta * (0.65 if fast > _rise else 0.22))
	_ahead = (_ahead - up * _ahead.dot(up)).normalized().slerp(_look(), 1.0 - exp(-delta * 1.7)).normalized()
	var side := _ahead.cross(up).normalized()
	var t := _time
	var wide := lerpf(0.26, 0.13, _rise)
	var way := (_ahead + side * (wide * sin(t * 0.9) + 0.06 * sin(t * 2.3))).normalized()
	var high := deg_to_rad(lerpf(LOW, HIGH, _rise) + 3.5 * sin(t * 0.63) + 1.5 * sin(t * 1.9))
	var hand := _hand()
	var goal := hand + (way * cos(high) + up * sin(high)) * _long
	# A jump: a loop, with her laugh in it.
	var in_air: bool = not player.is_on_floor()
	if in_air and not _was_up and _loop < 0.0 and _time > 1.0 and player.velocity.dot(up) > 1.0:
		_loop = 0.0
		_turns += 1
		Sfx.play("whoosh", -12.0, randf_range(1.35, 1.55))
	_was_up = in_air
	var around := 0.0
	if _loop >= 0.0:
		_loop += delta / LOOP
		if _loop >= 1.0:
			_loop = -1.0
			Sfx.play("chime", -17.0, randf_range(1.2, 1.4))
		else:
			around = TAU * smoothstep(0.0, 1.0, _loop)
			goal += (up * (1.0 - cos(around)) + side * sin(around)) * 1.15
	var stiff := 46.0 if _loop >= 0.0 else 11.0
	_speed += ((goal - _at) * stiff - _speed * (sqrt(stiff) * 1.7)) * delta
	_at += _speed * delta
	# The string does not stretch, and the kite stays out of the grass.
	var off := _at - hand
	if off.length() > _long + 1.4:
		_at = hand + off.normalized() * (_long + 1.4)
	var ground: float = (world.planet.ground_point(_at.normalized()) as Vector3).length() + 1.3
	if _at.length() < ground:
		_at = _at.normalized() * ground
	_roll = lerpf(_roll, clampf(-_speed.dot(side) * 0.16, -0.6, 0.6), 1.0 - exp(-delta * 5.0))
	var face := Transform3D(Basis(), _at).looking_at(hand, up)
	face.basis = face.basis * Basis(Vector3.BACK, _roll - around) * Basis(Vector3.RIGHT, deg_to_rad(-16.0))
	_kite.global_transform = face
	_wag(delta, face * Vector3(0.0, -0.66, 0.0), up)
	_draw_lines(hand, face * Vector3(0.0, 0.08, -0.05), up)
	_rustle -= delta
	if _rustle < 0.0:
		_rustle = randf_range(1.4, 3.2) / (1.0 + fast)
		Sfx.play("cloth", -24.0 + 5.0 * fast, randf_range(1.3, 1.7))


## The tail hangs on the kite's foot and follows it, link by link.
func _wag(delta: float, foot: Vector3, up: Vector3) -> void:
	var blow := _ahead * 2.6 - up * 3.2
	for k in TAIL:
		var now := _tail[k]
		var wave := up.cross(_ahead) * sin(_time * 5.0 - k * 0.9) * 2.4
		_tail[k] = now + (now - _tail_was[k]) * 0.93 + (blow + wave) * delta * delta
		_tail_was[k] = now
	_tail[0] = foot
	for round_ in 3:
		for k in range(1, TAIL):
			var way := _tail[k] - _tail[k - 1]
			_tail[k] = _tail[k - 1] + way.normalized() * minf(way.length(), LINK)


func _draw_lines(hand: Vector3, nose: Vector3, up: Vector3) -> void:
	_drawn.clear_surfaces()
	_points.clear()
	_colors.clear()
	var eye: Vector3 = world.player.rig.camera.global_position
	var sag := up * -0.055 * hand.distance_to(nose) * (1.0 - 0.6 * _rise)
	var last := hand
	for k in range(1, 15):
		var part := k / 14.0
		var at := hand.lerp(nose, part) + sag * 4.0 * part * (1.0 - part)
		_strip(last, at, 0.0035 + 0.0009 * eye.distance_to(at), eye, Color("6d4a3c"))
		last = at
	for k in range(1, TAIL):
		_strip(_tail[k - 1], _tail[k], 0.014, eye, Color("fff4dc"))
	var colors := [Color("e2323b"), Color("ffcf3e"), Color("4f86c6"), Color("f29aa8"), Color("6fb35b")]
	for k in range(2, TAIL, 2):
		var along := (_tail[k] - _tail[k - 1]).normalized()
		var out := along.cross(eye - _tail[k]).normalized()
		out = out.rotated(along, 0.5 * sin(_time * 4.0 + k))
		for side: float in [-1.0, 1.0]:
			for p: Vector3 in [_tail[k], _tail[k] + out * 0.15 * side + along * 0.075, _tail[k] + out * 0.15 * side - along * 0.075]:
				_points.append(p)
				_colors.append(colors[(k / 2) % colors.size()])
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = _points
	all[Mesh.ARRAY_COLOR] = _colors
	_drawn.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)


func _strip(a: Vector3, b: Vector3, wide: float, eye: Vector3, color: Color) -> void:
	var out := (b - a).cross(eye - a).normalized() * wide
	for p: Vector3 in [a - out, a + out, b + out, a - out, b + out, b - out]:
		_points.append(p)
		_colors.append(color)


# ------------------------------------------------------------ the kites

## One kite, its face toward -Z, its middle at zero.
static func make(which: String) -> MeshInstance3D:
	if not _sewn.has(which):
		_sewn[which] = _sew(which)
	var kite := MeshInstance3D.new()
	kite.mesh = _sewn[which]
	kite.material_override = Paint.with([Pal.RED, Pal.YELLOW, Pal.WHITE, Pal.DENIM, Pal.ROSE, Pal.DARK, Pal.GINGER, Pal.LEAF], SKIN)
	return kite


static func _oval(middle: Vector2, half: Vector2, many := 14, turn := 0.0) -> Array:
	var out := []
	for k in many:
		out.append(middle + (Vector2.from_angle(TAU * k / many) * half).rotated(turn))
	return out


## A flat piece of cloth in the layer `out`, to be seen from both sides. The whole kite is bent a little back at its edges.
static func _piece(sew: Cloth.Sewing, outline: Array, paint: int, out: int) -> void:
	var flat := PackedVector2Array(outline)
	var ids := Geometry2D.triangulate_polygon(flat)
	for side: float in ([-1.0, 1.0] if out > 0 else [-1.0]):
		var points := []
		for p in flat:
			points.append(sew.point(Vector3(p.x, p.y, 0.22 * absf(p.x) + 0.007 * out * side), Vector3(-0.2 * signf(p.x), 0.0, side).normalized(), paint))
		for k in ids.size() / 3:
			sew.piece(points[ids[k * 3]], points[ids[k * 3 + 1]], points[ids[k * 3 + 2]])


static func _sew(which: String) -> ArrayMesh:
	var sew := Cloth.Sewing.new()
	match which:
		"diamond":
			var corners := [Vector2(0.0, 0.66), Vector2(0.48, 0.12), Vector2(0.0, -0.68), Vector2(-0.48, 0.12)]
			for k in 4:
				_piece(sew, [Vector2(0.0, 0.12), corners[k], corners[(k + 1) % 4]], k % 2, 0)
			for s: float in [-1.0, 1.0]:
				_piece(sew, _oval(Vector2(0.145 * s, 0.19), Vector2(0.056, 0.074)), 2, 1)
				_piece(sew, _oval(Vector2(0.145 * s, 0.18), Vector2(0.028, 0.044)), 5, 2)
				_piece(sew, _oval(Vector2(0.235 * s, 0.05), Vector2(0.04, 0.026)), 4, 1)
			_piece(sew, _oval(Vector2(0.0, 0.065), Vector2(0.034, 0.024)), 4, 1)
		"fish":
			# A carp, seen from above, swimming up into the sky.
			for s: float in [-1.0, 1.0]:
				_piece(sew, [Vector2(0.17 * s, 0.30), Vector2(0.47 * s, 0.20), Vector2(0.52 * s, 0.04), Vector2(0.36 * s, 0.02), Vector2(0.18 * s, 0.10)], 1, 0)
				_piece(sew, [Vector2(0.12 * s, -0.18), Vector2(0.30 * s, -0.27), Vector2(0.27 * s, -0.38), Vector2(0.09 * s, -0.32)], 1, 0)
				_piece(sew, [Vector2(0.0, -0.44), Vector2(0.10 * s, -0.50), Vector2(0.30 * s, -0.84), Vector2(0.17 * s, -0.84), Vector2(0.0, -0.66)], 6, 0)
			_piece(sew, [Vector2(0.0, 0.72), Vector2(0.11, 0.67), Vector2(0.20, 0.54), Vector2(0.235, 0.34), Vector2(0.225, 0.12), Vector2(0.17, -0.14), Vector2(0.09, -0.40), Vector2(0.04, -0.56),
					Vector2(-0.04, -0.56), Vector2(-0.09, -0.40), Vector2(-0.17, -0.14), Vector2(-0.225, 0.12), Vector2(-0.235, 0.34), Vector2(-0.20, 0.54), Vector2(-0.11, 0.67)], 2, 1)
			_piece(sew, _oval(Vector2(0.03, 0.42), Vector2(0.13, 0.10), 14, 0.3), 0, 2)
			_piece(sew, _oval(Vector2(-0.07, 0.10), Vector2(0.10, 0.15), 14, 0.2), 6, 2)
			_piece(sew, _oval(Vector2(0.05, -0.18), Vector2(0.075, 0.11), 14, -0.2), 0, 2)
			for s: float in [-1.0, 1.0]:
				_piece(sew, _oval(Vector2(0.125 * s, 0.555), Vector2(0.034, 0.042)), 5, 3)
		"cat":
			for s: float in [-1.0, 1.0]:
				_piece(sew, [Vector2(0.10 * s, 0.38), Vector2(0.43 * s, 0.72), Vector2(0.47 * s, 0.20)], 6, 0)
				_piece(sew, [Vector2(0.21 * s, 0.40), Vector2(0.38 * s, 0.58), Vector2(0.40 * s, 0.30)], 4, 1)
			_piece(sew, _oval(Vector2(0.0, 0.02), Vector2(0.52, 0.44), 22), 6, 2)
			_piece(sew, [Vector2(-0.05, 0.45), Vector2(0.05, 0.45), Vector2(0.0, 0.24)], 2, 3)
			_piece(sew, _oval(Vector2(0.0, -0.17), Vector2(0.25, 0.17), 18), 2, 3)
			_piece(sew, [Vector2(-0.055, -0.045), Vector2(0.055, -0.045), Vector2(0.0, -0.11)], 4, 4)
			for s: float in [-1.0, 1.0]:
				_piece(sew, _oval(Vector2(0.21 * s, 0.10), Vector2(0.058, 0.082)), 5, 3)
				_piece(sew, _oval(Vector2(0.225 * s, 0.13), Vector2(0.018, 0.024), 8), 2, 4)
				# A smile, and whiskers.
				var bow := []
				for k in 7:
					bow.append(Vector2((0.005 + 0.11 * k / 6.0) * s, -0.17 - 0.045 * sin(PI * k / 6.0)))
				for k in range(6, -1, -1):
					bow.append(bow[k] + Vector2(0.0, 0.020))
				_piece(sew, bow, 5, 4)
				for k in 2:
					_piece(sew, [Vector2(0.30 * s, -0.10 - 0.09 * k), Vector2(0.56 * s, -0.06 - 0.13 * k), Vector2(0.56 * s, -0.075 - 0.13 * k), Vector2(0.30 * s, -0.12 - 0.09 * k)], 5, 3)
			# A bow under its chin.
			for s: float in [-1.0, 1.0]:
				_piece(sew, [Vector2(0.0, -0.50), Vector2(0.22 * s, -0.40), Vector2(0.22 * s, -0.62)], 0, 3)
			_piece(sew, _oval(Vector2(0.0, -0.50), Vector2(0.05, 0.05), 10), 1, 4)
	return sew.done()
