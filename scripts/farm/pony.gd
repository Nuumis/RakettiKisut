extends CharacterBody3D
## A pony she can ride all over the planet. In its paddock it grazes and walks about; when she comes near, it stops and
## looks at her. The first time it wants to know her: she gives it an apple. Then □ and she is on its back:
##   left stick   where it goes: a little for a walk, all the way for a trot, and after a moment it canters
##   ○            gallop
##   ✕            jump (it jumps over fences, logs and streams by itself, too, when she rides at them)
##   △            it tosses its mane and neighs
##   □            she hops off
## It wades and swims through water. Where she leaves it, it grazes and waits; when she has gone far away, it is at
## home again. farm.gd makes it: set `world`, `variant`, `home` (where its place is) and `called` first.

const Critter := preload("res://scripts/critter.gd")
const Wildlife := preload("res://scripts/wildlife.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Offer := preload("res://scripts/farm/offer.gd")
const Pal := preload("res://scripts/pal.gd")
const Groom := preload("res://scripts/farm/groom.gd")
const Finery := preload("res://scripts/farm/finery.gd")
const Rosette := preload("res://scripts/farm/rosette.gd")

enum Mode { FREE, OFFERED, BRUSHED, MOUNTING, RIDDEN, STOPPING }

## Metres per second.
const WALK := 1.7
const TROT := 3.9
const CANTER := 7.0
const GALLOP := 10.5
## After this long with the stick all the way ahead the trot becomes a canter.
const WARM := 1.1
const GRAVITY := 12.5
const JUMP := 4.95
## How long it is in the air then.
const AIR := 2.0 * JUMP / GRAVITY
const MOUNT_TIME := 0.62
const REST := 45
## When she has walked this far from it, it goes home.
const LEFT_BEHIND := 42.0

var world
var variant := 0
var called := "Kaneli"
## Where it lives, and how far it walks about there.
var home := Vector3.UP
var roam := 3.4
var mode := Mode.FREE
## What the courses in the paddock listen to: it has landed after a jump of so many metres.
signal jumped(from: Vector3, to: Vector3)

var critter: Critter
var saddle: Node3D
## Which way it looks, along the ground.
var ahead := Vector3.FORWARD
var speed := 0.0

var _tilt: Node3D       # leans into the turns and lies along the slope
var _pilot: CharacterBody3D
var _offer: Node3D
var _clock := 0.0
var _hot := 0.0         # how long she has pushed the stick all the way
var _rise := 0.0
var _air := 0.0
var _off_at := Vector3.ZERO
var _seat_low := 0.62   # the height of its back, without the bounce
var _lean := 0.0
var _slope := Vector3.UP
var _turn := 0.0
var _mount_from := Transform3D.IDENTITY
var _back_at := -REST
var _goal := Vector3.ZERO
var _wait := 2.0
var _hay := 0.0
var _hay_at := Vector3.ZERO
var _wet := false
var _glee := 0.0
var _down := [true, true, true, true]
var _step_pitch := 1.0
var _rosette: Node3D
var _groom: Node3D
var _finery: Array[Node3D] = []
## The box with the brush (brush_box.gd).
var brushes: Node3D


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("ride")
	process_physics_priority = -10
	collision_layer = 4  # she bumps into it, the camera does not
	collision_mask = 1 | 4
	floor_max_angle = deg_to_rad(52.0)
	floor_snap_length = 0.4
	wall_min_slide_angle = 0.0
	platform_floor_layers = 0
	platform_wall_layers = 0
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 0.95
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	shape.position.y = 0.49
	add_child(shape)
	_tilt = Node3D.new()
	add_child(_tilt)
	critter = Critter.new()
	critter.species = "pony"
	critter.variant = variant
	_tilt.add_child(critter)
	saddle = Node3D.new()
	saddle.name = "Saddle"
	_tilt.add_child(saddle)
	_offer = Offer.new()
	_offer.world = world
	_offer.pony = self
	add_child(_offer)
	_groom = Groom.new()
	_groom.world = world
	_groom.pony = self
	add_child(_groom)
	go_home()
	if Game.extra.get("pony_finery", {}).has(called):
		wear.call_deferred(int(Game.extra["pony_finery"][called]))
	if Game.extra.get("pony_rosettes", []).has(called):
		wear_rosette.call_deferred()


## Back in its paddock.
func go_home() -> void:
	_hay = 0.0
	mode = Mode.FREE
	velocity = Vector3.ZERO
	speed = 0.0
	_rise = 0.0
	var up := home.normalized()
	ahead = world.planet.upright_basis(up, world.planet.offset_dir(up, up.cross(Vector3.RIGHT).normalized(), up.cross(Vector3.RIGHT).cross(up).normalized(), Vector2.from_angle(randf() * TAU))) * Vector3.FORWARD
	global_transform = Transform3D(Basis.looking_at(ahead, up), world.planet.ground_point(up) + up * 0.05)
	_wait = randf_range(1.0, 4.0)
	critter.mood = "eat"


## Hay lies at `spot`: it trots there and eats, `seconds` long. `which`: the how-manieth guest it is. (hay_fork.gd)
func to_hay(spot: Vector3, seconds: float, which: int) -> bool:
	if mode != Mode.FREE or world.planet.arc(global_position.normalized(), spot) > 14.0:
		return false
	var up := global_position.normalized()
	var way := (up - spot * up.dot(spot)).normalized().rotated(spot, 1.2 * which)
	_hay_at = spot
	_hay = seconds
	_goal = (spot + way * 0.95 / world.planet.ground_radius).normalized()
	critter.mood = ""
	return true


func is_ridden() -> bool:
	return mode == Mode.RIDDEN or mode == Mode.STOPPING


func is_friend() -> bool:
	return Game.extra.get("pony_friends", []).has(called)


# ------------------------------------------------------------ the button

func reach_distance(from: Vector3) -> float:
	match mode:
		Mode.RIDDEN:
			return -1.0
		Mode.FREE:
			if Engine.get_physics_frames() - _back_at < REST or world.player.riding:
				return INF
			return maxf(from.distance_to(global_position) - 0.55, 0.05)
	return INF


func prompt() -> String:
	if mode == Mode.RIDDEN:
		return "[E]  Alas selästä" if _clock < 5.0 or speed < 0.4 else ""
	if mode != Mode.FREE:
		return ""
	if _brush_ready():
		return "[E]  Harjaa %sa" % called
	var gift := _gift()
	if gift != "" or not is_friend():
		return "[E]  Anna porkkana" if gift == "carrot" else "[E]  Anna omena"
	return "[E]  Nouse %sn selkään" % called


## What she holds that it would like to eat (once in a while: then she may want to ride).
func _gift() -> String:
	var id: String = Game.treat_now()
	if id in ["apple", "carrot"] and Game.bar_selected() == id and _glee <= 0.0:
		return id
	return ""


func interact(who: Node) -> void:
	match mode:
		Mode.RIDDEN:
			if _clock > 0.7:
				mode = Mode.STOPPING
				_clock = 0.0
		Mode.FREE when _brush_ready():
			mode = Mode.BRUSHED
			critter.mood = ""
			critter.pace = 0.0
			speed = 0.0
			brushes.put_back()
			_groom.start()
		Mode.FREE:
			var gift := _gift()
			if gift != "" or not is_friend():
				mode = Mode.OFFERED
				critter.mood = ""
				critter.pace = 0.0
				speed = 0.0
				_offer.give("apple" if gift == "" else gift, gift != "")
			else:
				mount(who)


func _brush_ready() -> bool:
	return brushes != null and brushes.carries_brush()


## The brushing is over (groom.gd).
func brushed() -> void:
	mode = Mode.FREE
	_wait = 5.0


## Something pretty in its mane, one of finery.gd's looks; it stays there until the next time.
func wear(which: int) -> void:
	for it in _finery:
		it.get_parent().queue_free()
	_finery = Finery.dress(critter.own, which)
	var all: Dictionary = Game.extra.get("pony_finery", {})
	if int(all.get(called, -1)) != which % Finery.LOOKS:
		all[called] = which % Finery.LOOKS
		Game.extra["pony_finery"] = all
		Game.save_game()


## It has eaten from her hand (offer.gd).
func fed(whole: bool) -> void:
	mode = Mode.FREE
	_wait = 6.0
	if not whole:
		return
	_glee = 40.0
	var friends: Array = Game.extra.get("pony_friends", [])
	if not friends.has(called):
		friends.append(called)
		Game.extra["pony_friends"] = friends
		Game.save_game()


## The prize of the course: a red rosette beside its ear.
func wear_rosette() -> void:
	if _rosette != null:
		return
	_rosette = Rosette.make()
	var on: Node3D = critter.own.hang_on("head")
	var at: Transform3D = critter.own.global_transform.affine_inverse() * (critter.own.brow(0.9) as Transform3D)
	var head: Transform3D = critter.own.global_transform.affine_inverse() * on.global_transform
	_rosette.transform = head.affine_inverse() * Transform3D(Basis(Vector3.UP, PI * 0.5), at.origin + Vector3(-0.13, -0.07, 0.03))
	on.add_child(_rosette)


func show_off() -> void:
	critter.own.begin("mane")
	Sfx.play("neigh", -5.0, randf_range(0.95, 1.08) * (1.0 if variant == 0 else 0.88))


# ------------------------------------------------------------ on and off

func mount(who: Node) -> void:
	_pilot = who
	mode = Mode.MOUNTING
	_clock = 0.0
	critter.mood = ""
	critter.pace = 0.0
	critter.watching = false
	speed = 0.0
	velocity = Vector3.ZERO
	_hot = 0.0
	_lean = 0.0
	_mount_from = Transform3D((who.girl.global_basis as Basis).orthonormalized(), who.global_position)
	saddle.global_transform = _mount_from
	critter.own.driven = true
	who.board(saddle)
	who.girl.pose_as(_mounting, 0.1)
	Sfx.play("jump", -9.0, 0.95)


## Up on one knee and over its back with a swing of her leg.
func _mounting(_t: float, _girl: Node3D) -> Dictionary:
	var t := clampf(_clock / MOUNT_TIME, 0.0, 1.0)
	var over := sin(clampf((t - 0.25) / 0.6, 0.0, 1.0) * PI)
	var sits := smoothstep(0.55, 1.0, t)
	var low := sin(clampf(t / 0.22, 0.0, 1.0) * PI) * 0.09
	return {
		"pose": [lerpf(0.3 * over, 0.95, sits), lerpf(0.9 * over, 0.95, sits), lerpf(0.5 * over + low * 4.0, 1.1, sits), lerpf(0.4 * over + low * 4.0, 1.1, sits),
				lerpf(1.4 * over, 0.95, sits), lerpf(1.4 * over, 0.95, sits), 0.2, 0.2, 0.5, 0.5, lerpf(0.5 * over, 0.62, sits), lerpf(-0.45 * over, -0.1, sits)],
		"up": lerpf(-low, -0.275, sits), "head": Vector3(0.15 * over, 0.0, 0.0), "laugh": t > 0.5, "tail": 0.8, "ears": 0.4 * over,
	}


func _hop_on() -> void:
	var t := clampf(_clock / MOUNT_TIME, 0.0, 1.0)
	var k := smoothstep(0.12, 0.92, t)
	var to := _seat_now()
	var frame: Transform3D = _mount_from.interpolate_with(to, k)
	frame.origin += global_basis.y * sin(k * PI) * 0.38
	saddle.global_transform = frame
	if t >= 1.0:
		mode = Mode.RIDDEN
		_clock = 0.0
		saddle.transform = _tilt.global_transform.affine_inverse() * to
		_pilot.girl.pose_as(_riding, 0.16)
		add_collision_exception_with(_pilot)
		_guide("pony")
		if randf() < 0.6:
			show_off()


## Where she sits, in the world, without the bouncing of its back: the camera hangs on it.
func _seat_now() -> Transform3D:
	var back: Vector3 = critter.own.seat().transform.origin
	return _tilt.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, _seat_low, back.z))


## The rider's own pose (pony.gd of the critters), and the bounce on top of it.
func _riding(t: float, girl: Node3D) -> Dictionary:
	var made: Dictionary = critter.own.rider(t, girl)
	var back: Vector3 = critter.own.seat().transform.origin
	made["up"] = float(made["up"]) + back.y - _seat_low
	# (+ leans back: she goes with the pony, forward.)
	var pose: Array = made["pose"]
	var with_it := float(pose[11])
	pose[11] = -with_it * 0.9 - 0.03
	made["head"] = Vector3(with_it * 0.75, 0.0, 0.0)
	made["laugh"] = _air > 0.12 or _glee > 38.5 or speed > GALLOP - 1.0
	made["head"] = (made["head"] as Vector3) + Vector3(0.0, clampf(_turn * 0.22, -0.4, 0.4), 0.0)
	return made


func _get_off() -> void:
	var who := _pilot
	var side := -1.0 if randf() < 0.0 or _blocked(-1.0) else 1.0
	_let_go()
	var up := global_position.normalized()
	var out := global_basis.x * -side
	who.girl.pose_as(Callable(), 0.25)
	who.global_position = global_position + up * 0.52 + out * 0.42
	who.launch(out * 1.9 + ahead * minf(speed, 1.2) + up * 2.3)
	who.facing = (ahead - out * 0.4).normalized()
	who.girl.jump()
	Sfx.play("jump", -8.0, 1.1)


func _blocked(side: float) -> bool:
	var from := global_position + global_basis.y * 0.6
	var ray := PhysicsRayQueryParameters3D.create(from, from - global_basis.x * side * 1.1, 1 | 4, [get_rid()])
	return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## It is on its own again, however the ride ended.
func _let_go() -> void:
	_guide("")
	mode = Mode.FREE
	speed = 0.0
	velocity = Vector3.ZERO
	_wait = 8.0
	_goal = Vector3.ZERO
	critter.pace = 0.0
	critter.own.driven = false
	_back_at = Engine.get_physics_frames()
	world.rig.rush = 0.0
	world.rig.beside = Vector3.ZERO
	world.rig.nearer = 0.0
	if _pilot != null:
		remove_collision_exception_with(_pilot)
		_pilot.add_collision_exception_with(self)
	_pilot = null


func _guide(kind: String) -> void:
	var hud := get_tree().root.find_child("Hud", true, false)
	if hud != null:
		hud.call("show_guide", kind)


# ------------------------------------------------------------ every step

func _physics_process(delta: float) -> void:
	var girl: CharacterBody3D = world.player
	var far := girl.global_position.distance_to(global_position)
	if mode in [Mode.MOUNTING, Mode.RIDDEN, Mode.STOPPING] and (not girl.riding or girl._seat != saddle):
		# Something else has taken her: a story, another planet, the way home.
		girl.girl.pose_as()
		_let_go()
	_clock += delta
	_glee = maxf(0.0, _glee - delta)
	match mode:
		Mode.FREE:
			if girl in get_collision_exceptions() or girl.get_collision_exceptions().has(self):
				if far > 0.75:
					girl.remove_collision_exception_with(self)
			if far > 38.0:
				if far > LEFT_BEHIND and world.planet.arc(global_position.normalized(), home) > roam + 3.0 and world.planet.arc(girl.global_position.normalized(), home) > 24.0:
					go_home()
				return
			_live(delta, girl, far)
		Mode.OFFERED, Mode.BRUSHED:
			return
		Mode.MOUNTING:
			_hop_on()
			critter.own.step(delta)
		Mode.RIDDEN, Mode.STOPPING:
			_ride(delta)


## By itself: it grazes, walks a few steps, stops and looks when she comes.
func _live(delta: float, girl: Node3D, far: float) -> void:
	var near: bool = far < 3.4 and not girl.riding
	critter.watching = far < 7.0 and not girl.riding
	if critter.watching:
		critter.watch_point = girl.global_position + global_basis.y * 0.8
	_wait -= delta
	var want := 0.0
	_hay = maxf(_hay - delta, 0.0)
	if _hay > 0.0:
		var here := global_position.normalized()
		var way := (_goal if _goal != Vector3.ZERO else _hay_at) - here
		way -= here * way.dot(here)
		if _goal == Vector3.ZERO:
			_steer(way.normalized(), 2.0, delta)
			critter.mood = "eat"
			_wait = 2.0
		elif way.length() * world.planet.ground_radius < 0.35 or _hay < 12.0:
			_goal = Vector3.ZERO
		elif critter.own.is_up():
			_steer(way.normalized(), 2.6, delta)
			want = 2.6 if way.normalized().dot(ahead) > 0.5 else 0.4
	elif near:
		critter.mood = ""
		_goal = Vector3.ZERO
		_wait = maxf(_wait, 1.5)
	elif _goal != Vector3.ZERO:
		var way := _goal - global_position.normalized()
		var up := global_position.normalized()
		way = (way - up * way.dot(up))
		if way.length() * world.planet.ground_radius < 0.5 or _wait < -9.0:
			_goal = Vector3.ZERO
			_wait = randf_range(5.0, 13.0)
			critter.mood = "eat" if randf() < 0.75 else ("" if randf() < 0.6 else "lie")
		elif critter.own.is_up():
			_steer(way.normalized(), 1.5, delta)
			want = 0.85
	elif _wait <= 0.0:
		critter.mood = ""
		var here := global_position.normalized()
		var middle: Vector3 = home if world.planet.arc(here, home) < 12.0 else here
		for k in 6:
			var a := randf() * TAU
			var east: Vector3 = middle.cross(Vector3.UP).normalized()
			var to: Vector3 = world.planet.offset_dir(middle, east, middle.cross(east), Vector2(cos(a), sin(a)) * randf_range(1.0, roam))
			if not world.is_taken(to) and world.planet.bank_distance(to) > 0.6:
				_goal = to
				_wait = 0.0
				break
		if _goal == Vector3.ZERO:
			_wait = 4.0
	speed = move_toward(speed, want, (4.0 if _hay > 0.0 else 1.6) * delta)
	if speed > 0.01 or not is_on_floor():
		_go(delta)
	critter.pace = speed
	critter.turning = _turn


## Turns it toward `way` (along the ground), at most so many radians in a second.
func _steer(way: Vector3, most: float, delta: float) -> void:
	var up := global_position.normalized()
	ahead = (ahead - up * ahead.dot(up)).normalized()
	var by := ahead.signed_angle_to(way, up)
	var quick := clampf(by * 5.0, -most, most)
	_turn = lerpf(_turn, quick, 1.0 - exp(-9.0 * delta))
	ahead = ahead.rotated(up, _turn * delta)


func _ride(delta: float) -> void:
	var blocked := Game.input_blocked()
	var up := global_position.normalized()
	var stick := Vector2.ZERO
	if not blocked and mode == Mode.RIDDEN:
		stick = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var push := minf(stick.length(), 1.0)
	var hurry: bool = not blocked and Input.is_action_pressed("run")
	# How fast.
	_hot = _hot + delta if push > 0.8 else maxf(0.0, _hot - delta * 2.0)
	var want := 0.0
	if push > 0.1:
		want = lerpf(0.9, WALK, inverse_lerp(0.1, 0.6, push)) if push < 0.6 else lerpf(WALK, TROT, inverse_lerp(0.6, 0.85, minf(push, 0.85)))
		if _hot > WARM:
			want = CANTER
		if hurry:
			want = GALLOP
	if _wet:
		want = minf(want, 2.6)
	var grip := 4.2 if want > speed else (11.0 if mode == Mode.STOPPING else 6.5)
	if _air < 0.05:
		# In a sharp turn it slows down by itself.
		want *= 1.0 - 0.35 * clampf(absf(_turn) - 1.4, 0.0, 1.0)
		speed = move_toward(speed, want, grip * delta)
	# Where to.
	if push > 0.1:
		var f: Vector3 = world.rig.forward(up)
		var way := (f * -stick.y + f.cross(up) * stick.x).normalized()
		_steer(way, lerpf(3.8, 2.1, clampf(speed / GALLOP, 0.0, 1.0)) * (0.35 if _air > 0.05 else 1.0), delta)
	else:
		_turn = lerpf(_turn, 0.0, 1.0 - exp(-8.0 * delta))
	if _air < 0.05 and mode == Mode.RIDDEN and not _wet:
		if (not blocked and Input.is_action_just_pressed("jump")) or (speed > 2.4 and _fence_ahead()):
			leap()
	_go(delta)
	critter.pace = maxf(speed, 0.0)
	critter.turning = _turn
	critter.own.step(delta)
	_hooves()
	# The seat follows its back, but slowly up and down.
	var back: Vector3 = critter.own.seat().transform.origin
	_seat_low = lerpf(_seat_low, 0.62 if _air < 0.05 else clampf(back.y, 0.5, 0.75), 1.0 - exp(-3.0 * delta))
	saddle.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, _seat_low, back.z))
	world.rig.rush = move_toward(world.rig.rush, smoothstep(5.0, GALLOP, speed), delta * 1.2)
	# A little from the side and from above, so that she sees the pony's head and mane, too.
	var right: Vector3 = world.rig.forward(up).cross(up)
	world.rig.beside = right * 0.95 + up * 0.70
	world.rig.nearer = -0.5
	if push > 0.1:
		world.rig.swing_behind(ahead, delta, clampf(speed / 6.0, 0.25, 1.3) * 1.6)
	if mode == Mode.STOPPING and speed < 1.3 and (_air < 0.05 or _clock > 1.5):
		if _wet and _clock < 12.0:
			mode = Mode.RIDDEN  # not in the middle of the lake
			_clock = 1.0
			return
		_get_off()


## Over something low that is in its way: a fence, a log, a bench.
func _fence_ahead() -> bool:
	var up := global_position.normalized()
	var far := speed * AIR * 0.5 + 0.35
	var from := global_position + up * 0.34
	var space := get_world_3d().direct_space_state
	var not_these := [get_rid(), _pilot.get_rid()] if _pilot != null else [get_rid()]
	var low := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + ahead * far, 1 | 4, not_these))
	if low.is_empty() or (low["normal"] as Vector3).dot(up) > 0.55 or (low["normal"] as Vector3).dot(ahead) > -0.45:
		return false
	if (low["collider"] as Node).is_in_group("carries"):
		return false
	# (Not before it is near enough: it should be in the middle of the jump over it.)
	if from.distance_to(low["position"]) < 0.5 and speed < 3.0:
		return false
	var above := global_position + up * 1.05
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(above, above + ahead * (far + 1.4), 1 | 4, not_these)).is_empty()


func leap() -> void:
	_rise = JUMP
	_air = 0.06
	speed = maxf(speed, 3.4)
	_off_at = global_position
	critter.own.jump(AIR, 0.0)
	Sfx.play("jump", -7.0, 0.8)
	Puffs.ring(world, global_position, global_position.normalized(), 5, 0.5)


## One step along the ground, through the air or in the water.
func _go(delta: float) -> void:
	var up := global_position.normalized()
	var planet = world.planet
	ahead = (ahead - up * ahead.dot(up)).normalized()
	_no_houses(up)
	# In deep water it swims: only its back and its head are to be seen.
	var float_at: float = planet.water_level - 0.42
	var high := global_position.length()
	var wet: bool = high < float_at + 0.06 and planet.is_water(up)
	if wet:
		_rise = lerpf(_rise, clampf((float_at - high) * 4.0, -2.0, 3.0), 1.0 - exp(-7.0 * delta))
	else:
		_rise -= GRAVITY * delta
	if wet and not _wet and _rise < 1.0:
		planet.splash(global_position)
		if is_ridden():
			Sfx.play("splash", -8.0, randf_range(0.8, 0.95))
	_wet = wet
	up_direction = up
	velocity = ahead * speed + up * _rise
	floor_snap_length = 0.4 if _rise <= 0.0 and _air < 0.05 else 0.0
	move_and_slide()
	up = global_position.normalized()
	var ran := velocity - up * velocity.dot(up)
	if is_on_wall() and _air < 0.05:
		speed = move_toward(speed, minf(speed, ran.length()), 20.0 * delta)
	if is_on_floor() and _rise <= 0.0 and not wet:
		if _air > 0.3:
			_landed()
		_air = 0.0
		_rise = -0.5
		_slope = _slope.lerp(get_floor_normal(), 1.0 - exp(-8.0 * delta))
	else:
		_air = _air + delta if not wet else 0.0
		_slope = _slope.lerp(up, 1.0 - exp(-4.0 * delta))
	global_basis = Basis.looking_at((ahead - up * ahead.dot(up)).normalized(), up)
	# It leans into the turns and lies along the slope.
	_lean = lerpf(_lean, clampf(-_turn * speed * 0.028, -0.26, 0.26), 1.0 - exp(-6.0 * delta))
	var there := global_basis.inverse() * _slope.normalized()
	var pitch := clampf(atan2(-there.z, there.y), -0.5, 0.5) * 0.85
	_tilt.transform = Transform3D(Basis(Vector3.RIGHT, -pitch) * Basis(Vector3.BACK, -_lean), Vector3.ZERO)


## It does not go into houses.
func _no_houses(up: Vector3) -> void:
	if speed < 0.1:
		return
	for it: Array in world.floors:
		if up.dot(it[0]) < it[1]:
			continue
		var house: Node3D = it[2]
		var next := house.to_local(global_position + ahead * (0.75 + speed * 0.05))
		var room: AABB = house.room.grow(0.15)
		if room.has_point(next) and not room.has_point(house.to_local(global_position)):
			speed = 0.0
			return


func _landed() -> void:
	Sfx.play("land", -9.0, 0.85)
	Puffs.ring(world, global_position, global_position.normalized(), 6, 0.6)
	if is_ridden():
		jumped.emit(_off_at, global_position)


## Clip, clop: each hoof is heard when it comes down.
func _hooves() -> void:
	var own = critter.own
	for k in 4:
		var down: bool = not own._in_air[k]
		if down and not _down[k] and _air < 0.05 and speed > 0.4:
			var on_road: bool = world.planet.path_distance(global_position.normalized()) < 0.2 or world.planet.over_ground(global_position) > 0.3
			_step_pitch = 1.0 + 0.16 * (k % 2) + randf_range(-0.05, 0.05)
			if _wet:
				pass
			elif on_road:
				Sfx.play("hoof", -13.0 + minf(speed, 8.0) * 0.6, _step_pitch * 1.15)
			else:
				Sfx.play("hoof", -19.0 + minf(speed, 8.0) * 0.8, _step_pitch * 0.72)
			if speed > 5.5 and k > 1:
				Puffs.one(world, own.global_transform * own._feet[k], global_basis.y * 0.15 - ahead * 0.25, 0.07)
		_down[k] = down
