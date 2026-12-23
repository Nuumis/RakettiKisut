extends Node3D
## Her house, seen from outside. There is one on every planet, and they are all the same house: whichever door she
## goes in by, she comes into the same room (home.gd). Cream boards, a red roof of shingles with the two ears of a
## cat, so that it can be told from afar, a round tower with a flag, a porch, a bay window with a cat in it, a chimney
## that smokes, and a garden with a white fence and an arch of roses over the way in.
##
## It stands on this node's position with its front toward -Z, and needs flat ground about SIZE metres round it.
## world.gd puts it up and sets `space`. It is made of the building kit (building.gd). The house is built once and
## then copied for every planet; the garden is made for each size of planet, because its ground is round.

const Pal := preload("res://scripts/pal.gd")
const Building := preload("res://scripts/building.gd")
const Painted := preload("res://scripts/painted.gd")
const Props := preload("res://scripts/props.gd")
const Cloth := preload("res://scripts/cloth.gd")

## How far round its middle the house and its garden reach, in metres.
const SIZE := 6.5
## Height of the floor above the ground, and of the walls.
const FLOOR := 0.35
const WALLS := 2.6
const WIDE := 6.0
const DEEP := 5.0
## Where the tower stands, and how wide it is.
const TOWER_AT := Vector3(3.1, 0.0, -1.5)
const TOWER_RADIUS := 1.3
const TOWER_TOP := 5.15
## The way in is this wide on each side of the middle, and the fence stands this far in front.
const GATE := 1.05
const FENCE := -5.0

const BOARDS := [Color("fbeecb"), Color("dcc394")]
const ROOF := [Color("d64a41"), Color("a02f38")]
const WHITE := [Color("fffaea"), Color("ddd2b2")]

static var _built: Node3D
static var _gardens := {}


## The ready-made house and gardens are not in the world, so nobody else lets go of them when the game closes (game.gd).
static func forget() -> void:
	for it: Variant in [_built] + _gardens.values():
		if is_instance_valid(it):
			it.free()
	_built = null
	_gardens.clear()


## Set by world.gd.
var space
## How round the ground under it is, in metres. The planet sets it.
var planet_radius := 40.0


func _ready() -> void:
	if not is_instance_valid(_built):
		_built = _build_house()
	add_child(_built.duplicate())
	if not _gardens.has(planet_radius) or not is_instance_valid(_gardens[planet_radius]):
		_gardens[planet_radius] = _build_garden(planet_radius)
	add_child(_gardens[planet_radius].duplicate())
	for it: Array in [
			["mailbox", Vector2(-1.75, -5.55), 0.0], ["watering_can", Vector2(-3.55, -4.15), 40.0], ["wheelbarrow", Vector2(-4.0, 1.6), 200.0],
			["bench", Vector2(-3.75, -0.9), 90.0], ["flower_pot:2", Vector2(1.72, -4.15), 0.0], ["flower_pot:1", Vector2(-1.72, -4.15), 0.0]]:
		var thing: Node3D = Props.make(it[0])
		thing.position = _on_ground(it[1])
		thing.rotation_degrees.y = it[2]
		add_child(thing)
	var door := Door.new()
	door.house = self
	door.position = Vector3(0.0, FLOOR, -DEEP * 0.5 - 0.8)
	add_child(door)
	add_to_group("keep_clear")  # no rocket in the garden, please
	set_meta("radius", SIZE)


## The spot in front of the garden gate where she comes out.
func way_out() -> Vector3:
	return (transform * Vector3(0.0, 0.0, -5.6)).normalized()


## A place to look at from there: straight on, away from the house.
func view_out() -> Vector3:
	return (transform * Vector3(0.0, 0.0, -12.0)).normalized()


func _on_ground(at: Vector2) -> Vector3:
	return Vector3(at.x, Building.ground(at.x, at.y, planet_radius), at.y)


# ------------------------------------------------------------ the house

static func _build_house() -> Node3D:
	var b := Building.new(23)
	b.crook = Vector4(0.006, 0.0, 0.0, 0.0)
	b.room(WIDE, DEEP, FLOOR, WALLS)
	var way := b.hole("front", 0.0, FLOOR, 1.02, 1.8, 1.0)
	var attic := b.hole("front", 0.0, 4.12, 0.86, 0.86, 1.0, 1.0)
	var west := b.hole("right" if b.on("right").origin.x < 0.0 else "left", 0.75, 1.05, 0.9, 0.92)
	var west2 := b.hole(west["side"], -1.1, 1.05, 0.9, 0.92)
	var east := b.hole("left" if west["side"] == "right" else "right", 0.0, 1.05, 0.9, 0.92)
	# (Along a wall is measured to its own right: the tower must not stand before this one.)
	var behind := b.on(east["side"], 1.0).origin.z > 0.0
	east["x"] = 1.35 if behind else -1.35
	var back := b.hole("back", -1.45, 1.05, 0.9, 0.92)
	var back2 := b.hole("back", 1.45, 1.05, 0.9, 0.92)
	var back_up := b.hole("back", 0.0, 3.75, 0.7, 0.86, 1.0)
	b.gable_roof(6.05, ROOF, {"bell": 0.24, "sag": 0.16, "curl": 0.2, "over": 0.55, "ends": 0.5, "each": 0.4, "ears": "", "lace": true, "verge": WHITE})
	b.foot()
	b.walls("clap", BOARDS, WHITE)
	b.door(way, Pal.LEAF, WHITE, {"cut": "paw", "frame": 0.15})
	b.window(attic, [], WHITE, {"frame": 0.13, "curtains": Pal.ROSE, "flowers": [0, 1, 0]})
	b.window(west, Pal.LEAF, WHITE, {"flowers": [0, 1, 2], "curtains": Pal.WHITE})
	b.window(west2, Pal.LEAF, WHITE, {"flowers": [2, 1, 3], "curtains": Pal.WHITE, "cat": 0.1})
	b.window(east, Pal.LEAF, WHITE, {"flowers": [0, 3, 1], "curtains": Pal.WHITE})
	b.window(back, Pal.LEAF, WHITE, {"curtains": Pal.WHITE})
	b.window(back2, Pal.LEAF, WHITE, {"curtains": Pal.WHITE, "flowers": [3, 1, 2]})
	b.window(back_up, Pal.LEAF, WHITE)
	# Whichever way the front counts, the bay stands on the other side of the door than the tower.
	var s := 1.0 if b.on("front", 1.0).origin.x < 0.0 else -1.0
	b.bay("front", 2.2 * s, 0.95, 1.3, 0.96, 0.42, BOARDS, ROOF, {"cat": 0.1, "curtains": Pal.ROSE, "trim": WHITE})
	b.porch("front", 0.0, 2.9, 1.5, 3.75, ROOF, {"wood": Building.TIMBER_PALE, "post_colors": WHITE, "post": 1.95, "verge": WHITE, "ears": "", "lace": true, "gable": BOARDS, "cut": "heart"})
	b.part("front")
	for k: float in [-1.0, 1.0]:
		b.lamp(b.on("front", 0.95 * k, 1.95), 0.22, 0.8)
	b.creeper(b.on("front"), [Vector2(1.36 * s, 0.35), Vector2(1.3 * s, 1.1), Vector2(1.4 * s, 1.8), Vector2(1.7 * s, 2.35), Vector2(2.4 * s, 2.5)], 0.13, 17, 2)
	_ears(b)
	b.dormer(west["side"], 0.0, 3.05, -0.95, 1.2, 0.72, BOARDS, ROOF, {"arch": 1.0, "trim": WHITE})
	b.dormer(east["side"], 0.7 if behind else -0.7, 3.05, -0.95, 1.2, 0.72, BOARDS, ROOF, {"arch": 1.0, "trim": WHITE})
	b.chimney(Vector3(-1.35, 3.6, 1.3), 2.75, 0.74)
	b.part("back")
	b.firewood(b.on("back", 0.0, 0.0, 0.36), 1.5, 0.95)
	_tower(b)
	for side: String in ["front", "back", "left", "right"]:
		b.solid(b.on(side), Vector3(b.half(side) * 2.0, 3.2, 0.3), Vector3(0.0, 1.0, 0.15))
	b.solid(b.frame, Vector3(WIDE, 2.4, DEEP), Vector3(0.0, 1.4, 0.0))
	return b.finish()


## The ears of the house: big ones, one on each slope of the roof, near its front.
static func _ears(b: Building) -> void:
	b.part("roof")
	for k in 2:
		var it: Callable = b.slopes[k]
		var u := 0.955 if k == 0 else 0.045
		var a: Vector3 = it.call(u, 0.1)
		var c: Vector3 = it.call(u, 0.44)
		var x := (c - a).normalized() if k == 1 else (a - c).normalized()
		var y := Vector3(0.0, 0.0, 1.0).cross(x)
		b.ear(b.roof_at * Transform3D(Basis(x, y, Vector3(0.0, 0.0, 1.0)), (a + c) * 0.5 - y * 0.1), 2.7, ROOF, 0.2 if k == 0 else -0.2, Pal.PINK)


## The round tower at the corner, its hat, and the flag on it.
static func _tower(b: Building) -> void:
	b.beside(func() -> void:
		b.room(TOWER_RADIUS * 2.0, TOWER_RADIUS * 2.0, FLOOR, TOWER_TOP, Transform3D(Basis.IDENTITY, TOWER_AT))
		b.round_wall(TOWER_RADIUS, Building.PLASTER_ROSE)
		b.part("middle")
		# A belt of boards where the floor of the upper room is.
		b.out.add(Painted.lathe([Vector2(1.3, -0.09), Vector2(1.39, -0.07), Vector2(1.41, 0.05), Vector2(1.31, 0.09)], 26), b.frame * Transform3D(Basis.IDENTITY, Vector3(0.0, 2.75, 0.0)), WHITE)
		b.round_window(0.0, 1.08, 0.66, 0.98, TOWER_RADIUS, 1.0, 0.0, {"trim": WHITE, "curtains": Pal.WHITE, "flowers": [1, 0, 1]})
		b.round_window(84.0, 1.08, 0.66, 0.98, TOWER_RADIUS, 1.0, 0.0, {"trim": WHITE, "curtains": Pal.WHITE, "flowers": [1, 0, 1]})
		b.round_window(-14.0, 3.35, 0.7, 1.05, TOWER_RADIUS * 0.985, 1.0, 0.0, {"trim": WHITE, "cat": -0.04, "flowers": [2, 1, 2]})
		b.round_window(62.0, 3.35, 0.7, 1.05, TOWER_RADIUS * 0.985, 1.0, 0.0, {"trim": WHITE, "curtains": Pal.ROSE, "flowers": [2, 1, 2]})
		b.round_window(140.0, 3.4, 0.62, 0.62, TOWER_RADIUS * 0.985, 1.0, 1.0, {"trim": WHITE})
		b.part("roof")
		var hat: Callable = b.round_roof(b.frame, 1.98, TOWER_TOP - 0.42, 8.05, ROOF, Vector2(0.16, 0.05), {"each": 0.36})
		var tip: Vector3 = b.frame * (hat.call(0.0, 0.0) as Vector3)
		b.solid_post(b.frame * Transform3D(Basis.IDENTITY, Vector3(0.0, TOWER_TOP - 0.2, 0.0)), 1.4, 1.1)
		b.out.put(Painted.lathe([Vector2(0.0, -0.1), Vector2(0.14, -0.08), Vector2(0.11, 0.06), Vector2(0.0, 0.1)], 9), tip, WHITE)
		b.out.put(Painted.drum(0.035, 0.028, 1.35, 6), tip, WHITE)
		b.out.put(Painted.ball(0.08, 8, 6), tip + Vector3(0.0, 1.4, 0.0), Building.GILT)
		var flag: MeshInstance3D = Cloth.flag("cat", [Pal.YELLOW, Pal.WHITE, Pal.RED])
		flag.position = tip + Vector3(0.0, 1.3, 0.0)
		b.extra(flag))


# ------------------------------------------------------------ the garden

static func _build_garden(radius: float) -> Node3D:
	var b := Building.new(31)
	b.part("middle")
	var ground := func(x: float, z: float) -> Vector3: return Vector3(x, Building.ground(x, z, radius), z)
	# The white fence, on the round ground.
	var picket := Painted.plate([Vector2(-0.055, -0.12), Vector2(0.055, -0.12), Vector2(0.05, 0.6), Vector2(0.0, 0.7), Vector2(-0.05, 0.6)], 0.032, 0.01)
	for line: Array in [
			[Vector2(-GATE, FENCE), Vector2(-4.2, FENCE)], [Vector2(-4.2, FENCE), Vector2(-4.75, FENCE + 0.55)], [Vector2(-4.75, FENCE + 0.55), Vector2(-4.75, 2.6)],
			[Vector2(GATE, FENCE), Vector2(4.6, FENCE)], [Vector2(4.6, FENCE), Vector2(5.15, FENCE + 0.55)], [Vector2(5.15, FENCE + 0.55), Vector2(5.15, 2.6)]]:
		var from: Vector2 = line[0]
		var to: Vector2 = line[1]
		var way := (to - from).normalized()
		var long := from.distance_to(to)
		var turn := Basis(Vector3.UP, -way.angle())
		var count := maxi(1, roundi(long / 0.17))
		for i in count:
			var p := from.lerp(to, (i + 0.5) / count)
			b.out.add(picket, Transform3D(turn * Basis(Vector3.BACK, b.near(0.0, 0.03)) * Basis.from_scale(Vector3(1.0, b.near(1.0, 0.035), 1.0)), ground.call(p.x, p.y)), WHITE, 0.6)
		var inside := way.orthogonal() * 0.03
		for high: float in [0.17, 0.45]:
			var rail := []
			for i in 5:
				var p := from.lerp(to, i / 4.0) + inside
				rail.append((ground.call(p.x, p.y) as Vector3) + Vector3(0.0, high, 0.0))
			b.out.add(Painted.bar(rail, 0.07, 0.03, Vector3.UP, 0.01), Transform3D.IDENTITY, WHITE, 0.5)
		for p: Vector2 in [from, to]:
			b.out.put(Painted.block(Vector3(0.11, 1.0, 0.11), 0.02), (ground.call(p.x, p.y) as Vector3) + Vector3(0.0, 0.3, 0.0), WHITE)
			b.out.put(Painted.ball(0.085, 8, 5), (ground.call(p.x, p.y) as Vector3) + Vector3(0.0, 0.87, 0.0), WHITE)
		var middle := (from + to) * 0.5
		b.solid(Transform3D(turn, ground.call(middle.x, middle.y)), Vector3(long, 0.95, 0.12), Vector3(0.0, 0.25, 0.0), "thing")
	# Flowers inside along the front fence, and at the foot of the house and the tower.
	for bed: Array in [
			[Vector2(-2.6, FENCE + 0.45), 2.6, 0.0, [0, 1, 3], 0.52], [Vector2(3.0, FENCE + 0.45), 2.7, 0.0, [2, 1, 4], 0.52],
			[Vector2(-2.55, -3.35), 0.95, 0.0, [1, 0, 1], 0.36], [Vector2(3.1, -3.3), 1.5, 0.0, [4, 1, 2], 0.4],
			[Vector2(-3.42, 0.7), 1.4, 90.0, [3, 0, 1], 0.28], [Vector2(3.45, 1.4), 1.6, -90.0, [2, 3, 1], 0.28]]:
		var p: Vector2 = bed[0]
		var at := Transform3D(Basis(Vector3.UP, deg_to_rad(bed[2])), (ground.call(p.x, p.y) as Vector3) + Vector3(0.0, 0.03, 0.0))
		b.out.add(Painted.ball(0.5, 12, 5), Building.sized(at, Vector3(float(bed[1]) * 1.12, 0.16, 0.62)), Building.EARTH)
		b.greens(at, bed[1], 0.42, bed[3], bed[4])
	# Flat stones from the way in to the steps.
	for i in 4:
		var p := Vector2(0.14 * (1.0 if i % 2 == 0 else -1.0), FENCE + 0.1 - i * 0.62 + 0.0) if i > 1 else Vector2(0.14 * (1.0 if i % 2 == 0 else -1.0), FENCE + 0.05 + i * 0.5)
		b.out.add(Building.flagstone_shape(i % 5), Building.sized(Transform3D(Basis(Vector3.UP, b.near(0.0, 0.2)), (ground.call(p.x, p.y) as Vector3) + Vector3(0.0, 0.025, 0.0)), Vector3(0.95, 0.12, 0.5)), Building.STONE_WARM)
	_arch(b, ground)
	var garden := b.finish()
	# From the other side of the village it is behind the round of the planet, or a few dots.
	for shown in garden.get_children():
		if shown is GeometryInstance3D and (shown as GeometryInstance3D).visibility_range_end <= 0.0:
			(shown as GeometryInstance3D).visibility_range_end = 44.0
	return garden


## The arch of roses over the way into the garden.
static func _arch(b: Building, ground: Callable) -> void:
	var foot: Vector3 = ground.call(GATE, FENCE)
	for z: float in [-0.2, 0.2]:
		var bow := []
		for i in 15:
			var a := PI * i / 14.0
			var x := -cos(a) * GATE
			bow.append(Vector3(x, foot.y + 1.75 + sin(a) * 0.75, FENCE + z))
		bow.push_front(Vector3(-GATE, foot.y - 0.1, FENCE + z))
		bow.append(Vector3(GATE, foot.y - 0.1, FENCE + z))
		b.out.add(Painted.bar(bow, 0.05, 0.05, Vector3.BACK, 0.012), Transform3D.IDENTITY, WHITE, 0.4)
	for i in 21:
		# The rungs, and leaves and roses all over them.
		var t := i / 20.0
		var p := _on_arch(t, foot.y)
		b.out.put(Painted.block(Vector3(0.035, 0.035, 0.44), 0.008), Vector3(p.x, p.y, FENCE), WHITE)
	for i in 330:
		var t := b.rng.randf()
		# Thicker at the feet and at the crown.
		if b.rng.randf() > 0.45 + 0.55 * absf(cos(t * TAU)):
			continue
		var p := _on_arch(t, foot.y)
		var out_way := Vector3(p.z, p.w, 0.0)
		var at := Transform3D(Basis.IDENTITY, Vector3(p.x, p.y, FENCE + b.near(0.0, 0.25)) + out_way * b.near(0.05, 0.05))
		at.basis = Basis.from_euler(Vector3(b.near(0.0, 1.0), b.near(0.0, PI), b.near(0.0, 1.0)))
		if i % 3 == 0:
			var up := (out_way + Vector3(0.0, 0.2, b.near(0.0, 1.3))).normalized()
			var side := up.cross(Vector3(0.3, 0.2, 0.9)).normalized()
			b.blossom(Transform3D(Basis(side, up, side.cross(up)), at.origin + up * 0.05), b.near(0.135, 0.025), Building.FLOWERS[0 if i % 2 != 0 else 2])
		else:
			b.out.add(Building.leaf_shape(), Building.sized(at, Vector3.ONE * b.near(0.23, 0.06)), b.pick([Pal.LEAF, Pal.GRASS, Pal.PINE]))
	for k: float in [-1.0, 1.0]:
		b.solid_post(Transform3D(Basis.IDENTITY, Vector3(GATE * k, foot.y, FENCE)), 0.16, 1.8, "thing")


## A place on the arch, `t` from 0 at one foot to 1 at the other: x, y, and which way is out there.
static func _on_arch(t: float, low: float) -> Vector4:
	var straight := 1.75
	var bow := 2.85
	var far := t * (straight * 2.0 + bow)
	if far < straight:
		return Vector4(-GATE, low + far, -1.0, 0.0)
	if far > straight + bow:
		return Vector4(GATE, low + straight * 2.0 + bow - far, 1.0, 0.0)
	var a := PI * (far - straight) / bow
	return Vector4(-cos(a) * GATE, low + straight + sin(a) * 0.75, -cos(a), sin(a))


## For studio.gd.
static func sample() -> Node3D:
	return load("res://scripts/house.gd").new()


## The front door: □ takes her in.
class Door extends Node3D:
	var house

	func _ready() -> void:
		add_to_group("interactable")

	func reach_distance(from: Vector3) -> float:
		return from.distance_to(global_position)

	func prompt() -> String:
		return "[E]  Mene kotiin"

	func interact(_who: Node) -> void:
		house.space.room.go(true)
