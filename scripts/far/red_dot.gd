extends Node3D
## A small lamp on a stool that throws a red dot on the carpet: "[E]  Punainen piste". The dot runs about for half a minute,
## two cats chase it, and when somebody gets it, she too, it jumps away. Then the cats sit down again.

const WalkingCat := preload("res://scripts/walking_cat.gd")
const Cast := preload("res://scripts/cat_cast.gd")
const Build := preload("res://scripts/build.gd")
const Mat := preload("res://scripts/mat.gd")
const Pal := preload("res://scripts/pal.gd")
const Puffs := preload("res://scripts/puffs.gd")
const LASTS := 30.0
## The dot stays within this many metres of the stool, and not nearer to it than CLEAR.
const FIELD := 3.6
const CLEAR := 0.8
const COATS := [
	{"build": "slim", "fur": Pal.GINGER, "belly": Pal.CREAM, "socks": Pal.WHITE},
	{"build": "kitten", "fur": [Color("57505f"), Color("3b3546")], "belly": Pal.WHITE, "socks": Pal.WHITE, "bib": 1.0},
]
## Where they sit when there is nothing to chase.
const HOMES := [Vector2(-1.3, -0.9), Vector2(1.2, -1.0)]

signal caught(by_her: bool)

var world: Node3D
## Seconds that it still runs.
var left := 0.0
## How often she has caught it this time.
var hers := 0

var _dot: Node3D
var _beam: Node3D
var _at := Vector2(0.0, -1.5)
var _to := Vector2(0.0, -1.5)
var _speed := 1.5
var _waits := 0.0
var _safe := 0.0
var _cats: Array = []         # [cat, where, which way (radians), seconds that it rests]


func _ready() -> void:
	add_to_group("interactable")
	var stand := Node3D.new()
	add_child(stand)
	Build.cylinder(stand, 0.17, 0.20, 0.34, Mat.pair(Pal.CREAM), Vector3(0.0, 0.17, 0.0), Vector3.ZERO, 12)
	Build.torus(stand, 0.15, 0.20, Mat.pair(Pal.PLUM), Vector3(0.0, 0.33, 0.0))
	Build.capsule(stand, 0.045, 0.26, Mat.pair(Pal.DARK), Vector3(0.0, 0.42, 0.0), Vector3(-68.0, 0.0, 0.0))
	Build.sphere(stand, 0.036, Mat.glow(Color("ff3b46")), Vector3(0.0, 0.465, -0.13), Vector3.ONE, 8)
	Build.melt(stand)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var tall := CylinderShape3D.new()
	tall.radius = 0.2
	tall.height = 0.7
	shape.shape = tall
	shape.position.y = 0.2
	body.add_child(shape)
	add_child(body)
	_dot = Node3D.new()
	add_child(_dot)
	Build.cylinder(_dot, 0.10, 0.10, 0.012, Mat.glow(Color("ff2f3d")), Vector3(0.0, 0.016, 0.0), Vector3.ZERO, 16)
	Build.cylinder(_dot, 0.045, 0.045, 0.014, Mat.glow(Color("ffc4c0")), Vector3(0.0, 0.018, 0.0), Vector3.ZERO, 12)
	Build.no_shadows(_dot)
	_dot.visible = false
	for k in 2:
		var cat := WalkingCat.new()
		Cast.dress(cat, COATS[k])
		cat.sitting = true
		add_child(cat)
		_cats.append([cat, HOMES[k], PI * 0.5 * (1 - 2 * k), 0.0])
		_place_cat(_cats[k])


## A place `at` metres to the right and to the back of the stool, on the true ground, seen from here.
func _ground(at: Vector2) -> Vector3:
	var there := global_transform * Vector3(at.x, 0.0, at.y)
	var foot: Vector3 = world.planet.ground_point((there - world.global_position as Vector3).normalized())
	return to_local(world.global_position + foot)


func _place_cat(one: Array) -> void:
	var here := _ground(one[1])
	var up: Vector3 = (global_basis.inverse() * (to_global(here) - world.global_position as Vector3)).normalized()
	var cat: Node3D = one[0]
	cat.transform = Transform3D(Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, one[2]), here)


func reach_distance(from: Vector3) -> float:
	var far := from.distance_to(global_position)
	return far if left <= 0.0 and far < 1.7 else INF


func prompt() -> String:
	return "[E]  Punainen piste"


func interact(_who: Node) -> void:
	if left > 0.0:
		return
	left = LASTS
	hers = 0
	_at = Vector2(0.0, -1.2)
	_safe = 1.0
	_new_goal()
	_dot.visible = true
	Sfx.play("sight", -5.0)
	for one: Array in _cats:
		one[3] = randf_range(0.2, 0.7)


func _new_goal() -> void:
	for n in 12:
		var a := randf() * TAU
		_to = Vector2(cos(a), sin(a)) * randf_range(1.3, FIELD)
		if _to.y < 2.0 and _to.distance_to(_at) > 1.4 and Geometry2D.get_closest_point_to_segment(Vector2.ZERO, _at, _to).length() > CLEAR:
			break
	_speed = randf_range(1.6, 3.4)
	_waits = randf_range(0.0, 0.7)


func _process(delta: float) -> void:
	if left > 0.0:
		left -= delta
		_safe -= delta
		_run(delta)
		if left <= 0.0:
			_dot.visible = false
			Sfx.play("blip", -12.0, 0.7)
	for k in _cats.size():
		_chase(k, delta)


func _run(delta: float) -> void:
	if _waits > 0.0:
		_waits -= delta
	else:
		_at = _at.move_toward(_to, _speed * delta)
		if _at.distance_to(_to) < 0.05:
			_new_goal()
	var trembles := Vector2(sin(left * 31.0), cos(left * 27.0)) * 0.012
	_dot.position = _ground(_at + trembles)
	var her: Vector3 = to_local(world.player.global_position)
	if _safe <= 0.0 and Vector2(her.x, her.z).distance_to(_at) < 0.42 and absf(her.y - _dot.position.y) < 0.5:
		hers += 1
		Sfx.play("sparkle", -5.0, 0.95 + 0.06 * mini(hers, 6))
		Puffs.stars(self, _dot.global_position, _dot.global_basis.y.normalized())
		_jump_away(true)


func _jump_away(by_her: bool) -> void:
	_safe = 0.9
	_new_goal()
	_speed = 5.0
	_waits = 0.0
	caught.emit(by_her)


func _chase(k: int, delta: float) -> void:
	var one: Array = _cats[k]
	var cat: Node3D = one[0]
	var goal: Vector2 = _at if left > 0.0 else HOMES[k]
	var way: Vector2 = goal - one[1]
	var far := way.length()
	one[3] -= delta
	cat.watching = left > 0.0
	cat.watch_point = _dot.global_position
	var speed := 0.0
	if one[3] <= 0.0 and far > (0.24 if left > 0.0 else 0.08):
		speed = minf(far * 2.2 + 0.3, 2.3 - 0.3 * k) if left > 0.0 else minf(far * 2.0 + 0.2, 0.9)
		# Not through the stool, nor through each other.
		var other: Vector2 = _cats[1 - k][1]
		for thing: Vector2 in [Vector2.ZERO, other]:
			var off: Vector2 = one[1] - thing
			if off.length() < 0.62 and off.length() > 0.01:
				way += off.normalized() * (0.62 - off.length()) * 6.0
		one[1] += way.normalized() * speed * delta
		one[2] = lerp_angle(one[2], atan2(-way.x, -way.y), 1.0 - exp(-delta * 9.0))
	elif left > 0.0 and one[3] <= 0.0 and _safe <= 0.0:
		one[3] = randf_range(0.5, 1.1)
		cat.wiggle()
		Sfx.play("land", -14.0, 1.5)
		_jump_away(false)
	cat.sitting = speed == 0.0 and left <= 0.0
	cat.pace = speed
	_place_cat(one)
