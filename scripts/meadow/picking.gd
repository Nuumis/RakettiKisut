extends Node3D
## Picking flowers in the meadow. Now and then, among all that grows there, stands one that is a little bigger than the
## others: □ and it is in her hand. The bunch grows flower by flower, as many as five, and then it is tied and is in her bag
## as a "bouquet", to be given to somebody or put into a vase. What she has picked grows again after a while.
##
##   var picking := Picking.new()
##   picking.world = world
##   picking.places = [["poppy", dir], ["lupin", dir], ...]      (kinds of nature.gd)
##   world.add_part(picking, "Picking")

const Nature := preload("res://scripts/nature.gd")
const Props := preload("res://scripts/props.gd")
const Puffs := preload("res://scripts/puffs.gd")

const FULL := 5
const GROWS_AGAIN := 150.0
const REACH := 1.25
const BIG := 1.45

signal bunch_ready

var world
var places: Array = []
var picked: Array = []       # the kinds in her hand

var _flowers: Array = []     # [node, kind, dir, seconds until it is there again]
var _near := -1
var _bunch: Node3D
var _pose: Callable
var _time := 0.0
var _nod := 0.0
var _keep := 0.0


func _ready() -> void:
	add_to_group("interactable")
	var rng := RandomNumberGenerator.new()
	rng.seed = 515
	for one: Array in places:
		var node := Nature.model(one[0], {"size": BIG}, rng)
		world.scatter(node, one[1], rng.randf() * TAU)
		_flowers.append([node, one[0], one[1], 0.0])
		if world.horizon != null:
			world.horizon.watch(node, one[1], 0.4, 0.9, true)


func reach_distance(from: Vector3) -> float:
	_near = -1
	var best := REACH
	if world.player.riding:
		return INF
	for k in _flowers.size():
		if _flowers[k][3] > 0.0:
			continue
		var away := from.distance_to((_flowers[k][0] as Node3D).global_position)
		if away < best:
			best = away
			_near = k
	return best if _near >= 0 else INF


func prompt() -> String:
	return "[E]  Poimi"


func interact(_who: Node) -> void:
	if _near < 0:
		return
	var flower: Array = _flowers[_near]
	flower[3] = GROWS_AGAIN
	(flower[0] as Node3D).visible = false
	picked.append(flower[1])
	Sfx.play("pop", -12.0, 1.1 + 0.09 * picked.size())
	Puffs.one(self, (flower[0] as Node3D).global_position + flower[2] * 0.25, flower[2] * 0.3, 0.05)
	_nod = 0.5
	_hold()
	if picked.size() >= FULL:
		picked.clear()
		_keep = 2.6
		Game.add("bouquet")
		Game.toast.emit("Kimppu on valmis!")
		Sfx.play("sparkle", -8.0)
		Puffs.stars(self, world.player.global_position + flower[2] * 1.2, flower[2])
		bunch_ready.emit()


## The bunch in her left hand, made of the real flowers.
func _hold() -> void:
	_bunch = Node3D.new()
	for k in picked.size():
		var one := Nature.model(picked[k], {"size": 0.86})
		var a := TAU * k / maxi(picked.size(), 1) + 0.6
		# (Along -Y are her fingers when the arm hangs: she holds them with their heads up when her elbow is bent.)
		one.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-100.0)) * Basis(Vector3(cos(a), 0.0, sin(a)), 0.20 if k > 0 else 0.0), Vector3(0.0, -0.03, 0.05))
		_bunch.add_child(one)
	world.player.girl.hold_thing(_bunch, false)
	_pose = _posture
	world.player.girl.pose_as(_pose, 0.2)
	_keep = 45.0


func _posture(_seconds: float, _girl: Node) -> Dictionary:
	var near := smoothstep(0.0, 0.25, _nod)
	return {"pose": [null, null, null, null, 0.95 + 0.25 * near, null, 0.05 - 0.10 * near, null, 1.0 + 0.2 * near, null, null, null], "turn": Vector3.ZERO, "up": 0.0, "eyes": near, "head": Vector3(-0.2 * near, 0.0, 0.0), "laugh": _keep > 0.0 and _keep < 2.6}


func _process(delta: float) -> void:
	_nod = maxf(0.0, _nod - delta)
	_time -= delta
	if is_instance_valid(_bunch) and _keep > 0.0:
		_keep -= delta
		if _keep <= 0.0 or world.player.girl._posture != _pose:
			_put_away()
	if _time > 0.0:
		return
	_time = 0.5
	for flower: Array in _flowers:
		if flower[3] > 0.0:
			flower[3] -= 0.5
			if flower[3] <= 0.0:
				var node: Node3D = flower[0]
				node.visible = true
				var size := node.scale
				node.scale = size * 0.05
				node.create_tween().tween_property(node, "scale", size, 1.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func _put_away() -> void:
	_keep = 0.0
	if world.player.girl._posture == _pose:
		world.player.girl.pose_as()
		world.player.girl.hold_thing(null)
	_bunch = null
