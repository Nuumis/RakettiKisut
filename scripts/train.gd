extends Node3D
## The railway: a track right round the planet, a little wooden bridge where it
## crosses the river, a station in each town, and a small steam train that
## trundles from town to town for ever and can be ridden.
##
## How the train behaves, in plain words:
##   - It runs east round the loop, slows gently for each station, stands there
##     a little while, toots and sets off again. It never waits for anyone.
##   - She can jump into the wagon (or onto it) at any time, even while it moves,
##     and ride along standing. Inside the wagon E sits her on the bench, and
##     pressing E again stands her up. She gets off by simply jumping out.
##   - If she stands on the line in front of it, it toots and gently nudges her
##     aside instead of stopping.
##
## world.gd makes this script, sets `world` and adds it to the world. Everything
## is built here in _ready(); the engine and the wagon themselves are made by
## train_car.gd. Places along the line are given as an angle in radians round
## the planet, counted from the day station going east; the night station is
## exactly half way round (PI).

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Decor := preload("res://scripts/decor.gd")
const Planet := preload("res://scripts/planet.gd")
const Player := preload("res://scripts/player.gd")
const Car := preload("res://scripts/train_car.gd")
const Smoke := preload("res://scripts/rail/smoke.gd")
const Ride := preload("res://scripts/rail/ride.gd")
const Painted := preload("res://scripts/painted.gd")
const NightGate := preload("res://scripts/rail/night_gate.gd")
const Station := preload("res://scripts/rail/station.gd")

# ------------------------------------------------------------ the timetable

## Top speed in metres per second on a planet of the usual size, 40 metres. From
## one town to the other is about 126 m there, so with the gentle start and stop a
## ride takes roughly 40 seconds. On a bigger planet the train goes as many times
## faster, so that a ride takes as long.
const SPEED := 3.3
## How quickly it gathers speed, and how gently it slows for a station
## (metres per second, per second). Smaller is gentler.
const SPEED_UP := 0.9
const SLOW_DOWN := 0.9
## How long it stands at each station, in seconds.
const STATION_WAIT := 8.0
## Once she has sat down it stays at least this long, so the start never surprises her.
const SETTLE_TIME := 2.0

# ------------------------------------------------------------ manners

## The train watches the line this far ahead of its nose, and this far to
## either side of the middle of the line (metres).
const WATCH_AHEAD := 6.0
const WATCH_ASIDE := 1.6
## Beside the train (not ahead of it) she only holds it up when she is nearly
## touching it: closer to the middle of the line than this.
const BESIDE_ASIDE := 1.1
## After she has stepped aside it waits this long before it moves again.
const ALL_CLEAR_TIME := 0.8
## It toots at her only once, until the way has been clear for this long.
const TOOT_AGAIN_AFTER := 4.0
## Down in the river she is only out of the train's way when even the top of
## her head is well below the rails: when her feet are this far below ground level.
const UNDER_THE_RAILS := 1.0

# ------------------------------------------------------------ sounds

## One soft chug for every so many metres rolled: now and then, not all the
## time (at full speed this is one about every second and a bit).
const CHUG_EVERY := 4.4
## The chugging is heard within this many metres, the whistle a bit further.
## The loudness numbers are in decibels: more negative is quieter.
const CHUG_HEARING := 25.0
## Every chug is a cloud out of the chimney, if she is near enough to see it.
const SMOKE_SEEN := 90.0
const WHISTLE_HEARING := 55.0
const CHUG_LOUDNESS := -15.0
const WHISTLE_LOUDNESS := -3.0

# ------------------------------------------------------------ the bell of a station

## Rung for, the train hurries this much, and stays a little longer when it stands there already.
const HURRY := 1.45
const STAY := 9.0
## If it is behind the edge of the planet, it comes from no further away than this (metres along the line):
## she never sees it jump, and never waits long.
const COMES_FROM := 50.0
const OUT_OF_SIGHT := 62.0

# ------------------------------------------------------------ the track

## Each rail lies this far from the middle of the line; its top is this high
## above the smooth ground.
const RAIL_ASIDE := Car.RAIL_ASIDE
const RAIL_TOP := 0.12
const RAIL_THICK := 0.09
const SLEEPER_EVERY := 0.8
const SLEEPER_SIZE := Vector3(1.4, 0.1, 0.22)
const SLEEPER_TOP := 0.035

## The bridge: how wide its deck is, how far it carries on over dry ground at
## each end, and how high the top of the planks is above the smooth ground.
const BRIDGE_WIDE := 2.3
const BRIDGE_REACH := 1.0
const DECK_TOP := 0.02
const PLANK_THICK := 0.06
const PLANK_EVERY := 0.3
const TRESTLE_EVERY := 1.6
const POST_ASIDE := 0.8
## The deck only holds her up from above. When her feet are this far below
## ground level she is down in the river, and the deck lets her pass under it.
## That only happens while she is within UNDER_BRIDGE_NEAR metres of the bridge.
const UNDER_BRIDGE := 0.12
const UNDER_BRIDGE_NEAR := 4.0

# ------------------------------------------------------------ the stations

## The platform is a low wooden floor beside the line, on the plaza side.
## NEAR and FAR are its two long edges, in metres from the middle of the line.
const PLATFORM_NEAR := 1.0
const PLATFORM_FAR := 3.6
## It reaches this far along the line to either side of the station's middle.
const PLATFORM_HALF := 4.2
const PLATFORM_HIGH := 0.14
## Its edges slope so that she can simply walk on from any side: this many
## metres of slope for each metre of height.
const TRACK_EDGE_SLOPE := 1.4
const WALK_ON_SLOPE := 2.5
## The pale line painted along the edge by the track is this wide.
const EDGE_LINE := 0.22
## Where she is put down when she gets off: this far from the middle of the line.
const STEP_OFF_ASIDE := 1.7
## On a platform she may stand this close to the line without holding the train
## up: anywhere on its flat top, but not on the slope down to the rails.
const PLATFORM_SAFE := PLATFORM_NEAR

# ------------------------------------------------------------ the train

## The wagon's middle is the train's "place" (the engine is `_engine_ahead` metres
## ahead of it). NOSE and TAIL are the two ends of the train, measured from the
## middle of the engine and of the wagon.
const NOSE := Car.ENGINE_NOSE
const TAIL := Car.WAGON_TAIL

## Paler wood for the bridge deck and the platforms: a close relative of the
## wood colour in pal.gd.
const PLANKS := Car.PLANKS

## Set by world.gd before this is added to the world.
var world

## Where she sits: a marker on the wagon bench. Its -Z is the way she faces.
var seat: Node3D
## The two tunnels of branches (rail/night_gate.gd): into the night and into the morning.
var gates: Array[Node3D] = []
## How fast the train is going right now, in metres per second.
var speed := 0.0
## True while it stands at a station.
var at_station := true
## The station it stands at, or is on its way to: 0 is the day town, 1 the night town.
var station := 0
## How many times it has tooted at her for being in the way (handy for tests).
var toots := 0

## How high above the smooth ground the line runs, which train it is, its driver
## and its name. bridge_train.gd has others.
var raise := 0.0
var style := Car.STEAM
var driver_kind := "train"
var station_name := "ASEMA"

var _planet: Planet
var _player: Player
var R := Planet.RADIUS      # from the planet's middle to the ground
## How gently the ends of the platforms slope down: metres along for each metre down.
var end_slope := WALK_ON_SLOPE
var _r := R                 # and up to the line
var _top_speed := SPEED     # on a bigger planet it goes faster, so that a ride takes as long
var _axis := Vector3.ZERO   # the arrow at right angles to the whole track circle
var _start := Vector3.UP    # the day station
var _east := Vector3.RIGHT  # the way the train leaves the day station
var _sun := Vector3.UP

var _engine: Car
var _wagon: Car
var _engine_ahead: float = Car.ENGINE_TO_WAGON[Car.STEAM]
var _smoke: Smoke
var _ride: Ride
var _angle := 0.0           # where the wagon's middle is, in radians round the line
var _wait := STATION_WAIT   # seconds left to stand at the station
var _aboard := false        # she is sitting on our bench
var _frozen := false        # tests can stop the timetable
var _clear_for := 100.0     # seconds since she was last in the way
var _tooted := false
var _rolled := 0.0          # metres travelled, for the wheels and the chugging
var _next_chug := 0.0
var _chug_high := false
var _solid := true
var _called := -1           # the station whose bell has been rung
var _stations: Array[Station] = []
var _decks: Array[StaticBody3D] = []     # what she walks on, one for each bridge
var _deck_middles: Array[Vector3] = []   # the place in the middle of each bridge
var _deck_reaches: Array[float] = []     # "near this bridge", as a cosine


func _ready() -> void:
	_planet = world.planet
	_player = world.player
	_sun = world.sun_dir
	R = _planet.ground_radius
	_r = R + raise
	_top_speed = SPEED * R / Planet.RADIUS
	_find_line()
	if _axis == Vector3.ZERO:
		# No track on this planet: nothing to build and nothing to run.
		set_physics_process(false)
		return
	_east = _axis.cross(_start)
	# Move the train before the girl moves, so that when she copies the seat's
	# place it is already where it will be drawn.
	process_physics_priority = -10
	add_to_group("interactable")

	_build_track()
	_build_bridges()
	for which in 2:
		_build_station(which)
	_build_gates()
	_build_train()
	# The train carries her itself (see _physics_process), so the engine's own
	# moving-floor handling must stay out of it.
	_player.platform_floor_layers = 0
	_arrive(0)
	_move_train()


func _find_line() -> void:
	_axis = _planet.track_axis
	_start = _planet.track_start


## The place on the line at `angle`, and the way the train goes there.
func _dir(angle: float) -> Vector3:
	return (_start * cos(angle) + _east * sin(angle)).normalized()


func _ahead(angle: float) -> Vector3:
	return (_east * cos(angle) - _start * sin(angle)).normalized()


## The tunnel of branches and paper stars where the day ends, and the one where it begins again (rail/night_gate.gd).
func _build_gates() -> void:
	if raise > 0.0 or not world.has_method("night") or world.night_sky.is_empty():
		return
	for into_night: bool in [true, false]:
		# Where the sun stands just under the edge of the world.
		var angle := 0.0
		for i in 400:
			var here := TAU * i / 400.0
			if absf(_dir(here).dot(_sun) + 0.05) < 0.012 and (_ahead(here).dot(_sun) < 0.0) == into_night:
				angle = here
				break
		if angle == 0.0:
			continue
		var gate := NightGate.new()
		gate.name = "NightGate" if into_night else "MorningGate"
		gate.build(self, angle, into_night)
		add_child(gate)
		gates.append(gate)
		for i in 5:
			for s: float in [-2.2, 2.2]:
				world.note_thing(_spot(angle + (i - 2) * 4.0 / _r, s), 1.0)


# ------------------------------------------------------------ using the train

## 0 while she is in the wagon (standing or sitting), so the sit button is
## offered; otherwise "too far". Less than nothing while she sits, so nothing
## else can ever be nearer and the E key stays ours.
func reach_distance(from: Vector3) -> float:
	if from.distance_to(_player.global_position) > 3.0:
		return INF  # (asked about some other place, not where she is)
	if _her_aboard():
		return -1.0
	return 0.0 if _in_wagon() else INF


func prompt() -> String:
	if _her_aboard():
		return "[E]  Nouse"
	return "[E]  Istu" if _in_wagon() else ""


func interact(_who: Node) -> void:
	if _her_aboard():
		_stand_up()
	elif _in_wagon():
		_take_her_aboard()


func _take_her_aboard() -> void:
	_aboard = true
	_ride.sit_down()
	Sfx.play("blip", -4.0)


## Stands her up off the bench, on the wagon floor just in front of it.
func _stand_up() -> void:
	_aboard = false
	_ride.let_go()
	_player.leave(_dir(_angle), _dir(_angle + 0.1))
	_player.global_transform = Transform3D(_wagon.global_basis, _wagon.global_transform * Vector3(0.0, 0.64, 0.25))
	_player.facing = -_wagon.global_basis.z
	Sfx.play("blip", -4.0, 0.8)


## True when her feet are inside the wagon, above its floor. With
## `even_jumping` a jump inside it (up to a bit above the walls) counts too.
func _in_wagon(even_jumping := false) -> bool:
	var local := _wagon.to_local(_player.global_position)
	var top := 2.4 if even_jumping else 1.3
	return absf(local.x) < 0.62 and absf(local.z) < 1.2 and local.y > 0.5 and local.y < top


## True when she is standing on top of the engine, or on the coal behind it.
func _on_engine() -> bool:
	var local := _engine.to_local(_player.global_position)
	# From the boiler (1.45) up to the roof of the cab (2.08).
	return absf(local.x) < 0.7 and local.z > -1.45 and local.z < float(Car.ENGINE_BACK[style]) + 0.05 and local.y > 1.25 and local.y < 2.4


## True when she is up on the roof of the wagon (or about to come down on it).
func _on_wagon_roof() -> bool:
	var local := _wagon.to_local(_player.global_position)
	return absf(local.x) < 0.85 and absf(local.z) < 1.6 and local.y > Car.ROOF_TOP - 0.12 and local.y < 3.4


func _her_aboard() -> bool:
	if _aboard and not _player.riding:
		_aboard = false
		_ride.let_go()
	return _aboard


# ------------------------------------------------------------ running the train

func _physics_process(delta: float) -> void:
	var aboard := _her_aboard()
	# While she rides, the train stops being solid: she is not walking anyway,
	# and the camera can then swing freely round her without bumping into it.
	if _solid == aboard:
		_solid = not aboard
		_engine.set_solid(_solid)
		_wagon.set_solid(_solid)
	var on_roof := not aboard and _on_wagon_roof()
	_wagon.set_roof_solid(on_roof)
	# While she walks about in the wagon its roof is off. Sitting, the camera is inside with her.
	_wagon.open_roof(not aboard and not on_roof and _in_wagon(true))
	if aboard:
		_ride.step(delta)
	_let_her_under_the_bridge()

	# If she is standing in the wagon or on the engine, remember where she is on
	# it, so she can be carried along after the train has moved.
	# Inside the wagon counts even in the middle of a jump, so hopping in while
	# it moves carries her along instead of leaving her behind.
	var carrier: Node3D = null
	if not aboard:
		if _in_wagon(true):
			carrier = _wagon
		elif _player.is_on_floor() and _on_engine():
			carrier = _engine
		elif _player.is_on_floor() and on_roof:
			carrier = _wagon
	var carried_from := carrier.global_transform if carrier != null else Transform3D.IDENTITY

	# `gap` is how far ahead of the nose she stands, or INF if she is not in the way.
	var gap := INF if aboard or carrier != null else _gap_to_her()
	if gap < INF:
		_clear_for = 0.0
	else:
		_clear_for += delta
	if _clear_for > TOOT_AGAIN_AFTER:
		_tooted = false

	if _frozen:
		speed = 0.0
	elif at_station:
		_stand(delta)
	else:
		_roll(delta, gap)
	_move_train()

	if carrier != null:
		# Carry her: move her exactly as the car she stands on has moved.
		var moved := carrier.global_transform * carried_from.affine_inverse()
		_player.global_transform = moved * _player.global_transform
		_player.facing = moved.basis * _player.facing
	elif speed > 0.05:
		_push_her_along()


## One moment of standing at a station.
func _stand(delta: float) -> void:
	speed = 0.0
	_wait -= delta
	if _called == station:
		_called = -1
	if _wait <= 0.0 or (_called >= 0 and not _her_aboard() and not _in_wagon(true)):
		at_station = false
		station = 1 - station
		_whistle()
		_engine.hiss()


## One moment of rolling along toward the next station.
func _roll(delta: float, gap: float) -> void:
	var to_stop := fposmod(PI * station - _angle, TAU) * _r
	# Never faster than would still let it stop gently at the station.
	if _called >= 0:
		_come_nearer()
		to_stop = fposmod(PI * station - _angle, TAU) * _r
	var hurry := HURRY if _called >= 0 else 1.0
	var limit := minf(_top_speed * hurry, maxf(sqrt(2.0 * SLOW_DOWN * R / Planet.RADIUS * to_stop), 0.06))
	if gap < INF:
		# She is on the line ahead: toot to let her know (it never stops for her).
		_toot_at_her()
	speed = minf(speed + SPEED_UP * hurry * R / Planet.RADIUS * delta, limit)

	var step := speed * delta
	# The second test only guards against rounding: "a whole lap still to go"
	# can only mean it has just reached the station by a hair's breadth.
	if step >= to_stop or to_stop > TAU * _r - 0.01:
		_arrive(station)
		return
	_angle = fposmod(_angle + step / _r, TAU)
	_rolled += step

	_next_chug -= step
	if _next_chug <= 0.0:
		_next_chug += CHUG_EVERY
		_chug_high = not _chug_high
		var away := _distance_to_her()
		if away < SMOKE_SEEN:
			_engine.chug(1.0 if _chug_high else 0.55)
		if away < CHUG_HEARING:
			Sfx.play("chug" if style == Car.STEAM else "rail_clack", CHUG_LOUDNESS - 10.0 * away / CHUG_HEARING, 1.0 if _chug_high else 0.88)


## The bell of a station has been rung: the train answers, and comes as soon as it can.
func call_to(which: int) -> void:
	if at_station and station == which:
		# It is here already: the driver greets her and waits.
		_wait = maxf(_wait, STAY)
		_whistle()
		_engine.cat.wave(3.0)
		return
	_called = which
	_engine.whistle()
	# From far away one hears it only faintly.
	_sound_whistle(maxf(_distance_to_her(), 40.0))


## Behind the edge of the planet nobody sees it take a short way.
func _come_nearer() -> void:
	if _her_aboard() or _in_wagon(true) or _on_engine() or _on_wagon_roof():
		return
	var to_go := fposmod(PI * _called - _angle, TAU) * _r
	if station == _called and to_go <= COMES_FROM + 2.0:
		return
	var from := PI * _called - COMES_FROM / _r
	var her := _player.global_position
	if _wagon.global_position.distance_to(her) < OUT_OF_SIGHT or her.length() > _r + 6.0:
		return
	if (_dir(from) * _r).distance_to(her) < COMES_FROM * 0.8:
		return
	_angle = fposmod(from, TAU)
	station = _called
	speed = _top_speed


func _arrive(which: int) -> void:
	if _called == which:
		_called = -1
		_engine.cat.wave(3.0)
	station = which
	at_station = true
	_angle = PI * which
	speed = 0.0
	_wait = STATION_WAIT


## If she is in the train's way, this is how many metres ahead of its nose she
## stands (0 if she is right beside it or on it). Otherwise INF.
func _gap_to_her() -> float:
	# Look at where she is and also at where her feet are about to carry her, so
	# that the train has already stopped by the time she steps in beside it.
	var at := _player.global_position
	var soon := at + _player.velocity * get_physics_process_delta_time()
	if maxf(at.length(), soon.length()) < _r - UNDER_THE_RAILS:
		return INF  # deep in the river under the bridge: the train passes over her head
	if minf(at.length(), soon.length()) > _r + 3.0:
		return INF  # high above it, on the other line's bridge or with the jetpack
	return minf(_gap_to(at.normalized()), _gap_to(soon.normalized()))


## The same for one place on the planet: how far ahead of the nose it is if it
## is in the train's way, otherwise INF.
func _gap_to(dir: Vector3) -> float:
	var aside := dir.dot(_axis) * _r
	var along := atan2(dir.dot(_east), dir.dot(_start))
	var ahead := wrapf(along - _angle - (_engine_ahead + NOSE) / _r, -PI, PI) * _r
	# Once it has stopped for her she must step a little further away than the
	# distance that made it stop, so it does not dither when she stands on the edge.
	var extra := 0.25 if _clear_for < ALL_CLEAR_TIME else 0.0
	if ahead > WATCH_AHEAD + extra or ahead < -(_engine_ahead + NOSE + TAIL):
		return INF

	var limit := (WATCH_ASIDE if ahead > 0.0 else BESIDE_ASIDE) + extra
	for which in 2:
		var from_middle := absf(wrapf(along - PI * which, -PI, PI)) * _r
		if from_middle < PLATFORM_HALF + 0.5 and aside * (1.0 - 2.0 * which) > 0.0:
			# She is on this station's platform side: the platform itself is safe.
			limit = PLATFORM_SAFE + extra * 0.2
	if absf(aside) > limit:
		return INF
	return maxf(ahead, 0.0)


## If she is right in front of the moving engine, it gives her a gentle
## shove: forward the way it goes and out to whichever side she is on. The
## cars are solid too, so anything beside them is simply pushed by them.
func _push_her_along() -> void:
	var local := _engine.to_local(_player.global_position)
	var in_front := local.z < -NOSE + 0.3 and local.z > -NOSE - 0.9
	if not in_front or absf(local.x) > 0.95 or local.y > 1.6 or local.y < -0.6:
		return
	var side := signf(local.x)
	if side == 0.0:
		side = 1.0
	var forward := -_engine.global_basis.z
	var out := _engine.global_basis.x * side
	_player.push(forward * (speed + 1.2) + out * 2.2)


func _toot_at_her() -> void:
	if _tooted:
		return
	_tooted = true
	toots += 1
	_whistle()


func _whistle() -> void:
	var away := _distance_to_her()
	_engine.whistle()
	if away < WHISTLE_HEARING:
		_sound_whistle(away)


## The steam engine whistles, the tram rings its gong twice.
func _sound_whistle(away: float) -> void:
	var loud := WHISTLE_LOUDNESS - 18.0 * away / WHISTLE_HEARING
	if style == Car.STEAM:
		Sfx.play("whistle", loud)
		return
	Sfx.play("rail_gong", loud - 4.0, 1.0)
	get_tree().create_timer(0.26).timeout.connect(func() -> void: Sfx.play("rail_gong", loud - 5.0, 1.06))


func _distance_to_her() -> float:
	return _engine.global_position.distance_to(_player.global_position)


## Puts the wagon and the engine on the rails at the train's place, and lets
## them turn their wheels and light their lamps.
func _move_train() -> void:
	_wagon.transform = _on_track(_angle, RAIL_TOP)
	_engine.transform = _on_track(_angle + _engine_ahead / _r, RAIL_TOP)
	var lively := clampf(speed / _top_speed, 0.0, 1.0)
	# The same sum world.gd uses for day and night, but for where the train is.
	var night_here := 1.0 - smoothstep(-0.3, 0.25, _dir(_angle).dot(_sun))
	for car: Car in [_engine, _wagon]:
		car.roll(_rolled, lively)
		car.set_night(night_here)


## A bridge deck stops being solid while she is down in the river beside or
## under it, so it never stops her wading or swimming along underneath. The
## rest of the time it is an ordinary floor.
func _let_her_under_the_bridge() -> void:
	var at := _player.global_position
	var down_below := at.length() < _r - UNDER_BRIDGE
	var dir := at.normalized()
	for i in _decks.size():
		var open := down_below and dir.dot(_deck_middles[i]) > _deck_reaches[i]
		var layer := 0 if open else 1
		if _decks[i].collision_layer != layer:
			_decks[i].collision_layer = layer


# ------------------------------------------------------------ for tests and pictures

## Puts the train at `angle` radians round the line, standing still. At a
## station (0 or PI) it stands there as if just arrived; anywhere else it sets
## off for the next station.
func jump_to(angle: float) -> void:
	_angle = fposmod(angle, TAU)
	speed = 0.0
	if absf(wrapf(_angle, -PI, PI)) < 0.0005:
		_arrive(0)
	elif absf(_angle - PI) < 0.0005:
		_arrive(1)
	else:
		at_station = false
		station = 1 if _angle < PI else 0
	_move_train()


## True stops the timetable, so the train stays exactly where it is.
func freeze(on: bool) -> void:
	_frozen = on


# ------------------------------------------------------------ places on the line

## The place `angle` radians round the line and `aside` metres to one side of
## it. Positive `aside` is the side the day town's plaza is on.
func _spot(angle: float, aside: float) -> Vector3:
	var tilt := aside / _r
	return (_dir(angle) * cos(tilt) + _axis * sin(tilt)).normalized()


## The place at a station given in that station's own metres: x along the line
## (the same way in the world at both stations), z across it, where minus is
## the platform side, toward the plaza.
func _station_spot(which: int, x: float, z: float) -> Vector3:
	var flip := 1.0 - 2.0 * which
	return _spot(PI * which + flip * x / _r, -flip * z)


## Where something on the rails sits and which way it is turned: -Z is the way
## the train travels, +Y is up, and `lift` is its height above the smooth ground.
func _on_track(angle: float, lift: float) -> Transform3D:
	var up := _dir(angle)
	return Transform3D(Basis(-_axis, up, -_ahead(angle)), up * (_r + lift))


## Stands a model at `at`, `lift` metres above the smooth ground, with its
## front (-Z) turned toward the place `toward`.
func _put(node: Node3D, at: Vector3, toward: Vector3, lift: float) -> void:
	node.transform = Transform3D(_planet.upright_basis(at, toward), at * (_r + lift))
	if node.get_script() == null:
		Build.bake(node, true)
	add_child(node)
	Car.no_small_shadows(node)


## What goes round the whole planet is drawn in so many pieces: those behind the round edge rest, and the sun's shadows do not
## need the others either. (kyla)
const ARCS := 10

## Draws the same shape many times in one go.
func _batch(mesh: Mesh, mat: Material, frames: Array[Transform3D], shadows := false) -> void:
	if frames.size() < ARCS * 6:
		_batch_part(mesh, mat, frames, shadows)
		return
	for k in ARCS:
		_batch_part(mesh, mat, frames.slice(frames.size() * k / ARCS, frames.size() * (k + 1) / ARCS), shadows)


func _batch_part(mesh: Mesh, mat: Material, frames: Array[Transform3D], shadows: bool) -> void:
	if frames.is_empty():
		return
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = frames.size()
	for i in frames.size():
		batch.set_instance_transform(i, frames[i])
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = batch
	instance.material_override = mat
	if not shadows:
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
	if world.get("horizon") != null:
		var dir := frames[frames.size() / 2].origin.normalized()
		world.horizon.watch(instance, dir, maxf(frames[0].origin.distance_to(frames[-1].origin) * 0.5, 1.0) + 1.0, raise + 1.5)


# ------------------------------------------------------------ building the track

func _build_track() -> void:
	# Each rail is one big ring round the whole planet, pushed a little to one
	# side of the middle of the line.
	var tube := RAIL_THICK * 0.5
	var from_centre := _r + RAIL_TOP - tube
	var ring := sqrt(from_centre * from_centre - RAIL_ASIDE * RAIL_ASIDE)
	var rail := TorusMesh.new()
	rail.inner_radius = ring - tube
	rail.outer_radius = ring + tube
	rail.rings = 240
	rail.ring_segments = 6
	var lie_round_the_line := Basis(Quaternion(Vector3.UP, _axis))
	for side: float in [-1.0, 1.0]:
		var one := Build.add(self, rail, Mat.pair(Pal.DARK))
		one.transform = Transform3D(lie_round_the_line, _axis * (RAIL_ASIDE * side))
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	if raise > 0.0:
		return  # (those of the high line are a part of its bridge)
	# Wooden sleepers under the rails, all the way round. (Some lie a little crooked.)
	var count := roundi(TAU * _r / SLEEPER_EVERY)
	var clay := preload("res://scripts/clay.gd")
	for part in 8:
		var frames: Array[Transform3D] = []
		for i in range(count * part / 8, count * (part + 1) / 8):
			frames.append(_on_track(TAU * i / count, SLEEPER_TOP - SLEEPER_SIZE.y * 0.5).rotated_local(Vector3.UP, (PI if i % 2 == 0 else 0.0) + 0.05 * sin(i * 2.4)))
		_batch(clay.mesh("rail_sleeper"), clay.paint("rail_sleeper"), frames)
		world.horizon.watch(get_child(get_child_count() - 1), _dir(TAU * (part + 0.5) / 8.0), 26.0, 0.3)


## Walks round the line in small steps and builds a bridge wherever the ground
## dips away under it (where the river crosses).
func _build_bridges() -> void:
	var step := 0.1 / _r
	var dip_from := -1.0
	for i in int(TAU / step) + 1:
		var angle := i * step
		var dips := false
		for aside: float in [-BRIDGE_WIDE * 0.5, 0.0, BRIDGE_WIDE * 0.5]:
			if _planet.scoop(_spot(angle, aside)) > 0.0:
				dips = true
		if dips and dip_from < 0.0:
			dip_from = angle
		elif not dips and dip_from >= 0.0:
			_build_bridge(dip_from - BRIDGE_REACH / _r, angle + BRIDGE_REACH / _r)
			dip_from = -1.0


## A wooden trestle bridge carrying the line from `from` to `to` (angles round the line).
func _build_bridge(from: float, to: float) -> void:
	var long := (to - from) * _r
	var under := DECK_TOP - PLANK_THICK  # the underside of the planks

	# The deck: planks laid side by side across the line, some longer than others.
	var wood := Painted.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var tones := Painted.tones(PLANKS, 0.09)
	var dark := [Color("6e4833"), Color("4b2f24")]
	var pale := [Color("9a6845"), Color("6b432d")]
	var plank_count := maxi(1, roundi(long / PLANK_EVERY))
	for i in plank_count:
		var frame := _on_track(lerpf(from, to, (i + 0.5) / plank_count), DECK_TOP - PLANK_THICK * 0.5 + rng.randf_range(-0.005, 0.002)).rotated_local(Vector3.UP, rng.randf_range(-0.012, 0.012))
		wood.add(Painted.block(Vector3(BRIDGE_WIDE + rng.randf_range(-0.05, 0.10), PLANK_THICK, long / plank_count - 0.025), 0.014), frame, tones[rng.randi() % 4], 1.0)

	# A low beam along each edge, that follows the curve.
	var piece_count := maxi(1, ceili(long))
	var piece_long := long / piece_count
	for side: float in [-1.0, 1.0]:
		var line := []
		for i in piece_count + 1:
			line.append(_on_track(lerpf(from, to, float(i) / piece_count), DECK_TOP + 0.05) * Vector3(side * (BRIDGE_WIDE * 0.5 - 0.06), 0.0, 0.0))
		wood.add(Painted.bar(line, 0.13, 0.12, _axis, 0.03), Transform3D.IDENTITY, dark, 0.7)

	# Trestles: a cross beam under the deck on two round posts that stand on the river bed, with a brace between them.
	var trestle_count := maxi(2, roundi(long / TRESTLE_EVERY) + 1)
	for i in trestle_count:
		var angle := lerpf(from, to, float(i) / (trestle_count - 1))
		var tops := []
		var feet := []
		for side: float in [-1.0, 1.0]:
			var bed: float = _planet.height(_spot(angle, POST_ASIDE * side)) - _r
			var top := under - 0.14
			var bottom := bed - 0.3
			if top - bottom < 0.35:
				continue  # dry ground here: no post needed
			tops.append(_on_track(angle, top) * Vector3(-side * POST_ASIDE, 0.0, 0.0))
			feet.append(_on_track(angle, bottom) * Vector3(-side * (POST_ASIDE + 0.14), 0.0, 0.0))
			wood.add(Painted.tube([tops[-1], (tops[-1] as Vector3).lerp(feet[-1], 0.5) + _axis * 0.012, feet[-1]], [0.085, 0.095, 0.11], 7, 1), Transform3D.IDENTITY, pale, 0.8)
		if tops.is_empty():
			continue
		var cap := _on_track(angle, under - 0.07)
		var reach := BRIDGE_WIDE * 0.5 + 0.16
		wood.add(Painted.bar([cap * Vector3(-reach, 0.0, 0.0), cap * Vector3(reach, 0.0, 0.0)], 0.18, 0.15, cap.basis.y, 0.025), Transform3D.IDENTITY, dark, 0.8)
		if tops.size() == 2:
			var way := cap.basis.z * 0.10
			wood.add(Painted.bar([(tops[0] as Vector3).lerp(feet[0], 0.12) + way, (tops[1] as Vector3).lerp(feet[1], 0.72) + way], 0.11, 0.05, cap.basis.z, 0.012), Transform3D.IDENTITY, dark, 0.8)
	var shown := wood.shown(true)
	add_child(shown)
	world.horizon.watch(shown, _dir((from + to) * 0.5), long * 0.5 + 1.0, 0.4)

	# What she walks on: the deck, as a row of flat pieces.
	var deck := StaticBody3D.new()
	deck.collision_layer = 1
	deck.collision_mask = 0
	for i in piece_count:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(BRIDGE_WIDE, PLANK_THICK, piece_long + 0.02)
		shape.shape = box
		shape.transform = _on_track(lerpf(from, to, (i + 0.5) / piece_count), DECK_TOP - PLANK_THICK * 0.5)
		deck.add_child(shape)
	add_child(deck)
	_decks.append(deck)
	_deck_middles.append(_dir((from + to) * 0.5))
	_deck_reaches.append(cos((long * 0.5 + UNDER_BRIDGE_NEAR) / _r))


# ------------------------------------------------------------ building the stations

func _build_station(which: int) -> void:
	_build_platform(which)
	if raise == 0.0:
		# Nothing grows through its floor.
		for k in 6:
			for z: float in [-1.5, -3.0]:
				world.mown.append([_station_spot(which, -4.0 + k * 1.6, z), 1.25])
	var place := Station.new()
	place.train = self
	place.which = which
	add_child(place)
	_stations.append(place)


## The platform: a low wooden floor that follows the curve of the ground, with
## sloping edges all round so she can walk onto it from anywhere.
func _build_platform(which: int) -> void:
	var sunk := -0.06  # the foot of each slope is hidden just under the ground
	var rise := PLATFORM_HIGH - sunk
	# Across the platform from the track side to the plaza side: [metres from the line, height].
	var across := [
		[PLATFORM_NEAR - rise * TRACK_EDGE_SLOPE, sunk],
		[PLATFORM_NEAR, PLATFORM_HIGH],
		[PLATFORM_NEAR + EDGE_LINE, PLATFORM_HIGH],
		[PLATFORM_FAR, PLATFORM_HIGH],
		[PLATFORM_FAR + rise * WALK_ON_SLOPE, sunk],
	]
	# Rows of points along the platform. The first and last row lie at ground
	# level beyond its ends, which makes the sloping ends.
	var pieces := 14
	var rows: Array[PackedVector3Array] = []
	for i in range(-1, pieces + 2):
		var x := lerpf(-PLATFORM_HALF, PLATFORM_HALF, float(clampi(i, 0, pieces)) / pieces)
		var beyond := i < 0 or i > pieces
		if i < 0:
			x -= rise * end_slope
		elif i > pieces:
			x += rise * end_slope
		var row := PackedVector3Array()
		for point in across:
			var from_line: float = point[0]
			var height: float = sunk if beyond else point[1]
			row.append(_station_spot(which, x, -from_line) * (_r + height))
		rows.append(row)

	# The same shape is what she walks on; of what one sees it is only the dark slopes. The floor is of boards.
	var floor_faces := SurfaceTool.new()
	var edge_faces := SurfaceTool.new()
	for faces: SurfaceTool in [floor_faces, edge_faces]:
		faces.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rows.size() - 1:
		var a := rows[i]
		var b := rows[i + 1]
		var is_end := i == 0 or i == rows.size() - 2
		for j in 4:
			var faces := edge_faces if is_end or j == 0 or j == 3 else floor_faces
			_face(faces, a[j], b[j], b[j + 1])
			_face(faces, a[j], b[j + 1], a[j + 1])
	var mesh := ArrayMesh.new()
	floor_faces.commit(mesh)
	edge_faces.commit(mesh)
	mesh.surface_set_material(0, Mat.pair(Pal.DARK))
	mesh.surface_set_material(1, Mat.pair(Pal.DARK))

	# The same shape is both what you see and what she walks on.
	var platform := StaticBody3D.new()
	platform.collision_layer = 1
	platform.collision_mask = 0
	var shown := MeshInstance3D.new()
	shown.mesh = mesh
	platform.add_child(shown)
	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	platform.add_child(shape)
	add_child(platform)
	_lay_boards(which)


## The boards of a platform, each a little different, and the pale line along the edge by the track.
func _lay_boards(which: int) -> void:
	var wood := Painted.new()
	var tones := Painted.tones(PLANKS, 0.08)
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + which
	var many := 32
	var each := PLATFORM_HALF * 2.0 / many
	var along := PLATFORM_NEAR + EDGE_LINE
	for i in many:
		# Every board is of two, that meet now here and now there.
		var cut := along + (PLATFORM_FAR - along) * float([0.38, 0.66, 0.52][i % 3])
		var x := -PLATFORM_HALF + (i + 0.5) * each
		for piece: Array in [[along, cut], [cut, PLATFORM_FAR]]:
			var middle := (float(piece[0]) + float(piece[1])) * 0.5
			var at := _station_spot(which, x, -middle)
			var frame := Transform3D(_planet.upright_basis(at, _station_spot(which, x, 0.0)), at * (_r + PLATFORM_HIGH - 0.018 + rng.randf_range(-0.004, 0.003)))
			wood.add(Painted.block(Vector3(each - 0.016, 0.05, float(piece[1]) - float(piece[0]) - 0.012), 0.008), frame, tones[rng.randi() % 4], 1.0)
	for i in 7:
		var x := -PLATFORM_HALF + (i + 0.5) * PLATFORM_HALF * 2.0 / 7.0
		var at := _station_spot(which, x, -PLATFORM_NEAR - EDGE_LINE * 0.5)
		wood.add(Painted.block(Vector3(PLATFORM_HALF * 2.0 / 7.0 - 0.01, 0.06, EDGE_LINE - 0.01), 0.012),
				Transform3D(_planet.upright_basis(at, _station_spot(which, x, 0.0)), at * (_r + PLATFORM_HIGH - 0.016)), [Color("fbf4dc"), Color("d9cba6")], 0.5)
	var shown := wood.shown(false)
	add_child(shown)
	world.horizon.watch(shown, _station_spot(which, 0.0, -2.3), 5.0, raise + 0.3)


## Adds one flat three-cornered face, turned so that it faces away from the planet.
func _face(faces: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal := (c - a).cross(b - a)
	if normal.dot(a) < 0.0:
		var swap := b
		b = c
		c = swap
		normal = -normal
	normal = normal.normalized()
	for corner: Vector3 in [a, b, c]:
		faces.set_normal(normal)
		faces.add_vertex(corner)


# ------------------------------------------------------------ building the train

func _build_train() -> void:
	_engine_ahead = Car.ENGINE_TO_WAGON[style]
	_smoke = Smoke.new()
	add_child(_smoke)
	_wagon = Car.new()
	_wagon.kind = Car.WAGON
	_wagon.name = "Wagon"
	_engine = Car.new()
	_engine.kind = Car.ENGINE
	_engine.driver_kind = driver_kind
	_engine.watch = _player
	_engine.name = "Engine"
	for car: Car in [_wagon, _engine]:
		car.style = style
		car.smoke = _smoke
		add_child(car)
	seat = _wagon.seat
	_ride = Ride.new()
	_ride.train = self
	add_child(_ride)
