extends Node3D
## The frog choir of the night pool: five frogs on their lily pads, from the big one who sings low to the small one who sings
## high. When she comes near, they sing by turns by themselves, slowly. On the stump on the shore she can conduct:
## the stick points at a frog and it sings, ✕ makes all of them sing together, □ and she is done. When every one of them has
## sung, they all answer with a little tune of their own.
##
##     choir.build(shore, middle)      # where she stands, and the middle of the pool (directions)

const Painted := preload("res://scripts/painted.gd")
const Building := preload("res://scripts/building.gd")
const Pal := preload("res://scripts/pal.gd")
const Clay := preload("res://scripts/clay.gd")

const NEAR := 15.0
## Where they sit, seen from the stump: degrees to the right, metres, how big, and the note (halves of a tone from the deepest).
const SEATS := [[-54.0, 2.75, 1.75, 0], [-28.0, 3.25, 1.45, 4], [0.0, 2.75, 1.22, 7], [28.0, 3.25, 1.02, 9], [54.0, 2.75, 0.84, 12]]
const COATS := [{}, {"skin": [Color("b7c95e"), Color("7c974a")], "spot": [Color("8da64b"), Color("5f7f42")]}, {"skin": [Color("6fc09a"), Color("438c7b")], "spot": [Color("4c9f83"), Color("337468")]},
		{"skin": [Color("e0b257"), Color("b0803f")], "spot": [Color("c68f3f"), Color("936535")]}, {"skin": [Color("9fd673"), Color("66a35d")], "spot": [Color("77b85c"), Color("4d8a50")]}]
## What they sing by themselves: numbers of frogs, -1 is a rest.
const TUNE := [0, 2, 4, 2, -1, 1, 3, 4, -1, -1, 4, 3, 2, 0, -1, 2, 1, 0, -1, -1, -1]
const ANSWER := [[0], [2], [4], [2, 4], [0, 1, 2, 3, 4]]

var world
var on := false
var sung := 0

var _frogs: Array = []      # [skeleton, its throat, its head, how much it sings now, the place it sits, its size]
var _seat: Node3D
var _stick: Node3D
var _who
var _time := 0.0
var _beat := 0.0
var _next := 0
var _last := -1
var _arm := 0.0
var _aim := 0.0
var _heard := {}
var _reply := -1
var _reply_in := 0.0
var _awake := false


func build(shore: Vector3, middle: Vector3) -> void:
	transform = Transform3D(world.planet.upright_basis(shore, middle), world.planet.ground_point(shore))
	add_to_group("interactable")
	var wood := Painted.new()
	# The stump she stands on, with roots, rings and a sheet of music on a crooked twig stand.
	wood.add(Painted.lathe([Vector2(0.52, -0.25), Vector2(0.46, -0.02), Vector2(0.37, 0.10), Vector2(0.345, 0.20), Vector2(0.355, 0.235), Vector2(0.33, 0.245)], 15), Transform3D.IDENTITY, Building.TIMBER, 0.8)
	wood.add(Painted.lathe([Vector2(0.335, 0.243), Vector2(0.0, 0.250)], 15), Transform3D.IDENTITY, Building.LOG_END)
	for r: float in [0.25, 0.16, 0.08]:
		wood.add(Painted.lathe([Vector2(r, 0.249), Vector2(r - 0.018, 0.252)], 15), Transform3D.IDENTITY, Building.TIMBER_PALE)
	for i in 5:
		var a := i * TAU / 5.0 + 0.4
		wood.add(Painted.tube([Vector3(cos(a) * 0.36, 0.08, sin(a) * 0.36), Vector3(cos(a) * 0.52, -0.01, sin(a) * 0.52), Vector3(cos(a + 0.2) * 0.72, -0.12, sin(a + 0.2) * 0.72)], [0.10, 0.075, 0.03], 7, 2), Transform3D.IDENTITY, Building.TIMBER)
	wood.add(Painted.tube([Vector3(0.0, -0.1, -0.72), Vector3(0.02, 0.35, -0.70), Vector3(0.0, 0.66, -0.68)], [0.03, 0.024, 0.02], 6, 2), Transform3D.IDENTITY, Building.TIMBER_PALE)
	for s: float in [-1.0, 1.0]:
		wood.add(Painted.tube([Vector3(0.0, 0.10, -0.71), Vector3(s * 0.12, -0.02, -0.76), Vector3(s * 0.2, -0.12, -0.80)], [0.02, 0.018, 0.012], 5, 2), Transform3D.IDENTITY, Building.TIMBER_PALE)
	var desk := Transform3D(Basis(Vector3.RIGHT, 0.95), Vector3(0.0, 0.70, -0.68))
	wood.add(Painted.block(Vector3(0.44, 0.32, 0.022), 0.008), desk, Building.TIMBER_PALE, 0.8)
	for s: float in [-1.0, 1.0]:
		wood.add(Painted.block(Vector3(0.195, 0.26, 0.012), 0.004), desk * Transform3D(Basis(Vector3.UP, s * 0.06), Vector3(s * 0.099, 0.012, 0.016)), Building.CORNER)
		for k in 4:
			wood.add(Painted.block(Vector3(0.15, 0.004, 0.002), 0.001), desk * Transform3D(Basis(Vector3.UP, s * 0.06), Vector3(s * 0.099, 0.09 - k * 0.055, 0.024)), Building.TIMBER)
			wood.add(Painted.ball(0.013, 6, 4), desk * Transform3D(Basis.from_scale(Vector3(1.0, 0.8, 0.3)), Vector3(s * 0.099 + sin(k * 2.7 + s) * 0.05, 0.10 - k * 0.055, 0.026)), Pal.RED if k % 2 == 0 else Pal.LEAF)
	# The lily pads.
	var level: float = world.planet.water_level
	for i in SEATS.size():
		var seat: Array = SEATS[i]
		var a := deg_to_rad(seat[0])
		var flat := transform * Vector3(sin(a) * float(seat[1]), 0.0, -cos(a) * float(seat[1]))
		var dir := flat.normalized()
		var size: float = seat[2]
		var place := Transform3D(world.planet.upright_basis(dir, transform.origin), dir * (level + 0.015))
		_pad(wood, transform.affine_inverse() * place, 0.27 * size + 0.10, i)
		var bones: Skeleton3D = Clay.body("night_frog", COATS[i])
		add_child(bones)
		bones.transform = transform.affine_inverse() * place * Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3(0.0, 0.028, 0.0))
		_frogs.append([bones, bones.find_bone("throat"), bones.find_bone("head"), 0.0, bones.transform, size])
	var shown := wood.shown(false)
	add_child(shown)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var drum := CylinderShape3D.new()
	drum.radius = 0.36
	drum.height = 0.5
	shape.shape = drum
	body.add_child(shape)
	add_child(body)
	_seat = Node3D.new()
	_seat.position = Vector3(0.0, 0.25, 0.04)
	add_child(_seat)
	world.horizon.watch(self, shore, 5.0, 1.2)
	set_process(true)


## A round leaf with a notch, its edge turned up, a flower beside it that glows.
func _pad(wood: Painted, at: Transform3D, r: float, i: int) -> void:
	var line := []
	for k in 21:
		var a := 0.22 + (TAU - 0.44) * k / 20.0 + i * 1.3
		line.append(Vector2.from_angle(a) * r * (1.0 + 0.03 * sin(k * 2.0)))
	line.append(Vector2.from_angle(i * 1.3) * r * 0.12)
	wood.add(Painted.plate(line, 0.024, 0.008), at * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.012, 0.0)), [Color("5fa583"), Color("3d7a70")])
	for k in 7:
		var v := Vector2.from_angle(0.9 + (TAU - 0.6) * k / 7.0 + i * 1.3) * r * 0.86
		wood.add(Painted.tube([Vector3(v.x * 0.15, 0.026, -v.y * 0.15), Vector3(v.x, 0.026, -v.y)], [0.010, 0.004], 4, 1), at, [Color("8cc7a0"), Color("5b9385")])
	if i % 2 == 0:
		var flower := at * Vector3(r * 1.05, 0.02, r * 0.35)
		for ring in 2:
			for k in 6:
				var turn := Basis(Vector3.UP, TAU * (k + ring * 0.5) / 6.0) * Basis(Vector3.RIGHT, -0.75 - ring * 0.45)
				wood.add(Painted.ball(0.07 - ring * 0.012, 7, 5), Transform3D(at.basis * turn * Basis.from_scale(Vector3(0.52, 1.35, 0.26)), flower + at.basis * (turn * Vector3(0.0, 0.075, 0.0))), [[Color("ffd9ea")], [Color("fff2d8")]][ring])


# ------------------------------------------------------------ singing

func sing(i: int, loud := 0.0) -> void:
	_frogs[i][3] = 1.0
	sung += 1
	Sfx.play("frog_song", -5.0 + loud, pow(2.0, (float(SEATS[i][3]) - 5.0) / 12.0))


func reach_distance(from: Vector3) -> float:
	if on:
		return 0.0
	return from.distance_to(global_transform * Vector3(0.0, 0.3, 0.0)) if _reply < 0 else INF


func prompt() -> String:
	return "[E]  Lopeta" if on else "[E]  Johda kuoroa"


func interact(who: Node) -> void:
	if on:
		_stop()
		return
	_who = who
	on = true
	_heard.clear()
	_last = -1
	who.board(_seat)
	_stick = Node3D.new()
	var twig := Painted.new()
	twig.add(Painted.tube([Vector3(0.0, -0.03, 0.06), Vector3(0.0, -0.02, -0.16), Vector3(0.01, 0.0, -0.40)], [0.013, 0.010, 0.005], 5, 2), Transform3D.IDENTITY, Building.CORNER)
	twig.add(Painted.ball(0.022, 7, 5), Transform3D(Basis.IDENTITY, Vector3(0.0, -0.03, 0.06)), Pal.RED)
	_stick.add_child(twig.shown(false))
	who.girl.hold_thing(_stick)
	who.girl.pose_as(_pose, 0.25)
	# Seen from behind her and a little above, all five and the pool.
	who.rig.show_from(func() -> Transform3D:
		var at := global_transform * Vector3(1.55, 1.75, 1.75)
		return Transform3D(Basis.IDENTITY, at).looking_at(global_transform * Vector3(-0.1, 0.25, -2.4), global_basis.y), 0.9)
	Sfx.play("blip", -8.0, 1.3)


func _stop() -> void:
	on = false
	if is_instance_valid(_who):
		_who.girl.pose_as()
		_who.girl.hold_thing(null)
		_who.rig.stop_showing(0.7)
		if _who.riding and _who._seat == _seat:
			var back: Vector3 = (global_transform * Vector3(0.0, 0.0, 0.95)).normalized()
			_who.leave(back, global_transform * Vector3(0.0, 0.0, -2.0))


func _pose(_seconds: float, _girl: Node) -> Dictionary:
	# One arm beats time and points, the other one is spread to the side.
	var beat := maxf(0.0, _arm)
	return {"pose": [0.0, 0.0, 0.0, 0.0, 0.75 + beat * 0.5, 1.55 + beat * 0.75, 0.75, clampf(0.12 - _aim * 0.55, -0.45, 0.8), 0.55, 0.12 + beat * 0.3, 0.05, 0.03],
			"up": sin(_time * 3.2) * 0.006, "head": Vector3(0.0, -_aim * 0.5, 0.0), "laugh": beat > 0.2}


func _process(delta: float) -> void:
	var player: Node3D = world.player
	var away := player.global_position.distance_to(global_position) if player != null else INF
	if away > NEAR and not on:
		if _awake:
			_awake = false
			for frog: Array in _frogs:
				frog[0].reset_bone_poses()
		return
	_awake = true
	_time += delta
	_arm = move_toward(_arm, 0.0, delta * 2.6)
	if on:
		_conduct(delta)
	else:
		_beat -= delta
		if _reply < 0 and _beat <= 0.0:
			_beat = 0.62
			var i: int = TUNE[_next % TUNE.size()]
			_next += 1
			if i >= 0:
				sing(i, -6.0 - away * 0.9)
	if _reply >= 0:
		_reply_in -= delta
		if _reply_in <= 0.0:
			for i: int in ANSWER[_reply]:
				sing(i, -2.0 if ANSWER[_reply].size() == 1 else -7.0)
			_reply += 1
			_reply_in = 0.32
			if _reply >= ANSWER.size():
				_reply = -1
				_beat = 3.0
	for k in _frogs.size():
		var frog: Array = _frogs[k]
		var bones: Skeleton3D = frog[0]
		frog[3] = move_toward(frog[3], 0.0, delta * 1.9)
		var s: float = sin(PI * pow(1.0 - float(frog[3]), 0.6)) if frog[3] > 0.0 else 0.0
		var breath := 0.10 + 0.10 * sin(_time * 5.0 + k * 1.7)
		bones.set_bone_pose_scale(frog[1], Vector3.ONE * (1.0 + breath + 1.75 * s))
		bones.set_bone_pose_rotation(frog[2], Quaternion(Vector3.RIGHT, 0.24 * s))
		var still: Transform3D = frog[4]
		bones.transform = still * Transform3D(Basis.from_scale(Vector3(1.0 - 0.05 * s, 1.0 + 0.09 * s, 1.0 - 0.05 * s)), Vector3.ZERO)
		bones.position += still.basis.y.normalized() * 0.012 * sin(_time * 1.3 + k)


func _conduct(_delta: float) -> void:
	if not is_instance_valid(_who) or not _who.riding or _who._seat != _seat:
		_stop()
		return
	if Game.input_blocked():
		return
	var stick := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if stick.length() > 0.45:
		# Straight up is the one in the middle.
		var a := clampf(rad_to_deg(atan2(stick.x, maxf(-stick.y, 0.0))), -90.0, 90.0)
		var i := clampi(roundi((a + 90.0) / 45.0), 0, 4)
		_aim = lerpf(_aim, (i - 2) * 0.5, 0.25)
		if i != _last:
			_last = i
			_sound(i)
	else:
		_last = -1
	if Input.is_action_just_pressed("jump"):
		_arm = 1.0
		for i in 5:
			_frogs[i][3] = 1.0
			if i % 2 == 0:
				sing(i, -4.0)


func _sound(i: int) -> void:
	_arm = 1.0
	sing(i)
	_heard[i] = true
	if _heard.size() == 5 and _reply < 0:
		_heard.clear()
		_reply = 0
		_reply_in = 0.9


## For the tests: what each of them has sung with the help of the stick.
func heard() -> int:
	return _heard.size()
