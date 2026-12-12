extends "res://scripts/boat.gd"
## Her surfboard on the water planet. She stands on it and steers it like a
## boat, but it is quicker, it hops with ✕, and the waves (waves.gd) carry it
## along. □ gets off: ashore near the beach, otherwise into the water. While
## she swims, □ brings the board to her wherever it was.
##
## She gets it from Nelli the seal (bubble_quest.gd), who at the end of the
## story paints a star on it, which makes it faster still.

const SURF := 7.0
const SURF_FAST := 10.5
## Extra speed with a star on the board, and riding down a wave.
const STAR := 1.2
const ON_A_WAVE := 14.0
const HOP := 5.0
const FALL := 11.0

var _air := 0.0  # height above the water during a hop
var _rise := 0.0
var _spin := 0.0
var _nose := 0.0  # how far the wave tips the board; boat.gd sets the hull's own rocking afresh every step
var _riding_wave := 0.0
var _left_at := -REST  # when she last got off
var _stars: Node3D


func _ready() -> void:
	super()
	Game.changed.connect(_refresh)
	_refresh()


func _exit_tree() -> void:
	if Game.changed.is_connected(_refresh):
		Game.changed.disconnect(_refresh)


func _enter_tree() -> void:
	if _hull != null and not Game.changed.is_connected(_refresh):
		Game.changed.connect(_refresh)


func _refresh() -> void:
	visible = Game.has("surfboard")
	_stars.visible = Game.extra.get("star_board", false)


func reach_distance(from: Vector3) -> float:
	if not Game.has("surfboard"):
		return INF
	if is_ridden():
		return 0.1
	if Engine.get_physics_frames() - _left_at < REST:
		return INF  # one tap too many does not put her straight back on
	var on_the_beach: bool = world.planet.arc(from.normalized(), world.planet.island_dir) < world.ISLAND + 1.0
	var away := maxf(0.2, from.distance_to(global_position) - (2.6 if on_the_beach else 1.0))
	if world.player.swimming and from.distance_to(world.player.global_position) < 0.1:
		return minf(away, 1.9)  # it comes when she calls it
	return away


func prompt() -> String:
	if not is_ridden():
		return "[E]  Surffaa"
	if not _rested():
		return ""
	return "[E]  Nouse maihin" if near_beach() else "[E]  Hyppää veteen"


func interact(who: Node) -> void:
	if is_ridden():
		if not _rested() or _air > 0.0:
			return
		_left_at = Engine.get_physics_frames()
		if near_beach():
			_step_ashore()
		else:
			_into_the_water()
		return
	if who.swimming and from_her(who) > 3.0:
		dir = who.global_position.normalized()
		heading = (who.facing - dir * who.facing.dot(dir)).normalized()
		_float(0.0)
	_air = 0.0
	_rise = 0.0
	super(who)
	who.girl.sit(false)  # she stands on it
	_guide("surf")


func from_her(who: Node) -> float:
	return who.global_position.distance_to(global_position)


func _into_the_water() -> void:
	var who := _let_go()
	var side := heading.cross(dir)
	who.global_position += side * 0.6 + dir * 0.2
	who.launch(dir * 3.0 + side * 3.0)
	Sfx.play("plop")


## ✕: a hop, higher from the top of a wave.
func _jump() -> void:
	if _air > 0.0:
		return
	var wave: Array = world.waves.ride(dir)
	_rise = HOP + float(wave[0]) * 1.8
	_air = 0.01
	_spin = TAU if float(wave[0]) > 0.45 else 0.0
	Sfx.play("jump", -4.0)
	if _spin > 0.0:
		Sfx.play("sparkle", -6.0)


func _go(wish: Vector3, delta: float) -> void:
	var wave: Array = world.waves.ride(dir)
	var star := STAR if Game.extra.get("star_board", false) else 1.0
	cruise = SURF * star
	fast = SURF_FAST * star
	var kept := speed
	super(wish, delta)
	if not is_ridden():
		return
	if _air > 0.0:
		speed = maxf(speed, kept)  # nothing slows it down in the air
		_rise -= FALL * delta
		_air += _rise * delta
		if _air <= 0.0:
			_air = 0.0
			_spin = 0.0
			world.planet.splash(dir)
			Sfx.play("splash", -9.0)
	elif float(wave[0]) > 0.35:
		var way: Vector3 = wave[1]
		if wave[2] and (wish == Vector3.ZERO or wish.dot(way) > -0.2):
			# On the front of a wave: it takes the board along.
			var carry: float = world.waves.SPEED / Planet.RADIUS * delta
			if speed * heading.dot(way) < world.waves.SPEED:
				dir = (dir + way * carry * (1.0 - clampf(speed * heading.dot(way) / world.waves.SPEED, 0.0, 1.0))).normalized()
				_keep_clear()
				heading = (heading - dir * heading.dot(dir)).normalized()
			if wish == Vector3.ZERO:
				heading = heading.slerp((way - dir * way.dot(dir)).normalized(), 1.0 - exp(-1.5 * delta)).normalized()
			elif heading.dot(way) > 0.3:
				speed = move_toward(speed, ON_A_WAVE * star, 13.0 * delta)
			_riding_wave += delta
			if _riding_wave > 0.5:
				_riding_wave = 0.0
				Sfx.play("whoosh", -14.0, randf_range(0.7, 0.9))


func _float(delta: float) -> void:
	super(delta)
	position += dir * _air
	if _air > 0.0:
		_hull.rotation.x = clampf(_rise * 0.07, -0.35, 0.35)
		_nose = _hull.rotation.x
		_spin = maxf(0.0, _spin - TAU * 1.35 * delta)
	elif is_ridden():
		# The nose follows the slope of the wave.
		var step := 1.0 / Planet.RADIUS
		var slope: float = world.planet.swell((dir + heading * step).normalized()) - world.planet.swell((dir - heading * step).normalized())
		_nose = lerp_angle(_nose, atan2(slope, 2.0), 1.0 - exp(-8.0 * delta))
		_hull.rotation.x += _nose
		_hull.rotation.z = lerpf(_hull.rotation.z, _turning * 0.28, 1.0 - exp(-6.0 * delta))
	else:
		_nose = 0.0
	_hull.rotation.y = _spin


func _build() -> void:
	_hull = Build.pivot(self)
	# She stands a little sideways, as surfers do.
	_seat = Build.pivot(_hull, Vector3(0.0, 0.13, 0.1), Vector3(0.0, -38.0, 0.0))
	var board := Mat.cel(Color("ffe08a"), Color("dcae4c"))
	var stripe := Mat.pair(Pal.RED)
	Build.sphere(_hull, 0.5, board, Vector3(0.0, 0.07, 0.0), Vector3(0.62, 0.1, 2.1), 18)
	Build.sphere(_hull, 0.5, Mat.pair(Pal.WHITE), Vector3(0.0, 0.055, 0.0), Vector3(0.67, 0.09, 2.16), 18)
	Build.box(_hull, Vector3(0.07, 0.02, 1.7), stripe, Vector3(0.0, 0.117, 0.0))
	for side: float in [-1.0, 1.0]:
		Build.box(_hull, Vector3(0.035, 0.02, 1.3), Mat.cel(Color("35b5d6"), Color("2391b8")), Vector3(0.12 * side, 0.112, 0.05))
	var fin := Build.cylinder(_hull, 0.0, 0.14, 0.26, stripe, Vector3(0.0, -0.1, 0.8), Vector3(200.0, 0.0, 0.0), 4)
	fin.scale.x = 0.2
	# The star Nelli paints at the end.
	_stars = Build.pivot(_hull, Vector3(0.0, 0.13, -0.55))
	for k in 5:
		var ray := Build.pivot(_stars, Vector3.ZERO, Vector3(0.0, k * 72.0, 0.0))
		Build.cylinder(ray, 0.0, 0.07, 0.19, Mat.glow(Color("fff6c8")), Vector3(0.0, 0.0, -0.12), Vector3(-90.0, 0.0, 0.0), 4).scale.z = 0.2
	Build.sphere(_stars, 0.07, Mat.glow(Color("fff6c8")), Vector3.ZERO, Vector3(1.0, 0.25, 1.0), 8)
	_build_wake()
	_wake.position.z = 0.9
	_wake.emission_box_extents = Vector3(0.25, 0.0, 0.2)
