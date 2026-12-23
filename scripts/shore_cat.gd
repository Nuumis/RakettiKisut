extends Node3D
## (kalastus) A cat that fishes from the shore: it sits on a stump with a cushion, its rod
## lies in a forked stick, and it stares at its float. Now and then a fish bites: the cat
## jumps up, the rod bends, and the fish flies into its bucket.
##
##     var one := ShoreCat.new()
##     one.world = world
##     one.cat_name = "Sintti"             (a cat of cat_cast.gd)
##     one.colors = {"cushion": Pal.YELLOW, "bucket": Pal.LEAF}
##     world.stand(one, dir, dir_of_the_water)     (its -Z points out over the water)
##     world.add_child(one)
##
## In a contest somebody else says what it catches and when: see `led` and next_one().
## One cat costs about ten things to draw. (Like the cats in the boats: cat_boat.gd.)

const Pal := preload("res://scripts/pal.gd")
const Clay := preload("res://scripts/clay.gd")
const Decor := preload("res://scripts/decor.gd")
const Planet := preload("res://scripts/planet.gd")
const WalkingCat := preload("res://scripts/walking_cat.gd")
const Cast := preload("res://scripts/cat_cast.gd")
const Tackle := preload("res://scripts/fishing_tackle.gd")
const Facts := preload("res://scripts/fishing_facts.gd")
const Spring := preload("res://scripts/fishing_poses.gd").Spring

enum Does { WAIT, BITE, PULL, FLY }

## Its fish is in the bucket.
signal landed(cm: float)

const BITES := 0.55
const FLIES := 0.72
const THREAD := Color("fffbe2")

var world
var cat_name := ""
var coat := {}
var colors := {}
## Which rod it has (items.gd), and how far out its float lies, in metres.
var rod := "rod"
var out := 2.3
## What it catches when nobody tells it.
var catches := ["roach", "fish", "ruffe"]
var size := 1.0
## A contest is on: it catches only what next_one() says.
var led := false
var cat: WalkingCat
## Where the cat sits, on this node; while `free_cat` is true somebody else moves it (it stands on the podium).
var seat := Vector3.ZERO
var free_cat := false

var _tackle: Tackle
var _rod: Node3D
var _tails: Node3D
var _fish: Node3D
var _does := Does.WAIT
var _t := 0.0
var _time := 0.0
var _next := 6.0
var _next_cm := 0.0
var _next_id := ""
var _long := 1.0
var _float := Vector3.ZERO    # on the water, in the world
var _bob := Spring.new()
var _bend := Spring.new()
var _lean := Spring.new()
var _hop := -1.0
var _in_bucket := 0
var _ring_in := 0.0
var _seen := true


func _ready() -> void:
	_time = randf() * 10.0
	_next = randf_range(4.0, 11.0)
	Clay.still(self, "fishing_perch", colors)
	Decor.solid_cylinder(self, 0.24, 0.6)
	seat = Clay.mark("fishing_perch", "seat")
	cat = WalkingCat.new()
	Cast.dress(cat, coat if not coat.is_empty() else Cast.named(cat_name))
	cat.sitting = true
	cat.scale = Vector3.ONE * size
	cat.position = seat
	add_child(cat)
	_tails = Clay.still(self, "fishing_tails", {}, Clay.mark("fishing_perch", "bucket"))
	_tails.scale = Vector3.ONE * 0.01
	_tails.visible = false
	# The rod lies in the fork, its handle beside the cat's paw.
	var fork := Clay.mark("fishing_perch", "fork")
	var from := Vector3(fork.x + 0.004, 0.15, -0.03)
	var along := (fork + Vector3(0.0, 0.012, 0.0) - from).normalized()
	var right := (Vector3.RIGHT - along * Vector3.RIGHT.dot(along)).normalized()
	_rod = Node3D.new()
	_rod.transform = Transform3D(Basis(right, along, right.cross(along)), from)
	add_child(_rod)
	Tackle.rod(_rod, rod)
	_tackle = Tackle.new()
	add_child(_tackle)
	_tackle.top_level = true
	_tackle.hold(_rod)
	_tackle.take_out()
	for shape in find_children("*", "GeometryInstance3D", true, false):
		if not (shape.get_parent() == self or cat.is_ancestor_of(shape)):
			(shape as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The next fish: this long, and it bites in so many seconds.
func next_one(cm: float, seconds: float, id := "") -> void:
	_next_cm = cm
	_next_id = id
	_next = seconds


func is_waiting() -> bool:
	return _does == Does.WAIT


## The bucket is empty again.
func empty() -> void:
	_in_bucket = 0


func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	var girl: Vector3 = world.player.global_position
	var far := girl.distance_to(global_position)
	var seen := far < 40.0
	if seen != _seen:
		_seen = seen
		_tackle.visible = seen
	if not seen:
		return
	_time += delta
	_t += delta
	var up := global_position.normalized()
	var ahead := -global_basis.z.normalized()
	var angle: float = out / world.planet.ground_radius
	var there := (up * cos(angle) + ahead * sin(angle)).normalized()
	_float = there * (world.planet.water_level + world.planet.swell(there))
	var marks: Node3D = world.fishing.marks
	match _does:
		Does.WAIT:
			_next -= delta
			_bob.goal = 0.0
			_bend.goal = 0.08
			_lean.goal = 0.0
			if _next <= 0.0 and not free_cat and not Game.ui_open:
				_start(Does.BITE)
				_bob.speed = -2.8
				marks.ring(_float, 0.7, 1.1)
				marks.splash(_float, 0.22)
				cat.wiggle()
		Does.BITE:
			_bob.goal = -0.16 - 0.03 * sin(_time * 22.0)
			_bend.goal = 0.5
			if _t > BITES:
				_long = randf_range(0.7, 1.3) if led else randf_range(1.2, 2.4)
				_start(Does.PULL)
				cat.sitting = false
				marks.splash(_float, 0.4)
				_sound("small_splash", -9.0, 1.1)
		Does.PULL:
			_bob.goal = -0.1
			_bend.goal = 0.95 + 0.25 * sin(_time * 17.0)
			_lean.goal = -0.2
			_ring_in -= delta
			if _ring_in <= 0.0:
				_ring_in = 0.24
				marks.splash(_float + (global_basis.x * randf_range(-0.2, 0.2)), 0.2)
			if _t > _long:
				_fly()
		Does.FLY:
			_bend.goal = -0.2
			_lean.goal = -0.1
			_flying(marks)
	_bob.go(delta, 14.0, 0.3)
	_bend.go(delta, 18.0, 0.3)
	_lean.go(delta, 13.0, 0.4)
	_live_cat(delta, far, girl)
	_tackle.bend(Vector2(0.0, -_bend.at))
	var tip := _rod.global_transform * _tackle.tip()
	if _does != Does.FLY:
		var shake := global_basis.x * (0.1 * sin(_time * 13.0) if _does == Does.PULL else 0.0)
		_tackle.put_float(_float + shake + up * (_bob.at + 0.014 * sin(_time * 2.1) + 0.012), 0.12 if _does == Does.WAIT else 0.5, ahead, 0.3 * sin(_time * 0.6))
	_tackle.stretch(tip, _tackle.float_at() + up * 0.08, 0.16 if _does == Does.WAIT else 0.0, 0.0 if _does == Does.WAIT else 0.02, THREAD, delta)
	var full := 0.0 if _in_bucket == 0 else 0.72 + 0.09 * mini(_in_bucket, 5)
	_tails.visible = full > 0.0
	_tails.scale = _tails.scale.lerp(Vector3.ONE * maxf(full, 0.01), 1.0 - exp(-9.0 * delta))
	_tails.rotation.z = 0.05 * sin(_time * 3.0) * exp(-fmod(_time, 6.0))


func _start(what: Does) -> void:
	_does = what
	_t = 0.0


## The cat stares at the float, leans back when the fish pulls, and hops when it has it.
func _live_cat(delta: float, far: float, girl: Vector3) -> void:
	cat.watching = true
	cat.watch_point = _tackle.float_at() if _does != Does.WAIT or led or far > 4.5 or fmod(_time, 9.0) < 5.0 else girl + girl.normalized() * 0.9
	if free_cat:
		return
	if _hop >= 0.0:
		_hop += delta / 0.42
		if _hop >= 1.0:
			_hop = -1.0
	var high := sin(clampf(_hop, 0.0, 1.0) * PI) * 0.17 if _hop >= 0.0 else 0.0
	cat.position = seat + Vector3(0.0, high, -_lean.at * 0.12)
	cat.rotation = Vector3(-_lean.at * 0.8, 0.0, 0.03 * sin(_time * 19.0) if _does == Does.PULL else 0.0)


## Out of the water with it, in an arc into the bucket.
func _fly() -> void:
	_start(Does.FLY)
	var id := _next_id
	if id == "":
		id = catches.pick_random()
	var cm := _next_cm if _next_cm > 0.0 else Facts.length(id)
	_fish = Facts.model(id, cm)
	_fish.set_meta("cm", cm)
	_fish.top_level = true
	add_child(_fish)
	_hop = 0.0
	world.fishing.marks.splash(_float, 0.5)
	_sound("small_splash", -6.0, 0.95)


func _flying(marks: Node3D) -> void:
	var k := clampf(_t / FLIES, 0.0, 1.0)
	var up := global_position.normalized()
	var to := global_transform * (Clay.mark("fishing_perch", "bucket") + Vector3(0.0, 0.1, 0.0))
	var at := _float.lerp(to, k) + up * sin(k * PI) * 1.05
	var way := (to - _float).normalized()
	var nose := (way * 0.6 + up * cos(k * PI)).normalized()
	var small := clampf((1.0 - k) / 0.16, 0.25, 1.0)
	_fish.global_transform = Transform3D(Basis.looking_at(nose, up.lerp(way, 0.02)).rotated(nose, sin(_t * 15.0) * 0.4).scaled_local(Vector3.ONE * small), at)
	Facts.wiggle(_fish, 5.0, get_process_delta_time())
	_tackle.put_float(at + up * 0.05, 0.6, way)
	if randf() < 0.4:
		marks.drop(at, up * randf_range(0.0, 0.5), 0.016, 0.5)
	if k >= 1.0:
		var cm: float = _fish.get_meta("cm")
		_fish.queue_free()
		_fish = null
		_in_bucket += 1
		_tails.scale *= 1.35
		_sound("plop_in", -8.0, 1.2)
		cat.sitting = true
		cat.wiggle()
		_next_cm = 0.0
		_next_id = ""
		_next = INF if led else randf_range(11.0, 26.0)
		_bob.to(0.0)
		_start(Does.WAIT)
		world.fishing.marks.ring(_float, 0.5, 1.0)
		landed.emit(cm)


## Heard only from near.
func _sound(what: String, db: float, pitch: float) -> void:
	var far: float = world.player.global_position.distance_to(global_position)
	if far < 16.0:
		world.fishing.sounds.play(what, db - far * 0.9, pitch)
