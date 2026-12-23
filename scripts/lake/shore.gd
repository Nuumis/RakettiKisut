extends Node3D
## The way round the lake: stones to hop on over the river's mouth, benches, a bird house, a telescope, nets that dry, a hammock, an old punt
## in the reeds with a frog, a swan's nest; and out on the water the bathing raft with its trampoline. Something every ten metres.
## Places as in lake_side.gd (`side`): degrees round the lake and metres from its middle.

const Props := preload("res://scripts/props.gd")
const Clay := preload("res://scripts/clay.gd")
const Nature := preload("res://scripts/nature.gd")
const WaterMarks := preload("res://scripts/water_marks.gd")

## The bathing raft, metres east and south of the middle of the lake.
const HOP := Vector2(-8.1, -2.7)

var world
var side: Node3D
var marks: WaterMarks
var hop: Node3D       # the raft (props/afloat.gd)
var steps: Array = []

var _falling := 0.0


func build(plants: Node3D, rng: RandomNumberGenerator) -> void:
	_steps()
	_hop_raft()
	var set_out := Props.start(world)
	# [what, degrees, metres, where it looks: true to the lake, how]
	for it: Array in [["birdhouse:post", 281.0, 15.4, true, {}], ["bench:cat", 288.0, 14.7, true, {}], ["telescope", 333.0, 14.3, true, {}], ["net_rack", 31.0, 15.0, true, {"turn": 90.0}], ["fish_trap", 34.5, 13.9, false, {}],
			["hammock", 45.0, 15.8, false, {}], ["bench", 170.0, 14.6, true, {}], ["lantern", 167.0, 14.9, true, {}], ["bird_bath", 179.0, 16.2, true, {}]]:
		var toward: Vector3 = side.shore(it[1], 2.0) if it[3] else side.shore(it[1] + 40.0, it[2])
		set_out.put(it[0], side.shore(it[1], it[2]), toward, it[4])
	set_out.put("lake_nest", side.shore(161.5, 12.9), side.shore(161.5, 2.0), {"solid": false})
	set_out.finish()
	_punt()
	# The reeds: thick round the punt, some at the river's mouth.
	for k in 34:
		var a := 144.5 + 22.0 * rng.randf()
		var r := rng.randf_range(11.0, 12.5)
		if absf(a - 154.0) > 4.5 or r < 11.2:
			Nature.put(plants, ["reeds", "bulrush", "reeds", "iris"][k % 4], side.shore(a, r), rng, {})
	for k in 14:
		var a := 279.0 + 13.0 * rng.randf()
		Nature.put(plants, ["bulrush", "reeds", "iris"][k % 3], side.shore(a, rng.randf_range(11.3, 12.4)), rng, {})
	for it: Array in [["boulder_flat", 337.0, 13.5, 0.6], ["stone", 28.0, 13.2, 1.1], ["fern", 48.5, 16.8, 1.0], ["meadowsweet", 173.5, 15.4, 1.0], ["iris", 175.0, 12.2, 1.1], ["birch", 175.5, 17.4, 0.95], ["pine", 42.0, 17.0, 1.0], ["pine", 48.0, 14.5, 0.9]]:
		if Nature.KINDS.has(it[0]):
			Nature.put(plants, it[0], side.shore(it[1], it[2]), rng, {"size": it[3]})
	# Who lives here.
	world.herds.append(["swan", 3, [0, 0, 1], side.shore(172.0, 8.6), 3.2])
	world.herds.append(["otter", 2, [0, 0], side.shore(290.0, 10.8), 2.4])
	world.herds.append(["heron", 1, [0], side.shore(149.0, 12.7), 1.2])
	world.herds.append(["dragonfly", 4, [0, 1], side.shore(156.0, 11.8), 2.8])
	world.herds.append(["frog", 2, [0, 1], side.shore(166.0, 13.0), 1.6])


## Over the mouth of the river, from stone to stone.
func _steps() -> void:
	var level: float = world.planet.water_level
	for k in 3:
		var place := Vector2(-5.05 + 1.12 * k, -14.9 + 0.35 * (k % 2))
		var stone := Props.make("lake_step")
		var dir: Vector3 = side.at(place)
		stone.transform = Transform3D(world.planet.upright_basis(dir, side.at(Vector2.ZERO)) * Basis(Vector3.UP, k * 1.7), dir * level)
		stone.scale = Vector3.ONE * [1.0, 0.92, 1.05, 0.95][k]
		add_child(stone)
		world.horizon.watch(stone, dir, 0.6, 0.3)
		steps.append(stone)


func _punt() -> void:
	var level: float = world.planet.water_level
	var punt := Props.make("lake_punt")
	var dir: Vector3 = side.shore(154.0, 11.9)
	punt.transform = Transform3D(world.planet.upright_basis(dir, side.shore(166.0, 9.0)) * Basis.from_euler(Vector3(-0.07, 0.0, 0.06)), dir * (level - 0.02))
	add_child(punt)
	world.horizon.watch(punt, dir, 1.4, 0.7)


func _hop_raft() -> void:
	hop = Props.afloat(world, "lake_hop_raft", side.at(HOP), side.at(Vector2.ZERO))
	var thing: Node3D = hop.thing
	var ring := StaticBody3D.new()
	ring.collision_layer = 4
	thing.add_child(ring)
	for k in 12:
		var a := (k + 0.5) / 12.0 * TAU
		var solid := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.68, 0.62, 0.40)
		solid.shape = box
		solid.transform = Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * 1.18, 0.06, cos(a) * 1.18))
		ring.add_child(solid)
	var mat := StaticBody3D.new()
	mat.collision_layer = 4
	mat.add_to_group("trampoline")
	mat.set_meta("bounce", 0.95)
	thing.add_child(mat)
	var round_ := CollisionShape3D.new()
	var disc := CylinderShape3D.new()
	disc.radius = 1.0
	disc.height = 0.60
	round_.shape = disc
	round_.position = Vector3(0.0, -0.01, 0.0)
	mat.add_child(round_)


## The raft dips and rings go out when she lands on it.
func _physics_process(_delta: float) -> void:
	var who: CharacterBody3D = world.player
	if who == null or who.riding or who.global_position.distance_squared_to(hop.thing.global_position) > 36.0:
		return
	var up := who.global_position.normalized()
	var rising := who.velocity.dot(up)
	if _falling < -2.0 and rising > 1.0:
		var at: Vector3 = hop.thing.to_local(who.global_position)
		if Vector2(at.x, at.z).length() < 1.1:
			hop.dip(hop.thing.global_basis * Vector3(at.x, 0.0, at.z), minf(-_falling * 0.14, 1.2))
			marks.ring(up * float(world.planet.water_level), 2.4, 1.6)
	_falling = rising
