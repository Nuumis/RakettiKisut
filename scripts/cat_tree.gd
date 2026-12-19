extends Node3D
## A giant cat tree: posts wound with rope, platforms with a soft carpet, little
## houses, tunnels, hammocks that bounce, scratching boards and toys on strings.
## climb_planet.gd makes one, calls the functions below for each part, and then
## finish(). Everything is in metres from the middle of its foot, y being up.
##
## `route` is the way up that it was planned for, from platform to platform:
## [where her feet are, how she gets there ("jump", "bounce", "kick", "walk" or
## "hook")]. The self-test checks that every step of it can be done.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const HookRing := preload("res://scripts/hook_ring.gd")

const SISAL := [Color("e6c68f"), Color("bb9059")]
const ROPE_GAP := [Color("cf9f63"), Color("a0743f")]
const CREAM := [Color("f7ecd2"), Color("d8c39a")]
const TEAL := [Color("63c0b2"), Color("3b8f8c")]
const ROSE := [Color("f59fa6"), Color("cf6b7e")]
const MUSTARD := [Color("f5c451"), Color("cf9330")]
const PLUM := [Color("9a78c2"), Color("6b4f95")]
const WOOD := [Color("b9784a"), Color("854f33")]
const BOX := [Color("dcaa6c"), Color("ad7b46")]
const CARPETS := [TEAL, ROSE, MUSTARD, PLUM, CREAM]

## How thick a platform is.
const THICK := 0.36

var route: Array = []
## Where coins wait, from its foot.
var coins: Array[Vector3] = []
## Where its bell hangs, if it has one.
var bell_at := Vector3.ZERO
## How high it is, and how far it reaches to the sides (for the rocket).
var high := 0.0
var wide := 0.0

var _solid: StaticBody3D
var _toys: Array = []    # [node, how fast it sways, where in its sway]
var _movers: Array = []  # [body, kind, ...], see _physics_process()
var _time := 0.0


func _init() -> void:
	_solid = StaticBody3D.new()
	add_child(_solid)


## All parts are there: melts the shapes together.
func finish() -> void:
	Build.melt(self)


func _shape(shape: Shape3D, at: Transform3D) -> void:
	var node := CollisionShape3D.new()
	node.shape = shape
	node.transform = at
	_solid.add_child(node)
	high = maxf(high, at.origin.y + 1.0)
	wide = maxf(wide, Vector2(at.origin.x, at.origin.z).length() + 1.5)


func _solid_box(size: Vector3, at: Vector3, turn := 0.0, tip := 0.0) -> void:
	var box := BoxShape3D.new()
	box.size = size
	_shape(box, Transform3D(Basis.from_euler(Vector3(tip, turn, 0.0)), at))


# ------------------------------------------------------------ the parts

## A post wound with rope, from height `from` to `to`.
func post(at: Vector2, from: float, to: float, r := 0.5) -> void:
	var profile := [Vector3(r * 0.9, to, 0.0)]
	var y := to - 0.08
	var out := true
	while y > from:
		profile.append(Vector3(r if out else r * 0.93, y, 0.0))
		out = not out
		y -= 0.17
	profile.append(Vector3(r * 0.9, from, 0.0))
	Build.lathe(self, profile, Mat.pair(SISAL), Vector3(at.x, 0.0, at.y), Vector3.ZERO, 14)
	# (Darker in between the turns of the rope.)
	Build.cylinder(self, r * 0.958, r * 0.958, to - from - 0.2, Mat.pair(ROPE_GAP), Vector3(at.x, (from + to) * 0.5 - 0.06, at.y), Vector3.ZERO, 14)
	var pole := CylinderShape3D.new()
	pole.radius = r
	pole.height = to - from
	_shape(pole, Transform3D(Basis.IDENTITY, Vector3(at.x, (from + to) * 0.5, at.y)))


## A round platform whose carpet is at height `at.y`.
func disc(at: Vector3, r: float, paint: Array) -> void:
	Build.lathe(self, [Vector3(r - 0.1, 0.0, 0.0), Vector3(r, -0.08, 0.0), Vector3(r, -THICK + 0.08, 0.0), Vector3(r - 0.1, -THICK, 0.0)], Mat.pair(paint), at, Vector3.ZERO, 26)
	Build.cylinder(self, r - 0.06, r - 0.3, 0.12, Mat.pair(WOOD), at - Vector3(0.0, THICK + 0.05, 0.0), Vector3.ZERO, 22)
	_flat_disc(_solid, at, r)
	wide = maxf(wide, Vector2(at.x, at.z).length() + r)
	high = maxf(high, at.y + 1.2)


static func _flat_disc(body: Node3D, at: Vector3, r: float) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = r
	shape.height = THICK
	var node := CollisionShape3D.new()
	node.shape = shape
	node.position = at - Vector3(0.0, THICK * 0.5, 0.0)
	body.add_child(node)


## A square platform, `size` wide (x) and deep (z), turned by `turn` radians.
func slab(at: Vector3, size: Vector2, paint: Array, turn := 0.0) -> void:
	var deg := Vector3(0.0, rad_to_deg(turn), 0.0)
	Build.box(self, Vector3(size.x, THICK - 0.12, size.y), Mat.pair(paint), at - Vector3(0.0, (THICK - 0.12) * 0.5, 0.0), deg)
	Build.box(self, Vector3(size.x - 0.12, 0.14, size.y - 0.12), Mat.pair(WOOD), at - Vector3(0.0, THICK - 0.05, 0.0), deg)
	_solid_box(Vector3(size.x, THICK, size.y), at - Vector3(0.0, THICK * 0.5, 0.0), turn)
	wide = maxf(wide, Vector2(at.x, at.z).length() + size.length() * 0.5)
	high = maxf(high, at.y + 1.2)


## An arm of wood from a post out to a platform.
func arm(from: Vector3, to: Vector3) -> void:
	var way := to - from
	Build.box(self, Vector3(0.28, 0.24, way.length()), Mat.pair(WOOD), (from + to) * 0.5, Vector3(0.0, rad_to_deg(atan2(way.x, way.z)), 0.0))
	_solid_box(Vector3(0.28, 0.24, way.length()), (from + to) * 0.5, atan2(way.x, way.z))


## A little house to go into, with a round door toward -Z (turned by `turn`).
## `at` is the middle of its floor. She can stand on its roof, `size.y` higher.
func cubby(at: Vector3, size: Vector3, paint: Array, turn := 0.0) -> void:
	var h := Build.pivot(self, at, Vector3(0.0, rad_to_deg(turn), 0.0))
	var t := 0.16
	var mat := Mat.pair(paint)
	var trim := Mat.pair(CREAM)
	var door := minf(0.82, size.y * 0.5 - 0.24)
	Build.board_with_hole(h, Vector3(size.x, size.y, t), door, door + 0.12, mat, Vector3(0.0, 0.0, -size.z * 0.5 + t * 0.5))
	Build.torus(h, door - 0.02, door + 0.13, trim, Vector3(0.0, door + 0.12, -size.z * 0.5), Vector3(90.0, 0.0, 0.0))
	Build.box(h, Vector3(size.x, size.y, t), mat, Vector3(0.0, size.y * 0.5, size.z * 0.5 - t * 0.5))
	for side: float in [-1.0, 1.0]:
		Build.box(h, Vector3(t, size.y, size.z - t * 2.0), mat, Vector3((size.x - t) * 0.5 * side, size.y * 0.5, 0.0))
		# The roof has cat's ears.
		Build.cylinder(h, 0.0, 0.34, 0.6, mat, Vector3((size.x * 0.5 - 0.36) * side, size.y + 0.28, -size.z * 0.5 + 0.36), Vector3(0.0, 45.0, 0.0), 4)
	Build.box(h, Vector3(size.x + 0.16, 0.16, size.z + 0.16), trim, Vector3(0.0, size.y - 0.08, 0.0))
	Build.box(h, Vector3(size.x - 0.1, 0.08, size.z - 0.1), trim, Vector3(0.0, 0.04, 0.0))
	Build.sphere(h, 0.6, Mat.pair(ROSE), Vector3(0.0, 0.1, size.z * 0.18), Vector3(1.1, 0.3, 0.9), 12)
	var turned := Transform3D(Basis(Vector3.UP, turn), at)
	var jamb := size.x * 0.5 - door * 0.8
	for piece: Array in [[Vector3(size.x, size.y, t), Vector3(0.0, size.y * 0.5, size.z * 0.5 - t * 0.5)], [Vector3(t, size.y, size.z), Vector3((size.x - t) * 0.5, size.y * 0.5, 0.0)],
			[Vector3(t, size.y, size.z), Vector3((t - size.x) * 0.5, size.y * 0.5, 0.0)], [Vector3(size.x + 0.16, 0.16, size.z + 0.16), Vector3(0.0, size.y - 0.08, 0.0)],
			[Vector3(jamb, size.y, t), Vector3((size.x - jamb) * 0.5, size.y * 0.5, (t - size.z) * 0.5)], [Vector3(jamb, size.y, t), Vector3((jamb - size.x) * 0.5, size.y * 0.5, (t - size.z) * 0.5)],
			[Vector3(size.x, size.y - door * 2.0 - 0.1, t), Vector3(0.0, (size.y + door * 2.0 + 0.1) * 0.5, (t - size.z) * 0.5)]]:
		var box := BoxShape3D.new()
		box.size = piece[0]
		_shape(box, turned * Transform3D(Basis.IDENTITY, piece[1]))
	high = maxf(high, at.y + size.y + 1.2)


## A round hammock: a trampoline. 1 is the usual `bounce`.
func hammock(at: Vector3, r: float, paint: Array, bounce := 1.0) -> void:
	Build.torus(self, r - 0.14, r + 0.06, Mat.pair(WOOD), at)
	Build.lathe(self, [Vector3(r - 0.06, -0.02, 0.0), Vector3(r * 0.7, -0.16, 0.0), Vector3(r * 0.35, -0.23, 0.0), Vector3(0.0, -0.25, 0.0), Vector3(r * 0.35, -0.29, 0.0), Vector3(r * 0.7, -0.22, 0.0), Vector3(r - 0.02, -0.08, 0.0)],
			Mat.pair(paint), at, Vector3.ZERO, 24)
	Build.sphere(self, 0.28, Mat.pair(CREAM), at + Vector3(0.0, -0.235, 0.0), Vector3(1.0, 0.1, 0.8), 10)  # a paw print
	for k in 3:
		Build.sphere(self, 0.12, Mat.pair(CREAM), at + Vector3((k - 1) * 0.26, -0.21, -0.38 + absf(k - 1) * 0.1), Vector3(1.0, 0.16, 1.0), 8)
	var body := StaticBody3D.new()
	body.add_to_group("trampoline")
	body.set_meta("bounce", bounce)
	_flat_disc(body, at + Vector3(0.0, -0.06, 0.0), r)
	add_child(body)
	wide = maxf(wide, Vector2(at.x, at.z).length() + r)


## A scratching board to kick off: it stands on `at`, and faces both ways along Z.
func board(at: Vector3, size: Vector2, turn := 0.0, paint: Array = TEAL) -> void:
	var h := Build.pivot(self, at, Vector3(0.0, rad_to_deg(turn), 0.0))
	Build.box(h, Vector3(size.x, size.y, 0.4), Mat.pair(SISAL), Vector3(0.0, size.y * 0.5, 0.0))
	for side: float in [-1.0, 1.0]:
		Build.box(h, Vector3(0.3, size.y + 0.1, 0.56), Mat.pair(paint), Vector3((size.x * 0.5 - 0.15) * side, size.y * 0.5, 0.0))
		# Claw marks, three side by side.
		var y := 1.2
		var n := 0
		while y < size.y - 1.0:
			for k in 3:
				Build.box(h, Vector3(0.07, 0.95, 0.03), Mat.pair(WOOD), Vector3((n % 3 - 1) * size.x * 0.22 + (k - 1) * 0.2, y + k * 0.1, 0.2 * side), Vector3(0.0, 0.0, 9.0 * (1 if n % 2 == 0 else -1)))
			y += 1.75
			n += 1
	Build.box(h, Vector3(size.x, 0.3, 0.56), Mat.pair(paint), Vector3(0.0, size.y - 0.1, 0.0))
	_solid_box(Vector3(size.x, size.y, 0.5), at + Vector3(0.0, size.y * 0.5, 0.0), turn)


## A tunnel to walk through from `from` to `to` (the middle of its floor at both ends).
func tunnel(from: Vector3, to: Vector3, paint: Array, r := 1.0) -> void:
	var way := to - from
	var long := way.length()
	var turn := atan2(way.x, way.z)
	var tip := -asin(way.y / long)
	var frame := Transform3D(Basis.from_euler(Vector3(tip, turn, 0.0)), (from + to) * 0.5)
	var h := Node3D.new()
	h.transform = frame
	add_child(h)
	Build.pipe(h, r, r + 0.14, long, Mat.pair(paint), Vector3(0.0, r, 0.0), Vector3(90.0, 0.0, 0.0))
	var rings := maxi(2, roundi(long / 1.4))
	for k in rings + 1:
		Build.torus(h, r + 0.02, r + 0.24, Mat.pair(CREAM), Vector3(0.0, r, long * (float(k) / rings - 0.5)), Vector3(90.0, 0.0, 0.0))
	for k in 8:
		var a := k * TAU / 8.0
		var box := BoxShape3D.new()
		box.size = Vector3(0.95 * r, 0.16, long)
		var out := Vector3(sin(a), -cos(a), 0.0)
		_shape(box, frame * Transform3D(Basis(Vector3.BACK, a), Vector3(0.0, r, 0.0) + out * (r * 0.96 + 0.06)))


## A ramp with steps of rope.
func ramp(from: Vector3, to: Vector3, width: float, paint: Array) -> void:
	var way := to - from
	var long := way.length()
	var turn := atan2(way.x, way.z)
	var tip := -asin(way.y / long)
	var frame := Transform3D(Basis.from_euler(Vector3(tip, turn, 0.0)), (from + to) * 0.5)
	var h := Node3D.new()
	h.transform = frame
	add_child(h)
	Build.box(h, Vector3(width, 0.2, long), Mat.pair(paint), Vector3(0.0, -0.1, 0.0))
	for k in maxi(1, int(long / 0.6)):
		Build.cylinder(h, 0.05, 0.05, width - 0.1, Mat.pair(SISAL), Vector3(0.0, 0.01, -long * 0.5 + 0.3 + k * 0.6), Vector3(0.0, 0.0, 90.0), 6)
	var box := BoxShape3D.new()
	box.size = Vector3(width, 0.2, long)
	_shape(box, frame * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.1, 0.0)))


## A hanging bridge of planks, sagging a little in the middle.
func bridge(from: Vector3, to: Vector3, paint: Array) -> void:
	var way := to - from
	var turn := atan2(way.x, way.z)
	var count := maxi(3, roundi(Vector2(way.x, way.z).length() / 0.62))
	var side := Vector3(cos(turn), 0.0, -sin(turn))
	var rails := [[], []]
	for k in count:
		var t := (k + 0.5) / count
		var at := from.lerp(to, t) - Vector3(0.0, sin(t * PI) * 0.35, 0.0)
		Build.box(self, Vector3(1.5, 0.12, 0.5), Mat.pair(paint if k % 2 == 0 else CREAM), at - Vector3(0.0, 0.06, 0.0), Vector3(0.0, rad_to_deg(turn), 0.0))
		for s in 2:
			rails[s].append(at + side * (s * 2 - 1) * 0.72 + Vector3(0.0, 0.02, 0.0))
	for s in 2:
		var thick := []
		for p in rails[s]:
			thick.append(0.05)
		Build.rope(self, rails[s], thick, Mat.pair(SISAL), 6, 1)
	# (Solid in three flat pieces.)
	for k in 3:
		var a := from.lerp(to, k / 3.0) - Vector3(0.0, sin(k / 3.0 * PI) * 0.35, 0.0)
		var b := from.lerp(to, (k + 1) / 3.0) - Vector3(0.0, sin((k + 1) / 3.0 * PI) * 0.35, 0.0)
		var piece := b - a
		_solid_box(Vector3(1.5, 0.14, piece.length() + 0.1), (a + b) * 0.5 - Vector3(0.0, 0.07, 0.0), turn, -asin(piece.y / piece.length()))


## A toy on a string under `at`: a ball, a mouse or a bunch of feathers.
func toy(at: Vector3, long: float, kind: String) -> void:
	var h := Build.pivot(self, at)
	h.set_script(preload("res://scripts/sway_toy.gd"))
	Build.cylinder(h, 0.025, 0.025, long, Mat.pair(CREAM), Vector3(0.0, -long * 0.5, 0.0), Vector3.ZERO, 5)
	var end := Vector3(0.0, -long, 0.0)
	match kind:
		"ball":
			Build.sphere(h, 0.34, Mat.pair(ROSE), end, Vector3.ONE, 14)
			Build.torus(h, 0.3, 0.37, Mat.pair(CREAM), end, Vector3(20.0, 0.0, 12.0))
		"mouse":
			var grey := Mat.cel(Color("b8bccb"), Color("878da3"))
			Build.sphere(h, 0.26, grey, end, Vector3(0.85, 1.5, 0.85), 12)
			for side: float in [-1.0, 1.0]:
				Build.sphere(h, 0.13, grey, end + Vector3(0.18 * side, -0.22, 0.0), Vector3(1.0, 1.0, 0.35), 10)
				Build.sphere(h, 0.035, Mat.glow(Pal.COFFEE), end + Vector3(0.09 * side, -0.26, -0.19), Vector3.ONE, 6)
			Build.sphere(h, 0.05, Mat.pair(ROSE), end + Vector3(0.0, -0.4, 0.0), Vector3.ONE, 6)
		_:
			for k in 5:
				var feather := Build.pivot(h, end + Vector3(0.0, 0.1, 0.0), Vector3(22.0, k * 72.0, 0.0))
				Build.sphere(feather, 0.4, Mat.pair(CARPETS[k % 4]), Vector3(0.0, -0.34, 0.0), Vector3(0.3, 1.0, 0.1), 8)
	Build.bake(h)


## Platforms on arms that turn round the post at (0, 0), `speed` radians a second.
func carousel(y: float, reach: float, arms: int, r: float, speed: float, paint: Array) -> void:
	var body := AnimatableBody3D.new()
	body.set_script(preload("res://scripts/carousel.gd"))
	body.speed = speed
	body.position = Vector3(0.0, y, 0.0)
	for k in arms:
		var a := k * TAU / arms
		var at := Vector3(sin(a), 0.0, cos(a)) * reach
		Build.lathe(body, [Vector3(r - 0.1, 0.0, 0.0), Vector3(r, -0.08, 0.0), Vector3(r, -THICK + 0.08, 0.0), Vector3(r - 0.1, -THICK, 0.0)], Mat.pair(paint), at, Vector3.ZERO, 24)
		Build.box(body, Vector3(0.28, 0.2, reach), Mat.pair(WOOD), at * 0.5 - Vector3(0.0, THICK - 0.02, 0.0), Vector3(0.0, rad_to_deg(a), 0.0))
		_flat_disc(body, at, r)
	Build.cylinder(body, 0.95, 0.95, 0.3, Mat.pair(WOOD), Vector3(0.0, -THICK + 0.02, 0.0), Vector3.ZERO, 18)
	# (The wood between them holds her too.)
	var hub := CylinderShape3D.new()
	hub.radius = 0.95
	hub.height = 0.3
	var middle := CollisionShape3D.new()
	middle.shape = hub
	middle.position = Vector3(0.0, -THICK + 0.02, 0.0)
	body.add_child(middle)
	for k in arms:
		var a := k * TAU / arms
		var beam := BoxShape3D.new()
		beam.size = Vector3(0.28, 0.2, reach)
		var node := CollisionShape3D.new()
		node.shape = beam
		node.transform = Transform3D(Basis(Vector3.UP, a), Vector3(sin(a), 0.0, cos(a)) * reach * 0.5 - Vector3(0.0, THICK - 0.02, 0.0))
		body.add_child(node)
	Build.bake(body)
	add_child(body)
	wide = maxf(wide, reach + r)
	high = maxf(high, y + 1.2)


## A golden ring for the grappling hook, under a balloon.
func ring(at: Vector3) -> void:
	var node := HookRing.new()
	node.position = at
	add_child(node)


## A step of the planned way up.
func step(at: Vector3, how := "jump") -> void:
	route.append([at, how])


## A coin floating over a place.
func coin(at: Vector3) -> void:
	coins.append(at + Vector3(0.0, 0.75, 0.0))


## The frame for the bell at the very top, standing on `at`.
func bell(at: Vector3) -> void:
	for side: float in [-1.0, 1.0]:
		Build.cylinder(self, 0.09, 0.11, 2.5, Mat.pair(WOOD), at + Vector3(0.95 * side, 1.25, 0.0), Vector3.ZERO, 8)
		Build.sphere(self, 0.16, Mat.pair(ROSE), at + Vector3(0.95 * side, 2.55, 0.0), Vector3.ONE, 10)
		var pole := CylinderShape3D.new()
		pole.radius = 0.11
		pole.height = 2.5
		_shape(pole, Transform3D(Basis.IDENTITY, at + Vector3(0.95 * side, 1.25, 0.0)))
	Build.cylinder(self, 0.08, 0.08, 1.9, Mat.pair(WOOD), at + Vector3(0.0, 2.42, 0.0), Vector3(0.0, 0.0, 90.0), 8)
	bell_at = at + Vector3(0.0, 2.36, 0.0)
