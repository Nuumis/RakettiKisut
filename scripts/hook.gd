extends Node3D
## The ninja's grappling hook (tarttumakoukku), from Mestari Tassu on the
## climbing planet. With it in her hand the camera looks over her shoulder, and
## a golden ring shows where the hook would hold. R2 (or △, or a mouse click)
## shoots it there, and she flies after it. ✕ on the way lets go, and R2 shoots
## again, from the air too. With L2 she can take aim first (aiming.gd).
##
## It is forgiving: pointing close to something is enough, and if there is an
## edge just above the place (or she points under a platform), the hook takes
## hold of the edge and she hops up onto it. On other walls she can kick off
## when she arrives. The golden rings that hang in the air (the group
## "hook_ring") throw her on, up and forward.
##
## space.gd makes this, so it works on every planet. player.gd moves her with
## pull() while `pulling` is true.

const Pal := preload("res://scripts/pal.gd")
const Style := preload("res://scripts/ui_style.gd")
const Ink := preload("res://scripts/ui_ink.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Planet := preload("res://scripts/planet.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Guns := preload("res://scripts/guns.gd")

const ITEM := "grapple"
## How far it reaches, and how far to the ground it must be at least, in metres.
const RANGE := 18.0
const NEAREST := 1.8
const NEAREST_GROUND := 5.0
## How fast the hook and she herself fly, in metres per second.
const SHOT := 70.0
const PULL := 23.0
## An edge this high above the place she points at is close enough to take hold of.
const EDGE_UP := 2.8
## How far in under a platform its edge is looked for.
const EDGE_OUT := 4.5
## Pointing this near a golden ring is enough.
const RING_HELP := deg_to_rad(11.0)
const LONGEST := 2.2  # seconds

enum {IDLE, OUT, PULLING, BACK}

## Set by space.gd before this is added to it.
var world

## True while she flies after the hook.
var pulling := false

var _state := IDLE
var _found := {}   # what she points at now, see _look()
var _goal := {}    # where the hook is going
var _tip := Vector3.ZERO  # where the hook is
var _time := 0.0
var _stuck := 0.0
var _speed := 0.0
var _time_shown := 0.0
var _head: Node3D
var _rope: MeshInstance3D
var _mark: Node3D
var _dot: AimDot
var _ray := PhysicsRayQueryParameters3D.new()
var _ball := PhysicsShapeQueryParameters3D.new()


func _ready() -> void:
	add_to_group("hook")
	var screen := CanvasLayer.new()
	screen.layer = 8
	screen.custom_viewport = get_tree().root
	add_child(screen)
	_dot = AimDot.new()
	_dot.visible = false
	screen.add_child(_dot)
	_head = Guns.paw()
	add_child(_head)
	_rope = Build.cylinder(self, 0.022, 0.022, 1.0, Mat.pair(Pal.PLUM), Vector3.ZERO, Vector3.ZERO, 6)
	_mark = Node3D.new()
	add_child(_mark)
	var gold := Mat.glow(Color("ffd24a"))
	Build.torus(_mark, 0.26, 0.34, gold, Vector3.ZERO)
	for k in 3:
		var turn := Build.pivot(_mark, Vector3.ZERO, Vector3(0.0, k * 120.0, 0.0))
		Build.cylinder(turn, 0.0, 0.07, 0.16, gold, Vector3(0.0, 0.0, 0.44), Vector3(-90.0, 0.0, 0.0), 5)
	Build.no_shadows(self)
	_head.visible = false
	_rope.visible = false
	_mark.visible = false
	var ball := SphereShape3D.new()
	ball.radius = 0.24
	_ball.shape = ball
	_ball.collision_mask = 1 | 4


## It is in her hand, and she can use it here.
func held() -> bool:
	return Game.bar_selected() == ITEM and not Game.ui_open and not Game.building and not world.player.riding and not world.player.indoors \
			and not world.player.fishing.is_active() and not world.player.soar.on


## Everything stops: she has gone to another planet, or into something.
func clear() -> void:
	_state = IDLE
	pulling = false
	world.player.girl.roped = false
	_head.visible = false
	_rope.visible = false
	_mark.visible = false


## △: shoots it. Without anything to hold on to it only flies out and comes back.
func fire() -> void:
	if not held() or _state == OUT or Game.input_blocked():
		return
	if pulling:
		# She shoots again in the middle of a flight: it ends as if she had let go.
		world.player.end_pull(_own_speed(0.0))
	_look()
	_goal = _found
	_tip = _hand()
	_time = 0.0
	_state = OUT
	pulling = false
	if _goal.is_empty():
		var camera: Camera3D = world.rig.camera
		_goal = {"point": world.player.global_position + world.player.up_direction * 1.0 - camera.global_basis.z * RANGE * 0.6, "none": true}
	else:
		var way: Vector3 = _goal["point"] - world.player.global_position
		way -= world.player.up_direction * way.dot(world.player.up_direction)
		if way.length() > 0.3:
			world.player.facing = way.normalized()
	world.aiming.kick(1.2)
	Sfx.play("whoosh", -4.0, 1.7)
	Sfx.play("twang", -4.0)


## The hook is out of the gun.
func is_out() -> bool:
	return _state != IDLE


## ✕: she lets go and flies on by herself.
func let_go() -> void:
	if not pulling:
		return
	_end(_own_speed(5.5))
	world.player.girl.trick("flip")
	Sfx.play("flip", -5.0, 1.1)


## How fast she flies on without the rope: at least `least` upward.
func _own_speed(least: float) -> Vector3:
	var up: Vector3 = world.player.up_direction
	var speed: Vector3 = world.player.velocity * 0.5
	var rising := speed.dot(up)
	return speed - up * rising + up * clampf(rising, least, 9.0)


## Asked by player.gd on every step while she is pulled: how fast she flies now.
func pull(delta: float) -> Vector3:
	var player: CharacterBody3D = world.player
	_time += delta
	_follow_thing()
	var goal: Vector3 = _goal["stop"]
	var way := goal - player.global_position
	_speed = move_toward(_speed, PULL, 160.0 * delta)
	var moved: float = player.get_real_velocity().length()
	_stuck = _stuck + delta if _time > 0.1 and moved < _speed * 0.3 else 0.0
	if way.length() < maxf(0.35, _speed * delta * 1.1) or _stuck > 0.1 or _time > LONGEST:
		_arrive(way.length() < 1.6)
		return player.velocity
	return way.normalized() * minf(_speed, way.length() / delta)


## At the end of the rope.
func _arrive(there: bool) -> void:
	var player: CharacterBody3D = world.player
	var up := player.up_direction
	var way: Vector3 = player.velocity.normalized()
	var flat := (way - up * way.dot(up)).normalized()
	var kind: String = _goal["kind"]
	Sfx.play("step", -2.0, 1.2)
	if kind == "ring":
		# On and up, with a somersault.
		_end(flat * 8.5 + up * 10.5)
		player.girl.trick("flip")
		Puffs.stars(player, player.global_position + up * 0.6, up)
		Sfx.play("flip", -4.0, 1.3)
		_goal["node"].call("pulled")
	elif kind == "edge" and there:
		_end(up * 4.2 - _goal["out"] * 3.0, _goal["out"], true)
	elif kind == "wall":
		_end(up * 3.0, _goal["out"])
	else:
		_end(flat * 4.0 + up * 2.0)


func _end(speed: Vector3, wall := Vector3.ZERO, over := false) -> void:
	pulling = false
	_state = BACK
	_time = 0.0
	world.player.end_pull(speed, wall, over)


## What the hook holds on to may move: the hook and the goal move with it.
func _follow_thing() -> void:
	var thing = _goal.get("node")
	if not is_instance_valid(thing) or not _goal.has("was"):
		return
	var now: Transform3D = thing.global_transform
	if now != _goal["was"]:
		var by: Transform3D = now * (_goal["was"] as Transform3D).affine_inverse()
		_goal["point"] = by * (_goal["point"] as Vector3)
		_goal["stop"] = by * (_goal["stop"] as Vector3)
		_goal["was"] = now


func _physics_process(delta: float) -> void:
	var ready_now := held()
	_dot.visible = ready_now
	_dot.near = world.rig.aim
	if pulling and (world.player.riding or world.player.indoors or world.rocket.in_flight()):
		clear()
		world.player.girl.roped = false
	match _state:
		OUT:
			_follow_thing()
			var goal: Vector3 = _goal["point"]
			_time += delta
			_tip = _tip.move_toward(goal, SHOT * delta)
			if _tip.distance_to(goal) < 0.05 or _time > 0.6:
				_time = 0.0
				if _goal.has("none") or not ready_now:
					_state = BACK
				else:
					_state = PULLING
					pulling = true
					_stuck = 0.0
					_speed = 6.0
					world.player.begin_pull()
					Sfx.play("land", -5.0, 1.7)
		PULLING:
			_tip = _goal["point"]
		BACK:
			_time += delta
			var hand := _hand()
			_tip = _tip.move_toward(hand, SHOT * 0.8 * delta)
			if _tip.distance_to(hand) < 0.3 or _time > 0.5:
				_state = IDLE
	if ready_now:
		_look()
		if not Game.input_blocked() and Input.is_action_just_pressed("fire"):
			fire()
	else:
		_found = {}
	_dot.hooked = not _found.is_empty()
	_show_mark(delta)


# ------------------------------------------------------------ what it can hold

## Finds what she points at: {kind ("edge", "wall", "top", "ring"), point (where
## the hook holds), stop (where her feet go), out (the way the wall faces), node, was}.
func _look() -> void:
	_found = {}
	var camera: Camera3D = world.rig.camera
	var eye := camera.global_position
	var ahead := -camera.global_basis.z
	var her: Vector3 = world.player.global_position + world.player.up_direction * 0.8
	# The golden rings first.
	var best := RING_HELP
	for ring in get_tree().get_nodes_in_group("hook_ring"):
		if not ring.can_process():
			continue
		var at: Vector3 = ring.global_position
		var angle := ahead.angle_to(at - eye)
		var far := her.distance_to(at)
		if angle < best and far < RANGE * 1.15 and far > NEAREST and _clear(her, at, 0.5):
			best = angle
			var up := Planet.up(at)
			_found = {"kind": "ring", "point": at, "stop": at - up * 0.9, "out": -ahead, "node": ring, "was": ring.global_transform}
	if not _found.is_empty():
		return
	# Then what is in the middle of the picture, and what is close to it.
	var start := eye + ahead * maxf(0.0, (her - eye).dot(ahead) - 0.2)
	_found = _try(start, ahead, her, false)
	for wide: float in [0.05, 0.11]:
		for k in 8:
			if not _found.is_empty():
				return
			var a := k * TAU / 8.0 + PI * 0.5  # (the first one upward)
			var way := (ahead + (camera.global_basis.x * cos(a) + camera.global_basis.y * sin(a)) * wide).normalized()
			_found = _try(start, way, her, true)


func _try(from: Vector3, way: Vector3, her: Vector3, close: bool) -> Dictionary:
	var hit := _cast(from, from + way * (RANGE + 1.0))
	if hit.is_empty():
		return {}
	var found := _hold(hit, her, close)
	if found.is_empty() or _clear(her, found["point"], 0.35):
		return found
	# Something is in the way between her and the place: that will do, if it can be held.
	var between := _cast(her, found["point"])
	if between.is_empty():
		return {}
	found = _hold(between, her, close)
	return found if not found.is_empty() and _clear(her, found["point"], 0.35) else {}


## Can the hook hold here, and where would it take her?
func _hold(hit: Dictionary, her: Vector3, close: bool) -> Dictionary:
	var point: Vector3 = hit["position"]
	var normal: Vector3 = hit["normal"]
	var thing := hit["collider"] as Node3D
	if thing == null or thing.is_in_group("slippery") or thing.is_in_group("no_hook"):
		return {}
	var up := Planet.up(point)
	var steep := normal.dot(up)
	var far := her.distance_to(point)
	var base := {"point": point, "node": thing, "was": thing.global_transform}
	var planet: Planet = world.here.planet
	var sunken := planet.water_depth(planet.beneath(point)) > 0.3 and point.length() < planet.water_level - 0.1
	if steep > 0.6:
		if sunken or (world.here.planet.high(point) < 0.3 and (close or far < NEAREST_GROUND)) or far < NEAREST:
			return {}
		base.merge({"kind": "top", "stop": point + up * 0.25, "out": normal})
		return base if far < RANGE else {}
	var out := normal - up * steep
	if out.length() < 0.3 or steep < -0.5:
		# From below: out from under it toward her, to the nearest edge.
		out = (her - point) - up * (her - point).dot(up)
		if out.length() < 0.2:
			return {}
		out = out.normalized()
		var inside := point
		var edge := false
		for k in range(1, 10):
			var at := point + out * (EDGE_OUT * k / 9.0)
			if _cast(at - up * 0.3, at + up * 0.5).is_empty():
				edge = true
				break
			inside = at
		if not edge:
			return {}
		point = inside
	else:
		out = out.normalized()
	var top := _edge(point, out, up)
	if top != Vector3.INF:
		if her.distance_to(top) < NEAREST * 0.7 or her.distance_to(top) > RANGE:
			return {}
		base.merge({"kind": "edge", "stop": top + out * 0.42 - up * 0.15, "out": out}, true)
		base["point"] = top + out * 0.12
		return base
	if sunken or steep < -0.5 or far < NEAREST or far > RANGE:
		return {}
	base.merge({"kind": "wall", "stop": point + out * 0.3 - up * 0.6, "out": out})
	return base


## The top of the edge above a place on a wall, if there is one within
## EDGE_UP with room for her on it. Otherwise Vector3.INF.
func _edge(point: Vector3, out: Vector3, up: Vector3) -> Vector3:
	for depth: float in [0.2, 0.45]:
		var over := point - out * depth + up * EDGE_UP
		var hit := _cast(over, over - up * (EDGE_UP + 0.1))
		if hit.is_empty() or (hit["normal"] as Vector3).dot(up) < 0.75 or (hit["collider"] as Node).is_in_group("slippery"):
			continue
		var top: Vector3 = hit["position"]
		_ball.transform = Transform3D(Basis.IDENTITY, top + up * 0.6)
		_ball.exclude = [world.player.get_rid()]
		if get_world_3d().direct_space_state.intersect_shape(_ball, 1).is_empty():
			return top + out * depth
	return Vector3.INF


func _cast(from: Vector3, to: Vector3) -> Dictionary:
	_ray.from = from
	_ray.to = to
	_ray.collision_mask = 1 | 4
	_ray.exclude = [world.player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(_ray)


## Nothing is in the way from `from` to `to` (but for the last `short` metres).
func _clear(from: Vector3, to: Vector3, short: float) -> bool:
	var way := to - from
	if way.length() <= short:
		return true
	return _cast(from, to - way.normalized() * short).is_empty()


# ------------------------------------------------------------ showing it

func _hand() -> Vector3:
	return world.aiming.muzzle()


func _process(_delta: float) -> void:
	var out := _state != IDLE
	_head.visible = out
	_rope.visible = out
	var girl: Node3D = world.player.girl
	girl.hook_away = out
	if not out:
		return
	var hand := _hand()
	var way := _tip - hand
	girl.reel = way.length() * 4.0  # (the reel turns as the rope runs out)
	if way.length() < 0.05:
		_rope.visible = false
		return
	var side := way.cross(Vector3.UP if absf(way.normalized().y) < 0.9 else Vector3.RIGHT).normalized()
	var along := way.normalized()
	_rope.global_transform = Transform3D(Basis(side, way, side.cross(along)), hand + way * 0.5)
	_head.global_transform = Transform3D(Basis.looking_at(along, side), _tip)


func _show_mark(delta: float) -> void:
	_mark.visible = not _found.is_empty() and _state in [IDLE, BACK]
	if not _mark.visible:
		return
	# It faces the camera, a little in front of the place.
	var at: Vector3 = _found["point"]
	var eye: Vector3 = world.rig.camera.global_position
	var out := (eye - at).normalized()
	var side: Vector3 = world.rig.camera.global_basis.x
	side = (side - out * side.dot(out)).normalized()
	_time_shown += delta
	# As large on the screen from near and far.
	var big := clampf(at.distance_to(eye) / 9.0, 0.7, 2.4) * (1.0 + 0.08 * sin(_time_shown * 7.0))
	at += out * 0.3
	_mark.global_transform = Transform3D(Basis(side, out, side.cross(out)).rotated(out, _time_shown * 1.5).scaled(Vector3.ONE * big), at)


## The aiming dot: golden when the hook would hold.
class AimDot extends Control:
	var hooked := false
	var near := 0.0  # she is taking aim: the dot is smaller
	var _open := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		if visible:
			_open = move_toward(_open, 1.0 if hooked else 0.0, delta * 8.0)
			position = get_tree().root.get_visible_rect().size * 0.5
			queue_redraw()

	func _draw() -> void:
		var item := get_canvas_item()
		var paint := Style.PAGE.lerp(Pal.GOLD, _open)
		var dot := Ink.egg(Vector2.ZERO, Vector2.ONE * (4.5 + _open * 2.0 * (1.0 - near)))
		draw_colored_polygon(dot, paint)
		Ink.ink(item, dot, Vector2.ZERO, 2.6, Style.INK, 2)
		# Three claws that open when there is something to hold.
		for k in 3:
			var a := k * TAU / 3.0 - PI * 0.5
			var line := PackedVector2Array()
			for i in 9:
				line.append(Vector2.from_angle(a + lerpf(-0.46, 0.46, i / 8.0)) * (14.0 + _open * 5.0))
			Ink.stroke(item, line, 7.0, Style.INK, k)
			Ink.stroke(item, line, 3.2, paint, k)
