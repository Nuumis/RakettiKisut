extends Node3D
## A boat she can take out on the sea of the water planet. She steps in with □
## from the jetty, the beach or the water, and then:
##   left stick   go that way, just as when walking
##   ○            faster
##   □            fish over the bow; close to the beach: step ashore
##   ✕            jump into the water
## Boats float round the island, the jetty and each other by themselves. One
## that is left alone far away finds its own way back to the jetty.
##
## water_planet.gd makes these and sets `world`, `look` and the mooring.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Decor := preload("res://scripts/decor.gd")
const Planet := preload("res://scripts/planet.gd")
const Fishing := preload("res://scripts/fishing.gd")

const CRUISE := 5.0
const FAST := 8.5
const ACCEL := 4.5
const FISHING_BRAKE := 25.0
## How fast it turns, in radians per second.
const TURN := 2.4
## From its middle to what it must not touch, in metres.
const GIRTH := 1.25
## Within this of the beach she can step ashore.
const ASHORE := 6.5
## A boat left alone this far from her, for this long, goes back to the jetty.
const LEFT_BEHIND := 34.0
const LEFT_TIME := 15.0
## A child taps □ many times: for this many physics steps after she has got in,
## the same button does not put her ashore again.
const REST := 80

## Set by water_planet.gd. `look` is "rowboat", "sailboat" or "catboat".
var world
var look := "rowboat"
var mooring := Vector3.UP
var mooring_toward := Vector3.RIGHT

## Where it floats, which way it points, and how fast it goes.
var dir := Vector3.UP
var heading := Vector3.RIGHT
var speed := 0.0
## How fast it goes with the stick, and with ○ held down too.
var cruise := CRUISE
var fast := FAST

var _hull: Node3D
var _seat: Node3D
var _sail: Node3D
var _wake: CPUParticles3D
var _who: CharacterBody3D
var _time := randf() * 10.0
var _alone := 0.0
var _boarded_at := -REST
var _may_reel_in := false
var _turning := 0.0
var _near: Array = []  # what _in_the_way() gave on the last step


func _ready() -> void:
	process_physics_priority = -1  # it moves before she does, as she sits in it
	add_to_group("interactable")
	add_to_group("boat")
	_build()
	moor()


## Ties it up at the jetty.
func moor() -> void:
	dir = mooring
	heading = (mooring_toward - dir * mooring_toward.dot(dir)).normalized()
	speed = 0.0
	_float(0.0)


func is_ridden() -> bool:
	return _who != null


func reach_distance(from: Vector3) -> float:
	if is_ridden():
		# Stepping ashore comes before fishing; out at sea □ is for fishing.
		return 0.1 if near_beach() and not world.fishing.is_active() else INF
	return maxf(0.2, from.distance_to(global_position) - 1.0)


func prompt() -> String:
	if not is_ridden():
		return "[E]  Hyppää veneeseen"
	return "[E]  Nouse maihin" if _rested() else ""


func _rested() -> bool:
	return Engine.get_physics_frames() - _boarded_at >= REST


func interact(who: Node) -> void:
	if is_ridden():
		if _rested():
			_step_ashore()
		return
	_who = who
	_boarded_at = Engine.get_physics_frames()
	_alone = 0.0
	_who.board(_seat)
	_who.boat = self
	world.rig.glide_to(_seat.global_position + dir * 0.95)
	_guide("boat")
	Sfx.play("plop")


func near_beach() -> bool:
	return -world.planet.bank_distance(dir) < ASHORE


func _step_ashore() -> void:
	var island: Vector3 = world.planet.island_dir
	var out := (dir - island * dir.dot(island)).normalized()
	var angle: float = (world.ISLAND - 1.6) / Planet.RADIUS
	var spot := (island * cos(angle) + out * sin(angle)).normalized()
	var who := _let_go()
	who.leave(spot, island)
	world.rig.glide_to(who.global_position + spot * 0.95)
	Sfx.play("step")


## She is out of the boat, one way or another.
func _let_go() -> CharacterBody3D:
	var who := _who
	_who = null
	if who.boat == self:
		who.boat = null
	if who.boat == null:
		_guide("")  # (if she hopped into another boat, that one shows its own)
	return who


func _guide(kind: String) -> void:
	var hud := get_tree().root.find_child("Hud", true, false)
	if hud != null:
		hud.call("show_guide", kind)


func _physics_process(delta: float) -> void:
	_time += delta
	var wish := Vector3.ZERO
	if is_ridden() and _who.boat != self:
		_let_go()  # something else took her away
	if is_ridden():
		wish = _steering()
		if not Game.input_blocked() and not world.fishing.is_active() and Input.is_action_just_pressed("jump"):
			_jump()
	else:
		_wait_for_her(delta)
	_go(wish, delta)
	_float(delta)


## ✕: over the side, with a splash.
func _jump() -> void:
	var who := _let_go()
	var side := heading.cross(dir)
	who.global_position += side * 0.75 + dir * 0.3
	who.launch(dir * 4.5 + heading * speed * 0.6 + side * 4.5)
	Sfx.play("jump", -4.0)


## Which way she pushes the stick, as an arrow along the sea.
func _steering() -> Vector3:
	if Game.input_blocked():
		return Vector3.ZERO
	var stick := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var wish := Vector3.ZERO
	if stick.length() > 0.05:
		var forward: Vector3 = world.rig.forward(dir)
		wish = forward.cross(dir) * stick.x - forward * stick.y
	var fishing: Fishing = world.fishing
	if fishing.is_active():
		# The boat lies still while she fishes. Steering again reels the line in,
		# but not while she still holds the stick from before, or has a fish on the way.
		if wish == Vector3.ZERO:
			_may_reel_in = true
		elif _may_reel_in and fishing.state != Fishing.State.REEL and fishing.state != Fishing.State.FIGHT:
			fishing.stop()
		if fishing.is_active():
			return Vector3.ZERO
	_may_reel_in = false
	return wish


func _go(wish: Vector3, delta: float) -> void:
	var want := 0.0
	_turning = 0.0
	wish = _round_things(wish)
	if wish.length() > 0.05:
		var turn := heading.signed_angle_to(wish.normalized(), dir)
		_turning = clampf(turn, -1.0, 1.0)
		heading = heading.rotated(dir, clampf(turn, -TURN * delta, TURN * delta)).normalized()
		var top := fast if Input.is_action_pressed("run") else cruise
		want = top * minf(wish.length(), 1.0) * maxf(0.2, cos(turn))
	# While she fishes it stops almost at once, so that it does not drift over the float.
	var brake := FISHING_BRAKE if is_ridden() and world.fishing.is_active() else 3.0
	speed = move_toward(speed, want, (ACCEL if want > speed else brake) * delta)
	var was := dir
	var step := speed / Planet.RADIUS * delta
	dir = (dir * cos(step) + heading * sin(step)).normalized()
	_keep_clear()
	heading = (heading - dir * heading.dot(dir)).normalized()
	if speed > 1.0:
		# Pushing against something: it slows down instead of sliding on at full speed.
		var gone := was.angle_to(dir) * Planet.RADIUS / delta
		speed = minf(speed, maxf(2.0, gone + 1.0))


## Everything it must not touch: [where, how near it may come, whether it is
## small enough to steer round].
func _in_the_way() -> Array:
	var things := [[world.planet.island_dir, world.SHORE, false]]
	for thing in world.obstacles:
		things.append([thing[0], float(thing[1]) + GIRTH, thing.size() > 2])
	for other in world.cat_boats:
		things.append([other.dir, GIRTH * 2.0, true])
	for other in world.boats:
		if other != self:
			things.append([other.dir, GIRTH * 1.9, true])
	return things


## Bends the way she steers when something is right in front: along the beach
## and the jetty, and round the buoys and the other boats, so that holding the
## stick never leaves her stuck. Straight at the jetty or the beach it stops.
func _round_things(wish: Vector3) -> Vector3:
	var strength := wish.length()
	if strength < 0.05:
		return wish
	var asked := wish
	for thing in _near:
		var inward: Vector3 = thing[0] - dir * dir.dot(thing[0])
		if dir.angle_to(thing[0]) * Planet.RADIUS > float(thing[1]) + 0.7 or inward.length() < 0.001:
			continue
		inward = inward.normalized()
		var into := wish.dot(inward)
		if into <= 0.0:
			continue
		var along := wish - inward * into
		if thing[2]:
			if along.length() < 0.4 * strength:
				# Straight at it: round by the side it is already turning to.
				var side := inward.cross(dir)
				along = side if side.dot(heading) >= 0.0 else -side
			along = along.normalized()
			if _shore_that_way(along):
				along = -along  # no room between it and the jetty: round by the open side
			wish = along * strength
		elif along.length() < 0.15 * strength:
			return Vector3.ZERO
		else:
			wish = along.normalized() * maxf(along.length(), 0.6 * strength)
	if wish.dot(asked) < -0.7 * wish.length() * strength:
		# Bent right back from where she steers (the corner of the beach and the jetty): lie still.
		return Vector3.ZERO
	return wish


## Is the jetty or the beach right beside it on this side?
func _shore_that_way(way: Vector3) -> bool:
	for thing in _near:
		if thing[2] or dir.angle_to(thing[0]) * Planet.RADIUS > float(thing[1]) + 1.5:
			continue
		var inward: Vector3 = thing[0] - dir * dir.dot(thing[0])
		if way.dot(inward.normalized()) > 0.5:
			return true
	return false


## Moves it out of the island, the jetty, the buoys and the other boats.
func _keep_clear() -> void:
	_near = _in_the_way()
	for thing in _near:
		_push_away(thing[0], thing[1])


func _push_away(from: Vector3, least: float) -> void:
	var angle := least / Planet.RADIUS
	if from.angle_to(dir) >= angle:
		return
	var away := dir - from * dir.dot(from)
	away = away.normalized() if away.length() > 0.0001 else heading
	dir = (from * cos(angle) + away * sin(angle)).normalized()


## It rocks on the waves, and leans into its turns.
func _float(delta: float) -> void:
	var bob: float = sin(_time * 1.5) * 0.045 + world.planet.swell(dir)
	transform = Transform3D(Basis.looking_at(heading, dir), dir * (Planet.WATER_LEVEL + bob))
	var lean := _turning * speed * 0.025
	_hull.rotation = Vector3(sin(_time * 1.2) * 0.02 + speed * 0.008, 0.0,
			lerpf(_hull.rotation.z, sin(_time * 0.95 + 1.0) * 0.035 + lean, 1.0 - exp(-5.0 * delta)))
	if _sail != null:
		_sail.rotation.y = sin(_time * 0.8) * 0.12 - _turning * 0.35
	_wake.emitting = is_ridden() and speed > 1.5


func _wait_for_her(delta: float) -> void:
	var away: float = world.planet.arc(dir, world.player.global_position.normalized())
	if away < LEFT_BEHIND or world.planet.arc(dir, mooring) < 3.0:
		_alone = 0.0
		return
	_alone += delta
	if _alone > LEFT_TIME:
		_alone = 0.0
		moor()


# ------------------------------------------------------------ building

func _build() -> void:
	_hull = Build.pivot(self)
	var paint: Array = {"rowboat": Pal.RED, "sailboat": Pal.DENIM, "catboat": Pal.GINGER}[look]
	hull(_hull, paint, 1.0)
	_seat = Build.pivot(_hull, Vector3(0.0, 0.34, 0.45))
	Decor.solid_box(self, Vector3(1.15, 0.5, 2.7), Vector3(0.0, 0.0, 0.0))
	match look:
		"rowboat":
			for side in [-1.0, 1.0]:
				var oar := Build.pivot(_hull, Vector3(0.62 * side, 0.45, 0.1), Vector3(0.0, 0.0, 62.0 * side))
				Build.cylinder(oar, 0.03, 0.03, 1.5, Mat.pair(Pal.WOOD), Vector3(0.0, -0.45, 0.0), Vector3.ZERO, 6)
				Build.box(oar, Vector3(0.05, 0.45, 0.2), Mat.pair(Pal.CREAM), Vector3(0.0, -1.25, 0.0))
		"sailboat":
			Build.cylinder(_hull, 0.04, 0.05, 3.1, Mat.pair(Pal.WOOD), Vector3(0.0, 1.7, -0.45), Vector3.ZERO, 8)
			_sail = Build.pivot(_hull, Vector3(0.0, 0.35, -0.45))
			sail(_sail, [Pal.WHITE, Pal.RED])
			Build.box(_hull, Vector3(0.02, 0.22, 0.42), Mat.pair(Pal.RED), Vector3(0.0, 3.2, -0.22))
		"catboat":
			_build_cat_bow()
	_build_wake()


## The white water behind it.
func _build_wake() -> void:
	_wake = CPUParticles3D.new()
	var drop := SphereMesh.new()
	drop.radius = 0.1
	drop.height = 0.1
	drop.radial_segments = 6
	drop.rings = 3
	_wake.mesh = drop
	_wake.material_override = Mat.glow(Color("f2fdff"))
	_wake.amount = 26
	_wake.lifetime = 1.3
	_wake.local_coords = false
	_wake.direction = Vector3(0.0, 0.1, 1.0)
	_wake.spread = 30.0
	_wake.gravity = Vector3.ZERO
	_wake.initial_velocity_min = 0.3
	_wake.initial_velocity_max = 0.9
	_wake.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_wake.emission_box_extents = Vector3(0.5, 0.0, 0.2)
	_wake.position = Vector3(0.0, 0.03, 1.4)
	_wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wake.emitting = false
	add_child(_wake)


## The bow of the cat boat is a big cat's head, and the stern has a tail.
func _build_cat_bow() -> void:
	var fur := Mat.pair(Pal.GINGER)
	var head := Build.pivot(_hull, Vector3(0.0, 0.75, -1.45))
	Build.sphere(head, 0.42, fur, Vector3.ZERO, Vector3(1.1, 0.95, 0.9), 14)
	Build.sphere(head, 0.2, Mat.pair(Pal.CREAM), Vector3(0.0, -0.14, -0.28), Vector3(1.4, 0.8, 0.7), 10)
	Build.sphere(head, 0.06, Mat.pair(Pal.ROSE), Vector3(0.0, -0.04, -0.42), Vector3(1.3, 0.8, 0.7), 8)
	for side in [-1.0, 1.0]:
		Build.cylinder(head, 0.0, 0.18, 0.36, fur, Vector3(0.27 * side, 0.42, 0.0), Vector3(0.0, 0.0, -16.0 * side), 8)
		Build.cylinder(head, 0.0, 0.1, 0.22, Mat.pair(Pal.PINK), Vector3(0.265 * side, 0.4, -0.08), Vector3(0.0, 0.0, -16.0 * side), 8)
		Build.sphere(head, 0.07, Mat.glow(Pal.COFFEE), Vector3(0.18 * side, 0.1, -0.35), Vector3(1.0, 1.3, 0.5), 8)
		for k in 2:
			Build.box(head, Vector3(0.36, 0.02, 0.02), Mat.glow(Pal.WHITE[0]), Vector3(0.42 * side, -0.08 - k * 0.09, -0.28),
					Vector3(0.0, 0.0, 9.0 * side * (1 - 2 * k)))
	var joint := Build.pivot(_hull, Vector3(0.0, 0.4, 1.3), Vector3(30.0, 0.0, 0.0))
	for k in 4:
		Build.capsule(joint, 0.1, 0.45, fur if k < 3 else Mat.pair(Pal.CREAM), Vector3(0.0, 0.16, 0.0))
		joint = Build.pivot(joint, Vector3(0.0, 0.32, 0.0), Vector3(-26.0, 0.0, 0.0))


## A little wooden boat, about 2.8 m long at size 1, its bow toward -Z and its
## water line at y = 0.
static func hull(parent: Node3D, paint: Array, size: float) -> void:
	var h := Build.pivot(parent)
	h.scale = Vector3.ONE * size
	var side_paint := Mat.pair(paint)
	var rim := Mat.pair(Pal.CREAM)
	var floor_wood := Mat.pair(Pal.WOOD)
	Build.box(h, Vector3(0.9, 0.12, 1.9), floor_wood, Vector3(0.0, 0.02, 0.2))
	for side in [-1.0, 1.0]:
		# The sides lean out a little, and bend in toward the bow.
		Build.box(h, Vector3(0.09, 0.6, 1.95), side_paint, Vector3(0.55 * side, 0.13, 0.35), Vector3(0.0, 0.0, -13.0 * side))
		Build.box(h, Vector3(0.13, 0.08, 1.98), rim, Vector3(0.62 * side, 0.43, 0.35))
		Build.box(h, Vector3(0.09, 0.6, 1.0), side_paint, Vector3(0.33 * side, 0.15, -1.03), Vector3(0.0, 27.5 * side, -9.0 * side))
		Build.box(h, Vector3(0.13, 0.08, 1.08), rim, Vector3(0.37 * side, 0.46, -1.04), Vector3(0.0, 27.5 * side, 0.0))
	Build.box(h, Vector3(0.5, 0.12, 0.3), floor_wood, Vector3(0.0, 0.02, -0.88))
	Build.box(h, Vector3(1.08, 0.6, 0.09), side_paint, Vector3(0.0, 0.14, 1.32), Vector3(-8.0, 0.0, 0.0))
	Build.box(h, Vector3(1.28, 0.08, 0.13), rim, Vector3(0.0, 0.44, 1.35))
	Build.box(h, Vector3(0.12, 0.72, 0.14), rim, Vector3(0.0, 0.18, -1.5), Vector3(-14.0, 0.0, 0.0))
	for z in [0.5, -0.5]:
		Build.box(h, Vector3(1.12, 0.07, 0.34), floor_wood, Vector3(0.0, 0.27, z))


## A striped sail on `mast`, whose mast is at the middle: a triangle that reaches back (+Z).
static func sail(mast: Node3D, colors: Array) -> void:
	var rows := 6
	var low := 0.9
	var high := 2.75
	for k in rows:
		# One stripe: both sides of a flat piece that gets shorter toward the top.
		var bottom := lerpf(low, high, float(k) / rows)
		var top := lerpf(low, high, float(k + 1) / rows)
		var corners: Array[Vector3] = [
			Vector3(0.0, bottom, 0.05), Vector3(0.0, top, 0.05),
			Vector3(0.0, top, 0.05 + 1.75 * (1.0 - float(k + 1) / rows)),
			Vector3(0.0, bottom, 0.05 + 1.75 * (1.0 - float(k) / rows)),
		]
		var cloth := SurfaceTool.new()
		cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
		for side in [-1.0, 1.0]:
			for i in ([0, 2, 1, 0, 3, 2] if side > 0.0 else [0, 1, 2, 0, 2, 3]):
				cloth.set_normal(Vector3(side, 0.0, 0.0))
				cloth.add_vertex(corners[i] + Vector3(0.012 * side, 0.0, 0.0))
		Build.add(mast, cloth.commit(), Mat.pair(colors[k % colors.size()]))
	Build.cylinder(mast, 0.03, 0.03, 1.95, Mat.pair(Pal.WOOD), Vector3(0.0, 0.83, 0.95), Vector3(90.0, 0.0, 0.0), 6)
