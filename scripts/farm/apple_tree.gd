extends "res://scripts/farm/work.gd"
## An apple tree of the orchard. She puts her hands on its trunk and shoves, once, twice, three times: it sways, leaves
## sail down, and apples drop into the grass, hop and roll away down the slope. Those she walks to are hers. New ones
## have grown a few minutes later.

const Painted := preload("res://scripts/painted.gd")
const News := preload("res://scripts/farm/news.gd")
const Nature := preload("res://scripts/nature.gd")
const Clay := preload("res://scripts/clay.gd")

const SHOVES := 3
const EACH := 0.62
const GROWS := 170.0
const AWAY := 0.60
const LEAVES := [Color("8fbf5a"), Color("5f9148")]

## Which of the two shapes it is, and how big.
var shape := "apple"
var size := 1.0

var _tree: Node3D
var _far: MultiMeshInstance3D
var _apples: MultiMeshInstance3D
var _places := PackedVector3Array()
var _hangs: Array[bool] = []
var _bare_for := 0.0
var _grown := 1.0
var _sway := Vector2.ZERO
var _going := Vector2.ZERO
var _walk := 0.4
var _side := Vector3.FORWARD
var _shoves := 0
var _loose: Array = []   # [node, velocity, how long it has lain]


func _ready() -> void:
	add_to_group("interactable")
	_tree = Nature.model("apple", {"shape": shape, "size": size, "colors": Nature.PICKED})
	add_child(_tree)
	for at in Nature.marks(shape, "fruit"):
		_places.append(at * size)
		_hangs.append(true)
	_apples = MultiMeshInstance3D.new()
	_apples.multimesh = MultiMesh.new()
	_apples.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_apples.multimesh.mesh = Clay.mesh("prop_apple_red")
	_apples.multimesh.instance_count = _places.size()
	_apples.material_override = Clay.paint("prop_apple_red")
	_apples.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_apples.visibility_range_end = 15.0
	add_child(_apples)
	# (From farther away an apple is a red ball.)
	var far := Painted.new()
	far.add(Painted.ball(0.052, 7, 5), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, 0.0)), [Color("d8443c"), Color("96283a")])
	var ball: Node = far.shown(false)
	var shape_of: MeshInstance3D = ball if ball is MeshInstance3D else ball.find_children("*", "MeshInstance3D", true, false)[0]
	_far = MultiMeshInstance3D.new()
	_far.multimesh = MultiMesh.new()
	_far.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_far.multimesh.mesh = shape_of.mesh
	_far.material_override = shape_of.material_override
	_far.multimesh.instance_count = _places.size()
	_far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_far.visibility_range_begin = 15.0
	_far.visibility_range_end = 60.0
	add_child(_far)
	ball.free()
	_hang()


func _hang() -> void:
	for i in _places.size():
		var s := 1.15 * (1.0 if _hangs[i] else _grown)
		_far.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(s, 0.001)), _places[i] - Vector3(0.0, 0.10 * s, 0.0)))
		_apples.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 2.4).scaled(Vector3.ONE * maxf(s, 0.001)), _places[i] - Vector3(0.0, 0.10 * s, 0.0)))


func _full() -> bool:
	return _hangs.count(true) >= 4


func reach_distance(from: Vector3) -> float:
	if busy:
		return -1.0
	var at := to_local(from)
	var away := Vector2(at.x, at.z).length()
	return maxf(0.0, away - 0.3) if away < 1.5 and absf(at.y) < 1.0 and _full() else INF


func prompt() -> String:
	return "" if busy else "[E]  Ravista omenapuuta"


func interact(_who: Node) -> void:
	if busy:
		return
	begin()
	_side = Vector3(seat.position.x, 0.0, seat.position.z).normalized()
	_shoves = 0
	_walk = walk_time(_side * AWAY) + 0.1
	var turn := rad_to_deg(atan2(_side.x, -_side.z))
	show_round(func() -> Array: return [_side * 0.4, turn + 58.0, 3.5, 0.75, Vector3(0.0, 1.05, 0.0)], 1.0)


func _act(delta: float) -> void:
	var here := Transform3D(Basis.looking_at(-_side, Vector3.UP), _side * AWAY)
	here.origin.y = to_local(world.planet.ground_point(to_global(here.origin).normalized())).y
	if time < _walk:
		walk_to(here, time / _walk, delta)
		return
	var t := time - _walk
	var i := int(t / EACH)
	if i >= SHOVES:
		body.want([0.0, 0.0, 0.03, 0.03, 0.2, 0.2, 0.4, 0.4, 0.3, 0.3, 0.05, 0.12])
		body.head_goal = Vector3(0.45, 0.0, 0.0)
		body.laugh = true
		if t > SHOVES * EACH + 0.55:
			let_go(global_basis * _side * 0.4)
		return
	var k := t / EACH - i
	var push := sin(clampf((k - 0.15) / 0.55, 0.0, 1.0) * PI)
	seat.transform = seat.transform.interpolate_with(here.translated(-_side * 0.10 * push), 1.0 - exp(-14.0 * delta))
	body.want([-0.35 * push, 0.45, 0.10, 0.30, null, null, 0.2, 0.2, 0.3, 0.3, 0.05, -0.10 - 0.28 * push])
	body.head_goal = Vector3(0.05 + 0.2 * push, 0.0, 0.0)
	for s: float in [-1.0, 1.0]:
		hold(s, _side * 0.19 + Vector3(0.0, 0.50, 0.0) + seat.basis.x * 0.10 * s)
	if _shoves <= i and k > 0.42:
		_shoves = i + 1
		var out := Vector2(-_side.x, -_side.z)
		_going += out * (1.1 + 0.3 * i)
		Sfx.play("wood", -6.0, 0.7 + 0.06 * i)
		_drop(1 if i == 0 else 2 + i)


## So many apples let go, and a few leaves.
func _drop(many: int) -> void:
	for n in many:
		var hanging: Array = range(_places.size()).filter(func(i: int) -> bool: return _hangs[i])
		if hanging.is_empty():
			break
		var i: int = hanging.pick_random()
		_hangs[i] = false
		_grown = 0.0
		var it := MeshInstance3D.new()
		it.mesh = Clay.mesh("prop_apple_red")
		it.material_override = Clay.paint("prop_apple_red")
		add_child(it)
		it.position = _places[i] - Vector3(0.0, 0.10, 0.0)
		it.scale = Vector3.ONE * 1.15
		_loose.append([it, Vector3(randf_range(-0.5, 0.5), 0.0, randf_range(-0.5, 0.5)), -0.15 * n])
	_bare_for = GROWS
	_hang()
	for n in 6:
		var from := Vector3(randf_range(-1.2, 1.2), randf_range(1.9, 2.8), randf_range(-1.2, 1.2)) * size
		Puffs._fly(world, to_global(from), to_global(from + Vector3(randf_range(-0.4, 0.4), -1.7, randf_range(-0.4, 0.4))), randf_range(0.03, 0.05), Mat.pair(LEAVES), 1.1)


func _stopped() -> void:
	body.up_goal = 0.0
	body.laugh = false


func _process(delta: float) -> void:
	super._process(delta)
	if _bare_for > 0.0:
		_bare_for -= delta
		if _bare_for <= 0.0:
			_grown = 0.01
	elif _grown < 1.0:
		_grown = minf(1.0, _grown + delta * 0.5)
		if _grown >= 1.0:
			_hangs.fill(true)
		_hang()
	if _sway.length_squared() > 0.000001 or _going.length_squared() > 0.00001:
		_going += (-_sway * 95.0 - _going * 2.6) * delta
		_sway += _going * delta
		var tip := Basis(Vector3.RIGHT, _sway.y * 0.45) * Basis(Vector3.BACK, -_sway.x * 0.45)
		_tree.basis = tip
		_apples.basis = tip
	if not _loose.is_empty():
		_roll(delta)


func _roll(delta: float) -> void:
	var girl := to_local(world.player.global_position)
	for one: Array in _loose.duplicate():
		var it: Node3D = one[0]
		one[2] += delta
		if one[2] < 0.0:
			continue
		var speed: Vector3 = one[1]
		var ground := to_local(world.planet.ground_point(to_global(it.position).normalized()))
		speed.y -= 9.0 * delta
		it.position += speed * delta
		if it.position.y < ground.y + 0.01:
			it.position.y = ground.y + 0.01
			if speed.y < -1.2:
				Sfx.play("plop", -14.0, randf_range(0.7, 0.9))
				speed.y *= -0.38
				speed += Vector3(it.position.x, 0.0, it.position.z).normalized() * 0.8
			else:
				speed.y = 0.0
				speed = speed.move_toward(Vector3.ZERO, delta * 0.9)
		var flat := Vector3(speed.x, 0.0, speed.z)
		if flat.length() > 0.03:
			it.basis = (Basis(Vector3.UP.cross(flat).normalized(), flat.length() * delta / 0.055) * it.basis.orthonormalized()).scaled(Vector3.ONE * 1.15)
		one[1] = speed
		if not busy and one[2] > 0.7 and it.position.distance_to(girl) < 0.75:
			_loose.erase(one)
			Game.add("apple")
			News.helped("apples")
			Sfx.play("pop", -9.0, 1.2 + 0.05 * (_loose.size() % 6))
			fly(it, girl + Vector3(0.0, 0.5, 0.0), 0.35, 0.28, it.queue_free)
		elif one[2] > 150.0:
			_loose.erase(one)
			it.queue_free()
