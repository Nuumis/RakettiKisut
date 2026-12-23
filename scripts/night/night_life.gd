extends Node3D
## What flies in the night town: small friendly bats who circle over the roofs, and three who hang under the ropes of lanterns, rolled up
## like umbrellas; when she comes near they open, look at her, and fold up again. And moths that dance round the lamps.
## All of it stands still while she is far away.

const Clay := preload("res://scripts/clay.gd")
const NEAR := 34.0
## Their circles over the town: the middle, how wide, how high, seconds for one round (less than 0: the other way).
const ROUNDS := [[Vector2(-3.0, -4.0), 8.5, 5.4, 17.0], [Vector2(4.0, 3.0), 9.5, 6.2, -21.0], [Vector2(1.0, 10.0), 6.5, 5.0, 14.0], [Vector2(13.0, -11.0), 8.0, 5.2, -18.0]]
## Where some hang: on the ropes of lanterns, a step from a post of night_town.gd (degrees, metres) toward another.
const HANGS := [[122.0, 5.5, 196.0, 5.6], [300.0, 6.0, 240.0, 6.0], [12.0, 5.6, 58.0, 5.5]]
## Where moths dance: near lamps, and how high.
const LAMPS := [[Vector2(-2.0, 9.4), 1.45], [Vector2(2.1, 10.9), 1.45], [Vector2(-2.0, 13.1), 1.35], [Vector2(11.4, -12.6), 1.2], [Vector2(6.9, -2.5), 1.7], [Vector2(-6.7, 3.1), 1.7], [Vector2(-0.6, -6.4), 2.3], [Vector2(-13.2, 0.4), 1.65]]
const EACH := 3

var world

var _bats: Array = []
var _hanging: Array = []
var _moths: MultiMesh
var _middles: Array[Transform3D] = []
var _time := 0.0
var _awake := true


func _ready() -> void:
	for i in ROUNDS.size():
		var bat: Skeleton3D = Clay.body("night_bat")
		add_child(bat)
		bat.scale = Vector3.ONE * 1.35
		_bats.append([bat, bat.find_bone("wing_l"), bat.find_bone("wing_r")])
	for spot: Array in HANGS:
		var at: Vector2 = Vector2.from_angle(deg_to_rad(spot[0])) * float(spot[1])
		at = at.move_toward(Vector2.from_angle(deg_to_rad(spot[2])) * float(spot[3]), 0.95)
		var dir: Vector3 = world.night(at)
		var bat: Skeleton3D = Clay.body("night_bat")
		add_child(bat)
		var frame := Transform3D(world.planet.upright_basis(dir, world.night(Vector2.ZERO)), world.planet.ground_point(dir) + dir * 3.30)
		# Head down, its face to the square.
		bat.transform = frame * Transform3D(Basis(Vector3.BACK, PI) * Basis.from_scale(Vector3.ONE * 1.3), Vector3.ZERO)
		_hanging.append([bat, bat.find_bone("wing_l"), bat.find_bone("wing_r"), 0.0, dir])
	_moths = MultiMesh.new()
	_moths.transform_format = MultiMesh.TRANSFORM_3D
	_moths.mesh = _moth()
	_moths.instance_count = LAMPS.size() * EACH
	var ground: float = world.planet.ground_radius
	_moths.custom_aabb = AABB(world.night(Vector2.ZERO) * ground - Vector3.ONE * 26.0, Vector3.ONE * 52.0)
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = _moths
	shown.material_override = preload("res://scripts/mat.gd").glow(Color("fff0c4"))
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shown)
	for lamp: Array in LAMPS:
		var dir: Vector3 = world.night(lamp[0])
		_middles.append(Transform3D(world.planet.upright_basis(dir, world.planet.plaza_dir), world.planet.ground_point(dir) + dir * float(lamp[1])))


## Two wings that meet in the middle, seen from both sides; one unit wide.
static func _moth() -> ArrayMesh:
	var points := PackedVector3Array()
	for s: float in [-1.0, 1.0]:
		var wing := [Vector3(0.0, 0.0, -0.15), Vector3(s * 0.5, 0.0, -0.42), Vector3(s * 0.42, 0.0, 0.05), Vector3(0.0, 0.0, 0.12), Vector3(s * 0.28, 0.0, 0.36)]
		for corner: int in [0, 1, 2, 0, 2, 3, 3, 2, 4, 2, 1, 0, 3, 2, 0, 4, 2, 3]:
			points.append(wing[corner])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var normals := PackedVector3Array()
	normals.resize(points.size())
	normals.fill(Vector3.UP)
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _process(delta: float) -> void:
	var player: Node3D = world.player
	if player == null:
		return
	var here: float = world.planet.arc(player.global_position.normalized(), world.night(Vector2(3.0, -2.0)))
	var awake := here < NEAR
	if awake != _awake:
		_awake = awake
		visible = awake
	if not awake:
		return
	_time += delta
	for i in _bats.size():
		_fly(i)
	for it: Array in _hanging:
		var near := player.global_position.distance_to((it[0] as Node3D).global_position) < 3.4
		it[3] = move_toward(it[3], 1.0 if near else 0.0, delta * (3.0 if near else 1.1))
		var open := 1.0 - pow(1.0 - float(it[3]), 3.0)
		# Folded round its belly like a closed umbrella; open, it shivers a little.
		var a := lerpf(1.75, 0.12 + 0.05 * sin(_time * 7.0), open)
		it[0].set_bone_pose_rotation(it[1], Quaternion(Vector3.UP, a) * Quaternion(Vector3.BACK, 0.30 * (1.0 - open)))
		it[0].set_bone_pose_rotation(it[2], Quaternion(Vector3.UP, -a) * Quaternion(Vector3.BACK, -0.30 * (1.0 - open)))
	for i in _moths.instance_count:
		var middle := _middles[i / EACH]
		var n := i * 1.7
		var a := _time * (1.5 + 0.35 * sin(n)) * (1.0 if i % 2 == 0 else -1.0) + n
		var r := 0.42 + 0.20 * sin(_time * 1.1 + n * 2.0)
		var at := Vector3(cos(a) * r, 0.24 * sin(_time * 2.3 + n * 3.0), sin(a) * r)
		var flap := absf(sin(_time * 17.0 + n))
		var basis := Basis(Vector3.UP, -a + (PI if i % 2 == 0 else 0.0)) * Basis(Vector3.RIGHT, 0.5) * Basis.from_scale(Vector3(0.065 * (0.35 + 0.65 * flap), 0.065, 0.065))
		_moths.set_instance_transform(i, middle * Transform3D(basis, at))


func _fly(i: int) -> void:
	var round_: Array = ROUNDS[i]
	var a := TAU * _time / float(round_[3]) + i * 1.9
	var way := signf(float(round_[3]))
	var r: float = float(round_[1]) * (1.0 + 0.18 * sin(_time * 0.37 + i))
	var spot := func(b: float) -> Vector3:
		var dir: Vector3 = world.night((round_[0] as Vector2) + Vector2(cos(b), sin(b) * 0.8) * r)
		return dir * (float(world.planet.ground_radius) + float(round_[2]) + 0.7 * sin(b * 3.0 + i))
	var here: Vector3 = spot.call(a)
	var ahead: Vector3 = spot.call(a + 0.05 * way)
	var bat: Skeleton3D = _bats[i][0]
	var beat := _time * 13.0 + i * 2.0
	# A few beats, then a glide.
	var glide := smoothstep(0.35, 0.75, sin(_time * 0.8 + i * 2.2))
	var up := here.normalized()
	bat.global_transform = Transform3D(Basis.looking_at((ahead - here).normalized(), up).rotated((ahead - here).normalized(), -0.35 * way) * Basis(Vector3.RIGHT, -0.9), here + up * 0.06 * sin(beat) * (1.0 - glide)).scaled_local(Vector3.ONE * 1.35)
	var flap := lerpf(sin(beat) * 0.85, -0.12, glide)
	bat.set_bone_pose_rotation(_bats[i][1], Quaternion(Vector3.UP, flap))
	bat.set_bone_pose_rotation(_bats[i][2], Quaternion(Vector3.UP, -flap))
