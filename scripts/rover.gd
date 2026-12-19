extends CharacterBody3D
## Her rover (mönkijä): a little open car with big wheels, lamps for eyes and
## cat's ears. She gets its remote control from Bipsu on Mars (mars_quest.gd).
## With that chosen in the action bar, △ calls the rover on any planet: it
## comes down under a parachute right beside her. Then:
##   □            get in, and out again
##   left stick   drive that way, just as when walking
##   ○            faster
##   ✕            hop
##   △            toot (with the remote control chosen)
## It floats, so water does not stop it. It has no fuel and cannot break.
##
## Her own dirt bike (my_bike.gd) is made of this too, and changes a few things.
##
## space.gd makes one and sets `space` to itself. When she flies to another
## planet it is put away until she calls it again.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Planet := preload("res://scripts/planet.gd")
const Critter := preload("res://scripts/critter.gd")

const BRAKE := 14.0
## On water it is slower.
const FLOATING := 0.45
const GRAVITY := 19.0
## Water deeper than this lifts it, and this much of it is then under the surface.
const FLOAT_DEPTH := 0.45
## It comes down from this high, this fast, in metres (per second).
const DROP_FROM := 7.0
const DROP_SPEED := 4.2
## A child taps □ many times: for this many physics steps after she has got in
## or out the same button does nothing here.
const REST := 45
const WHEEL := 0.34

## Its name, for the row of buttons on the screen and the group it is in.
var kind := "rover"
## How fast it goes, and with ○; how fast it speeds up and turns (radians per second).
var cruise := 8.0
var fast := 13.0
var accel := 9.0
var turn_rate := 3.0
var hop := 6.6
## The ball it rolls on, as far as bumping into things goes.
var girth := 0.72
## How well it sticks to the ground where that falls away under it.
var hold := 0.45
## What it says: in the house, when she sits on something else, when there is no room, and to get in.
var words := {"inside": "Mönkijä ei mahdu sisälle. Kutsu se ulkona!", "busy": "Nouse ensin pois kyydistä!",
		"full": "Täällä ei ole tilaa mönkijälle. Kokeile vähän kauempana!", "get_in": "[E]  Hyppää mönkijään"}

## Set by space.gd.
var space

## True while it stands (or drives, or comes down) somewhere.
var out := false
var heading := Vector3.FORWARD
var speed := 0.0

var _who: CharacterBody3D
var _shell: Node3D
var _seat: Node3D
var _wheels: Array[Node3D] = []
var _steering: Array[Node3D] = []
var _chute: Node3D
var _dust: CPUParticles3D
var _high := 0.0         # how far above the ground it still is, coming down
var _normal := Vector3.UP
var _rising := 0.0
var _air := 0.0
var _squash := 0.0
var _turning := 0.0
var _rolled := 0.0
var _boarded_at := -REST
var _push := Vector3.ZERO
var _chug := 0.0
var _since_splash := 0.0


func _ready() -> void:
	process_physics_priority = -1  # it moves before she does, as she sits in it
	add_to_group("interactable")
	add_to_group("ride")
	add_to_group(kind)
	collision_mask = 1 | 4
	floor_snap_length = hold
	floor_max_angle = deg_to_rad(52.0)
	floor_constant_speed = true
	wall_min_slide_angle = 0.0
	var ball := SphereShape3D.new()
	ball.radius = girth
	var shape := CollisionShape3D.new()
	shape.shape = ball
	shape.position = Vector3(0.0, girth, 0.0)
	add_child(shape)
	_make()
	_build_chute()
	_build_dust()
	put_away()


## Its shape, its seat and its wheels.
func _make() -> void:
	_shell = model()
	add_child(_shell)
	_seat = Build.pivot(_shell, Vector3(0.0, 0.62, 0.22))
	for k in 4:
		_wheels.append(_shell.get_node("Wheel%d/Spin" % k))
	_steering = [_shell.get_node("Wheel0"), _shell.get_node("Wheel1")]


func put_away() -> void:
	if _who != null:
		_let_go()
	out = false
	visible = false
	collision_layer = 0
	set_physics_process(false)


func is_ridden() -> bool:
	return _who != null


# ------------------------------------------------------------ calling it

## △ at the wheel: it toots.
func show_off() -> void:
	Sfx.play("whistle", -5.0, 1.45)
	for cat in get_tree().get_nodes_in_group("hears_toots"):
		cat.call("hear_toot", global_position)


## △ with the remote control.
func call_here() -> void:
	var player = space.player
	if is_ridden():
		return
	if player.indoors:
		_refuse(words["inside"])
		return
	if player.riding or space.sled != null or space.rocket.in_flight():
		_refuse(words["busy"])
		return
	var planet: Planet = space.here.planet
	var ahead: Vector3 = (player.global_position + player.facing * 3.0).normalized()
	var spot := Vector3.ZERO
	if planet.water_depth(ahead) > FLOAT_DEPTH and player.swimming:
		spot = ahead
	else:
		collision_layer = 0  # (its old place does not count as taken)
		spot = space.open_ground(ahead, 1.15, 14.0, false, player.global_position)
	if spot == Vector3.ZERO:
		_refuse(words["full"])
		collision_layer = 1 if out else 0
		return
	Sfx.play("blip", -2.0, 1.5)
	arrive(spot, player.facing, DROP_FROM)


func _refuse(why: String) -> void:
	Sfx.play("nope")
	Game.toast.emit(why)


## Puts it at `dir`, pointing along `ahead`, `high` metres up with the parachute open.
func arrive(dir: Vector3, ahead: Vector3, high: float) -> void:
	out = true
	visible = true
	collision_layer = 1
	set_physics_process(true)
	var up := _up_there(dir)
	heading = (ahead - up * ahead.dot(up)).normalized()
	if not heading.is_normalized():
		heading = up.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	speed = 0.0
	velocity = Vector3.ZERO
	_rising = 0.0
	_air = 0.0
	_push = Vector3.ZERO
	_high = high
	_chute.visible = high > 0.0
	_chute.scale = Vector3.ONE
	_normal = up
	global_position = _ground(dir) + up * high
	_pose(0.0)


## Which way is up on the ground at `dir`.
func _up_there(dir: Vector3) -> Vector3:
	return space.here.planet.up_at(space.here.planet.ground_point(dir))


## Where it stands at `dir`: on the ground, or floating.
func _ground(dir: Vector3) -> Vector3:
	var planet: Planet = space.here.planet
	if planet.water_depth(dir) > FLOAT_DEPTH:
		return dir * (planet.water_level - FLOAT_DEPTH + planet.swell(dir))
	return planet.ground_point(dir)


# ------------------------------------------------------------ getting in and out

func reach_distance(from: Vector3) -> float:
	if not out or _high > 0.0:
		return INF
	if is_ridden():
		return 0.05
	if Engine.get_physics_frames() - _boarded_at < REST:
		return INF
	return maxf(0.2, from.distance_to(global_position) - 1.1)


func prompt() -> String:
	if not is_ridden():
		return words["get_in"]
	# (Not over the view while she drives; the line at the bottom tells it too.)
	return "[E]  Nouse pois" if _rested() and speed < 1.0 else ""


func _rested() -> bool:
	return Engine.get_physics_frames() - _boarded_at >= REST


func interact(who: Node) -> void:
	if not _rested():
		return
	_boarded_at = Engine.get_physics_frames()
	if is_ridden():
		_step_out()
		return
	_who = who as CharacterBody3D
	speed = 0.0
	set_physics_process(true)  # (it may have been parked)
	_who.board(_seat)
	space.rig.let_through(get_rid(), true)
	space.rig.glide_to(_seat.global_position + Planet.up(global_position) * 0.95)
	_guide(kind)
	Sfx.play("chug", -4.0, 1.2)
	_got_in()


func _got_in() -> void:
	pass


func _guide(which: String) -> void:
	var hud := get_tree().root.find_child("Hud", true, false)
	if hud != null:
		hud.call("show_guide", which)


## She is out of it, one way or another.
func _let_go() -> CharacterBody3D:
	var who := _who
	_who = null
	_boarded_at = Engine.get_physics_frames()
	space.rig.by_water = false
	space.rig.rush = 0.0
	space.rig.let_through(get_rid(), false)
	_guide("")
	return who


## A little hop down on whichever side there is room.
func _step_out() -> void:
	var up := Planet.up(global_position)
	var right := heading.cross(up)
	var who := _let_go()
	var room := CapsuleShape3D.new()
	room.radius = 0.26
	room.height = 1.0
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = room
	query.collision_mask = 1 | 4
	query.exclude = [get_rid()]
	var state := get_world_3d().direct_space_state
	for way: Vector3 in [-right, right, -heading, heading, (right + heading).normalized(), (heading - right).normalized()]:
		var spot := global_position + way * (1.15 if absf(way.dot(right)) > 0.9 else 1.45) + up * 0.45
		query.transform = Transform3D(Basis.looking_at(heading, up), spot + up * 0.5)
		if state.intersect_shape(query, 1).is_empty():
			who.global_position = spot
			who.launch(up * 2.0 + way * 1.4)
			return
	# No room anywhere: up and out.
	who.global_position = global_position + up * 1.7
	who.launch(up * 3.0)


# ------------------------------------------------------------ driving

## Something gives it a shove with this speed (the whirlwinds on Mars do).
func toss(shove: Vector3) -> void:
	_push = shove


func _physics_process(delta: float) -> void:
	var planet: Planet = space.here.planet
	var up := Planet.up(global_position)
	var place := planet.beneath(global_position)
	if _high > 0.0:
		_come_down(up, delta)
		return
	if is_ridden() and (not _who.riding or _who._seat != _seat):
		_let_go()  # something else took her away
	var wish := _wish(up)
	up_direction = up
	heading = (heading - up * heading.dot(up)).normalized()

	var depth := planet.water_depth(place)
	var float_at := planet.water_level - FLOAT_DEPTH + planet.swell(place)
	# (Not while it is on its way up in a hop.)
	var floating := depth > FLOAT_DEPTH and global_position.length() < float_at + 0.3 and _rising < 3.0
	space.rig.by_water = is_ridden() and depth > FLOAT_DEPTH
	var on_ground := is_on_floor() or floating
	_turning = 0.0
	var want := 0.0
	if wish.length() > 0.05:
		var turn := heading.signed_angle_to(wish.normalized(), up)
		_turning = clampf(turn, -1.0, 1.0)
		heading = heading.rotated(up, clampf(turn, -turn_rate * delta, turn_rate * delta)).normalized()
		want = (fast if Input.is_action_pressed("run") else cruise) * minf(wish.length(), 1.0) * maxf(0.12, cos(turn))
		if floating:
			want *= FLOATING
	if on_ground:
		speed = move_toward(speed, want, (accel if want > speed else BRAKE) * delta)
	elif want > speed:
		speed = move_toward(speed, want, accel * 0.4 * delta)

	if floating:
		if _rising < -3.0:
			planet.splash(global_position)
			Sfx.play("splash", -2.0)
		_rising = clampf((float_at - global_position.length()) * 6.0, -2.5, 2.5)
	elif is_on_floor():
		_rising = -1.0
	else:
		_rising -= GRAVITY * planet.pull * delta
	if is_ridden() and on_ground and not Game.input_blocked() and Input.is_action_just_pressed("jump"):
		_rising = hop
		Sfx.play("jump", -5.0, 0.75)
	velocity = heading * speed + up * _rising
	if _push != Vector3.ZERO:
		velocity += _push
		_rising += _push.dot(up)
		_push = Vector3.ZERO
	floor_snap_length = 0.0 if _rising > 0.5 else hold
	var was := global_position
	move_and_slide()

	# Against a wall it slows down instead of pushing on at full speed.
	var gone := (global_position - was) / maxf(delta, 0.0001)
	gone -= up * gone.dot(up)
	speed = minf(speed, maxf(0.8, gone.dot(heading) + 1.0))
	if is_on_floor() or floating:
		if _air > 0.35:
			_landed()
			_squash = minf(1.0, _air)
			Sfx.play("land", -3.0, 0.8)
			_dust.restart()
		_air = 0.0
	else:
		_air += delta
		if is_on_ceiling():
			_rising = minf(_rising, 0.0)

	# Never under the ground, whatever squeezes it.
	var ground := planet.height(global_position.normalized())
	if global_position.length() < ground - 0.5:
		global_position = global_position.normalized() * (ground + 0.3)
		_rising = 0.0
	_pose(delta)
	_noises(floating, delta)
	if not is_ridden() and (is_on_floor() or floating) and speed < 0.02 and _squash < 0.01:
		if _by_the_rails(place):
			if Engine.get_physics_frames() - _boarded_at > 90:
				_off_the_rails(place)
		elif planet.waves == null:
			set_physics_process(false)  # parked: nothing to work out until she gets in


## It has come down after a jump.
func _landed() -> void:
	pass


## True where a train would run into it.
func _by_the_rails(up: Vector3) -> bool:
	var planet: Planet = space.here.planet
	return planet.track_distance(up) < 2.6 or planet.high_distance(up) < 2.6


## Left on the rails, it hops off them by itself before the train comes.
func _off_the_rails(up: Vector3) -> void:
	collision_layer = 0
	var spot: Vector3 = space.open_ground(up, 1.15, 16.0, false)
	if spot == Vector3.ZERO:
		put_away()  # she can always call it again
		return
	arrive(spot, heading, 0.0)
	_squash = 1.0
	_dust.restart()
	Sfx.play("jump", -5.0, 0.75)


## Which way she pushes the stick, as an arrow along the ground.
func _wish(up: Vector3) -> Vector3:
	if not is_ridden() or Game.input_blocked():
		return Vector3.ZERO
	var stick := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if stick.length() < 0.06:
		return Vector3.ZERO
	var forward: Vector3 = space.rig.forward(up)
	return forward.cross(up) * stick.x - forward * stick.y


func _come_down(up: Vector3, delta: float) -> void:
	_high = maxf(0.0, _high - DROP_SPEED * delta)
	global_position = _ground(space.here.planet.beneath(global_position)) + up * _high
	_pose(0.0)  # (level, whatever the ground was like where it last stood)
	if _high > 0.0:
		return
	_squash = 1.0
	_dust.restart()
	Sfx.play("land", -2.0, 0.8)
	var fold := create_tween()
	fold.tween_property(_chute, "scale", Vector3(1.3, 0.05, 1.3), 0.35).set_ease(Tween.EASE_IN)
	fold.tween_callback(_chute.hide)


func _process(delta: float) -> void:
	if is_ridden():
		# The view swings round behind it by itself, when she is not turning it.
		space.rig.swing_behind(heading, delta, clampf(absf(speed) / cruise, 0.0, 1.0))
		space.rig.rush = smoothstep(cruise * 0.8, fast, speed)


## Stands it along the slope, spins the wheels and lets it bounce.
func _pose(delta: float) -> void:
	var up := Planet.up(global_position)
	# (Under the parachute is_on_floor() still tells of the place where it last stood.)
	var under := get_floor_normal() if _high <= 0.0 and is_on_floor() else up
	_normal = _normal.slerp(under, 1.0 - exp(-9.0 * delta)).normalized() if delta > 0.0 else up
	global_basis = Basis.looking_at(heading, up)
	var ahead := (heading - _normal * heading.dot(_normal)).normalized()
	_shell.global_basis = Basis.looking_at(ahead, _normal)
	_squash = move_toward(_squash, 0.0, delta * 3.2)
	var bounce := sin(_squash * PI * 2.0) * _squash
	_shell.position = Vector3(0.0, -0.07 * bounce + sin(_rolled * 1.7) * 0.008 * minf(speed, 4.0), 0.0)
	_shell.rotate_object_local(Vector3.BACK, _turning * speed * 0.008)
	if _high > 0.0:
		_shell.rotate_object_local(Vector3.BACK, sin(_high * 1.7) * 0.12)
	_rolled += speed * delta / WHEEL
	for wheel in _wheels:
		wheel.rotation.x = -_rolled
	for front in _steering:
		front.rotation.y = lerpf(front.rotation.y, _turning * 0.5, 1.0 - exp(-10.0 * delta))
	_dust.emitting = is_ridden() and is_on_floor() and speed > 4.0


func _noises(floating: bool, delta: float) -> void:
	if not is_ridden():
		return
	_chug -= delta * (0.6 + speed * 0.28)
	if _chug <= 0.0:
		_chug = 0.42
		Sfx.play("step", -13.0, 0.5 + speed * 0.03)
	if floating and speed > 0.5:
		_since_splash += speed * delta
		if _since_splash > 1.3:
			_since_splash = 0.0
			space.here.planet.splash(global_position)
			Sfx.play("plop", -15.0, randf_range(0.7, 1.0))


# ------------------------------------------------------------ what it looks like

## The rover itself, about 2 m long, its nose toward -Z and its wheels on y = 0.
## Wheel0 and Wheel1 are the front ones. Also used in Bipsu's workshop, without
## its wheels, and for the other girl's rover (friend.gd).
static func model() -> Node3D:
	var m := Node3D.new()
	var body := Build.pivot(m)
	var paint := Mat.cel(Color("f7f2dc"), Color("cfc5a8"))
	var trim := Mat.cel(Color("5fcfae"), Color("3f9c86"))
	var dark := Mat.pair(Pal.DARK)
	# A rounded tub, open on top, with a nose and a tail.
	Build.box(body, Vector3(0.98, 0.16, 1.72), dark, Vector3(0.0, 0.36, 0.0))
	for side: float in [-1.0, 1.0]:
		Build.capsule(body, 0.16, 1.75, paint, Vector3(0.46 * side, 0.6, 0.02), Vector3(90.0, 0.0, 0.0))
		Build.box(body, Vector3(0.06, 0.07, 1.3), trim, Vector3(0.61 * side, 0.6, 0.05))
		Build.sphere(body, 0.3, trim, Vector3(0.6 * side, 0.52, -0.62), Vector3(0.75, 0.75, 1.3), 10)
		Build.sphere(body, 0.3, trim, Vector3(0.6 * side, 0.52, 0.66), Vector3(0.75, 0.75, 1.3), 10)
	Build.sphere(body, 0.5, paint, Vector3(0.0, 0.58, -0.76), Vector3(1.02, 0.52, 0.72), 16)
	Build.box(body, Vector3(0.9, 0.36, 0.2), paint, Vector3(0.0, 0.62, 0.82))
	Build.sphere(body, 0.3, trim, Vector3(0.0, 0.66, 0.92), Vector3(1.4, 0.7, 0.6), 12)
	# The face: two lamps, a nose, whiskers and a pair of ears.
	for side: float in [-1.0, 1.0]:
		Build.sphere(body, 0.13, Mat.pair(Pal.WHITE), Vector3(0.25 * side, 0.68, -1.04), Vector3.ONE, 10)
		Build.sphere(body, 0.095, Mat.glow(Color("fff0b0")), Vector3(0.25 * side, 0.69, -1.1), Vector3.ONE, 9)
		Build.cylinder(body, 0.0, 0.13, 0.26, paint, Vector3(0.28 * side, 0.92, -0.72), Vector3(0.0, 0.0, -14.0 * side), 4)
		Build.cylinder(body, 0.0, 0.075, 0.15, Mat.pair(Pal.PINK), Vector3(0.28 * side, 0.9, -0.77), Vector3(0.0, 0.0, -14.0 * side), 4)
		for k in 2:
			Build.box(body, Vector3(0.26, 0.015, 0.015), dark, Vector3(0.2 * side, 0.52 - k * 0.07, -1.12), Vector3(0.0, 20.0 * side, 10.0 * side * (1 - 2 * k)))
	Build.sphere(body, 0.045, Mat.pair(Pal.ROSE), Vector3(0.0, 0.58, -1.13), Vector3(1.3, 0.9, 0.8), 8)
	# The seat, the steering wheel, and a tail with a glowing tip.
	Build.box(body, Vector3(0.62, 0.14, 0.5), Mat.pair(Pal.RED), Vector3(0.0, 0.52, 0.28))
	Build.box(body, Vector3(0.62, 0.5, 0.12), Mat.pair(Pal.RED), Vector3(0.0, 0.78, 0.6), Vector3(-10.0, 0.0, 0.0))
	Critter.stick(body, Vector3(0.0, 0.6, -0.5), Vector3(0.0, 0.88, -0.24), 0.03, 0.03, dark)
	Build.torus(body, 0.11, 0.16, dark, Vector3(0.0, 0.89, -0.23), Vector3(48.0, 0.0, 0.0))
	var from := Vector3(0.0, 0.68, 1.0)
	for k in 6:
		# It curls out to one side, so that it is not in front of her.
		var to := from + Vector3(0.06 + k * 0.03, 0.06 + k * 0.012, 0.13 - k * 0.03)
		Critter.stick(body, from, to, 0.04, 0.035, paint)
		Build.sphere(body, 0.037, paint, to, Vector3.ONE, 6)
		from = to
	Build.sphere(body, 0.085, Mat.glow(Color("a8f5dc")), from, Vector3.ONE, 9)
	Build.bake(body)
	for k in 4:
		var hub := Build.pivot(m, Vector3(0.66 * (-1.0 if k % 2 == 0 else 1.0), WHEEL, -0.62 if k < 2 else 0.66))
		hub.name = "Wheel%d" % k
		var spin := wheel()
		spin.name = "Spin"
		hub.add_child(spin)
	return m


## One wheel, standing up and rolling toward -Z, its middle at the origin.
static func wheel() -> Node3D:
	var w := Node3D.new()
	var rubber := Mat.cel(Color("6b4a48"), Color("4a3032"))
	Build.cylinder(w, WHEEL, WHEEL, 0.24, rubber, Vector3.ZERO, Vector3(0.0, 0.0, 90.0), 16)
	Build.cylinder(w, WHEEL * 0.62, WHEEL * 0.62, 0.27, Mat.pair(Pal.YELLOW), Vector3.ZERO, Vector3(0.0, 0.0, 90.0), 12)
	Build.cylinder(w, WHEEL * 0.22, WHEEL * 0.22, 0.31, Mat.pair(Pal.WHITE), Vector3.ZERO, Vector3(0.0, 0.0, 90.0), 8)
	for k in 10:
		# Knobs all the way round, so that one can see it turn.
		var a := k * TAU / 10.0
		Build.box(w, Vector3(0.27, 0.07, 0.09), rubber, Vector3(0.0, cos(a) * WHEEL, sin(a) * WHEEL), Vector3(rad_to_deg(a), 0.0, 0.0))
	for k in 4:
		var a := k * TAU / 4.0
		Build.box(w, Vector3(0.29, 0.1, 0.05), Mat.pair(Pal.WHITE), Vector3(0.0, cos(a) * WHEEL * 0.4, sin(a) * WHEEL * 0.4), Vector3(rad_to_deg(a), 0.0, 0.0))
	Build.bake(w)
	return w


func _build_chute() -> void:
	_chute = Build.pivot(_shell, Vector3(0.0, 0.8, 0.0))
	for k in 10:
		# Striped cloth: a ring of slanting pieces.
		var a := k * TAU / 10.0
		var cloth := Mat.pair(Pal.RED if k % 2 == 0 else Pal.WHITE)
		Build.sphere(_chute, 0.62, cloth, Vector3(cos(a) * 1.15, 2.75, sin(a) * 1.15), Vector3(1.0, 0.62, 1.0), 9)
		Critter.stick(_chute, Vector3(cos(a) * 0.3, 0.0, sin(a) * 0.3), Vector3(cos(a) * 1.6, 2.65, sin(a) * 1.6), 0.012, 0.012, Mat.pair(Pal.CREAM))
	Build.sphere(_chute, 1.1, Mat.pair(Pal.WHITE), Vector3(0.0, 2.9, 0.0), Vector3(1.0, 0.5, 1.0), 14)
	Build.bake(_chute)
	Build.no_shadows(_chute)
	_chute.visible = false


func _build_dust() -> void:
	_dust = CPUParticles3D.new()
	var puff := SphereMesh.new()
	puff.radius = 0.13
	puff.height = 0.22
	puff.radial_segments = 7
	puff.rings = 4
	_dust.mesh = puff
	_dust.material_override = Mat.pair(Pal.SAND)
	_dust.amount = 16
	_dust.lifetime = 0.7
	_dust.local_coords = false
	_dust.direction = Vector3(0.0, 0.5, 1.0)
	_dust.spread = 35.0
	_dust.gravity = Vector3.ZERO
	_dust.initial_velocity_min = 0.5
	_dust.initial_velocity_max = 1.4
	_dust.scale_amount_min = 0.3
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.emission_box_extents = Vector3(0.6, 0.02, 0.1)
	_dust.position = Vector3(0.0, 0.1, 0.75)
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	_dust.scale_amount_curve = shrink
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dust.emitting = false
	add_child(_dust)
