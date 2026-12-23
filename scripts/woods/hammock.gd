extends "res://scripts/playground/act.gd"
## A hammock between two birches. A kitten sleeps at the foot of it. She climbs in beside it, and it rocks; the leaves go by above.
## Zero is on the ground below its middle; it hangs along X between the trees at `ends`.

const Painted := preload("res://scripts/painted.gd")
const BusyCat := preload("res://scripts/busy_cat.gd")
const Pal := preload("res://scripts/pal.gd")

const TOP := 1.25
const LOW := 0.50
const LONG := 1.12             # half of the cloth
const STRIPES := [[Color("fbf3e0"), Color("cdbda6")], [Color("e8695e"), Color("b34248")], [Color("fbf3e0"), Color("cdbda6")], [Color("5fa6b8"), Color("3f7690")]]

var ends := 2.1                # half the way between the trees
var _cloth: Node3D
var _amount := 0.05
var _phase := 0.0
var _walk := 0.4
var _cat: Node3D


func _ready() -> void:
	add_to_group("interactable")
	carries = true
	_cloth = Node3D.new()
	_cloth.position.y = TOP
	add_child(_cloth)
	var paint := Painted.new()
	var count := 12
	for k in count:
		var rows := []
		for x in [k, k + 1]:
			var t := (float(x) / count * 2.0 - 1.0)
			var line := []
			for j in 9:
				line.append(cloth(t, j / 4.0 - 1.0) + Vector3(0.0, -0.0, 0.0))
			rows.append(line)
		paint.skin(rows, STRIPES[k % 4], false, 0.0, true)
	for side: float in [-1.0, 1.0]:
		paint.add(Painted.tube([Vector3(side * LONG, cloth(side, 0.0).y + 0.06, -0.33), Vector3(side * LONG, cloth(side, 0.0).y + 0.05, 0.0), Vector3(side * LONG, cloth(side, 0.0).y + 0.06, 0.33)], 0.022, 7, 2), Transform3D.IDENTITY, [Color("a97950"), Color("795036")], 0.5)
		for j in 5:
			var from := Vector3(side * LONG, cloth(side, 0.0).y + 0.055, (j - 2) * 0.15)
			paint.add(Painted.tube([from, Vector3(side * (LONG + 0.52), 0.0 - 0.05, 0.0)], 0.007, 4, 1), Transform3D.IDENTITY, [Color("dcc391"), Color("ab8a5b")])
		paint.add(Painted.tube([Vector3(side * (LONG + 0.50), -0.06, 0.0), Vector3(side * ends, 0.10, 0.0)], 0.017, 6, 1), Transform3D.IDENTITY, [Color("dcc391"), Color("ab8a5b")])
	_cloth.add_child(paint.shown())
	var nest := Node3D.new()
	nest.position = cloth(-0.60, 0.0) + Vector3.UP * 0.01
	nest.rotation.y = PI * 0.5
	_cloth.add_child(nest)
	_cat = BusyCat.place(world, Vector3.ZERO, Vector3.ZERO, {"coat": {"build": "kitten", "fur": Pal.CREAM, "belly": Pal.WHITE, "stripes": Pal.GINGER, "tail_tip": Pal.GINGER}, "on": nest, "also": ["sleep", "loaf", "sleep"], "every": Vector2(40, 80), "moves": true, "pet": false, "greets": false})


## A place on the cloth: `t` along it and `s` across it, -1 to 1, measured from the line it hangs on.
static func cloth(t: float, s: float) -> Vector3:
	var deep := LOW - TOP + 0.44 * t * t
	return Vector3(t * LONG, deep + (0.20 - 0.10 * t * t) * s * s, s * (0.50 - 0.14 * t * t))


func reach_distance(from: Vector3) -> float:
	if busy:
		return -1.0
	var at := to_local(from)
	return Vector2(maxf(absf(at.x) - 0.7, 0.0), at.z).length() if absf(at.x) < 1.3 and absf(at.z) < 1.7 else INF


func prompt() -> String:
	return "[E]  Nouse ylös" if busy else "[E]  Riippumattoon"


func interact(_who: Node) -> void:
	if busy:
		if time > _walk + 1.2:
			let_go(global_basis * Vector3(0.0, 1.5, 1.6))
		return
	begin()
	_walk = walk_time(Vector3(0.45, 0.0, 0.62))
	show_round(func() -> Array: return [Vector3(0.15, 0.62, 0.0), 152.0, 2.0, 1.25, Vector3(-0.05, 0.12, 0.0)], 1.8)


func _act(delta: float) -> void:
	if time < _walk:
		walk_to(Transform3D(Basis.IDENTITY, Vector3(0.45, 0.0, 0.62)), time / _walk, delta)
		return
	if time - delta < _walk:
		Sfx.play("cloth", -8.0, 0.9)
		_amount = maxf(_amount, 0.16)
	var k := smoothstep(0.0, 1.0, clampf((time - _walk) / 0.9, 0.0, 1.0))
	_amount = move_toward(_amount, 0.15, delta * 0.03)
	# She lies with her head toward +X, on her back, a little sideways.
	var lying := _cloth.transform * Transform3D(Basis(Vector3.UP, PI * 0.5), cloth(-0.06, 0.0) + Vector3.UP * 0.03)
	var standing := Transform3D(Basis.IDENTITY, Vector3(0.45, 0.0, 0.62))
	seat.transform = standing.interpolate_with(lying, k)
	seat.position.y += sin(k * PI) * 0.35
	body.turn_goal = Vector3(1.32 * k, 0.0, 0.0)
	body.up_goal = -0.18 * k
	body.want([0.28, 0.05, 0.45, 0.12, 2.6, 2.75, 0.5, 0.55, 1.9, 1.9, 0.12, 0.1])
	body.head_goal = Vector3(-0.15, 0.25 * sin(time * 0.6), 0.0)
	body.eyes_goal = 0.0 if fmod(time, 14.0) < 9.0 else -0.8
	var wants := Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() > 0.5 or Input.is_action_just_pressed("jump")
	if time > _walk + 1.2 and wants and not Game.input_blocked():
		let_go(global_basis * Vector3(0.0, 1.5, 1.6))


func _stopped() -> void:
	Sfx.play("cloth", -10.0, 1.15)
	_amount = 0.14


func _process(delta: float) -> void:
	if not busy and world.player.global_position.distance_to(global_position) > 40.0:
		return
	_phase += delta * 2.1
	if not busy:
		_amount = move_toward(_amount, 0.03, delta * 0.02)
	_cloth.rotation.x = _amount * sin(_phase)
