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

## How many copies of her (or of a cat) a magic banana makes.
const COPIES := 3
## The colours of her own light while she glows.
const GOLD_LIGHT := Color(1.0, 0.9, 0.62)
const PURPLE_LIGHT := Color(0.8, 0.55, 1.0)
const PURPLE_TINT := Color(0.86, 0.6, 1.0)
## How hard a tummy ache (a false chanterelle) makes her wobble about.
const WOBBLE := 0.9

const WALK_SPEED := 4.0
const RUN_SPEED := 7.0
const JUMP_SPEED := 6.8
const GRAVITY := 19.0
const GROUND_ACCEL := 24.0
const AIR_ACCEL := 8.0
const TURN_SPEED := 11.0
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
## How fast a trampoline throws her up at least and at most, in metres per second.
const TRAMPOLINE_BOUNCE := 8.5
const TRAMPOLINE_MOST := 14.0
## How much harder she jumps after a soda.
const JUMP_BOOST := 1.45

var planet: Planet
var rig: CameraRig
var fishing: Fishing
var girl: Girl
var jetpack: Jetpack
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
var _may_walk_off := false


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4  # 4: glass, which the camera sees through (greenhouse.gd)
	floor_snap_length = 0.35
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

	Game.changed.connect(_refresh_outfit)
	Game.effects_changed.connect(_refresh_effects)
	_refresh_outfit()
	_refresh_effects()


## Stands her on the ground at `dir`, looking toward the place `toward`. The spot is
## remembered, so she can be brought back if she ever falls out of the world.
func place(dir: Vector3, toward: Vector3) -> void:
	var up := dir.normalized()
	global_transform = Transform3D(planet.upright_basis(up, toward), planet.ground_point(up) + up * 0.05)
	_home = global_transform
	facing = -global_basis.z
	velocity = Vector3.ZERO
	if _seat != null:
		_seat = null
		boat = null
		riding = false
		girl.sit(false)
	girl.global_basis = global_basis
	if fishing.is_active():
		fishing.stop()
	rig.snap_to(self)


## Sits her down on `seat` and keeps her there, wherever it goes, until leave()
## is called. `seat` is a marker at the spot she sits on: its -Z is the way she
## faces and its +Y must point away from the planet.
func board(seat: Node3D) -> void:
	if fishing.is_active():
		fishing.stop()
	_seat = seat
	boat = null
	riding = true
	swimming = false  # she may climb into a boat from the water
	girl.swim(false)
	velocity = Vector3.ZERO
	girl.sit(true)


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
	var up := global_position.normalized()
	var ahead := speed - up * speed.dot(up)
	if ahead.length() > 0.1:
		facing = ahead.normalized()


## Gives her a shove with this speed (metres per second) on her next step.
func push(speed: Vector3) -> void:
	_push = speed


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
	var up := dir.normalized()
	global_transform = Transform3D(planet.upright_basis(up, toward), planet.ground_point(up) + up * 0.05)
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
	girl.global_basis = global_basis
	girl.speed = 0.0
	girl.on_floor = true
	velocity = Vector3.ZERO
	rig.follow(delta)
	girl.visible = rig.reach() > 0.8
	_use_things(Game.input_blocked())


## Turns her to face a place on the planet.
func face_toward(dir: Vector3) -> void:
	var up := global_position.normalized()
	var to := dir - up * dir.dot(up)
	if to.length() > 0.001:
		facing = to.normalized()


func _physics_process(delta: float) -> void:
	if _craft != null:
		_craft.call("fly", delta)
		return
	if riding:
		_ride(delta)
		return

	# "Up" is always straight away from the middle of the planet. Stand the
	# body upright for wherever she is now, and keep her facing along the ground.
	var up := global_position.normalized()
	up_direction = up
	global_basis = (Basis(Quaternion(global_basis.y.normalized(), up)) * global_basis).orthonormalized()
	facing = (facing - up * facing.dot(up)).normalized()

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
		elif _may_walk_off and fishing.state != Fishing.State.REEL:
			fishing.stop()
		if fishing.is_active():
			wish = Vector3.ZERO
	else:
		_may_walk_off = false

	# Water. `depth` is how deep the water is where she is. Where it is deeper
	# than FLOAT_DEPTH she floats, with her feet that far under the surface,
	# and swims. In shallower water she wades along the bottom.
	var depth := planet.water_depth(up)
	var feet := global_position.length()
	var float_feet := planet.water_level - FLOAT_DEPTH
	if depth > FLOAT_DEPTH:
		float_feet += planet.swell(up)
	var was_swimming := swimming
	# A burning jetpack lifts her out of the water.
	swimming = depth > FLOAT_DEPTH and feet < float_feet + 0.35 and not jetpack.burning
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
	var running := not blocked and Input.is_action_pressed("run")
	var top_speed := RUN_SPEED if running else WALK_SPEED
	var push := GROUND_ACCEL if grounded else AIR_ACCEL
	if swimming:
		top_speed = SWIM_SPEED
		push = SWIM_ACCEL
	elif wading:
		top_speed *= lerpf(1.0, 0.6, clampf(depth / FLOAT_DEPTH, 0.0, 1.0))
	along = along.move_toward(wish * top_speed, push * delta)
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
		if not blocked and Input.is_action_pressed("jump"):
			rising = minf(rising + 3.0, TRAMPOLINE_MOST)
		if Game.has_effect("jump"):
			rising *= JUMP_BOOST
		_air_time = COYOTE_TIME
		grounded = false
		girl.jump()
		Sfx.play("jump", -6.0, 1.35)
	elif not _thrown and is_on_floor():
		# A gentle push into the ground. With exactly zero, rounding sometimes
		# makes the engine think she is rising, and then it lets go of the floor.
		rising = -STICK_SPEED
	else:
		rising -= GRAVITY * (1.0 if indoors else planet.pull) * delta
		_fall_speed = maxf(0.0, -rising)
	_thrown = false
	if grounded and not swimming and not blocked and not fishing.is_active() \
			and Input.is_action_just_pressed("jump"):
		# Soda makes her jump higher for a while.
		rising = JUMP_SPEED * (JUMP_BOOST if Game.has_effect("jump") else 1.0)
		_air_time = COYOTE_TIME
		girl.jump()
		Sfx.play("jump", -4.0)
	rising = jetpack.lift(delta, rising, not grounded or swimming, not blocked and not fishing.is_active()
			and Input.is_action_pressed("jump"))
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
			girl.land()
			Sfx.play("land", -4.0)
		_air_time = 0.0
	else:
		_air_time += delta
	grounded = _air_time < COYOTE_TIME

	# Turn smoothly toward where she is going.
	if wish.length() > 0.1:
		var turn := facing.signed_angle_to(wish.normalized(), up)
		facing = facing.rotated(up, turn * minf(1.0, TURN_SPEED * delta))
	girl.global_basis = Basis.looking_at(facing, up)

	var ground_speed := (velocity - up * velocity.dot(up)).length()
	girl.speed = ground_speed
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

	rig.follow(delta)
	# When a wall pushes the camera right up to her, hide her so the view is not full of hair.
	girl.visible = rig.reach() > 0.8
	if _glow_light.visible:
		_glow_light.light_energy = lerpf(2.4, 0.45, daylight)
	_use_things(blocked)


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
	# and the number keys use a slot straight away. This works even with a
	# shop window open, since that is where she buys things.
	# (In a shop window L1/R1 belong to the window, for the clothes racks.)
	var rover := get_tree().get_first_node_in_group("rover")
	if riding and rover != null and rover.is_ridden():
		# At the wheel there is only the horn, and the bar is hidden.
		if not blocked and Input.is_action_just_pressed("eat"):
			rover.call_here()
		if not blocked and nearest != null and Input.is_action_just_pressed("interact"):
			nearest.interact(self)
		return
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
	if Input.is_action_just_pressed("eat"):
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
		# The remote control of the rover (rover.gd).
		if not Game.ui_open:
			get_tree().call_group("rover", "call_here")
		return
	if item.get("tool", false):
		_fire()
		return
	if indoors and item.get("use", "") == "clones":
		# The copies need a planet to run about on.
		Sfx.play("nope")
		Game.toast.emit("Syö taikabanaani ulkona!")
		return
	var kind := Game.consume(id)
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


## Shoots the toy blaster, if there is one in the world to do the shooting.
func _fire() -> void:
	for blaster in get_tree().get_nodes_in_group("blaster"):
		blaster.call("fire")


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
	girl.set_outfit(Game.wearing)
	girl.set_rod(Game.best_rod() != "")
	# Whatever is chosen in the action bar is in her hand.
	girl.hold_item(Game.bar_selected())


## The lollipop and the magic mushroom: while one lasts she shines (gold or
## purple) and lights up the ground around her.
func _refresh_effects() -> void:
	var gold := Game.has_effect("glow")
	var purple := Game.has_effect("glow_purple")
	_glow_light.visible = gold or purple
	_glow_light.light_color = PURPLE_LIGHT if purple else GOLD_LIGHT
	girl.set_glow(1.0 if gold or purple else 0.0, PURPLE_TINT if purple else Color.WHITE)
