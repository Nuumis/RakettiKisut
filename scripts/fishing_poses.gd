extends RefCounted
## How she holds the rod, throws, waits, pulls, and shows her fish. fishing.gd says what
## she does with go("wait"), and calls live() every frame; everything moves on springs, so
## that one thing flows into the next.
##
## Her body follows a function given to girl.pose_as(). Her arms are bent here, after the
## girl's own frame: both hands on the rod (the left one turns the reel), or round the fish.
## The other player of a game for two does not see these; there she holds the rod out as usual.

const Tackle := preload("res://scripts/fishing_tackle.gd")

enum { THIGH_L, THIGH_R, KNEE_L, KNEE_R, ARM_L, ARM_R, OUT_L, OUT_R, ELBOW_L, ELBOW_R, SPREAD, LEAN }

## What she does: how high the rod points (degrees above level), where her right hand holds
## it (on her body: x right, y up from her feet, z back), how her body leans (+ is back, in
## radians), how deep she bends her knees (0 to 1), how far her left hand is on the reel
## (0: on the handle of the rod), and how quickly she goes there.
const HOLDS := {
	"wind": {"rod": 128.0, "hand": Vector3(0.125, 0.63, 0.0), "lean": 0.17, "knees": 0.25, "reel": 0.0, "quick": 13.0},
	"throw": {"rod": 6.0, "hand": Vector3(0.035, 0.55, -0.17), "lean": -0.24, "knees": 0.35, "reel": 0.0, "quick": 30.0},
	"wait": {"rod": 37.0, "hand": Vector3(0.03, 0.455, -0.115), "lean": 0.0, "knees": 0.06, "reel": 1.0, "quick": 9.0},
	"look": {"rod": 33.0, "hand": Vector3(0.03, 0.455, -0.125), "lean": -0.1, "knees": 0.2, "reel": 1.0, "quick": 8.0},
	"twitch": {"rod": 58.0, "hand": Vector3(0.04, 0.49, -0.1), "lean": 0.05, "knees": 0.1, "reel": 1.0, "quick": 24.0},
	"bite": {"rod": 22.0, "hand": Vector3(0.02, 0.47, -0.15), "lean": -0.12, "knees": 0.45, "reel": 1.0, "quick": 26.0},
	"strike": {"rod": 100.0, "hand": Vector3(0.05, 0.57, -0.09), "lean": 0.3, "knees": 0.55, "reel": 1.0, "quick": 26.0},
	"fight": {"rod": 60.0, "hand": Vector3(0.02, 0.45, -0.1), "lean": 0.2, "knees": 0.45, "reel": 1.0, "quick": 10.0},
	"pull": {"rod": 40.0, "hand": Vector3(0.02, 0.475, -0.155), "lean": 0.06, "knees": 0.75, "reel": 1.0, "quick": 17.0},
	"heave": {"rod": 88.0, "hand": Vector3(0.04, 0.53, -0.09), "lean": 0.34, "knees": 0.6, "reel": 1.0, "quick": 24.0},
	"land": {"rod": 112.0, "hand": Vector3(0.09, 0.6, -0.06), "lean": 0.24, "knees": 0.2, "reel": 0.0, "quick": 18.0},
}

## How she shows a fish, by its size: the middle of the fish on her body, how it is tipped
## (degrees, its nose up), how she stands.
const SHOWS := {
	"small": {"at": Vector3(0.245, 0.72, -0.17), "lean": 0.05, "knees": 0.0},
	"middle": {"at": Vector3(0.0, 0.5, -0.21), "tip": 9.0, "lean": 0.12, "knees": 0.12},
	"big": {"at": Vector3(0.0, 0.44, -0.2), "tip": 20.0, "lean": 0.24, "knees": 0.5},
	# As long as she is, or longer: it stands beside her with her arm round it (`at`: where her hand is).
	"giant": {"at": Vector3(0.17, 0.5, -0.05), "lean": 0.0, "knees": 0.3},
	# A thing from the bottom, held up in both hands, its front to the one who looks.
	"thing": {"at": Vector3(0.0, 0.53, -0.24), "lean": 0.1, "knees": 0.1},
}

var girl: Node3D
var tackle: Tackle
## Riding in a boat: her legs stay as they are.
var seated := false
## What she looks at, in the world (Vector3.ZERO: nothing).
var look_at := Vector3.ZERO
## How hard the line pulls the tip of the rod (0 to about 1.9), and from where.
var pull := 0.0
var pull_from := Vector3.ZERO
## A tremble of her whole body, 0 to 1.
var shiver := 0.0
var laughing := false
## How far a thing is turned aside while she holds it, in radians.
var turn := 0.0

var _what := ""
var _show := ""
var _rod := Spring.new(37.0)
var _aside := Spring.new(0.0)
var _hand := [Spring.new(0.03), Spring.new(0.455), Spring.new(-0.115)]
var _lean := Spring.new(0.0)
var _knees := Spring.new(0.0)
var _reel := 1.0
var _arms := 0.0
var _bend := [Spring.new(0.0), Spring.new(0.0)]
var _time := 0.0
var _pump := 0.0
var _up := Spring.new(0.0)
var _tug := Spring.new(0.0)
var _fish_long := 0.0
var _fish_high := 0.0
var _fish_wide := 0.0
var _since := 0.0


func begin() -> void:
	_show = ""
	_time = 0.0
	_arms = 0.0
	laughing = false
	look_at = Vector3.ZERO
	pull = 0.0
	shiver = 0.0
	_aside.to(0.0)
	girl.hold_rod(true)
	tackle.hold(girl.rod_hand())
	_rest_transform()
	girl.pose_as(_body, 0.16)


## Back to her usual self.
func end(seconds := 0.25) -> void:
	_what = ""
	_show = ""
	_rest_transform()
	girl.set_rod_tip(Vector3(0.0, 1.075, 0.0))
	tackle.bend(Vector2.ZERO)
	girl.hold_rod(false)
	girl.pose_as(Callable(), seconds)


## (The other girl of a game for two, and the pictures, have the rod out in front.)
func _rest_transform() -> void:
	girl.rod_hand().transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(-125.0), 0.0, 0.0)), Vector3(0.0, -0.135, 0.0))


## What she does now; see HOLDS.
func go(what: String) -> void:
	_what = what
	_since = 0.0


func doing() -> String:
	return _what


## She turns the rod aside by so many degrees (+ to her right).
func lean_rod(degrees: float) -> void:
	_aside.goal = degrees


## One pump of the rod while she reels.
func pump(by: float) -> void:
	_pump += by


## A giant flaps in her arm, and she has to take a step to stay on her feet.
func tug(much := 1.0) -> void:
	_tug.speed += 3.4 * much * (1.0 if _tug.speed <= 0.0 else -1.0)


## She lets go of the rod and holds up a fish: "small", "middle", "big" or "giant".
func show(how: String, long: float, high: float, wide: float) -> void:
	_show = how
	_since = 0.0
	_fish_long = long
	_fish_high = high
	_fish_wide = wide
	_up.to(0.0)
	_tug.to(0.0)
	girl.hold_rod(false)
	_rest_transform()


## The fish has landed in her arms: she gives way a little, and springs up again.
func bump() -> void:
	_up.speed = -1.5
	_knees.speed += 5.0


static func way_to_show(long: float) -> String:
	return "small" if long < 0.27 else ("middle" if long < 0.56 else ("big" if long < 1.08 else "giant"))


## Where the fish is while she shows it, in the world.
func fish_place(wag := 0.0) -> Transform3D:
	var how: Dictionary = SHOWS[_show]
	var at: Vector3 = how["at"] + Vector3(0.0, _up.at, 0.0)
	var frame: Basis
	if _show == "small":
		# It hangs from her fingers, its nose up.
		frame = Basis(Vector3(0.0, 0.0, -1.0), Vector3(1.0, 0.0, 0.0), Vector3(0.0, -1.0, 0.0)).rotated(Vector3.FORWARD, 0.12 * wag)
		at -= Vector3(0.0, _fish_long * 0.5 - 0.03, 0.0)
	elif _show == "thing":
		frame = Basis(Vector3.UP, turn + 0.1 * wag)
		at.z -= maxf(0.0, _fish_long * 0.5 - 0.09)
		at.y -= maxf(0.0, _fish_high * 0.5 - 0.15)  # (kalat: a tall one does not hide her face)
	elif _show == "giant":
		# Its nose up, its tail on the ground, and it leans away from her.
		frame = Basis(Vector3(0.0, 0.0, -1.0), Vector3(1.0, 0.0, 0.0), Vector3(0.0, -1.0, 0.0)).rotated(Vector3.BACK, -0.13 - 0.03 * wag - 0.5 * _tug.at)
		at.x += _fish_high * 0.5
		at -= frame.z * (_fish_long * 0.5 - at.y - 0.02)
	else:
		frame = Basis(Vector3(0.0, 0.0, -1.0), Vector3.UP, Vector3(1.0, 0.0, 0.0)).rotated(Vector3.BACK, -deg_to_rad(float(how["tip"])) - 0.05 * wag)
		at.z -= maxf(0.0, _fish_wide * 0.5 - 0.05)
	var body: Node3D = girl.parts["body"]
	return body.global_transform.orthonormalized() * Transform3D(frame, at)


# ------------------------------------------------------------ every frame

## After the girl's own frame.
func live(delta: float) -> void:
	_time += delta
	_since += delta
	_pump = move_toward(_pump, 0.0, delta * 60.0)
	if _show != "":
		_up.goal = 0.0
		_up.go(delta, 15.0, 0.42)
		_tug.go(delta, 9.0, 0.22)
		_lean.goal = SHOWS[_show]["lean"]
		_knees.goal = SHOWS[_show]["knees"]
		_lean.go(delta, 11.0, 0.55)
		_knees.go(delta, 11.0, 0.7)
		_arms = move_toward(_arms, 1.0, delta * 9.0)
		_hold_fish()
		return
	if _what == "":
		return
	var hold: Dictionary = HOLDS[_what]
	var quick: float = hold["quick"]
	_rod.goal = float(hold["rod"]) + _pump
	_lean.goal = hold["lean"]
	_knees.goal = hold["knees"]
	if _what in ["wait", "look"]:
		# She breathes, and shifts from one foot to the other.
		_rod.goal += sin(_time * 1.7) * 1.4 + sin(_time * 0.6) * 1.2
	_rod.go(delta, quick, 0.62)
	_aside.go(delta, 9.0, 0.75)
	_lean.go(delta, quick * 0.75, 0.68)
	_knees.go(delta, quick * 0.75, 0.75)
	var hand: Vector3 = hold["hand"]
	for k in 3:
		(_hand[k] as Spring).goal = hand[k]
		(_hand[k] as Spring).go(delta, quick, 0.7)
	_reel = move_toward(_reel, hold["reel"], delta * 6.0)
	_arms = move_toward(_arms, 1.0, delta * 9.0)
	_hold_rod(delta)


## The girl asks this every frame: how her body stands.
func _body(_t: float, _her: Node3D) -> Dictionary:
	var knees := clampf(_knees.at, -0.1, 1.0)
	var sway := sin(_time * 1.1) * 0.02
	var shake := Vector2(sin(_time * 47.0), cos(_time * 41.0)) * 0.03 * shiver
	var lean := _lean.at + shake.x
	# One foot is ahead of the other, and both stay where they are when she bends her knees.
	var pose: Array = [0.2 + knees * 0.62, -0.13 + knees * 0.62, 0.12 + knees * 1.0, 0.1 + knees * 1.05, null, null, null, null, null, null, 0.16 + knees * 0.12, lean + sway * 0.4]
	var made := {"pose": pose, "turn": Vector3(0.0, 0.0, shake.y), "up": -0.012 - 0.055 * knees, "laugh": laughing, "head": _look(lean)}
	if seated:
		for k in [THIGH_L, THIGH_R, KNEE_L, KNEE_R, SPREAD]:
			pose[k] = null
		made.erase("up")
	elif _show == "giant":
		# Her feet wide apart, she leans against its weight, and steps from one foot to the other.
		var step := _tug.at * 1.6
		pose[THIGH_L] = 0.06 + knees * 0.62 + maxf(0.0, step)
		pose[THIGH_R] = 0.06 + knees * 0.62 + maxf(0.0, -step)
		pose[KNEE_L] = 0.12 + knees + maxf(0.0, step) * 1.6
		pose[KNEE_R] = 0.12 + knees + maxf(0.0, -step) * 1.6
		pose[SPREAD] = 0.27
		made["turn"] = Vector3(0.0, 0.0, 0.1 + 0.42 * _tug.at)
		made["up"] = -0.02 - 0.055 * knees + absf(_tug.at) * 0.08
	elif _show != "":
		pose[THIGH_L] = 0.06 + knees * 0.62
		pose[THIGH_R] = 0.06 + knees * 0.62
		made["up"] = -0.004 - 0.055 * knees + maxf(0.0, _up.at) * 0.4
	return made


func _look(lean: float) -> Vector3:
	if look_at == Vector3.ZERO:
		return Vector3(-lean * 0.3, 0.0, 0.0)
	var head: Node3D = girl.parts["head"]
	var body: Node3D = girl.parts["body"]
	var way: Vector3 = body.global_basis.orthonormalized().inverse() * (look_at - head.global_position)
	var flat := Vector2(way.x, way.z).length()
	return Vector3(clampf(atan2(way.y, flat) - lean * 0.3, -0.55, 0.6), clampf(-atan2(way.x, -way.z), -0.8, 0.8), 0.0)


## Both hands on the rod, which points where the springs say, bent by the fish.
func _hold_rod(delta: float) -> void:
	var body: Node3D = girl.parts["body"]
	var frame := body.global_transform.orthonormalized()
	var hand := Vector3((_hand[0] as Spring).at, (_hand[1] as Spring).at, (_hand[2] as Spring).at)
	# The rod points up from level by _rod, wherever her body leans.
	var up := frame.basis.inverse() * girl.global_position.normalized()
	var ahead := (Vector3.FORWARD - up * Vector3.FORWARD.dot(up)).normalized().rotated(up, -deg_to_rad(_aside.at))
	var high := deg_to_rad(_rod.at)
	var along := (ahead * cos(high) + up * sin(high)).normalized()
	var right := (Vector3.RIGHT - along * Vector3.RIGHT.dot(along)).normalized()
	var held := Basis(right, along, right.cross(along))
	_reach("r", hand, Vector3(0.75, -1.0, 0.35), _arms)
	var fore_r: Node3D = girl.parts["fore_r"]
	var at := frame.affine_inverse() * (fore_r.global_transform * Vector3(0.0, -0.13, 0.0))
	var rod: Node3D = girl.rod_hand()
	var place := Transform3D(held, at)
	rod.global_transform = frame * place
	# The left one turns the reel, or helps to hold the handle.
	var other := place * tackle.handle().lerp(Vector3(-0.005, -0.12, 0.0), 1.0 - _reel)
	_reach("l", other, Vector3(-0.9, -1.0, 0.1), _arms)
	_bend_rod(delta, rod)


func _bend_rod(delta: float, rod: Node3D) -> void:
	var goal := Vector2.ZERO
	if pull > 0.0 and pull_from != Vector3.ZERO:
		var way: Vector3 = rod.global_basis.orthonormalized().inverse() * (pull_from - girl.rod_tip()).normalized()
		# Pulled along itself a rod does not bend, pulled across it does.
		goal = Vector2(way.x, way.z) * pull
		if way.y < -0.2:
			goal = goal.normalized() * pull
	# It lags behind when she swings it.
	goal.y -= clampf(_rod.speed * 0.0021, -0.9, 0.9)
	(_bend[0] as Spring).goal = goal.x
	(_bend[1] as Spring).goal = goal.y
	for k in 2:
		(_bend[k] as Spring).go(delta, 24.0, 0.3)
	tackle.bend(Vector2((_bend[0] as Spring).at, (_bend[1] as Spring).at))
	girl.set_rod_tip(tackle.tip())


## A tug at the tip: the rod nods and trembles.
func nod(much: float) -> void:
	(_bend[1] as Spring).speed -= much * 24.0
	_rod.speed -= much * 60.0


## Both arms round the fish, or one hand up with it.
func _hold_fish() -> void:
	var body: Node3D = girl.parts["body"]
	var frame := body.global_transform.orthonormalized().affine_inverse()
	var fish := frame * fish_place()
	if _show == "small":
		_reach("r", SHOWS["small"]["at"] + Vector3(0.0, _up.at + 0.025, 0.0), Vector3(0.9, -0.6, 0.2), _arms)
		_reach("l", Vector3(-0.17, 0.4, -0.02), Vector3(-1.0, -0.2, 0.4), _arms)
		return
	if _show == "thing":
		for side: float in [-1.0, 1.0]:
			var to := Vector3(clampf(_fish_wide * 0.42, 0.07, 0.15) * side, fish.origin.y - _fish_high * 0.3, maxf(fish.origin.z + 0.03, -0.215))
			_reach("r" if side > 0.0 else "l", to, Vector3(0.9 * side, -0.8, 0.2), _arms)
		return
	if _show == "giant":
		# One arm round it, the other one up in the air.
		var round_ := fish * Vector3(_fish_wide * 0.5 + 0.02, -_fish_high * 0.16, _fish_long * 0.5 - 0.52)
		_reach("r", round_, Vector3(0.7, -0.9, -0.1), _arms)
		_reach("l", Vector3(-0.235, 0.735 + 0.02 * sin(_time * 9.0), -0.05 - 0.03 * sin(_time * 9.0)), Vector3(-1.0, -0.5, 0.2), _arms)
		return
	var out := clampf(_fish_long * 0.22, 0.07, 0.15)
	var under := _fish_high * (0.34 if _show == "middle" else 0.2)
	for side: float in [-1.0, 1.0]:
		var to := fish * Vector3(0.0, -under, side * out)
		to.z = maxf(to.z, -0.215)
		_reach("r" if side > 0.0 else "l", to, Vector3(0.9 * side, -0.8, 0.2), _arms)


## Bends an arm so that the middle of that hand comes to `to` (on her body), the elbow out
## toward `elbow`: as in girl.gd.
func _reach(which: String, to: Vector3, elbow: Vector3, part: float) -> void:
	const UPPER := 0.115
	const LOWER := 0.126
	var arm: Node3D = girl.parts["arm_" + which]
	var fore: Node3D = girl.parts["fore_" + which]
	var way: Vector3 = to - arm.position
	var far := clampf(way.length(), 0.06, UPPER + LOWER - 0.002)
	var u := way.normalized()
	var bend := PI - acos(clampf((UPPER * UPPER + LOWER * LOWER - far * far) / (2.0 * UPPER * LOWER), -1.0, 1.0))
	var hand := Vector3(0.0, -UPPER - LOWER * cos(bend), -LOWER * sin(bend)).normalized()
	var out := (elbow - u * elbow.dot(u)).normalized()
	var turned := Basis(out.cross(u), u, -out) * Basis(Vector3.RIGHT, hand, Vector3.RIGHT.cross(hand)).inverse()
	arm.quaternion = arm.quaternion.slerp(turned.get_rotation_quaternion(), part)
	fore.rotation.x = lerpf(fore.rotation.x, bend, part)


## Something that follows its goal, goes a little too far and settles.
class Spring:
	var at := 0.0
	var speed := 0.0
	var goal := 0.0

	func _init(start := 0.0) -> void:
		at = start
		goal = start

	func to(value: float) -> void:
		at = value
		goal = value
		speed = 0.0

	## `quick`: how fast (radians per second); `damp`: 1 does not swing at all, 0.3 a lot.
	func go(delta: float, quick: float, damp: float) -> void:
		var steps := ceili(delta * quick / 0.4)
		var step := delta / maxi(steps, 1)
		for k in maxi(steps, 1):
			speed += ((goal - at) * quick * quick - speed * 2.0 * damp * quick) * step
			at += speed * step
