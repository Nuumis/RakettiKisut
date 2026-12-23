extends CharacterBody3D
## A leather ball that rolls on the round ground, bounces, floats and spins, and that she
## moves by running into it. It is moved here and not by the physics engine: so it rolls
## softly over the hills, and it can be made to behave in a game (scripts/games/football.gd).
##
##   var ball := Ball.new(); ball.world = world; add_child(ball); ball.put(point)
##   ball.kick(speed)        gives it this speed (Vector3, metres per second)
##   ball.nets               goals (goal.gd) whose nets catch it
##
## Something that wants it for itself (a cat that carries it) sets `held`.

signal bounced(speed: float, off: Node)
## Somebody has touched it: "her", "her kick", or what the caller of kick() said.
signal touched(by: String)

const Planet := preload("res://scripts/planet.gd")
const Pal := preload("res://scripts/pal.gd")
const Puffs := preload("res://scripts/puffs.gd")
const SHADER := preload("res://shaders/game_ball.gdshader")

const RADIUS := 0.155
const GRAVITY := 14.0
## How much of its speed it keeps when it bounces: on grass, and off wood and walls.
const GRASS := 0.56
const WOOD := 0.6
## How rolling slows it down: always this much, and this much for each metre per second.
const DRAG := 0.85
const GRASS_DRAG := 0.58
## It lies this deep in the water, as a part of its radius.
const FLOATS := 0.35
## Bodies are on the layer of the ground (1) or on that of things one can see through (4).
const SOLID := 1 | 4
const LAYER := 16
## She touches it when it is this near to the line through the middle of her.
const HER_SIZE := 0.20

## Set before it is added.
var world

## Goals with nets.
var nets: Array = []
var held := false
var on_ground := false
var in_water := false
## How fast it turns round its middle, in radians per second.
var spin := Vector3.ZERO
## Seconds since she touched it, and since anybody did, and how many times it has been touched.
var since_her := 100.0
var since_touch := 100.0
var touches := 0
## False: she runs through it (while a cat keeps it).
var for_her := true

var _look: MeshInstance3D
var _holder: Node3D
var _squash := 0.0
var _squash_speed := 0.0
var _squash_way := Vector3.UP
var _last := Vector3.ZERO
var _quiet := 0.0


func _ready() -> void:
	collision_layer = LAYER
	collision_mask = SOLID
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	shape.shape.radius = RADIUS
	add_child(shape)
	add_collision_exception_with(world.planet)  # (the ground is worked out exactly)
	_holder = Node3D.new()
	add_child(_holder)
	_look = looks()
	_holder.add_child(_look)
	_last = global_position


## What it looks like, for other places that need a football.
static func looks(size := RADIUS) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 24
	mesh.rings = 12
	node.mesh = mesh
	node.material_override = _paint()
	node.scale = Vector3.ONE * size
	return node


static var _paints: ShaderMaterial


static func _paint() -> ShaderMaterial:
	if _paints != null:
		return _paints
	var g := (1.0 + sqrt(5.0)) / 2.0
	var five := PackedVector3Array()
	for a: float in [-1.0, 1.0]:
		for b: float in [-g, g]:
			five.append_array([Vector3(0.0, a, b), Vector3(a, b, 0.0), Vector3(b, 0.0, a)])
	var six := PackedVector3Array()
	for i in 12:
		for j in range(i + 1, 12):
			for k in range(j + 1, 12):
				if maxf(five[i].distance_to(five[j]), maxf(five[j].distance_to(five[k]), five[i].distance_to(five[k]))) < 2.1:
					six.append((five[i] + five[j] + five[k]).normalized())
	for i in 12:
		five[i] = five[i].normalized()
	_paints = ShaderMaterial.new()
	_paints.shader = SHADER
	_paints.set_shader_parameter(&"five", five)
	_paints.set_shader_parameter(&"six", six)
	for part: Array in [["pale", Pal.WHITE], ["dark", [Color("7a5340"), Color("543629")]], ["seam", [Color("d2b176"), Color("a58550")]]]:
		_paints.set_shader_parameter(StringName(part[0] + "_lit"), part[1][0])
		_paints.set_shader_parameter(StringName(part[0] + "_shade"), part[1][1])
	return _paints


## Puts it at `point`, still.
func put(point: Vector3) -> void:
	global_position = point
	velocity = Vector3.ZERO
	spin = Vector3.ZERO
	_last = point
	on_ground = false


## Lies on the ground at `dir`.
func put_down(dir: Vector3) -> void:
	put(world.planet.ground_point(dir) + dir.normalized() * RADIUS)


func kick(speed: Vector3, by := "") -> void:
	velocity = speed
	on_ground = false
	press(speed.normalized() if speed.length() > 0.1 else Vector3.UP, clampf(speed.length() / 14.0, 0.0, 1.0) * 0.4)
	_touch(by)


func _touch(by: String) -> void:
	since_touch = 0.0
	if by.begins_with("her"):
		since_her = 0.0
	touches += 1
	touched.emit(by)


## Presses it flat for a moment, along `way`.
func press(way: Vector3, how_much: float) -> void:
	_squash_way = way
	_squash_speed = maxf(_squash_speed, how_much * 24.0)


func up() -> Vector3:
	return global_position.normalized()


func height() -> float:
	return global_position.length() - world.planet.height(global_position.normalized()) - RADIUS


## Where on the ground it would stop if it rolled on with this speed, in metres from here.
static func roll_length(speed: float) -> float:
	return speed / GRASS_DRAG - DRAG / (GRASS_DRAG * GRASS_DRAG) * log(1.0 + speed * GRASS_DRAG / DRAG)


## How fast it must be sent off to stop after this many metres.
static func speed_for(metres: float) -> float:
	var low := 0.0
	var high := 30.0
	for i in 18:
		var mid := (low + high) * 0.5
		if roll_length(mid) < metres:
			low = mid
		else:
			high = mid
	return low


func _physics_process(delta: float) -> void:
	since_her += delta
	since_touch += delta
	_quiet = maxf(0.0, _quiet - delta)
	if not held:
		_roll(delta)
		if for_her:
			_meet_her()
	else:
		on_ground = false


func _process(delta: float) -> void:
	# The skin springs back. (In small steps, or a slow computer would shake it to pieces.)
	var steps := ceili(minf(delta, 0.1) / 0.012)
	for i in steps:
		_squash_speed += (-520.0 * _squash - 16.0 * _squash_speed) * minf(delta, 0.1) / steps
		_squash = clampf(_squash + _squash_speed * minf(delta, 0.1) / steps, -0.16, 0.34)
	if absf(_squash) > 0.002 or absf(_squash_speed) > 0.05:
		var a := global_basis.inverse() * _squash_way
		var along := 1.0 - _squash
		var wide := 1.0 + _squash * 0.45
		var pressed := Basis()
		for k in 3:
			var e := Vector3.ZERO
			e[k] = 1.0
			pressed[k] = e * wide + a * a[k] * (along - wide)
		_holder.basis = pressed
	else:
		_holder.basis = Basis()
	if spin.length_squared() > 0.0001:
		_look.basis = (Basis(spin.normalized(), spin.length() * delta) * _look.basis.orthonormalized()).scaled_local(Vector3.ONE * RADIUS)


func _roll(delta: float) -> void:
	var planet: Planet = world.planet
	var out := up()
	var wave := planet.swell(out)
	var surface := planet.water_level + wave
	var far := global_position.length()
	in_water = far < surface + RADIUS and planet.is_water(out)
	if on_ground and velocity.length_squared() < 0.0009 and not in_water:
		velocity = Vector3.ZERO
		spin = Vector3.ZERO
		return
	velocity -= out * GRAVITY * delta
	if in_water:
		var under := clampf((surface + RADIUS * (1.0 - FLOATS * 2.0) - far) / RADIUS, 0.0, 2.0)
		velocity += out * GRAVITY * minf(under, 1.6) * 1.0 * delta * 1.35
		var climbing := velocity.dot(out)
		var flat := velocity - out * climbing
		velocity = flat * exp(-0.9 * delta) + out * climbing * exp(-5.0 * delta)
		# Small waves carry it to the nearest shore in the end.
		if flat.length() < 0.6:
			velocity += _shoreward(out) * 0.35 * delta
	for net in nets:
		net.slow(self, delta)

	_last = global_position
	var hit := move_and_collide(velocity * delta)
	if hit != null:
		_bounce(hit)

	out = up()
	on_ground = false
	var over: float = global_position.length() - planet.height(out) - RADIUS
	if over < 0.006:
		var slope := _slope(out)
		if over < 0.0:
			global_position -= out * over
		var into := velocity.dot(slope)
		if into < -0.95 and not in_water:
			velocity -= slope * into * (1.0 + GRASS)
			velocity *= 0.985
			_knock(-into, null, slope)
			# It begins to turn as it touches the grass.
			spin = spin.lerp(slope.cross(velocity) / RADIUS, 0.6)
		else:
			velocity -= slope * minf(into, 0.0)
			on_ground = true
			var speed := velocity.length()
			if speed > 0.0001:
				velocity *= maxf(0.0, speed - (DRAG + GRASS_DRAG * speed) * delta) / speed
			spin = slope.cross(velocity) / RADIUS
	elif hit != null and hit.get_normal().dot(out) > 0.6:
		on_ground = true   # (on a deck, a step, a roof)
		velocity *= exp(-0.8 * delta)
		spin = out.cross(velocity) / RADIUS
	elif in_water:
		spin *= exp(-1.5 * delta)


func _bounce(hit: KinematicCollision3D) -> void:
	var n := hit.get_normal()
	var into := velocity.dot(n)
	if into >= 0.0:
		return
	var off := hit.get_collider() as Node
	if n.dot(up()) > 0.6 and into > -0.9:
		velocity -= n * into
	else:
		velocity -= n * into * (1.0 + WOOD)
		_knock(-into, off, n)
	move_and_collide(hit.get_remainder().slide(n))


func _knock(speed: float, off: Node, way: Vector3) -> void:
	if speed > 1.2:
		press(way, clampf(speed / 13.0, 0.05, 0.8))
	if _quiet <= 0.0 and speed > 0.9:
		_quiet = 0.07
		bounced.emit(speed, off)


## The slope of the ground at `dir`: the way straight out of it.
func _slope(dir: Vector3) -> Vector3:
	var planet: Planet = world.planet
	var a := dir.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	var b := dir.cross(a)
	const STEP := 0.12
	var turn := STEP / planet.ground_radius
	var here := planet.height(dir)
	var by_a := (planet.height((dir + a * turn).normalized()) - here) / STEP
	var by_b := (planet.height((dir + b * turn).normalized()) - here) / STEP
	return (dir - a * by_a - b * by_b).normalized()


## Along the water toward the nearest bank.
func _shoreward(dir: Vector3) -> Vector3:
	var planet: Planet = world.planet
	var best := Vector3.ZERO
	var nearest := planet.bank_distance(dir)
	var a := dir.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	for k in 8:
		var way := a.rotated(dir, k * TAU / 8.0)
		var there := planet.bank_distance((dir + way * (1.0 / planet.ground_radius)).normalized())
		if there > nearest:
			nearest = there
			best = way
	return best


# ------------------------------------------------------------ her

## She is a soft post that walks: at her feet the ball is pushed along in front of her, on
## her head or her chest it bounces, and when she stands still she stops it.
func _meet_her() -> void:
	var player: CharacterBody3D = world.player
	if player.riding or player.indoors or not player.visible:
		return
	var out := up()
	var to := global_position - player.global_position
	var high := to.dot(out)
	if high < -0.1 or high > 1.12 + RADIUS:
		return
	var flat := to - out * high
	var away := flat.length()
	if away > HER_SIZE + RADIUS:
		return
	var way: Vector3 = flat / away if away > 0.02 else player.facing
	var hers: Vector3 = player.velocity - out * player.velocity.dot(out)
	var pace := hers.length()
	var meeting := (velocity - hers).dot(way)
	# Never inside her.
	global_position += way * (HER_SIZE + RADIUS - away)
	if meeting >= 0.05:
		return
	if high < 0.52:
		if pace > 0.9 and hers.dot(way) > 0.25 * pace:
			# On the run: a touch of the foot. It goes more where she is going than where it was struck.
			var ahead := (way * 0.32 + hers / pace * 0.68).normalized()
			velocity = ahead * (pace * 1.20 + 0.75) + out * minf(pace * 0.09, 0.8)
			on_ground = false
			press(ahead, clampf(pace / 9.0, 0.1, 0.6) * 0.5)
			_touch("her")
		else:
			# She stands: the ball stops at her feet.
			velocity -= way * velocity.dot(way) * 1.12
			velocity *= 0.35
			if -meeting > 0.8:
				_touch("her stop")
	else:
		velocity -= way * meeting * 1.45
		if high > 0.78:
			velocity += out * (2.2 + maxf(0.0, player.velocity.dot(out)) * 0.7) + player.facing * 1.4
		press(way, 0.4)
		_touch("her head" if high > 0.78 else "her stop")
