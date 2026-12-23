extends RefCounted
## Moves the child's back, arms, legs and head while she does something on a toy: climbs
## a ladder, slides, turns a wheel. Every joint is on a spring of its own, so whatever it is
## told to do it gets there softly, swings over a little and settles: no movement ever
## jumps, and the arms come after the body as real ones do.
##
##   body.goal[Puppet.ARM_L] = 2.4         where a joint should go (see girl.gd for what they mean)
##   body.grip(1.0, place)                 the right hand (-1.0: the left one) holds on to a place
##   body.step_on(-1.0, place)             the left foot stands on a place
##   body.step(delta)                      once every physics step
##   girl.pose_as(body.pose)
##
## Places are measured from the seat (its -Z is ahead of her). grip() and step_on() count
## for one step: a hand that nobody holds goes back to its spring.

enum {THIGH_L, THIGH_R, KNEE_L, KNEE_R, ARM_L, ARM_R, OUT_L, OUT_R, ELBOW_L, ELBOW_R, SPREAD, LEAN}

const STAND := [0.0, 0.0, 0.03, 0.03, 0.0, 0.0, 0.17, 0.17, 0.16, 0.16, 0.0, 0.0]
## Sitting on the ground or on a seat, legs ahead.
const SIT := [1.45, 1.45, 0.25, 0.25, 0.35, 0.35, 0.3, 0.3, 0.4, 0.4, 0.06, 0.0]
## How far she goes down when she sits: her thighs lie on the seat then.
const SEAT := -0.25

# Her measures (girl.gd): where the joints are above her feet, and how long her limbs are.
const SHOULDER := Vector3(0.12, 0.575, 0.0)
const HIP := Vector3(0.075, 0.31, 0.0)
const UPPER := 0.115
const FORE := 0.126
const THIGH := 0.13
const SHIN := 0.13
## From her ankle down to the sole of her shoe.
const SOLE := 0.048

var goal: Array = STAND.duplicate()
## How stiff each spring is (radians per second), and how soon it stops swinging (1: at once).
var quick: Array = [17.0, 17.0, 18.0, 18.0, 13.0, 13.0, 12.0, 12.0, 13.0, 13.0, 12.0, 12.0]
var calm: Array = [0.8, 0.8, 0.8, 0.8, 0.62, 0.62, 0.58, 0.58, 0.6, 0.6, 0.9, 0.75]
var up := 0.0             # how far her body goes up from where it stands (SEAT: she sits)
var up_goal := 0.0
var up_quick := 15.0
var turn := Vector3.ZERO  # her whole body tips over round her middle (x: + is onto her back)
var turn_goal := Vector3.ZERO
var turn_quick := 11.0
var head := Vector3.ZERO  # x: + looks up, y: + to her left, z: + tips to her left
var head_goal := Vector3.ZERO
var eyes := 0.0
var eyes_goal := 0.0
var laugh := false

var _now: Array = STAND.duplicate()
var _going: Array = []
var _up_going := 0.0
var _turn_going := Vector3.ZERO
var _head_going := Vector3.ZERO
var _hand := {-1.0: 0.0, 1.0: 0.0}       # how firmly each hand holds
var _hand_at := {-1.0: Vector3.ZERO, 1.0: Vector3.ZERO}
var _hand_held := {-1.0: false, 1.0: false}
var _foot := {-1.0: 0.0, 1.0: 0.0}
var _foot_at := {-1.0: Vector3.ZERO, 1.0: Vector3.ZERO}
var _foot_held := {-1.0: false, 1.0: false}


func _init() -> void:
	start()


## Begins anew, standing.
func start(from: Array = STAND) -> void:
	goal = from.duplicate()
	_now = from.duplicate()
	_going = []
	_going.resize(12)
	_going.fill(0.0)
	up = 0.0
	up_goal = 0.0
	_up_going = 0.0
	turn = Vector3.ZERO
	turn_goal = Vector3.ZERO
	_turn_going = Vector3.ZERO
	head = Vector3.ZERO
	head_goal = Vector3.ZERO
	_head_going = Vector3.ZERO
	eyes = 0.0
	eyes_goal = 0.0
	laugh = false
	for side: float in [-1.0, 1.0]:
		_hand[side] = 0.0
		_foot[side] = 0.0
		_hand_held[side] = false
		_foot_held[side] = false


## Sets where several joints should go. null leaves one as it is.
func want(angles: Array) -> void:
	for i in 12:
		if angles[i] != null:
			goal[i] = float(angles[i])


## How far she leans now (+: back).
func lean() -> float:
	return _now[LEAN]


## A bump from below, in metres per second: her body jolts and settles again.
func jolt(speed: float) -> void:
	_up_going += speed


func grip(side: float, place: Vector3) -> void:
	_hand_at[side] = place
	_hand_held[side] = true


func step_on(side: float, place: Vector3) -> void:
	_foot_at[side] = place
	_foot_held[side] = true


## `hold`: how quickly hands and feet take hold and let go (1 / seconds).
func step(delta: float, hold := 9.0) -> void:
	for i in 12:
		var w: float = quick[i]
		_going[i] += ((goal[i] - _now[i]) * w * w - 2.0 * float(calm[i]) * w * _going[i]) * delta
		_now[i] += _going[i] * delta
	_up_going += ((up_goal - up) * up_quick * up_quick - 1.5 * up_quick * _up_going) * delta
	up += _up_going * delta
	_turn_going += ((turn_goal - turn) * turn_quick * turn_quick - 1.7 * turn_quick * _turn_going) * delta
	turn += _turn_going * delta
	_head_going += ((head_goal - head) * 130.0 - _head_going * 16.0) * delta
	head += _head_going * delta
	eyes = move_toward(eyes, eyes_goal, delta * 7.0)
	for side: float in [-1.0, 1.0]:
		_hand[side] = move_toward(_hand[side], 1.0 if _hand_held[side] else 0.0, delta * hold)
		_foot[side] = move_toward(_foot[side], 1.0 if _foot_held[side] else 0.0, delta * hold)
		_hand_held[side] = false
		_foot_held[side] = false
	_solve()


var _made: Array = STAND.duplicate()


## Bends the limbs that hold on to something.
func _solve() -> void:
	_made = _now.duplicate()
	var body := Transform3D(Basis(Vector3.RIGHT, _now[LEAN]), Vector3(0.0, up, 0.0)).affine_inverse()
	for side: float in [-1.0, 1.0]:
		var k := 0 if side < 0.0 else 1
		if _hand[side] > 0.0:
			var part := smoothstep(0.0, 1.0, _hand[side])
			var bent := arm_to(body * (_hand_at[side] as Vector3) - SHOULDER * Vector3(side, 1.0, 1.0), side)
			_made[ARM_L + k] = lerpf(_now[ARM_L + k], bent.x, part)
			_made[OUT_L + k] = lerpf(_now[OUT_L + k], bent.y, part)
			_made[ELBOW_L + k] = lerpf(_now[ELBOW_L + k], bent.z, part)
			# The spring comes along, so that it goes on from here when she lets go.
			for pair: Array in [[ARM_L + k, bent.x], [OUT_L + k, bent.y], [ELBOW_L + k, bent.z]]:
				_now[pair[0]] = lerpf(_now[pair[0]], pair[1], part * 0.3)
		if _foot[side] > 0.0:
			var part := smoothstep(0.0, 1.0, _foot[side])
			var bent := leg_to(body * ((_foot_at[side] as Vector3) + Vector3(0.0, SOLE, 0.0)) - HIP * Vector3(side, 1.0, 1.0))
			_made[THIGH_L + k] = lerpf(_now[THIGH_L + k], bent.x, part)
			_made[KNEE_L + k] = lerpf(_now[KNEE_L + k], bent.y, part)
			for pair: Array in [[THIGH_L + k, bent.x], [KNEE_L + k, bent.y]]:
				_now[pair[0]] = lerpf(_now[pair[0]], pair[1], part * 0.3)


## For girl.pose_as().
func pose(_seconds: float, _girl: Node3D) -> Dictionary:
	return {"pose": _made, "turn": turn, "up": up, "head": head, "eyes": eyes, "laugh": laugh}


## How an arm bends so that the middle of the hand comes to `to`, measured from its
## shoulder: [forward, out to the side, elbow].
static func arm_to(to: Vector3, side: float) -> Vector3:
	var far := clampf(to.length(), 0.07, UPPER + FORE - 0.002)
	to = to.normalized() * far
	var elbow := acos(clampf((far * far - UPPER * UPPER - FORE * FORE) / (2.0 * UPPER * FORE), -1.0, 1.0))
	var reach := UPPER + FORE * cos(elbow)
	var out := asin(clampf(to.x / maxf(reach, 0.01), -1.0, 1.0))
	var ahead := atan2(to.z, to.y) - atan2(-FORE * sin(elbow), -reach * cos(out))
	return Vector3(wrapf(ahead, -PI * 0.55, PI * 1.45), out * side, elbow)


## How a leg bends so that its ankle comes to `to`, measured from the hip: [forward, knee].
static func leg_to(to: Vector3) -> Vector2:
	to.x = 0.0
	var far := clampf(to.length(), 0.075, THIGH + SHIN - 0.002)
	var knee := acos(clampf((far * far - THIGH * THIGH - SHIN * SHIN) / (2.0 * THIGH * SHIN), -1.0, 1.0))
	var ahead := atan2(to.z, to.y) - atan2(SHIN * sin(knee), -THIGH - SHIN * cos(knee))
	return Vector2(wrapf(ahead, -PI, PI), knee)
