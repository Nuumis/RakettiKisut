extends Node3D
## The rowing boat of the lake. She steps in with □ from the jetty, the shore or the water, and rows:
##   left stick   go that way (she sits with her back to the bow, as one does, and looks at Tyrsky in the stern)
##   ○            pulls harder
##   □            steps ashore or onto the jetty where there is one near; out on the lake she fishes, if she has a rod
##   ✕            jumps into the water
## Every stroke gives the boat a push and it glides on until the next. When she has left it somewhere, Tyrsky, who is
## always in the stern, rows it home; and the bell of the lighthouse calls it to the islet (come_to()).
##
## lake_side.gd makes it and sets `world`, `marks` and the mooring. (player.boat is this, so that she can fish from it:
## fishing.gd reads `speed` and FISHING_BRAKE.)

const Pal := preload("res://scripts/pal.gd")
const Props := preload("res://scripts/props.gd")
const BusyCat := preload("res://scripts/busy_cat.gd")
const Clay := preload("res://scripts/clay.gd")

const FISHING_BRAKE := 25.0
## Seconds of one stroke, and the part of it in which the blades are in the water.
const STROKE := 1.42
const STROKE_FAST := 1.02
const PULL := 0.46
## How fast the pull makes it, metres per second each second, and how the water slows it down.
const PUSH := 6.4
const PUSH_FAST := 9.4
const DRAG := 0.95
const TURN := 1.75
## How far from its middle to the bank (planet.bank_distance), and to what stands in the water.
const TO_BANK := 1.55
const GIRTH := 0.72
const DEEP := 0.075
const REST := 60
const NEAR := 45.0
const GROUND := 60.0  # (home_planet.gd)

var world
var marks: Node3D
var mooring := Vector3.UP
var mooring_toward := Vector3.RIGHT
## Where the rope is tied when it lies at home.
var post := Vector3.INF
## What it must go round: [place, metres] each.
var obstacles: Array = []
## Places on the jetties where she can step out: directions.
var landings: Array[Vector3] = []

var dir := Vector3.UP
var heading := Vector3.RIGHT
var speed := 0.0
var cat: Node3D
## The other boat: they do not go through each other.
var other: Node3D

var _hull: Node3D
var _seat: Node3D
var _oars: Array[Node3D] = []
var _rope: Node3D
var _who: CharacterBody3D
var _boarded_at := -REST
var _time := randf() * 10.0
var _beat := 1.0            # how far the stroke is, 0 to 1; 1: the oars rest
var _strength := [0.0, 0.0] # how hard the left and the right oar pull (seen from the bow end: -X and +X)
var _fast := false
var _caught := false
var _nod := 0.0
var _nodding := 0.0
var _roll := 0.0
var _rolling := 0.0
var _goal := Vector3.ZERO
var _alone := 0.0
var _stopped := 0.0
var _ashore := Vector3.ZERO
var _look := 0
var _wish := Vector3.ZERO


func _ready() -> void:
	process_physics_priority = -10  # (it moves before she does, as she sits in it)
	add_to_group("interactable")
	_build()
	moor()


## What it is made of. (The canoe is another: canoe.gd.)
func _build() -> void:
	_hull = Node3D.new()
	add_child(_hull)
	_hull.add_child(Props.make("rowing_boat", {}, {"rests": false, "solid": false}))
	var where: Dictionary = Clay.mesh("prop_rowing_boat").get_meta("marks")
	for k in 2:
		var lock := Node3D.new()
		var at: Array = where["oar%d" % k]
		lock.position = Vector3(at[0], at[1], at[2])
		_hull.add_child(lock)
		lock.add_child(Props.make("oar"))
		_oars.append(lock)
	_seat = Node3D.new()
	_seat.position = Vector3(0.0, float(where["seat0"][1]) - 0.0, float(where["seat0"][2]) + 0.03)
	_seat.rotation.y = PI
	_hull.add_child(_seat)
	var stern := Node3D.new()
	stern.position = Vector3(0.0, where["seat1"][1], where["seat1"][2])
	_hull.add_child(stern)
	cat = BusyCat.place(world, Vector3.ZERO, Vector3.ZERO, {"name": "Tyrsky", "seat": stern, "moves": true, "size": 0.86, "greets": false, "pet": false, "gear": "scarf_leaf",
			"coat": {"build": "kitten", "fur": Pal.GINGER, "belly": Pal.WHITE, "socks": Pal.WHITE, "sock_height": 0.5, "bib": 0.8, "blaze": 1.0, "tail_tip": Pal.WHITE}, "also": ["sit", "wash", "wave"]})
	var solid := StaticBody3D.new()
	solid.collision_layer = 4
	solid.collision_mask = 0
	for box: Array in [[Vector3(1.0, 0.46, 2.0), Vector3(0.0, 0.15, 0.1)], [Vector3(0.5, 0.5, 0.6), Vector3(0.0, 0.16, -1.05)]]:
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = box[0]
		shape.position = box[1]
		solid.add_child(shape)
	add_child(solid)


## At home, tied to its post.
func moor() -> void:
	dir = mooring
	heading = (mooring_toward - dir * mooring_toward.dot(dir)).normalized()
	speed = 0.0
	_goal = Vector3.ZERO
	_float(0.0)


func is_ridden() -> bool:
	return _who != null


func at_home() -> bool:
	return world.planet.arc(dir, mooring) < 0.5


## Tyrsky brings it as near to this place as the water goes.
func come_to(place: Vector3) -> void:
	if not is_ridden():
		_goal = place
		_alone = 0.0
		_stopped = 0.0


func reach_distance(from: Vector3) -> float:
	if is_ridden():
		return 0.1 if _rested() and _ashore != Vector3.ZERO and not world.fishing.is_active() else INF
	var at := to_local(from)
	return maxf(0.12, Vector3(maxf(absf(at.x) - 0.5, 0.0), at.y * 0.5, maxf(absf(at.z) - 1.1, 0.0)).length() * 0.6 - 0.1)  # (nearer than the water she could fish in: fishing.gd offers itself from 1.2)


func prompt() -> String:
	return "[E]  Nouse maihin" if is_ridden() else "[E]  Soutamaan"


func _rested() -> bool:
	return Engine.get_physics_frames() - _boarded_at >= REST


func interact(who: Node) -> void:
	if is_ridden():
		if _rested() and _ashore != Vector3.ZERO:
			_step_out()
		return
	_who = who
	_boarded_at = Engine.get_physics_frames()
	_goal = Vector3.ZERO
	_alone = 0.0
	_beat = 1.0
	var side: float = signf((who.global_position - global_position).dot(global_basis.x))
	_rolling += 0.9 * side
	_who.board(_seat)
	_who.boat = self
	_who.girl.pose_as(_rowing, 0.3)
	world.rig.glide_to(_seat.global_position + dir * 0.95)
	marks.ring(_on_water(dir), 1.6, 1.6)
	Sfx.play("plop", -8.0, 0.7)
	Sfx.play("wood", -14.0, 0.8)


func _step_out() -> void:
	var to := _ashore
	var who := _let_go()
	who.leave(to, to + (to - dir) * 3.0)
	for place in landings:
		if place == to:
			who.global_position = to * (float(world.planet.water_level) + 0.36)
	world.rig.glide_to(who.global_position + to * 0.95)
	_rolling += 0.7
	marks.ring(_on_water(dir), 1.3, 1.4)
	Sfx.play("step")


func _let_go() -> CharacterBody3D:
	var who := _who
	_who = null
	who.girl.pose_as()
	if who.boat == self:
		who.boat = null
	return who


func _on_water(at: Vector3) -> Vector3:
	return at * (float(world.planet.water_level) + float(world.planet.swell(at)))


func _physics_process(delta: float) -> void:
	var near: bool = world.player.global_position.distance_squared_to(global_position) < NEAR * NEAR
	if not near and not is_ridden():
		if _goal != Vector3.ZERO or not at_home():
			moor()  # (nobody sees it)
		return
	_time += delta
	_wish = Vector3.ZERO
	if is_ridden() and _who.boat != self:
		_let_go()  # something else took her away
	if is_ridden():
		_wish = _steering()
		_look += 1
		if _look % 6 == 0:
			_ashore = _landing()
		if not Game.input_blocked() and not world.fishing.is_active() and Input.is_action_just_pressed("jump"):
			_jump()
	else:
		_wish = _homeward(delta)
	_row(_wish, delta)
	_float(delta)


## ✕: over the side, with a splash.
func _jump() -> void:
	var who := _let_go()
	var side := heading.cross(dir)
	who.global_position += side * 0.8 + dir * 0.35
	who.launch(dir * 4.8 + heading * speed * 0.6 + side * 3.6)
	_rolling -= 1.6
	Sfx.play("jump", -4.0)


func _steering() -> Vector3:
	if Game.input_blocked():
		return Vector3.ZERO
	var stick := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var wish := Vector3.ZERO
	if stick.length() > 0.08:
		var forward: Vector3 = world.rig.forward(dir)
		wish = forward.cross(dir) * stick.x - forward * stick.y
	_fast = Input.is_action_pressed("run")
	var fishing: Node = world.fishing
	if fishing.is_active():
		if wish != Vector3.ZERO and fishing.lets_go(wish, get_physics_process_delta_time()):
			fishing.stop()
		if fishing.is_active():
			return Vector3.ZERO
	return wish


## Nobody rows: after a while the kitten does, back home or to where the bell called it.
func _homeward(delta: float) -> Vector3:
	_fast = false
	if _goal == Vector3.ZERO:
		if at_home():
			_alone = 0.0
			return Vector3.ZERO
		_alone += delta
		var away: float = world.planet.arc(dir, world.player.global_position.normalized())
		if _alone > 14.0 and away > 5.0 or _alone > 60.0:
			_goal = mooring
			_alone = 0.0
		return Vector3.ZERO
	var far: float = world.planet.arc(dir, _goal)
	if _goal == mooring and far < 1.3:
		# The last metre: it is drawn in by its rope.
		var to := (mooring_toward - dir * mooring_toward.dot(dir)).normalized()
		heading = heading.slerp(to, 1.0 - exp(-1.6 * delta)).normalized() if heading.dot(to) > -0.95 else heading.rotated(dir, delta)
		dir = dir.slerp(mooring, 1.0 - exp(-1.4 * delta)).normalized()
		speed = move_toward(speed, 0.0, 3.0 * delta)
		if far < 0.08:
			_goal = Vector3.ZERO
		return Vector3.ZERO
	_alone += delta
	_stopped = _stopped + delta if speed < 0.55 else 0.0
	if _alone > 45.0 or _stopped > 3.0 and far < 9.0 and _goal != mooring or (_goal != mooring and _room(dir.slerp(_goal, clampf(1.2 / far, 0.0, 1.0)).normalized()) < -0.2 and far < 7.5):
		# As near as it gets. (Or it is stuck, and gives up.)
		_goal = Vector3.ZERO
		_alone = 0.0
		return Vector3.ZERO
	var wish := (_goal - dir * _goal.dot(dir)).normalized()
	# Round the islet: along it, on the side that is nearer to the goal.
	var islet: Vector3 = world.village(world.ISLET_AT)
	var in_: Vector3 = (islet - dir * islet.dot(dir)).normalized()
	if _goal == mooring and world.planet.arc(dir, islet) < 6.5 and wish.dot(in_) > 0.35:
		var along := in_.cross(dir)
		wish = (along if along.dot(wish) >= 0.0 else -along) - in_ * 0.15
	return wish.normalized() * 0.8


# ------------------------------------------------------------ rowing

func _row(wish: Vector3, delta: float) -> void:
	var angle := 0.0
	var strength := minf(wish.length(), 1.0)
	if strength > 0.05:
		angle = heading.signed_angle_to(wish.normalized(), dir)
	# A new stroke begins only when the last is done, but the first one at once.
	if _beat >= 1.0 and strength > 0.05:
		_beat = 0.0
		_caught = false
		# Straight on both pull; to turn, the outer one does, and the inner one holds or backs.
		var turn := clampf(angle * 0.9, -1.0, 1.0)  # + is to the left, seen from above
		_strength = [1.0 - maxf(turn, 0.0) * 1.35, 1.0 - maxf(-turn, 0.0) * 1.35]
	var pull := 0.0
	if _beat < 1.0:
		var was := _beat
		_beat += delta / (STROKE_FAST if _fast else STROKE)
		if not _caught and _beat > 0.08:
			_caught = true
			_nodding -= 0.35
			for k in 2:
				marks.ring(_blade(k), 0.35, 0.8)
			Sfx.play("plop", -21.0, randf_range(0.55, 0.68))
			Sfx.play("creak", -25.0, randf_range(1.1, 1.35))
		if _beat < PULL:
			pull = sin(_beat / PULL * PI)
		elif was < PULL:
			for k in 2:
				var at := _blade(k)
				marks.ring(at, 0.55, 1.5)
				marks.drop(at + dir * 0.05, dir * randf_range(0.8, 1.3) - heading * 0.8, 0.02, 0.5)
	if strength > 0.05:
		var most := TURN * (0.45 + 0.75 * pull)
		heading = heading.rotated(dir, clampf(angle * 2.4, -most, most) * delta).normalized()
	speed += pull * (PUSH_FAST if _fast else PUSH) * delta * strength * maxf(0.15, cos(angle))
	var fishing: bool = is_ridden() and world.fishing.is_active()
	speed *= exp(-(DRAG + (3.5 if strength < 0.05 and is_ridden() and _near_goal() else 0.0)) * delta)
	if fishing:
		speed = move_toward(speed, 0.0, FISHING_BRAKE * delta)
	_glide(delta)


func _glide(delta: float) -> void:
	var step := speed / GROUND * delta
	var before := dir
	dir = (dir * cos(step) + heading * sin(step)).normalized()
	_keep_clear()
	heading = (heading - dir * heading.dot(dir)).normalized()
	if speed > 0.4:
		speed = minf(speed, maxf(0.35, before.angle_to(dir) * GROUND / delta + 0.25))


func _near_goal() -> bool:
	return _ashore != Vector3.ZERO


## The end of the blade number k, on the water.
func _blade(k: int) -> Vector3:
	return _on_water((_oars[k].global_transform * Vector3(0.0, 0.0, -0.80)).normalized())


## How many metres there are between it and the nearest thing; below zero it touches.
func _room(at: Vector3) -> float:
	var least: float = -world.planet.bank_distance(at) - TO_BANK
	for thing: Array in obstacles:
		least = minf(least, at.angle_to(thing[0]) * GROUND - float(thing[1]) - GIRTH)
	if other != null:
		least = minf(least, at.angle_to(other.dir) * GROUND - 1.9)
	return least


func _keep_clear() -> void:
	if _goal == mooring and world.planet.arc(dir, mooring) < 1.5:
		return
	for turn in 3:
		var room := _room(dir)
		if room >= 0.0:
			return
		var x := dir.cross(heading).normalized()
		var e := 0.25 / GROUND
		var slope := heading * (_room((dir + heading * e).normalized()) - _room((dir - heading * e).normalized())) \
				+ x * (_room((dir + x * e).normalized()) - _room((dir - x * e).normalized()))
		if slope.length() < 0.001:
			return
		dir = (dir + slope.normalized() * minf(-room + 0.01, 0.4) / GROUND).normalized()


## Where she could step out here: on a jetty, or on dry land; ZERO if there is nothing near.
func _landing() -> Vector3:
	var best := Vector3.ZERO
	var least := 2.6
	for place in landings:
		var far: float = world.planet.arc(dir, place)
		if far < least:
			least = far
			best = place
	if best != Vector3.ZERO or world.planet.bank_distance(dir) < -3.4:
		return best
	for k in 12:
		var way := heading.rotated(dir, k * TAU / 12.0)
		for metres: float in [1.9, 2.4, 2.9]:
			var at: Vector3 = (dir + way * metres / GROUND).normalized()
			if metres < least and world.planet.water_depth(at) < 0.12 and not world.is_taken(at):
				least = metres
				best = at
	return best


# ------------------------------------------------------------ how it looks

## From 0 to 1 and what she does in between: -1 leaning to the stern with her arms out (the blades far
## toward the bow), 1 leaning back with the oars at her chest. And how deep the blades are: 1 in the water, -1 over it.
func _swing() -> Vector2:
	if _beat >= 1.0:
		return Vector2(-0.35, -0.45)
	if _beat < PULL:
		var p := _beat / PULL
		return Vector2(lerpf(-1.0, 1.0, smoothstep(0.0, 1.0, p)), smoothstep(0.0, 0.16, p) * (1.0 - smoothstep(0.88, 1.0, p)) * 1.6 - 0.6)
	var q := (_beat - PULL) / (1.0 - PULL)
	return Vector2(lerpf(1.0, -1.0, smoothstep(0.05, 0.95, q)), -0.6 - 0.4 * sin(q * PI))


var _reach := -0.35
var _dip := -0.45


func _float(delta: float) -> void:
	var planet: Node3D = world.planet
	_nodding += (-_nod * 26.0 - _nodding * 2.6) * delta
	_nod += _nodding * delta
	_rolling += (-_roll * 24.0 - _rolling * 2.2) * delta
	_roll = clampf(_roll + _rolling * delta, -0.3, 0.3)
	var bob: float = sin(_time * 1.5) * 0.010 + planet.swell(dir)
	transform = Transform3D(Basis.looking_at(heading, dir), dir * (float(planet.water_level) - DEEP + bob))
	_hull.rotation = Vector3(sin(_time * 1.2) * 0.012 + _nod * 0.12 + speed * 0.005, 0.0, sin(_time * 0.95 + 1.0) * 0.020 + _roll)
	_move_oars(delta)


func _move_oars(delta: float) -> void:
	var now := _swing()
	var k := 1.0 - exp(-(24.0 if _beat < 1.0 else 5.0) * delta)
	_reach = lerpf(_reach, now.x, k)
	_dip = lerpf(_dip, now.y, k)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		# -Z of an oar is where its blade is: out over the side, toward the bow at the catch.
		var sweep := lerpf(-0.78, 0.62, (_reach * float(_strength[i]) + 1.0) * 0.5)
		var out := Vector3(side * cos(sweep), 0.0, sin(sweep))
		var low := lerpf(-0.06, 0.27, (_dip + 1.0) * 0.5)
		out = (out * cos(low) + Vector3.DOWN * sin(low)).normalized()
		var flat := (1.0 - clampf(_dip * 2.0 + 0.6, 0.0, 1.0)) * 1.35 * side
		_oars[i].transform = Transform3D(Basis.looking_at(out, Vector3.UP).rotated(out, flat), _oars[i].position)


## How she sits and pulls: girl.pose_as().
func _rowing(_t: float, _girl: Node3D) -> Dictionary:
	if is_ridden() and world.fishing.is_active():
		return {}
	var p := (_reach + 1.0) * 0.5
	var lift := 0.10 * clampf(-_dip, 0.0, 1.0)
	var arm := lerpf(1.62, 0.86, p) - lift
	var elbow := lerpf(0.10, 1.35, smoothstep(0.35, 1.0, p))
	return {"pose": [1.30, 1.30, 0.62, 0.62, arm, arm, 0.16 + 0.22 * p, 0.16 + 0.22 * p, elbow, elbow, 0.10, lerpf(-0.42, 0.26, smoothstep(0.0, 0.75, p))],
			"head": Vector3(lerpf(0.20, -0.02, p), 0.0, 0.0), "tail": 0.3}
