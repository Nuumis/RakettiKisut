extends Node3D
## The campfire in the middle of the night town: a ring of stones, crossed
## logs, flames that flicker, a warm light, a few rising sparks and three logs
## to sit on. Fish is cooked here: with a raw fish in her bag she presses E, a
## fish on a stick appears over the fire, and a moment later it is ready.
##
## Stand it on the ground like any other model (its +Y away from the planet).
## Its front (-Z) and its back are left free of seats, for paths to arrive at.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Decor := preload("res://scripts/decor.gd")
const Building := preload("res://scripts/building.gd")
const Painted := preload("res://scripts/painted.gd")

## How long one fish takes to cook, in seconds.
const COOK_TIME := 2.5
## How far through the cooking the fish turns golden brown (0 = start, 1 = done).
const BROWN_AT := 0.5
## The fire can be used from this many metres further away than a shop
## counter, because she cannot stand in the middle of it.
const EXTRA_REACH := 0.6

## The firelight: its colour, how bright it is, and how far it reaches in metres.
const LIGHT_COLOR := Color(1.0, 0.64, 0.3)
const LIGHT_ENERGY := 2.0
const LIGHT_RANGE := 5.3
## Below zero gives the pool of light a crisp edge, like the rest of the game's shading.
const LIGHT_FALLOFF := -0.5

## The unseen wall that keeps her out of the flames: how far from the middle of
## the fire it stands, how high it is, and how high the point of its lid is.
## The wall is nearly as tall as she is, so that walking into it she only ever
## touches its smooth round side. The lid must stay steeper than the steepest
## slope she can stand on (50 degrees); with these numbers it is 60.
const SOLID_RADIUS := 0.95
const SOLID_HEIGHT := 0.84
const SOLID_TIP := 2.5

## The log seats: how far from the fire they are, and where round it, in
## degrees (0 is the model's front, 90 its right-hand side, 180 its back).
## None may reach closer than about 50 degrees to the front or the back, or its
## end would lie across the way in.
const SEAT_DISTANCE := 2.3
const SEAT_BEARINGS := [90.0, 235.0, 300.0]

## The cooking stick: how far from the middle of the fire it is stuck in the
## ground, how far it leans in (degrees from upright), how long it is, and how
## far along it the fish sits. The fish ends up at the tips of the flames, high
## enough to be seen over her head when she stands between it and the camera.
const STICK_FOOT := 1.05
const STICK_LEAN := 38.0
const STICK_LENGTH := 1.95
const FISH_ALONG := 1.6

var _time := 0.0
## Seconds until the fish on the stick is ready. Zero means nothing is cooking.
var _cook_left := 0.0
var _cooking_what := ""
var _flames: Array[Node3D] = []
var _light: OmniLight3D
var _spit: Node3D      # the stick and its fish; hidden unless something is cooking
var _turner: Node3D    # turns the fish slowly round the stick
var _raw: Node3D
var _browned: Node3D
var _burst: CPUParticles3D  # a puff of sparks for the moment a fish is ready


func _ready() -> void:
	add_to_group("interactable")
	_build()


# ------------------------------------------------------------ using the fire

## How far `from` is from the fire, a little less than the truth (see EXTRA_REACH).
func reach_distance(from: Vector3) -> float:
	return maxf(0.0, from.distance_to(global_position) - EXTRA_REACH)


func prompt() -> String:
	if is_cooking():
		return "Paistuu…"
	var raw := Game.first_cookable()
	if raw != "":
		return "[E]  Paista: " + String(Game.Items.ITEMS[raw]["name"]).to_lower()
	return "Nuotio. Täällä voi paistaa kalaa ja sieniä."


## E was pressed by the fire. Puts a raw fish over the flames, if she has one
## and nothing is cooking already. Otherwise nothing happens.
func interact(player: Node) -> void:
	if is_cooking() or Game.first_cookable() == "":
		return
	_cook_left = COOK_TIME
	_cooking_what = Game.first_cookable()
	# The stick is stuck in the ground on her side of the fire, a little to her right.
	var cook := player as Node3D
	if cook != null:
		var her_side := to_local(cook.global_position)
		_spit.rotation.y = atan2(her_side.x, her_side.z) + 0.5
		if cook.has_method("face_toward"):
			cook.call("face_toward", global_position.normalized())
	_turner.rotation.y = 0.0
	_raw.visible = true
	_browned.visible = false
	_spit.visible = true
	_spit.scale = Vector3.ONE * 0.3
	create_tween().tween_property(_spit, "scale", Vector3.ONE, 0.18)
	Sfx.play("sizzle")


func is_cooking() -> bool:
	return _cook_left > 0.0


func _process(delta: float) -> void:
	_time += delta
	_flicker()
	if is_cooking():
		_cook(delta)


## One step of the cooking: the fish turns on its stick, goes brown, and at the
## end one raw fish in her bag becomes a cooked one.
func _cook(delta: float) -> void:
	_cook_left = maxf(_cook_left - delta, 0.0)
	_turner.rotation.y += delta * 2.2
	if _raw.visible and _cook_left <= COOK_TIME * (1.0 - BROWN_AT):
		_raw.visible = false
		_browned.visible = true
	if _cook_left > 0.0:
		return
	_spit.visible = false
	# If she has somehow parted with her last raw fish meanwhile, nothing happens.
	if Game.cook(_cooking_what):
		_burst.restart()
		Sfx.play("sparkle", -4.0)
		Game.toast.emit(Game.cooked_message(_cooking_what))


## Makes the flames dance and the firelight breathe.
func _flicker() -> void:
	for i in _flames.size():
		var flame := _flames[i]
		var tall := 1.0 + 0.15 * sin(_time * (6.4 + i * 1.7) + i * 1.3) \
				+ 0.08 * sin(_time * (12.6 + i * 2.3) + i * 4.1)
		var wide := 1.0 - (tall - 1.0) * 0.5
		flame.scale = Vector3(wide, tall, wide)
		flame.rotation.x = 0.1 * sin(_time * (3.1 + i * 0.7) + i * 2.0)
		flame.rotation.z = 0.1 * sin(_time * (2.6 + i * 0.9) + i * 0.6)
	var glow := 0.6 * sin(_time * 5.3) + 0.4 * sin(_time * 12.1 + 1.0)
	_light.light_energy = LIGHT_ENERGY * (1.0 + 0.07 * glow)
	_light.omni_range = LIGHT_RANGE * (1.0 + 0.025 * glow)


# ------------------------------------------------------------ building

func _build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31

	# Dark ash and embers that glow, a ring of round stones each a little different, and split logs that lean together.
	var wood := Painted.new()
	wood.add(Painted.lathe([Vector2(1.02, -0.12), Vector2(0.98, 0.035), Vector2(0.55, 0.07), Vector2(0.0, 0.09)], 18), Transform3D.IDENTITY, [Color("5a4640"), Color("3a2c2c")])
	for i in 9:
		var a := i * 2.4
		var r := 0.12 + 0.045 * i
		wood.add(Painted.ball(0.055 + 0.012 * (i % 3), 6, 4), Transform3D(Basis.from_scale(Vector3(1.2, 0.6, 1.0)), Vector3(cos(a) * r, 0.085, sin(a) * r)), [[Color("f0683c")], [Color("fba94c")], [Color("c8452f")]][i % 3])
	var tones := [Building.STONE, Building.STONE_WARM, Building.STONE_DARK]
	for i in 11:
		var a := TAU * i / 11.0 + rng.randf_range(-0.05, 0.05)
		var r := rng.randf_range(0.17, 0.22)
		var at := Basis(Vector3.UP, -a - PI * 0.5 + rng.randf_range(-0.2, 0.2)) * Basis.from_scale(Vector3(1.32, rng.randf_range(0.85, 1.1), 0.95))
		wood.add(Painted.ball(r, 9, 6), Transform3D(at, Vector3(cos(a) * 0.93, r * 0.34, sin(a) * 0.93)), tones[i % 3], 0.4)
	for i in 6:
		var a := TAU * i / 6.0 + 0.25
		var low := Vector3(cos(a) * 0.52, 0.09, sin(a) * 0.52)
		var top := Vector3(cos(a + 2.6) * 0.07, 0.56 + 0.05 * (i % 2), sin(a + 2.6) * 0.07)
		wood.add(Painted.tube([low, low.lerp(top, 0.5), top], [0.088, 0.080, 0.066], 7, 1), Transform3D.IDENTITY, [Building.LOG, Building.TIMBER][i % 2], 0.9)
		var way := (low - top).normalized()
		wood.add(Painted.lathe([Vector2(0.080, -0.004), Vector2(0.0, 0.006)], 7), Transform3D(Basis(Quaternion(Vector3.UP, way)), low + way * 0.002), Building.LOG_END)
	add_child(wood.shown(false))

	# The flames: four painted tongues that look out to all sides, so that from anywhere one sees two or three of them lick
	# over each other; each has its own size and its own unrest.
	for i in 4:
		var turn := Vector3(0.0, 45.0 + 90.0 * i, 0.0)
		var pivot := Build.pivot(self, Basis(Vector3.UP, deg_to_rad(turn.y)) * Vector3(0.0, 0.10, -0.12), turn)
		var it := Building.flames([1.18, 0.98, 1.10, 0.92][i])
		it.visibility_range_end = 0.0
		it.scale.x = 0.78 if i % 2 == 0 else -0.78
		pivot.add_child(it)
		_flames.append(pivot)

	# The firelight. No shadows: they would cost a lot and add little here.
	_light = OmniLight3D.new()
	_light.position = Vector3(0.0, 0.45, 0.0)
	_light.light_color = LIGHT_COLOR
	_light.light_energy = LIGHT_ENERGY
	_light.omni_range = LIGHT_RANGE
	_light.omni_attenuation = LIGHT_FALLOFF
	_light.shadow_enabled = false
	add_child(_light)

	_build_sparks()
	_build_spit()
	for bearing: float in SEAT_BEARINGS:
		_build_seat(deg_to_rad(bearing))
	_build_solid()
	# A fire gives light, not shadow.
	Build.no_shadows(self)


## A few sparks that drift up from the fire and fade, and a bigger puff of them
## that is let off once each time a fish is ready.
func _build_sparks() -> void:
	var speck := SphereMesh.new()
	speck.radius = 0.03
	speck.height = 0.06
	speck.radial_segments = 6
	speck.rings = 3
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))

	for puff: bool in [false, true]:
		var sparks := CPUParticles3D.new()
		sparks.mesh = speck
		sparks.material_override = Mat.glow(Pal.GOLD)
		sparks.amount = 14 if puff else 9
		sparks.lifetime = 1.1 if puff else 1.8
		sparks.randomness = 0.5
		# "Local" keeps up meaning away from the planet, wherever the fire stands.
		sparks.local_coords = true
		sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		sparks.emission_sphere_radius = 0.2
		sparks.direction = Vector3.UP
		sparks.spread = 50.0 if puff else 24.0
		sparks.gravity = Vector3(0.0, 0.4, 0.0)
		sparks.initial_velocity_min = 1.0 if puff else 0.6
		sparks.initial_velocity_max = 2.0 if puff else 1.3
		sparks.scale_amount_min = 0.7
		sparks.scale_amount_max = 1.3
		sparks.scale_amount_curve = shrink
		if puff:
			sparks.name = "Burst"
			sparks.position = Vector3(0.0, 1.1, 0.0)
			sparks.one_shot = true
			sparks.explosiveness = 0.9
			sparks.emitting = false
			_burst = sparks
		else:
			sparks.name = "Sparks"
			sparks.position = Vector3(0.0, 0.7, 0.0)
			sparks.preprocess = 1.8
		add_child(sparks)


## The cooking stick: stuck in the ground beside the stones, leaning in so that
## the fish threaded on it hangs in the tips of the flames. There is a raw fish
## and a browned one, and only one of them shows at a time.
func _build_spit() -> void:
	_spit = Build.pivot(self)
	_spit.visible = false
	var stick := Build.pivot(_spit, Vector3(0.0, 0.0, STICK_FOOT), Vector3(-STICK_LEAN, 0.0, 0.0))
	Build.cylinder(stick, 0.016, 0.03, STICK_LENGTH, Mat.pair(Pal.WOOD),
			Vector3(0.0, STICK_LENGTH * 0.5, 0.0), Vector3.ZERO, 6)
	_turner = Build.pivot(stick, Vector3(0.0, FISH_ALONG, 0.0))
	_raw = Decor.fish()
	_browned = Decor.fish("cooked_fish")
	for fish: Node3D in [_raw, _browned]:
		# Nose up along the stick, and a little bigger than life so it is easy to see.
		fish.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		fish.scale = Vector3.ONE * 1.5
		_turner.add_child(fish)


## A log lying on its side to sit on, `bearing` radians round the fire, turned
## so that whoever sits on it looks into the flames.
func _build_seat(bearing: float) -> void:
	# The ground has curved a few centimetres down by here, so the log sits a little low.
	var seat := Build.pivot(self, Vector3(sin(bearing), 0.0, -cos(bearing)) * SEAT_DISTANCE + Vector3(0.0, -0.06, 0.0))
	seat.rotation.y = -bearing
	var wood := Painted.new()
	wood.add(Painted.tube([Vector3(-0.66, 0.21, 0.0), Vector3(-0.2, 0.225, 0.012), Vector3(0.25, 0.215, -0.010), Vector3(0.66, 0.225, 0.0)], [0.225, 0.238, 0.228, 0.240], 13, 2), Transform3D.IDENTITY, Building.LOG, 1.0)
	for end: float in [-1.0, 1.0]:
		# Rings where it was sawn through, and the stones that keep it from rolling.
		var face := Transform3D(Basis(Vector3.BACK, -end * PI * 0.5), Vector3(0.661 * end, 0.22, 0.0))
		for ring: Array in [[0.205, 0.0, Building.TIMBER], [0.190, 0.004, Building.LOG_END], [0.115, 0.008, Building.TIMBER_PALE], [0.100, 0.011, Building.LOG_END]]:
			wood.add(Painted.lathe([Vector2(ring[0], ring[1]), Vector2(0.0, float(ring[1]) + 0.004)], 13), face, ring[2])
		for side: float in [-1.0, 1.0]:
			wood.add(Painted.ball(0.09, 7, 5), Transform3D(Basis.from_scale(Vector3(1.2, 0.8, 1.0)), Vector3(0.42 * end, 0.03, 0.23 * side)), Building.STONE)
	# Moss on one end, and a folded blanket on the other for whoever stays long.
	for k in 3:
		wood.add(Painted.ball(0.10 - 0.018 * k, 8, 5), Transform3D(Basis.from_scale(Vector3(1.4, 0.35, 1.2)), Vector3(-0.44 + 0.15 * k, 0.435, 0.02 * k)), [Color("6fa57a"), Color("497a63")])
	var red := [Pal.RED, Building.CORNER, Pal.DENIM, Building.CORNER, Pal.RED]
	for k in 5:
		var strip := []
		for i in 9:
			var a := lerpf(-1.25, 1.25, i / 8.0)
			strip.append(Vector3(0.22 + 0.066 * k, 0.22 + cos(a) * 0.250, sin(a) * 0.250))
		wood.add(Painted.bar(strip, 0.066, 0.016, Vector3.RIGHT.cross(Vector3.UP), 0.004), Transform3D.IDENTITY, red[k])
	seat.add_child(wood.shown(false))
	Decor.solid_box(seat, Vector3(1.3, 0.56, 0.44), Vector3(0.0, 0.18, 0.0))


## Keeps her out of the flames: a round wall she cannot see, with a pointed lid
## on it. The wall is round so that she slides past when she brushes it. The
## lid is too steep to stand on, so if she jumps onto the fire she slips
## straight off again instead of standing in it.
func _build_solid() -> void:
	var body := StaticBody3D.new()

	var wall := CylinderShape3D.new()
	wall.radius = SOLID_RADIUS
	# It also reaches a little way into the ground, like the other solid things.
	wall.height = SOLID_HEIGHT + 0.3
	var wall_shape := CollisionShape3D.new()
	wall_shape.shape = wall
	wall_shape.position = Vector3(0.0, (SOLID_HEIGHT - 0.3) * 0.5, 0.0)
	body.add_child(wall_shape)

	# The lid is a cone with flat sides. Its rim sits a hair above the wall and
	# reaches at least as far out all the way round, so that no ledge is left on
	# top of the wall for her to balance on.
	var sides := 24
	var rim := SOLID_RADIUS / cos(PI / sides)
	var corners := PackedVector3Array([Vector3(0.0, SOLID_TIP, 0.0)])
	for i in sides:
		var a := TAU * i / sides
		corners.append(Vector3(cos(a) * rim, SOLID_HEIGHT + 0.01, sin(a) * rim))
	var lid := ConvexPolygonShape3D.new()
	lid.points = corners
	var lid_shape := CollisionShape3D.new()
	lid_shape.shape = lid
	body.add_child(lid_shape)

	add_child(body)
