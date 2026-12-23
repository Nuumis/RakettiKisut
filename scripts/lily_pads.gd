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
const Props := preload("res://scripts/props.gd")
const Paint := preload("res://scripts/props/paint.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")

## How bouncy a leaf is compared with the trampoline in the park.
const BOUNCE := 0.8
## How many leaves on each body of water, by kind. The lake gets a row of
## leaves to hop across.
const TO_ISLET := [Vector2(-3.7, 10.3), Vector2(-2.2, 8.8), Vector2(-0.8, 7.2), Vector2(-10.9, 1.7), Vector2(-10.3, 3.9), Vector2(7.6, 8.2)]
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
		if kind == "lake" and world.get("LAKE_AT") != null and planet.arc(pool[0], world.village(world.LAKE_AT)) < 1.0:
			# From the shore by the plank bridge to the islet: near enough together to hop along. (Not across the middle: there they skip stones.)
			for k in TO_ISLET.size():
				_add_leaf(world.around(world.LAKE_AT, TO_ISLET[k]), 1.05 + 0.10 * (k % 3), rng, false)
			continue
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
		dip.tween_property(node, "position:y", -0.16, 0.08)
		dip.tween_property(node, "position:y", -0.04, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		Sfx.play("plop", -10.0, 0.7)
		world.planet.splash(node.global_position)
	_player_was_on = on


func _add_leaf(spot: Vector3, size: float, rng: RandomNumberGenerator, by_night: bool) -> void:
	var holder := Node3D.new()
	holder.transform = Transform3D(world.planet.upright_basis(spot, world.planet.plaza_dir).rotated(spot, rng.randf() * TAU),
			spot * (world.planet.water_level + 0.04))
	add_child(holder)
	# (models/lake.py: two with a flower and two without.)
	var bloom := rng.randf() < 0.6
	var kind: int = ([1, 3] if bloom else [2, 4])[rng.randi() % 2]
	var colors := {}
	if by_night and bloom:
		colors = {"petal": Paint.glass(Color("f0d0ff"), Color("c9a0e0")), "petal2": Paint.glass(Color("e2b8f8"), Color("b98ad6"))}
	var leaf := Props.make("lake_lily_%d" % kind, colors)
	leaf.scale = Vector3(size, 1.0, size)
	leaf.position.y = -0.04
	holder.add_child(leaf)
	if world.get("horizon") != null:
		world.horizon.watch(leaf, spot, size, 0.3)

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
