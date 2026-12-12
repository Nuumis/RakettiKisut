extends Node3D
## The sled of the ringed planet (Rengasplaneetta). It waits at the hill
## station under a red balloon. When she sits in it, the balloon carries it up
## to the ring and lets go, and then she can sled round and round for as long
## as she likes:
##   left stick   steer; pushing forward goes faster, pulling back brakes
##   right stick  look around
##   ✕            jump
##   ○            faster
##   □            the balloon comes and takes her back down to the station
## The snow banks at the sides turn her back, so she cannot fall off.
##
## Where the sled is on the ring is three numbers: `_angle` (how far round),
## `_aside` (metres from the middle of the track) and `_lift` (metres above the
## plane of the ring). ring_planet.gd knows the shape of the hill; what lives
## on it is in sled_hill.gd.
##
## ring_planet.gd makes this and sets `world` and `station`. The player hands
## over to fly() on every physics step for as long as she is in it.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Decor := preload("res://scripts/decor.gd")
const SledHill := preload("res://scripts/sled_hill.gd")

enum Mode { WAITING, GOING_UP, SLEDDING, GOING_DOWN }

## How fast the sled goes on level snow, how much faster or slower a slope
## makes it, and what she can do about it herself. In metres per second.
## Uphill it loses less than it wins downhill, so that it still has the speed
## to fly a little over the tops.
const CRUISE := 14.5
const SLOPE_PULL := 26.0
const SLOPE_LOSS := 5.0
const PUSH := 3.5
const RUN_PUSH := 4.5
const BRAKE := 0.4
const SLOWEST := 5.0
const FASTEST := 25.0
## Steering: how fast she can move sideways.
const SIDE_SPEED := 8.5
const GRAVITY := 15.0
const JUMP_SPEED := 6.5
## How long the balloon takes to go up, and at least and at most to come down.
const UP_TIME := 5.0
const DOWN_SHORTEST := 4.5
const DOWN_LONGEST := 7.5
## This many stars give one coin, at the end of each round.
const STARS_PER_COIN := 3
## A child taps □ again and again: for this long after a ride (in physics
## steps) the sled does not take her up again, and for this long after the
## balloon has let go (in seconds) it does not come back.
const REST := 80
const AT_LEAST := 1.5

## Set by ring_planet.gd: the planet, and where the sled stands when nobody uses it.
var world
var station := Transform3D.IDENTITY
var mode := Mode.WAITING
## How many whole rounds she has done on this ride, and the stars since the last one.
var rounds := 0
var stars := 0
var hill: SledHill

var _model: Node3D
var _seat: Node3D
var _gold: Node3D
var _balloon: Node3D
var _snow: CPUParticles3D
var _hiss: AudioStreamPlayer
var _pilot: CharacterBody3D
var _time := 0.0
var _clock := 0.0
var _ride_time := 1.0
var _back_at := -REST
var _from := Transform3D.IDENTITY

var _angle := 0.0
var _aside := 0.0
var _lift := 0.0
var _speed := 0.0
var _side := 0.0
## How fast it is going up (+) or falling (-), and how long it has been in the air.
var _rise := 0.0
var _air := 0.0
var _gone := 0.0  # how far round she has come on this ride, in radians


func _ready() -> void:
	transform = station
	add_to_group("interactable")
	add_to_group("pointed_at")
	add_to_group("keep_clear")
	set_meta("radius", 3.0)
	_build()
	hill = SledHill.new()
	hill.name = "SledHill"
	hill.world = world
	hill.sled = self
	world.add_child.call_deferred(hill)


# ------------------------------------------------------------ at the station

func reach_distance(from: Vector3) -> float:
	if mode != Mode.WAITING or Engine.get_physics_frames() - _back_at < REST:
		return INF
	return from.distance_to(global_position) - 0.5


func prompt() -> String:
	match mode:
		Mode.WAITING:
			return "[E]  Laske mäkeä!"
		Mode.SLEDDING:
			return "[E]  Takaisin maahan" if _clock > AT_LEAST else ""
	return ""


func interact(who: Node) -> void:
	if mode != Mode.WAITING:
		return
	_pilot = who
	mode = Mode.GOING_UP
	_clock = 0.0
	_ride_time = UP_TIME
	_from = transform
	rounds = 0
	stars = 0
	_gone = 0.0
	# Just before the top of a hill, so that the ride begins with the long way down.
	_angle = -0.05
	_aside = 0.0
	_speed = 8.0
	_side = 0.0
	_rise = 0.0
	_air = 0.0
	_lift = world.ring_height(_angle, _aside)
	hill.restore()
	_gold.visible = Game.extra.get("gold_sled", false)
	who.pilot(self, _seat)
	who.girl.visible = true
	world.space.sled = self
	world.space.rig.take_off(RID(), global_position + global_basis.y)
	_guide("sled")
	Sfx.play("open")
	Game.toast.emit("Pallo nostaa sinut renkaalle!")


## What pointer.gd shows: the way to the sled, when she has landed and it is not in front of her.
func pointer_info() -> Dictionary:
	if mode != Mode.WAITING or world.space.rocket.in_flight() or world.space.player.indoors:
		return {}
	var away: float = world.planet.arc(global_position.normalized(), world.space.player.global_position.normalized())
	if away < 16.0 or (world.quest != null and not world.quest.pointer_info().is_empty()):
		return {}
	return {"point": global_position + global_basis.y * 6.0, "text": "Kelkkamäki", "color": Pal.SCARLET, "on_ground": true}


func _guide(kind: String) -> void:
	var hud := get_tree().root.find_child("Hud", true, false)
	if hud != null:
		hud.call("show_guide", kind)


# ------------------------------------------------------------ the ride

## Which way is up for her now: away from the planet at the station, and away
## from the ring when she is on it. space.gd turns the sky by this.
func up() -> Vector3:
	return global_basis.y.lerp(world.ring_up(), _on_ring()).normalized() if mode != Mode.SLEDDING else world.ring_up()


## How much the sky looks like space: it is dark and full of stars up on the ring.
func spaceness() -> float:
	return 0.72 * _on_ring()


## 0 at the station, 1 on the ring, in between on the way.
func _on_ring() -> float:
	match mode:
		Mode.GOING_UP:
			return smoothstep(0.0, 1.0, _clock / _ride_time)
		Mode.SLEDDING:
			return 1.0
		Mode.GOING_DOWN:
			return 1.0 - smoothstep(0.0, 1.0, _clock / _ride_time)
	return 0.0


## How fast she is going round, in metres per second.
func speed() -> float:
	return _speed if mode == Mode.SLEDDING else 0.0


func angle() -> float:
	return _angle


## True while the sled is in the air after a jump or over the top of a hill.
func in_air() -> bool:
	return mode == Mode.SLEDDING and _air > 0.1


## One step of the ride, called by the player while she is in the sled.
func fly(delta: float) -> void:
	var blocked := Game.input_blocked()
	_clock += delta
	match mode:
		Mode.GOING_UP:
			_float_up()
		Mode.SLEDDING:
			_slide(delta, blocked)
			hill.meet(_angle, _aside, _lift - world.ring_height(_angle, _aside), delta)
		Mode.GOING_DOWN:
			_float_down()
	if mode == Mode.WAITING:
		return  # she has just stepped out at the station
	_pilot.global_transform = _seat.global_transform.orthonormalized()
	_pilot.facing = -_pilot.global_basis.z
	_pilot.girl.global_basis = _pilot.global_basis
	_pilot.girl.speed = 0.0
	_pilot.girl.on_floor = true
	_watch(delta)
	Game.set_prompt("" if Game.ui_open else prompt())
	_hiss.volume_db = lerpf(-40.0, -13.0, clampf(_speed / FASTEST, 0.0, 1.0)) if mode == Mode.SLEDDING and _air < 0.1 else -60.0
	_hiss.pitch_scale = 1.1 + _speed * 0.03
	_snow.emitting = mode == Mode.SLEDDING and _air < 0.1 and _speed > 6.0
	if not blocked and mode == Mode.SLEDDING and _clock > AT_LEAST and Input.is_action_just_pressed("interact"):
		_call_balloon()


func _watch(delta: float) -> void:
	var rig = world.space.rig
	if mode == Mode.SLEDDING:
		# A little toward where she steers, and lower behind her when she is fast.
		var ahead: Vector3 = (world.ring_ahead(_angle) * maxf(_speed, 6.0) + world.ring_out(_angle) * _side * 0.35).normalized()
		rig.chase(delta, global_position + world.ring_up() * 1.1, ahead, world.ring_up(), 6.8,
				deg_to_rad(-15.0), clampf((_speed - 10.0) / 15.0, 0.0, 1.0))
	else:
		rig.chase(delta, global_position + global_basis.y * 1.6, -global_basis.z, global_basis.y, 10.5, deg_to_rad(-12.0), 0.0)


## One step of sledding.
func _slide(delta: float, blocked: bool) -> void:
	var stick := Vector2.ZERO
	if not blocked:
		stick = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var radius: float = world.RING_MIDDLE + _aside
	var on_snow := _air < 0.1
	# How steep it is here: metres up for every metre forward.
	var slope: float = (world.ring_height(_angle + 1.0 / radius, _aside) - world.ring_height(_angle - 1.0 / radius, _aside)) * 0.5
	var gold := 1.12 if Game.extra.get("gold_sled", false) else 1.0
	if on_snow:
		var want := CRUISE * gold - slope * (SLOPE_PULL if slope < 0.0 else SLOPE_LOSS)
		if stick.y < 0.0:
			want += PUSH * -stick.y
		if not blocked and Input.is_action_pressed("run"):
			want += RUN_PUSH
		if stick.y > 0.0:
			want *= lerpf(1.0, BRAKE, stick.y)
		want = clampf(want, SLOWEST, FASTEST)
		_speed = move_toward(_speed, want, (6.0 if want > _speed else 8.0) * delta)
	# Steering. In the air it answers more slowly.
	_side = move_toward(_side, stick.x * SIDE_SPEED * clampf(_speed / 10.0, 0.4, 1.0), (26.0 if on_snow else 10.0) * delta)
	var ground_was: float = world.ring_height(_angle, _aside)
	var angle_was := _angle
	_angle += _speed / radius * delta
	_aside += _side * delta
	if absf(_aside) > world.TRACK_HALF:
		# The snow bank gives her a soft push back.
		if absf(_side) > 2.5:
			Sfx.play("land", -10.0, 1.5)
		_aside = clampf(_aside, -world.TRACK_HALF, world.TRACK_HALF)
		_side = -signf(_aside) * minf(absf(_side) * 0.5, 3.0)
	_gone += _speed / radius * delta
	if _gone >= TAU:
		_gone -= TAU
		_round_done()

	# Up and down: it falls until the snow stops it. Where the hill drops away
	# under it faster than that, it flies.
	var ground: float = world.ring_height(_angle, _aside) + hill.ramp_height(_angle, _aside)
	ground_was += hill.ramp_height(angle_was, _aside)
	if on_snow or _lift < ground_was + 0.4:
		var leap: float = hill.leap(angle_was, _angle, _aside, _lift, _speed)
		if leap > -100.0:
			# Over the lip of a ramp: it flies right through the hoop.
			_rise = maxf(_rise, 0.0) if leap < 0.0 else leap
			_air = 0.1
			Sfx.play("jump", -2.0, 0.8)
			Sfx.play("whoosh", -10.0)
	if on_snow and not blocked and Input.is_action_just_pressed("jump"):
		_rise = maxf(_rise, 0.0) + JUMP_SPEED
		_lift = ground + 0.02
		_air = 0.1
		Sfx.play("jump", -4.0)
	_rise -= GRAVITY * delta
	_lift += _rise * delta
	if _lift <= ground:
		var climb := (ground - ground_was) / delta
		if _air > 0.35 and climb - _rise > 2.5:
			Sfx.play("land", -5.0, 0.8)
			hill.puff(global_position, 1.0)
			if _air > 1.5:
				Game.toast.emit("Hui, mikä hyppy!")
		_lift = ground
		_rise = climb
		_air = 0.0
	else:
		_air += delta
	_lay_down(delta)


## Puts the sled where the numbers say, leaning with the snow under it and into the turns.
func _lay_down(delta: float) -> void:
	var at: Vector3 = world.ring_out(_angle) * (world.RING_MIDDLE + _aside) + world.ring_up() * _lift
	var stand: Vector3 = world.ring_normal(_angle, _aside) if _air < 0.1 else world.ring_up()
	var way: Vector3 = world.ring_ahead(_angle) * maxf(_speed, 3.0) + world.ring_out(_angle) * _side
	if _air >= 0.1:
		way += world.ring_up() * clampf(_rise, -7.0, 6.0) * 0.6
	var ahead := (way - stand * way.dot(stand)).normalized()
	if _air >= 0.1:
		ahead = way.normalized()
		stand = (stand - ahead * stand.dot(ahead)).normalized()
	stand = stand.rotated(ahead, _side * 0.035)
	var wanted := Basis.looking_at(ahead, stand)
	transform = Transform3D(basis.orthonormalized().slerp(wanted, 1.0 - exp(-14.0 * delta)), at)


func _round_done() -> void:
	rounds += 1
	var coins := _cash_stars()
	var line := "Kierros %d valmis!" % rounds
	if coins > 0:
		line += " Tähdistä %s." % Game.coins_text(coins)
	elif rounds == 1:
		line += " Mäki ei lopu koskaan!"
	Game.toast.emit(line)
	Sfx.play("catch", -4.0)


## Turns the stars she has into coins. Gives how many coins that was.
func _cash_stars() -> int:
	var coins := ceili(float(stars) / STARS_PER_COIN)
	stars = 0
	if coins > 0:
		Game.coins += coins
		Game.save_game()
		Game.changed.emit()
	return coins


## She hit a snow cat or another sled: slower for a moment.
func bump(keep: float) -> void:
	_speed = maxf(SLOWEST, _speed * keep)


# ------------------------------------------------------------ the balloon

## Up from the station in a wide curve, and down onto the ring from above.
func _float_up() -> void:
	var t := _clock / _ride_time
	var k := smoothstep(0.0, 1.0, t)
	var goal: Transform3D = world.ring_frame(_angle, _aside)
	var start := _from.origin
	var over := start + _from.basis.y * 26.0
	var at := start.lerp(over, k).lerp(over.lerp(goal.origin, k), k)
	transform = Transform3D(_from.basis.orthonormalized().slerp(goal.basis.orthonormalized(), k), at)
	_sway()
	if t >= 1.0:
		mode = Mode.SLEDDING
		_clock = 0.0
		_hiss.play()
		_balloon.visible = false
		hill.puff(global_position, 0.6)
		Sfx.play("whistle", -6.0)
		Game.toast.emit("Juhuu! Ohjaa ja hyppää hyppyreistä!")


func _call_balloon() -> void:
	mode = Mode.GOING_DOWN
	_clock = 0.0
	_from = transform
	# The further round the ring she is, the longer the way back.
	var away := _from.origin.normalized().angle_to(station.origin.normalized())
	_ride_time = lerpf(DOWN_SHORTEST, DOWN_LONGEST, clampf(away / PI, 0.0, 1.0))
	_balloon.visible = true
	_hiss.stop()
	Sfx.play("close")
	var coins := _cash_stars()
	if coins > 0:
		Game.toast.emit("Tähdistä tuli %s!" % Game.coins_text(coins))


## Straight up off the ring first, then round the planet to the station.
func _float_down() -> void:
	var t := _clock / _ride_time
	var k := smoothstep(0.0, 1.0, t)
	var start := _from.origin
	var goal := station.origin
	var dir := start.normalized().slerp(goal.normalized(), k)
	var high := lerpf(start.length(), goal.length(), smoothstep(0.3, 1.0, t))
	var off_the_ring: Vector3 = world.ring_up() * 9.0 * smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(0.45, 0.95, t))
	var at := dir * high + off_the_ring
	transform = Transform3D(_from.basis.orthonormalized().slerp(station.basis.orthonormalized(), k), at)
	_sway()
	if t >= 1.0:
		_arrive()


func _sway() -> void:
	_balloon.rotation = Vector3(sin(_time * 1.3) * 0.05, 0.0, sin(_time * 1.7) * 0.06)


## Back at the station: she steps out beside the sled.
func _arrive() -> void:
	mode = Mode.WAITING
	_back_at = Engine.get_physics_frames()
	transform = station
	world.space.sled = null
	_snow.emitting = false
	_hiss.stop()
	_guide("")
	Sfx.play("land", -4.0)
	var up_here := station.origin.normalized()
	var out := (station.origin - station.basis.x * 1.7).normalized()
	var ahead: Vector3 = world.space.rig.forward(up_here)
	_pilot.step_out(out, out + ahead)
	world.space.rig.touch_down(out, RID())
	_pilot = null


func _process(delta: float) -> void:
	_time += delta
	if mode == Mode.WAITING:
		_sway()


# ------------------------------------------------------------ building

func _build() -> void:
	_model = Build.pivot(self)
	var red := Mat.pair(Pal.RED)
	var wood := Mat.pair(Pal.WOOD)
	var dark := Mat.pair(Pal.DARK)
	for side in [-1.0, 1.0]:
		# The runners, curling up at the front.
		Build.box(_model, Vector3(0.07, 0.07, 1.45), dark, Vector3(0.3 * side, 0.035, 0.06))
		Build.box(_model, Vector3(0.07, 0.07, 0.34), dark, Vector3(0.3 * side, 0.13, -0.78), Vector3(40.0, 0.0, 0.0))
		for z in [-0.45, 0.45]:
			Build.box(_model, Vector3(0.06, 0.2, 0.06), dark, Vector3(0.3 * side, 0.15, z))
		Build.box(_model, Vector3(0.05, 0.14, 1.2), red, Vector3(0.36 * side, 0.36, 0.1))
	for k in 5:
		Build.box(_model, Vector3(0.15, 0.05, 1.35), red if k % 2 == 0 else Mat.pair(Pal.CREAM), Vector3(-0.3 + k * 0.15, 0.27, 0.02))
	Build.box(_model, Vector3(0.72, 0.3, 0.07), red, Vector3(0.0, 0.37, -0.68), Vector3(-25.0, 0.0, 0.0))
	Build.box(_model, Vector3(0.72, 0.34, 0.07), red, Vector3(0.0, 0.44, 0.7), Vector3(-12.0, 0.0, 0.0))
	Build.cylinder(_model, 0.035, 0.035, 0.66, wood, Vector3(0.0, 0.5, -0.6), Vector3(0.0, 0.0, 90.0), 6)
	# A cat's face on the front board.
	for side in [-1.0, 1.0]:
		Build.cylinder(_model, 0.0, 0.11, 0.2, red, Vector3(0.24 * side, 0.6, -0.76), Vector3(-25.0, 0.0, 0.0), 4)
	_seat = Build.pivot(self, Vector3(0.0, 0.32, 0.22))
	# The golden runners and stars that the factory puts on at the end of the story.
	_gold = Build.pivot(self)
	var shiny := Mat.glow(Color("ffd94a"))
	for side: float in [-1.0, 1.0]:
		Build.box(_gold, Vector3(0.1, 0.09, 1.5), shiny, Vector3(0.3 * side, 0.035, 0.06))
		Build.box(_gold, Vector3(0.1, 0.09, 0.36), shiny, Vector3(0.3 * side, 0.13, -0.78), Vector3(40.0, 0.0, 0.0))
		for k in 5:
			var ray := Build.pivot(_gold, Vector3(0.395 * side, 0.37, 0.1), Vector3(k * 72.0, 0.0, 0.0))
			Build.cylinder(ray, 0.0, 0.04, 0.12, shiny, Vector3(0.0, 0.07, 0.0), Vector3.ZERO, 4).scale.x = 0.3
	_gold.visible = Game.extra.get("gold_sled", false)

	# The balloon, with ropes down to the sled, and cat's ears.
	_balloon = Build.pivot(self, Vector3(0.0, 0.4, 0.0))
	var skin := Mat.pair(Pal.RED)
	Build.sphere(_balloon, 1.7, skin, Vector3(0.0, 5.2, 0.0), Vector3(1.0, 1.1, 1.0), 18)
	Build.cylinder(_balloon, 1.0, 0.45, 1.3, skin, Vector3(0.0, 3.6, 0.0), Vector3.ZERO, 16)
	Build.torus(_balloon, 1.6, 1.78, Mat.pair(Pal.CREAM), Vector3(0.0, 5.2, 0.0))
	for side in [-1.0, 1.0]:
		Build.cylinder(_balloon, 0.0, 0.6, 1.1, skin, Vector3(0.95 * side, 6.9, 0.0), Vector3(0.0, 0.0, -24.0 * side), 10)
		Build.sphere(_balloon, 0.2, Mat.glow(Pal.COFFEE), Vector3(0.5 * side, 5.6, -1.58), Vector3(1.0, 1.3, 0.4), 8)
		for z in [-0.5, 0.5]:
			var low := Vector3(0.33 * side, 0.0, z)
			var high := Vector3(0.4 * side, 3.1, z * 0.7)
			var rope := Build.cylinder(_balloon, 0.018, 0.018, low.distance_to(high), dark, (low + high) * 0.5, Vector3.ZERO, 4)
			rope.basis = Basis(Quaternion(Vector3.UP, (high - low).normalized()))
	Build.sphere(_balloon, 0.13, Mat.pair(Pal.ROSE), Vector3(0.0, 5.25, -1.72), Vector3(1.3, 0.8, 0.5), 8)

	# Snow spraying up behind.
	_snow = CPUParticles3D.new()
	var flake := SphereMesh.new()
	flake.radius = 0.09
	flake.height = 0.18
	flake.radial_segments = 5
	flake.rings = 3
	_snow.mesh = flake
	_snow.material_override = Mat.glow(Pal.WHITE[0])
	_snow.amount = 40
	_snow.lifetime = 0.6
	_snow.local_coords = false
	_snow.direction = Vector3(0.0, 0.6, 1.0)
	_snow.spread = 35.0
	_snow.gravity = Vector3.ZERO
	_snow.initial_velocity_min = 2.0
	_snow.initial_velocity_max = 4.5
	_snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_snow.emission_box_extents = Vector3(0.35, 0.02, 0.2)
	_snow.position = Vector3(0.0, 0.06, 0.6)
	_snow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_snow.emitting = false
	add_child(_snow)

	_hiss = AudioStreamPlayer.new()
	_hiss.stream = Sfx.rumble()
	_hiss.volume_db = -60.0
	add_child(_hiss)
