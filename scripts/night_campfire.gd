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

	# A patch of dark ash, sunk a little so the curved ground never shows under it.
	Build.cylinder(self, 0.95, 1.0, 0.16, Mat.pair(Pal.DARK), Vector3(0.0, -0.03, 0.0), Vector3.ZERO, 14)

	# A ring of stones round it, each lying with its long side along the ring.
	var rock := Mat.pair(Pal.ROCK)
	for i in 9:
		var a := TAU * i / 9.0 + rng.randf_range(-0.08, 0.08)
		var r := rng.randf_range(0.16, 0.22)
		var stone := Build.sphere(self, r, rock, Vector3(cos(a) * 0.86, r * 0.3, sin(a) * 0.86),
				Vector3(1.25, 0.8, 1.0), 7)
		stone.rotation.y = -a - PI * 0.5 + rng.randf_range(-0.3, 0.3)

	# Three logs laid across each other, one end of each resting on the ground.
	var bark := [Mat.pair(Pal.WOOD), Mat.pair(Pal.DARK), Mat.pair(Pal.WOOD)]
	for i in 3:
		var arm := Build.pivot(self, Vector3(0.0, 0.11 + i * 0.07, 0.0), Vector3(0.0, i * 60.0 + 20.0, 0.0))
		Build.cylinder(arm, 0.085, 0.1, 1.3, bark[i], Vector3.ZERO, Vector3(0.0, 0.0, 84.0), 7)

	# The flames: a big orange one, a golden one inside it and a pale heart, with
	# two smaller tongues beside them.
	var orange := Pal.GINGER[0]
	var ember := Pal.SCARLET.lerp(Pal.GINGER[0], 0.45)
	_flame(0.4, 1.1, orange, true, Vector3(0.0, 0.1, 0.0))
	_flame(0.27, 0.76, Pal.GOLD, true, Vector3(0.0, 0.12, 0.0))
	_flame(0.14, 0.44, Pal.LEMON, false, Vector3(0.0, 0.14, 0.0))
	_flame(0.2, 0.62, ember, true, Vector3(0.27, 0.1, 0.1))
	_flame(0.18, 0.52, ember, true, Vector3(-0.2, 0.1, -0.22))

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


## One tongue of flame: a cone standing on `at`. A `hollow` one is drawn inside
## out, so that the smaller flames inside it show through its near side.
func _flame(radius: float, height: float, color: Color, hollow: bool, at: Vector3) -> void:
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = radius
	cone.height = height
	cone.radial_segments = 8
	cone.rings = 1
	cone.flip_faces = hollow
	var base := Build.pivot(self, at)
	Build.add(base, cone, Mat.glow(color), Vector3(0.0, height * 0.5, 0.0))
	_flames.append(base)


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
	_browned = _browned_fish()
	for fish: Node3D in [_raw, _browned]:
		# Nose up along the stick, and a little bigger than life so it is easy to see.
		fish.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		fish.scale = Vector3.ONE * 1.5
		_turner.add_child(fish)


## A fish that has been over the fire: the same shape as a raw one, in golden browns.
func _browned_fish() -> Node3D:
	var fish := Decor.fish()
	var swaps := {
		Mat.pair(Pal.LEAF): Mat.pair(Pal.GINGER),
		Mat.pair(Pal.GRASS): Mat.pair(Pal.SAND),
		Mat.pair(Pal.PINE): Mat.pair(Pal.WOOD),
		Mat.pair(Pal.RED): Mat.pair(Pal.DARK),
	}
	for part in fish.get_children():
		var shape := part as MeshInstance3D
		if shape != null and swaps.has(shape.material_override):
			shape.material_override = swaps[shape.material_override]
	return fish


## A log lying on its side to sit on, `bearing` radians round the fire, turned
## so that whoever sits on it looks into the flames.
func _build_seat(bearing: float) -> void:
	# The ground has curved a few centimetres down by here, so the log sits a little low.
	var seat := Build.pivot(self, Vector3(sin(bearing), 0.0, -cos(bearing)) * SEAT_DISTANCE + Vector3(0.0, -0.06, 0.0))
	seat.rotation.y = -bearing
	Build.cylinder(seat, 0.24, 0.24, 1.3, Mat.pair(Pal.WOOD), Vector3(0.0, 0.22, 0.0), Vector3(0.0, 0.0, 90.0), 9)
	# Pale rings where the log was sawn through.
	for end: float in [-1.0, 1.0]:
		Build.cylinder(seat, 0.19, 0.19, 0.04, Mat.pair(Pal.SAND), Vector3(0.64 * end, 0.22, 0.0),
				Vector3(0.0, 0.0, 90.0), 9)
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
