extends Node3D
## The ship of Kapteeni Kajuutta. It lies in the grass between the playground and the pond, a little on
## its side, and how it came there he tells differently every time. She walks up the plank onto the
## deck, climbs the rope ladder to the crow's nest, looks through the spyglass (which happens to point at
## the treasure of her newest map) and turns the wheel. Flowers grow in the windows where the
## cannons were.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Clay := preload("res://scripts/clay.gd")
const Props := preload("res://scripts/props.gd")
const Captain := preload("res://scripts/treasure/captain.gd")
const Noises := preload("res://scripts/treasure/noises.gd")

const DECK := 1.2
## Where the mast stands on the deck, and how the ship lies (degrees: its bow up, on its side).
const MAST_AT := Vector3(0.0, DECK, -0.35)
const LIES := Vector3(2.4, 0.0, -6.0)
const DOWN := 0.12

var world: Node3D
var hunt: Node3D
var ladder: MastLadder
var ship: Node3D
var captain: Node3D

var _wheel: Node3D
var _turning := 0.0


## Stands it in its place: `dir`, its right side (with the plank) toward `toward`.
static func lay(of_world: Node3D, of_hunt: Node3D, dir: Vector3, toward: Vector3) -> Node3D:
	var node := new()
	node.name = "Ship"
	node.world = of_world
	node.hunt = of_hunt
	# (Its -Z is the bow; the right side, +X, looks at her who comes.)
	of_world.stand(node, dir, toward)
	node.global_basis = node.global_basis * Basis(Vector3.UP, PI * 0.5 + 0.30)
	return node


func _ready() -> void:
	add_to_group("landmark")
	set_meta("landmark", "ship")
	add_to_group("keep_clear")
	set_meta("radius", 5.5)
	ship = Node3D.new()
	ship.position.y = -DOWN
	ship.rotation_degrees = LIES
	add_child(ship)
	_solid(ship, Clay.still(ship, "treasure_ship"))
	var mast := Node3D.new()
	mast.position = MAST_AT
	ship.add_child(mast)
	_solid(mast, Clay.still(mast, "treasure_mast"))
	Clay.still(mast, "treasure_sail", {}, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 0.012)
	Clay.still(mast, "treasure_flag", {}, Vector3(0.02, 5.62, 0.02), Vector3(0.0, 24.0, 0.0), Vector3.ONE, 0.09)
	ladder = MastLadder.new()
	ladder.world = world
	mast.add_child(ladder)
	_plank()
	_flowers()
	_things(mast)
	captain = Captain.new()
	captain.world = world
	captain.hunt = hunt
	captain.position = Vector3(3.05, 0.0, 1.55)
	captain.position.y = _ground(captain.position)
	captain.rotation_degrees.y = -104.0
	add_child(captain)


func _solid(parent: Node3D, shape: MeshInstance3D) -> void:
	var body := StaticBody3D.new()
	var hull := CollisionShape3D.new()
	hull.shape = shape.mesh.create_trimesh_shape()
	body.add_child(hull)
	parent.add_child(body)


## From the grass up to the gap in the rail.
func _plank() -> void:
	var gate := to_local(ship.to_global(Vector3(1.36, DECK + 0.02, -0.80)))
	var foot := gate + Vector3(2.55, 0.0, -0.10)
	foot.y = _ground(foot) + 0.02
	var way := gate - foot
	var plank := Clay.still(self, "treasure_plank")
	var ahead := way.normalized()
	var side := ahead.cross(Vector3.UP).normalized()
	plank.transform = Transform3D(Basis(side, side.cross(ahead), -ahead) * Basis.from_scale(Vector3(1.0, 1.0, way.length() / 2.9)), foot)
	var body := StaticBody3D.new()
	var flat := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.80, 0.10, way.length() + 0.15)
	flat.shape = box
	body.add_child(flat)
	add_child(body)
	body.transform = Transform3D(Basis(side, side.cross(ahead), -ahead), foot + way * 0.5 + Vector3(0.0, -0.01, 0.0))


## How high the ground is there, in the ship's own place.
func _ground(at: Vector3) -> float:
	var there := to_global(Vector3(at.x, 0.0, at.z)) - world.global_position
	return to_local(world.global_position + world.planet.ground_point(there.normalized())).y


## Where the cannons were.
func _flowers() -> void:
	var paints := [Pal.RED, Pal.YELLOW, Pal.WHITE, Pal.ROSE]
	var bed := Node3D.new()
	ship.add_child(bed)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for side: float in [-1.0, 1.0]:
		var number := 0
		for z: float in [-2.35, -0.95, 0.55, 1.75]:
			number += 1
			var x := _half(z) * side
			for k in 6:
				var at := Vector3(x + side * rng.randf_range(0.0, 0.10), 0.74 + rng.randf_range(0.0, 0.05), z + rng.randf_range(-0.12, 0.12))
				var top := at + Vector3(side * rng.randf_range(0.10, 0.22), rng.randf_range(-0.02, 0.17), rng.randf_range(-0.12, 0.12))
				Build.rope(bed, [at, at.lerp(top, 0.5) + Vector3(0.0, 0.04, 0.0), top], [0.012, 0.011, 0.009], Mat.pair(Pal.LEAF), 5, 2)
				Build.sphere(bed, 0.040, Mat.pair(paints[(number + k) % 4] if k % 2 else paints[number % 4]), top, Vector3(1.0, 0.62, 1.0), 7)
				Build.sphere(bed, 0.017, Mat.pair(Pal.YELLOW if number % 4 != 1 else Pal.WHITE), top + Vector3(0.0, 0.022, 0.0), Vector3.ONE, 6)
	Build.bake(bed, true)


static func _half(z: float) -> float:
	var out := 1.5 * pow(1.0 - pow(clampf(-z / 4.2, 0.0, 1.0), 2.3), 0.85) if z < 0.0 else 1.5 * (1.0 - 0.22 * pow(z / 3.9, 2.4))
	return out * (0.60 + 0.40 * sqrt(1.2 / 1.9))


## The wheel before the cabin, a lantern, washing on a line, a barrel and a coil of rope.
func _things(mast: Node3D) -> void:
	_wheel = Wheel.new()
	_wheel.ship = self
	_wheel.position = Vector3(0.10, DECK, 2.02)
	ship.add_child(_wheel)
	var glass := Spyglass.new()
	glass.ship = self
	glass.position = Vector3(0.0, 3.6, -0.92)
	mast.add_child(glass)
	var still := Node3D.new()
	ship.add_child(still)
	for row: Array in [["barrel:apples", Vector3(-0.92, DECK, 1.62), 20.0], ["lantern", Vector3(1.05, 2.42, 2.38), 0.0], ["crate", Vector3(-0.95, DECK, -1.35), 70.0]]:
		var thing := Props.make(row[0])
		thing.position = row[1]
		thing.rotation_degrees.y = row[2]
		still.add_child(thing)
	var line := Props.washing(Vector3(0.0, 4.05, 1.02), Vector3(0.0, 2.92, 3.05), 0.20, ["socks", "shirt", "trousers", "socks"])
	still.add_child(line)


# ------------------------------------------------------------ up into the nest

## The rope ladder; she climbs it as she does that of the playground's rocket.
class MastLadder extends "res://scripts/playground/ladder.gd":
	func _ready() -> void:
		add_to_group("interactable")
		_low = Vector3(0.0, 0.05, 2.35)
		_up = Vector3(0.0, 1.0, -0.1385).normalized()
		_out = (_low - _up * _low.dot(_up)).normalized()
		_side = (-_out).cross(_up).normalized()

	func prompt() -> String:
		if busy:
			return ""
		return "[E]  Kiipeä alas" if to_local(player().global_position).y > 3.2 else "[E]  Kiipeä mastoon"


# ------------------------------------------------------------ the wheel

class Wheel extends Node3D:
	var ship: Node3D
	var _round: Node3D
	var _speed := 0.0
	var _next := 0.0

	func _ready() -> void:
		add_to_group("interactable")
		var post := Node3D.new()
		add_child(post)
		Build.lathe(post, [Vector3(0.0, 0.66, 0.0), Vector3(0.05, 0.65, 0.0), Vector3(0.055, 0.56, 0.0), Vector3(0.075, 0.44, 0.0), Vector3(0.060, 0.30, 0.0), Vector3(0.085, 0.12, 0.0), Vector3(0.15, 0.05, 0.0), Vector3(0.16, 0.0, 0.0)],
				Mat.pair(Pal.WOOD), Vector3(0.0, 0.0, 0.10), Vector3.ZERO, 12)
		Build.cylinder(post, 0.028, 0.028, 0.16, Mat.pair(Pal.YELLOW), Vector3(0.0, 0.62, 0.05), Vector3(90.0, 0.0, 0.0), 10)
		Build.bake(post, true)
		_round = Node3D.new()
		_round.position = Vector3(0.0, 0.62, -0.02)
		add_child(_round)
		Clay.still(_round, "treasure_wheel")

	func reach_distance(from: Vector3) -> float:
		var at := to_local(from)
		return Vector3(at.x, 0.0, at.z + 0.35).length() + 0.3 if absf(at.y) < 0.5 and at.length() < 1.3 else INF

	func prompt() -> String:
		return "[E]  Käännä ruoria"

	func interact(_who: Node) -> void:
		_speed = clampf(_speed + 7.0, 0.0, 15.0)
		Noises.play("creak", -10.0, 1.3)
		ship.player_turns()
		set_process(true)

	func _process(delta: float) -> void:
		if _speed < 0.05:
			set_process(false)
			return
		_round.rotation.z -= _speed * delta
		_speed = lerpf(_speed, 0.0, 1.0 - exp(-delta * 0.9))
		_next -= _speed * delta
		if _next < 0.0:
			_next = TAU / 8.0
			Sfx.play("step", -20.0, 1.7)


func player_turns() -> void:
	world.player.girl.react("laugh")


# ------------------------------------------------------------ the spyglass

## In the crow's nest: she looks far away over the planet, toward the cross of her newest map.
class Spyglass extends Node3D:
	var ship: Node3D
	var looking := false
	var _tube: Node3D

	func _ready() -> void:
		add_to_group("interactable")
		var post := Node3D.new()
		add_child(post)
		for k in 3:
			var a := k * TAU / 3.0 + 0.5
			Build.rope(post, [Vector3(cos(a) * 0.17, 0.0, sin(a) * 0.17), Vector3(cos(a) * 0.03, 0.62, sin(a) * 0.03)], [0.022, 0.016], Mat.pair(Pal.WOOD), 6, 1)
		Build.bake(post, true)
		_tube = Node3D.new()
		_tube.position = Vector3(0.0, 0.68, 0.0)
		add_child(_tube)
		Build.lathe(_tube, [Vector3(0.0, 0.27, 0.0), Vector3(0.052, 0.27, 0.0), Vector3(0.052, 0.10, 0.0), Vector3(0.041, 0.09, 0.0), Vector3(0.041, -0.08, 0.0), Vector3(0.031, -0.09, 0.0), Vector3(0.031, -0.24, 0.0), Vector3(0.040, -0.26, 0.0),
				Vector3(0.0, -0.26, 0.0)], Mat.pair(Pal.YELLOW), Vector3.ZERO, Vector3(-90.0, 0.0, 0.0), 12)
		Build.bake(_tube, true)

	func reach_distance(from: Vector3) -> float:
		if looking:
			return -1.0
		var at := to_local(from)
		return at.length() if at.length() < 1.0 and absf(at.y) < 0.5 else INF

	func prompt() -> String:
		return "[E]  Laske kaukoputki" if looking else "[E]  Katso kaukoputkeen"

	func _toward() -> Vector3:
		var newest: Array = ship.hunt.nearest() if ship.hunt != null else [null, INF]
		if newest[0] != null:
			return newest[0].dir
		return ship.world.planet.plaza_dir

	func interact(who: Node) -> void:
		if looking:
			_stop()
			return
		looking = true
		Sfx.play("blip", -12.0, 1.2)
		var up := global_position.normalized()
		var way := _toward() * 60.0 - global_position
		way = (way - up * way.dot(up)).normalized()
		_tube.global_basis = Basis.looking_at(way, up)
		var eye := global_position + up * 1.9 + way * 3.4
		var time := [0.0]
		who.face_toward(_toward())
		who.rig.show_from(func() -> Transform3D:
			# It drifts a little, as when one holds it oneself.
			time[0] += get_process_delta_time()
			var drift: float = sin(time[0] * 0.5) * 0.10
			var turned := way.rotated(up, drift)
			return Transform3D(Basis(), eye).looking_at(eye + turned * 10.0 - up * 3.2, up), 1.3)

	func _process(_delta: float) -> void:
		if looking and ship.world.player.global_position.distance_to(global_position) > 1.5:
			_stop()

	func _stop() -> void:
		looking = false
		ship.world.player.rig.stop_showing(0.9)
