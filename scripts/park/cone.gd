extends Node
## An ice cream in her left hand while she strolls about: now and then she licks it, it gets smaller and smaller, and at
## last she crunches the wafer. It goes away by itself if something else takes her hands.
##
##   Cone.start(player, "cone_strawberry")      a model of models/park.py
##   Cone.of(player)                            the one she has now, or null

const Props := preload("res://scripts/props.gd")

const LICKS := 9
const EVERY := 2.3
const LICK := 0.95

var girl: Node3D
var holder: Node3D
var _ice: Node3D
var _time := 0.0
var _licks := 0
var _pose: Callable


static func of(player: Node3D) -> Node:
	return player.get_node_or_null(^"Cone")


static func start(player: Node3D, model: String) -> void:
	var old := of(player)
	if old != null:
		old.name = "Gone"
		old.queue_free()
	var one := new()
	one.name = "Cone"
	one.girl = player.girl
	one.holder = Node3D.new()
	one._ice = Props.make(model)
	# (Her fingers point down along -Y when her arm hangs: with her elbow bent the cone stands up.)
	one._ice.rotation.x = deg_to_rad(-100.0)
	one._ice.scale = Vector3.ONE * 1.35
	one._ice.position = Vector3(0.0, -0.03, -0.02)
	one.holder.add_child(one._ice)
	player.add_child(one)


func _ready() -> void:
	girl.hold_thing(holder, false)
	_pose = _posture
	girl.pose_as(_pose, 0.25)


func _process(delta: float) -> void:
	if not is_instance_valid(holder) or girl._posture != _pose or get_parent().swimming:
		_end()
		return
	_time += delta
	var now := int(_time / EVERY)
	if fposmod(_time, EVERY) > EVERY - LICK * 0.5 and now == _licks:
		_licks += 1
		if _licks >= LICKS:
			Sfx.play("crunch", -8.0, 1.1)
			_end()
			girl.celebrate()
			return
		Sfx.play("gulp", -20.0, randf_range(1.5, 1.8))
		# (Only the ice melts away: the wafer is in the lower part of the model.)
		var left := 1.0 - 0.85 * _licks / float(LICKS)
		_ice.scale = Vector3(1.35 * lerpf(0.72, 1.0, left), 1.35 * lerpf(0.55, 1.0, left), 1.35 * lerpf(0.72, 1.0, left))


func _end() -> void:
	set_process(false)
	if is_instance_valid(holder) and girl._posture == _pose:
		girl.pose_as()
		girl.hold_thing(null)
	name = "Gone"
	queue_free()


## Only her left arm: her legs and the other one go on with what they do.
func _posture(_seconds: float, _girl: Node) -> Dictionary:
	var t := fposmod(_time, EVERY)
	var near := smoothstep(EVERY - LICK, EVERY - LICK + 0.3, t) * (1.0 - smoothstep(EVERY - 0.22, EVERY, t))
	var nod := near * sin(t * 13.0) * 0.06
	return {"pose": [null, null, null, null, lerpf(0.95, 1.22, near), null, lerpf(0.05, -0.16, near), null, lerpf(1.0, 1.16, near), null, null, null],
			"turn": Vector3.ZERO, "up": 0.0, "head": Vector3(-0.12 * near + nod, 0.0, 0.0), "eyes": 0.75 * near}
