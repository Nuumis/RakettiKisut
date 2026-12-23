extends "res://scripts/farm/work.gd"
## Milking Mansikki in the shed beside the barn. She sits down on the little stool, her forehead near the warm flank, and
## each press of □ is one squeeze: left, right, left, right. The jet sings in the pail, higher the fuller it is. Three
## rounds of four, and Mansikki turns her head and moos between them. Then she lifts the full pail: milk for her bag.
## She may leave at any moment with ✕. This node stands under the cow's middle, the cow looks toward its -Z.

const News := preload("res://scripts/farm/news.gd")
const Critter := preload("res://scripts/critter.gd")
const Wildlife := preload("res://scripts/wildlife.gd")

const STOOL := Vector3(-0.47, 0.0, 0.25)
const PAIL := Vector3(-0.07, 0.0, 0.215)
const ROUNDS := 12
## Seconds before there is milk again.
const REST := 75.0

var cow: Critter
var _pail: Node3D
var _milk: Node3D
var _walk := 0.4
var _squeezes := 0
var _beat := 9.0       # seconds since the last squeeze
var _hand := 1.0
var _ends := -1.0      # seconds since the pail was full
var _full_at := -1000.0
var _taken := false


func _ready() -> void:
	add_to_group("interactable")
	cow = Critter.new()
	cow.species = "cow"
	cow.variant = 0
	add_child(cow)
	var stool := Props.make("stool", {}, {"rests": false, "solid": false})
	stool.scale = Vector3(0.68, 0.56, 0.68)
	stool.position = STOOL
	add_child(stool)
	_pail = Node3D.new()
	_pail.add_child(Props.make("bucket", {}, {"solid": false}))
	_milk = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.118
	disc.bottom_radius = 0.10
	disc.height = 0.012
	disc.radial_segments = 14
	disc.rings = 1
	_milk.mesh = disc
	_milk.material_override = Mat.pair([Color("fffdf2"), Color("e9e2d0")])
	_milk.visible = false
	_pail.add_child(_milk)
	_pail.position = PAIL
	add_child(_pail)
	var body_ := StaticBody3D.new()
	body_.collision_layer = 4
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.5, 1.0, 1.35)
	shape.shape = box
	shape.position = Vector3(0.0, 0.5, -0.05)
	body_.add_child(shape)
	add_child(body_)


func ready_to_milk() -> bool:
	return Time.get_ticks_msec() / 1000.0 - _full_at > REST


func reach_distance(from: Vector3) -> float:
	if busy:
		return -1.0
	var away := to_local(from).distance_to(STOOL)
	return away if ready_to_milk() and away < 1.7 else INF


func prompt() -> String:
	if busy:
		return "[E]  Lypsä" if _ends < 0.0 and _squeezes < 4 and time > _walk else ""
	return "[E]  Lypsä Mansikki"


func interact(_who: Node) -> void:
	if busy:
		if _ends < 0.0 and time > _walk + 0.15 and _beat > 0.16:
			_squeeze()
		return
	begin()
	_squeezes = 0
	_beat = 9.0
	_ends = -1.0
	_taken = false
	_walk = walk_time(STOOL) + 0.15
	cow.mood = ""
	show_round(func() -> Array: return [Vector3(-0.2, 0.05, 0.05), 330.0, 1.75, 0.58, Vector3(0.0, 0.42, 0.0)], 1.2)


func _squeeze() -> void:
	_hand = -_hand
	_beat = 0.0
	_squeezes += 1
	var full := _squeezes / float(ROUNDS)
	Sfx.play("milk", -5.0, lerpf(0.75, 1.3, full) * (1.0 if _hand > 0.0 else 1.06))
	_milk.visible = true
	_milk.position.y = lerpf(0.05, 0.215, full)
	_milk.scale = Vector3(lerpf(0.86, 1.06, full), 1.0, lerpf(0.86, 1.06, full))
	var from := _teat(_hand) - Vector3(0.0, 0.05, 0.0)
	for i in 3:
		Puffs._fly(world, global_transform * (from - Vector3(0.0, 0.03 * i, 0.0)), global_transform * (PAIL + Vector3(0.0, _milk.position.y, 0.0)), 0.016 - 0.003 * i, Mat.pair([Color("fffdf2"), Color("e9e2d0")]), 0.16 + 0.03 * i)
	if _squeezes == 4 or _squeezes == 8:
		cow.own.begin("shake" if _squeezes == 8 else "sniff")
		Sfx.play("moo", -9.0, randf_range(0.98, 1.08))
	if _squeezes >= ROUNDS:
		_ends = 0.0
		cow.own.begin(cow.own.happy)


func _teat(side: float) -> Vector3:
	return Vector3(-0.05, 0.375, 0.215 + 0.045 * side)


func _act(delta: float) -> void:
	var sit := Transform3D(Basis.looking_at(Vector3(1.0, 0.0, -0.06), Vector3.UP), Vector3(STOOL.x, 0.115, STOOL.z))
	if time < _walk:
		walk_to(Transform3D(sit.basis, Vector3(STOOL.x - 0.12, 0.0, STOOL.z)), time / _walk, delta)
		return
	var t := time - _walk
	_beat += delta
	if _ends < 0.0:
		if t > 0.5 and not Game.input_blocked() and Input.is_action_just_pressed("jump"):
			let_go(global_basis * Vector3(-1.3, 1.6, 0.0))
			return
		seat.transform = seat.transform.interpolate_with(sit, 1.0 - exp(-9.0 * delta))
		var pull := exp(-_beat * 6.0) * (1.0 - exp(-_beat * 60.0))
		body.want([1.40, 1.40, 1.45, 1.45, 0.9, 0.9, 0.15, 0.15, 0.5, 0.5, 0.26, -0.34 - 0.03 * pull])
		body.up_goal = Puppet.SEAT
		body.head_goal = Vector3(0.12, 0.10, 0.10)
		body.laugh = t < 0.9 or (_squeezes in [4, 8] and _beat < 0.9)
		for s: float in [-1.0, 1.0]:
			# Up to take hold, down with the squeeze.
			var mine := pull if s == _hand else 0.0
			hold(s, _teat(s) + Vector3(-0.03, 0.012 - 0.055 * mine, 0.0))
		_pail.position = PAIL + Vector3(0.0, 0.0, 0.0)
		_pail.rotation.z = sin(_beat * 30.0) * 0.02 * exp(-_beat * 9.0)
		return
	# Full: she takes the pail in both hands, stands up and shows it.
	_ends += delta
	var e := _ends
	var up := smoothstep(0.35, 1.0, e)
	var stand := Transform3D(Basis.looking_at(Vector3(0.25, 0.0, -1.0), Vector3.UP), Vector3(STOOL.x - 0.25, 0.0, STOOL.z - 0.1))
	seat.transform = seat.transform.interpolate_with(stand if e > 0.35 else sit, 1.0 - exp(-7.0 * delta))
	if e < 0.35:
		body.want([1.40, 1.40, 1.45, 1.45, 0.9, 0.9, 0.15, 0.15, 0.5, 0.5, 0.26, -0.45])
		body.up_goal = Puppet.SEAT
	else:
		body.want([0.0, 0.0, 0.03, 0.03, 1.0, 1.0, 0.2, 0.2, 0.6, 0.6, 0.06, 0.10])
		body.up_goal = 0.0
		body.laugh = true
		body.head_goal = Vector3(-0.1, 0.0, 0.0)
	var held := before_her(lerpf(0.24, 0.40, up), 0.27)
	_pail.position = _pail.position.lerp(held - Vector3(0.0, 0.2, 0.0), 1.0 - exp(-10.0 * delta))
	hands(_pail.position + Vector3(0.0, 0.2, 0.0), 0.14)
	if e > 1.0 and not _taken:
		_taken = true
		Game.add("milk", 2)
		News.helped("milk")
		Game.save_game()
		Sfx.play("sparkle", -8.0, 1.1)
		_full_at = Time.get_ticks_msec() / 1000.0
		Wildlife.heart(world, cow.global_position + global_basis * Vector3(-0.1, 1.35, -0.7), global_basis.y)
	if e > 1.9:
		let_go(global_basis * Vector3(-0.3, 0.0, -0.2))


func _stopped() -> void:
	_pail.position = PAIL
	_pail.rotation = Vector3.ZERO
	_milk.visible = false
	body.up_goal = 0.0


func _process(delta: float) -> void:
	super._process(delta)
	var girl: Vector3 = world.player.global_position
	var near := girl.distance_squared_to(global_position) < 49.0
	cow.watching = near and not busy
	if near:
		cow.watch_point = girl + global_basis.y * 0.8
