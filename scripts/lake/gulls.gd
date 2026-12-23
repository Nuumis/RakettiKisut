extends Node3D
## Gulls: they sit on posts and rocks, look about and preen, fly up when she comes too near (or the bell rings), sail round
## over the lake on stiff wings and come down again on another post. Three draws for each while it flies, one while it sits.
## Now and then, when she is on the beach, one of them comes down to the chips on the table, looks left and right, takes one
## and flies off with it in its beak (chips.gd).

const Props := preload("res://scripts/props.gd")

const SHY := 2.3
const PACE := 4.6

var world
## Where they may sit: places in the world.
var perches: Array[Vector3] = []

var chips: Node3D

var _birds: Array[Dictionary] = []
var _next_theft := 14.0


func add(many: int) -> void:
	for k in many:
		var bird := Node3D.new()
		add_child(bird)
		var still := Props.make("lake_gull")
		var body := Props.make("lake_gull_fly")
		bird.add_child(still)
		bird.add_child(body)
		var wings: Array[Node3D] = []
		for side in ["l", "r"]:
			var wing := Props.make("lake_gull_wing_" + side)
			wing.position = Vector3(-0.045 if side == "l" else 0.045, 0.045, -0.02)
			body.add_child(wing)
			wings.append(wing)
		body.visible = false
		var it := {"node": bird, "still": still, "body": body, "wings": wings, "on": k * 2 % perches.size(), "path": [], "gone": 0.0, "wait": randf_range(8.0, 40.0), "time": randf() * 9.0, "far": 0.0, "head": 0.0}
		_birds.append(it)
		_sit(it)


## All fly up.
func scare() -> void:
	for it in _birds:
		if (it["path"] as Array).is_empty():
			it["wait"] = randf_range(0.0, 0.5)


func _sit(it: Dictionary) -> void:
	var at: Vector3 = perches[it["on"]] if not it.get("aim", false) else chips.perch()
	it["path"] = []
	(it["node"] as Node3D).global_transform = Transform3D(world.planet.upright_basis(at.normalized(), world.around(world.LAKE_AT, Vector2(randf_range(-6, 6), randf_range(-6, 6)))), at)
	(it["still"] as Node3D).visible = true
	(it["body"] as Node3D).visible = false
	it["thief"] = it.get("aim", false)
	it["aim"] = false
	var chip: Node3D = it.get("chip")
	if chip != null:
		chip.queue_free()
		it["chip"] = null
	if it["thief"]:
		(it["node"] as Node3D).global_transform = Transform3D(world.planet.upright_basis(at.normalized(), chips.global_position.normalized()), at)
		it["since"] = 0.0


## One of them sets out for the chips.
func steal() -> void:
	for it in _birds:
		if (it["path"] as Array).is_empty() and not it.get("thief", false):
			it["aim"] = true
			_fly(it, chips.perch())
			return


## It stands by the chips: a look to the left, one to the right, a quick bow, and off.
func _thieve(it: Dictionary, her: Vector3, delta: float) -> void:
	var was: float = it["since"]
	it["since"] = was + delta
	var t: float = it["since"]
	var still: Node3D = it["still"]
	var node: Node3D = it["node"]
	if was < 2.3 and node.global_position.distance_to(her) < 1.2:
		still.rotation = Vector3.ZERO
		it["thief"] = false
		_fly(it)
		return
	still.rotation.y = 0.8 * smoothstep(0.3, 0.45, t) - 1.6 * smoothstep(1.0, 1.15, t) + 0.8 * smoothstep(1.7, 1.85, t)
	still.rotation.x = -0.75 * smoothstep(2.05, 2.25, t) * (1.0 - smoothstep(2.40, 2.60, t))
	if was < 2.3 and t >= 2.3:
		var chip := Props.make("lake_chip", {}, {"solid": false})
		chip.position = Vector3(0.0, 0.262, -0.205)
		still.add_child(chip)
		it["chip"] = chip
		Sfx.play("pop", -18.0, 1.5)
	if t >= 2.95:
		still.rotation = Vector3.ZERO
		it["thief"] = false
		_fly(it)
		var flying: Node3D = it["chip"]
		flying.reparent(it["body"], false)
		flying.position = Vector3(0.0, 0.040, -0.262)
		it["wait"] = 20.0


func _fly(it: Dictionary, goal := Vector3.ZERO) -> void:
	var free: Array = []
	for k in perches.size():
		if not _birds.any(func(other: Dictionary) -> bool: return other["on"] == k):
			free.append(k)
	if free.is_empty():
		it["wait"] = 5.0
		return
	var from: Vector3 = (it["node"] as Node3D).global_position
	it["on"] = free[randi() % free.size()]
	var to: Vector3 = perches[it["on"]] if goal == Vector3.ZERO else goal
	var level: float = world.planet.water_level
	var path := [from]
	var turn := randf() * TAU
	var way := 1.0 if randf() < 0.5 else -1.0
	for k in 5:
		var a := turn + way * k * 1.05
		path.append(world.around(world.LAKE_AT, Vector2(cos(a), sin(a)) * randf_range(5.5, 9.5)) * (level + randf_range(3.2, 5.2)))
	path.append(to + to.normalized() * 0.9 + (to - (path[-1] as Vector3)).normalized() * -1.6)
	path.append(to)
	it["path"] = path
	it["gone"] = 0.0
	(it["still"] as Node3D).visible = false
	(it["body"] as Node3D).visible = true
	Sfx.play("squeak", -26.0, randf_range(0.5, 0.6))


func _process(delta: float) -> void:
	var her: Vector3 = world.player.global_position
	if not world.is_in("lake", her.normalized(), 22.0):
		return
	_next_theft -= delta
	if _next_theft <= 0.0 and chips != null:
		var far := her.distance_to(chips.global_position)
		_next_theft = randf_range(35.0, 60.0) if far < 13.0 and far > 2.0 else 4.0
		if far < 13.0 and far > 2.0:
			steal()
	for it in _birds:
		it["time"] = float(it["time"]) + delta
		if it.get("thief", false):
			_thieve(it, her, delta)
		elif (it["path"] as Array).is_empty():
			_rest(it, her, delta)
		else:
			_sail(it, delta)


func _rest(it: Dictionary, her: Vector3, delta: float) -> void:
	it["wait"] = float(it["wait"]) - delta
	var node: Node3D = it["node"]
	if float(it["wait"]) <= 0.0 or node.global_position.distance_to(her) < SHY:
		it["wait"] = randf_range(14.0, 60.0)
		_fly(it)
		return
	# It shifts its feet now and then, and nods.
	var t: float = it["time"]
	var still: Node3D = it["still"]
	still.rotation.y = 0.5 * sin(floorf(t * 0.35) * 2.4) * smoothstep(0.0, 0.2, fposmod(t * 0.35, 1.0)) + 0.5 * sin(floorf(t * 0.35 - 1.0) * 2.4) * (1.0 - smoothstep(0.0, 0.2, fposmod(t * 0.35, 1.0)))
	still.rotation.x = -0.16 * maxf(0.0, sin(t * 1.9)) * (1.0 if fposmod(t, 9.0) < 1.6 else 0.0)


func _sail(it: Dictionary, delta: float) -> void:
	var path: Array = it["path"]
	var gone: float = it["gone"]
	var leg := mini(int(gone), path.size() - 2)
	var a: Vector3 = path[maxi(leg - 1, 0)]
	var b: Vector3 = path[leg]
	var c: Vector3 = path[leg + 1]
	var d: Vector3 = path[mini(leg + 2, path.size() - 1)]
	var at := b.cubic_interpolate(c, a, d, gone - leg)
	var on := b.cubic_interpolate(c, a, d, minf(gone - leg + 0.04, 1.0))
	var node: Node3D = it["node"]
	var last := leg == path.size() - 2
	gone += delta * (PACE if not last else 1.9) / maxf(b.distance_to(c), 0.6)
	it["gone"] = gone
	if gone >= path.size() - 1:
		it["wait"] = randf_range(14.0, 60.0)
		_sit(it)
		return
	var up := at.normalized()
	var ahead := on - at
	if ahead.length() < 0.001:
		return
	var old: float = it["head"]
	var look := Basis.looking_at(ahead.normalized(), up) if absf(ahead.normalized().dot(up)) < 0.97 else node.global_basis
	var bank := clampf((node.global_basis.z).cross(look.z).dot(up) / maxf(delta, 0.001) * 0.35, -0.7, 0.7)
	it["head"] = lerpf(old, bank, 1.0 - exp(-3.0 * delta))
	node.global_transform = Transform3D(look.rotated(look.z, float(it["head"])).orthonormalized(), at)
	# It beats its wings where it rises and before it lands, and sails between.
	var rise: float = clampf(ahead.normalized().dot(up) * 3.0 + (1.0 if leg == 0 or last else 0.0), 0.0, 1.0)
	var t: float = it["time"]
	var beat := sin(t * 13.0) * (0.12 + 0.62 * maxf(rise, 1.0 if fposmod(t, 6.0) < 1.0 else 0.0))
	for k in 2:
		(it["wings"][k] as Node3D).rotation.z = (beat + 0.13) * (1.0 if k == 1 else -1.0)
