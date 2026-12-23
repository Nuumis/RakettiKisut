extends Node3D
## The kitten that cannot get enough of the slide. It waits its turn at the foot of the ladder, hops up
## from rung to rung, trots across the platform, looks over the edge, whizzes down, shakes itself and
## runs back round to the ladder. It never goes up while the child is on the ladder or on the slide, and
## when she has just come down it wants to go too, at once.
##
## Lives on the tower (tower.gd); all places are in the tower's own metres.

const WalkingCat := preload("res://scripts/walking_cat.gd")
const CatWay := preload("res://scripts/cat_way.gd")
const Cast := preload("res://scripts/cat_cast.gd")
const Planet := preload("res://scripts/planet.gd")

enum {WAIT, UP, OVER, LOOK, SLIDE, FLY, GLAD, BACK}

const COAT := {"build": "kitten", "fur": Color("8f97ad"), "belly": Color("fbf6ea"), "socks": Color("fbf6ea"), "sock_height": 0.45, "blaze": 0.8, "tail_tip": Color("fbf6ea"), "eyes": []}
const FAR := 42.0             # further from her than this it stays as it is
const HOP := 0.40
const HOPS := [3.4, 6.8, 10.2]  # the rungs it lands on

var tower
var world
var cat: Node3D

var _phase := WAIT
var _since := 0.0
var _wait := 2.0
var _hop := 0
var _s := 0.0
var _speed := 0.0
var _aside := 0.0
var _aside_going := 0.0
var _way: CatWay
var _go := Vector3.ZERO
var _her_turn := false


func _ready() -> void:
	cat = WalkingCat.new()
	var look := COAT.duplicate()
	for part: String in ["fur", "belly", "socks", "tail_tip"]:
		var lit: Color = look[part]
		look[part] = [lit, lit.darkened(0.24).lerp(Color("6a5a86"), 0.18)]
	look.erase("eyes")
	Cast.dress(cat, look)
	add_child(cat)
	cat.transform = _waiting()
	cat.sitting = true
	cat.rest = "sit"


## Beside the foot of the ladder, looking up it.
func _waiting() -> Transform3D:
	var out: Vector3 = tower.way(tower.LADDER)
	var side := out.cross(Vector3.UP)
	var at: Vector3 = tower.ladder.foot() + out * 0.42 + side * 0.62
	at.y = _floor(at)
	return Transform3D(Basis.looking_at((tower.ladder.foot() - at) * Vector3(1.0, 0.0, 1.0) - out * 0.3, Vector3.UP), at)


func _floor(at: Vector3) -> float:
	var there: Vector3 = tower.to_global(Vector3(at.x, 0.0, at.z))
	return tower.to_local(world.planet.ground_point(there.normalized())).y


func _next(phase: int) -> void:
	_phase = phase
	_since = 0.0


## Is she on her way up, up there, or on her way down?
func _she_is_at_it() -> bool:
	return tower.ladder.busy or tower.slide.busy or tower.pole.busy or tower.is_up(world.player.global_position)


func _process(delta: float) -> void:
	var her: Vector3 = world.player.global_position
	var away := her.distance_to(tower.global_position)
	if away > FAR:
		return
	_since += delta
	var hers := _she_is_at_it()
	match _phase:
		WAIT:
			cat.pace = 0.0
			cat.watching = hers or away < 7.0
			cat.watch_point = her + Planet.up(her) * 0.7
			if _her_turn and not hers:
				_wait = minf(_wait, _since + 0.5)  # Now me!
			_her_turn = hers
			if _since > _wait and not hers and her.distance_to(tower.to_global(tower.ladder.foot())) > 1.3:
				cat.sitting = false
				if cat.how_upright() > 0.9:
					_hop = 0
					_next(UP)
		UP: _climb()
		OVER: _cross(delta)
		LOOK:
			cat.pace = 0.0
			cat.sitting = true
			cat.rest = "sit"
			var on: Transform3D = tower.slide.chute.seat(0.16)
			cat.transform = cat.transform.interpolate_with(on, 1.0 - exp(-delta * 12.0))
			if _since > (0.35 if hers else 1.5):
				_s = 0.16
				_speed = 0.5
				_aside = 0.0
				_aside_going = 0.0
				_next(SLIDE)
		SLIDE: _slide(delta)
		FLY:
			_go += Vector3(0.0, -9.0, 0.0) * delta
			cat.position += _go * delta
			cat.leaping = clampf(_since * 5.0, 0.0, 1.0)
			cat.sitting = false
			var flat := Vector3(_go.x, 0.0, _go.z).normalized()
			cat.basis = Basis(cat.basis.get_rotation_quaternion().slerp(Basis.looking_at(flat, Vector3.UP).get_rotation_quaternion(), 1.0 - exp(-delta * 10.0)))
			var floor_ := _floor(cat.position)
			if cat.position.y <= floor_ and _go.y < 0.0:
				cat.position.y = floor_
				cat.leaping = 0.0
				_next(GLAD)
				if away < 9.0:
					Sfx.play("step", -14.0, 1.5)
		GLAD:
			# A few steps to come to rest, and it sits down to look back up at the slide.
			var left := maxf(0.0, 1.0 - _since / 0.45)
			cat.pace = 1.6 * left
			cat.position += -cat.basis.z * cat.pace * delta
			cat.position.y = _floor(cat.position)
			if _since > 0.5 and _since < 1.6:
				cat.sitting = true
				cat.watching = away < 9.0
				cat.watch_point = her + Planet.up(her) * 0.7
			if _since > 2.1:
				cat.watching = false
				cat.sitting = false
				_way = CatWay.new(cat, tower.global_transform.orthonormalized() * _waiting(), 1.5)
				_next(BACK)
		BACK:
			if _way.step(delta):
				_way = null
				cat.sitting = true
				cat.rest = "sit"
				_wait = randf_range(2.5, 8.0)
				_next(WAIT)


## From rung to rung, as a kitten climbs a curtain.
func _climb() -> void:
	var out: Vector3 = tower.way(tower.LADDER)
	var points: Array[Vector3] = [_waiting().origin]
	for k: float in HOPS:
		points.append(tower.ladder.rung(k) + out * 0.10)
	points.append(tower.round_at(tower.LADDER, 0.92, tower.FLOOR))
	var rest := 0.16 if _hop > 0 else 0.0
	var t := _since - rest
	var k := clampf(t / HOP, 0.0, 1.0)
	var from := points[_hop]
	var to := points[_hop + 1]
	var last := _hop == points.size() - 2
	cat.position = from.lerp(to, smoothstep(0.0, 1.0, k)) + (out * 0.24 + Vector3(0.0, 0.10 if not last else 0.26, 0.0)) * sin(k * PI)
	cat.leaping = sin(k * PI)
	var steep := 1.05
	var was := steep if _hop > 0 else 0.0
	var tilt := lerpf(was, 0.0 if last else steep, smoothstep(0.1, 0.9, k))
	cat.basis = Basis.looking_at(-out, Vector3.UP) * Basis(Vector3.RIGHT, tilt)
	if k >= 1.0:
		cat.leaping = 0.0
		_since = 0.0
		_hop += 1
		if _hop >= points.size() - 1:
			_next(OVER)


## Round the platform to the mouth of the slide.
func _cross(delta: float) -> void:
	const TIME := 1.15
	var k := clampf(_since / TIME, 0.0, 1.0)
	var was: Vector3 = cat.position
	cat.position = tower.round_at(lerpf(tower.LADDER, tower.SLIDE, k), lerpf(0.92, 0.86, k), tower.FLOOR)
	var way: Vector3 = cat.position - was
	cat.pace = way.length() / maxf(delta, 0.001)
	var facing := way if k < 0.8 else Vector3(tower.way(tower.SLIDE))
	if facing.length() > 0.001:
		cat.basis = Basis(cat.basis.get_rotation_quaternion().slerp(Basis.looking_at(facing, Vector3.UP).get_rotation_quaternion(), 1.0 - exp(-delta * 9.0)))
	if k >= 1.0:
		_next(LOOK)


func _slide(delta: float) -> void:
	var chute = tower.slide.chute
	_speed += (-chute.way(_s).y * 8.6 - 0.16 * _speed * _speed - 0.5) * delta
	_speed = maxf(_speed, 1.1)
	_s += _speed * delta
	# It is carried up the side in the bends, as she is.
	var pull := clampf(-chute.bend(_s) * _speed * _speed * 0.020, -0.2, 0.2)
	_aside_going += ((pull - _aside) * 60.0 - _aside_going * 9.0) * delta
	_aside += _aside_going * delta
	if _s >= chute.length - 0.05:
		_go = chute.way(chute.length) * _speed + Vector3(0.0, 1.5, 0.0)
		cat.sitting = false
		_next(FLY)
		return
	var on: Transform3D = chute.seat(_s, _aside)
	cat.transform = on * Transform3D(Basis(Vector3.BACK, _aside * 1.4) * Basis(Vector3.UP, _aside * -1.2), Vector3.ZERO)
	cat.sitting = true
