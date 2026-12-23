extends Node3D
## The slide from the tower room down into the playroom, once round its post. She sits down at the top, and off she goes.
## All places are in metres of the plan, like everything in the rooms.

const Paint := preload("res://scripts/home/paint.gd")
const Join := preload("res://scripts/home/joinery.gd")
const Pal := preload("res://scripts/pal.gd")

const MIDDLE := Vector2(9.60, 0.0)
const ROUND := 0.85
const TOP := 3.77
const LOW := -0.16
const BED := [Color("66b5ab"), Color("3f8583")]
const RIM := [Color("e05a4b"), Color("a83a42")]
const CREAM := [Color("fbf0d2"), Color("d6c096")]

var room: Node3D
var _line: Array[Vector3] = []
var _run := PackedFloat32Array()
var _who: Node3D
var _mark: Node3D
var _from: Transform3D
var _at := 0.0
var _speed := 0.0
var _time := 0.0


func set_up(in_room: Node3D) -> void:
	room = in_room
	process_mode = Node.PROCESS_MODE_ALWAYS  # (she begins in another room)
	set_physics_process(false)
	var flat := PackedVector2Array()
	for k in 26:
		flat.append(Vector2(MIDDLE.x - ROUND, lerpf(-2.05, 0.0, k / 26.0)))
	for k in 60:
		var a := PI - TAU * k / 60.0
		flat.append(MIDDLE + Vector2(cos(a), sin(a)) * ROUND)
	for k in 17:
		flat.append(Vector2(MIDDLE.x - ROUND, 1.5 * k / 16.0))
	_run.append(0.0)
	for k in range(1, flat.size()):
		_run.append(_run[k - 1] + flat[k].distance_to(flat[k - 1]))
	var long := _run[_run.size() - 1]
	var falls := PackedFloat32Array([0.0])
	for k in range(1, flat.size()):
		falls.append(falls[k - 1] + (_run[k] - _run[k - 1]) * smoothstep(0.45, 1.6, _run[k]) * (1.0 - smoothstep(long - 1.5, long - 0.15, _run[k])))
	for k in flat.size():
		_line.append(Vector3(flat[k].x, lerpf(TOP, LOW, falls[k] / falls[falls.size() - 1]), flat[k].y))


## The bed at point `k`: -Z goes down the slide, Y stands on it.
func _frame(k: int) -> Transform3D:
	var way := (_line[mini(k + 1, _line.size() - 1)] - _line[maxi(k - 1, 0)]).normalized()
	return Transform3D(Basis.looking_at(way, Vector3.UP), _line[k])


func build(paint: Paint) -> void:
	var rows := []
	var rims := [[], []]
	var faces := PackedVector3Array()
	for k in _line.size():
		var here := _frame(k)
		var row := []
		for p: Vector2 in [Vector2(-0.30, 0.19), Vector2(-0.275, 0.07), Vector2(-0.18, 0.008), Vector2(0.0, 0.0), Vector2(0.18, 0.008), Vector2(0.275, 0.07), Vector2(0.30, 0.19)]:
			row.append(here * Vector3(p.x, p.y, 0.0))
		rows.append(row)
		rims[0].append(here * Vector3(-0.305, 0.195, 0.0))
		rims[1].append(here * Vector3(0.305, 0.195, 0.0))
		if k > 0:
			var last := _frame(k - 1)
			var a := last * Vector3(-0.30, 0.03, 0.0)
			var b := last * Vector3(0.30, 0.03, 0.0)
			var c := here * Vector3(0.30, 0.03, 0.0)
			var d := here * Vector3(-0.30, 0.03, 0.0)
			faces.append_array([a, b, c, a, c, d, a, c, b, a, d, c])
	paint.skin(rows, BED, false, 0.0, true)
	for side in 2:
		paint.add(Paint.tube(rims[side], 0.036, 8, 1), Transform3D.IDENTITY, RIM)
		for end: int in [0, _line.size() - 1]:
			paint.put(Paint.ball(0.052, 9, 6), rims[side][end], Join.BRASS)
	# Its post, striped like a stick of candy, with a cat on top.
	var foot := Vector3(MIDDLE.x, room.ground, MIDDLE.y)
	paint.put(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.20, 0.0), Vector2(0.19, 0.05), Vector2(0.10, 0.09), Vector2(0.075, 0.14), Vector2(0.0, 0.14)], 16), foot, RIM)
	paint.add(Paint.tube([foot, foot + Vector3.UP * 4.25], 0.068, 14, 1), Transform3D.IDENTITY, CREAM)
	var twist := []
	for k in 97:
		var a := k * TAU / 12.0
		twist.append(foot + Vector3(cos(a) * 0.062, 0.12 + k * 0.0425, sin(a) * 0.062))
	paint.add(Paint.tube(twist, 0.024, 5, 1), Transform3D.IDENTITY, RIM)
	paint.put(Paint.ball(0.10, 12, 8), foot + Vector3.UP * 4.27, Join.BRASS)
	Join.clay(paint, "home_cat_head", Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * 0.95), foot + Vector3.UP * 4.24), {"foot": Join.BRASS})
	for k in range(30, 84, 9):
		var here := _frame(k)
		var hub := Vector3(MIDDLE.x, here.origin.y - 0.10, MIDDLE.y)
		var arm := here.origin - Vector3.UP * 0.055
		paint.add(Paint.tube([hub, hub.lerp(arm, 0.6) - Vector3.UP * 0.03, arm], 0.022, 7, 2), Transform3D.IDENTITY, Join.BRASS)
		paint.put(Paint.hoop(0.078, 0.016, 14, 5), hub, Join.BRASS)
	# Two short legs under its end.
	for side: float in [-1.0, 1.0]:
		var end := _frame(_line.size() - 5).origin
		paint.put(Paint.block(Vector3(0.07, 0.16, 0.26), 0.02), Vector3(end.x + side * 0.24, room.ground + 0.08, end.z), RIM)
	# From the floor of the tower room she walks onto it without a step, and is on her way.
	var first := _frame(0)
	var foot_low := [first * Vector3(-0.30, -0.08, 0.34), first * Vector3(0.30, -0.08, 0.34), first * Vector3(0.30, 0.03, 0.0), first * Vector3(-0.30, 0.03, 0.0)]
	faces.append_array([foot_low[0], foot_low[1], foot_low[2], foot_low[0], foot_low[2], foot_low[3]])
	room.solid_faces(faces)
	var begins := Area3D.new()
	begins.collision_layer = 0
	begins.collision_mask = room.home.space.player.collision_layer
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.5, 0.6, 0.2)
	shape.shape = box
	begins.add_child(shape)
	begins.position = Vector3(MIDDLE.x - ROUND, TOP + 0.4, -1.80)
	begins.body_entered.connect(func(who: Node3D) -> void:
		if who == room.home.space.player:
			go.call_deferred(who))
	add_child(begins)
	room.solid_round(0.10, 4.2, foot)


## Down she goes.
func go(who: Node3D) -> void:
	if _who != null or who.riding:
		return
	_who = who
	_at = 0.30
	_speed = 0.0
	_time = 0.0
	_from = who.global_transform.orthonormalized()
	if _mark == null:
		_mark = Node3D.new()
		_mark.top_level = true
		add_child(_mark)
	_mark.global_transform = _from
	who.board(_mark)
	who.girl.pose_as(_whee, 0.25)
	Sfx.play("jump", -14.0)
	set_physics_process(true)


func _place(at: float) -> Transform3D:
	var k := 0
	while k < _run.size() - 2 and _run[k + 1] < at:
		k += 1
	var part := clampf((at - _run[k]) / maxf(_run[k + 1] - _run[k], 0.001), 0.0, 1.0)
	var here := _frame(k).interpolate_with(_frame(k + 1), part)
	# She leans into the turn.
	var round := smoothstep(1.7, 2.3, at) * (1.0 - smoothstep(7.0, 7.7, at))
	return here * Transform3D(Basis(Vector3.BACK, -0.20 * round), Vector3(0.05 * round, 0.02, 0.0))


func _physics_process(delta: float) -> void:
	if _who == null or not is_instance_valid(_who) or not _who.riding or _who._seat != _mark:
		_who = null
		set_physics_process(false)
		return
	_time += delta
	var frame: Transform3D = room.global_transform
	var there := frame * _place(_at)
	if _time < 0.4:
		var part := _time / 0.4
		_mark.global_transform = _from.interpolate_with(there, smoothstep(0.0, 1.0, part))
		_mark.global_position += there.basis.y * 0.16 * sin(PI * part)
		return
	if _speed == 0.0:
		_speed = 0.9
		Sfx.play("whirl", -10.0, 0.9)
	var falls := -(frame.basis.inverse() * -there.basis.z).y
	_speed = clampf(_speed + (falls * 8.5 - _speed * 0.75) * delta, 0.9, 5.0)
	_at += _speed * delta
	_mark.global_transform = there
	_who.rig.swing_behind(-there.basis.z, delta, 4.0)
	if _at >= _run[_run.size() - 1] - 0.12:
		var who := _who
		_who = null
		set_physics_process(false)
		who.girl.pose_as(Callable(), 0.2)
		who.launch(-there.basis.z * 2.2 + there.basis.y * 2.0)
		who.girl.celebrate()
		Sfx.play("sparkle", -12.0)


func _whee(t: float, _girl: Node3D) -> Dictionary:
	var up := smoothstep(0.7, 1.1, t)
	return {"pose": [1.72, 1.80, 0.22, 0.30, lerpf(0.4, 2.35, up), lerpf(0.4, 2.35, up), 0.30 + up * 0.25, 0.30 + up * 0.25, 0.35, 0.35, 0.04 * sin(t * 9.0), 0.10], "up": -0.29, "turn": Vector3.ZERO,
			"head": Vector3(-0.08, 0.05 * sin(t * 6.0), 0.06 * sin(t * 5.0)), "laugh": t > 0.7}
