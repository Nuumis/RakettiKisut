extends Node3D
## Her dirt bike on the jungle planet. It waits beside the track, and once she
## is on it she can go round and round for as long as she likes:
##   left stick   steer; pushing forward goes faster, pulling back brakes
##   right stick  look around
##   ✕            hop
##   ○            faster
##   △            a somersault, while it is in the air
##   □            stop and get off (in a race: held down for a moment)
## The banks at the sides turn her back, so she cannot fall off the track.
##
## Where the bike is on the track is three numbers: `_at` (metres along it),
## `_aside` (metres from its middle, + to the right) and `_lift` (metres above
## the smooth ball of the planet). bike_track.gd knows the shape of the track,
## and what is on it.
##
## jungle_planet.gd makes this and sets `world` and `track`. The player hands
## over to fly() on every physics step for as long as she is on it.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Critter := preload("res://scripts/critter.gd")
const BikeTrack := preload("res://scripts/bike_track.gd")

enum Mode { WAITING, GETTING_ON, RIDING, STOPPING }

## How fast it goes by itself, and what she can do about it. Metres per second.
const CRUISE := 14.5
const PUSH := 2.5
const RUN_PUSH := 4.5
const BOOST := 6.0
const BRAKE := 0.3
const FASTEST := 26.0
## How many metres per second a slope takes (uphill) or gives (downhill).
const SLOPE_PULL := 5.0
## In the mud it goes a little slower. It never gets stuck.
const IN_MUD := 0.72
## Steering: how fast she can move sideways, and how much the bends push her outward.
const SIDE_SPEED := 8.5
const DRIFT := 0.2
const GRAVITY := 15.0
const JUMP_SPEED := 5.5
const BOOST_TIME := 1.4
const FLIP_TIME := 0.75
const GET_ON_TIME := 0.55
## A child taps □ again and again: this long after a ride (in physics steps) she
## does not get on again, and this long after getting on (in seconds) not off.
const REST := 50
const AT_LEAST := 1.2
## In the middle of a race □ has to be held down this many seconds, so that
## tapping it by mistake does not end the race.
const HOLD := 0.6
## When she has walked this far from it, the bike goes back to its own place.
const LEFT_BEHIND := 45.0
const WHEEL := 0.27

var world
var track: BikeTrack
var mode := Mode.WAITING
## How many rounds she has done without getting off.
var rounds := 0
## How many metres she has ridden since she got on.
var travelled := 0.0

var _model: Node3D
var _seat: Node3D
var _dirt: CPUParticles3D
var _hum: AudioStreamPlayer
var _pilot: CharacterBody3D
var _clock := 0.0
var _held := 0.0       # how long □ has been down in a race
var _told_at := -9.0   # when she was last told to hold it
var _back_at := -REST
var _from := Transform3D.IDENTITY

var _at := 0.0
var _aside := 0.0
var _lift := 0.0
var _speed := 0.0
var _side := 0.0
## How fast it is going up (+) or falling (-), and how long it has been in the air.
var _rise := 0.0
var _air := 0.0
var _gone := 0.0   # metres since the last time she crossed the line
var _boost := 0.0
var _flip := 0.0   # what is left of a somersault, in seconds
var _flips := 0
var _muddy := false
var _eye := 0.0    # how high the camera looks, following the bike softly
var _rolled := 0.0


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("keep_clear")
	set_meta("radius", 2.5)
	_build()
	go_home()


## Back to its own place beside the start.
func go_home() -> void:
	_at = track.STATION
	_aside = track.STATION_ASIDE
	_stand_still()


func _stand_still() -> void:
	mode = Mode.WAITING
	_lift = track.height(_at, _aside)
	transform = track.frame(_at, _aside)
	rotate_object_local(Vector3.BACK, 0.12)  # on its stand


# ------------------------------------------------------------ getting on

func reach_distance(from: Vector3) -> float:
	if mode != Mode.WAITING or Engine.get_physics_frames() - _back_at < REST:
		return INF
	return from.distance_to(global_position) - 0.6


func prompt() -> String:
	if mode == Mode.WAITING:
		return "[E]  Aja crossipyörällä!"
	return ""  # on the way, the row of buttons at the bottom is enough


func interact(who: Node) -> void:
	if mode != Mode.WAITING:
		return
	mount(who, _at, clampf(_aside, -2.5, 2.5))
	track.restore()
	if int(Game.extra.get("bike_rides", 0)) < 3:
		Game.extra["bike_rides"] = int(Game.extra.get("bike_rides", 0)) + 1
		Game.toast.emit("Brrrum! Rata ei lopu koskaan!")


## She hops on, and it rolls to this place on the track.
func mount(who: Node, at: float, aside: float) -> void:
	_pilot = who
	mode = Mode.GETTING_ON
	_clock = 0.0
	_from = transform
	rounds = 0
	_gone = 0.0
	travelled = 0.0
	_at = at
	_aside = aside
	_speed = 0.0
	_side = 0.0
	_rise = 0.0
	_air = 0.0
	_boost = 0.0
	_flip = 0.0
	_held = 0.0
	_told_at = -9.0
	_lift = track.height(at, aside)
	_eye = _lift
	who.pilot(self, _seat)
	who.girl.visible = true
	who.girl.on_bike = true
	world.space.rig.take_off(RID(), global_position + global_basis.y)
	_hum.play()
	_guide("bike")
	Sfx.play("open")


func _guide(kind: String) -> void:
	var hud := get_tree().root.find_child("Hud", true, false)
	if hud != null:
		hud.call("show_guide", kind)


func is_ridden() -> bool:
	return mode != Mode.WAITING


# ------------------------------------------------------------ the ride

func speed() -> float:
	return _speed if mode != Mode.WAITING else 0.0


## How far along the track she is, and how far to the side.
func place() -> Vector2:
	return Vector2(_at, _aside)


func in_air() -> bool:
	return mode == Mode.RIDING and _air > 0.1


## One step of the ride, called by the player while she is on the bike.
func fly(delta: float) -> void:
	var blocked := Game.input_blocked()
	_clock += delta
	match mode:
		Mode.GETTING_ON:
			_hop_on()
		Mode.RIDING, Mode.STOPPING:
			_ride(delta, blocked)
	if mode == Mode.WAITING:
		return  # she has just got off
	_pilot.global_transform = _seat.global_transform.orthonormalized()
	_pilot.facing = -_pilot.global_basis.z
	_pilot.girl.global_basis = _pilot.global_basis
	_pilot.girl.speed = 0.0
	_pilot.girl.on_floor = true
	_watch(delta)
	Game.set_prompt("")
	_hum.volume_db = -17.0 if _air < 0.1 else -20.0
	_hum.pitch_scale = 0.75 + _speed * 0.045 + (0.25 if _air > 0.1 else 0.0)
	_dirt.emitting = _air < 0.1 and _speed > 6.0
	if not blocked and mode == Mode.RIDING and _clock > AT_LEAST and _wants_off(delta):
		mode = Mode.STOPPING
		Sfx.play("snow", -2.0, 0.7)


## □: one tap on an ordinary ride, held down in a race, and nothing on the starting line.
func _wants_off(delta: float) -> bool:
	if not track.racing():
		return Input.is_action_just_pressed("interact")
	if track.holds_her():
		_held = 0.0
		return false
	_held = _held + delta if Input.is_action_pressed("interact") else 0.0
	if Input.is_action_just_released("interact") and _clock > _told_at + 6.0:
		_told_at = _clock
		Game.toast.emit("Pidä nappia pohjassa, jos haluat lopettaa kisan.")
	return _held > HOLD


func _watch(delta: float) -> void:
	var up := global_position.normalized()
	# A little ahead round the bend, so that she sees where the track goes.
	var ahead: Vector3 = track.point(_at + 3.0 + _speed * 0.28, _aside * 0.8) - track.point(_at, _aside)
	_eye = lerpf(_eye, _lift, 1.0 - exp(-(5.0 if _air < 0.1 else 8.0) * delta))
	var centre: Vector3 = track.place(_at, _aside) * (world.planet.ground_radius + _eye + 1.25)
	world.space.rig.chase(delta, centre, ahead, up, 5.6, deg_to_rad(-17.0), clampf((_speed - 11.0) / 14.0, 0.0, 1.0))


func _hop_on() -> void:
	var t := minf(_clock / GET_ON_TIME, 1.0)
	var goal: Transform3D = track.frame(_at, _aside)
	var between := _from.interpolate_with(goal, smoothstep(0.0, 1.0, t))
	between.origin += goal.basis.y * sin(t * PI) * 0.35
	transform = between
	if t >= 1.0:
		mode = Mode.RIDING
		_clock = 0.0


## One step of riding.
func _ride(delta: float, blocked: bool) -> void:
	var stick := Vector2.ZERO
	if not blocked and mode == Mode.RIDING:
		stick = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var waiting: bool = track.holds_her()  # on the starting line, until "go"
	var on_ground := _air < 0.1
	var slope: float = track.height(_at + 0.7, _aside) - track.height(_at - 0.7, _aside)
	_boost = maxf(0.0, _boost - delta)
	_muddy = on_ground and track.mud_at(_at, _aside)
	if on_ground:
		var want := CRUISE - clampf(slope, -1.0, 1.0) * SLOPE_PULL
		if stick.y < 0.0:
			want += PUSH * -stick.y
		if not blocked and Input.is_action_pressed("run"):
			want += RUN_PUSH
		if stick.y > 0.0:
			want *= lerpf(1.0, BRAKE, stick.y)
		if _muddy:
			want *= IN_MUD
		if _boost > 0.0:
			want += BOOST
		var grip := 7.0 if want > _speed else 9.0
		if waiting or mode == Mode.STOPPING:
			want = 0.0
			grip = 34.0
		_speed = move_toward(_speed, clampf(want, 0.0, FASTEST), grip * delta)
	# Steering. In the air it answers more slowly. The bends push her outward a little.
	var bend: float = track.bend(_at)
	var turn := stick.x * SIDE_SPEED * clampf(_speed / 10.0, 0.0, 1.0)
	_side = move_toward(_side, turn, (28.0 if on_ground else 11.0) * delta)
	var at_was := _at
	var ground_was: float = track.height(_at, _aside)
	_at = track.wrap_at(_at + _speed * delta)
	_aside += (_side - bend * _speed * _speed * DRIFT) * delta
	if absf(_aside) > track.HALF:
		# The bank at the side gives her a soft push back.
		if absf(_side) > 3.0:
			Sfx.play("land", -12.0, 1.4)
		_aside = clampf(_aside, -track.HALF, track.HALF)
		_side = -signf(_aside) * minf(absf(_side) * 0.4, 2.5)
	_gone += _speed * delta
	travelled += _speed * delta
	if track.crossed_line(at_was, _at):
		_over_the_line()

	# Up and down: it falls until the ground stops it. Where the ground drops
	# away under it faster than that, it flies.
	var ground: float = track.height(_at, _aside)
	if on_ground and not blocked and mode == Mode.RIDING and not waiting and Input.is_action_just_pressed("jump"):
		_rise = maxf(_rise, 0.0) + JUMP_SPEED
		_lift = ground + 0.02
		_air = 0.1
		Sfx.play("jump", -4.0)
	_rise -= GRAVITY * delta
	_lift += _rise * delta
	if _lift <= ground:
		var climb := (ground - ground_was) / maxf(delta, 0.0001)
		if _air > 0.3:
			_land(climb)
		_lift = ground
		_rise = clampf(climb, -12.0, 9.5)
		_air = 0.0
		_flips = 0
	else:
		if _air < 0.1 and _rise > 4.5:
			Sfx.play("whoosh", -14.0, 1.2)
		_air += delta
		if not blocked and Input.is_action_just_pressed("eat") and _flip <= 0.0 and _air > 0.1:
			_flip = FLIP_TIME
			_flips += 1
			Sfx.play("whoosh", -6.0, 1.5)
	_flip = maxf(0.0, _flip - delta)
	_lay_down(delta, bend)
	track.meet(_at, _aside, _lift - ground, delta)
	if mode == Mode.STOPPING and _speed < 0.6 and on_ground:
		_get_off()


func _land(climb: float) -> void:
	track.puff(global_position, 1.0, _muddy)
	if climb - _rise > 2.0:
		Sfx.play("land", -5.0, 0.8)
	if _flips > 0 and _flip <= 0.15:
		Game.toast.emit("Mahtava voltti!" if _flips == 1 else "Huh! %d volttia!" % _flips)
		Sfx.play("sparkle")
	elif _air > 1.25 and not track.racing():
		Game.toast.emit("Hui, mikä hyppy!")
	_flip = 0.0


## Puts the bike where the numbers say, leaning into the turns.
func _lay_down(delta: float, bend: float) -> void:
	var here: Vector3 = track.place(_at, _aside)
	var at: Vector3 = here * (world.planet.ground_radius + _lift)
	var up: Vector3 = track.normal(_at, _aside) if _air < 0.1 else here
	var way: Vector3 = track.forward(_at) * maxf(_speed, 4.0) + track.side(_at) * _side
	if _air >= 0.1:
		way += here * clampf(_rise, -6.0, 7.0) * 0.75
	var ahead := (way - up * way.dot(up)).normalized()
	if _air >= 0.1:
		ahead = way.normalized()
		up = (up - ahead * up.dot(ahead)).normalized()
	up = up.rotated(ahead, clampf(_side * 0.04 + bend * _speed * _speed * 0.04, -0.55, 0.55))
	var wanted := Basis.looking_at(ahead, up)
	transform = Transform3D(basis.orthonormalized().slerp(wanted, 1.0 - exp(-13.0 * delta)), at)
	# The somersault turns only the bike and her on it, not the way it goes.
	var turned := smoothstep(0.0, 1.0, 1.0 - _flip / FLIP_TIME) * TAU if _flip > 0.0 else 0.0
	_model.transform = Transform3D(Basis(Vector3.RIGHT, turned), Vector3(0.0, 0.6, 0.0)) * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.6, 0.0))
	_rolled += _speed * delta / WHEEL
	for k in 2:
		(_model.get_node("Wheel%d" % k) as Node3D).rotation.x = -_rolled
	(_model.get_node("Front") as Node3D).rotation.y = lerpf((_model.get_node("Front") as Node3D).rotation.y, -_side * 0.035, 1.0 - exp(-10.0 * delta))


func _over_the_line() -> void:
	if _gone < track.length * 0.5:
		return
	_gone = 0.0
	rounds += 1
	if track.racing():
		track.round_done()
		return
	Game.save_game()
	Game.toast.emit("Kierros %d valmis!" % rounds)
	Sfx.play("catch", -4.0)


## Brakes, and lets her off.
func stop() -> void:
	if mode == Mode.RIDING:
		mode = Mode.STOPPING


## A boost arrow on the ground.
func boost() -> void:
	if _boost <= 0.2:
		Sfx.play("go", -6.0, 1.2)
	_boost = BOOST_TIME


## She bumped into a monkey: slower for a moment.
func bump(keep: float) -> void:
	_speed *= keep


## She gets off beside the track, and the bike waits there.
func _get_off() -> void:
	var edge := 1.0 if _aside > 0.0 else -1.0
	var who := _pilot
	_pilot = null
	_speed = 0.0
	_model.transform = Transform3D.IDENTITY
	_aside = edge * track.PARKED
	_stand_still()
	_back_at = Engine.get_physics_frames()
	_dirt.emitting = false
	_hum.stop()
	_guide("")
	who.girl.on_bike = false
	var out: Vector3 = track.place(_at, edge * (track.PARKED + 1.7))
	var up := out.normalized()
	who.step_out(out, out + world.space.rig.forward(up))
	world.space.rig.touch_down(out, RID())
	Game.save_game()
	track.got_off()


func _process(_delta: float) -> void:
	if mode != Mode.WAITING or Engine.get_process_frames() % 30 != 0:
		return
	# Left behind somewhere: it finds its own way home.
	var girl: Vector3 = world.player.global_position.normalized()
	var home: Vector3 = track.place(track.STATION, track.STATION_ASIDE)
	if absf(_at - track.STATION) > 1.0 and world.planet.arc(girl, global_position.normalized()) > LEFT_BEHIND:
		if world.planet.arc(girl, home) > 12.0 or not world.space.player.riding:
			go_home()


# ------------------------------------------------------------ building

func _build() -> void:
	_model = model(Pal.ROSE, Pal.YELLOW)
	add_child(_model)
	_seat = Build.pivot(_model, Vector3(0.0, 0.66, 0.16))

	# Dirt spraying up behind.
	_dirt = CPUParticles3D.new()
	var crumb := SphereMesh.new()
	crumb.radius = 0.06
	crumb.height = 0.12
	crumb.radial_segments = 5
	crumb.rings = 3
	_dirt.mesh = crumb
	_dirt.material_override = Mat.glow(BikeTrack.DIRT[1])
	_dirt.amount = 26
	_dirt.lifetime = 0.5
	_dirt.local_coords = false
	_dirt.direction = Vector3(0.0, 0.8, 1.0)
	_dirt.spread = 28.0
	_dirt.gravity = Vector3.ZERO
	_dirt.initial_velocity_min = 1.5
	_dirt.initial_velocity_max = 4.0
	_dirt.position = Vector3(0.0, 0.06, 0.62)
	_dirt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dirt.emitting = false
	add_child(_dirt)

	_hum = AudioStreamPlayer.new()
	_hum.stream = Sfx.engine()
	_hum.volume_db = -18.0
	add_child(_hum)


## A little dirt bike with a cat's face on its front board. Its wheels are the
## nodes "Wheel0" and "Wheel1", and its handlebars are on "Front".
static func model(paint: Array, second: Array) -> Node3D:
	var b := Node3D.new()
	var main := Mat.pair(paint)
	var trim := Mat.pair(second)
	var dark := Mat.cel(Color("4b434c"), Color("2f2932"))
	var metal := Mat.pair(Pal.GREY)
	var white := Mat.pair(Pal.WHITE)
	for k in 2:
		var wheel := Build.pivot(b, Vector3(0.0, WHEEL, -0.62 if k == 0 else 0.5))
		wheel.name = "Wheel%d" % k
		Build.torus(wheel, WHEEL - 0.12, WHEEL, dark, Vector3.ZERO, Vector3(0.0, 0.0, 90.0))
		for n in 12:
			# Knobbly tyres.
			var a := n * TAU / 12.0
			Build.box(wheel, Vector3(0.1, 0.045, 0.06), dark, Vector3(0.0, sin(a), cos(a)) * (WHEEL - 0.015), Vector3(-rad_to_deg(a) + 90.0, 0.0, 0.0))
		Build.cylinder(wheel, 0.05, 0.05, 0.12, trim, Vector3.ZERO, Vector3(0.0, 0.0, 90.0), 8)
		for n in 3:
			Build.box(wheel, Vector3(0.02, 0.32, 0.025), metal, Vector3.ZERO, Vector3(n * 60.0, 0.0, 0.0))
	# The frame, the engine and a fat exhaust pipe.
	Build.box(b, Vector3(0.17, 0.2, 0.27), metal, Vector3(0.0, 0.33, -0.02))
	Build.cylinder(b, 0.075, 0.075, 0.2, dark, Vector3(0.0, 0.36, -0.03), Vector3(0.0, 0.0, 90.0), 10)
	for side: float in [-1.0, 1.0]:
		Critter.stick(b, Vector3(0.07 * side, WHEEL, 0.5), Vector3(0.06 * side, 0.36, 0.06), 0.028, 0.028, dark)
		Critter.stick(b, Vector3(0.05 * side, 0.26, -0.12), Vector3(0.05 * side, 0.6, -0.34), 0.026, 0.026, main)
		Build.cylinder(b, 0.022, 0.022, 0.16, metal, Vector3(0.15 * side, 0.24, 0.08), Vector3(0.0, 0.0, 90.0), 6)
	Critter.stick(b, Vector3(0.13, 0.3, -0.05), Vector3(0.13, 0.5, 0.62), 0.04, 0.052, metal)
	# The tank, the seat and the tail.
	Build.sphere(b, 0.14, main, Vector3(0.0, 0.58, -0.14), Vector3(0.85, 0.8, 1.45), 12)
	Build.box(b, Vector3(0.19, 0.09, 0.5), dark, Vector3(0.0, 0.6, 0.2), Vector3(4.0, 0.0, 0.0))
	for side: float in [-1.0, 1.0]:
		Build.box(b, Vector3(0.03, 0.15, 0.32), main, Vector3(0.1 * side, 0.47, 0.28), Vector3(8.0, 0.0, 0.0))
	Build.box(b, Vector3(0.17, 0.03, 0.42), main, Vector3(0.0, 0.64, 0.6), Vector3(16.0, 0.0, 0.0))
	# The fork turns with the handlebars.
	var front := Build.pivot(b, Vector3(0.0, 0.0, -0.5))
	front.name = "Front"
	for side: float in [-1.0, 1.0]:
		Critter.stick(front, Vector3(0.075 * side, WHEEL, -0.12), Vector3(0.07 * side, 0.82, 0.12), 0.026, 0.026, metal)
	Build.cylinder(front, 0.022, 0.022, 0.56, dark, Vector3(0.0, 0.87, 0.13), Vector3(0.0, 0.0, 90.0), 7)
	for side: float in [-1.0, 1.0]:
		Build.cylinder(front, 0.033, 0.033, 0.13, trim, Vector3(0.25 * side, 0.87, 0.13), Vector3(0.0, 0.0, 90.0), 8)
	Build.box(front, Vector3(0.15, 0.03, 0.4), main, Vector3(0.0, WHEEL + 0.33, -0.15), Vector3(-10.0, 0.0, 0.0))
	# The board with the cat's face.
	var face := Build.pivot(front, Vector3(0.0, 0.76, 0.02), Vector3(20.0, 0.0, 0.0))
	Build.box(face, Vector3(0.23, 0.2, 0.03), white)
	for side: float in [-1.0, 1.0]:
		Build.cylinder(face, 0.0, 0.055, 0.1, white, Vector3(0.075 * side, 0.14, 0.0), Vector3(0.0, 0.0, -10.0 * side), 4)
		Build.sphere(face, 0.018, Mat.glow(Pal.COFFEE), Vector3(0.055 * side, 0.02, -0.018), Vector3(0.8, 1.3, 0.6), 7)
	Build.sphere(face, 0.016, Mat.pair(Pal.ROSE), Vector3(0.0, -0.02, -0.018), Vector3(1.3, 0.8, 0.6), 6)
	Build.bake(b)
	return b
