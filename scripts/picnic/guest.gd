extends Node3D
## One who comes to a picnic: an animal or a cat (guests.gd). It is put on the ground some way off, comes to its
## place at the blanket on its own feet, sits down, eats what it is given, is glad, and goes home again.
##
##   come(from, to)     both Transform3D in the world: where it starts and where it sits (its front is -z)
##   feed(model, done)  it eats that; the model becomes its own
##   glad()             a hop, a heart
##   go_home(to)        it walks off, and is gone when it is there
##
## `state`: "coming", "here", "going".

const Critter := preload("res://scripts/critter.gd")
const WalkingCat := preload("res://scripts/walking_cat.gd")
const Cast := preload("res://scripts/cat_cast.gd")
const Wildlife := preload("res://scripts/wildlife.gd")
const Guests := preload("res://scripts/picnic/guests.gd")
const Mat := preload("res://scripts/mat.gd")
const Pal := preload("res://scripts/pal.gd")

signal arrived

const HOPS := ["rabbit", "frog", "bird", "parrot"]
const SLOW := {"snail": 0.75, "ladybug": 0.95, "hedgehog": 1.05, "turtle": 0.85, "duck": 1.05, "hen": 1.2, "mouse": 1.3, "bird": 1.5}
## How far before it its mouth comes to the ground, and how high the mouth is when it looks up.
const MOUTH := {"bird": 0.16, "mouse": 0.18, "hedgehog": 0.26, "ladybug": 0.24, "snail": 0.3, "frog": 0.24, "squirrel": 0.22, "deer": 0.62, "doe": 0.62, "fawn": 0.44, "crane": 0.5, "goat": 0.5, "swan": 0.5, "bear": 0.42, "otter": 0.36, "seal": 0.45}

var id := ""
var planet
var body: Node3D
var is_cat := false
var kind := ""
var state := "coming"
## What it looks at (a place in the world), or INF.
var looks_at := Vector3.INF
## Has it sat down for good (it lies or dozes after the meal)?
var full := false

var _size := 1.0
var _from: Transform3D
var _to: Transform3D
var _long := 1.0
var _gone := 0.0
var _pace := 0.0
var _speed := 1.3
var _food: Node3D
var _bites := 0
var _eat_time := 0.0
var _done := Callable()
var _wait := 0.0
var _hop := -1.0
var _time := randf() * 10.0


func _init(who: String) -> void:
	id = who
	var one: Dictionary = Guests.GUESTS[who]
	is_cat = one.has("cat")
	_size = float(one.get("size", 1.0))
	if is_cat:
		body = WalkingCat.new()
		Cast.dress(body, one["cat"])
		kind = "cat"
		_speed = 1.35
	else:
		body = Critter.new()
		body.species = one["species"]
		body.variant = int(one["variant"])
		kind = one["species"]
		_speed = SLOW.get(kind, 1.55)
	body.scale = Vector3.ONE * _size


func _ready() -> void:
	add_child(body)


func come(from: Transform3D, to: Transform3D, wait := 0.0) -> void:
	_from = from
	_to = to
	_wait = wait
	_gone = 0.0
	_long = maxf(from.origin.distance_to(to.origin), 0.1)
	global_transform = from
	state = "coming"


func go_home(to: Transform3D, wait := 0.0) -> void:
	if is_cat:
		body.sitting = false
		body.hold(null)
		body.work = ""
	else:
		body.mood = ""
	_drop_food()
	come(global_transform.orthonormalized(), to, wait + (0.45 if is_cat else 0.1))
	state = "going"


func feed(model: Node3D, done := Callable()) -> void:
	_drop_food()
	_food = model
	_done = done
	_bites = 0
	_eat_time = 0.0
	full = false
	if is_cat:
		body.rest = "sit"
		body.hold(model, WalkingCat.BOTH)
	else:
		add_child(model)
		model.position = Vector3(0.0, 0.0, -(float(MOUTH.get(kind, 0.32)) + 0.05))
		body.mood = "eat"


func is_eating() -> bool:
	return is_instance_valid(_food)


func voice(volume := -9.0) -> void:
	var what: String = "meow" if is_cat else Wildlife.VOICES.get(kind, str(_fact("VOICE", "chirp")))
	Sfx.play(what, volume, randf_range(1.0, 1.25))


func glad(heart := true) -> void:
	if is_cat:
		body.glad()
	else:
		body.wiggle()
	_hop = 0.0
	if heart:
		Wildlife.heart(get_parent(), global_position + global_basis.y.normalized() * top(), global_basis.y.normalized())


func top() -> float:
	if is_cat:
		return 0.72 * (0.85 if Guests.GUESTS[id]["cat"].get("build", "") == "kitten" else 1.0)
	return {"deer": 1.3, "doe": 1.1, "crane": 1.05, "bird": 0.32, "mouse": 0.3, "hedgehog": 0.4, "ladybug": 0.4, "frog": 0.4, "snail": 0.5}.get(kind, 0.72) * _size


## It has eaten well: it lies down, or dozes.
func rest_now() -> void:
	full = true
	if is_cat:
		body.rest = ["loaf", "sleep", "wash"][absi(id.hash()) % 3]
	else:
		body.mood = "lie" if absi(id.hash()) % 2 == 0 else "sit"


## It has nibbled enough at what fell.
func sit_up() -> void:
	if state == "here" and not is_cat and not is_eating() and not full:
		body.mood = "sit"


func _fact(what: String, otherwise: Variant) -> Variant:
	var file := "res://scripts/critters/%s.gd" % Critter.KIN.get(kind, kind)
	if not ResourceLoader.exists(file):
		return otherwise
	var found: Variant = (load(file) as Script).get_script_constant_map().get(what, otherwise)
	return found.get(kind, otherwise) if found is Dictionary else found


func _drop_food() -> void:
	if is_instance_valid(_food):
		if is_cat:
			body.hold(null)
		else:
			_food.queue_free()
	_food = null


func _process(delta: float) -> void:
	_time += delta
	match state:
		"coming", "going":
			_walk(delta)
		"here":
			_sit(delta)
	if _hop >= 0.0:
		_hop += delta / 0.34
		body.position.y = maxf(0.0, sin(_hop * PI)) * 0.11
		if _hop >= 1.0:
			_hop = -1.0
			body.position.y = 0.0


func _walk(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		_live(0.0)
		return
	# It sets off, walks and slows down before its place; and the way is a soft bow, not a ruler.
	var left := _long - _gone
	var want := _speed * clampf(left / 0.5, 0.28, 1.0)
	_pace = move_toward(_pace, want, delta * 3.0)
	_gone = minf(_gone + _pace * delta, _long)
	var k := _gone / _long
	var here := _way(k)
	var ahead := _way(minf(k + 0.04, 1.0))
	var up: Vector3 = here.normalized()
	var way := ahead - here
	way -= up * way.dot(up)
	var turn := global_basis.orthonormalized()
	if way.length_squared() > 0.000001 and k < 0.97:
		turn = turn.slerp(Basis.looking_at(way.normalized(), up), 1.0 - exp(-delta * 7.0))
	global_transform = Transform3D(turn.orthonormalized(), here)
	_live(_pace)
	if _gone >= _long:
		if state == "going":
			queue_free()
			state = "gone"
			return
		# It turns to the food and sits down.
		var end := Basis.looking_at(-_to.basis.z, up)
		if turn.z.angle_to(end.z) > 0.06:
			global_basis = turn.slerp(end, 1.0 - exp(-delta * 6.0)).orthonormalized()
			_live(0.25)
			return
		_pace = 0.0
		state = "here"
		if is_cat:
			body.sitting = true
			body.rest = "sit"
			body.greet(1.8)
		else:
			body.mood = "sit"
		voice()
		arrived.emit()


func _way(k: float) -> Vector3:
	var flat := _from.origin.lerp(_to.origin, k)
	var up := flat.normalized()
	var side := (_to.origin - _from.origin).cross(up).normalized()
	flat += side * sin(k * PI) * 0.09 * _long * (1.0 if id.hash() % 2 == 0 else -1.0)
	var ground: Vector3 = planet.ground_point(flat.normalized())
	# (Its place may be a little higher: on the cloth.)
	var rise: float = (_to.origin - planet.ground_point(_to.origin.normalized())).dot(up)
	return ground + up * rise * (smoothstep(0.9, 1.0, k) if state == "coming" else 1.0 - smoothstep(0.0, 0.1, k))


func _live(pace: float) -> void:
	body.pace = pace
	body.watching = looks_at != Vector3.INF
	if body.watching:
		body.watch_point = looks_at


func _sit(delta: float) -> void:
	_live(0.0)
	if not is_instance_valid(_food):
		return
	_eat_time += delta
	# Three bites, each a little smaller than the one before.
	var bites := int((_eat_time - 0.55) / 0.5) if _eat_time > 0.55 else 0
	if bites > _bites:
		_bites = bites
		Sfx.play("crunch", -17.0, randf_range(1.15, 1.45))
		crumbs(self, _food.global_position, planet)
		if _bites <= 3:
			_food.scale = Vector3.ONE * [1.0, 0.8, 0.58, 0.001][_bites]
	if _bites >= 3:
		_drop_food()
		if not is_cat:
			body.mood = "sit"
		glad(false)
		if _done.is_valid():
			_done.call()
		_done = Callable()


## A few crumbs fall there.
static func crumbs(near: Node3D, at: Vector3, _planet: Variant) -> void:
	var some := CPUParticles3D.new()
	some.emitting = true
	some.one_shot = true
	some.amount = 5
	some.lifetime = 0.5
	some.explosiveness = 0.95
	some.local_coords = false
	var bit := BoxMesh.new()
	bit.size = Vector3.ONE * 0.016
	bit.material = Mat.pair(Pal.CREAM)
	some.mesh = bit
	some.direction = at.normalized()
	some.spread = 60.0
	some.initial_velocity_min = 0.3
	some.initial_velocity_max = 0.8
	some.gravity = -at.normalized() * 5.0
	some.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	near.get_parent().add_child(some)
	some.global_position = at
	some.finished.connect(some.queue_free)
