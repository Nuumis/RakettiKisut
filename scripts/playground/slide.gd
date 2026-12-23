extends "res://scripts/playground/act.gd"
## The long slide of the rocket. She sits down at its top, rocks back, pulls herself off
## with her hands and slides along the chute, slowly first and then faster, leaning into the
## bends with her arms up; the flat end slows her down and she hops off. In time before she
## goes she can lie down on her belly instead, and on her way she can whirl round. Whoever
## comes out too fast lands on her bottom in the sand.
##
## Walking out onto the chute is enough too: she plumps down and goes.

const Chute := preload("res://scripts/playground/chute.gd")
const Puffs := preload("res://scripts/puffs.gd")

enum {WALK, SIT, ROCK, SLIDE, FLY, LANDED}

const SIT_TIME := 0.42
const ROCK_TIME := 0.54
const PUSH := 1.35            # how fast she goes after pulling herself off, metres per second
const DIVE := 2.1             # ...and on her belly
const PULL := 9.8
const RUB := 0.15             # how much the chute holds her back
const SPIN_TIME := 0.8
const TOO_FAST := 4.0         # faster than this she does not land on her feet

var chute := Chute.new()
## Where she is on it (metres along it) and how fast she goes.
var s := 0.0
var speed := 0.0
var on_belly := false

var _phase := WALK
var _since := 0.0
var _walk := 0.3
var _first := 0.34            # where she sits down
var _aside := 0.0             # how far she has slid up on one side
var _aside_going := 0.0
var _tip := 0.0               # how far she leans to the side
var _tip_going := 0.0
var _yaw := 0.0
var _yaw_going := 0.0
var _spin := -1.0
var _blend := 1.0             # from where she plumped down to the middle of the chute
var _flying := Vector3.ZERO
var _joint := 0


func _ready() -> void:
	add_to_group("interactable")


## For tower.gd: what she walks on.
func surface() -> Shape3D:
	return chute.solid()


func reach_distance(from: Vector3) -> float:
	if busy:
		return -1.0
	var at := to_local(from)
	if at.distance_squared_to(chute.place(4.5)) > 36.0:
		return INF
	if at.y > 3.3:
		var away := at.distance_to(chute.place(-0.1))
		if away < 0.95:
			return away * 0.8
	var on := chute.find(at)
	return 0.1 if on.x > 0.1 and on.x < chute.length - 1.6 and absf(on.y) < 0.3 and on.z > -0.1 and on.z < 0.3 else INF


func prompt() -> String:
	if not busy:
		return "[E]  Laske liukumäkeä"
	if _phase <= ROCK and not on_belly and _since < ROCK_TIME * 0.7:
		return "[E]  Mahalleen"
	return "[E]  Pyörähdä" if _can_spin() else ""


func interact(_who: Node) -> void:
	if not busy:
		_start(0.0, false)
	elif _phase <= ROCK:
		if not on_belly:
			on_belly = true
			Sfx.play("blip", -12.0, 1.3)
	elif _can_spin():
		_spin = 0.0
		Sfx.play("flip", -8.0, 0.9)


func _can_spin() -> bool:
	return _phase == SLIDE and not on_belly and _spin < 0.0 and s < chute.length - 1.9


## `going`: how fast she came onto it by herself.
func _start(going: float, plump: bool) -> void:
	var on := chute.find(to_local(player().global_position))
	var from_top := on.x < 0.45 or not (absf(on.y) < 0.34 and on.z < 0.5)
	begin()
	s = 0.0 if from_top else on.x
	speed = going
	on_belly = false
	_first = 0.34 if from_top else on.x + 0.1
	_aside = 0.0
	_aside_going = 0.0
	_tip = 0.0
	_tip_going = 0.0
	_yaw = 0.0
	_yaw_going = 0.0
	_spin = -1.0
	_since = 0.0
	_joint = 0
	_blend = 1.0
	if plump:
		s = maxf(on.x, 0.3)
		_blend = 0.0
		_phase = SLIDE
		Sfx.play("land", -10.0, 1.3)
		show_round(_shot, 0.9)
		return
	_phase = WALK if from_top else SIT
	_walk = walk_time(_stand().origin)
	Sfx.play("blip", -12.0)
	show_round(_shot, 1.25)


## Where she stands before she sits down at the top.
func _stand() -> Transform3D:
	var ahead := chute.way(0.0)
	ahead = Vector3(ahead.x, 0.0, ahead.z).normalized()
	return Transform3D(Basis.looking_at(ahead, Vector3.UP), ahead * 1.27 + Vector3(0.0, 3.6, 0.0))


## Out onto the chute, on her own feet: she plumps down.
func _physics_process(delta: float) -> void:
	if not busy and not player().riding and player().global_position.distance_squared_to(to_global(chute.place(4.5))) < 36.0:
		var going: Vector3 = global_basis.inverse() * player().velocity
		if going.length() > 1.2 and player().girl.on_floor:
			var on := chute.find(to_local(player().global_position))
			if on.x > 0.22 and on.x < chute.length - 1.7 and absf(on.y) < 0.3 and on.z > -0.1 and on.z < 0.25:
				var down := going.dot(chute.way(on.x))
				if down > (1.0 if on.x < 1.0 else 1.7):
					_start(clampf(down, 1.2, 5.0), true)
	super(delta)


func _act(delta: float) -> void:
	_since += delta
	match _phase:
		WALK:
			walk_to(_stand(), time / _walk, delta)
			if time >= _walk:
				_next(SIT)
				_from = seat.transform
		SIT:
			_sit_down(clampf(_since / SIT_TIME, 0.0, 1.0))
			if _since >= SIT_TIME:
				_next(ROCK)
		ROCK:
			_rock(delta)
		SLIDE:
			_go_down(delta)
		FLY:
			_fly(delta)
		LANDED:
			_sit_in_sand(delta)


func _next(phase: int) -> void:
	_phase = phase
	_since = 0.0


## She steps in and lets herself down, a hand on each side.
func _sit_down(k: float) -> void:
	var on := smoothstep(0.0, 1.0, k)
	var to := seated(chute.seat(_first))
	seat.transform = _from.interpolate_with(to, on)
	seat.position += Vector3(0.0, 0.05 * sin(k * PI), 0.0)
	body.up_goal = Puppet.SEAT * smoothstep(0.15, 0.6, k)
	body.want([lerpf(0.3, 1.4, on), lerpf(1.0, 1.4, on), lerpf(0.7, 0.3, on), lerpf(0.5, 0.3, on), 0.5, 0.5, 0.6, 0.6, 0.4, 0.4, 0.1, -0.12 - 0.2 * sin(k * PI)])
	body.head_goal = Vector3(-0.3 * sin(k * PI), 0.0, 0.0)
	if k > 0.3:
		for side: float in [-1.0, 1.0]:
			hold(side, chute.rim(_first + 0.12, side))


## Back, and off she goes.
func _rock(delta: float) -> void:
	var k := clampf(_since / ROCK_TIME, 0.0, 1.0)
	var hands := _first + 0.12
	if k < 0.52:
		var back := smoothstep(0.0, 0.52, k)
		s = _first - 0.10 * back
		speed = 0.0
		body.goal[Puppet.LEAN] = lerpf(-0.05, 0.2, back)
	else:
		# A pull with both arms: she gets faster and faster until she lets go.
		var most := (DIVE if on_belly else PUSH) * smoothstep(0.52, 1.0, k)
		speed = maxf(speed, most)
		s += speed * delta
		body.goal[Puppet.LEAN] = -0.42
	body.up_goal = Puppet.SEAT
	var legs := 1.45 - float(body.goal[Puppet.LEAN])
	body.want([legs, legs, 0.3, 0.3, 0.5, 0.5, 0.6, 0.6, 0.4, 0.4, 0.1, null])
	body.head_goal = Vector3(0.1, 0.0, 0.0)
	body.laugh = k > 0.5
	seat.transform = seated(chute.seat(s))
	if k < 0.97:
		for side: float in [-1.0, 1.0]:
			hold(side, chute.rim(hands, side))
	if k >= 1.0:
		Sfx.play("whoosh", -12.0, 1.25)
		_next(SLIDE)


func _go_down(delta: float) -> void:
	var down := chute.way(s)
	var flat := smoothstep(chute.length - 1.9, chute.length - 1.2, s)
	var rub := (0.1 if on_belly else RUB) + 0.34 * flat
	speed += (PULL * (-down.y - rub * sqrt(1.0 - down.y * down.y)) - 0.022 * speed * speed) * delta
	speed = maxf(speed, 1.0)
	s += speed * delta
	var bend := chute.bend(s)
	# In a bend she is carried up the outer side, and comes down again after it.
	var push := bend * speed * speed              # (+ : a bend to the left throws her to the right)
	_aside_going += ((clampf(push * 0.014, -0.125, 0.125) - _aside) * 90.0 - _aside_going * 11.0) * delta
	_aside += _aside_going * delta
	# ...and leans into it, a moment late, and a bit too far.
	var lean := clampf(push * 0.010, -0.11, 0.11) + _aside * 1.0
	_tip_going += ((lean - _tip) * 70.0 - _tip_going * 9.0) * delta
	_tip += _tip_going * delta
	_yaw_going += ((clampf(bend * 0.35, -0.2, 0.2) - _yaw) * 60.0 - _yaw_going * 9.0) * delta
	_yaw += _yaw_going * delta
	var turned := _yaw
	if _spin >= 0.0:
		_spin += delta / SPIN_TIME
		if _spin >= 1.0:
			_spin = -1.0
		else:
			turned += TAU * smoothstep(0.0, 1.0, _spin)
	var on := chute.seat(s, _aside)
	on.basis = on.basis * Basis(Vector3.BACK, _tip) * Basis(Vector3.UP, turned)
	if _blend < 1.0:
		# (She came running: from there into the middle.)
		_blend = minf(1.0, _blend + delta / 0.26)
		_from.origin += chute.way(s) * speed * delta
		on = _from.interpolate_with(on, smoothstep(0.0, 1.0, _blend))
	seat.transform = seated(on) if not on_belly else on
	# A soft bump where two lengths of the chute meet.
	var joint := int((s - 1.7) / 1.2)
	if joint != _joint and s > 1.7:
		_joint = joint
		body.jolt(0.28 + 0.05 * speed)
		Sfx.play("step", -17.0, 0.8 + 0.05 * speed)
	if on_belly:
		_lie(flat)
	else:
		_ride(push, flat)
	player().rig.rush = clampf((speed - 2.0) / 5.0, 0.0, 1.0)
	if _since > 0.8:
		_turn_view()
	if s >= chute.length - 0.02:
		_take_off()


## Sitting: arms up, legs ahead, laughing.
func _ride(push: float, flat: float) -> void:
	var t := _since
	var free := smoothstep(0.05, 0.3, t)
	var wind := clampf(speed / 6.0, 0.0, 1.0)
	var lean := lerpf(0.2, 0.3, wind) - 0.5 * flat
	var spin := sin(clampf(_spin, 0.0, 1.0) * PI) if _spin >= 0.0 else 0.0
	var up := lerpf(2.55, 2.8, wind) - 0.8 * flat
	body.up_goal = Puppet.SEAT
	body.turn_goal = Vector3.ZERO
	body.want([
		1.47 - lean + 0.06 * sin(t * 7.0) + 0.35 * spin, 1.47 - lean - 0.06 * sin(t * 7.0) + 0.35 * spin,
		0.16 + 0.1 * sin(t * 5.0) + 0.35 * flat + 1.2 * spin, 0.16 - 0.1 * sin(t * 5.0) + 0.35 * flat + 1.2 * spin,
		lerpf(0.8, up + 0.2 * sin(t * 8.3), free) - 1.1 * spin, lerpf(0.8, up + 0.2 * sin(t * 8.3 + 2.0), free) - 1.1 * spin,
		0.88 + 0.16 * sin(t * 6.1) + 0.45 * spin - 0.014 * push, 0.88 + 0.16 * sin(t * 6.1 + 1.4) + 0.45 * spin + 0.014 * push,
		0.2 + 0.16 * sin(t * 9.0), 0.2 + 0.16 * sin(t * 9.0 + 1.0), 0.13, lean])
	# She looks where the chute goes.
	body.head_goal = Vector3(0.12 - lean * 0.4, clampf(chute.bend(s + 0.7) * 0.75, -0.45, 0.45), -_tip * 0.5)
	body.laugh = true
	body.eyes_goal = 1.0 if s > 5.4 and s < 6.3 else 0.0


## On her belly, head first, flying.
func _lie(flat: float) -> void:
	var t := _since
	var on := smoothstep(0.0, 0.25, t)
	body.turn_quick = 13.0
	body.turn_goal = Vector3(-PI * 0.5 * on, 0.0, 0.0)
	body.up_goal = lerpf(Puppet.SEAT, -0.375, on)
	var kick := sin(t * 11.0) * 0.16
	var arms := lerpf(2.95, 1.9, flat)
	body.want([-0.12 + kick, -0.12 - kick, 0.3 + kick, 0.3 - kick, arms, arms, 0.16 + 0.9 * smoothstep(3.0, 4.6, speed) * (1.0 - flat), 0.16 + 0.9 * smoothstep(3.0, 4.6, speed) * (1.0 - flat),
			0.1, 0.1, 0.05, 0.16])
	body.head_goal = Vector3(0.85, clampf(chute.bend(s + 0.7) * 0.5, -0.35, 0.35), 0.0)
	body.laugh = true


## Off the end.
func _take_off() -> void:
	var fly := chute.way(chute.length) * speed
	Sfx.play("jump", -8.0, 1.15)
	player().rig.rush = 0.0
	if speed < TOO_FAST and not on_belly:
		body.goal[Puppet.LEAN] = -0.2
		player().girl.jump()
		let_go(global_basis * (fly * 0.92 + Vector3(0.0, 2.9, 0.0)), 0.3)
		return
	_flying = fly + Vector3(0.0, 1.9 if on_belly else 2.3, 0.0)
	_next(FLY)


func _fly(delta: float) -> void:
	_flying.y -= 13.0 * delta
	seat.position += _flying * delta
	_level(delta, 7.0)
	var low := _ground(seat.position)
	var t := _since
	if on_belly:
		_lie(0.0)
	else:
		body.want([1.75, 1.6, 0.35, 0.2, 2.5 + sin(t * 20.0) * 0.4, 2.5 - sin(t * 20.0) * 0.4, 0.9, 0.9, 0.2, 0.2, 0.25, 0.12])
		body.head_goal = Vector3(-0.2, 0.0, 0.0)
	body.laugh = true
	if seat.position.y <= low and _flying.y < 0.0:
		seat.position.y = low
		_flying.y = 0.0
		body.jolt(1.5 if not on_belly else 0.7)
		player().girl.land(0.5)
		Sfx.play("land", -3.0, 0.8)
		Sfx.play("snow", -9.0, 0.8)
		var up := global_basis.y.normalized()
		Puffs.ring(player(), seat.global_position, up, 9, 0.8)
		_next(LANDED)


## In the sand: a last bit on her bottom, a laugh, and up again.
func _sit_in_sand(delta: float) -> void:
	var fast := _flying.length()
	_flying = _flying.limit_length(maxf(0.0, fast - 8.5 * delta))
	seat.position += _flying * delta
	seat.position.y = _ground(seat.position)
	_level(delta, 9.0)
	var up := global_basis.y.normalized()
	if fast > 0.6 and Engine.get_physics_frames() % 3 == 0:
		var side := seat.global_basis.x * randf_range(-0.2, 0.2)
		Puffs.one(player(), seat.global_position + side - seat.global_basis.z * 0.2, up * 0.35 + side + seat.global_basis.z * 0.2, randf_range(0.05, 0.09))
	var t := _since
	var wake := 1.05
	var wish := Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() > 0.4 or Input.is_action_pressed("jump")
	if wish and t > 0.45 and t < wake and not Game.input_blocked():
		_since = wake
		t = wake
	if t < wake:
		body.eyes_goal = 1.0 if t > 0.12 and t < 0.75 else 0.0
		body.laugh = true
		var shake := sin(t * 26.0) * 0.05 * smoothstep(0.2, 0.4, t)
		if on_belly:
			_lie(0.0)
			body.want([-0.05, -0.05, 1.3 + shake * 6.0, 1.0 - shake * 6.0, 2.2, 2.2, 0.7, 0.7, 1.2, 1.2, 0.08, 0.28 + shake])
			body.head_goal = Vector3(0.75 + shake, 0.0, 0.0)
		else:
			body.up_goal = Puppet.SEAT
			body.want([1.45, 1.35, 0.35, 0.5, 0.75, 0.75, 0.85, 0.85, 0.45, 0.45, 0.3, 0.1 + shake])
			body.head_goal = Vector3(0.3 + shake * 1.5, 0.0, shake)
		return
	# Up.
	var k := clampf((t - wake) / 0.42, 0.0, 1.0)
	body.eyes_goal = 0.0
	body.turn_goal = Vector3.ZERO
	body.up_goal = lerpf(Puppet.SEAT, 0.0, smoothstep(0.1, 0.8, k))
	body.want([lerpf(1.6, 0.0, k), lerpf(1.2, 0.0, k), lerpf(1.7, 0.05, k), lerpf(1.6, 0.05, k), lerpf(-0.6, 0.0, k), lerpf(-0.6, 0.0, k), 0.3, 0.3, 0.3, 0.3, 0.05, -0.55 * (1.0 - k)])
	body.head_goal = Vector3.ZERO
	if k >= 1.0:
		player().girl.land(0.35)
		let_go(Vector3.ZERO)


## Turns her upright again, facing the way she flies.
func _level(delta: float, quick: float) -> void:
	var ahead := chute.way(chute.length)
	var upright := Basis.looking_at(Vector3(ahead.x, 0.0, ahead.z).normalized(), Vector3.UP)
	seat.basis = Basis(seat.basis.get_rotation_quaternion().slerp(upright.get_rotation_quaternion(), 1.0 - exp(-quick * delta)))


func _ground(at: Vector3) -> float:
	var dir: Vector3 = to_global(at).normalized()
	return to_local(world.planet.ground_point(dir)).y + 0.01


func _stopped() -> void:
	player().rig.rush = 0.0


# ------------------------------------------------------------ the camera

## It goes down beside her, in front of her and a bit above, with the rocket behind her:
## one sees her face, and at the end the way back to the ladder. [show_round() in act.gd]
func _shot() -> Array:
	var part := smoothstep(1.0, chute.length, s) if _phase >= SLIDE else 0.0
	return [seat.position, lerpf(48.0, 20.0, part), lerpf(2.35, 2.75, part), lerpf(0.98, 1.20, part), Vector3(0.0, 0.40, 0.0)]


## Meanwhile the usual camera turns to where it will be needed when she gets off.
func _turn_view() -> void:
	var rig: Node3D = player().rig
	var a := deg_to_rad(20.0)
	rig.look_toward(rig.global_position - global_basis * Vector3(sin(a), 0.0, -cos(a)) * 10.0)
