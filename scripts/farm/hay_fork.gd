extends "res://scripts/farm/work.gd"
## The old wooden hay fork at the hay wagon. □: she drives it into the hay and lifts a big forkful, and carries it over her
## shoulder to one of the paddocks. There, at the fence or inside it, □ throws the hay in with a swing, and whoever lives
## there comes trotting and eats it up. (She may lose nothing: whatever else she does on the way, the fork is back again.)
##
## This node stands in the middle of the wagon; she takes the hay on its -Z side. farm.gd makes it.

const News := preload("res://scripts/farm/news.gd")
const Painted := preload("res://scripts/painted.gd")
const Wildlife := preload("res://scripts/wildlife.gd")

const WOOD := [Color("c39a68"), Color("8f6844")]
const TINES := [Color("a87b4d"), Color("7a5537")]
const HAY := [Color("eccb6b"), Color("bd9440")]
const HAY_LIGHT := [Color("f7e08f"), Color("d0a856")]
const HAY_GREEN := [Color("cfc76a"), Color("979449")]

const STANDS := Vector3(-0.30, 0.0, -0.98)
const TAKES := 1.45
const THROWS := 1.15
## So long it lasts, and from how far they come.
const LASTS := 26.0
const FROM := 13.0

## Her right hand, her left hand (metres beside, over and before her feet), her knees, her lean: at these moments.
const TAKING := [
	[0.00, Vector3(0.17, 0.36, -0.08), Vector3(0.06, 0.46, -0.24), 0.05, 0.0],
	[0.36, Vector3(0.20, 0.60, 0.02), Vector3(0.05, 0.56, -0.19), 0.0, 0.14],
	[0.52, Vector3(0.12, 0.46, -0.24), Vector3(0.00, 0.44, -0.42), 0.28, -0.34],
	[0.72, Vector3(0.12, 0.42, -0.24), Vector3(0.00, 0.41, -0.42), 0.36, -0.36],
	[1.08, Vector3(0.14, 0.30, -0.16), Vector3(0.03, 0.53, -0.26), 0.02, 0.10],
	[1.26, Vector3(0.16, 0.27, -0.08), Vector3(0.08, 0.50, -0.17), 0.10, 0.02],
	[1.45, Vector3(0.17, 0.29, -0.07), Vector3(0.09, 0.52, -0.16), 0.0, 0.0],
]
const THROWING := [
	[0.00, Vector3(0.17, 0.29, -0.07), Vector3(0.09, 0.52, -0.16), 0.0, 0.0],
	[0.38, Vector3(0.17, 0.46, 0.05), Vector3(0.12, 0.33, -0.14), 0.42, -0.24],
	[0.58, Vector3(0.12, 0.33, -0.25), Vector3(0.01, 0.55, -0.27), 0.0, 0.14],
	[0.80, Vector3(0.13, 0.40, -0.20), Vector3(0.02, 0.56, -0.33), 0.06, -0.10],
	[1.15, Vector3(0.17, 0.34, -0.08), Vector3(0.06, 0.45, -0.24), 0.03, 0.0],
]
const LEAVES := 0.55

## In which of the paddocks where hay is eaten a place (a direction) is, or ""; and the ponies. Set by farm.gd.
var paddock := Callable()
var ponies: Array = []

var _job := ""
var _leans: Node3D       # the fork beside the wagon
var _mine: Node3D        # the one in her two hands while she works
var _heap: Node3D        # what is on it
var _carried: Node3D     # the one she walks about with
var _walk := 0.3
var _place := Transform3D.IDENTITY
var _done := false
var _fed := {}
var _look := 0.0
var _may := false


func _ready() -> void:
	add_to_group("interactable")
	_leans = fork()
	add_child(_leans)
	# It leans on the side of the wagon, its tines up.
	_leans.transform = _held(Vector3(0.62, 0.02, -0.72), Vector3(0.52, 0.80, -0.40), 0.0)


# ------------------------------------------------------------ the button

func carries_hay() -> bool:
	return is_instance_valid(_carried)


func reach_distance(from: Vector3) -> float:
	if busy:
		return INF
	if carries_hay():
		return 0.03 if _may else INF
	var at := to_local(from)
	if at.y > 0.6 or at.y < -0.8:
		return INF
	return Vector2(maxf(0.0, absf(at.x) - 0.75), maxf(0.0, absf(at.z) - 0.45)).length()


func prompt() -> String:
	return "[E]  Anna heinää" if carries_hay() else "[E]  Ota heinää"


func interact(_who: Node) -> void:
	if busy:
		return
	_done = false
	if carries_hay():
		_job = "throw"
		begin()
		_carried = null
		_place = _from
		_mine = fork()
		_heap = heap()
		_mine.add_child(_heap)
	else:
		_job = "take"
		begin()
		_place = Transform3D(Basis(Vector3.UP, PI), STANDS)
		_walk = walk_time(STANDS) + 0.05
		_mine = fork()
	_mine.visible = _job == "throw"
	add_child(_mine)


# ------------------------------------------------------------ each frame

func _process(delta: float) -> void:
	super(delta)
	if carries_hay():
		var girl: Node3D = world.player
		_look -= delta
		if _look <= 0.0:
			_look = 0.12
			_may = girl.is_on_floor() and _where() != Vector3.ZERO
		if girl.riding or girl.swimming or world.planet.arc(girl.global_position.normalized(), global_position.normalized()) > 45.0:
			girl.girl.hold_thing(null)
			_carried = null
	_leans.visible = not carries_hay() and not is_instance_valid(_mine)


## Where the hay would fall if she threw it now, or ZERO.
func _where() -> Vector3:
	var up: Vector3 = world.player.global_position.normalized()
	for far: float in [1.6, 2.0, 1.2]:
		var spot: Vector3 = (up * world.planet.ground_radius + (world.player.facing as Vector3) * far).normalized()
		if paddock.call(spot) != "" and world.planet.water_depth(spot) <= 0.0:
			return spot
	return Vector3.ZERO


func _act(delta: float) -> void:
	if _job == "take" and time < _walk:
		walk_to(_place, time / _walk, delta)
		return
	var t := time - (_walk if _job == "take" else 0.0)
	seat.transform = seat.transform.interpolate_with(_place, 1.0 - exp(-14.0 * delta))
	_mine.visible = true
	var now := _between(TAKING if _job == "take" else THROWING, t)
	body.want([now[2] * 0.9, now[2] * 0.9, 0.05 + now[2] * 1.7, 0.05 + now[2] * 1.7, 0.5, 0.5, 0.2, 0.2, 0.4, 0.4, 0.05, now[3]])
	body.up_goal = -0.10 * float(now[2])
	body.head_goal = Vector3(-0.25 * float(now[2]) - 0.05, 0.0, 0.0)
	for s: float in [-1.0, 1.0]:
		body.step_on(s, Vector3(0.09 * s, 0.0, 0.05 * s))
	var r: Vector3 = seat.transform * (now[0] as Vector3)
	var l: Vector3 = seat.transform * (now[1] as Vector3)
	hold(1.0, r)
	hold(-1.0, l)
	_mine.transform = _held(r, l, 0.22)
	if _job == "take":
		if t > 0.55 and not _done:
			_done = true
			Sfx.play("cloth", -7.0, 0.8)
			_heap = heap()
			_mine.add_child(_heap)
			_heap.scale = Vector3.ONE * 0.7
			_burst(_mine.transform * Vector3(0.0, 0.62, 0.0), 7)
		if is_instance_valid(_heap):
			_heap.scale = _heap.scale.lerp(Vector3.ONE, 1.0 - exp(-9.0 * delta))
		if t >= TAKES:
			_mine.queue_free()
			_mine = null
			let_go(Vector3.ZERO)
			_hands_back()
			_may = false
			_look = 0.0
			_carried = Node3D.new()
			var it := fork()
			it.add_child(heap())
			it.transform = Transform3D(Basis(Vector3.BACK, -0.16) * Basis(Vector3.RIGHT, 0.30), Vector3(0.01, 0.0, 0.0)) * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.18, 0.0))
			_carried.add_child(it)
			player().girl.hold_thing(_carried)
	else:
		body.laugh = t > LEAVES
		if t > LEAVES and not _done:
			_done = true
			_throw()
		if t >= THROWS:
			let_go(Vector3.ZERO)


func _stopped() -> void:
	if is_instance_valid(_mine):
		_mine.queue_free()
	_mine = null
	body.up_goal = 0.0
	body.laugh = false


## The hay flies off in a bow and falls where they can eat it.
func _throw() -> void:
	var spot: Vector3 = seat.global_position.normalized()
	spot = (spot * world.planet.ground_radius - seat.global_basis.z.normalized() * 1.55).normalized()
	for far: float in [1.6, 2.0, 1.2]:
		var try: Vector3 = (seat.global_position.normalized() * world.planet.ground_radius - seat.global_basis.z.normalized() * far).normalized()
		if paddock.call(try) != "" and world.planet.water_depth(try) <= 0.0:
			spot = try
			break
	Sfx.play("whoosh", -9.0, 0.85)
	var lies := Node3D.new()
	lies.name = "HayOnGround"
	world.add_child(lies)
	lies.global_transform = Transform3D(world.planet.upright_basis(spot, seat.global_position.normalized()), world.planet.ground_point(spot))
	var from := lies.to_local(_heap.global_position)
	var turned := lies.global_basis.inverse() * _heap.global_basis.orthonormalized()
	_heap.reparent(lies, false)
	_heap.transform = Transform3D(turned, from)
	var it := _heap
	_heap = null
	var fly_it := lies.create_tween()
	var high := maxf(from.y, 0.6) + 0.30
	fly_it.tween_method(func(k: float) -> void:
		var up := lerpf(from.y, 0.02, k) + sin(k * PI) * (high - from.y * 0.5) * 0.9
		it.transform = Transform3D(Basis(Quaternion(turned.orthonormalized()).slerp(Quaternion.IDENTITY, k)) * Basis(Vector3.RIGHT, -TAU * k), from.lerp(Vector3(0.0, 0.0, 0.0), k) * Vector3(1, 0, 1) + Vector3.UP * up), 0.0, 1.0, 0.52)
	fly_it.tween_callback(func() -> void:
		it.transform = Transform3D.IDENTITY
		Sfx.play("cloth", -8.0, 1.1)
		var home := lies.global_transform
		for i in 9:
			var a := i * TAU / 9.0 + randf() * 0.5
			Puffs._fly(world, home * Vector3(0.0, 0.1, 0.0), home * Vector3(cos(a) * 0.5, randf_range(0.03, 0.25), sin(a) * 0.5), randf_range(0.02, 0.04), Mat.pair(HAY_LIGHT), 0.45))
	fly_it.tween_property(it, "scale", Vector3(1.75, 0.45, 1.75), 0.10)
	fly_it.tween_property(it, "scale", Vector3(1.45, 0.72, 1.45), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# It is eaten up little by little.
	fly_it.tween_interval(5.0)
	fly_it.tween_property(it, "scale", Vector3(1.15, 0.12, 1.15), LASTS - 5.0)
	fly_it.tween_property(it, "scale", Vector3(0.01, 0.01, 0.01), 0.5)
	fly_it.tween_callback(lies.queue_free)
	world.wildlife.serve(spot, FROM, LASTS)
	News.helped("hay")
	var seat_no := 0
	for pony in ponies:
		if paddock.call(pony.global_position.normalized()) == paddock.call(spot) and pony.to_hay(spot, LASTS, seat_no):
			seat_no += 1


func _burst(at: Vector3, many: int) -> void:
	puff(at, HAY_LIGHT, many, 0.35, 0.5)


## Between the moments of a movement: [her right hand, her left hand, knees, lean].
static func _between(keys: Array, t: float) -> Array:
	for i in range(1, keys.size()):
		if t < float(keys[i][0]):
			var a: Array = keys[i - 1]
			var b: Array = keys[i]
			var k := smoothstep(0.0, 1.0, (t - float(a[0])) / (float(b[0]) - float(a[0])))
			return [(a[1] as Vector3).lerp(b[1], k), (a[2] as Vector3).lerp(b[2], k), lerpf(a[3], b[3], k), lerpf(a[4], b[4], k)]
	return keys[-1].slice(1)


## The fork's place when one hand is at `rear` and the other at `front`: `rear` is `low` metres up its shaft.
static func _held(rear: Vector3, front: Vector3, low: float) -> Transform3D:
	var y := (front - rear).normalized()
	var x := Vector3.RIGHT.slide(y) if absf(y.x) < 0.9 else Vector3.BACK.slide(y)
	x = x.normalized()
	return Transform3D(Basis(x, y, x.cross(y)), rear - y * low)


# ------------------------------------------------------------ models

static var _kept := {}


## .98 m long, its end at the origin, the tines up (+Y), bent toward -Z.
static func fork() -> Node3D:
	if not _kept.has("fork"):
		var p := Painted.new()
		p.add(Painted.tube([Vector3(0.0, 0.0, 0.0), Vector3(0.004, 0.24, 0.004), Vector3(-0.003, 0.48, 0.0), Vector3(0.0, 0.68, 0.0)], [0.0165, 0.0145, 0.0145, 0.018], 8, 3), Transform3D.IDENTITY, WOOD)
		p.add(Painted.ball(0.021, 8, 5), Transform3D.IDENTITY, WOOD)
		p.add(Painted.tube([Vector3(-0.085, 0.70, 0.004), Vector3(0.0, 0.672, 0.0), Vector3(0.085, 0.70, 0.004)], [0.012, 0.019, 0.012], 7, 3), Transform3D.IDENTITY, TINES)
		for x: float in [-0.082, 0.0, 0.082]:
			p.add(Painted.tube([Vector3(x, 0.68, 0.004), Vector3(x * 1.12, 0.78, 0.016), Vector3(x * 1.15, 0.90, 0.0), Vector3(x * 1.1, 0.985, -0.045)], [0.0125, 0.011, 0.009, 0.003], 6, 3), Transform3D.IDENTITY, TINES)
		# (string round the place where the tines begin)
		p.add(Painted.lathe([Vector2(0.021, -0.022), Vector2(0.0245, -0.012), Vector2(0.0245, 0.012), Vector2(0.021, 0.022)], 9), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.645, 0.0)), [Color("e5d4b0"), Color("b39a75")])
		_kept["fork"] = p.shown(true)
	return (_kept["fork"] as Node3D).duplicate()


## A forkful of hay, round the tines.
static func heap() -> Node3D:
	if not _kept.has("heap"):
		var rng := RandomNumberGenerator.new()
		rng.seed = 8
		var p := Painted.new()
		p.add(Painted.ball(0.15, 12, 7), Transform3D(Basis.from_scale(Vector3(1.15, 0.72, 1.0)), Vector3(0.0, 0.10, 0.0)), HAY)
		for i in 46:
			var a := rng.randf() * TAU
			var h := rng.randf_range(-0.55, 1.0)
			var out := Vector3(cos(a) * sqrt(1.0 - h * h) * 1.15, h * 0.72, sin(a) * sqrt(1.0 - h * h))
			var way := out.cross(Vector3(rng.randfn(), rng.randfn(), rng.randfn())).normalized()
			var long := rng.randf_range(0.07, 0.15)
			var mid := Vector3(0.0, 0.10, 0.0) + out * rng.randf_range(0.135, 0.158)
			p.add(Painted.bar([mid - way * long - out * 0.012, mid + out * 0.018, mid + way * long + out * rng.randf_range(-0.05, 0.035)], [0.012, 0.024, 0.008], 0.009, out, 0.003), Transform3D.IDENTITY, [HAY, HAY_LIGHT, HAY_LIGHT, HAY_GREEN][i % 4])
		_kept["heap"] = p.shown(true)
	var it: Node3D = (_kept["heap"] as Node3D).duplicate()
	it.position = Vector3(0.0, 0.74, 0.0)
	return it


static func sample(_list := "") -> Dictionary:
	var both := fork()
	both.add_child(heap())
	return {"fork": fork(), "heap": heap(), "both": both}
