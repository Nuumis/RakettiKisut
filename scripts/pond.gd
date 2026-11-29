extends Node3D
## The fishing pond: rocks, reeds and lily pads around the water, and the
## "fish here" spot along its edge. She can also wade in and swim.
## `planet` and `fishing` must be set before this is added to the world.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Decor := preload("res://scripts/decor.gd")
const Planet := preload("res://scripts/planet.gd")

## How close to the water she has to be to cast.
const BANK_WIDTH := 1.9

var planet: Planet
var fishing: Node
## Direction of the middle of the pond.
var dir := Vector3.UP
## From the middle of the pond to where the water meets the bank.
var water_radius := 4.8

var _toward_plaza := Vector3.RIGHT
var _sideways := Vector3.BACK


func _ready() -> void:
	add_to_group("interactable")
	dir = planet.pond_dir
	water_radius = planet.shore_radius()
	_toward_plaza = (planet.plaza_dir - dir * planet.plaza_dir.dot(dir)).normalized()
	_sideways = dir.cross(_toward_plaza)
	_build()


## 0 anywhere on the bank or in the shallows at the edge, otherwise "too far
## away". Out in the middle she is swimming, and nobody fishes while swimming.
func reach_distance(from: Vector3) -> float:
	var from_middle := planet.arc(from.normalized(), dir)
	if from_middle > water_radius - 0.9 and from_middle < water_radius + BANK_WIDTH:
		return 0.0
	return INF


func prompt() -> String:
	if Game.has("rod"):
		return "[E]  Kalasta"
	return "Tarvitset ongen. Sen saa tavarakaupasta."


func interact(_player: Node) -> void:
	if Game.has("rod"):
		fishing.start()
	else:
		Sfx.play("nope")
		Game.toast.emit("Tarvitset ensin ongen!")


## The direction of a spot `distance` metres from the middle of the pond.
## `bearing` 0 points toward the plaza and goes round from there, in radians.
func spot(bearing: float, distance: float) -> Vector3:
	var along := _toward_plaza * cos(bearing) + _sideways * sin(bearing)
	var angle := distance / planet.RADIUS
	return (dir * cos(angle) + along * sin(angle)).normalized()


func _put(node: Node3D, at: Vector3, radius: float, turn: float) -> void:
	node.transform = Transform3D(planet.upright_basis(at, dir).rotated(at, turn), at * radius)
	add_child(node)


func _build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 404

	# Rocks round the shore, leaving a gap where the path arrives.
	for i in 16:
		var bearing := 0.75 + (TAU - 1.5) * (i + rng.randf_range(-0.3, 0.3)) / 15.0
		var at := spot(bearing, water_radius + rng.randf_range(0.25, 0.9))
		_put(Decor.rock(rng), at, planet.height(at), rng.randf() * TAU)

	# Reeds standing in the shallows on the far side.
	for bearing in [2.3, 2.75, 3.6, 4.2]:
		var at := spot(bearing + rng.randf_range(-0.1, 0.1), water_radius - 0.35)
		_put(Decor.reeds(rng), at, planet.height(at), rng.randf() * TAU)

	# Lily pads floating out in the middle.
	for i in 6:
		var at := spot(rng.randf_range(1.2, 5.1), rng.randf_range(1.2, water_radius - 1.4))
		_put(Decor.lily(rng), at, planet.WATER_LEVEL + 0.02, rng.randf() * TAU)

	# A little signpost with a fish on it beside the end of the path.
	var post_at := spot(0.55, water_radius + 1.5)
	var post := Node3D.new()
	Build.cylinder(post, 0.05, 0.06, 1.5, Mat.pair(Pal.DARK), Vector3(0.0, 0.75, 0.0), Vector3.ZERO, 8)
	Build.box(post, Vector3(0.9, 0.5, 0.07), Mat.pair(Pal.CREAM), Vector3(0.0, 1.4, 0.0))
	Build.box(post, Vector3(1.0, 0.6, 0.05), Mat.pair(Pal.DARK), Vector3(0.0, 1.4, 0.02))
	var picture := Decor.fish()
	picture.scale = Vector3.ONE * 1.7
	picture.position = Vector3(0.0, 1.4, -0.09)
	picture.rotation_degrees = Vector3(0.0, 90.0, 0.0)
	post.add_child(picture)
	post.transform = Transform3D(planet.upright_basis(post_at, planet.plaza_dir), post_at * planet.height(post_at))
	add_child(post)

	# A bench for watching the water.
	var bench_at := spot(-0.75, water_radius + 2.3)
	var bench := Decor.bench()
	bench.transform = Transform3D(planet.upright_basis(bench_at, dir), bench_at * planet.height(bench_at))
	add_child(bench)

