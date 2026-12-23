extends Node3D
## The shore of the fishing pond of the village: a jetty with somebody's fishing gear on it and a rowing boat tied to it,
## a bench, stones to step on over the brook, and by the campfire a chopping block. What grows there comes from village.gd.
## (Fishing itself works at any water: see fishing.gd.)
## `planet` and `world` must be set before this is added to the world.

const Pal := preload("res://scripts/pal.gd")
const Planet := preload("res://scripts/planet.gd")
const Props := preload("res://scripts/props.gd")
const Painted := preload("res://scripts/painted.gd")
const Building := preload("res://scripts/building.gd")

## How close to the water she has to be to cast.
const BANK_WIDTH := 1.9
## Where the jetty begins, seen from the middle of the pond (radians from the way to the square), and how far out it goes.
const JETTY := -0.95
const JETTY_OUT := 2.1
## The stones over the brook that comes in from the north: how far from the middle of the pond.
const STONES := 8.2

var planet: Planet
var world
## Direction of the middle of the pond.
var dir := Vector3.UP
## From the middle of the pond to where the water meets the bank.
var water_radius := 4.8
var jetty: Node3D

var _toward_plaza := Vector3.RIGHT
var _sideways := Vector3.BACK


func _ready() -> void:
	dir = planet.pond_dir
	water_radius = planet.shore_radius()
	_toward_plaza = (planet.plaza_dir - dir * planet.plaza_dir.dot(dir)).normalized()
	_sideways = dir.cross(_toward_plaza)
	_build()


## The direction of a spot `distance` metres from the middle of the pond.
## `bearing` 0 points toward the plaza and goes round from there (first to the south), in radians.
func spot(bearing: float, distance: float) -> Vector3:
	var along := _toward_plaza * cos(bearing) + _sideways * sin(bearing)
	var angle := distance / planet.ground_radius
	return (dir * cos(angle) + along * sin(angle)).normalized()


func _build() -> void:
	jetty = Props.jetty(world, spot(JETTY, water_radius + 1.5), spot(JETTY, water_radius - JETTY_OUT), 1.25, {"head": 1.15, "ladder": false})
	# Somebody has left the fishing gear here and gone to the café.
	for it: Array in [["bucket:water", 2.35, 0.42, 20.0], ["fish_trap", 1.5, -0.4, 80.0]]:
		var thing := Props.make(it[0])
		add_child(thing)
		thing.transform = jetty.spot(it[1], it[2], it[3])
	Props.afloat(world, "rowing_boat:oars", spot(JETTY - 0.62, water_radius - 1.55), spot(JETTY - 1.3, water_radius - 0.6), {"tie": jetty})
	var out := Props.start(world)
	out.put("bench", spot(0.62, water_radius + 1.7), dir)
	out.put("lantern", spot(0.95, water_radius + 1.6), dir)
	out.put("chopping_block", world.village(world.DAY_CAMPFIRE_AT + Vector2(-2.6, 1.0)), world.village(world.DAY_CAMPFIRE_AT))
	out.finish()
	_stones()


## Flat stones over the brook, so close together that she can run over them.
func _stones() -> void:
	var up_stream: Vector3 = world.village(Vector2(30.5, -1.5))
	var way := (up_stream - dir * up_stream.dot(dir)).normalized()
	var angle := STONES / planet.ground_radius
	var middle: Vector3 = (dir * cos(angle) + way * sin(angle)).normalized()
	var side := middle.cross(way).normalized()
	var paint := Painted.new()
	var body := StaticBody3D.new()
	var frame := Transform3D(planet.upright_basis(middle, (middle + side * 0.1).normalized()), middle * planet.water_level)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 7:
		var along := (i - 3) * 0.92
		var here := (middle + side * along / planet.ground_radius).normalized()
		if planet.water_depth(here) < -0.12:
			continue
		var at := frame.affine_inverse() * (here * planet.water_level) + Vector3(rng.randf_range(-0.14, 0.14), 0.13, 0.0)
		var wide := rng.randf_range(0.9, 1.02)
		paint.add(Building.flagstone_shape(i % 5), Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(wide, 0.8, wide * 0.94)), at), [Building.STONE, Building.STONE_WARM, Building.STONE_DARK][i % 3])
		var shape := CollisionShape3D.new()
		var post := CylinderShape3D.new()
		post.radius = wide * 0.5
		post.height = 0.8
		shape.shape = post
		shape.position = at - Vector3(0.0, 0.4, 0.0)
		body.add_child(shape)
	var stones := Node3D.new()
	stones.name = "SteppingStones"
	stones.add_child(paint.shown())
	stones.add_child(body)
	stones.transform = frame
	add_child(stones)
	world.horizon.watch(stones, middle, 3.5, 0.5, false)
	world.note_thing(middle, 1.0)
