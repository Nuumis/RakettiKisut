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

# ------------------------------------------------------------ the timetable

## Top speed in metres per second. From one town to the other is about 126 m,
## so with the gentle start and stop a ride takes roughly 40 seconds.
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
const WHISTLE_HEARING := 55.0
const CHUG_LOUDNESS := -15.0
const WHISTLE_LOUDNESS := -3.0

# ------------------------------------------------------------ the track

const R := Planet.RADIUS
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

## The wagon's middle is the train's "place". The engine's middle is this far
## ahead of it; NOSE and TAIL are the two ends of the train, measured from the
## middle of the engine and of the wagon.
const ENGINE_AHEAD := Car.ENGINE_TO_WAGON
const NOSE := Car.ENGINE_NOSE
const TAIL := Car.WAGON_TAIL

## Paler wood for the bridge deck and the platforms: a close relative of the
## wood colour in pal.gd.
const PLANKS := Car.PLANKS

## Set by world.gd before this is added to the world.
var world

## Where she sits: a marker on the wagon bench. Its -Z is the way she faces.
var seat: Node3D
## How fast the train is going right now, in metres per second.
var speed := 0.0
## True while it stands at a station.
var at_station := true
## The station it stands at, or is on its way to: 0 is the day town, 1 the night town.
var station := 0
## How many times it has tooted at her for being in the way (handy for tests).
var toots := 0

## How high above the smooth ground the line runs, the colour of the train, the
## coat of its driver and what it says at the stations. bridge_train.gd has others.
var raise := 0.0
var paint: Array = Pal.RED
var driver_coat := [Pal.GREY, Pal.WHITE]
var station_name := "ASEMA"

var _planet: Planet
var _player: Player
var _r := R                 # from the planet's middle up to the line
var _axis := Vector3.ZERO   # the arrow at right angles to the whole track circle
var _start := Vector3.UP    # the day station
var _east := Vector3.RIGHT  # the way the train leaves the day station
var _sun := Vector3.UP

var _engine: Car
var _wagon: Car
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
var _decks: Array[StaticBody3D] = []     # what she walks on, one for each bridge
var _deck_middles: Array[Vector3] = []   # the place in the middle of each bridge
var _deck_reaches: Array[float] = []     # "near this bridge", as a cosine


func _ready() -> void:
	_planet = world.planet
	_player = world.player
	_sun = world.sun_dir
	_r = R + raise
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
	if raise == 0.0:
		_weed_platforms()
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
	_player.board(seat)
	Sfx.play("blip", -4.0)


## Stands her up off the bench, on the wagon floor just in front of it.
func _stand_up() -> void:
	_aboard = false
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


## True when she is standing on top of the engine.
func _on_engine() -> bool:
	var local := _engine.to_local(_player.global_position)
	# From the boiler (1.45) up to the roof of the cab (2.01).
	return absf(local.x) < 0.68 and absf(local.z) < 1.4 and local.y > 1.35 and local.y < 2.3


func _her_aboard() -> bool:
	if _aboard and not _player.riding:
		_aboard = false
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
	if _wait <= 0.0:
		at_station = false
		station = 1 - station
		_whistle()


## One moment of rolling along toward the next station.
func _roll(delta: float, gap: float) -> void:
	var to_stop := fposmod(PI * station - _angle, TAU) * _r
	# Never faster than would still let it stop gently at the station.
	var limit := minf(SPEED, maxf(sqrt(2.0 * SLOW_DOWN * to_stop), 0.06))
	if gap < INF:
		# She is on the line ahead: toot to let her know (it never stops for her).
		_toot_at_her()
	speed = minf(speed + SPEED_UP * delta, limit)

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
		if away < CHUG_HEARING:
			Sfx.play("chug", CHUG_LOUDNESS - 10.0 * away / CHUG_HEARING, 1.0 if _chug_high else 0.88)


func _arrive(which: int) -> void:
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
	var ahead := wrapf(along - _angle - (ENGINE_AHEAD + NOSE) / _r, -PI, PI) * _r
	# Once it has stopped for her she must step a little further away than the
	# distance that made it stop, so it does not dither when she stands on the edge.
	var extra := 0.25 if _clear_for < ALL_CLEAR_TIME else 0.0
	if ahead > WATCH_AHEAD + extra or ahead < -(ENGINE_AHEAD + NOSE + TAIL):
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
	if away < WHISTLE_HEARING:
		Sfx.play("whistle", WHISTLE_LOUDNESS - 18.0 * away / WHISTLE_HEARING)


func _distance_to_her() -> float:
	return _engine.global_position.distance_to(_player.global_position)


## Puts the wagon and the engine on the rails at the train's place, and lets
## them turn their wheels and light their lamps.
func _move_train() -> void:
	_wagon.transform = _on_track(_angle, RAIL_TOP)
	_engine.transform = _on_track(_angle + ENGINE_AHEAD / _r, RAIL_TOP)
	var lively := clampf(speed / SPEED, 0.0, 1.0)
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


## Draws the same shape many times in one go.
func _batch(mesh: Mesh, mat: Material, frames: Array[Transform3D], shadows := false) -> void:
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

	# Wooden sleepers under the rails, all the way round.
	var count := roundi(TAU * _r / SLEEPER_EVERY)
	var sleeper := BoxMesh.new()
	sleeper.size = SLEEPER_SIZE
	var frames: Array[Transform3D] = []
	for i in count:
		frames.append(_on_track(TAU * i / count, SLEEPER_TOP - SLEEPER_SIZE.y * 0.5))
	_batch(sleeper, Mat.pair(Pal.WOOD), frames)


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

	# The deck: planks laid side by side across the line.
	var plank_count := maxi(1, roundi(long / PLANK_EVERY))
	var plank := BoxMesh.new()
	plank.size = Vector3(BRIDGE_WIDE, PLANK_THICK, long / plank_count - 0.03)
	var planks: Array[Transform3D] = []
	for i in plank_count:
		planks.append(_on_track(lerpf(from, to, (i + 0.5) / plank_count), DECK_TOP - PLANK_THICK * 0.5))
	_batch(plank, Mat.pair(PLANKS), planks, true)

	# A low beam along each edge, in short straight pieces that follow the curve.
	var piece_count := maxi(1, ceili(long))
	var piece_long := long / piece_count
	var beam := BoxMesh.new()
	beam.size = Vector3(0.12, 0.1, piece_long + 0.02)
	var beams: Array[Transform3D] = []
	for i in piece_count:
		var frame := _on_track(lerpf(from, to, (i + 0.5) / piece_count), DECK_TOP + 0.05)
		for side: float in [-1.0, 1.0]:
			beams.append(frame.translated_local(Vector3(side * (BRIDGE_WIDE * 0.5 - 0.06), 0.0, 0.0)))
	_batch(beam, Mat.pair(Pal.DARK), beams)

	# Trestles: a cross beam under the deck on two posts that stand on the river bed.
	var trestle_count := maxi(2, roundi(long / TRESTLE_EVERY) + 1)
	var cap := BoxMesh.new()
	cap.size = Vector3(BRIDGE_WIDE + 0.24, 0.14, 0.18)
	var post := BoxMesh.new()
	post.size = Vector3(0.15, 1.0, 0.15)
	var caps: Array[Transform3D] = []
	var posts: Array[Transform3D] = []
	for i in trestle_count:
		var angle := lerpf(from, to, float(i) / (trestle_count - 1))
		var stands_in_river := false
		for side: float in [-1.0, 1.0]:
			var bed: float = _planet.height(_spot(angle, POST_ASIDE * side)) - _r
			var top := under - 0.14
			var bottom := bed - 0.3
			if top - bottom < 0.35:
				continue  # dry ground here: no post needed
			stands_in_river = true
			var frame := _on_track(angle, (top + bottom) * 0.5)
			frame = frame.translated_local(Vector3(-side * POST_ASIDE, 0.0, 0.0))
			posts.append(frame.scaled_local(Vector3(1.0, top - bottom, 1.0)))
		if stands_in_river:
			caps.append(_on_track(angle, under - 0.07))
	_batch(cap, Mat.pair(Pal.DARK), caps)
	_batch(post, Mat.pair(Pal.WOOD), posts, true)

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

	# The shelter stands at the back of the platform to one side of where the
	# path arrives, open toward the track.
	_put(_make_shelter(), _station_spot(which, -2.7, -2.9), _station_spot(which, -2.7, 0.0), PLATFORM_HIGH)

	# Some luggage waiting at the other end.
	_put(_make_luggage(), _station_spot(which, 3.4, -3.05), _station_spot(which, 3.0, 0.0), PLATFORM_HIGH)

	# A lantern on the other side of the path, leaning toward the wagon door.
	var lantern := Decor.lantern()
	_put(lantern, _station_spot(which, 1.7, -3.2), _station_spot(which, 0.6, -1.4), PLATFORM_HIGH)
	if which == 1:
		# Only the night station's lantern really shines: by day a light would
		# only make the sunlit ground too bright.
		var glow := OmniLight3D.new()
		glow.light_color = Car.LAMP_COLOR
		glow.light_energy = Car.LAMP_ENERGY
		glow.omni_range = 7.0
		glow.omni_attenuation = Car.LAMP_SPREAD
		glow.shadow_enabled = false
		glow.position = Vector3(0.0, 1.97, -0.45)
		lantern.add_child(glow)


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
			x -= rise * WALK_ON_SLOPE
		elif i > pieces:
			x += rise * WALK_ON_SLOPE
		var row := PackedVector3Array()
		for point in across:
			var from_line: float = point[0]
			var height: float = sunk if beyond else point[1]
			row.append(_station_spot(which, x, -from_line) * (_r + height))
		rows.append(row)

	# Three colours: the wooden floor, the pale line by the track, the dark slopes.
	var floor_faces := SurfaceTool.new()
	var line_faces := SurfaceTool.new()
	var edge_faces := SurfaceTool.new()
	for faces: SurfaceTool in [floor_faces, line_faces, edge_faces]:
		faces.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rows.size() - 1:
		var a := rows[i]
		var b := rows[i + 1]
		var is_end := i == 0 or i == rows.size() - 2
		for j in 4:
			var faces := edge_faces
			if not is_end and j == 1:
				faces = line_faces
			elif not is_end and j == 2:
				faces = floor_faces
			_face(faces, a[j], b[j], b[j + 1])
			_face(faces, a[j], b[j + 1], a[j + 1])
	var mesh := ArrayMesh.new()
	floor_faces.commit(mesh)
	line_faces.commit(mesh)
	edge_faces.commit(mesh)
	mesh.surface_set_material(0, Mat.pair(PLANKS))
	mesh.surface_set_material(1, Mat.pair(Pal.CREAM))
	mesh.surface_set_material(2, Mat.pair(Pal.DARK))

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


## Flowers and tufts of grass are sown all over the planet before the railway
## is built. This hides the ones that would poke up through a platform.
func _weed_platforms() -> void:
	var nothing := Basis.from_scale(Vector3.ZERO)
	for found in world.find_children("*", "MultiMeshInstance3D", true, false):
		var carpet: MultiMeshInstance3D = found
		if is_ancestor_of(carpet) or carpet.multimesh == null:
			continue
		var batch := carpet.multimesh
		if batch.transform_format != MultiMesh.TRANSFORM_3D:
			continue
		var to_world := carpet.global_transform
		for i in batch.instance_count:
			var own := batch.get_instance_transform(i)
			if _is_on_a_platform((to_world * own.origin).normalized()):
				batch.set_instance_transform(i, Transform3D(nothing, own.origin))


func _is_on_a_platform(dir: Vector3) -> bool:
	var aside := dir.dot(_axis) * _r
	var along := atan2(dir.dot(_east), dir.dot(_start))
	for which in 2:
		var from_line := aside * (1.0 - 2.0 * which)
		var from_middle := absf(wrapf(along - PI * which, -PI, PI)) * _r
		if from_middle < PLATFORM_HALF + 0.6 and from_line > PLATFORM_NEAR - 0.3 and from_line < PLATFORM_FAR + 0.6:
			return true
	return false


## A small roofed shelter with a bench and the station's name on top. Its open
## front is toward -Z; it stands on its own origin.
func _make_shelter() -> Node3D:
	var s := Node3D.new()
	var wood := Mat.pair(Pal.WOOD)
	var dark := Mat.pair(Pal.DARK)
	var cream := Mat.pair(Pal.CREAM)
	var red := Mat.pair(Pal.RED)

	# Four posts, a back wall toward the town, and beams under the roof.
	for x: float in [-1.14, 1.14]:
		for z: float in [-0.58, 0.58]:
			Build.box(s, Vector3(0.12, 2.3, 0.12), wood, Vector3(x, 1.05, z))
	Build.box(s, Vector3(2.28, 1.6, 0.08), cream, Vector3(0.0, 0.95, 0.58))
	Build.box(s, Vector3(2.3, 0.34, 0.1), dark, Vector3(0.0, 0.07, 0.58))
	for z: float in [-0.58, 0.58]:
		Build.box(s, Vector3(2.5, 0.12, 0.14), wood, Vector3(0.0, 2.2, z))

	# A striped roof with two sloping halves, like the awnings of the shops.
	for i in 7:
		var stripe := red if i % 2 == 0 else cream
		var x := -1.2 + i * 0.4
		Build.box(s, Vector3(0.4, 0.07, 0.96), stripe, Vector3(x, 2.4, -0.43), Vector3(-19.0, 0.0, 0.0))
		Build.box(s, Vector3(0.4, 0.07, 0.96), stripe, Vector3(x, 2.4, 0.43), Vector3(19.0, 0.0, 0.0))
	Build.box(s, Vector3(2.86, 0.09, 0.16), dark, Vector3(0.0, 2.57, 0.0))

	# The name board stands on the ridge and reads the same from both sides.
	for x: float in [-0.8, 0.8]:
		Build.box(s, Vector3(0.08, 0.3, 0.08), wood, Vector3(x, 2.7, 0.0))
	Build.box(s, Vector3(2.1, 0.64, 0.06), dark, Vector3(0.0, 3.1, 0.0))
	Build.box(s, Vector3(1.96, 0.5, 0.1), cream, Vector3(0.0, 3.1, 0.0))
	for side: float in [-1.0, 1.0]:
		var label := Label3D.new()
		label.text = station_name
		label.font_size = 96
		label.pixel_size = 0.0046 * minf(1.0, 6.0 / station_name.length())
		label.modulate = Pal.COFFEE
		label.outline_size = 0
		label.double_sided = false
		label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
		label.position = Vector3(0.0, 3.1, 0.056 * side)
		if side < 0.0:
			label.rotation_degrees = Vector3(0.0, 180.0, 0.0)
		s.add_child(label)

	# A bench to wait on, looking at the track.
	var bench := Decor.bench()
	bench.position = Vector3(0.0, 0.0, 0.2)
	s.add_child(bench)

	# Solid: the back wall and the two front posts.
	Decor.solid_box(s, Vector3(2.4, 2.3, 0.14), Vector3(0.0, 1.05, 0.58))
	for x: float in [-1.14, 1.14]:
		Decor.solid_box(s, Vector3(0.16, 2.3, 0.16), Vector3(x, 1.05, -0.58))
	return s


## A little pile of luggage waiting for the train: a crate, a red suitcase on
## top of it, and a bag standing beside. Its front is toward -Z.
func _make_luggage() -> Node3D:
	var pile := Node3D.new()
	var dark := Mat.pair(Pal.DARK)
	var cream := Mat.pair(Pal.CREAM)
	Build.box(pile, Vector3(0.62, 0.48, 0.5), Mat.pair(Pal.WOOD), Vector3(0.0, 0.2, 0.0))
	for x: float in [-0.2, 0.2]:
		Build.box(pile, Vector3(0.07, 0.5, 0.52), dark, Vector3(x, 0.2, 0.0))
	var suitcase := Build.pivot(pile, Vector3(0.02, 0.55, 0.0), Vector3(0.0, 14.0, 0.0))
	Build.box(suitcase, Vector3(0.52, 0.2, 0.36), Mat.pair(Pal.RED))
	for x: float in [-0.15, 0.15]:
		Build.box(suitcase, Vector3(0.06, 0.21, 0.37), cream, Vector3(x, 0.0, 0.0))
	Build.box(suitcase, Vector3(0.16, 0.05, 0.04), dark, Vector3(0.0, 0.0, -0.2))
	var bag := Build.pivot(pile, Vector3(0.62, 0.0, 0.08), Vector3(0.0, -18.0, 0.0))
	Build.box(bag, Vector3(0.4, 0.42, 0.24), Mat.pair(Pal.PLUM), Vector3(0.0, 0.17, 0.0))
	Build.box(bag, Vector3(0.42, 0.06, 0.26), cream, Vector3(0.0, 0.26, 0.0))
	Build.box(bag, Vector3(0.14, 0.05, 0.05), dark, Vector3(0.0, 0.41, 0.0))
	Decor.solid_box(pile, Vector3(1.1, 0.8, 0.54), Vector3(0.26, 0.35, 0.03))
	return pile


# ------------------------------------------------------------ building the train

func _build_train() -> void:
	_wagon = Car.new()
	_wagon.kind = Car.WAGON
	_wagon.paint = paint
	_wagon.name = "Wagon"
	_engine = Car.new()
	_engine.kind = Car.ENGINE
	_engine.paint = paint
	_engine.driver_coat = driver_coat
	_engine.watch = _player
	_engine.name = "Engine"
	add_child(_wagon)
	add_child(_engine)
	seat = _wagon.seat
