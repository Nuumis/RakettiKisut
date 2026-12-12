extends Node3D
## The playground, west of the day town's plaza: a swing she can sit on and
## jump off at the top of the swing, a trampoline, a sandpit for building
## sandcastles, and a play rocket she climbs into and slides out of.
##
## world.gd makes this part, sets `world` and adds it to the world. Each toy
## is its own small node below; they all share the tools at the bottom.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Decor := preload("res://scripts/decor.gd")

## Where each toy stands, in metres from the middle of the park (x east, y south).
const SWING_AT := Vector2(2.5, -3.5)
const TRAMPOLINE_AT := Vector2(3.0, 2.5)
const SANDPIT_AT := Vector2(-3.0, 2.5)
const ROCKET_AT := Vector2(-3.0, -3.0)

## Set by world.gd before this part is added to the world.
var world


func _ready() -> void:
	var centre: Vector2 = world.PARK_AT
	var middle: Vector3 = world.village(centre)
	_place(Swing.new(), centre + SWING_AT, middle)
	_place(Trampoline.new(), centre + TRAMPOLINE_AT, middle)
	_place(Sandpit.new(), centre + SANDPIT_AT, middle)
	_place(PlayRocket.new(), centre + ROCKET_AT, middle)
	# A bench and a lantern for the grown-ups.
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	world.stand(Decor.bench(), world.village(centre + Vector2(0.0, 6.0)), middle)
	world.stand(Decor.lantern(), world.village(centre + Vector2(5.5, -0.5)), middle)
	for spot in [Vector2(-6.5, -1.0), Vector2(6.8, 5.5), Vector2(-6.0, 6.0)]:
		world.scatter(Decor.bush(rng), world.village(centre + spot), rng.randf() * TAU)


## Stands a toy at `at` (day-town metres) with its front toward the park's middle.
func _place(toy: Node3D, at: Vector2, middle: Vector3) -> void:
	toy.set("world", world)
	world.stand(toy, world.village(at), middle)


# ============================================================ the swing

## A swing on an A-frame. E sits her on it and it starts swinging by itself,
## higher and higher. Jump lets go and she flies off; E gets off gently.
class Swing extends Node3D:
	## How long the ropes are, and how high the bar is, in metres.
	const ROPE := 1.85
	const BAR := 2.4
	## How far it swings at most, in radians, and how quickly it gets there.
	const HIGHEST := 0.9
	const PUMP := 0.18
	const GRAVITY := 19.0

	var world
	var _pivot: Node3D
	var _seat: Node3D
	var _angle := 0.0
	var _amount := 0.0  # how far it swings now
	var _phase := 0.0
	var _riding := false

	func _ready() -> void:
		add_to_group("interactable")
		process_physics_priority = -10  # move the seat before she copies it
		var wood := Mat.pair(Pal.RED)
		var dark := Mat.pair(Pal.DARK)
		# Two A-shaped legs and the bar across the top.
		for side in [-1.0, 1.0]:
			for lean in [-1.0, 1.0]:
				Build.cylinder(self, 0.05, 0.06, 2.6, wood, Vector3(1.05 * side, BAR * 0.5, 0.45 * lean),
						Vector3(-11.0 * lean, 0.0, 0.0), 8)
		Build.cylinder(self, 0.06, 0.06, 2.3, wood, Vector3(0.0, BAR, 0.0), Vector3(0.0, 0.0, 90.0), 8)
		Decor.solid_box(self, Vector3(0.14, BAR, 1.2), Vector3(-1.05, BAR * 0.5, 0.0))
		Decor.solid_box(self, Vector3(0.14, BAR, 1.2), Vector3(1.05, BAR * 0.5, 0.0))
		# The swinging part: two ropes and a seat, hanging from the bar.
		_pivot = Build.pivot(self, Vector3(0.0, BAR - 0.04, 0.0))
		for side in [-1.0, 1.0]:
			Build.cylinder(_pivot, 0.012, 0.012, ROPE, dark, Vector3(0.24 * side, -ROPE * 0.5, 0.0), Vector3.ZERO, 4)
		Build.box(_pivot, Vector3(0.6, 0.05, 0.28), Mat.pair(Pal.WOOD), Vector3(0.0, -ROPE, 0.0))
		_seat = Build.pivot(_pivot, Vector3(0.0, -ROPE + 0.03, 0.0))

	func reach_distance(from: Vector3) -> float:
		if _riding:
			return -1.0
		return from.distance_to(to_global(Vector3(0.0, 0.3, 0.0))) * 0.9

	func prompt() -> String:
		return "[E]  Pois keinusta" if _riding else "[E]  Keinu"

	func interact(_who: Node) -> void:
		if _riding:
			_get_off()
		else:
			_riding = true
			_amount = 0.05
			_phase = 0.0
			world.player.board(_seat)
			Sfx.play("blip")
			Game.toast.emit("Paina hyppy-nappia, niin lennät!")

	func _physics_process(delta: float) -> void:
		if _riding and not world.player.riding:
			_riding = false  # something else took her off
		var speed := sqrt(GRAVITY / ROPE)
		if _riding:
			_amount = move_toward(_amount, HIGHEST, PUMP * delta)
		else:
			_amount = move_toward(_amount, 0.0, 0.25 * delta)
		_phase += speed * delta
		_angle = _amount * sin(_phase)
		_pivot.rotation.x = _angle
		if _riding and not Game.input_blocked() and Input.is_action_just_pressed("jump"):
			_let_go(speed)

	## She jumps off, flying the way the seat is moving at that moment.
	func _let_go(speed: float) -> void:
		var turning := _amount * speed * cos(_phase)  # how fast the swing is turning
		var along := _pivot.global_basis * Vector3(0.0, sin(_angle), -cos(_angle)) * ROPE * turning
		var up: Vector3 = world.player.global_position.normalized()
		_riding = false
		# A good push forward and upward, on top of the swing's own speed, so
		# that letting go always feels like flying.
		world.player.launch(along * 1.4 + up * 6.0 - global_basis.z * 3.0)
		Sfx.play("jump", -2.0, 1.2)

	func _get_off() -> void:
		_riding = false
		var spot := to_global(Vector3(0.0, 0.0, -1.1)).normalized()
		world.player.leave(spot, to_global(Vector3(0.0, 0.0, -3.0)).normalized())


# ============================================================ the trampoline

## A round trampoline on short legs. Its mat is in the group "trampoline",
## which makes her bounce (see player.gd). She gets on with a jump.
class Trampoline extends Node3D:
	const RADIUS := 1.5
	const HIGH := 0.45

	func _ready() -> void:
		var frame := Mat.pair(Pal.DARK)
		Build.cylinder(self, RADIUS - 0.05, RADIUS - 0.05, 0.04, Mat.pair(Pal.LEAF), Vector3(0.0, HIGH, 0.0),
				Vector3.ZERO, 20)
		Build.torus(self, RADIUS - 0.08, RADIUS + 0.12, Mat.pair(Pal.RED), Vector3(0.0, HIGH, 0.0), Vector3.ZERO,
				Vector3(1.0, 0.6, 1.0))
		for i in 6:
			var a := i * TAU / 6.0
			Build.cylinder(self, 0.035, 0.035, HIGH, frame, Vector3(cos(a) * RADIUS, HIGH * 0.5, sin(a) * RADIUS),
					Vector3.ZERO, 6)
		var mat := StaticBody3D.new()
		mat.add_to_group("trampoline")
		var shape := CollisionShape3D.new()
		var disc := CylinderShape3D.new()
		disc.radius = RADIUS + 0.1
		disc.height = 0.12
		shape.shape = disc
		shape.position = Vector3(0.0, HIGH - 0.06, 0.0)
		mat.add_child(shape)
		add_child(mat)


# ============================================================ the sandpit

## A wooden box of sand. E builds a sandcastle, a bit more with every press;
## when the pit is full of castles, E smooths the sand again.
class Sandpit extends Node3D:
	const SIZE := 3.4
	## Where the castles go, in the pit's own metres.
	const SPOTS := [Vector2(-0.8, -0.8), Vector2(0.8, -0.8), Vector2(-0.8, 0.8), Vector2(0.8, 0.8)]

	var world
	var _castles: Array[Node3D] = []
	var _stage := 0  # how far the castle being built has got (0 = not started)

	func _ready() -> void:
		add_to_group("interactable")
		var wood := Mat.pair(Pal.WOOD)
		Build.box(self, Vector3(SIZE - 0.2, 0.06, SIZE - 0.2), Mat.pair(Pal.SAND), Vector3(0.0, 0.02, 0.0))
		for side in [-1.0, 1.0]:
			Build.box(self, Vector3(SIZE, 0.14, 0.12), wood, Vector3(0.0, 0.05, SIZE * 0.5 * side))
			Build.box(self, Vector3(0.12, 0.14, SIZE), wood, Vector3(SIZE * 0.5 * side, 0.05, 0.0))
		# A bucket and a spade in the corner.
		Build.cylinder(self, 0.13, 0.1, 0.18, Mat.pair(Pal.RED), Vector3(1.3, 0.13, 1.3), Vector3.ZERO, 10)
		Build.box(self, Vector3(0.06, 0.03, 0.4), Mat.pair(Pal.YELLOW), Vector3(1.0, 0.07, 1.3), Vector3(0.0, 30.0, 0.0))

	func reach_distance(from: Vector3) -> float:
		var local := to_local(from)
		var outside := maxf(absf(local.x), absf(local.z)) - SIZE * 0.5
		return maxf(outside, 0.0) + 0.5

	func prompt() -> String:
		if _castles.size() >= SPOTS.size() and _stage == 0:
			return "[E]  Tasoita hiekka"
		return "[E]  Rakenna hiekkalinna"

	func interact(_who: Node) -> void:
		if _castles.size() >= SPOTS.size() and _stage == 0:
			for castle in _castles:
				castle.queue_free()
			_castles.clear()
			Sfx.play("splash", -6.0)
			return
		if _stage == 0:
			var spot: Vector2 = SPOTS[_castles.size()]
			var castle := Build.pivot(self, Vector3(spot.x, 0.05, spot.y))
			_castles.append(castle)
		_stage += 1
		_build_stage(_castles.back(), _stage)
		Sfx.play("plop", -4.0, 0.8 + _stage * 0.15)
		if _stage == 3:
			_stage = 0
			Sfx.play("sparkle", -4.0)
			Game.toast.emit("Hiekkalinna on valmis!")

	## Adds the next part of a castle: first a big square, then towers, then flags.
	func _build_stage(castle: Node3D, stage: int) -> void:
		var sand := Mat.cel(Pal.SAND[0].darkened(0.06), Pal.SAND[1].darkened(0.06))
		match stage:
			1:
				Build.box(castle, Vector3(0.55, 0.22, 0.55), sand, Vector3(0.0, 0.11, 0.0))
			2:
				for x in [-0.25, 0.25]:
					for z in [-0.25, 0.25]:
						Build.cylinder(castle, 0.09, 0.1, 0.36, sand, Vector3(x, 0.18, z), Vector3.ZERO, 8)
				Build.box(castle, Vector3(0.25, 0.22, 0.25), sand, Vector3(0.0, 0.33, 0.0))
			3:
				for x in [-0.25, 0.25]:
					for z in [-0.25, 0.25]:
						Build.cylinder(castle, 0.0, 0.1, 0.12, sand, Vector3(x, 0.42, z), Vector3.ZERO, 8)
				Build.cylinder(castle, 0.006, 0.006, 0.3, Mat.pair(Pal.DARK), Vector3(0.0, 0.58, 0.0), Vector3.ZERO, 4)
				Build.box(castle, Vector3(0.14, 0.08, 0.01), Mat.pair(Pal.RED), Vector3(0.07, 0.68, 0.0))
		castle.scale = Vector3.ONE * 0.9
		create_tween().tween_property(castle, "scale", Vector3.ONE, 0.15)


# ============================================================ the play rocket

## A play rocket with a door at the bottom and a slide coming out of a hatch
## near the top. E at the door: she climbs up inside, pops out of the hatch,
## and slides down to the grass.
class PlayRocket extends Node3D:
	const CLIMB_TIME := 1.4
	const SLIDE_TIME := 1.6
	## The top and bottom of the slide, in the rocket's own metres. The slide
	## comes out of the back (+Z), away from the door at the front.
	const SLIDE_TOP := Vector3(0.0, 2.9, 1.0)
	const SLIDE_END := Vector3(0.0, 0.3, 4.6)
	const DOOR := Vector3(0.0, 0.05, -1.0)

	var world
	var _seat: Node3D
	var _time := -1.0  # seconds into the trip, or -1 when nobody is in it

	func _ready() -> void:
		add_to_group("interactable")
		process_physics_priority = -10
		var red := Mat.pair(Pal.RED)
		var cream := Mat.pair(Pal.CREAM)
		var dark := Mat.pair(Pal.DARK)
		# Body, nose cone and three fins.
		Build.cylinder(self, 0.85, 0.95, 3.2, cream, Vector3(0.0, 1.6, 0.0), Vector3.ZERO, 16)
		Build.cylinder(self, 0.97, 0.97, 0.3, red, Vector3(0.0, 0.15, 0.0), Vector3.ZERO, 16)
		Build.cylinder(self, 0.88, 0.88, 0.18, red, Vector3(0.0, 2.2, 0.0), Vector3.ZERO, 16)
		Build.cylinder(self, 0.0, 0.85, 1.4, red, Vector3(0.0, 3.9, 0.0), Vector3.ZERO, 16)
		Build.sphere(self, 0.13, Mat.glow(Pal.GOLD), Vector3(0.0, 4.62, 0.0), Vector3.ONE, 8)
		for i in 3:
			var arm := Build.pivot(self, Vector3.ZERO, Vector3(0.0, 60.0 + i * 120.0, 0.0))
			Build.box(arm, Vector3(0.12, 1.3, 0.8), red, Vector3(0.0, 0.65, 1.1), Vector3(-15.0, 0.0, 0.0))
		# A round window, the door at the front and the hatch at the back.
		Build.cylinder(self, 0.32, 0.32, 0.08, dark, Vector3(0.0, 2.75, -0.86), Vector3(90.0, 0.0, 0.0), 14)
		Build.cylinder(self, 0.24, 0.24, 0.1, Mat.pair(Pal.WATER), Vector3(0.0, 2.75, -0.87), Vector3(90.0, 0.0, 0.0), 14)
		Build.box(self, Vector3(0.7, 1.15, 0.08), dark, Vector3(0.0, 0.6, -0.92))
		Build.sphere(self, 0.35, dark, Vector3(0.0, 1.18, -0.92), Vector3(1.0, 1.0, 0.2), 10)
		Build.box(self, Vector3(0.75, 0.75, 0.08), dark, Vector3(0.0, 3.2, 0.9))
		# The slide: a yellow chute with low sides.
		var along := SLIDE_END - SLIDE_TOP
		var middle := (SLIDE_TOP + SLIDE_END) * 0.5 - Vector3(0.0, 0.08, 0.0)
		var tilt := Vector3(rad_to_deg(atan2(along.y, along.z)) * -1.0, 0.0, 0.0)
		var yellow := Mat.pair(Pal.YELLOW)
		Build.box(self, Vector3(0.7, 0.06, along.length() + 0.3), yellow, middle, tilt)
		for side in [-1.0, 1.0]:
			Build.box(self, Vector3(0.06, 0.18, along.length() + 0.3), yellow, middle + Vector3(0.35 * side, 0.08, 0.0), tilt)
		# Legs holding up the slide.
		for k in [0.35, 0.7]:
			var at := SLIDE_TOP.lerp(SLIDE_END, k)
			Build.cylinder(self, 0.04, 0.04, at.y, dark, Vector3(0.0, at.y * 0.5, at.z), Vector3.ZERO, 6)
		Decor.solid_cylinder(self, 0.95, 4.2)
		_seat = Build.pivot(self, DOOR)
		# The slide is not solid, so tell space.gd that nothing may land on it.
		var chute := Build.pivot(self, Vector3(middle.x, 0.0, middle.z))
		chute.set_meta("radius", along.length() * 0.5 + 0.6)
		chute.add_to_group("keep_clear")

	func reach_distance(from: Vector3) -> float:
		if _time >= 0.0:
			return -1.0
		return from.distance_to(to_global(DOOR))

	func prompt() -> String:
		return "" if _time >= 0.0 else "[E]  Kiipeä raketin sisään"

	func interact(_who: Node) -> void:
		if _time >= 0.0:
			return
		_time = 0.0
		_seat.position = DOOR
		_seat.basis = Basis.IDENTITY
		world.player.board(_seat)
		world.player.girl.visible = false
		Sfx.play("blip")

	func _physics_process(delta: float) -> void:
		if _time < 0.0:
			return
		if not world.player.riding:
			_time = -1.0
			return
		_time += delta
		if _time < CLIMB_TIME:
			# Up the ladder inside, out of sight.
			var k := _time / CLIMB_TIME
			_seat.position = DOOR.lerp(SLIDE_TOP, k)
			world.player.girl.visible = false
		elif _time < CLIMB_TIME + SLIDE_TIME:
			# Out of the hatch and down the slide, faster and faster.
			if not world.player.girl.visible:
				world.player.girl.visible = true
				Sfx.play("cast", -2.0, 0.7)
				Game.toast.emit("Jippii!")
			var k := (_time - CLIMB_TIME) / SLIDE_TIME
			_seat.position = SLIDE_TOP.lerp(SLIDE_END, k * k)
			var down := (SLIDE_END - SLIDE_TOP).normalized()
			_seat.basis = Basis.looking_at(down, Vector3.UP.slide(down).normalized())
		else:
			_time = -1.0
			var ahead := global_basis.z.normalized()
			world.player.launch(ahead * 4.0)
