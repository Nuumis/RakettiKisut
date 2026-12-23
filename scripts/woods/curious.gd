extends Node3D
## Small things of the spruce forest that answer when she touches them or comes near: the mossy statue with its bowl, the owl's
## hole in the dead pine, and the town of the ants.

const Nature := preload("res://scripts/nature.gd")
const Touchable := preload("res://scripts/touchable.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Painted := preload("res://scripts/painted.gd")
const Build := preload("res://scripts/build.gd")
const Mat := preload("res://scripts/mat.gd")
const Pal := preload("res://scripts/pal.gd")

const Do := preload("res://scripts/woods/gesture.gd")
const BLUE := [Color("4a62b8"), Color("33437f")]
const BERRIES := ["blueberry", "lingonberry", "raspberry", "strawberry"]


## The stone cat. Stroked, it purrs from deep within the stone, and sparks come out of the moss. A berry in its bowl is
## gone when she comes back, and a coin lies there.
class Statue extends Node3D:
	var world
	var _bowl := Vector3.ZERO
	var _berry: MeshInstance3D
	var _coin: Node3D
	var _filled := ""      # "", "berry", "coin"
	var _rest := 0.0

	func _ready() -> void:
		add_to_group("interactable")
		add_child(Nature.shape("woods_statue"))
		Do.solid(self, 0.62, 1.7)
		_bowl = Nature.mark("woods_statue", "bowl")
		var ball := SphereMesh.new()
		ball.radius = 0.05
		ball.height = 0.095
		_berry = MeshInstance3D.new()
		_berry.mesh = ball
		_berry.position = _bowl + Vector3.UP * 0.03
		_berry.visible = false
		add_child(_berry)
		_coin = Node3D.new()
		Build.cylinder(_coin, 0.085, 0.085, 0.02, Mat.pair([Color("f0c75e"), Color("c4953a")]), Vector3.ZERO, Vector3(24.0, 0.0, 12.0), 14)
		_coin.position = _bowl + Vector3.UP * 0.05
		_coin.visible = false
		add_child(_coin)

	func reach_distance(from: Vector3) -> float:
		var away := from.distance_to(to_global(Vector3(0.0, 0.0, -0.75)))
		return away if away < 1.5 and _rest <= 0.0 else INF

	func _berries() -> String:
		for id: String in BERRIES:
			if Game.count(id) > 0:
				return id
		return ""

	func prompt() -> String:
		if _filled == "coin":
			return "[E]  Ota kolikko"
		return "[E]  Laita marja kuppiin" if _filled == "" and _berries() != "" else "[E]  Silitä patsasta"

	func interact(_who: Node) -> void:
		var up := global_basis.y
		world.player.face_toward(global_position.normalized())
		if _filled == "coin":
			_filled = ""
			_coin.visible = false
			Game.coins += 5
			Game.changed.emit()
			Sfx.play("coin")
			Puffs.stars(self, to_global(_bowl), up)
			return
		if _filled == "" and _berries() != "":
			var id := _berries()
			Game.consume(id)
			Game.changed.emit()
			_filled = "berry"
			_berry.material_override = Mat.pair(BLUE if id == "blueberry" else Pal.RED)
			_berry.visible = true
			Sfx.play("plop", -8.0, 1.2)
		_rest = 2.4
		Do.look_on(world.player, self, Vector3(1.9, 0.95, -2.0), Vector3(-0.1, 0.72, -0.2), 2.3)
		Sfx.play("cat_purr", -3.0, 0.62)
		for k in 3:
			get_tree().create_timer(0.3 + k * 0.5).timeout.connect(func() -> void: Puffs.stars(self, to_global(Vector3(0.0, 1.0 + 0.35 * k, -0.2)), up))
		Do.gesture(world.player, func(t: float, _girl: Node3D) -> Dictionary:
			return {"pose": [0.0, 0.0, 0.03, 0.03, 0.2, 1.55 + 0.25 * sin(t * 4.0), 0.17, 0.05 + 0.15 * cos(t * 4.0), 0.16, 0.25, 0.0, -0.10], "laugh": t > 0.8, "eyes": 0.0}, 2.1)

	func _process(delta: float) -> void:
		_rest = maxf(_rest - delta, 0.0)
		if _filled == "berry" and world.player.global_position.distance_to(global_position) > 13.0:
			_filled = "coin"
			_berry.visible = false
			_coin.visible = true


## The dead pine. Knock, and two sleepy eyes open in the hole. They follow her, blink, and shut again.
class OwlPine extends Node3D:
	var world
	var _eyes: Array[Node3D] = []
	var _dark: Array[Node3D] = []
	var _open := 0.0
	var _awake := 0.0
	var _blink := 2.0
	var _hole := Vector3.ZERO

	func _ready() -> void:
		add_to_group("interactable")
		add_child(Nature.shape("woods_snag"))
		Do.solid(self, 0.42, 5.5)
		_hole = Nature.mark("woods_snag", "owl")
		for s: float in [-1.0, 1.0]:
			var eye := Node3D.new()
			eye.position = _hole + Vector3(s * 0.064, 0.02, -0.062)
			Build.cylinder(eye, 0.055, 0.055, 0.008, Mat.glow(Color("ffd35a")), Vector3.ZERO, Vector3(90.0, 0.0, 0.0), 16)
			var pupil := Build.cylinder(eye, 0.030, 0.030, 0.010, Mat.pair([Color("2c2030"), Color("2c2030")]), Vector3(0.0, 0.0, -0.004), Vector3(90.0, 0.0, 0.0), 12)
			Build.no_shadows(eye)
			eye.scale = Vector3(1.0, 0.02, 1.0)
			eye.visible = false
			add_child(eye)
			_eyes.append(eye)
			_dark.append(pupil)

	func reach_distance(from: Vector3) -> float:
		var away := from.distance_to(global_position)
		return away if away < 1.5 and _awake <= 0.0 else INF

	func prompt() -> String:
		return "[E]  Koputa"

	func interact(_who: Node) -> void:
		world.player.face_toward(global_position.normalized())
		Do.gesture(world.player, func(t: float, _girl: Node3D) -> Dictionary:
			return {"pose": [0.0, 0.0, 0.03, 0.03, 0.0, 1.75 + 0.22 * sin(t * 37.0) * float(t < 0.6), 0.17, 0.1, 0.16, 0.5, 0.0, -0.06], "head": Vector3(0.45 * smoothstep(0.7, 1.2, t), 0.0, 0.0)}, 1.7)
		for k in 3:
			get_tree().create_timer(k * 0.17).timeout.connect(func() -> void: Sfx.paws("cat_knock", -5.0, 0.8 + 0.05 * k))
		_awake = 9.0
		Do.look_on(world.player, self, Vector3(0.5, 2.5, -1.7), Vector3(0.0, 3.1, 0.0), 5.0)
		get_tree().create_timer(1.3).timeout.connect(func() -> void: Sfx.paws("metsat_owl", -7.0, randf_range(0.95, 1.05)))

	func _process(delta: float) -> void:
		if _awake <= 0.0:
			return
		_awake -= delta
		var wants := 1.0 if _awake < 8.0 and _awake > 0.7 else 0.0
		_blink -= delta
		if _blink < 0.0:
			_blink = randf_range(1.2, 2.8)
			_open = 0.05
		_open = move_toward(_open, wants, delta * (6.0 if wants > 0.0 else 2.5))
		var her := to_local(world.player.global_position + global_basis.y * 0.8) - _hole
		var look := Vector2(clampf(her.x * 0.35, -1.0, 1.0), clampf(her.y * 0.3, -1.0, 0.6)) * 0.017
		for i in 2:
			_eyes[i].visible = _awake > 0.05 and _open > 0.03
			_eyes[i].scale = Vector3(1.0, maxf(_open, 0.03) * (0.72 if _awake > 6.5 else 1.0), 1.0)
			_dark[i].position = Vector3(look.x, look.y, -0.004)


## The ants: three paths from their hill, one over the trail of the children. Every fifth carries something home.
class Ants extends Node3D:
	var world
	const MANY := 66
	var _paths: Array = []
	var _ants: MultiMesh
	var _loads: MultiMesh
	var _time := 0.0

	func _ready() -> void:
		add_child(Nature.shape("woods_anthill"))
		Do.solid(self, 0.72, 0.75)
		var paint := Painted.new()
		var black := [Color("4b2f2a"), Color("33201f")]
		for it: Array in [[-0.036, 0.018], [-0.008, 0.013], [0.028, 0.024]]:
			paint.put(Painted.ball(it[1], 5, 3), Vector3(0.0, 0.022, it[0]), black)
		var one := paint.shown()
		_ants = _many(one, MANY)
		one.free()
		var leaf := Painted.new()
		leaf.put(Painted.plate([Vector2(-0.03, -0.045), Vector2(0.03, -0.045), Vector2(0.036, 0.02), Vector2(0.0, 0.06), Vector2(-0.036, 0.02)], 0.004), Vector3(0.0, 0.07, -0.02), Pal.LEAF, Vector3(70.0, 20.0, 0.0))
		var two := leaf.shown()
		_loads = _many(two, MANY / 5)
		two.free()
		for way: float in [0.4, 2.3, 4.1]:
			var line := PackedVector3Array()
			var a := way
			var at := Vector2.from_angle(a) * 0.45
			for k in 26:
				var place := at
				var foot := to_local(world.planet.ground_point(to_global(Vector3(place.x, 0.0, place.y)).normalized()))
				foot.y = maxf(foot.y, lerpf(0.72, 0.0, clampf((at.length() - 0.3) / 0.62, 0.0, 1.0)))
				line.append(foot + Vector3.UP * 0.01)
				a += sin(k * 0.9 + way * 5.0) * 0.28
				at += Vector2.from_angle(a) * 0.17
			_paths.append(line)

	func _many(shape: MeshInstance3D, count: int) -> MultiMesh:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = shape.mesh
		many.instance_count = count
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = shape.material_override if shape.material_override != null else shape.mesh.surface_get_material(0)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = 12.0
		node.custom_aabb = AABB(Vector3(-5.0, -1.0, -5.0), Vector3(10.0, 3.0, 10.0))
		add_child(node)
		return many

	func _process(delta: float) -> void:
		if world.player.global_position.distance_to(global_position) > 12.0:
			return
		_time += delta
		for i in MANY:
			var line: PackedVector3Array = _paths[i % 3]
			var home := i % 2 == 0
			var t := fposmod(_time * (0.021 + 0.004 * (i % 4)) + float(i * 7 % MANY) / MANY, 1.0)
			t = 1.0 - t if home else t
			var f := t * (line.size() - 1.001)
			var k := int(f)
			var a := line[k]
			var b := line[k + 1]
			var ahead := (b - a).normalized() * (-1.0 if home else 1.0)
			var side := Vector3.UP.cross(ahead).normalized()
			var at := a.lerp(b, f - k) + side * (0.03 + 0.012 * sin(_time * 9.0 + i))
			var size := clampf(minf(t, 1.0 - t) * 18.0, 0.0, 1.0)
			var frame := Transform3D(Basis.looking_at(ahead, Vector3.UP).scaled(Vector3.ONE * maxf(size, 0.001)), at)
			_ants.set_instance_transform(i, frame)
			if i % 10 == 0 and i / 5 < _loads.instance_count:
				_loads.set_instance_transform(i / 5, frame)
				_loads.set_instance_transform(mini(i / 5 + 1, _loads.instance_count - 1), frame)
