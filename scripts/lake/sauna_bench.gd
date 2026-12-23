extends "res://scripts/seat.gd"
## Her place on the sauna bench: sitting there, □ throws water on the stones; a jump brings her down again (seat.gd).
## Zero is on the floor before the benches; she sits .62 up and 1.0 behind it.

const Props := preload("res://scripts/props.gd")

const LONG := 1.75      # one throw, in seconds
const WATER := 0.93     # when the water leaves the ladle

var sauna: Node3D

var _throw := -1.0
var _thrown := false
var _ladle: Node3D
var _held := false


func _ready() -> void:
	super()
	near = 1.35
	off = Vector3(0.0, 0.0, 0.0)
	_seat.position = Vector3(0.0, 0.62, 0.82)
	_ladle = Props.make("lake_ladle")
	add_child(_ladle)
	_lay_down()


func is_ridden() -> bool:
	return _on


func prompt() -> String:
	if not _on:
		return "[E]  Istu lauteille"
	return "" if _throw >= 0.0 else "[E]  Heitä löylyä"


func interact(who: Node) -> void:
	if not _on:
		super(who)
		# So that one sees her face, the cats beside her and the stove.
		world.player.rig.look_toward(to_global(Vector3(0.12, 0.0, 4.0)))
		world.player.girl.pose_as(_sitting, 0.3)
		return
	if _throw < 0.0:
		_throw = 0.0
		_thrown = false


## The ladle waits in the pail.
func _lay_down() -> void:
	_held = false
	if _ladle.get_parent() != self:
		_ladle.reparent(self, false)
	_ladle.transform = Transform3D(Basis.from_euler(Vector3(-1.15, 0.5, 0.0)), Vector3(0.46, 0.42, 0.04) - Vector3(0.0, 0.0, 0.0))


func _take() -> void:
	_held = true
	_ladle.reparent(world.player.girl._own_r, false)
	_ladle.transform = Transform3D(Basis.from_euler(Vector3(-0.35, 0.0, 0.0)), Vector3.ZERO)


## [THIGH_L, THIGH_R, KNEE_L, KNEE_R, ARM_L, ARM_R, OUT_L, OUT_R, ELBOW_L, ELBOW_R, SPREAD, LEAN]
func _sitting(t: float, _girl: Node3D) -> Dictionary:
	var breath := 0.03 * sin(t * 1.7)
	var legs := 0.10 * sin(t * 2.3)
	var pose := [1.42, 1.42, 1.30 + legs, 1.30 - legs, 0.42, 0.42, 0.24, 0.24, 0.30, 0.30, 0.14, 0.06 + breath]
	var head := Vector3(0.05 * sin(t * 0.7), 0.0, 0.0)
	var made := {"pose": pose, "head": head, "tail": 0.35}
	if _throw >= 0.0:
		var p := _throw
		# Down to the pail, up again with a full ladle, back, and over the stones.
		var down := smoothstep(0.0, 0.30, p) * (1.0 - smoothstep(0.38, 0.66, p))
		var back := smoothstep(0.55, 0.76, p) * (1.0 - smoothstep(0.80, 0.93, p))
		var over := smoothstep(0.80, 0.98, p) * (1.0 - smoothstep(1.15, 1.60, p))
		pose[5] = 0.42 + 0.35 * down + 0.50 * back + 1.05 * over
		pose[7] = 0.24 + 0.45 * down - 0.10 * back + 0.55 * over
		pose[9] = 0.30 + 0.05 * down + 1.05 * back - 0.10 * over
		pose[11] = 0.06 - 0.42 * down + 0.12 * back - 0.20 * over
		made["head"] = Vector3(-0.10 * down, -0.45 * minf(1.0, down + back + over), 0.0)
		made["gaze"] = Vector2(-0.6, -0.3 * down)
	elif sauna.heat > 0.4:
		# It is lovely and warm: she shuts her eyes and leans back.
		var bliss := smoothstep(0.0, 1.0, _warm_for) * (1.0 - smoothstep(4.5, 6.0, _warm_for))
		pose[11] += 0.20 * bliss
		made["eyes"] = bliss
		made["head"] = head + Vector3(0.16 * bliss, 0.0, 0.0)
		made["ears"] = 0.4 * bliss
	return made


var _warm_for := 9.0


func _physics_process(delta: float) -> void:
	var was := _on
	super(delta)
	if was and not _on:
		world.player.girl.pose_as()
		_throw = -1.0
	if not _on:
		if _held:
			_lay_down()
		return
	_warm_for += delta
	if _throw < 0.0:
		return
	var before := _throw
	_throw += delta
	if before < 0.30 and _throw >= 0.30:
		_take()
		Sfx.play("plop", -8.0, 0.9)
	if _throw >= WATER and not _thrown:
		_thrown = true
		_warm_for = -1.2
		sauna.hiss(_ladle.global_transform * Vector3(0.0, 0.0, -0.40))
	if _throw >= LONG:
		_throw = -1.0
		_lay_down()


func _stand_up() -> void:
	world.player.girl.pose_as()
	super()
