extends "res://scripts/playground/act.gd"
## The ship's wheel on the platform of the rocket. She takes hold of it and steers: the wheel runs through her
## hands, spoke after spoke. Every press is full speed ahead: she shakes, and smoke rolls out from under the
## rocket on all sides. Back with the stick, or a jump, and she lets go.

const Timber := preload("res://scripts/playground/timber.gd")

enum {WALK, STEER}

const RIM := 0.15
const STAND := Vector3(0.0, 0.0, 0.46)
const FAST := 3.4             # radians per second

var tower: Node3D             # set before it is added
var balloon: Node3D
var turned := 0.0
var turning := 0.0
var puffed := 0

var _wheel: Node3D
var _hub: Vector3
var _phase := WALK
var _since := 0.0
var _walk := 0.3
var _shake := 0.0
var _shaking := false
var _as_it_stands: Transform3D   # the tower, when it does not shake
var _stick := 0.0
var _clicks := 0


func _ready() -> void:
	add_to_group("interactable")
	# (The tower is cut open in front of her while she is up here; her wheel is not.)
	var whole := Timber.own_paint()
	whole.set_shader_parameter(&"peek", Vector4.ZERO)
	Timber.still(self, "playground_helm").material_override = whole
	_hub = Timber.spot("playground_helm", "hub")
	_wheel = Node3D.new()
	_wheel.position = _hub
	add_child(_wheel)
	Timber.still(_wheel, "playground_helm_wheel").material_override = whole


func reach_distance(from: Vector3) -> float:
	if busy:
		return -1.0
	var at := to_local(from)
	return Vector2(at.x, at.z - STAND.z).length() * 1.5 + 0.35 if absf(at.y) < 0.8 and at.z < 1.4 else INF


func prompt() -> String:
	return "[E]  Ohjaa rakettia" if not busy else ("[E]  Kaasua!" if _phase == STEER else "")


func interact(_who: Node) -> void:
	if not busy:
		begin()
		_stick = 0.0
		_shake = 0.0
		_walk = walk_time(STAND)
		_phase = WALK
		_since = 0.0
		Sfx.play("blip", -12.0)
		show_round(_shot, 1.2)
	elif _phase == STEER and _shake < 0.55:
		_shake = 1.0
		puffed += 1
		Sfx.play("foomp", -5.0, randf_range(0.62, 0.72))
		body.jolt(0.7)
		tower.flames.blow()
		if balloon != null:
			balloon.nod()


func _physics_process(delta: float) -> void:
	if busy or absf(turning) > 0.01:
		if not busy:
			turning *= exp(-1.4 * delta)
		turned += turning * delta
		_wheel.basis = Basis(Vector3.BACK, turned)
		var click := floori(turned / TAU * 8.0)
		if click != _clicks:
			_clicks = click
			Sfx.play("ratchet", -21.0, randf_range(1.05, 1.2))
	if _shake > 0.0 or _shaking:
		_shake = move_toward(_shake, 0.0, delta * 1.1)
		_rattle(_shake)
	super(delta)


## The whole rocket trembles, as if it were about to go.
func _rattle(much: float) -> void:
	if not _shaking:
		_shaking = true
		_as_it_stands = tower.transform
	tower.transform = _as_it_stands.translated_local(Vector3(0.010 * sin(time * 83.0), 0.016 * sin(time * 67.0), 0.0) * much)
	if much <= 0.0:
		_shaking = false


func _stopped() -> void:
	if _shaking:
		_shake = 0.0
		_rattle(0.0)


func _act(delta: float) -> void:
	_since += delta
	if _phase == WALK:
		walk_to(Transform3D(Basis.IDENTITY, STAND), time / _walk, delta)
		if time > _walk * 0.6:
			_hands()
		if time >= _walk:
			_phase = STEER
			_since = 0.0
		return
	var wish := 0.0 if Game.input_blocked() else Input.get_axis("move_left", "move_right")
	turning = lerpf(turning, -wish * FAST, 1.0 - exp(-6.0 * delta))
	var roll := turning / FAST
	var rattle := 0.010 * _shake * sin(time * 70.0)
	seat.transform = Transform3D(Basis(Vector3.BACK, roll * 0.10 + rattle), STAND + Vector3(-0.03 * roll, 0.0, 0.0))
	body.up_goal = -0.035 - 0.03 * absf(roll) - 0.05 * _shake
	body.want([0.16 + 0.12 * roll, 0.16 - 0.12 * roll, 0.30, 0.30, 1.0, 1.0, 0.3, 0.3, 0.5, 0.5, 0.16, -0.05 + 0.16 * _shake])
	body.head_goal = Vector3(0.04 + 0.10 * _shake, roll * 0.55, -roll * 0.10)
	body.laugh = _shake > 0.05 or absf(roll) > 0.7
	_hands()
	if Game.input_blocked():
		return
	var back := Input.get_axis("move_forward", "move_back")
	_stick = _stick + delta if back > 0.6 and _since > 0.3 else 0.0
	if Input.is_action_just_pressed("jump") or _stick > 0.25:
		let_go(global_basis * Vector3(0.0, 1.7, 0.7), 0.24)


## The one hand goes with the rim while the other reaches back for the next spoke.
func _hands() -> void:
	for side: float in [-1.0, 1.0]:
		var part := fposmod(turned / 1.25 + (0.5 if side > 0.0 else 0.0), 1.0)
		var a := (0.30 if side > 0.0 else PI - 0.30) + (absf(part - 0.5) * 2.0 - 0.5) * 0.75
		hold(side, _hub + Vector3(cos(a) * RIM, sin(a) * RIM, 0.02))


func _shot() -> Array:
	return [Vector3(0.0, 0.66, 0.36), 20.0, 1.75, 0.22, Vector3(0.0, 0.03, 0.0)]
