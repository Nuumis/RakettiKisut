extends Node3D
## The lamplighter: a hedgehog that pulls a small cart along the road between the square and the pool of the frogs, all night
## long. On the cart stands a lantern, and behind it her little one sits and rides. At each lamp mushroom she stops, and
## sparks rise from the lantern into its hat. If the child stands in her way she waits, and looks up.
##
## Nothing to press and nothing to walk into: it is there to be found and followed.

const Clay := preload("res://scripts/clay.gd")
const Painted := preload("res://scripts/painted.gd")
const Building := preload("res://scripts/building.gd")
const HALO := preload("res://shaders/halo.gdshader")
const Mat := preload("res://scripts/mat.gd")
const Pal := preload("res://scripts/pal.gd")

## The middle of the road (the same as in home_planet.gd), how far beside it she goes, and where the lamps are.
const ROAD := [Vector2(3.6, -1.1), Vector2(6.2, -2.3), Vector2(8.6, -3.9), Vector2(10.2, -5.7), Vector2(11.4, -7.6), Vector2(12.4, -9.3)]
const BESIDE := 0.42
const LAMPS := [Vector2(6.8, -2.3), Vector2(10.1, -6.3), Vector2(12.2, -8.3)]
const PACE := 0.42
const REST := 3.4
const NEAR := 34.0
const SIZE := 1.45

var world

var _line := PackedVector2Array()
var _long := PackedFloat32Array()   # how far along each point is
var _gone := 0.0
var _rest := 0.0
var _last := -1                     # the lamp she lit last
var _pace := 0.0
var _step := 0.0
var _look := 0.0
var _body: Skeleton3D
var _child: Skeleton3D
var _cart: Node3D
var _wheels: Node3D
var _sparks: CPUParticles3D
var _bones := {}


func _ready() -> void:
	# There on the right side of the road, and back on the other: a long loop with round ends.
	var out := []
	var back := []
	for i in ROAD.size():
		var way: Vector2 = (ROAD[mini(i + 1, ROAD.size() - 1)] - ROAD[maxi(i - 1, 0)]).normalized()
		out.append(ROAD[i] + way.orthogonal() * BESIDE)
		back.push_front(ROAD[i] - way.orthogonal() * BESIDE)
	var first: Vector2 = (ROAD[0] - ROAD[1]).normalized()
	var last: Vector2 = (ROAD[-1] - ROAD[-2]).normalized()
	var ring: Array = out + [ROAD[-1] + last * BESIDE * 0.9] + back + [ROAD[0] + first * BESIDE * 0.9]
	for i in ring.size():
		for k in 5:
			_line.append((ring[i] as Vector2).cubic_interpolate(ring[(i + 1) % ring.size()], ring[i - 1], ring[(i + 2) % ring.size()], k / 5.0))
	_line.append(_line[0])
	_long.append(0.0)
	for i in range(1, _line.size()):
		_long.append(_long[i - 1] + _line[i].distance_to(_line[i - 1]))
	_body = Clay.body("hedgehog")
	_body.scale = Vector3.ONE * SIZE
	add_child(_body)
	for n: String in ["arm_l", "arm_r", "thigh_l", "thigh_r", "head", "neck"]:
		_bones[n] = _body.find_bone(n)
	_make_cart()
	_place(0.0)


func _make_cart() -> void:
	_cart = Node3D.new()
	add_child(_cart)
	var wood := Painted.new()
	# A shallow tub of staves with a red rim, two poles forward, and a crook for the lantern.
	wood.add(Painted.lathe([Vector2(0.0, 0.115), Vector2(0.135, 0.115), Vector2(0.175, 0.24), Vector2(0.155, 0.24), Vector2(0.12, 0.135), Vector2(0.0, 0.135)], 12), Transform3D(Basis.from_scale(Vector3(0.92, 1.0, 1.25)), Vector3.ZERO), Building.TIMBER_PALE, 0.8)
	wood.add(Painted.lathe([Vector2(0.165, 0.205), Vector2(0.180, 0.212), Vector2(0.186, 0.236), Vector2(0.172, 0.236)], 14), Transform3D(Basis.from_scale(Vector3(0.92, 1.0, 1.25)), Vector3.ZERO), Pal.RED)
	for s: float in [-1.0, 1.0]:
		wood.add(Painted.tube([Vector3(s * 0.12, 0.15, -0.10), Vector3(s * 0.135, 0.16, -0.32), Vector3(s * 0.11, 0.15, -0.60)], [0.013, 0.012, 0.009], 6, 2), Transform3D.IDENTITY, Building.TIMBER)
	wood.add(Painted.tube([Vector3(-0.115, 0.152, -0.565), Vector3(0.0, 0.175, -0.585), Vector3(0.115, 0.152, -0.565)], 0.009, 5, 2), Transform3D.IDENTITY, Pal.RED)
	wood.add(Painted.tube([Vector3(0.0, 0.13, -0.13), Vector3(0.0, 0.42, -0.15), Vector3(0.0, 0.53, -0.09), Vector3(0.0, 0.52, 0.01), Vector3(0.0, 0.48, 0.03)], [0.014, 0.012, 0.010, 0.008, 0.006], 6, 3), Transform3D.IDENTITY, Building.TIMBER)
	var hang := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.385, 0.03))
	wood.add(Painted.lathe([Vector2(0.0, -0.068), Vector2(0.034, -0.066), Vector2(0.056, -0.045), Vector2(0.068, -0.015), Vector2(0.068, 0.018), Vector2(0.055, 0.046), Vector2(0.032, 0.066), Vector2(0.0, 0.07)], 18), hang, [Color("ffdc86")])
	for y: float in [-0.045, -0.015, 0.018, 0.046]:
		var r := 0.0575 if absf(y) > 0.03 else 0.0695
		wood.add(Painted.lathe([Vector2(r - 0.004, y - 0.004), Vector2(r + 0.002, y), Vector2(r - 0.004, y + 0.004)], 18), hang, [Color("e0913f")])
	wood.add(Painted.lathe([Vector2(0.0, -0.10), Vector2(0.010, -0.095), Vector2(0.034, -0.066)], 9), hang, Pal.RED)
	wood.add(Painted.lathe([Vector2(0.03, 0.062), Vector2(0.034, 0.075), Vector2(0.012, 0.088), Vector2(0.0, 0.10)], 9), hang, Building.GILT)
	# A blanket for the little one.
	wood.add(Painted.lathe([Vector2(0.13, 0.17), Vector2(0.10, 0.205), Vector2(0.0, 0.20)], 12), Transform3D(Basis.from_scale(Vector3(0.95, 1.0, 1.2)), Vector3.ZERO), Pal.DENIM)
	_cart.add_child(wood.shown(false))
	_cart.scale = Vector3.ONE * 1.3
	# (Only a halo: a pool of light painted on the ground would stay where it was made.)
	var halo := MeshInstance3D.new()
	var square := QuadMesh.new()
	square.size = Vector2.ONE * 0.62
	halo.mesh = square
	var glow := ShaderMaterial.new()
	glow.shader = HALO
	glow.set_shader_parameter("glow_color", Color(1.0, 0.72, 0.36))
	glow.set_shader_parameter("strength", 0.16)
	halo.material_override = glow
	halo.position = Vector3(0.0, 0.385, 0.03)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.extra_cull_margin = 0.5
	_cart.add_child(halo)
	var turning := Painted.new()
	for s: float in [-1.0, 1.0]:
		var at := Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(s * 0.175, 0.0, 0.0))
		turning.add(Painted.lathe([Vector2(0.080, -0.013), Vector2(0.095, -0.013), Vector2(0.095, 0.013), Vector2(0.080, 0.013), Vector2(0.080, -0.013)], 16), at, Building.TIMBER)
		for i in 3:
			turning.add(Painted.block(Vector3(0.012, 0.168, 0.014), 0.003), Transform3D(Basis(Vector3.RIGHT, i * PI / 3.0), Vector3(s * 0.175, 0.0, 0.0)), Pal.RED)
		turning.add(Painted.lathe([Vector2(0.0, -0.022), Vector2(0.022, -0.018), Vector2(0.022, 0.018), Vector2(0.0, 0.022)], 9), at, Building.GILT)
	turning.add(Painted.tube([Vector3(-0.17, 0.0, 0.0), Vector3(0.17, 0.0, 0.0)], 0.010, 5, 1), Transform3D.IDENTITY, Building.TIMBER)
	_wheels = Node3D.new()
	_wheels.position = Vector3(0.0, 0.095, 0.03)
	_wheels.add_child(turning.shown(false))
	_cart.add_child(_wheels)
	_child = Clay.body("hedgehog")
	_child.transform = Transform3D(Basis(Vector3.UP, 0.35) * Basis.from_scale(Vector3.ONE * 0.66), Vector3(0.0, 0.185, 0.09))
	_cart.add_child(_child)
	_sparks = CPUParticles3D.new()
	var bit := SphereMesh.new()
	bit.radius = 0.016
	bit.height = 0.032
	bit.radial_segments = 6
	bit.rings = 3
	_sparks.mesh = bit
	_sparks.material_override = Mat.glow(Color("ffe08a"))
	_sparks.emitting = false
	_sparks.one_shot = true
	_sparks.amount = 14
	_sparks.lifetime = 1.8
	_sparks.explosiveness = 0.25
	_sparks.local_coords = false
	_sparks.initial_velocity_min = 0.55
	_sparks.initial_velocity_max = 0.85
	_sparks.spread = 16.0
	_sparks.gravity = Vector3.ZERO
	_sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sparks)


func _spot(along: float) -> Vector2:
	var s := fposmod(along, _long[-1])
	var i := clampi(_long.bsearch(s), 1, _long.size() - 1)
	return _line[i - 1].lerp(_line[i], (s - _long[i - 1]) / maxf(_long[i] - _long[i - 1], 0.0001))


func _stand(node: Node3D, at: Vector2, toward: Vector2, lift: float) -> void:
	var dir: Vector3 = world.night(at)
	var size := node.scale
	node.global_transform = Transform3D(world.planet.upright_basis(dir, world.night(toward)), world.planet.ground_point(dir) + dir * lift)
	node.scale = size


func _place(rock: float) -> void:
	var here := _spot(_gone)
	_stand(_body, here, _spot(_gone + 0.22), 0.02 + rock)
	_stand(_cart, _spot(_gone - 0.62), here, 0.02)


func _process(delta: float) -> void:
	var player: Node3D = world.player
	if player == null:
		return
	var away: float = player.global_position.distance_to(_body.global_position)
	visible = away < NEAR
	if not visible:
		return
	var here := _spot(_gone)
	if _rest > 0.0:
		_rest -= delta
	else:
		for i in LAMPS.size():
			if i != _last and here.distance_to(LAMPS[i]) < 1.0:
				_last = i
				_rest = REST
				_sparks.global_position = _cart.global_transform * Vector3(0.0, 0.5, 0.03)
				_sparks.direction = (world.planet.ground_point(world.night(LAMPS[i])) + world.night(LAMPS[i]) * 1.7 - _sparks.global_position).normalized()
				_sparks.restart()
				if away < 7.0:
					Sfx.play("chime", -22.0, 1.5)
	# She waits for who is standing in front of her.
	var to := _body.global_transform.affine_inverse() * player.global_position
	var waits := away < 1.15 and to.z < 0.0
	var goal := 0.0 if waits or _rest > 0.0 else PACE
	_pace = move_toward(_pace, goal, delta * 1.2)
	_gone += _pace * delta
	_step += _pace * delta * 24.0
	_wheels.rotation.x -= _pace * delta / (0.095 * 1.3)
	var lively := _pace / PACE
	_place(absf(sin(_step)) * 0.008 * lively)
	var swing := sin(_step) * 0.55 * lively
	for one: Array in [["arm_l", 1.0], ["thigh_r", 1.0], ["arm_r", -1.0], ["thigh_l", -1.0]]:
		_body.set_bone_pose_rotation(_bones[one[0]], Quaternion(Vector3.RIGHT, swing * float(one[1])))
	# Up at the lamp, up at her, or along the road with her nose going.
	var up := 0.05 * sin(_step * 0.5)
	var wish := 0.0
	if away < 2.2:
		up = 0.55
		wish = clampf(atan2(-to.x, -to.z), -0.9, 0.9)
	elif _rest > 0.0:
		up = 0.5
	_look = lerpf(_look, wish, 1.0 - exp(-5.0 * delta))
	var held := _body.get_bone_pose_rotation(_bones["head"])
	_body.set_bone_pose_rotation(_bones["head"], held.slerp(Quaternion(Vector3.UP, _look) * Quaternion(Vector3.RIGHT, up), 1.0 - exp(-6.0 * delta)))
	_child.set_bone_pose_rotation(_bones["head"], Quaternion(Vector3.BACK, 0.10 * sin(_step * 0.5)) * Quaternion(Vector3.RIGHT, -0.16 + 0.05 * sin(_gone * 3.0)))
