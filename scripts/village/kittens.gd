extends Node3D
## Three kittens who chase each other round the fountain: Pippuri, Kaneli and Neilikka. They run, stop all of a sudden, sit
## panting, and off they go again, now and then the other way round. They run a wider circle past somebody who stands in the
## way. Now and then one of them stops to look at her. She can stroke them when they sit.

const Pal := preload("res://scripts/pal.gd")
const WalkingCat := preload("res://scripts/walking_cat.gd")
const Cast := preload("res://scripts/cat_cast.gd")
const Stroking := preload("res://scripts/stroking.gd")

const COATS := [
	{"build": "kitten", "fur": [Color("57505f"), Color("3b3546")], "belly": Pal.WHITE, "socks": Pal.WHITE, "bib": 0.9, "gear": "collar_red"},
	{"build": "kitten", "fur": Pal.GINGER, "belly": Pal.CREAM, "stripes": [Color("c06a3a"), Color("98502c")], "gear": "collar_leaf"},
	{"build": "kitten", "fur": [Color("7a5340"), Color("573a2d")], "belly": Pal.CREAM, "socks": Pal.CREAM, "tail_tip": Pal.CREAM, "gear": "collar_yellow"},
]
## How far from the middle of the fountain they run, and how fast.
const ROUND := 2.75
const FAST := 2.7
## They only run while she is this near.
const NEAR := 45.0

var world
var cats: Array[Node3D] = []

var _turn := [0.0, -0.5, -0.95]   # where each is, in radians round the fountain
var _far := [ROUND, ROUND, ROUND]
var _speed := [0.0, 0.0, 0.0]
var _way := 1.0
var _run := 0.0                   # seconds left of this chase
var _wait := 3.0
var _stroked := -1
var _near := -1


func _ready() -> void:
	add_to_group("interactable")
	for i in 3:
		var cat := WalkingCat.new()
		Cast.dress(cat, COATS[i])
		add_child(cat)
		cats.append(cat)
		_show(i)
		_sit(i)


func _sit(i: int) -> void:
	cats[i].sitting = true
	cats[i].rest = ["sit", "sit", "wash"][i]


func _physics_process(delta: float) -> void:
	var girl: Vector3 = world.player.global_position
	if girl.distance_to(world.planet.ground_point(world.planet.plaza_dir)) > NEAR:
		return
	if _stroked >= 0:
		_run = 0.0
	if _run > 0.0:
		_run -= delta
		if _run <= 0.0:
			_wait = randf_range(5.0, 12.0)
	else:
		_wait -= delta
		if _wait <= 0.0 and _stroked < 0 and girl.distance_to(cats[0].global_position) > 0.8:
			_run = randf_range(6.0, 12.0)
			if randf() < 0.4:
				_way = -_way
			for cat in cats:
				cat.sitting = false
	for i in 3:
		if i == _stroked:
			continue
		# The first one runs away; the others are a little faster when they have fallen behind.
		var gap: float = wrapf((_turn[0] - _turn[i]) * _way, -PI, PI)
		var want := 0.0
		if _run > 0.0:
			want = FAST * (1.0 if i == 0 else clampf(0.55 + gap * 0.9 / (0.5 * i), 0.3, 1.3))
		_speed[i] = move_toward(_speed[i], want, delta * (5.0 if want > _speed[i] else 7.0))
		# Round her, and round the painter.
		var out := ROUND + 0.12 * sin(_turn[i] * 3.0 + i * 2.0)
		var here: Vector3 = cats[i].global_position
		var ahead: Vector3 = _place(_turn[i] + _way * 0.35, _far[i])
		if world.planet.ground_point(ahead).distance_to(girl) < 0.95:
			var her: float = world.planet.arc(world.planet.plaza_dir, girl.normalized())
			out = her - 0.85 if her > ROUND + 0.25 else her + 0.85
			if out < 1.95:
				out = her + 0.85
		_far[i] = move_toward(_far[i], out, delta * 2.4)
		if _speed[i] > 0.02:
			_turn[i] = wrapf(_turn[i] + _way * _speed[i] * delta / _far[i], -PI, PI)
			_show(i)
		cats[i].pace = _speed[i]
		cats[i].spin = _way * _speed[i] / _far[i]
		if _run <= 0.0 and _speed[i] < 0.02 and not cats[i].sitting:
			_sit(i)
		if here.distance_to(girl) < 2.0 and cats[i].sitting and _wait < 1.5 and _wait > 1.4:
			_wait += 0.2
			cats[i].greet()


func _place(turn: float, far: float) -> Vector3:
	return world.village(Vector2(sin(turn), cos(turn)) * far)


func _show(i: int) -> void:
	var dir := _place(_turn[i], _far[i])
	cats[i].transform = Transform3D(world.planet.upright_basis(dir, _place(_turn[i] + _way * 0.12, _far[i])), world.planet.ground_point(dir))


func reach_distance(from: Vector3) -> float:
	_near = -1
	var best := 1.5
	for i in 3:
		var d := from.distance_to(cats[i].global_position)
		if cats[i].sitting and _stroked < 0 and d < best:
			best = d
			_near = i
	return best + 0.35 if _near >= 0 else INF


func prompt() -> String:
	return "[E]  Silitä"


func interact(_who: Node) -> void:
	reach_distance(world.player.global_position)
	if _near < 0:
		return
	var i := _near
	_stroked = i
	cats[i].sitting = false
	Stroking.start(world.player, cats[i], func() -> void:
		var at: Vector2 = world.planet.plaza_offset(cats[i].global_position.normalized()) if world.planet.has_method("plaza_offset") else Vector2(sin(_turn[i]), cos(_turn[i])) * _far[i]
		_turn[i] = atan2(at.x, at.y)
		_far[i] = at.length()
		_stroked = -1
		_wait = randf_range(3.0, 6.0)
		_sit(i))
