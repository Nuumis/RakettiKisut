extends Node3D
## Flying through space with the jetpack, once the sky stone is in it (sky_quest.gd): from any planet to every other one,
## without the rocket.
##
## Low down the jetpack works as it always has (jetpack.gd): ✕ lifts her. When she comes higher than BEGINS this takes over,
## and it works like the rocket (rocket.gd): the stick flies her the way she looks, ✕ up, and ○ is faster. Near a planet she
## slows down and turns her feet toward it by herself, and below ENDS she floats down on the jetpack as usual.
##
## Nothing can go wrong: whoever lets go of everything drifts down to the nearest planet.
##
## player.gd makes this, asks begins() at the end of each step, and calls fly() instead of walking while `on`.

const Planet := preload("res://scripts/planet.gd")
const MagicDust := preload("res://scripts/magic_dust.gd")

const BEGINS := 16.0
const ENDS := 13.0
## In the clearing between two planets, so many metres from its middle, it does not begin: there she jumps over.
const ASIDE := 13.0
## Top speeds near the ground and out in space, and how much faster ○ is. A trip takes about half a minute.
const SLOW := 11.0
const FAST := 25.0
const TURBO := 1.6
const PUSH := 26.0
## She never comes toward the ground faster than this many metres per second for each metre that is left.
const BRAKING := 0.8
## Hands off: after this many seconds she drifts down, this fast at least and at most.
const IDLE := 0.7
const DRIFT_LEAST := 4.0
const DRIFT_MOST := 14.0
## Further from every planet than this she turns back by herself.
const EDGE := 280.0
## Where the jetpack does nothing (or may not be used yet) she is taken down to open ground from this height on.
const GUIDED := 45.0
const HOVER := 12.0
const NEAR_GROUND := 40.0
const FAR_GROUND := 80.0

## Set by player.gd.
var player
var on := false
## True from the end of a flight until she stands or swims.
var landing := false

var _up := Vector3.UP     # which way her head points, on its way to where it should
var _idle := 0.0
var _spot := Vector3.ZERO
var _look_again := 0.0
var _hiss := 0.0
var _trail: MagicDust


func _space() -> Node3D:
	return player.get_parent()


## Should she go on flying like this? Asked at the end of every step on foot; if so, it has begun.
func begins() -> bool:
	var pack = player.jetpack
	if on or not pack.endless() or not pack.worn() or not pack.burning or player.riding:
		return false
	if pack.height < _begins_at() or not player.velocity.dot(Planet.up(player.global_position)) > 0.0:
		return false
	on = true
	landing = false
	_idle = 0.0
	_spot = Vector3.ZERO
	_look_again = 0.0
	_up = Planet.up(player.global_position)
	if player.fishing.is_active():
		player.fishing.stop()
	player.swimming = false
	player.girl.swim(false)
	player.girl.position = Vector3.ZERO
	var rig = player.rig
	rig.set_aim(0.0)
	player.aiming.clear()
	player.hook.clear()
	rig.take_off(RID(), player.global_position + _up * 0.95)
	rig.near_flight = rig.distance + 1.6
	return true


## Between two planets that hang close together there is no room to rise high, except in the very middle, where she just
## falls over to the other one: there it begins lower down.
func _begins_at() -> float:
	var land = _space().here
	if land.neighbour == null:
		return BEGINS
	var axis: Vector3 = land.neighbour.position.normalized()
	var along := Planet.up(player.global_position).dot(axis)
	if along < 0.3 or along > cos(ASIDE / land.planet.ground_radius):
		return BEGINS
	var room: float = land.neighbour.position.length() * 0.5 / along - land.planet.ground_radius
	return clampf(room - 2.5, 3.0, BEGINS)


## Rising between the two she goes out from between them, not into the other one.
func _out_between(speed: Vector3) -> Vector3:
	var land = _space().here
	if land.neighbour == null:
		return speed
	var at: Vector3 = player.global_position
	var axis: Vector3 = land.neighbour.position.normalized()
	var toward := speed.dot(axis)
	var near := smoothstep(24.0, 8.0, absf(land.neighbour.position.length() * 0.5 - at.dot(axis)))
	var out := at.slide(axis)
	if toward <= 0.0 or near <= 0.0 or out.length() > 70.0 or out.length() < 1.0:
		return speed
	return speed + (out.normalized() - axis) * toward * near


func stop() -> void:
	if not on:
		return
	on = false
	landing = true
	player.jetpack.burning = false
	player.girl.gliding = false
	player.rig.near_flight = 0.0
	if _trail != null:
		_trail.fly(0.0, player.global_transform, 0.0)


## Everything has been moved by `by` (space.gd).
func shift(by: Vector3) -> void:
	if _trail != null:
		_trail.shift(by)


## Which way she is going, or looking.
func heading() -> Vector3:
	if on and player.velocity.length() > 4.0:
		return player.velocity.normalized()
	return -player.rig.camera.global_basis.z


func fly(delta: float) -> void:
	var space := _space()
	var land = space.here
	var up := Planet.up(player.global_position)
	var height: float = player.jetpack.above_ground()
	var blocked := Game.input_blocked()
	var wish: Vector3 = space.rocket._wish(delta, blocked, up, height)
	var lifting := not blocked and Input.is_action_pressed("jump")
	_idle = _idle + delta if wish.length() < 0.1 else 0.0
	var top := lerpf(SLOW, FAST, smoothstep(BEGINS, FAR_GROUND, height))
	if not blocked and Input.is_action_pressed("run"):
		top *= TURBO
	var speed := wish * top
	if lifting:
		speed = _out_between(speed)
	if _idle > IDLE:
		speed = -up * clampf(height * 0.13, DRIFT_LEAST, DRIFT_MOST)
	if height > EDGE:
		speed = -up * FAST
	var guided: bool = land.takes_her_down() and height < GUIDED and not (lifting and height > HOVER + 3.0)
	if guided:
		speed = _go_down(delta, height)
	else:
		_spot = Vector3.ZERO  # (it is looked for anew on every planet)
		_look_again = 0.0
	player.velocity = player.velocity.move_toward(speed, PUSH * delta)
	if not guided:
		var inward: float = -player.velocity.dot(up)
		var allowed := 3.0 + maxf(0.0, height - ENDS) * BRAKING
		if inward > allowed:
			player.velocity += up * (inward - allowed)
	# Not into the ring of the ringed planet.
	var shove: Vector3 = land.push_out(player.global_position)
	if shove != Vector3.ZERO:
		player.global_position += shove.limit_length(maxf(player.velocity.length(), 6.0) * 2.0 * delta)
		var into: float = player.velocity.dot(-shove.normalized())
		if into > 0.0:
			player.velocity += shove.normalized() * into
		if shove.normalized().dot(up) > 0.5 and not land.has_method("ring_up"):
			# (She would hang over the top of it for ever: so off it, the way she faces.)
			player.velocity += player.facing.slide(up).normalized() * PUSH * 1.5 * delta
		elif shove.normalized().dot(up) > 0.5:
			var over: Vector3 = land.ring_up()
			player.velocity += over * (1.0 if player.global_position.dot(over) >= 0.0 else -1.0) * PUSH * 1.5 * delta
	player.up_direction = up
	player.move_and_slide()
	space.check_flyer()
	land = space.here
	up = Planet.up(player.global_position)
	height = player.jetpack.above_ground()
	_turn(delta, up, height)
	_show(delta, wish, lifting)
	Game.set_prompt("")
	if player.is_on_floor() or (height < ENDS and not guided and not lifting) or height < 0.6:
		_end(up)
		return
	var level := clampf(inverse_lerp(FAR_GROUND, NEAR_GROUND, height), 0.0, 1.0)
	var ball: float = land.planet.ground_radius
	var edge := acos(clampf(ball / (ball + maxf(height, 0.0)), 0.0, 1.0))
	player.rig.fly(delta, player.global_position + _up * 0.95, up, level, -maxf(deg_to_rad(16.0), edge - deg_to_rad(14.0)), _idle > IDLE and height < NEAR_GROUND, player.velocity.length() / FAST * 0.8)
	player.girl.visible = player.rig.reach() > 0.8


## Down to the nearest open ground, however she steers: first over it, then straight down.
func _go_down(delta: float, height: float) -> Vector3:
	var space := _space()
	var planet: Planet = space.here.planet
	_look_again -= delta
	if _spot == Vector3.ZERO and _look_again <= 0.0:
		_look_again = 0.4
		_spot = space.open_ground(space.here.nearest_land(planet.beneath(player.global_position)), 1.2, 60.0)
		if _spot == Vector3.ZERO:
			_spot = space.here.rocket_home()
	var up := Planet.up(player.global_position)
	var to: Vector3 = planet.ground_point(_spot) + planet.up_at(planet.ground_point(_spot)) * height - player.global_position
	to -= up * to.dot(up)
	var aside: float = planet.arc(planet.beneath(player.global_position), _spot)
	var across: Vector3 = to.normalized() * minf(aside * 1.5, SLOW) if to.length() > 0.001 else Vector3.ZERO
	var lowest := 0.0 if aside < 0.5 else HOVER
	return across - up * clampf((height - lowest) * BRAKING, -4.0 if lowest > 0.0 else 1.6, 9.0 if height > HOVER else 4.5)


## Feet toward the ground near a planet; out in space head first, the way she goes.
func _turn(delta: float, up: Vector3, height: float) -> void:
	var near := clampf(inverse_lerp(FAR_GROUND, NEAR_GROUND, height), 0.0, 1.0)
	var wanted: Vector3 = up if near > 0.0 else player.rig.global_basis.y.normalized()
	var angle := _up.angle_to(wanted)
	if angle > 0.0005:
		var axis := _up.cross(wanted)
		axis = axis.normalized() if axis.length() > 0.01 else player.facing
		_up = _up.rotated(axis, minf(angle, 1.9 * delta)).normalized()
	var along: Vector3 = player.velocity - _up * player.velocity.dot(_up)
	var ahead: Vector3 = player.facing - _up * player.facing.dot(_up)
	if ahead.length() < 0.05:
		ahead = -player.rig.global_basis.z - _up * (-player.rig.global_basis.z).dot(_up)
	if ahead.length() < 0.05:
		ahead = _up.cross(player.rig.global_basis.x)
	ahead = ahead.normalized()
	if along.length() > 1.5:
		var turn := ahead.signed_angle_to(along.normalized(), _up)
		ahead = ahead.rotated(_up, turn * (1.0 - exp(-6.0 * delta)))
	player.facing = ahead
	player.global_basis = Basis.looking_at(ahead, _up)
	var girl = player.girl
	girl.global_basis = player.global_basis
	girl.speed = 0.0
	girl.turning = 0.0
	girl.on_floor = false
	girl.skidding = false
	girl.on_wall = false
	girl.gliding = along.length() > 6.0 and height > BEGINS + 6.0


func _show(delta: float, wish: Vector3, lifting: bool) -> void:
	var space := _space()
	player.jetpack.height = 0.0
	player.jetpack.fuel = player.jetpack.tank()
	player.jetpack.burning = lifting or wish.length() > 0.1
	if _trail == null:
		_trail = MagicDust.new()
		add_child(_trail)
	var feet := Transform3D(player.global_basis.scaled(Vector3.ONE * 0.35), player.global_position)  # (the dust is made for a rocket)
	_trail.fly(delta, feet, smoothstep(0.25, 0.9, space.spaceness) * clampf(player.velocity.length() / FAST, 0.0, 1.0) * 0.6)


## Low enough: the jetpack carries her down the last metres as it always has.
func _end(up: Vector3) -> void:
	stop()
	player.facing = (player.facing - up * player.facing.dot(up)).normalized()
	player.global_basis = Basis.looking_at(player.facing, up)
	player.girl.global_basis = player.global_basis
	player.up_direction = up
	player._air_time = player.COYOTE_TIME
	player._thrown = true
	player._rest_in_air()
	player.rig.touch_down(up, RID(), true)
