extends Node
## Nöpö, Kaneli's foal. In the paddock it lives like the other animals (wildlife.gd: she can stroke it and feed it, and it
## plays by itself). But where its mother goes, it goes too: when she rides Kaneli, it gallops beside them, leaps over
## fences and for joy, and swims behind them through the lake; and it waits where its mother waits.

var world
var pony
## Tells in which paddock a place is, "" in none (farm.gd).
var paddock := Callable()
## Its place in wildlife.gd.
var beast

var _with_her := false
var _speed := 0.0
var _side := 1.0
var _joy := 3.0
var _leaps := 0.0
var _low := 0.0


func _ready() -> void:
	process_physics_priority = 5  # (after wildlife.gd has done with it)


func is_with_her() -> bool:
	return _with_her


func _find() -> void:
	for b in world.wildlife.beasts:
		if b.kind == "foal":
			beast = b
			return


func _physics_process(delta: float) -> void:
	if world == null or world.player == null or world.wildlife == null or not is_instance_valid(pony):
		return
	if beast == null:
		if Engine.get_physics_frames() % 30 == 0:
			_find()
		return
	if not pony.is_ridden() and not _with_her:
		return
	if not _with_her:
		_with_her = true
		_speed = 0.0
		_joy = 2.0
		beast.hay = 0.0
		Sfx.play("neigh", -13.0, 1.55)
		_leap(0.7, 0.24)
	var here: Vector3 = beast.place
	var mother: Vector3 = pony.global_position.normalized()
	var far: float = world.planet.arc(here, mother)
	if far > 34.0:
		# Its mother has gone home, or was taken far away: it is there, too.
		var home: Vector3 = pony.home
		beast.place = beast.home if world.planet.arc(mother, home) < 12.0 else mother
		_with_her = world.planet.arc(mother, home) >= 12.0
		_speed = 0.0
		beast.going = false
		beast.body.mood = ""
		world.wildlife._show(beast)
		return
	if not pony.is_ridden() and paddock.call(mother) == "ponies" and paddock.call(here) == "ponies" and _speed < 0.4:
		_with_her = false  # home again
		beast.goal = here
		beast.wait = 1.0
		return
	# (wildlife.gd leaves one alone that waits.)
	beast.going = false
	beast.wait = 5.0
	beast.dashes = 0
	if not world.wildlife._meal.is_empty() and world.wildlife._meal["beast"] == beast:
		return
	var right: Vector3 = (pony.ahead as Vector3).cross(mother).normalized()
	var to_it := here - mother
	if absf(to_it.dot(right)) * world.planet.ground_radius > 0.5:
		_side = signf(to_it.dot(right))
	var quick: float = pony.speed
	var goal: Vector3 = (mother + (right * _side * (1.05 + quick * 0.05) + (pony.ahead as Vector3) * (quick * 0.10 - 0.5)) / world.planet.ground_radius).normalized()
	var way := goal - here * goal.dot(here)
	var left: float = world.planet.arc(here, goal)
	var want := 0.0
	if left > (0.35 if quick > 0.5 or _speed > 0.3 else 1.1):
		want = clampf(quick * 0.95 + (left - 0.3) * 1.5, 0.7, 12.5)
	elif quick > 0.5:
		want = quick
	_speed = move_toward(_speed, want, delta * (9.0 if want > _speed else 7.0))
	var facing: Vector3 = (beast.facing - here * (beast.facing as Vector3).dot(here)).normalized()
	if _speed > 0.05 and way.length() > 0.00001:
		var ahead := way.normalized()
		var along: Vector3 = ((pony.ahead as Vector3) - here * (pony.ahead as Vector3).dot(here)).normalized()
		ahead = along.slerp(ahead, clampf(left / 1.6, 0.0, 1.0)).normalized() if quick > 1.0 and along.dot(ahead) > -0.95 else ahead
		var by := facing.signed_angle_to(ahead, here)
		facing = facing.rotated(here, clampf(by * 6.0, -4.2, 4.2) * delta)
		_speed *= 1.0 - 0.5 * delta * clampf(absf(by) - 0.8, 0.0, 1.5)
	var next: Vector3 = (here + facing * _speed * delta / world.planet.ground_radius).normalized()
	_leaps -= delta
	_joy -= delta
	if _leaps <= 0.0 and _speed > 1.0:
		var soon: Vector3 = (here + facing * _speed * 0.36 / world.planet.ground_radius).normalized()
		if world.wildlife._pen_of(soon) != world.wildlife._pen_of(here):
			_leap(0.72, 0.62)
		elif _joy <= 0.0 and _speed > 2.0:
			_joy = randf_range(2.5, 6.0)
			_leap(0.55, 0.26)
	beast.place = next
	beast.facing = (facing - next * facing.dot(next)).normalized()
	beast.pace = _speed
	if _speed > 0.15:
		beast.body.mood = ""
	elif beast.body.mood == "" and not pony.is_ridden():
		beast.body.mood = "eat"
	world.wildlife._show(beast)
	beast.body.pace = _speed
	# In deep water only its head and its back look out.
	var deep: float = world.planet.water_depth(next)
	_low = lerpf(_low, maxf(0.0, deep - 0.30), 1.0 - exp(-8.0 * delta))
	if _low > 0.01:
		beast.body.global_position += next * _low


func _leap(long: float, high: float) -> void:
	_leaps = long + 0.1
	if beast.body.own != null:
		beast.body.own.jump(long, high)
