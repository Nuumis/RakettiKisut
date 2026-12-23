extends RefCounted
## The little ones (or the mate) that go where another animal goes: ducklings, cygnets, chicks.
## They hang on her node, so they rest, sleep and disappear together with her, and need no
## place of their own on the planet: she remembers the way she came, and each of them has its
## spot on it. When she stays they gather round her; when she goes they fall in line again.
##
##   _brood = Brood.new(self)
##   _brood.add("duck", 3)                   species and variant, five times over
##   _brood.add_mate("swan", 0, "heart")     goes beside her, and faces her when she stays: then both do that act
##   _brood.lead(delta)                      from live(), after super()

## One spot after another behind her: how far the first is, and how much farther each next one.
var first := 0.30
var gap := 0.21
## How widely they stand round her when she stays, and how much they stroll there.
var bunch := 0.17
var stroll := 0.05
## How fast they can go to catch up.
var fastest := 1.5

var little: Array[Node3D] = []
## The mate: where it goes beside her, how far in front of her it stops, and what they then do together.
var mate: Node3D
var beside := Vector3(0.62, 0.0, 0.18)
var apart := 0.61
var together_act := ""

var _mother: Node3D       # her body (bird_body.gd)
var _critter: Node3D
var _way: Array[Vector3] = []
var _spots: Array = []    # for each: [side (-1 .. 1), how far back, a number for its own time]


var _still := 0.0
var _next := 1.0


func _init(mother: Node3D) -> void:
	_mother = mother
	_critter = mother.critter


func add(species: String, variant: int, size := 1.0) -> Node3D:
	var one: Node3D = (_critter.get_script() as Script).new()
	var i := little.size()
	one.species = species
	one.variant = variant
	one.position = Vector3(0.0, 0.0, first + gap * i)
	_critter.add_child(one)
	one.own.carrier = _critter
	one.set_process(false)  # (she moves them, after herself)
	one.scale = Vector3.ONE * size
	one.own.settle()
	little.append(one)
	_spots.append([[0.0, -1.0, 1.0, -0.55, 0.6, 0.1][i % 6], [0.35, 0.0, 0.1, 0.8, 0.75, 1.1][i % 6], 2.1 * i])
	return one


func add_mate(species: String, variant: int, what: String) -> Node3D:
	mate = (_critter.get_script() as Script).new()
	mate.species = species
	mate.variant = variant
	mate.position = beside
	_critter.add_child(mate)
	mate.own.carrier = _critter
	mate.set_process(false)
	mate.own.settle()
	together_act = what
	return mate


## The mate goes at her side. When she stays it comes round to face her, and they greet each other.
func _pair(delta: float, here: Transform3D, up: Vector3, back: Transform3D) -> void:
	_still = _still + delta if _mother.speed < 0.05 else 0.0
	var facing: bool = _still > 0.8 and _critter.mood == ""
	var at := here * mate.position
	var goal := here * (Vector3(0.0, 0.0, -apart) if facing else beside)
	var ahead := -here.basis.z.normalized()
	go(mate, at, goal, up, back, delta, -ahead if facing else ahead)
	mate.mood = _critter.mood
	mate.watching = _critter.watching and not facing
	mate.watch_point = _critter.watch_point
	if not facing:
		_next = 0.3
	elif at.distance_to(goal) < 0.07:
		_next -= delta
		if _next <= 0.0:
			_next = randf_range(9.0, 16.0)
			_mother.play(together_act)
			mate.own.play(together_act)
	mate.own.live(delta)


func lead(delta: float) -> void:
	var here: Transform3D = _critter.transform
	if mate != null:
		_pair(delta, here, here.basis.y.normalized(), here.affine_inverse())
	if little.is_empty():
		return
	if _way.is_empty() or _way[-1].distance_to(here.origin) > 2.0:
		_way.clear()
		for i in 30:
			_way.append(here * Vector3(0.0, 0.0, 0.1 * (30 - i)))
	if _way[-1].distance_to(here.origin) > 0.08:
		_way.append(here.origin)
		if _way.size() > 34:
			_way.pop_front()
	var up := here.basis.y.normalized()
	var side := here.basis.x.normalized()
	var behind := here.basis.z.normalized()
	var back := here.affine_inverse()
	var together: float = 1.0 - smoothstep(0.05, 0.3, _mother.speed)
	var time: float = _mother.time
	for i in little.size():
		var one := little[i]
		var at := here * one.position
		var spot: Array = _spots[i]
		var goal := on_way(first + gap * i)
		if together > 0.0:
			var near := here.origin + behind * (first * 0.75 + bunch * float(spot[1])) + side * float(spot[0]) * bunch * 1.25
			goal = goal.lerp(near, together)
		goal += side * sin(time * 0.9 + float(spot[2])) * stroll + behind * cos(time * 0.7 + float(spot[2]) * 0.7) * stroll * 0.8
		go(one, at, goal, up, back, delta)
		one.mood = _critter.mood if _critter.mood in ["sleep", "alert"] else ""
		one.watching = _critter.watching and i % 2 == 0
		one.watch_point = _critter.watch_point
		one.own.live(delta)


## Moves one of them toward `goal` (all in the space she moves in).
func go(one: Node3D, at: Vector3, goal: Vector3, up: Vector3, back: Transform3D, delta: float, look := Vector3.ZERO) -> void:
	var to := goal - at
	var far := to.length()
	var fast := clampf((far - 0.035) * 2.6, 0.0, fastest)
	var here: Transform3D = _critter.transform
	var facing: Vector3 = (here.basis * one.basis * Vector3.FORWARD).normalized()
	var want := look
	if fast > 0.03:
		at += to / maxf(far, 0.001) * minf(fast * delta, far)
		if look == Vector3.ZERO or far > 0.25:
			want = to / far
	if want != Vector3.ZERO:
		var angle := facing.signed_angle_to(want, up)
		facing = facing.rotated(up, angle * (1.0 - exp(-6.0 * delta)))
	facing = (facing - up * facing.dot(up)).normalized()
	var size := one.scale.x
	one.transform = back * Transform3D(Basis(facing.cross(up).normalized(), up, -facing).scaled(Vector3.ONE * size), at)
	one.pace = fast
	one.swimming = _critter.swimming


## The place `metres` behind her on the way she came.
func on_way(metres: float) -> Vector3:
	var at: Vector3 = _critter.transform.origin
	for i in range(_way.size() - 1, -1, -1):
		var part := at.distance_to(_way[i])
		if part >= metres:
			return at.lerp(_way[i], metres / maxf(part, 0.001))
		metres -= part
		at = _way[i]
	return at


## They are glad with her, one after the other.
func joy() -> void:
	if mate != null:
		mate.own.joy()
	for one in little:
		one.own.joy()
