extends Node3D
## Seven stones in a ring round a pool of light. Each sings its own tone when somebody touches it. If all of them are touched, one after
## another round the ring, the whole forest blooms for a minute.

const Nature := preload("res://scripts/nature.gd")
const Garden := preload("res://scripts/garden.gd")
const Painted := preload("res://scripts/painted.gd")
const Mat := preload("res://scripts/mat.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Gesture := preload("res://scripts/woods/gesture.gd")

const MANY := 7
const WIDE := 2.75
const TONES := [0, 3, 5, 7, 10, 12, 15]
const BLOOM := 60.0
const PATIENCE := 9.0           # so long the ring waits for the next one
const AWAKE := {"line": [Color("fff2a8"), Color("fff2a8"), Garden.GLOW], "pale": [Color("e6e2ff"), Color("b3aedb")]}
const FLOWERS := [{"cap": [Color("ff9fd0"), Color("ff9fd0")], "rim": [Color("fff0fa"), Color("fff0fa")]}, {"cap": [Color("ffd66e"), Color("ffd66e")], "rim": [Color("fffbe0"), Color("fffbe0")]},
		{"cap": [Color("8fd8ff"), Color("8fd8ff")], "rim": [Color("effbff"), Color("effbff")]}]

var world
## Set by magic.gd: where the forest blooms.
var middle := Vector3.UP
var _stones: Array = []          # [node, the sleeping one, the waking one, tone, how loud it is now]
var _done := {}
var _wait := 0.0
var _on := -1
var _pool: Node3D
var _time := 0.0
var _bloom := 0.0
var _open := 0.0
var _beds: Array = []            # [MultiMesh, [Transform3D]]
var _petals: CPUParticles3D


func _ready() -> void:
	for i in MANY:
		var a := TAU * i / MANY
		var place := Vector3(sin(a), 0.0, -cos(a)) * WIDE
		place = to_local(world.planet.ground_point(to_global(place).normalized()))
		var one := Node3D.new()
		var size: float = [1.12, 0.98, 1.05, 0.86, 0.94, 0.78, 0.70][i]
		one.transform = Transform3D(Basis.looking_at(-Vector3(place.x, 0.0, place.z).normalized(), Vector3.UP).scaled(Vector3(size, size, size)), place)
		var sleeping := Nature.shape("woods_singer")
		var waking := Nature.shape("woods_singer", AWAKE)
		waking.visible = false
		one.add_child(sleeping)
		one.add_child(waking)
		Gesture.solid(one, 0.40, 1.1)
		add_child(one)
		_stones.append([one, sleeping, waking, TONES[i], 0.0])
	_pool = Node3D.new()
	var paint := Painted.new()
	var rim := []
	for k in 20:
		var a := TAU * k / 20.0
		rim.append(Vector2(cos(a), sin(a)) * (1.0 + 0.05 * sin(a * 3.0 + 1.0)))
	for ring: Array in [[1.18, 0.0, [Color("5d8fd6")]], [0.95, 0.008, [Color("7fc4ec")]], [0.62, 0.016, [Color("b5eaf5")]], [0.30, 0.024, [Color("f2fdff")]]]:
		var points: Array[Vector2] = []
		for p: Vector2 in rim:
			points.append(p * float(ring[0]))
		paint.put(Painted.plate(points, 0.006), Vector3(0.0, float(ring[1]), 0.0), ring[2], Vector3(90.0, 0.0, 0.0))
	_pool.add_child(paint.shown())
	_pool.position.y = 0.045
	add_child(_pool)
	for k in 9:  # pebbles round it
		var a := TAU * k / 9.0 + 0.2
		var pebble := Nature.shape("pebbles")
		pebble.position = Vector3(cos(a), 0.0, sin(a)) * 1.28
		pebble.rotation.y = k * 2.1
		pebble.scale = Vector3.ONE * 0.8
		if k % 2 == 0:
			add_child(pebble)


func _physics_process(delta: float) -> void:
	var her: Vector3 = world.player.global_position
	var away := her.distance_to(global_position)
	_time += delta
	if _bloom > 0.0 or _open > 0.0:
		_flower(delta)
	if away > 16.0:
		_done.clear()
		return
	_pool.scale = Vector3(1.0 + 0.03 * sin(_time * 1.6), 1.0, 1.0 + 0.03 * sin(_time * 1.6 + 1.0))
	var on := -1
	for i in MANY:
		var stone: Array = _stones[i]
		var one: Node3D = stone[0]
		if her.distance_to(one.global_position) < 0.40 * one.scale.x + 0.34:
			on = i
		stone[4] = move_toward(stone[4], 0.0, delta * 0.55)
		var loud: float = stone[4]
		var lit: bool = loud > 0.02 or _done.has(i) or _bloom > 0.0
		stone[1].visible = not lit
		stone[2].visible = lit
		# It swells as it sings, and sways with the others.
		var swell := 1.0 + 0.06 * loud * sin(_time * 21.0)
		var sway := 0.05 * sin(_time * 1.8 + i) * (1.0 if lit else 0.0)
		(stone[2] as Node3D).transform = Transform3D(Basis(Vector3.BACK, sway).scaled(Vector3(2.0 - swell, swell, 2.0 - swell)), Vector3.ZERO)
	if on >= 0 and on != _on:
		_touch(on)
	_on = on
	if not _done.is_empty():
		_wait -= delta
		if _wait < 0.0:
			_done.clear()


func _touch(i: int) -> void:
	sing(i)
	if _bloom > 0.0:
		return
	# Round the ring, this way or that; a stone out of turn begins a new row.
	if not _done.is_empty() and not _done.has(i) and not (_done.has((i + 1) % MANY) or _done.has((i + MANY - 1) % MANY)):
		_done.clear()
	_done[i] = true
	_wait = PATIENCE
	if _done.size() == MANY:
		_done.clear()
		await get_tree().create_timer(0.7).timeout
		for k in MANY:
			sing(k, -8.0)
			await get_tree().create_timer(0.13).timeout
		bloom()


func sing(i: int, loud := -4.0) -> void:
	var stone: Array = _stones[i]
	stone[4] = 1.0
	var tone := pow(2.0, float(stone[3]) / 12.0)
	Sfx.paws("mushroom", loud, tone)
	Sfx.play("chime", loud - 14.0, tone * 0.5)
	var one: Node3D = stone[0]
	Puffs.ring(self, one.to_global(Vector3(0.0, 0.35, -0.55)), one.global_basis.y.normalized(), 6, 0.35)


## Everything flowers: lights come up out of the moss from the ring outward, and petals sail through the air.
func bloom() -> void:
	if _beds.is_empty():
		_plan_flowers()
	_bloom = BLOOM
	Sfx.play("sparkle", -3.0, 0.8)
	Sfx.play("lullaby", -9.0)
	world.player.girl.celebrate()
	_petals.global_transform = Transform3D(world.planet.upright_basis(middle, world.planet.plaza_dir), world.planet.ground_point(middle) + middle * 5.5)
	_petals.emitting = true


func _plan_flowers() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 19
	var frame: Basis = world.planet.upright_basis(middle, world.planet.plaza_dir)
	for color: Dictionary in FLOWERS:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = Garden.mesh("glow_caps", color)
		var spots: Array[Transform3D] = []
		var tries := 0
		while spots.size() < 60 and tries < 500:
			tries += 1
			var dir: Vector3 = world.planet.offset_dir(middle, frame.x, frame.z, Vector2.from_angle(rng.randf() * TAU) * 13.0 * sqrt(rng.randf()))
			if world.planet.path_distance(dir) < 0.35 or world.planet.water_depth(dir) > 0.0:
				continue
			var size := rng.randf_range(0.8, 1.7)
			spots.append(global_transform.affine_inverse() * Transform3D(world.planet.upright_basis(dir, world.planet.plaza_dir).rotated(dir, rng.randf() * TAU).scaled(Vector3.ONE * size), world.planet.ground_point(dir)))
		many.instance_count = spots.size()
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = Garden.paint("near")
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visible = false
		add_child(node)
		_beds.append([many, spots, node])
	_petals = CPUParticles3D.new()
	var leaf := Painted.new()
	leaf.put(Painted.plate([Vector2(-0.03, -0.05), Vector2(0.03, -0.05), Vector2(0.045, 0.02), Vector2(0.0, 0.055), Vector2(-0.045, 0.02)], 0.004), Vector3.ZERO, [Color("ffd3ea")])
	var shown := leaf.shown()
	_petals.mesh = shown.mesh
	_petals.material_override = shown.material_override if shown.material_override != null else shown.mesh.surface_get_material(0)
	shown.free()
	_petals.amount = 70
	_petals.lifetime = 7.0
	_petals.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_petals.emission_box_extents = Vector3(10.0, 0.8, 10.0)
	_petals.direction = Vector3(1.0, -0.4, 0.3)
	_petals.spread = 50.0
	_petals.gravity = Vector3.ZERO
	_petals.initial_velocity_min = 0.4
	_petals.initial_velocity_max = 0.9
	_petals.angular_velocity_min = -120.0
	_petals.angular_velocity_max = 120.0
	_petals.angle_max = 360.0
	_petals.top_level = true
	_petals.emitting = false
	_petals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_petals)


func _flower(delta: float) -> void:
	_bloom = maxf(_bloom - delta, 0.0)
	var was := _open
	_open = move_toward(_open, 1.0 if _bloom > 0.0 else 0.0, delta / 3.5)
	_petals.emitting = _bloom > 6.0
	var down := (world.player.global_position as Vector3).normalized()
	_petals.gravity = -down * 0.12
	if was == _open:
		return
	for bed: Array in _beds:
		bed[2].visible = _open > 0.0
		for i in (bed[1] as Array).size():
			var place: Transform3D = bed[1][i]
			var late := clampf(place.origin.length() / 22.0, 0.0, 0.7)
			var k := clampf((_open - late) / 0.3, 0.0, 1.0)
			k = maxf(0.001, k * (1.0 + 0.35 * sin(k * PI)))
			(bed[0] as MultiMesh).set_instance_transform(i, place.scaled_local(Vector3(k, k, k)))
