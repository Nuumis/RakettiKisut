extends "res://scripts/farm/work.gd"
## Grinding: she takes a sack of grain on her shoulder, climbs the two steps and tips it into the hopper. The sails
## outside go faster, the wheels and the stone turn, and flour runs down the chute into the sack: a bag for her.
## This node is at the mill's own zero (scripts/mill/mill.gd), so all places are the mill's.

const Mill := preload("res://scripts/mill/mill.gd")
const Painted := preload("res://scripts/painted.gd")
const Wares := preload("res://scripts/wares.gd")
const JUTE := [Color("d8b98a"), Color("a5805a")]
const FLOUR := [Color("fffaf0"), Color("ddd0c0")]
const GRAIN := [Color("e8bf66"), Color("b98a40")]

const PILE := Vector3(-2.75, 0.16, -1.35)
const BEFORE_STEPS := Vector3(-0.55, 0.16, 1.05)
const UP_THERE := Vector3(-1.14, 0.46, 1.05)
const FULL := Vector3(-2.35, 0.16, -0.62)

var mill: Node3D
var _sack: Node3D
var _bag: Node3D
var _part := 0
var _clock := 0.0
var _next := 0.0
var _long := 0.0


func _ready() -> void:
	add_to_group("interactable")


func reach_distance(from: Vector3) -> float:
	if busy:
		return -1.0
	var at := to_local(from)
	if absf(at.y - 0.3) > 0.9 or at.x > -0.2 or absf(at.z) > 2.6 or at.x < -3.6:
		return INF
	return minf(at.distance_to(PILE), at.distance_to(UP_THERE)) * 0.8


func prompt() -> String:
	return "" if busy else "[E]  Jauha jauhoja"


func interact(_who: Node) -> void:
	if busy:
		return
	begin()
	_part = 0
	_clock = 0.0
	_long = maxf(walk_time(PILE), 0.3)
	show_round(func() -> Array: return [Vector3(-1.75, 0.16, 0.2), 28.0, 2.6, 1.45, Vector3(0.0, 0.75, 0.4)], 1.4)


func _go(part: int) -> void:
	_part = part
	_clock = 0.0
	_from = seat.transform


func _bundle() -> Node3D:
	var p := Painted.new()
	Wares.sack(p, Transform3D(Basis.IDENTITY, Vector3(0.0, -0.20, 0.0)), 0.17, 0.36, JUTE, [], 0.03, RandomNumberGenerator.new())
	return p.shown(true)


func _face(way: Vector3) -> Basis:
	return Basis.looking_at(way, Vector3.UP)


func _act(delta: float) -> void:
	_clock += delta
	match _part:
		0:  # to the pile
			walk_to(Transform3D(_face(Vector3(-0.3, 0.0, -1.0)), PILE), _clock / _long, delta)
			if _clock > _long:
				_go(1)
		1:  # up with it
			crouch(0.7 * (1.0 - smoothstep(0.3, 0.6, _clock)), 0.5 * (1.0 - smoothstep(0.3, 0.6, _clock)))
			if _clock > 0.3 and _sack == null:
				_sack = _bundle()
				add_child(_sack)
				_sack.position = before_her(0.15, 0.35)
				Sfx.play("cloth", -8.0, 0.8)
			_carry(delta)
			if _clock > 0.65:
				_go(2)
				_long = 0.95
		2, 3:  # round the machine to the steps, and up them
			var to := Transform3D(_face(Vector3(0.6, 0.0, 1.0)), BEFORE_STEPS) if _part == 2 else Transform3D(_face(Vector3.LEFT), UP_THERE)
			walk_to(to, _clock / _long, delta)
			if _part == 3:
				seat.position.y += 0.05 * absf(sin(_clock / _long * TAU))
			_carry(delta)
			if _clock > _long:
				_go(_part + 1)
				_long = 0.6
		4:  # over the rim
			var tip := smoothstep(0.05, 0.4, _clock)
			body.want([0.0, 0.0, 0.03, 0.03, null, null, 0.2, 0.2, 0.3, 0.3, 0.05, lerpf(0.05, -0.22, tip)])
			body.head_goal = Vector3(-0.2 * tip, 0.0, 0.0)
			if is_instance_valid(_sack):
				var at := before_her(0.98, 0.42)
				_sack.position = _sack.position.lerp(at, 1.0 - exp(-10.0 * delta))
				_sack.basis = seat.basis * Basis(Vector3.RIGHT, -2.2 * tip)
				hands(_sack.position + Vector3(0.0, -0.02, 0.0), 0.15)
			_next -= delta
			if _clock > 0.35 and _clock < 1.3 and _next <= 0.0:
				_next = 0.035
				mill.busy_for = 6.0
				var top := Vector3(Mill.SPINDLE.x + 0.28 + randf_range(-0.05, 0.05), 1.50, Mill.SPINDLE.y - 0.1 + randf_range(-0.08, 0.08))
				Puffs._fly(world, to_global(top), to_global(top + Vector3(-0.22, -0.32, 0.0)), randf_range(0.02, 0.035), Mat.pair(GRAIN), 0.25)
				if randf() < 0.3:
					Sfx.play("hay", -16.0, 1.5)
			if _clock > 1.4:
				if is_instance_valid(_sack):
					_sack.queue_free()
				_sack = null
				Sfx.play("ratchet", -14.0, 0.7)
				_go(5)
				_long = 0.7
		5, 6:  # down again, and to the chute
			var to := Transform3D(_face(Vector3(0.3, 0.0, -1.0)), BEFORE_STEPS) if _part == 5 else Transform3D(_face(Vector3(-0.1, 0.0, 1.0)), FULL + Vector3(0.0, 0.0, -0.45))
			walk_to(to, _clock / _long, delta)
			_run_flour(delta)
			if _clock > _long:
				_go(_part + 1)
				_long = 0.9
		7:  # it runs
			body.want([0.0, 0.0, 0.03, 0.03, 0.9, 0.9, 0.2, 0.2, 0.9, 0.9, 0.05, -0.12])
			body.head_goal = Vector3(-0.35, 0.0, 0.0)
			body.laugh = _clock > 0.4
			_run_flour(delta)
			if _clock > 1.3:
				_bag = Props.make("flour", {}, {"rests": false, "solid": false})
				add_child(_bag)
				_bag.position = FULL + Vector3(0.0, 0.25, 0.15)
				Sfx.play("plop", -7.0, 0.8)
				_go(8)
		8:  # a bag for her
			body.want([0.0, 0.0, 0.03, 0.03, null, null, 0.2, 0.2, 0.4, 0.4, 0.05, 0.10])
			body.head_goal = Vector3(-0.05, 0.0, 0.0)
			body.laugh = true
			_bag.position = _bag.position.lerp(before_her(0.34, 0.26), 1.0 - exp(-9.0 * delta))
			_bag.basis = seat.basis
			hands(_bag.position + Vector3(0.0, 0.11, 0.0), 0.11)
			if _clock > 0.9:
				Game.add("flour", 2)
				Game.save_game()
				Sfx.play("sparkle", -8.0, 1.0)
				let_go(global_basis * Vector3(0.0, 0.0, -0.3))


func _carry(delta: float) -> void:
	if not is_instance_valid(_sack):
		return
	var at := before_her(0.44 + body.up, 0.24)
	_sack.position = _sack.position.lerp(at, 1.0 - exp(-14.0 * delta))
	_sack.basis = seat.basis * Basis(Vector3.BACK, 0.25)
	hands(_sack.position + Vector3(0.0, -0.04, 0.0), 0.15)
	if _part != 1:
		body.goal[Puppet.LEAN] = 0.14


func _run_flour(delta: float) -> void:
	_next -= delta
	if _next > 0.0:
		return
	_next = 0.03
	var from := Vector3(Mill.SPINDLE.x + randf_range(-0.05, 0.05), 0.60, Mill.SPINDLE.y - 0.95)
	Puffs._fly(world, to_global(from), to_global(from + Vector3(0.0, -0.17, -0.12)), randf_range(0.02, 0.04), Mat.pair(FLOUR), 0.22)
	if randf() < 0.12:
		Sfx.play("ratchet", -20.0, 0.7)


func _stopped() -> void:
	for it in [_sack, _bag]:
		if is_instance_valid(it):
			it.queue_free()
	_sack = null
	_bag = null
	body.up_goal = 0.0
	body.laugh = false
