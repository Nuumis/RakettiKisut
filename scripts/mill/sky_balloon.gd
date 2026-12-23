extends "res://scripts/farm/work.gd"
## A balloon with cat ears, on a rope. She climbs into the basket, it rises over the sails of the mill, and she sees the
## whole planet: she can look about as she likes. It comes down softly by itself after a while, or when she presses □.
## (Nothing in the game may be higher than 14 m over the ground: UP keeps the ears of it below that.)

const Painted := preload("res://scripts/painted.gd")
const Building := preload("res://scripts/building.gd")

const UP := 7.0
const FLOOR := 0.10
const STAYS := 14.0
const RED := [Color("d9614c"), Color("a03e40")]
const CREAM := [Color("fff3da"), Color("dcc6ae")]
const YELLOW := [Color("f4c95c"), Color("c8943c")]
const WICKER := [Color("d2a66a"), Color("9b7146")]
const ROPE := [Color("c9b08a"), Color("94795a")]

var _all: Node3D
var _rope: MeshInstance3D
var _flame: Node3D
var _high := 0.0
var _speed := 0.0
var _part := 0      # 0 on the ground, 1 climbing in, 2 up there, 3 on its way down
var _stayed := 0.0
var _side := Vector3.FORWARD
var _blows := 0.0


func _ready() -> void:
	add_to_group("interactable")
	_all = Node3D.new()
	add_child(_all)
	var p := Painted.new()
	# The basket: woven bands, a padded rim, a floor.
	p.add(Painted.lathe([Vector2(0.40, 0.04), Vector2(0.47, 0.10), Vector2(0.50, 0.30), Vector2(0.52, 0.52), Vector2(0.45, 0.52), Vector2(0.43, 0.12), Vector2(0.0, 0.10)], 18), Transform3D.IDENTITY, WICKER, 0.9)
	for y: float in [0.16, 0.30, 0.43]:
		p.add(Painted.lathe([Vector2(0.485 + y * 0.05, y - 0.028), Vector2(0.515 + y * 0.05, y), Vector2(0.485 + y * 0.05, y + 0.028)], 18), Transform3D.IDENTITY, [Color("b98a52"), Color("835d3a")], 0.9)
	p.add(Painted.lathe([Vector2(0.45, 0.50), Vector2(0.45, 0.57), Vector2(0.50, 0.60), Vector2(0.55, 0.57), Vector2(0.55, 0.50), Vector2(0.50, 0.48)], 18), Transform3D.IDENTITY, RED)
	for i in 4:
		var a := i * PI * 0.5 + PI * 0.25
		var d := Vector3(sin(a), 0.0, cos(a))
		p.add(Painted.tube([d * 0.50 + Vector3(0.0, 0.55, 0.0), d * 0.40 + Vector3(0.0, 1.55, 0.0)], 0.016, 6, 1), Transform3D.IDENTITY, ROPE)
		p.add(Painted.bar([d * 0.57 + Vector3(0.0, 0.42, 0.0), d * 0.62 + Vector3(0.0, 0.30, 0.0), d * 0.57 + Vector3(0.0, 0.16, 0.0)], 0.16, 0.13, Vector3.UP, 0.03), Transform3D.IDENTITY, CREAM)
	# The envelope, in twelve gores.
	var line := [Vector2(0.40, 1.55), Vector2(0.66, 1.85), Vector2(1.18, 2.45), Vector2(1.48, 3.10), Vector2(1.50, 3.65), Vector2(1.25, 4.20), Vector2(0.72, 4.55), Vector2(0.0, 4.68)]
	for gore in 12:
		var rows := []
		for v: Vector2 in line:
			var row := []
			for k in 4:
				var a := (gore + k / 3.0) * TAU / 12.0
				var puffed: float = v.x * (1.0 + 0.035 * sin(k / 3.0 * PI))
				row.append(Vector3(sin(a) * puffed, v.y, cos(a) * puffed))
			rows.append(row)
		p.skin(rows, [RED, CREAM, YELLOW][gore % 3], false, 0.0, true)
	# Two ears on top, for it is a cat.
	for s: float in [-1.0, 1.0]:
		var at := Transform3D(Basis(Vector3.BACK, -s * 0.42), Vector3(s * 0.72, 4.30, 0.0))
		p.add(Painted.lathe([Vector2(0.36, 0.0), Vector2(0.24, 0.30), Vector2(0.08, 0.60), Vector2(0.0, 0.66)], 12), at * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.5)), Vector3.ZERO), CREAM)
		p.add(Painted.lathe([Vector2(0.22, 0.03), Vector2(0.14, 0.26), Vector2(0.0, 0.46)], 10), at * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.3)), Vector3(0.0, 0.02, -0.13)), [Color("f3a9a4"), Color("c97681")])
	# Its face, toward -Z.
	for s: float in [-1.0, 1.0]:
		p.add(Painted.ball(0.11, 10, 7), Transform3D(Basis.from_scale(Vector3(1.0, 1.35, 0.4)), Vector3(s * 0.46, 3.55, -1.44)), [Color("4a3438"), Color("2f2229")])
		p.add(Painted.ball(0.035, 7, 5), Transform3D(Basis.IDENTITY, Vector3(s * 0.43, 3.62, -1.50)), CREAM)
		p.add(Painted.ball(0.13, 9, 6), Transform3D(Basis.from_scale(Vector3(1.2, 0.7, 0.25)), Vector3(s * 0.74, 3.28, -1.30)), [Color("f3a9a4"), Color("c97681")])
	p.add(Painted.ball(0.06, 8, 6), Transform3D(Basis.from_scale(Vector3(1.3, 0.8, 0.6)), Vector3(0.0, 3.36, -1.54)), [Color("f08c8c"), Color("b95c68")])
	for s: float in [-1.0, 1.0]:
		p.add(Painted.tube([Vector3(0.0, 3.31, -1.55), Vector3(s * 0.08, 3.21, -1.54), Vector3(s * 0.19, 3.25, -1.52)], 0.020, 6, 2), Transform3D.IDENTITY, [Color("4a3438"), Color("2f2229")])
	# The burner.
	p.add(Painted.drum(0.09, 0.07, 0.14, 10), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.42, 0.0)), Building.IRON)
	_all.add_child(p.shown(true))
	_flame = Building.flames(0.36)
	_flame.position.y = 1.52
	_all.add_child(_flame)
	# What it is tied to.
	var foot := Painted.new()
	foot.add(Painted.tube([Vector3(0.0, -0.1, 0.0), Vector3(0.0, 0.10, 0.0)], 0.09, 8, 1), Transform3D.IDENTITY, Building.IRON)
	foot.add(Painted.block(Vector3(0.5, 0.05, 0.5), 0.02), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.03, 0.0)), Building.TIMBER)
	add_child(foot.shown(false))
	var one := Painted.new()
	one.add(Painted.tube([Vector3.ZERO, Vector3(0.0, 1.0, 0.0)], 0.022, 6, 1), Transform3D.IDENTITY, ROPE)
	_rope = one.shown(false)
	add_child(_rope)
	var body_ := StaticBody3D.new()
	body_.collision_layer = 4
	var shape := CollisionShape3D.new()
	var drum := CylinderShape3D.new()
	drum.radius = 0.55
	drum.height = 1.0
	shape.shape = drum
	shape.position.y = 0.4
	body_.add_child(shape)
	add_child(body_)


func reach_distance(from: Vector3) -> float:
	if busy:
		return -1.0
	var away := to_local(from).length()
	return maxf(0.0, away - 0.5) if away < 1.6 and _high < 0.05 else INF


func prompt() -> String:
	if busy:
		return "[E]  Laskeudu" if _part == 2 and _high > UP - 0.6 else ""
	return "[E]  Nouse palloon"


func interact(_who: Node) -> void:
	if busy:
		if _part == 2 and _high > 3.0:
			_part = 3
		return
	begin()
	_part = 1
	_stayed = 0.0
	_side = Vector3(seat.position.x, 0.0, seat.position.z).normalized()


func _act(delta: float) -> void:
	var inside := Transform3D(Basis(Vector3.UP, _all.rotation.y), Vector3(0.0, FLOOR, 0.0))
	match _part:
		1:
			var k := clampf(time / 0.9, 0.0, 1.0)
			var hop := smoothstep(0.35, 1.0, k)
			seat.position = _from.origin.lerp(_side * 0.75, smoothstep(0.0, 0.4, k)).lerp(inside.origin, hop) + Vector3(0.0, sin(hop * PI) * 0.62, 0.0)
			seat.basis = Basis(_from.basis.get_rotation_quaternion().slerp(Basis.looking_at(-_side, Vector3.UP).get_rotation_quaternion(), k))
			body.want([1.2 * sin(hop * PI), 0.9 * sin(hop * PI), 1.3 * sin(hop * PI), 1.1 * sin(hop * PI), 1.4, 1.4, 0.5, 0.5, 0.3, 0.3, 0.05, -0.05])
			if k >= 1.0:
				_part = 2
				Sfx.play("foomp", -6.0, 0.7)
		2, 3:
			seat.position = _all.transform * Vector3(0.0, FLOOR, -0.13)
			# She turns with the camera, so that she looks at what one looks at.
			var ahead: Vector3 = global_basis.inverse() * (world.rig.forward(global_basis.y) as Vector3)
			ahead.y = 0.0
			if ahead.length() > 0.1:
				seat.basis = Basis(seat.basis.get_rotation_quaternion().slerp(Basis.looking_at(ahead.normalized(), Vector3.UP).get_rotation_quaternion(), 1.0 - exp(-4.0 * delta)))
				seat.position = _all.transform * Vector3(0.0, FLOOR, 0.0) + ahead.normalized() * 0.16
			body.want([0.0, 0.0, 0.03, 0.03, null, null, 0.2, 0.2, 0.3, 0.3, 0.05, -0.04])
			for s: float in [-1.0, 1.0]:
				hold(s, seat.transform * Vector3(s * 0.17, 0.50, -0.30))
			body.head_goal = Vector3(-0.08 if _high > 3.0 else 0.12, 0.0, 0.0)
			body.laugh = _high > UP - 1.5 and _stayed < 4.0
			if _part == 2 and _high > UP - 0.3:
				_stayed += delta
				if _stayed > STAYS:
					_part = 3
			if _part == 3 and _high < 0.03:
				let_go(global_basis * (_side * 2.6 + Vector3(0.0, 3.6, 0.0)))


func _stopped() -> void:
	body.up_goal = 0.0
	body.laugh = false
	_part = 0


func _process(delta: float) -> void:
	super._process(delta)
	var girl: Vector3 = world.player.global_position
	if not busy and girl.distance_squared_to(global_position) > 3600.0 and _high <= 0.0:
		return
	var want := UP if busy and _part == 2 else 0.0
	var pull := clampf((want - _high) * 0.8, -1.5, 1.7)
	_speed = move_toward(_speed, pull, delta * 0.9)
	_high = maxf(0.0, _high + _speed * delta)
	if _high <= 0.0:
		_speed = maxf(0.0, _speed)
	var t := Time.get_ticks_msec() / 1000.0
	var wind := 0.15 + 0.85 * clampf(_high / UP, 0.0, 1.0)
	_all.position = Vector3(sin(t * 0.41) * 0.42 * wind * clampf(_high, 0.0, 1.0), _high + 0.015 * sin(t * 1.7), cos(t * 0.33) * 0.35 * wind * clampf(_high, 0.0, 1.0))
	_all.rotation = Vector3(sin(t * 0.6) * 0.022 * (0.5 + wind), sin(t * 0.17) * 0.35 * wind, cos(t * 0.53) * 0.026 * (0.5 + wind))
	_rope.visible = _high > 0.02
	if _rope.visible:
		var to := _all.position
		var up := to.normalized()
		var side := up.cross(Vector3.BACK).normalized()
		_rope.transform = Transform3D(Basis(side, up * to.length(), side.cross(up)), Vector3(0.0, 0.08, 0.0))
	_blows = maxf(0.0, _blows - delta)
	if busy and _part == 2 and _speed > 0.4 and _blows <= 0.0:
		_blows = 1.5
		Sfx.play("whoosh", -17.0, 0.6)
	_flame.scale = Vector3.ONE * (0.55 + (0.75 if _blows > 0.6 else 0.0) + 0.05 * sin(t * 17.0))
