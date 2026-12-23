extends Node3D
## The magic pond: leaves as wide as tables lie on it. They carry her, but not for long: they sink slowly under her, and come up again
## when she has hopped on. In the middle the moon lies in the water, by day too, and mist goes over it.
## Zero is on the water in the middle of the pond.

const Nature := preload("res://scripts/nature.gd")
const Garden := preload("res://scripts/garden.gd")
const Painted := preload("res://scripts/painted.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Mist := preload("res://scripts/woods/mist.gd")

const SINK := 0.085            # metres in a second
const DEEP := 0.30             # so far it goes at most
const TOP := 0.12              # a leaf that floats is so high above the water

var world
## Where the leaves lie, in metres on the water: [x, z, how big].
var leaves: Array = [[0.2, 3.6, 1.0], [-1.2, 2.2, 0.9], [0.5, 1.5, 1.05], [2.1, 0.7, 0.95], [1.5, -1.2, 1.1], [-0.2, -2.0, 0.95], [-1.9, -1.4, 1.0], [-2.7, 0.4, 0.9], [-0.3, -3.6, 0.95]]
var _all: Array = []           # [body, where, how far down, how it swings, was she on it]
var _moon: Node3D
var _time := 0.0


func _ready() -> void:
	for it: Array in leaves:
		var dir: Vector3 = to_global(Vector3(it[0], 0.0, it[1])).normalized()
		if world.planet.water_depth(dir) < 0.18:
			continue
		var body := AnimatableBody3D.new()
		body.sync_to_physics = false
		body.collision_mask = 0
		var part := CollisionShape3D.new()
		part.shape = CylinderShape3D.new()
		part.shape.radius = 0.80 * it[2]
		part.shape.height = 0.10
		part.position.y = -0.045
		body.add_child(part)
		var look := Nature.shape("woods_lilypad")
		look.scale = Vector3.ONE * float(it[2])
		body.add_child(look)
		add_child(body)
		var at := Transform3D(world.planet.upright_basis(dir, world.planet.plaza_dir).rotated(dir, _all.size() * 1.9), dir * (world.planet.water_level + TOP))
		body.global_transform = at
		_all.append([body, at, 0.0, 0.0, false, float(it[2])])
	# The moon, a cat's face in it if one looks well.
	_moon = Node3D.new()
	var paint := Painted.new()
	var face := Vector3(90.0, 0.0, 0.0)
	var disc := func(at: Vector2, half: Vector2, up: float, color: Color) -> void:
		var edge: Array[Vector2] = []
		for k in 24:
			edge.append(Vector2(cos(TAU * k / 24.0) * half.x, sin(TAU * k / 24.0) * half.y))
		paint.put(Painted.plate(edge, 0.004), Vector3(at.x, up, at.y), [color], face)
	disc.call(Vector2.ZERO, Vector2(0.98, 0.98), 0.006, Color("7fb0dc"))
	disc.call(Vector2.ZERO, Vector2(0.80, 0.80), 0.012, Color("fff3c4"))
	for spot: Array in [[Vector2(-0.28, -0.05), Vector2(0.09, 0.11)], [Vector2(0.28, -0.05), Vector2(0.09, 0.11)], [Vector2(0.0, 0.16), Vector2(0.06, 0.04)], [Vector2(0.44, 0.38), Vector2(0.12, 0.09)], [Vector2(-0.38, -0.46), Vector2(0.14, 0.10)]]:
		disc.call(spot[0], spot[1], 0.017, Color("f0d592"))
	_moon.add_child(paint.shown())
	_moon.position = Vector3(-0.35, 0.02, 0.05)
	add_child(_moon)
	var mist := Mist.new()
	mist.wide = 4.4
	mist.color = Color("cdbcf0")
	add_child(mist)


func _physics_process(delta: float) -> void:
	var her: Vector3 = world.player.global_position
	if her.distance_to(global_position) > 40.0:
		return
	_time += delta
	_moon.scale = Vector3(1.0 + 0.025 * sin(_time * 1.1), 1.0, 1.0 + 0.035 * sin(_time * 0.8 + 1.0))
	var swims: bool = world.player.swimming
	for i in _all.size():
		var one: Array = _all[i]
		(one[0] as AnimatableBody3D).collision_layer = 0 if swims else 1   # who swims goes under them
		var body: AnimatableBody3D = one[0]
		var rest: Transform3D = one[1]
		var at := body.to_local(her)
		var on: bool = Vector2(at.x, at.z).length() < 0.86 * float(one[5]) and at.y > -0.08 and at.y < 0.20 and world.player.is_on_floor()
		if on and not one[4]:
			one[3] = 1.0
			Sfx.play("plop", -12.0, 0.7 + 0.06 * (i % 5))
			Puffs.ring(self, rest.origin, rest.basis.y, 7, 0.9)
		one[4] = on
		one[2] = move_toward(one[2], DEEP if on else 0.0, delta * (SINK if on else 0.22))
		one[3] = move_toward(one[3], 0.0, delta * 0.8)
		var dip: float = float(one[2]) + 0.05 * float(one[3]) * cos(_time * 9.0)
		var lean := Basis.IDENTITY
		if on:
			lean = Basis(Vector3(at.z, 0.0, -at.x).normalized(), -0.05 * Vector2(at.x, at.z).length()) if Vector2(at.x, at.z).length() > 0.05 else lean
		var float_up := 0.008 * sin(_time * 1.4 + i)
		body.global_transform = Transform3D(rest.basis * lean * Basis(Vector3.RIGHT, 0.012 * sin(_time * 1.2 + i * 2.0)), rest.origin + rest.basis.y * (float_up - dip))
