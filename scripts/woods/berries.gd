extends "res://scripts/playground/act.gd"
## Berry bushes to pick from: she kneels down, her hand goes from berry to berry, each comes off with a little pop, every
## fourth one goes into her mouth and the others into her bag. They grow back after a while.
##
##     var berries := Berries.new()
##     berries.world = world
##     berries.add("blueberry", dir)          or "lingonberry"; as many places as one likes, one draw each
##     add_child(berries)                     (its parent is at the middle of the planet)

const Garden := preload("res://scripts/garden.gd")
const Nature := preload("res://scripts/nature.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Build := preload("res://scripts/build.gd")
const Mat := preload("res://scripts/mat.gd")

const REGROW := 150.0
const MANY := 8                 # so many berries at one time
const EACH := 0.36              # seconds for one
const BAG := 3                  # what comes to the bag
const PAINT := {"blueberry": [Color("4a62b8"), Color("33437f")], "lingonberry": [Color("dc3b3f"), Color("a02b3a")]}

var _patches: Array[Dictionary] = []   # {id, dir, node, full, bare, spots, regrow}
var _here := -1
var _walk := 0.3
var _picked := 0
var _from_here := Transform3D.IDENTITY
var _fruit: MeshInstance3D
var _targets: Array[Vector3] = []
var _shapes := {}


func add(id: String, dir: Vector3) -> void:
	_patches.append({"id": id, "dir": dir, "regrow": 0.0})


func _ready() -> void:
	add_to_group("interactable")
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for patch in _patches:
		var id: String = patch.id
		var colors: Dictionary = Nature.LINGONBERRY if id == "lingonberry" else {}
		var bare := colors.duplicate()
		bare["berry"] = []
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		patch["full"] = Garden.mesh("blueberry", colors)
		patch["bare"] = Garden.mesh("blueberry", bare)
		many.mesh = patch.full
		many.instance_count = 7
		var node := MultiMeshInstance3D.new()
		world.scatter(node, patch.dir, rng.randf() * TAU)
		var spots: Array[Vector3] = []
		var fruit := Nature.marks("blueberry", "fruit")
		for k in 7:
			var out := Vector2.from_angle(k * TAU / 6.0 + rng.randf() * 0.5) * (0.0 if k == 6 else rng.randf_range(0.42, 0.62))
			var size := rng.randf_range(0.95, 1.4) * (0.78 if id == "lingonberry" else 1.0)
			var foot: Vector3 = node.to_local(world.planet.ground_point(node.to_global(Vector3(out.x, 0.0, out.y)).normalized()))
			var at := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size), foot)
			many.set_instance_transform(k, at)
			for f in fruit.size():
				if f % 3 == 0:
					spots.append(at * fruit[f])
		node.multimesh = many
		node.material_override = Garden.paint("near")
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = 45.0
		patch["node"] = node
		patch["spots"] = spots
		world.horizon.watch(node, patch.dir, 1.0, 0.6)
		world.note_thing(patch.dir, 0.9)
	_fruit = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.033
	ball.height = 0.062
	ball.radial_segments = 8
	ball.rings = 5
	_fruit.mesh = ball
	_fruit.visible = false
	_fruit.top_level = true
	add_child(_fruit)


func reach_distance(from: Vector3) -> float:
	if busy:
		return -1.0
	_here = -1
	var best := 1.75
	for i in _patches.size():
		if _patches[i].regrow <= 0.0:
			var away := from.distance_to((_patches[i].node as Node3D).global_position)
			if away < best:
				best = away
				_here = i
	return best if _here >= 0 else INF


func prompt() -> String:
	if busy:
		return ""
	return "[E]  Poimi puolukoita" if _patches[_here].id == "lingonberry" else "[E]  Poimi mustikoita"


func interact(_who: Node) -> void:
	if busy:
		return
	reach_distance(player().global_position)
	if _here < 0:
		return
	var bush: Node3D = _patches[_here].node
	global_transform = bush.global_transform.orthonormalized()   # everything is measured from the bush now
	begin()
	_picked = 0
	var away := seat.position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.05 else Vector3.BACK
	var spot := away * 0.92
	spot.y = to_local(world.planet.ground_point(to_global(spot).normalized())).y
	_from_here = Transform3D(Basis.looking_at(-away, Vector3.UP), spot)
	_walk = walk_time(spot)
	# The berries on her side, those she can reach.
	var near: Array = _patches[_here].spots.duplicate()
	near.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_to(spot + Vector3.UP * 0.35) < b.distance_to(spot + Vector3.UP * 0.35))
	_targets.clear()
	for k in MANY:
		_targets.append(near[(k * 5) % mini(near.size(), 14)])
	_fruit.material_override = Mat.pair(PAINT[_patches[_here].id])
	Sfx.play("cloth", -14.0, 1.1)


func _act(delta: float) -> void:
	if time < _walk:
		walk_to(_from_here, time / _walk, delta)
		return
	var t := time - _walk - 0.25
	var k := clampi(floori(t / EACH), 0, MANY - 1)
	var part := clampf(t / EACH - k, 0.0, 1.0)
	seat.transform = _from_here
	# On her knees, leaning over the bush.
	body.want([0.55, 0.20, 1.75, 1.95, 0.75, 0.9, 0.2, 0.2, 0.6, 0.7, 0.10, -0.30])
	body.up_goal = -0.135
	var eats := k % 4 == 3
	var berry := _targets[k]
	var shoulder := seat.transform * Vector3(0.12, 0.45, 0.0)
	var reach := shoulder + (berry - shoulder).limit_length(0.30)
	var mouth := seat.transform * Vector3(0.02, 0.60, -0.22)
	var bag := seat.transform * Vector3(-0.10, 0.40, -0.20)
	if t >= 0.0:
		var goal := mouth if eats else bag
		var hand := reach.lerp(goal, smoothstep(0.35, 0.95, part)) if part > 0.35 else (bag if k == 0 else _last_goal(k - 1, mouth, bag)).lerp(reach, smoothstep(0.0, 0.35, part))
		hold(1.0, hand)
		hold(-1.0, bag + Vector3(0.0, -0.05, 0.0))
		body.head_goal = Vector3(-0.42 if not eats else -0.05, -0.15 + 0.1 * sin(k * 2.0), 0.0)
		body.laugh = eats and part > 0.6
		_fruit.visible = part > 0.33
		_fruit.global_position = to_global(hand + (berry - reach) * (1.0 - smoothstep(0.33, 0.55, part)))
		if part > 0.33 and _picked == k:
			_picked = k + 1
			Sfx.play("pop", -13.0, 1.15 + 0.06 * (k % 4) + randf() * 0.05)
			if eats:
				Sfx.play("eat", -15.0, 1.35)
			if _picked >= MANY - 1 and _patches[_here].regrow <= 0.0:
				_strip()
	var wants_off := t > EACH and Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() > 0.35 and not Game.input_blocked()
	if t > MANY * EACH or wants_off:
		let_go(Vector3.ZERO)


func _last_goal(k: int, mouth: Vector3, bag: Vector3) -> Vector3:
	return mouth if k % 4 == 3 else bag


## The bush is bare now, for a while.
func _strip() -> void:
	var patch := _patches[_here]
	patch.regrow = REGROW
	(patch.node.multimesh as MultiMesh).mesh = patch.bare


func _stopped() -> void:
	_fruit.visible = false
	if _here < 0 or _picked == 0:
		return
	Game.add(_patches[_here].id, maxi(1, roundi(BAG * float(_picked) / MANY)))
	Game.changed.emit()
	if _picked >= MANY:
		player().girl.celebrate()
		Sfx.play("coin", -14.0, 1.3)


func _process(delta: float) -> void:
	for patch in _patches:
		if patch.regrow > 0.0:
			patch.regrow -= delta
			if patch.regrow <= 0.0:
				(patch.node.multimesh as MultiMesh).mesh = patch.full
