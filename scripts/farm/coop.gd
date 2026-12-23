extends "res://scripts/farm/still.gd"
## The hen house: on four legs, with a round little door, a ladder up to it, and along its front three nest boxes with
## straw in them. A hen sits in each, and under her there may be eggs (nest.gd). On its roof stands the goat kid, who
## walks along the ridge as if that were nothing. Its front is -Z.

const Building := preload("res://scripts/building.gd")
const Painted := preload("res://scripts/painted.gd")
const Pal := preload("res://scripts/pal.gd")
const Props := preload("res://scripts/props.gd")
const Wares := preload("res://scripts/wares.gd")
const Critter := preload("res://scripts/critter.gd")

const WIDE := 2.5
const DEEP := 1.35
const LOW := 0.55
const RIDGE := 2.02
## The middles of the three boxes along the front, their floor, and how far out they reach.
const BOXES := [0.02, 0.45, 0.88]
const BOX_FLOOR := 0.60
const BOX_OUT := 0.40
const HAY := [Color("eccb6b"), Color("bd9440")]

var world
var kid: Critter
var _kid_at := 0.0
var _kid_way := 1.0
var _kid_rests := 2.0


func _init() -> void:
	add_child(make())
	var ladder := Props.make("coop_ladder", {}, {"rests": false, "solid": false})
	ladder.position = Vector3(-0.78, 0.0, -DEEP * 0.5 - 0.92)
	ladder.rotation.y = PI
	add_child(ladder)


func _ready() -> void:
	kid = Critter.new()
	kid.species = "goat"
	kid.variant = 0
	add_child(kid)
	kid.position = Vector3(0.0, RIDGE, 0.0)


static func make() -> Node3D:
	var b := Building.new(31)
	b.room(WIDE, DEEP, LOW, 1.42)
	var blue := [Color("6f9fb5"), Color("456f8c")]
	var way := b.hole("front", -0.78, LOW + 0.04, 0.44, 0.58, 1.0)
	var pane := b.hole("right", 0.0, 0.95, 0.36, 0.34)
	var other := b.hole("left", 0.0, 0.95, 0.36, 0.34)
	b.gable_roof(RIDGE - 0.06, [Color("c4573f"), Color("8a3a35")], {"along": "x", "bell": 0.05, "sag": 0.03, "over": 0.2})
	b.walls("boards", blue)
	b.part("front")
	b.casing(b.on("front"), way, 0.08, 0.05, Building.CORNER, true)
	b.window(pane, [], Building.CORNER, {"down": 1, "across": 1})
	b.window(other, [], Building.CORNER, {"down": 1, "across": 1})
	# The legs, and the frame they carry.
	b.part("middle")
	for x: float in [-1.12, 1.12]:
		for z: float in [-0.55, 0.55]:
			b.post(Vector3(x, -0.06, z), LOW + 0.10, 0.13, Building.TIMBER, true)
	for z: float in [-0.62, 0.62]:
		b.beam(b.frame, Vector3(-1.28, LOW - 0.02, z), Vector3(1.28, LOW - 0.02, z), 0.14, 0.12, Building.TIMBER)
	# The boxes: a floor, a lip, four boards between, a slanting lid.
	b.part("front")
	var at := b.on("front")
	var wood := Building.TIMBER_PALE
	var mid := (float(BOXES[0]) + float(BOXES[2])) * 0.5
	b.out.add(Painted.block(Vector3(1.36, 0.05, BOX_OUT), 0.015), at * Transform3D(Basis.IDENTITY, Vector3(mid, BOX_FLOOR - 0.03, -BOX_OUT * 0.5)), wood, 0.6)
	b.out.add(Painted.block(Vector3(1.36, 0.10, 0.04), 0.012), at * Transform3D(Basis.IDENTITY, Vector3(mid, BOX_FLOOR + 0.02, -BOX_OUT)), Building.CORNER, 0.6)
	for i in 4:
		b.out.add(Painted.block(Vector3(0.035, 0.50, BOX_OUT - 0.02), 0.012), at * Transform3D(Basis.IDENTITY, Vector3(float(BOXES[0]) - 0.215 + 0.43 * i, BOX_FLOOR + 0.22, -BOX_OUT * 0.5)), wood, 0.6)
	b.out.add(Painted.block(Vector3(1.46, 0.045, BOX_OUT + 0.14), 0.015), at * Transform3D(Basis(Vector3.RIGHT, -0.22), Vector3(mid, BOX_FLOOR + 0.50, -BOX_OUT * 0.5 - 0.03)), [Color("c4573f"), Color("8a3a35")], 0.6)
	for x: float in BOXES:
		Wares.hay(b.out, at * Transform3D(Basis.IDENTITY, Vector3(x, BOX_FLOOR, -BOX_OUT * 0.5)), Vector2(0.17, 0.15), 0.09, HAY, b.rng)
	b.solid(b.frame, Vector3(WIDE, 1.5, DEEP), Vector3(0.0, 0.85, 0.0), "wall")
	b.solid(at, Vector3(1.4, 0.5, BOX_OUT), Vector3(mid, BOX_FLOOR + 0.2, -BOX_OUT * 0.5), "thing")
	return b.finish()


## The middle of box `i`, on its straw.
static func box(i: int) -> Vector3:
	return Vector3(BOXES[i], BOX_FLOOR + 0.05, -DEEP * 0.5 - BOX_OUT * 0.5)


## The kid: to and fro along the ridge, with a hop now and then, and a look at who is coming.
func _process(delta: float) -> void:
	if kid == null or world == null or world.player == null:
		return
	var girl: Vector3 = world.player.global_position
	var away := girl.distance_to(global_position)
	if away > 40.0:
		return
	kid.watching = away < 7.0 and _kid_rests > 0.0
	kid.watch_point = girl + global_basis.y * 0.8
	if _kid_rests > 0.0:
		_kid_rests -= delta
		kid.pace = move_toward(kid.pace, 0.0, delta * 2.0)
		if _kid_rests <= 0.0:
			_kid_way = -signf(_kid_at) if absf(_kid_at) > 0.3 else _kid_way
		return
	var heading := -PI * 0.5 * _kid_way
	var off := wrapf(heading - kid.rotation.y, -PI, PI)
	kid.rotation.y += clampf(off, -delta * 3.5, delta * 3.5)
	kid.turning = clampf(off, -1.0, 1.0)
	if absf(off) > 0.25:
		kid.pace = 0.1
		return
	kid.pace = move_toward(kid.pace, 0.45, delta)
	_kid_at += _kid_way * kid.pace * delta
	kid.position.x = _kid_at
	if absf(_kid_at) > 0.95:
		_kid_at = 0.95 * signf(_kid_at)
		_kid_rests = randf_range(3.0, 9.0)
		kid.turning = 0.0
		if randf() < 0.5:
			kid.own.begin("spring")
			if away < 14.0:
				Sfx.play("bleat", -14.0, 1.4)
