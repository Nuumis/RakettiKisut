extends Node3D
## Big water-lily leaves (lumpeen lehdet) floating on the ponds and the lake.
## They bounce her up like a soft trampoline, so she can hop across the water
## from leaf to leaf, and they dip under her when she lands.
##
## A leaf is only solid from above: while she is swimming the leaves let her
## pass underneath, so they never trap her in the water.
##
## world.gd makes this part, sets `world` and adds it to the world.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")

## How bouncy a leaf is compared with the trampoline in the park.
const BOUNCE := 0.8
## How many leaves on each body of water, by kind. The lake gets a row of
## leaves to hop across.
const LEAVES := {"pond": 2, "lake": 6, "night": 3}
const SIZE_SMALLEST := 1.0
const SIZE_BIGGEST := 1.35

## Set by world.gd before this part is added to the world.
var world

var _leaves: Array[Dictionary] = []  # {node, body, rest_height}
var _player_was_on := -1


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	var planet: Node3D = world.planet
	var pools: Array = planet._pools
	for i in pools.size():
		var pool: Array = pools[i]
		var kind: String = pool[4]
		var count: int = LEAVES.get(kind, 0)
		if i == 0:
			count = 1  # the fishing pond is busy already: just one big leaf
		var centre: Vector3 = pool[0]
		var radius: float = pool[1]
		var across := centre.cross(Vector3(0.3, 0.9, 0.2)).normalized()
		for k in count:
			var spot: Vector3
			if kind == "lake":
				# A wobbly row across the lake, near enough together to hop along.
				var along := lerpf(-radius * 0.55, radius * 0.55, k / float(count - 1))
				var side := centre.cross(across).normalized() * rng.randf_range(-0.6, 0.6)
				spot = (centre + (across * along + side) / planet.ground_radius).normalized()
			else:
				var bearing := rng.randf() * TAU + k * 2.0
				var out := rng.randf_range(0.0, radius * 0.35)
				var dir := (across * cos(bearing) + centre.cross(across) * sin(bearing)).normalized()
				spot = (centre + dir * out / planet.ground_radius).normalized()
			if planet.water_depth(spot) < 0.6:
				continue
			_add_leaf(spot, rng.randf_range(SIZE_SMALLEST, SIZE_BIGGEST), rng, kind == "night")


func _physics_process(_delta: float) -> void:
	var player: CharacterBody3D = world.player
	# Not solid while she swims, so she can always swim out from under a leaf.
	var layer := 0 if player.swimming else 1
	var on := -1
	for i in _leaves.size():
		var body: StaticBody3D = _leaves[i]["body"]
		if body.collision_layer != layer:
			body.collision_layer = layer
		var node: Node3D = _leaves[i]["node"]
		var local := node.to_local(player.global_position)
		if Vector2(local.x, local.z).length() < _leaves[i]["size"] and absf(local.y) < 0.4:
			on = i
	if on >= 0 and on != _player_was_on:
		# She has just landed on this leaf: it dips and springs back.
		var node: Node3D = _leaves[on]["leaf"]
		var dip := create_tween()
		dip.tween_property(node, "position:y", -0.12, 0.08)
		dip.tween_property(node, "position:y", 0.0, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		Sfx.play("plop", -10.0, 0.7)
		world.planet.splash(node.global_position)
	_player_was_on = on


func _add_leaf(spot: Vector3, size: float, rng: RandomNumberGenerator, by_night: bool) -> void:
	var holder := Node3D.new()
	holder.transform = Transform3D(world.planet.upright_basis(spot, world.planet.plaza_dir).rotated(spot, rng.randf() * TAU),
			spot * (world.planet.water_level + 0.04))
	add_child(holder)
	var leaf := Build.pivot(holder)
	var green := Mat.cel(Color("4f9a62"), Color("357a4c"))
	# A round leaf with a little notch cut out of it, and a paler rim.
	Build.cylinder(leaf, size, size, 0.06, green, Vector3.ZERO, Vector3.ZERO, 20)
	Build.cylinder(leaf, size * 0.94, size * 0.94, 0.065, Mat.cel(Color("62ad74"), Color("468a58")), Vector3.ZERO,
			Vector3.ZERO, 20)
	var notch := Build.box(leaf, Vector3(size * 0.16, 0.08, size * 0.9), Mat.pair(Pal.WATER), Vector3(0.0, 0.0, size * 0.55))
	notch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 5:
		var a := k * TAU / 5.0 + 0.6
		Build.box(leaf, Vector3(0.03, 0.07, size * 0.8), Mat.cel(Color("3f8a55"), Color("2e6e42")),
				Vector3(sin(a) * size * 0.4, 0.0, cos(a) * size * 0.4), Vector3(0.0, rad_to_deg(a), 0.0))
	if rng.randf() < 0.6:
		# A water lily flower on the leaf: pink, white, or glowing at night.
		var petal: Material = Mat.glow(Color("f0d0ff")) if by_night else (Mat.pair(Pal.ROSE) if rng.randf() < 0.5 else Mat.pair(Pal.WHITE))
		var at := Vector3(size * 0.45, 0.08, -size * 0.2)
		for k in 6:
			var a := k * TAU / 6.0
			Build.sphere(leaf, 0.11, petal, at + Vector3(cos(a) * 0.1, 0.04, sin(a) * 0.1), Vector3(1.0, 0.5, 0.6), 6)
		Build.sphere(leaf, 0.07, Mat.pair(Pal.YELLOW), at + Vector3(0.0, 0.08, 0.0), Vector3.ONE, 6)

	Build.bake(leaf)

	var body := StaticBody3D.new()
	body.add_to_group("trampoline")
	body.set_meta("bounce", BOUNCE)
	var shape := CollisionShape3D.new()
	var disc := CylinderShape3D.new()
	disc.radius = size
	disc.height = 0.1
	shape.shape = disc
	body.add_child(shape)
	holder.add_child(body)
	_leaves.append({"node": holder, "leaf": leaf, "body": body, "size": size})
