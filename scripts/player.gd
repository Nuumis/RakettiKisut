extends CharacterBody3D
## The girl you play as: walking, running and jumping around a round planet,
## and using whatever she is standing next to.
## `planet`, `rig` and `fishing` must be set before she is added to the world.

const Planet := preload("res://scripts/planet.gd")
const CameraRig := preload("res://scripts/camera_rig.gd")
const Fishing := preload("res://scripts/fishing.gd")
const Girl := preload("res://scripts/girl.gd")
const Items := preload("res://scripts/items.gd")
const Clone := preload("res://scripts/clone.gd")
const Jetpack := preload("res://scripts/jetpack.gd")
const Wings := preload("res://scripts/wings.gd")
const Soar := preload("res://scripts/soar.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Moves := preload("res://scripts/moves.gd")
const Eating := preload("res://scripts/eating.gd")

## How many copies of her (or of a cat) a magic banana makes.
const COPIES := 3
## The colours of her own light while she glows.
const GOLD_LIGHT := Color(1.0, 0.9, 0.62)
const PURPLE_LIGHT := Color(0.8, 0.55, 1.0)
const PURPLE_TINT := Color(0.86, 0.6, 1.0)
## How hard a tummy ache (a false chanterelle) makes her wobble about.
const WOBBLE := 0.9

const WALK_SPEED := 4.4
const RUN_SPEED := 8.2
const JUMP_SPEED := 7.3
const GRAVITY := 20.0
const GROUND_ACCEL := 42.0
const AIR_ACCEL := 22.0
## How slowly she loses speed in the air when the stick is let go.
const AIR_DRAG := 7.0
const TURN_SPEED := 15.0

# ---- Her tricks. All of them are done with ✕ and ○, and none is ever needed. ----

## Letting go of ✕ early makes a low hop: this much of the speed up is kept.
const SHORT_HOP := 0.75
## ✕ pressed this long before she lands still counts, in seconds.
const JUMP_EARLY := 0.15
## Jump after jump while running, each within this many seconds of landing: the
## second goes higher, and the third is a big spinning one.
const CHAIN_TIME := 0.24
const CHAIN_JUMPS := [1.0, 1.14, 1.42]
## ✕ in the air: a somersault that lifts her once more.
const FLIP_SPEED := 7.0
## ✕ beside a wall in the air: she kicks off it, this fast up and away from it.
const KICK_UP := 7.6
const KICK_AWAY := 6.2
## How long after the kick the stick does not pull her back to the wall, in seconds.
const KICK_LOCK := 0.18
## Pressed against a wall she slides down no faster than this.
const WALL_SLIDE := 2.4
## She can kick off walls this many times before she has to land.
const KICKS := 3
## ○ in the air: a dash straight ahead. At its end she is down to running speed at
## once, and it is this many seconds before she can dash again.
const DASH_SPEED := 14.5
const DASH_TIME := 0.15
const DASH_REST := 0.8
## She pulls herself up onto edges this high above her feet, if she jumps at them.
const LEDGE := 1.15
## ✕ in the water: she leaps out of it like a dolphin.
const LEAP_SPEED := 6.4
## After a fall faster than this she rolls on landing, if she is on the move.
const ROLL_FALL := 11.0
## How fast she walks while she takes aim, compared with her usual pace, and how
## quickly she turns to where she shoots.
const AIM_PACE := 0.55
const AIM_TURN := 22.0
## How close she has to be to a shop counter to use it, in metres.
const REACH := 2.4
const STEP_LENGTH := 1.2
## How hard she is pressed onto the ground while standing on it, in metres per second.
const STICK_SPEED := 1.0
## How long after leaving the ground she still counts as standing on it, in seconds.
const COYOTE_TIME := 0.12
## Water deeper than this (in metres) is for swimming; shallower is for wading.
const FLOAT_DEPTH := 0.5
const SWIM_SPEED := 2.3
const SWIM_ACCEL := 7.0
const ICE_ACCEL := 5.0
## How fast a trampoline throws her up at least and at most, in metres per second.
const TRAMPOLINE_BOUNCE := 8.5
const TRAMPOLINE_MOST := 14.0
## Nothing throws her up faster than this.
const HIGHEST_BOUNCE := 22.0
## How much harder she jumps after a soda.
const JUMP_BOOST := 1.45

var planet: Planet
var rig: CameraRig
var fishing: Fishing
var girl: Girl
var jetpack: Jetpack
var wings: Wings
## Flying off into space with the jetpack, and down on another planet (soar.gd).
var soar: Soar
## The grappling hook, which may pull her (hook.gd). Set by space.gd.
var hook: Node3D
## Taking aim (aiming.gd). Set by space.gd.
var aiming: Node3D
## The way she is facing, as an arrow along the ground.
var facing := Vector3.FORWARD

## True while she is sitting on something that carries her (the train).
var riding := false
## The boat she is sitting in, if any (boat.gd). She can fish from it.
var boat: Node3D
## True until her next step after launch(). While she rides, the engine still
## remembers the floor she stood on before, and that must not stop the launch.
var _thrown := false
## True while she is floating in deep water.
var swimming := false
## True while she is inside her home (a room high above the house, see home.gd).
var indoors := false
## 1 where it is day and 0 where it is night, set by world.gd. Her lollipop
## glow is turned down by day, when it would only wash the ground out.
var daylight := 1.0
## How dark the planet makes all lamps just now (1 is not at all); space.gd sets it.
var dark := 1.0

## How much longer ✕ counts as just pressed, in seconds.
var _want_jump := 0.0
## How long since she landed, and which jump in a row this is (0 is the first).
var _landed := 1.0
var _chain := 0
var _flips := 1    # somersaults left before she lands
var _dashes := 1   # dashes left
var _dash_rest := 0.0  # seconds before she can dash again
var _kicks := KICKS  # kicks off walls left before she lands
var _dash := 0.0   # seconds left of the dash
var _dash_way := Vector3.FORWARD
var _rising_jump := false  # going up from a jump, and ✕ still held
var _leap := 0.0   # leaping out of the water: seconds during which it does not hold her
var _lock := 0.0   # seconds during which the stick does not turn her back to the wall
var _wall := Vector3.ZERO  # which way the wall she touches faces
var _wall_time := 0.0
## What she stands on if it moves (the group "carries"), and where it was then.
var _carrier: Node3D
var _carrier_was := Transform3D.IDENTITY
var _dust := 0.0
var _climb := 0.0  # pulling herself up: seconds during which she keeps going over the edge

var _glow_light: OmniLight3D
var _wobble_time := 0.0
var _fall_speed := 0.0
var _push := Vector3.ZERO

## The rocket, while she is inside flying it (rocket.gd).
var _craft: Node3D
var _seat: Node3D
var _air_time := 0.0
var _since_step := 0.0
var _home := Transform3D.IDENTITY
var _under := 0.0           # how long she has been stuck under the ground
var _lift := 2.5            # how high above the ground she is put then
var _costume := "-"          # (area vaatteet) which costume is on, "-" before anybody has looked
var _costume_news := false   # and whether it has only just been put on
var _may_walk_off := false
## She has just jumped over to the planet next door: what is left of turning feet down (1 to 0), and how long it takes.
var _rolling := 0.0
const ROLL_TIME := 0.75
var _crossed := false  # until she stands on it
var _held_over := false  # until she lets go of ✕


func _ready() -> void:
	add_to_group("girl_body")
	collision_layer = 2
	collision_mask = 1 | 4  # 4: glass, which the camera sees through (greenhouse.gd)
	floor_snap_length = 0.35
	platform_floor_layers = 0  # (_carry() does it)
	platform_wall_layers = 0
	floor_max_angle = deg_to_rad(50.0)
	# Slide round things even when she bumps into them almost head-on.
	wall_min_slide_angle = 0.0

	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.24
	capsule.height = 1.0
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	shape.position = Vector3(0.0, 0.5, 0.0)
	add_child(shape)

	girl = Girl.new()
	add_child(girl)

	# Her own light, switched on only while a lollipop makes her glow.
	_glow_light = OmniLight3D.new()
	_glow_light.position = Vector3(0.0, 0.7, 0.0)
	_glow_light.omni_range = 7.0
	_glow_light.light_color = Color(1.0, 0.9, 0.62)
	_glow_light.shadow_enabled = false
	_glow_light.visible = false
	add_child(_glow_light)

	jetpack = Jetpack.new()
	jetpack.name = "Jetpack"
	jetpack.player = self
	add_child(jetpack)
	wings = Wings.new()
	wings.name = "Wings"
	wings.player = self
	add_child(wings)
	soar = Soar.new()
	soar.name = "Soar"
	soar.player = self
	add_child(soar)

	Game.changed.connect(_refresh_outfit)
	Game.effects_changed.connect(_refresh_effects)
	_refresh_outfit()
	_refresh_effects()


## Stands her on the ground at `dir`, looking toward the place `toward`. The spot is
## remembered, so she can be brought back if she ever falls out of the world.
func place(dir: Vector3, toward: Vector3) -> void:
	soar.stop()
	_rolling = 0.0
	girl.position = Vector3.ZERO
	_stand_at(dir, toward)
	_home = global_transform
	facing = -global_basis.z
	velocity = Vector3.ZERO
	_carrier = null
	if hook != null:
		hook.clear()
	if aiming != null:
		aiming.clear()
	if _seat != null:
		_seat = null
		boat = null
		riding = false
		girl.sit(false)
	girl.global_basis = global_basis
	if fishing.is_active():
		fishing.stop()
	rig.snap_to(self)


## Puts her on the ground at `dir`, facing the place `toward`.
func _stand_at(dir: Vector3, toward: Vector3) -> void:
	var ground := planet.ground_point(dir)
	global_transform = Transform3D(planet.upright_basis(dir.normalized(), toward), ground + planet.up_at(ground) * 0.05)


## Sits her down on `seat` and keeps her there, wherever it goes, until leave()
## is called. `seat` is a marker at the spot she sits on: its -Z is the way she
## faces and its +Y must point away from the planet.
func board(seat: Node3D) -> void:
	if fishing.is_active():
		fishing.stop()
	_seat = seat
	_carrier = null
	boat = null
	riding = true
	swimming = false  # she may climb into a boat from the water
	girl.swim(false)
	velocity = Vector3.ZERO
	girl.sit(true)
	# Nothing of what she was just doing goes on while she sits, or when she gets off.
	girl.turning = 0.0
	girl.skidding = false
	girl.on_wall = false
	_dash = 0.0
	_climb = 0.0
	_lock = 0.0
	_wall_time = 0.0
	_want_jump = 0.0
	_kicks = KICKS
	_rest_in_air()


## Gets her off whatever carries her and sends her flying with `speed` (a
## swing letting go, the end of a slide). She lands wherever that takes her.
func launch(speed: Vector3) -> void:
	_seat = null
	boat = null
	riding = false
	girl.sit(false)
	velocity = speed
	_thrown = true
	_air_time = COYOTE_TIME
	var up := Planet.up(global_position)
	var ahead := speed - up * speed.dot(up)
	if ahead.length() > 0.1:
		facing = ahead.normalized()


## She has jumped so far toward the planet next door that she falls that way now (space.gd, check_jump()): up is down. She
## goes on just as fast, still facing the way she faced, and turns over on her way until her feet are below her.
func turn_over(land: Node3D) -> void:
	var was := Planet.up(global_position)
	if hook != null and hook.pulling:
		end_pull(velocity)
	get_parent()._change_planet(land, true)
	# Her feet are now where her head was; her middle stays where it is.
	global_position += was
	var up := Planet.up(global_position)
	facing = (facing - up * facing.dot(up)).normalized()
	_dash_way = (_dash_way - up * _dash_way.dot(up)).normalized()
	_wall_time = 0.0
	_climb = 0.0
	_rising_jump = false
	_carrier = null
	global_basis = Basis.looking_at(facing, up)
	up_direction = up
	_rolling = 1.0
	_crossed = true
	_held_over = true
	_fall_speed = 0.0
	rig.turn_over()
	# If she ever has to be brought back, then to this side.
	var here: Node3D = land
	_home = Transform3D(planet.upright_basis(here.clearing(), planet.plaza_dir), planet.ground_point(here.clearing()) + here.clearing() * 0.05)
	Sfx.play("flip", -9.0, 0.7)


## Her body, a part of the way round from head down to feet down.
func _roll_over(delta: float, up: Vector3) -> void:
	if _rolling <= 0.0:
		return
	_rolling = 0.0 if is_on_floor() and _rolling < 0.5 else maxf(0.0, _rolling - delta / ROLL_TIME)
	var turn := PI * smoothstep(0.0, 1.0, _rolling)
	# (The same way round as the camera, whichever way she faces.)
	var axis := facing if facing.dot(-rig.global_basis.z) > -0.1 else -facing
	girl.global_basis = girl.global_basis.rotated(axis, turn)
	girl.global_position = global_position + up * 0.5 - up.rotated(axis, turn) * 0.5


## Gives her a shove with this speed (metres per second) on her next step.
func push(speed: Vector3) -> void:
	_push = speed


## On the ground, on a wall or thrown up by a trampoline: the tricks of the air
## can be done once more.
func _rest_in_air() -> void:
	_flips = wings.flaps() if wings.worn() else 1
	_dashes = 1


## Is she standing on something that moves?
func _find_carrier() -> void:
	for i in get_slide_collision_count():
		var thing := get_slide_collision(i).get_collider() as Node3D
		if thing != null and thing.is_in_group("carries"):
			_carrier = thing
			_carrier_was = thing.global_transform
			return


## What she stands on has moved since the last step: she comes along.
func _carry() -> void:
	if is_instance_valid(_carrier):
		var by := _carrier.global_transform * _carrier_was.affine_inverse()
		global_position = by * global_position
		facing = by.basis * facing
	_carrier = null


## Remembers the wall she has just touched in the air, if it can be kicked off.
func _feel_wall(up: Vector3) -> void:
	for i in get_slide_collision_count():
		var touch := get_slide_collision(i)
		var out := touch.get_normal()
		if absf(out.dot(up)) > 0.4:
			continue
		var thing := touch.get_collider() as Node
		if thing == null or thing.is_in_group("slippery") or thing.is_in_group("trampoline"):
			continue
		_wall = (out - up * out.dot(up)).normalized()
		_wall_time = 0.14
		return


## How high above her feet the edge of the wall in front of her is, or 0 if
## there is none within her reach, or no room to stand on it.
func _edge_above(up: Vector3) -> float:
	var space := get_world_3d().direct_space_state
	var over := global_position + up * (LEDGE + 0.1) - _wall * 0.5
	var look := PhysicsRayQueryParameters3D.create(over, over - up * LEDGE, collision_mask, [get_rid()])
	var hit := space.intersect_ray(look)
	if hit.is_empty() or (hit["normal"] as Vector3).dot(up) < 0.75 or (hit["collider"] as Node).is_in_group("slippery"):
		return 0.0
	var high := ((hit["position"] as Vector3) - global_position).dot(up)
	if high < 0.12 or high > LEDGE:
		return 0.0
	var top: Vector3 = hit["position"]
	var room := PhysicsRayQueryParameters3D.create(top + up * 0.1, top + up * 1.0, collision_mask, [get_rid()])
	return high if space.intersect_ray(room).is_empty() else 0.0


## True when what she landed on last is a trampoline (or a lily leaf).
func _on_trampoline() -> bool:
	return _bounciness() > 0.0


## How bouncy the thing she landed on last is: 1 for the trampoline, less for
## a lily leaf, 0 for anything that does not bounce.
func _bounciness() -> float:
	for i in get_slide_collision_count():
		var thing := get_slide_collision(i).get_collider()
		if thing is Node and (thing as Node).is_in_group("trampoline"):
			return float((thing as Node).get_meta("bounce", 1.0))
	return 0.0


## She climbs into the rocket or the sled and steers it herself: from now on
## `craft` moves her, until it calls step_out().
func pilot(craft: Node3D, seat: Node3D) -> void:
	board(seat)
	_craft = craft
	swimming = false
	jetpack.burning = false  # lift() is not asked again before she steps out
	girl.visible = false


## She climbs out of the rocket or the sled onto the ground at `dir`, facing the place
## `toward`. Unlike place(), this leaves the camera to glide over to her.
func step_out(dir: Vector3, toward: Vector3) -> void:
	_craft = null
	leave(dir, toward)
	girl.visible = true
	girl.celebrate()
	_home = global_transform


## Gets her up again and stands her on the ground at `dir`, facing the place `toward`.
func leave(dir: Vector3, toward: Vector3) -> void:
	_seat = null
	boat = null
	riding = false
	girl.sit(false)
	_stand_at(dir, toward)
	facing = -global_basis.z
	velocity = Vector3.ZERO
	_air_time = 0.0


## One step of being carried: she simply stays on the seat.
func _ride(delta: float) -> void:
	if not is_instance_valid(_seat):
		riding = false
		girl.sit(false)
		return
	global_transform = _seat.global_transform.orthonormalized()
	facing = -global_basis.z
	jetpack.lift(delta, 0.0, false, false)
	wings.lift(delta, 0.0, false, false)
	girl.global_basis = global_basis
	if boat != null and _takes_aim():
		# She turns round on her bench to where she shoots.
		girl.global_basis = Basis.looking_at(rig.forward(global_basis.y), global_basis.y)
	girl.speed = 0.0
	girl.on_floor = true
	velocity = Vector3.ZERO
	rig.follow(delta)
	girl.visible = rig.reach() > 0.8
	_use_things(Game.input_blocked())


## Turns her to face a place on the planet.
func face_toward(dir: Vector3) -> void:
	var up := Planet.up(global_position)
	var to := dir - up * dir.dot(up)
	if planet.cube_edge > 0.0:
		to = dir - global_position
		to -= up * to.dot(up)
	if to.length() > 0.001:
		facing = to.normalized()


func _physics_process(delta: float) -> void:
	if _glow_light.visible:
		_glow_light.light_energy = lerpf(2.4, 0.45, daylight) / dark  # (also while something carries her)
	if _craft != null:
		_craft.call("fly", delta)
		return
	if riding:
		_ride(delta)
		return

	# "Up" is straight away from the planet. Stand the body upright for wherever
	# she is now, and keep her facing along the ground.
	if soar.on:
		soar.fly(delta)
		return
	_carry()
	if not indoors:
		get_parent().check_jump()
	var up := Planet.up(global_position)
	var place := planet.beneath(global_position)
	up_direction = up
	global_basis = (Basis(Quaternion(global_basis.y.normalized(), up)) * global_basis).orthonormalized()
	facing = (facing - up * facing.dot(up)).normalized()

	if hook != null and hook.pulling:
		_fly_after_hook(delta, up)
		return

	var blocked := Game.input_blocked()
	var wish := Vector3.ZERO
	if not blocked:
		var stick := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		if stick.length() > 0.05:
			var forward := rig.forward(up)
			var right := forward.cross(up)
			wish = right * stick.x - forward * stick.y
	if wish != Vector3.ZERO and Game.has_effect("dizzy"):
		# A tummy ache: she cannot quite walk straight.
		_wobble_time += delta
		wish = wish.rotated(up, sin(_wobble_time * 2.7) * WOBBLE)
	if fishing.is_active():
		# Walking away reels the line in. But only a push that starts after the
		# cast counts (she may still be holding the key that walked her here),
		# and never while a hooked fish is on its way in.
		if wish == Vector3.ZERO:
			_may_walk_off = true
		elif _may_walk_off and fishing.lets_go(wish, delta):
			fishing.stop()
		if fishing.is_active():
			wish = Vector3.ZERO
	else:
		_may_walk_off = false

	# ✕ is remembered for a moment, so that pressing it just before she lands works too.
	var free := not blocked and not fishing.is_active()
	# (Not the press that has just thrown her off the swing or the boat.)
	_want_jump = JUMP_EARLY if free and not _thrown and Input.is_action_just_pressed("jump") else maxf(0.0, _want_jump - delta)
	var held_jump := free and Input.is_action_pressed("jump")
	_leap = maxf(0.0, _leap - delta)
	_lock = maxf(0.0, _lock - delta)
	_dash_rest = maxf(0.0, _dash_rest - delta)
	_wall_time = maxf(0.0, _wall_time - delta)
	_landed += delta

	# Water. `depth` is how deep the water is where she is. Where it is deeper
	# than FLOAT_DEPTH she floats, with her feet that far under the surface,
	# and swims. In shallower water she wades along the bottom.
	var depth := planet.water_depth(place)
	var feet := global_position.length()
	var float_feet := planet.water_level - FLOAT_DEPTH
	if depth > FLOAT_DEPTH:
		float_feet += planet.swell(place)
	var was_swimming := swimming
	# A burning jetpack lifts her out of the water.
	swimming = depth > FLOAT_DEPTH and feet < float_feet + 0.35 and not jetpack.burning and _leap <= 0.0
	if was_swimming and not swimming and jetpack.burning:
		_air_time = COYOTE_TIME  # she is in the air from now on, or the jetpack would stop at once
	var wading := not swimming and depth > 0.05 and feet < planet.water_level
	if swimming and fishing.is_active():
		fishing.stop()

	# Split her speed into "along the ground" and "up or down", change each, and join them again.
	# "Grounded" forgives a split second without contact, so tiny ridges in the
	# ground never count as being in the air.
	var grounded := _air_time < COYOTE_TIME
	var rising := velocity.dot(up)
	var along := velocity - up * rising
	var taking_aim: bool = aiming != null and aiming.is_on()
	var running := not blocked and not taking_aim and Input.is_action_pressed("run")
	var icy: bool = grounded and not indoors and _on_ice(place)
	var top_speed := RUN_SPEED if running else WALK_SPEED * (AIM_PACE if taking_aim else 1.0)
	var push := GROUND_ACCEL
	if swimming:
		top_speed = SWIM_SPEED
		push = SWIM_ACCEL
	elif wading:
		top_speed *= lerpf(1.0, 0.6, clampf(depth / FLOAT_DEPTH, 0.0, 1.0))
	elif not grounded:
		if wings.gliding:
			top_speed = Wings.GLIDE_SPEED
		push = 0.0 if _lock > 0.0 else AIR_ACCEL if wish != Vector3.ZERO else AIR_DRAG
	elif icy:
		# She slides: slow to get going, and slow to stop.
		top_speed *= 1.25
		push = ICE_ACCEL
	along = along.move_toward(wish * top_speed, push * delta)
	var weight: float = GRAVITY * (1.0 if indoors else planet.pull * get_parent().here.lightness(global_position))
	if swimming:
		# Floating: drift gently up or down to the floating height instead of falling.
		if not was_swimming and rising < -2.0:
			Sfx.play("splash", -2.0)
			planet.splash(global_position)
		rising = clampf((float_feet - feet) * 6.0, -2.5, 2.5)
		_air_time = 0.0
	elif not _thrown and is_on_floor() and _on_trampoline():
		# Boing! The harder she lands, the higher she goes; pressing jump as she
		# lands sends her higher still.
		var springy := _bounciness()
		rising = clampf(maxf(TRAMPOLINE_BOUNCE, _fall_speed * 0.85), TRAMPOLINE_BOUNCE, TRAMPOLINE_MOST) * springy
		if held_jump:
			rising = minf(rising + 3.0, TRAMPOLINE_MOST * maxf(1.0, springy))
		rising = minf(rising, HIGHEST_BOUNCE)
		if Game.has_effect("jump"):
			rising *= JUMP_BOOST
		_air_time = COYOTE_TIME
		grounded = false
		_rising_jump = false
		_want_jump = 0.0
		_kicks = KICKS
		_rest_in_air()
		girl.jump()
		Sfx.play("jump", -6.0, 1.35)
	elif not _thrown and is_on_floor():
		# A gentle push into the ground. With exactly zero, rounding sometimes
		# makes the engine think she is rising, and then it lets go of the floor.
		rising = -STICK_SPEED
	else:
		rising -= weight * delta
		_fall_speed = maxf(0.0, -rising)
	_thrown = false

	var airborne := not grounded and not swimming
	if _want_jump > 0.0:
		if swimming:
			# Out of the water like a dolphin.
			_want_jump = 0.0
			_leap = 0.35
			swimming = false
			rising = LEAP_SPEED * (JUMP_BOOST if Game.has_effect("jump") else 1.0)
			along += facing * 1.5
			_air_time = COYOTE_TIME
			grounded = false
			_rising_jump = true
			girl.jump()
			planet.splash(global_position)
			Sfx.play("splash", -6.0, 1.2)
		elif grounded:
			_want_jump = 0.0
			var step := along.length()
			_chain = (_chain + 1) % CHAIN_JUMPS.size() if _landed < CHAIN_TIME and step > WALK_SPEED * 0.8 else 0
			# Soda makes her jump higher for a while.
			rising = JUMP_SPEED * float(CHAIN_JUMPS[_chain]) * (JUMP_BOOST if Game.has_effect("jump") else 1.0)
			_air_time = COYOTE_TIME
			_rising_jump = true
			girl.jump()
			if _chain == 2:
				girl.trick("twist")
				Puffs.stars(self, global_position + up * 0.5, up)
				Sfx.play("flip", -4.0, 1.25)
			Puffs.ring(self, global_position, up, 5, 0.5)
			Sfx.play("jump", -4.0, 1.0 + 0.16 * _chain)
			Moves.note("jump")
		elif airborne and _wall_time > 0.0 and _kicks > 0:
			# Off the wall.
			_want_jump = 0.0
			_kicks -= 1
			rising = maxf(rising, KICK_UP * (1.2 if Game.has_effect("jump") else 1.0))
			along = _wall * KICK_AWAY
			facing = (_wall - up * _wall.dot(up)).normalized()
			_lock = KICK_LOCK
			_wall_time = 0.0
			_dash = 0.0
			_rising_jump = true
			_rest_in_air()
			girl.trick("kick")
			Puffs.ring(self, global_position + up * 0.4 - _wall * 0.2, _wall, 5, 0.4)
			Sfx.play("land", -8.0, 1.3)
			Sfx.play("jump", -4.0, 1.2)
			Moves.note("kick")
		elif airborne and _flips > 0 and not jetpack.worn():
			_want_jump = 0.0
			_flips -= 1
			rising = maxf(rising, FLIP_SPEED * (JUMP_BOOST if Game.has_effect("jump") else 1.0))
			if wish != Vector3.ZERO:
				# It also turns her the way the stick points, at once.
				along = wish.normalized() * maxf(along.length(), top_speed * wish.length())
			_rising_jump = true
			Puffs.ring(self, global_position, up, 6, 0.45)
			if wings.worn():
				_rising_jump = false
				rising = maxf(rising, Wings.FLAP)
				wings.flap()
			else:
				girl.trick("flip")
				Sfx.play("flip", -5.0, randf_range(0.97, 1.06))
				Moves.note("flip")

	# ○ in the air: a dash.
	if airborne and _dashes > 0 and _dash_rest <= 0.0 and free and Input.is_action_just_pressed("run"):
		_dashes -= 1
		_dash = DASH_TIME
		_dash_rest = DASH_REST
		_dash_way = wish.normalized() if wish != Vector3.ZERO else facing
		facing = _dash_way
		_rising_jump = false
		girl.trick("dash")
		Puffs.ring(self, global_position + up * 0.5 - _dash_way * 0.3, _dash_way, 6, 0.45)
		Sfx.play("dash", -4.0)
		Moves.note("dash")
	if _dash > 0.0:
		_dash -= delta
		_dash_way = (_dash_way - up * _dash_way.dot(up)).normalized()
		along = _dash_way * DASH_SPEED
		rising = maxf(rising, 0.6) if rising < 3.0 else 3.0
		Puffs.streak(self, global_position + up * randf_range(0.2, 0.9), _dash_way, up)
		if grounded or swimming:
			_dash = 0.0
		elif _dash <= 0.0:
			along = _dash_way * RUN_SPEED

	# A tap makes a low hop, holding the button down a high jump.
	if _rising_jump:
		if rising <= 0.0 or jetpack.burning:
			_rising_jump = false
		elif not held_jump:
			_rising_jump = false
			rising *= SHORT_HOP
	_held_over = _held_over and held_jump
	var before := rising
	rising = jetpack.lift(delta, rising, not grounded or swimming, held_jump and not _held_over)  # (or she would turn over again and again between the two planets)
	rising = wings.lift(delta, rising, airborne, held_jump)

	# Against a wall: she slides down it slowly, or pulls herself up onto its edge.
	var sliding := false
	if airborne and _wall_time > 0.0 and _lock <= 0.0 and wish.dot(_wall) < -0.35 and not jetpack.burning:
		var edge := _edge_above(up)
		if edge > 0.0 and rising < 4.0:
			rising = sqrt(2.0 * weight * (edge + 0.12))
			_climb = 0.6
			_lock = 0.2
			_wall_time = 0.0
			_rising_jump = false
			girl.trick("climb")
			Sfx.play("step", -6.0, 1.1)
		elif rising < -WALL_SLIDE:
			rising = -WALL_SLIDE
			sliding = true
			_dust -= delta
			if _dust <= 0.0:
				_dust = 0.09
				Puffs.one(self, global_position - _wall * 0.2 + up * 0.1, up * 0.4 + _wall * 0.2, 0.07)
			Moves.note("wall")
	if _climb > 0.0:
		_climb = 0.0 if grounded or swimming else _climb - delta
		along = -_wall * 3.0
	girl.on_wall = sliding
	_fall_speed = minf(_fall_speed, maxf(0.0, -rising)) if rising > before + 0.01 else _fall_speed

	velocity = along + up * rising
	if _push != Vector3.ZERO:
		# Something shoved her (the train): she keeps that speed and slows down
		# again by herself, like after a bump.
		velocity += _push
		_push = Vector3.ZERO
	move_and_slide()

	var on_floor := is_on_floor()
	if on_floor or swimming:
		# Only a real jump or fall onto land earns the landing squash and thump.
		if _air_time > 0.25 and not swimming:
			_landed = 0.0
			var speed_now := (velocity - up * velocity.dot(up)).length()
			if _fall_speed > ROLL_FALL and speed_now > WALK_SPEED * 0.8 and not _on_trampoline():
				girl.trick("roll")
				Sfx.play("flip", -10.0, 0.7)
			else:
				girl.land(clampf(_fall_speed / 8.0, 0.6, 1.5))
			Puffs.ring(self, global_position, up, 4 + int(clampf(_fall_speed * 0.5, 0.0, 6.0)), clampf(_fall_speed * 0.07, 0.35, 1.0))
			Sfx.play("land", -4.0)
		_air_time = 0.0
		_dash = 0.0
		_kicks = KICKS
		_rest_in_air()
		_find_carrier()
		if (_crossed or soar.landing) and not indoors:
			_crossed = false
			soar.landing = false
			get_parent().has_come_down()
	else:
		_air_time += delta
		_feel_wall(up)
	grounded = _air_time < COYOTE_TIME

	# Turn smoothly toward where she is going.
	var turned := 0.0
	if _takes_aim() and _dash <= 0.0 and _lock <= 0.0 and not fishing.is_active():
		# She faces what she shoots at, whichever way she walks.
		facing = facing.rotated(up, facing.signed_angle_to(rig.forward(up), up) * (1.0 - exp(-AIM_TURN * delta)))
	elif wish.length() > 0.1 and _dash <= 0.0 and _lock <= 0.0:
		var turn := facing.signed_angle_to(wish.normalized(), up)
		turned = turn * minf(1.0, TURN_SPEED * delta)
		facing = facing.rotated(up, turned)
	girl.global_basis = Basis.looking_at(facing, up)
	_roll_over(delta, up)

	var ground_speed := (velocity - up * velocity.dot(up)).length()
	girl.speed = ground_speed
	girl.turning = turned / delta
	# Turning round at full speed: her shoes skid and throw up dust.
	girl.skidding = grounded and not swimming and ground_speed > 2.5 and wish.dot(velocity) < -0.5
	if grounded and not wading and not swimming and (girl.skidding or ground_speed > RUN_SPEED * 0.8):
		_dust -= delta
		if _dust <= 0.0:
			_dust = 0.05 if girl.skidding else 0.13
			Puffs.one(self, global_position - facing * 0.12 + facing.cross(up) * randf_range(-0.1, 0.1), up * 0.5 - facing * 0.3, 0.06)
	girl.on_floor = grounded
	girl.swim(swimming)
	if (swimming or wading) and ground_speed > 0.4:
		# Ripples and soft plops as she moves through water.
		_since_step += ground_speed * delta
		if _since_step > 1.0:
			_since_step = 0.0
			planet.splash(global_position)
			Sfx.play("plop", -15.0, randf_range(0.8, 1.1))
	elif grounded and ground_speed > 0.5:
		_since_step += ground_speed * delta
		if _since_step > STEP_LENGTH:
			_since_step = 0.0
			Sfx.play("step", -12.0, randf_range(0.9, 1.15))

	# Safety net: if she ever ends up inside the planet or far out in space, bring her home.
	var from_centre := global_position.length()
	if not indoors and (from_centre < planet.ground_radius - 8.0 or from_centre > planet.ground_radius + 80.0):
		global_transform = _home
		velocity = Vector3.ZERO
		rig.snap_to(self)
	elif not indoors:
		# Squeezed under the ground, by a rock for example: put her on top of it.
		var ground := planet.height(global_position.normalized())
		if from_centre > ground - 0.9:
			_under = 0.0
			if from_centre > ground - 0.1 and is_on_floor():
				_lift = 2.5
		else:
			_under += delta
			if _under > 0.3:
				_under = 0.0
				global_position = global_position.normalized() * (ground + _lift)
				_lift = minf(_lift + 1.5, 10.0)
				velocity = Vector3.ZERO
				rig.snap_to(self)

	if not indoors and soar.begins():
		return
	rig.follow(delta)
	# When a wall pushes the camera right up to her, hide her so the view is not full of hair.
	girl.visible = rig.reach() > 0.8
	_use_things(blocked)


## She has the gun up: she is taking aim, or has just shot.
func _takes_aim() -> bool:
	return aiming != null and aiming.holds_up()


## The hook has taken hold, and she flies after it.
func begin_pull() -> void:
	_rolling = 0.0
	girl.position = Vector3.ZERO
	if fishing.is_active():
		fishing.stop()
	swimming = false
	girl.swim(false)
	girl.on_wall = false
	girl.gliding = false
	_dash = 0.0
	_climb = 0.0
	_wall_time = 0.0
	_want_jump = 0.0
	_rising_jump = false
	girl.roped = true


## She is at the end of the rope, or has let go of it, and goes on with this
## `speed`. `wall` is the way the wall she has come to faces, if it is one, and
## with `over` she climbs over the edge of it.
func end_pull(speed: Vector3, wall := Vector3.ZERO, over := false) -> void:
	girl.roped = false
	velocity = speed
	_thrown = true
	_air_time = COYOTE_TIME
	_fall_speed = 0.0
	_kicks = KICKS
	_dash_rest = 0.0
	_rest_in_air()
	if wall != Vector3.ZERO:
		var up := Planet.up(global_position)
		_wall = (wall - up * wall.dot(up)).normalized()
		_wall_time = 0.25
		if over:
			_climb = 0.7
			_lock = 0.25
			_wall_time = 0.0
			facing = -_wall
			girl.trick("climb")


## One step of flying after the hook: nothing else moves her meanwhile.
func _fly_after_hook(delta: float, up: Vector3) -> void:
	velocity = hook.pull(delta)
	if not hook.pulling:
		return  # she is there
	move_and_slide()
	var way := velocity.normalized()
	var flat := way - up * way.dot(up)
	if flat.length() > 0.15:
		facing = facing.slerp(flat.normalized(), 1.0 - exp(-20.0 * delta)).normalized() if facing.dot(flat) > -0.9 * flat.length() else flat.normalized()
		facing = (facing - up * facing.dot(up)).normalized()
	girl.global_basis = Basis.looking_at(facing, up)
	girl.rope_slope = asin(clampf(way.dot(up), -1.0, 1.0))
	girl.speed = 0.0
	girl.turning = 0.0
	girl.on_floor = false
	girl.skidding = false
	_air_time = 1.0
	_dust -= delta
	if _dust <= 0.0:
		_dust = 0.03
		Puffs.streak(self, global_position + up * randf_range(0.2, 0.9), way, up)
	jetpack.lift(delta, 0.0, false, false)
	wings.lift(delta, 0.0, false, false)
	rig.follow(delta)
	girl.visible = rig.reach() > 0.8
	var blocked := Game.input_blocked()
	if not blocked and Input.is_action_just_pressed("jump"):
		hook.let_go()
	_use_things(blocked)


## On the frozen lake of the winter planet.
func _on_ice(up: Vector3) -> bool:
	var land: Node = get_parent().get("here")
	return land != null and land.has_method("is_ice") and land.is_ice(up)


## Finds the nearest thing she can use, shows its "press E" line, and uses it on E.
func _use_things(blocked: bool) -> void:
	var nearest: Node = null
	var nearest_distance := REACH
	for thing in get_tree().get_nodes_in_group("interactable"):
		if not thing.can_process():
			continue  # it is on another planet, which is standing still
		var distance: float = thing.reach_distance(global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = thing

	var line := ""
	if fishing.is_active():
		line = fishing.prompt()
	elif nearest != null:
		line = nearest.prompt()
	Game.set_prompt("" if Game.ui_open else line)

	# The action bar: L1/R1 (Q/R) choose, triangle (F) uses the chosen thing,
	# and the number keys use a slot straight away, even with a shop window open.
	# (In a shop window L1/R1 and the triangle belong to the window.)
	for ride in get_tree().get_nodes_in_group("ride"):
		if not riding or not ride.is_ridden():
			continue
		# At the wheel △ is the horn (or a somersault), and the bar is hidden.
		if not blocked and Input.is_action_just_pressed("eat"):
			ride.show_off()
		if not blocked and nearest != null and Input.is_action_just_pressed("interact"):
			nearest.interact(self)
		return
	for tool in get_tree().get_nodes_in_group("build_mode"):
		if tool.on and tool.can_process():
			# All the buttons but ✕ and ○ belong to the building now (build_mode.gd).
			Game.set_prompt("")
			if not blocked:
				tool.steer()
			return
	if _costume_news and not Game.ui_open and girl.delight():
		_costume_news = false
	if not Game.ui_open and Input.is_action_just_pressed("bar_prev"):
		Game.bar_step(-1)
		Sfx.play("blip", -10.0)
	if not Game.ui_open and Input.is_action_just_pressed("bar_next"):
		Game.bar_step(1)
		Sfx.play("blip", -10.0)
	var carrying := Game.bar_items()
	for i in mini(carrying.size(), Controls.SLOT_KEYS.size()):
		if Input.is_action_just_pressed("slot_%d" % (i + 1)):
			Game.bar_index = i
			Game.changed.emit()  # the bar and her hand show the new choice
			_use_item(carrying[i])
	# In a shop △ belongs to the window (it sells all the fish of one kind).
	if not Game.ui_open and Input.is_action_just_pressed("eat"):
		var chosen := Game.bar_selected()
		if chosen == "":
			Game.toast.emit("Sinulla ei ole mitään syötävää. Kioskista saa!")
		else:
			_use_item(chosen)

	if blocked:
		return
	if Input.is_action_just_pressed("interact"):
		if fishing.is_active():
			fishing.press()
		elif nearest != null:
			nearest.interact(self)


## Eats or drinks one snack and shows what it does.
## Uses one thing from the action bar: eats or drinks it. (Feeding a banana
## to a cat is done with □ at the cat, in wander_cats.gd.)
func _use_item(id: String) -> void:
	var item: Dictionary = Items.ITEMS[id]
	if item.get("gadget", false):
		# The rover, the dirt bike or the jetpack comes to her (rover.gd, my_bike.gd, jetpack.gd).
		if not Game.ui_open:
			get_tree().call_group(item["calls"], "call_here")
		return
	if item.get("tool", false):
		get_tree().call_group(item.get("fires", "blaster"), "fire")
		return
	if indoors and item.get("use", "") == "clones":
		# The copies need a planet to run about on.
		Sfx.play("nope")
		Game.toast.emit("Syö taikabanaani ulkona!")
		return
	var eats: bool = item.get("use", "") == "treat"
	var kind := Game.consume(id)
	if kind != "" and eats:
		Eating.start(self, id)
		if item.has("used"):
			Game.toast.emit(item["used"])
		return
	match kind:
		"":
			return
		"jump":
			Sfx.play("gulp")
		"glow", "glow_purple":
			Sfx.play("sparkle")
		"clones":
			Sfx.play("sparkle")
			_make_copies()
		"dizzy":
			Sfx.play("nope")
		_:
			Sfx.play("eat")
	if kind != "dizzy":
		girl.celebrate()
	Game.toast.emit(item["used"])


## Copies of her pop out and run about for as long as the banana lasts.
func _make_copies() -> void:
	var here := global_position.normalized()
	for i in COPIES:
		var copy := Clone.new()
		copy.planet = planet
		copy.model = Girl.new()
		copy.home = here
		copy.life = Game.float_seconds("banana") - i * 0.4
		get_parent().add_child(copy)
		copy.model.call("set_outfit", Game.wearing)
		copy.model.call("set_rod", Game.best_rod() != "")


func _refresh_outfit() -> void:
	if girl.look != Game.look():
		girl.set_look(Game.look())
	girl.set_outfit(Game.wearing)
	# (area vaatteet) A costume has just become whole: she is glad about it as soon as she stands and can be seen.
	var costume := Girl.Sets.whole(Game.wearing)
	_costume_news = costume != "" and (_costume_news or (_costume != "-" and _costume != costume))
	_costume = costume
	girl.set_rod(Game.best_rod() != "")
	# Whatever is chosen in the action bar is in her hand (not the jetpack: that goes on her back).
	var chosen := Game.bar_selected()
	girl.hold_item("" if Items.ITEMS.get(chosen, {}).has("wear") else chosen)


## The lollipop and the magic mushroom: while one lasts she shines (gold or
## purple) and lights up the ground around her.
func _refresh_effects() -> void:
	var gold := Game.has_effect("glow")
	var purple := Game.has_effect("glow_purple")
	_glow_light.visible = gold or purple
	_glow_light.light_color = PURPLE_LIGHT if purple else GOLD_LIGHT
	girl.set_glow(1.0 if gold or purple else 0.0, PURPLE_TINT if purple else Color.WHITE)
