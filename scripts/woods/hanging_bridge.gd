extends Node3D
## A bridge of planks on ropes between two trees. The planks dip under her feet and swing on for a while when she has gone.
## build() takes its two ends in the parent's metres.

const Painted := preload("res://scripts/painted.gd")
const Garden := preload("res://scripts/garden.gd")
const TreeHouse := preload("res://scripts/woods/tree_house.gd")

const HALF := 0.42       # from its middle to a rope
const SAG := 0.42
const RAIL := 0.72
const EACH := 0.262

var world

var _from: Vector3
var _to: Vector3
var _planks: MultiMesh
var _frames: Array[Transform3D] = []
var _dip := PackedFloat32Array()
var _speed := PackedFloat32Array()
var _awake := 0.0
var _stepped := -1


func build(in_world: Node3D, from: Vector3, to: Vector3) -> void:
	world = in_world
	_from = from
	_to = to
	var across := Vector3.UP.cross(to - from).normalized()
	var many := roundi(from.distance_to(to) / EACH)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var plank := Painted.new()
	plank.add(Painted.bar([Vector3(-HALF - 0.09, 0.0, 0.0), Vector3(HALF + 0.09, 0.0, 0.0)], 0.205, 0.042, Vector3.UP, 0.012), Transform3D.IDENTITY, TreeHouse.WOOD[0], 0.7)
	var one := plank.shown()
	_planks = MultiMesh.new()
	_planks.transform_format = MultiMesh.TRANSFORM_3D
	_planks.mesh = one.mesh
	_planks.instance_count = many
	for k in many:
		var t := (k + 0.5) / many
		var ahead := (point(t + 0.01) - point(t - 0.01)).normalized()
		var frame := Basis(across, ahead.cross(across).normalized(), ahead).orthonormalized()
		frame = frame * Basis(Vector3.UP, rng.randf_range(-0.05, 0.05)) * Basis(Vector3.BACK, rng.randf_range(-0.02, 0.02))
		_frames.append(Transform3D(frame.scaled_local(Vector3(rng.randf_range(0.93, 1.06), 1.0, 1.0)), point(t) - Vector3.UP * 0.02))
		_planks.set_instance_transform(k, _frames[k])
	_dip.resize(many)
	_speed.resize(many)
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = _planks
	shown.material_override = one.material_override if one.material_override != null else one.mesh.surface_get_material(0)
	add_child(shown)
	one.free()
	# The ropes: two under the planks, two to hold on to, and thin ones between them.
	var ropes := Painted.new()
	var rail := StaticBody3D.new()
	rail.collision_mask = 0
	rail.tree_entered.connect(Garden.let_through.bind(rail))
	for side: float in [-1.0, 1.0]:
		var low: Array[Vector3] = []
		var high: Array[Vector3] = []
		for k in 9:
			var t := k / 8.0
			low.append(point(t) + across * side * HALF - Vector3.UP * 0.05)
			high.append(hand(t) + across * side * (HALF + 0.05))
		ropes.add(Painted.tube(low, 0.024, 6, 2), Transform3D.IDENTITY, TreeHouse.ROPE)
		ropes.add(Painted.tube(high, 0.027, 6, 2), Transform3D.IDENTITY, TreeHouse.ROPE)
		for k in range(1, 12):
			var t := k / 12.0
			ropes.add(Painted.tube([point(t) + across * side * HALF - Vector3.UP * 0.05, hand(t + (0.02 if k % 2 == 0 else -0.02)) + across * side * (HALF + 0.05)], 0.012, 4, 1), Transform3D.IDENTITY, TreeHouse.ROPE)
			ropes.put(Painted.ball(0.036, 6, 4), hand(t + (0.02 if k % 2 == 0 else -0.02)) + across * side * (HALF + 0.05), TreeHouse.ROPE)
		for k in 6:
			TreeHouse._wall(rail, point(k / 6.0) + across * side * (HALF + 0.07), point((k + 1) / 6.0) + across * side * (HALF + 0.07), 0.8)
	add_child(rail)
	add_child(ropes.shown())
	var body := StaticBody3D.new()
	body.collision_mask = 0
	for k in 10:
		var a := point(k / 10.0)
		var b := point((k + 1) / 10.0)
		var box := BoxShape3D.new()
		box.size = Vector3(HALF * 2.0 + 0.2, 0.1, a.distance_to(b) + 0.06)
		TreeHouse._solid(body, box, Transform3D(Basis.looking_at(b - a, Vector3.UP), (a + b) * 0.5 - Vector3.UP * 0.05))
	add_child(body)


func point(t: float) -> Vector3:
	return _from.lerp(_to, t) - Vector3.UP * SAG * 4.0 * t * (1.0 - t)


func hand(t: float) -> Vector3:
	return _from.lerp(_to, t) + Vector3.UP * (RAIL - (SAG + 0.10) * 4.0 * t * (1.0 - t))


## The planks: each is a spring that is pushed down by her feet, and pulls its neighbours along.
func _process(delta: float) -> void:
	if world == null or _planks == null:
		return
	var at := to_local(world.player.global_position)
	var along := (_to - _from).normalized()
	var t := (at - _from).dot(along) / _from.distance_to(_to)
	var on := t > 0.0 and t < 1.0 and absf(at.y - point(t).y) < 0.35 and (at - point(t)).cross(along).length() < 0.8
	if on:
		_awake = 2.0
		var step := int(t * _dip.size())
		if step != _stepped and absi(step - _stepped) > 1:
			_stepped = step
			Sfx.play("wood", -19.0, randf_range(0.9, 1.15))
	if _awake <= 0.0:
		return
	_awake -= delta
	delta = minf(delta, 0.033)
	for k in _dip.size():
		var here := (k + 0.5) / _dip.size()
		var goal := -0.055 * exp(-pow((here - t) * 5.1 / 0.42, 2.0)) if on else 0.0
		var beside := (_dip[maxi(k - 1, 0)] + _dip[mini(k + 1, _dip.size() - 1)]) * 0.5
		_speed[k] += ((goal - _dip[k]) * 190.0 + (beside - _dip[k]) * 260.0 - _speed[k] * 7.0) * delta
	for k in _dip.size():
		_dip[k] += _speed[k] * delta
		_planks.set_instance_transform(k, Transform3D(_frames[k].basis * Basis(Vector3.RIGHT, _speed[k] * 0.12), _frames[k].origin + Vector3.UP * _dip[k]))
