extends "res://scripts/games/field_cat.gd"
## Koppari, the goalkeeper. He stands in front of his goal, steps from side to side with the
## ball and dives after it with great style. Sometimes he gets it, and then he is very proud
## of it; mostly he is a little too late, too short, or jumps so high that the ball rolls
## through under him. football.gd tells him when there is something to guard.

const Ball := preload("res://scripts/games/ball.gd")
const Noises := preload("res://scripts/games/noises.gd")
const Puffs := preload("res://scripts/puffs.gd")

## He stands this far in front of the goal line, and steps aside this quickly.
const LINE := 0.42
const STEPS := 1.9
## From the beginning of a dive to when his paws are furthest, in seconds.
const HIT := 0.34
const GATHER := 0.07
## His middle above the ground when he stands up, and from there to the ball between his paws.
const BODY := 0.32
const PAWS := 0.40
const TIP := deg_to_rad(80.0)
## How long he lies on the grass, and how long it takes to get up.
const LIES := 0.42
const GETS_UP := 0.42

## Set before he is added.
var world
var ball: Ball
## The middle of his goal on the field, and the way out of it.
var goal_at := Vector2(6.0, 0.0)
var out := Vector2(-1.0, 0.0)
## Somebody plays: he stands ready. Otherwise he sits by the post.
var awake := false
## He throws the ball to the place this gives (on the field).
var receiver := Callable()
## How likely he is to save an ordinary shot. (In a match it is changed a little.)
var skill := 0.42

var act := "rest"
var holding := false
## Shots saved one after the other: never more than two.
var saves := 0

var _t := 0.0
var _touch := -1         # the touch of the ball he has made up his mind about
var _plan := {}          # what he is going to do, and when
var _side := 1.0
var _far := 0.0          # how far his middle flies
var _high := 0.3         # ...and how high it is when his paws are furthest
var _hit := HIT
var _saves_it := false
var _done := false       # his paws have met the ball, or have not
var _aims := Vector2.ZERO
var _grip_time := 0.0
var _grip_from := Vector3.ZERO


func _ready() -> void:
	super()
	at = goal_at + out * LINE
	way = out


func think(delta: float) -> void:
	_t += delta
	watching = true
	watch_point = ball.global_position
	match act:
		"rest": _rest(delta)
		"ready": _guard(delta)
		"dive": _dive(delta)
		"leap", "duck", "stare", "catch": _stand_still(delta)
		"beaten": _be_sad(delta)
		"fetch": _fetch(delta)
		"hold": _show_it(delta)
		"throw": _throw(delta)
	settle(delta)
	if holding:
		_carry(delta)


func _go(what: String) -> void:
	act = what
	_t = 0.0


## Nobody plays: he sits by the post and washes himself.
func _rest(delta: float) -> void:
	air = Transform3D.IDENTITY
	var place := goal_at + out * 0.55 + Vector2(0.0, 0.95)
	if awake:
		sitting = false
		if how_upright() > 0.9:
			_go("ready")
		return
	if come(place, 1.1, delta):
		linger(delta, place + out * 3.0, 0.5)


## Side steps, with bent knees.
func _guard(delta: float) -> void:
	air = Transform3D.IDENTITY
	if not awake:
		play("", 0.3)
		_go("rest")
		return
	if playing != "guard" and not is_busy():
		play("guard", 0.22)
	var b: Vector2 = ground.where(ball.global_position)
	var from := b - goal_at
	var before := maxf(0.15, from.dot(out))
	var y := clampf(from.y / (before + 1.1) * 1.05, -0.72, 0.72)
	var step := (goal_at + out * LINE + Vector2(0.0, y) - at).limit_length(STEPS * delta)
	at += step
	going = step / maxf(delta, 0.0001)
	var look := (b - at).normalized()
	face(at + (look if look.dot(out) > 0.75 else (look + out * 1.6).normalized()), delta, 0.7)
	if ball.held or holding:
		return
	# The ball lies about in front of him: he takes it.
	if ball.velocity.length() < 0.5 and before < 1.0 and absf(from.y) < 1.2 and ball.since_her > 1.2 and ball.since_touch > 0.8:
		_go("fetch")
		return
	_consider()
	_begin_plan()


# ------------------------------------------------------------ a shot

## Where the ball will come to the line he stands on: [in how many seconds, where on the field
## (y), how high its middle is]. Empty if it will not.
func foresee() -> Array:
	var p: Vector2 = ground.where(ball.global_position)
	var speed: Vector3 = ground.flat(ball.global_position, ball.velocity)
	var v := Vector2(speed.x, speed.z)
	var climbs := speed.y
	var h: float = maxf(0.0, ball.height())
	if v.dot(-out) < 1.3:
		return []
	const STEP := 0.025
	for i in 60:
		climbs -= Ball.GRAVITY * STEP
		h += climbs * STEP
		if h <= 0.0:
			h = 0.0
			climbs = -climbs * Ball.GRASS if climbs < -0.95 else 0.0
			if climbs == 0.0:
				var fast := v.length()
				v *= maxf(0.0, fast - (Ball.DRAG + Ball.GRASS_DRAG * fast) * STEP) / maxf(fast, 0.001)
		p += v * STEP
		if (p - goal_at).dot(out) <= LINE:
			return [i * STEP, p.y, h + Ball.RADIUS, v.length()]
		if v.length() < 0.5:
			return []
	return []


## A new shot: what will he do about it?
func _consider() -> void:
	if ball.touches == _touch:
		return
	var seen := foresee()
	if seen.is_empty() or absf(seen[1] - goal_at.y) > 1.4 or seen[2] > 1.42:
		return
	_touch = ball.touches
	var off: float = seen[1] - at.y
	var high: float = seen[2]
	var chance := skill
	if absf(off) > 0.62:
		chance -= 0.14
	if absf(seen[1] - goal_at.y) > 0.88:
		chance -= 0.14
	if seen[3] > 9.0:
		chance -= 0.10
	if high > 0.8:
		chance -= 0.10
	if seen[0] < 0.22:
		chance -= 0.15
	chance -= saves * 0.16
	if saves >= 2:
		chance = 0.0
	var gets_it := randf() < chance
	var straight := absf(off) < 0.27
	_plan = {"saves": gets_it}
	if straight and high < 0.62:
		_plan["what"] = "catch" if gets_it else ("leap" if high < 0.42 else "duck")
	elif straight:
		_plan["what"] = "leap" if gets_it else "duck"
	elif gets_it:
		_plan["what"] = "dive"
	else:
		var pick := randf()
		_plan["what"] = "stare" if pick < 0.10 else "dive"
		_plan["how"] = "wrong" if pick < 0.22 else ("short" if pick < 0.58 and absf(off) > 0.6 else "late")


## Begins when it is time.
func _begin_plan() -> void:
	if _plan.is_empty():
		return
	var seen := foresee()
	if seen.is_empty() or ball.touches != _touch:
		_plan = {}
		return
	var what: String = _plan["what"]
	var when: float = seen[0]
	var early := HIT
	if _plan.get("how", "") == "late":
		early = HIT - 0.15
	elif what == "leap":
		early = 0.24
	elif what == "duck":
		early = 0.20
	elif what == "catch":
		early = 0.10
	if when > early:
		return
	_saves_it = _plan["saves"]
	_done = false
	var how: String = _plan.get("how", "")
	_plan = {}
	going = Vector2.ZERO
	_go(what)
	match what:
		"dive":
			var right := Vector2(-out.y, out.x)
			var off: float = (Vector2(0.0, seen[1]) - Vector2(0.0, at.y)).dot(right)
			_side = signf(off) if off != 0.0 else 1.0
			_far = maxf(0.10, absf(off) - PAWS * size * 0.97)
			_high = clampf(seen[2] - 0.10, 0.15, 1.05)
			_hit = clampf(when, 0.17, HIT)
			if how == "short":
				_far = maxf(0.0, _far - 0.36)
				_high = maxf(0.14, _high - 0.12)
			elif how == "wrong":
				_side = -_side
				_far = 0.42
			elif how == "late":
				_hit = HIT
			side = _side
			play("dive", 0.05)
			Noises.at(world, global_position, "swish", -12.0, 1.25)
		"leap":
			_high = clampf(seen[2] - 0.62 * size, 0.12, 0.42) if _saves_it else 0.42
			play("leap", 0.05)
		"duck":
			play("duck", 0.06)
		"catch":
			play("stand_up", 0.12)
		"stare":
			play("stand_up", 0.3)


# ------------------------------------------------------------ in the air

func _dive(delta: float) -> void:
	way = way.slerp(out, 1.0 - exp(-20.0 * delta)).normalized()
	# The pose keeps step with the flight.
	play_time = _t * HIT / _hit if _t < _hit else HIT + _t - _hit
	var ends := _hit + 0.16 + LIES
	if _t < ends:
		air = _flight(_t)
	else:
		var k := clampf((_t - ends) / GETS_UP, 0.0, 1.0)
		if playing == "dive":
			play("hold" if holding else "guard", GETS_UP)
		var from := _flight(ends)
		var to := Transform3D(Basis(), Vector3(from.origin.x + _side * PAWS * 0.55, 0.0, 0.0))
		var e := smoothstep(0.0, 1.0, k)
		air = Transform3D(Basis(Vector3.BACK, -_side * lerpf(PI * 0.5, 0.0, e)), from.origin.lerp(to.origin, e) + Vector3(0.0, sin(k * PI) * 0.05, 0.0))
		if k >= 1.0:
			at += Vector2(-out.y, out.x) * to.origin.x * size
			air = Transform3D.IDENTITY
			_go("hold" if holding else ("beaten" if _done and not _saves_it else "ready"))
			return
	if not _done and _t >= _hit:
		_done = true
		_try_to_take(0.50)
	if _t >= _hit + 0.15 and _t - delta < _hit + 0.15:
		# He lands.
		var here := global_transform * Vector3(0.0, 0.25, 0.0)
		Puffs.ring(self, here, here.normalized(), 5, 0.42)
		Noises.at(world, here, "skittle_down", -7.0, 0.72)


## Where he is `t` seconds after he began to dive, against the place where he stood.
func _flight(t: float) -> Transform3D:
	var far := 0.0
	var high := BODY
	var tip := 0.0
	if t < _hit:
		var k := clampf((t - GATHER) / maxf(_hit - GATHER, 0.01), 0.0, 1.0)
		var e := 1.0 - pow(1.0 - k, 1.7)
		far = _far * e
		high = lerpf(BODY - 0.05 * minf(t / GATHER, 1.0), _high / size, smoothstep(0.0, 1.0, k))
		tip = TIP * smoothstep(0.0, 0.85, k)
	else:
		var s := t - _hit
		far = _far + 0.20 * (1.0 - exp(-s * 7.0))
		high = maxf(0.095, _high / size + (0.55 if _high > 0.35 else 0.0) * s - 8.0 * s * s)
		tip = lerpf(TIP, PI * 0.5, clampf(s / 0.15, 0.0, 1.0))
	var turn := Basis(Vector3.BACK, -_side * tip)
	return Transform3D(turn, Vector3(_side * far / size, high, 0.0) - turn * Vector3(0.0, BODY, 0.0))


func _stand_still(delta: float) -> void:
	way = way.slerp(out, 1.0 - exp(-12.0 * delta)).normalized()
	match act:
		"leap":
			var k := clampf((_t - 0.08) / 0.42, 0.0, 1.0)
			air = Transform3D(Basis(), Vector3(0.0, _high * 4.0 * k * (1.0 - k) / size, 0.0))
			if not _done and _saves_it and _t > 0.10 and _near_paws() < 0.42:
				_done = true
				_try_to_take(0.45)
			if _t > 0.62:
				air = Transform3D.IDENTITY
				_go("hold" if holding else "ready")
		"duck":
			if _t > 1.0:
				_go("ready")
		"stare":
			if _t > 0.9:
				_go("ready")
		"catch":
			if not _done and (_near_paws() < 0.40 or _t > 0.12):
				_done = true
				if _try_to_take(0.70):
					play("hold", 0.08)
					going = -out * 1.5
			if _done:
				stay(delta)
			if _t > 0.45:
				_go("hold" if holding else "ready")


func _near_paws() -> float:
	return ball.global_position.distance_to(_grip())


## His paws are there: does he have it?
func _try_to_take(near: float) -> bool:
	if not _saves_it or _near_paws() > near or ball.held:
		return false
	saves += 1
	var hard := ball.velocity.length()
	if act == "dive" and (hard > 9.5 or randf() < 0.35):
		# Away with it!
		var there := out.rotated(randf_range(0.35, 0.95) * -signf(at.y - goal_at.y + _side * out.x * 0.01))
		var up := global_position.normalized()
		ball.kick(ground.way_at(ball.global_position, there) * randf_range(3.0, 4.6) + up * randf_range(2.4, 3.6), "Koppari")
		_touch = ball.touches
		Noises.at(world, global_position, "boot", -3.0, 1.2)
		return true
	take()
	Noises.at(world, global_position, "boot", -8.0, 0.8)
	return true


# ------------------------------------------------------------ the ball in his paws

func take() -> void:
	holding = true
	ball.held = true
	ball.velocity = Vector3.ZERO
	ball.spin = Vector3.ZERO
	_grip_time = 0.0
	_grip_from = ball.global_position


func _grip() -> Vector3:
	var a := _places[Bone.HAND_L]
	var b := _places[Bone.HAND_R]
	var middle := (a + b) * 0.5
	var ahead := (middle - _places[Bone.CHEST]).normalized()
	return global_transform * (middle + ahead * 0.085)


func _carry(delta: float) -> void:
	_grip_time += delta
	var to := _grip()
	ball.global_position = _grip_from.lerp(to, minf(1.0, _grip_time / 0.07)) if _grip_time < 0.07 else to


## Look what he has got!
func _show_it(delta: float) -> void:
	if not holding:
		_go("ready")
		return
	if playing != "hold":
		play("hold", 0.2)
	stay(delta)
	if _t > 0.8:
		var to: Vector2 = receiver.call()
		if face(to, delta) or _t > 1.4:
			_aims = to
			_go("throw")
			play("throw", 0.10)


func _throw(delta: float) -> void:
	stay(delta)
	if holding and _t >= 0.24:
		holding = false
		ball.held = false
		_aims = receiver.call()
		var from: Vector3 = ball.global_position
		var to: Vector3 = ground.spot(_aims, Ball.RADIUS)
		var up := from.normalized()
		var flat := (to - from) - up * (to - from).dot(up)
		var time := clampf(flat.length() / 6.5, 0.5, 0.95)
		ball.kick(flat / time + up * (Ball.GRAVITY * time * 0.5 + (to - from).dot(up) / time), "Koppari")
		_touch = ball.touches
		Noises.at(world, from, "swish", -8.0, 1.1)
	if _t > 0.62:
		_go("ready")


## The ball is in the net.
func beaten() -> void:
	saves = 0
	_plan = {}
	if act == "leap":
		# Where did it go? He looks for it between his legs.
		air = Transform3D.IDENTITY
		_go("beaten")
		play("peek", 0.12)
	elif act != "dive":
		_go("beaten")


func _be_sad(delta: float) -> void:
	air = Transform3D.IDENTITY
	stay(delta)
	if playing == "peek":
		if _t > 1.6:
			_go("fetch")
		return
	if _t < 0.75:
		if playing != "glum":
			sitting = true
			play("glum", 0.25)
	else:
		_go("fetch")


## Gets the ball out of the net, or from before his feet.
func _fetch(delta: float) -> void:
	air = Transform3D.IDENTITY
	if holding:
		# On two legs, with the ball in his arms, back to the line.
		var line := goal_at + out * 0.25 + Vector2(0.0, clampf(at.y - goal_at.y, -0.7, 0.7))
		var step := (line - at).limit_length(1.25 * delta)
		at += step
		going = step / maxf(delta, 0.0001)
		_turn_toward(out, delta, 0.8)
		if at.distance_to(line) < 0.05:
			_go("hold")
			_t = 0.45
		return
	if ball.held:
		_go("ready")
		return
	var b: Vector2 = ground.where(ball.global_position)
	var deep := (goal_at - b).dot(out)
	if deep < -1.6 or deep > 1.3 or absf(b.y - goal_at.y) > 1.6 or _t > 6.0 or (ball.since_her < 0.5 and deep < 0.0):
		play("guard", 0.2)
		_go("ready")
		return
	if playing in ["glum", "guard"]:
		play("", 0.2)
	sitting = false
	var near := at.distance_to(b)
	if near > 0.42:
		come(b, 2.4, delta, 0.40)
	else:
		stay(delta)
		face(b, delta)
		if ball.velocity.length() < 1.4:
			take()
			play("hold", 0.28)


## Is he busy with the ball himself? (Then the others leave it alone.)
func has_it() -> bool:
	return holding or act in ["fetch", "hold", "throw"]
