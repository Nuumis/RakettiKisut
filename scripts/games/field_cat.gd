extends "res://scripts/games/play_cat.gd"
## A cat of the games that runs about on a level field. Its owner tells it every step where
## to go (come(), stay(), face()) and then puts it there (settle()).
##
## `ground` is anything with dir(Vector2) and spot(Vector2, lift): field.gd for one. Places
## are metres on it: x east, y south.

const TURN := 11.0

var ground
var at := Vector2.ZERO
## The way it looks (length 1).
var way := Vector2(0.0, 1.0)
## Its speed, metres per second.
var going := Vector2.ZERO
var size := 1.0
## Where it is in the air, against where it would stand: for leaps and dives.
var air := Transform3D.IDENTITY
## What it cannot walk through: rectangles on the field.
var walls: Array[Rect2] = []

var _turned := 0.0
var _slow_feet := 0.0


## Runs toward `goal`, round what is in the way. True when it is there.
func come(goal: Vector2, speed: float, delta: float, near := 0.08) -> bool:
	var to := goal - at
	if to.length() <= near:
		stay(delta)
		return true
	sitting = false
	if playing != "" and not is_busy():
		play("", 0.18)
	var step := _round_walls(goal) - at
	# It gets up before it goes.
	var quick := speed * smoothstep(0.45, 0.95, how_upright()) * (1.0 - 0.75 * _up_part)
	var want := step.normalized() * minf(quick, maxf(0.35, to.length() * 5.5))
	going = going.move_toward(want, delta * 17.0)
	at += going * delta
	if going.length() > 0.2:
		_turn_toward(going, delta, 1.0)
	return false


## Slows down and stands.
func stay(delta: float) -> void:
	going = going.move_toward(Vector2.ZERO, delta * 19.0)
	at += going * delta


## Turns toward a place on the field. True when it looks there.
func face(point: Vector2, delta: float, how_quick := 1.0) -> bool:
	var to := point - at
	if to.length() < 0.05:
		return true
	return _turn_toward(to, delta, how_quick)


func _turn_toward(to: Vector2, delta: float, how_quick: float) -> bool:
	var angle := way.angle_to(to)
	var step := clampf(angle * (1.0 - exp(-TURN * how_quick * delta)), -13.0 * delta, 13.0 * delta)
	way = way.rotated(step).normalized()
	_turned = step / maxf(delta, 0.0001)
	return absf(angle) < 0.16


## Puts it where it is now. (Every step, after it has been told what to do.)
func settle(delta: float) -> void:
	var up: Vector3 = ground.dir(at)
	var look: Vector3 = ground.dir(at + way)
	var out := up.normalized()
	var ahead := (look - out * look.dot(out)).normalized()
	var base := Transform3D(Basis(ahead.cross(out), out, -ahead) * size, ground.spot(at))
	transform = base * air
	pace = going.length()
	spin = _turned
	_turned = move_toward(_turned, 0.0, delta * 40.0)


## Rests until it has something to do: it sits down after a moment.
func linger(delta: float, look_at := Vector2.INF, seconds := 1.6) -> void:
	stay(delta)
	if look_at != Vector2.INF and not sitting:
		face(look_at, delta, 0.6)
	_slow_feet = _slow_feet + delta if going.length() < 0.05 and playing == "" else 0.0
	if _slow_feet > seconds:
		sitting = true


## Where to go first when a wall is in the way.
func _round_walls(goal: Vector2) -> Vector2:
	for wall: Rect2 in walls:
		if wall.has_point(at) or not _cuts(wall, at, goal):
			continue
		var best := goal
		var shortest := INF
		var wide := wall.grow(0.28)
		for corner: Vector2 in [wide.position, Vector2(wide.end.x, wide.position.y), wide.end, Vector2(wide.position.x, wide.end.y)]:
			if _cuts(wall, at, corner):
				continue
			var long := at.distance_to(corner) + corner.distance_to(goal) + (3.0 if _cuts(wall, corner, goal) else 0.0)
			if long < shortest and at.distance_to(corner) > 0.12:
				shortest = long
				best = corner
		return best
	return goal


static func _cuts(wall: Rect2, a: Vector2, b: Vector2) -> bool:
	if wall.has_point(b) and not wall.has_point(a):
		return false
	var c := [wall.position, Vector2(wall.end.x, wall.position.y), wall.end, Vector2(wall.position.x, wall.end.y)]
	for i in 4:
		if Geometry2D.segment_intersects_segment(a, b, c[i], c[(i + 1) % 4]) != null:
			return true
	return false
