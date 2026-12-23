extends "res://scripts/playground/act.gd"
## One seat of the big swing (swing.gd), or its nest: a real pendulum. She walks up to it, sits
## down, pushes herself back with her feet and goes. She pumps by herself with her legs and
## her back; a press of the button near either end of the way gives more, up to the height
## of the beam. Jump lets go and she flies; the stick lets her feet drag in the bark, and
## she gets off.

const Timber := preload("res://scripts/playground/timber.gd")
const Puffs := preload("res://scripts/puffs.gd")

enum {WALK, SIT, BACK, GO, STOP}

const BEAM := 2.62            # how high the beam is, and from there down to the seat (models/playground_toys.py)
const DROP := 2.15
const PULL := 6.0             # how strongly it is drawn to its lowest place: there and back in 2.6 s
const EASY := 0.58            # how far she swings by herself, and how far at most (radians)
const MOST := 1.08
const MORE := 0.17            # what one good press gives
const DRAWN_BACK := -0.40     # so far back she walks before she goes

var nest := false
## What hangs there and how: set up() for a seat or the nest, or give these for something else (the tyre).
var model := "playground_swing_seat"
var beam := BEAM
var drop := DROP
var sits := 0.018             # how far above its lowest point she sits
var grip := Vector3(0.213, 1.72, 0.0)  # where her hands hold on: to the side, down from the beam, ahead
var angle := 0.0              # + is ahead
var going := 0.0              # radians per second
var pivot: Node3D

var _x := 0.0
var _phase := WALK
var _since := 0.0
var _walk := 0.3
var _aim := 0.0               # how far she means to swing
var _kick := 0.0              # 1 right after a good press
var _stick := 0.0
var _bend := 0.0
var _side := 1.0
var _paint: ShaderMaterial
var _calm := 0.0              # how long nothing has moved it


## `x`: where on the beam it hangs.
func set_up(x: float, is_nest: bool) -> void:
	_x = x
	nest = is_nest
	if nest:
		model = "playground_nest"
		sits = -0.08


func _ready() -> void:
	carries = true
	add_to_group("interactable")
	pivot = Node3D.new()
	pivot.position = Vector3(_x, beam, 0.0)
	add_child(pivot)
	var shape := Timber.still(pivot, model)
	_paint = Timber.own_paint()
	_paint.set_shader_parameter(&"limp", Vector2(0.0, drop))
	shape.material_override = _paint


## Where one sits on it, in the metres of the swing.
func place(lift := 0.0) -> Transform3D:
	var low := drop - sits - lift
	return Transform3D(Basis(Vector3.RIGHT, angle), pivot.position) * Transform3D(Basis.IDENTITY, Vector3(0.0, -low, 0.27 if nest else 0.0))


func reach_distance(from: Vector3) -> float:
	if busy:
		return -1.0
	var at := to_local(from)
	return Vector3(at.x - _x, at.y, at.z).length() * 0.9 + (0.25 if nest else 0.0)


func prompt() -> String:
	if not busy:
		return "[E]  Makaa keinussa" if nest else "[E]  Keinu"
	return "[E]  Vauhtia      ✕  Hyppää" if _phase == GO else ""


func interact(_who: Node) -> void:
	if not busy:
		begin()
		_next(WALK)
		_aim = 0.0
		_stick = 0.0
		_kick = 0.0
		_walk = walk_time(Vector3(_x, 0.0, -0.40))
		Sfx.play("blip", -12.0)
		show_round(_shot, 1.3)
	elif _phase == GO:
		_push()


## A press on the way: best near the ends, where it turns.
func _push() -> void:
	var quickest := sqrt(2.0 * PULL * (1.0 - cos(maxf(_aim, 0.2))))
	if absf(going) < quickest * 0.62:
		if _aim < MOST - 0.02:
			_aim = minf(MOST, _aim + MORE)
			Sfx.play("whoosh", -9.0, 1.05 + 0.5 * (_aim - EASY))
			if _aim > 0.95:
				Sfx.play("wee", -7.0, randf_range(0.95, 1.08))
		_kick = 1.0
	else:
		_kick = maxf(_kick, 0.35)
		Sfx.play("creak", -8.0, 1.1)


func _next(phase: int) -> void:
	_phase = phase
	_since = 0.0


func _physics_process(delta: float) -> void:
	if not busy and absf(angle) + absf(going) < 0.004:
		_calm += delta
		if _calm > 1.0:
			return
	else:
		_calm = 0.0
	_swing(delta)
	super(delta)
	pivot.rotation.x = angle
	_paint.set_shader_parameter(&"limp", Vector2(_bend, drop))


## Gravity, the air, and what she does to it.
func _swing(delta: float) -> void:
	var held := busy and _phase < GO
	if held:
		return
	going += -PULL * sin(angle) * delta
	if busy and _phase == GO:
		# She pumps: a little more or less with every swing until it is as high as she means it.
		var now := 0.5 * going * going + PULL * (1.0 - cos(angle))
		var wish := PULL * (1.0 - cos(_aim))
		going += clampf((wish - now) * 1.5, -1.0, 1.7) * signf(going) * delta
		_aim = move_toward(_aim, EASY, delta * 0.016)
	else:
		going *= exp(-delta * (2.6 if busy else 0.55))
	var was := angle
	angle += going * delta
	if signf(was) != signf(angle) and absf(going) > 0.5:
		Sfx.play("creak", -17.0 + 4.0 * absf(going), randf_range(0.92, 1.1))
	_bend = lerpf(_bend, clampf(-going * 0.022, -0.06, 0.06) + 0.05 * _kick * signf(going), 1.0 - exp(-delta * 7.0))


func _act(delta: float) -> void:
	_since += delta
	_kick = move_toward(_kick, 0.0, delta * 1.4)
	match _phase:
		WALK:
			# Somebody holds it still while she comes.
			angle = move_toward(angle * exp(-delta * 5.0), 0.0, delta * 0.2)
			going = 0.0
			walk_to(Transform3D(Basis.IDENTITY, Vector3(_x, 0.0, -0.40 if not nest else -0.78)), time / _walk, delta)
			if time >= _walk and absf(angle) < 0.03:
				_next(SIT)
				_from = seat.transform
		SIT:
			_sit(delta)
		BACK:
			_walk_back(delta)
		GO:
			_ride(delta)
			_leave_if_she_wants(delta)
		STOP:
			_drag()


## Back onto the seat, a hand on each rope.
func _sit(_delta: float) -> void:
	var time_ := 0.66 if nest else 0.4
	var k := clampf(_since / time_, 0.0, 1.0)
	angle = 0.0
	going = 0.0
	if nest:
		# She sits down on its edge first, and rolls over into it.
		var edge := place()
		edge.origin += Vector3(0.0, 0.16, -0.52)
		var on := place()
		var first := smoothstep(0.0, 0.5, k)
		var then := smoothstep(0.42, 1.0, k)
		seat.transform = _from.interpolate_with(edge, first).interpolate_with(on, then)
		body.up_goal = lerpf(Puppet.SEAT * first, -0.40, then)
		body.turn_goal = Vector3(PI * 0.5 * then, 0.0, 0.0)
		body.turn_quick = 14.0
		body.want([1.4, 1.4, 1.2, 1.2, -0.3, -0.3, 0.5, 0.5, 0.4, 0.4, 0.05, 0.1])
	else:
		seat.transform = _from.interpolate_with(seated(place()), smoothstep(0.0, 1.0, k))
		seat.position += Vector3(0.0, 0.05 * sin(k * PI), 0.0)
		body.up_goal = Puppet.SEAT * smoothstep(0.1, 0.8, k)
		body.want([1.35 * k, 1.35 * k, 1.3 * k, 1.3 * k, null, null, null, null, null, null, 0.06, -0.3 * sin(k * PI)])
		_hold_ropes()
	if k >= 1.0:
		_next(BACK)
		body.turn_quick = 11.0


## She pushes herself back with her feet until she stands on her toes, and lifts them.
func _walk_back(delta: float) -> void:
	var k := clampf(_since / 0.72, 0.0, 1.0)
	angle = DRAWN_BACK * smoothstep(0.0, 1.0, k)
	going = 0.0
	seat.transform = place() if nest else seated(place())
	if nest:
		_lie(delta)
		if k >= 1.0:
			_aim = 0.42
			_next(GO)
		return
	body.up_goal = Puppet.SEAT
	body.want([0.9, 0.9, 1.5, 1.5, null, null, null, null, null, null, 0.06, -0.26])
	_hold_ropes()
	for side: float in [-1.0, 1.0]:
		# Little steps on the ground.
		var step := k * 2.0 + (0.5 if side > 0.0 else 0.0)
		var lift := maxf(0.0, sin(step * TAU)) * 0.05
		var there := Vector3(_x + side * 0.07, lift, -0.22 + 0.62 * k + 0.10 * cos(step * TAU))
		if k < 0.9:
			stand_on(side, there)
	if k >= 1.0:
		_aim = EASY
		_next(GO)
		Sfx.play("whoosh", -14.0, 1.25)


func _ride(delta: float) -> void:
	seat.transform = place() if nest else seated(place())
	if nest:
		_lie(delta)
		return
	var high := clampf(_aim / 0.9, 0.55, 1.15)
	var quickest := sqrt(2.0 * PULL * (1.0 - cos(maxf(_aim, 0.2))))
	var pace := clampf(going / quickest, -1.0, 1.0)
	# Her legs shoot out as it begins to go forward, and are drawn in under the seat on the way back.
	var out := smoothstep(-0.55, 0.42, pace + 0.35 * angle / maxf(_aim, 0.2) * signf(pace))
	var more := _kick * 0.35
	var float_ := smoothstep(0.75, 1.1, absf(angle)) * 0.10
	body.up_goal = Puppet.SEAT + float_ * 0.12
	var back := lerpf(-0.30, 0.52 + more * 0.5, out) * high
	# (Never so far that her head would be below the seat.)
	back = clampf(back, minf(-1.12 - angle, 0.0), maxf(1.12 - angle, 0.0))
	body.want([lerpf(1.08, 1.60 + more * 0.3, out) - back * 0.35, lerpf(1.02, 1.56 + more * 0.3, out) - back * 0.35, lerpf(1.75, 0.06, out), lerpf(1.68, 0.10, out),
			null, null, null, null, null, null, 0.05, back])
	body.head_goal = Vector3(-back * 0.45 + 0.30 * smoothstep(0.5, 1.0, angle), 0.0, 0.06 * sin(time * 1.3))
	body.laugh = _aim > EASY + 0.08 or _kick > 0.2
	body.eyes_goal = 1.0 if _aim > 0.98 and angle > 0.8 else 0.0
	_hold_ropes()


## On her back in the nest: her arms behind her head, one knee up, and the sky above.
func _lie(_delta: float) -> void:
	body.up_goal = -0.40
	body.turn_goal = Vector3(PI * 0.5, 0.0, 0.0)
	var t := time
	var wave := sin(t * 1.1) * 0.05
	body.want([0.80 + wave, 0.32, 1.35, 0.25 + wave, 2.75, 2.75, 0.75, 0.75, 1.95, 1.95, 0.05, 0.02 + 0.3 * _kick])
	body.head_goal = Vector3(-0.22, 0.22 * sin(t * 0.43), 0.0)
	body.laugh = _kick > 0.1
	body.eyes_goal = 1.0 if fmod(t, 9.0) > 6.5 and _kick <= 0.0 else 0.0


func _hold_ropes() -> void:
	var down := grip.y
	var part := down / drop
	var on := Transform3D(Basis(Vector3.RIGHT, angle), pivot.position)
	for side: float in [-1.0, 1.0]:
		hold(side, on * Vector3(side * grip.x, -down + 0.02 * side, -grip.z + _bend * 4.0 * part * (1.0 - part)))


func _leave_if_she_wants(delta: float) -> void:
	if Game.input_blocked():
		return
	if Input.is_action_just_pressed("jump"):
		_fly()
		return
	var wish := Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() > 0.5
	_stick = _stick + delta if wish and _since > 0.6 else 0.0
	if _stick > 0.3:
		_next(STOP)
		_aim = 0.0
		Sfx.play("snow", -14.0, 0.8)


## Her heels drag in the bark until it hangs still, and she stands up.
func _drag() -> void:
	seat.transform = place() if nest else seated(place())
	if nest:
		_lie(0.0)
	else:
		body.up_goal = Puppet.SEAT
		body.want([1.0, 0.9, 0.95, 0.85, null, null, null, null, null, null, 0.08, 0.12])
		body.head_goal = Vector3(-0.2, 0.0, 0.0)
		body.laugh = false
		_hold_ropes()
	if (absf(angle) < 0.12 and absf(going) < 0.45) or _since > 2.6:
		player().girl.jump()
		let_go(global_basis * Vector3(0.0, 1.7, -1.6))


## Off, and through the air: the higher she swings, the further she flies.
func _fly() -> void:
	var pace := going * (drop - 0.35)
	var way := Vector3(0.0, sin(angle), -cos(angle)) * pace
	var speed := way * 1.2 + Vector3(0.0, 4.6 + 1.2 * clampf(absf(pace) / 5.0, 0.0, 1.0), -1.7)
	speed.z = minf(speed.z, -4.2)  # (always well out to the front, also when it just goes back)
	going *= 0.7
	player().girl.jump()
	Sfx.play("jump", -4.0, 1.2)
	if _aim > 0.8:
		Sfx.play("wee", -6.0, 1.05)
		Puffs.stars(player(), seat.global_position, global_basis.y.normalized())
	let_go(global_basis * speed, 0.3)
	player()._rest_in_air()


func _stopped() -> void:
	_aim = 0.0


# ------------------------------------------------------------ the camera

## From ahead and beside her, on the sunny side; it follows her only a little, so that one feels
## how she comes and goes. [show_round() in act.gd]
func _shot() -> Array:
	var near := seat.position
	if nest:
		# From above, as if one lay in the grass of the sky: her face, the whole ring and the net's shadow.
		return [Vector3(_x, 0.62 + (near.y - 0.4) * 0.3, (near.z - 0.27) * 0.5), -14.0, 1.35, 1.75, Vector3(0.0, 0.0, 0.06)]
	if model == "playground_tyre":
		# (Nearer: the cat on its spring stands beside her.)
		return [Vector3(_x - 0.05, 0.86 + (near.y - 0.4) * 0.5, near.z * 0.40), 21.0, 1.90 + 0.45 * _aim, 0.20, Vector3(0.0, 0.12, 0.0)]
	return [Vector3(_x - 0.05, 0.86 + (near.y - 0.4) * 0.5, near.z * 0.40), -25.0, 2.25 + 0.85 * _aim, 0.20, Vector3(0.0, 0.12, 0.0)]
