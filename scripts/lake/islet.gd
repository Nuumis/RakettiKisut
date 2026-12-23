extends Node3D
## The islet of the lake: a little lighthouse with a lamp that turns and a bell to ring, two pines, a ringed seal
## that suns itself on a flat rock, and behind the lighthouse, where one sees it only from the water, a cave with a light in it.
##
## The bell: □ "Soita kelloa". The gulls fly up, the seal answers, and the kitten Tyrsky comes with the rowing boat.
## DIG is a spot that stays open, for a treasure (metres east and south of the middle of the islet).

const Pal := preload("res://scripts/pal.gd")
const Props := preload("res://scripts/props.gd")
const Nature := preload("res://scripts/nature.gd")
const Clay := preload("res://scripts/clay.gd")
const Seal := preload("res://scripts/lake/seal.gd")

const DIG := Vector2(-0.7, -1.7)
const TOWER := Vector2(0.55, 0.45)

var world
var marks: Node3D
var boat: Node3D
var side: Node3D  # lake_side.gd
var gulls: Node3D
var seal: Node3D

var _bell: Node3D
var _swing := 0.0
var _swinging := 0.0
var _rung := 99.0


func at(x: float, y: float) -> Vector3:
	return world.around(world.ISLET_AT, Vector2(x, y))


func build(plants: Node3D, rng: RandomNumberGenerator) -> void:
	add_to_group("interactable")
	var set_out := Props.start(world)
	var house := set_out.put("lake_lighthouse", at(TOWER.x, TOWER.y), at(-4.0, -3.4))
	var frame := house.global_transform
	var lamp := Props.make("lighthouse_lamp")
	add_child(lamp)
	lamp.global_transform = frame * Transform3D(Basis(Vector3.UP, 0.4), Clay.mark("prop_lake_lighthouse", "lamp"))
	_bell = Props.make("lake_bell")
	add_child(_bell)
	_bell.global_transform = frame * Transform3D(Basis(), Clay.mark("prop_lake_lighthouse", "bell"))
	world.horizon.watch(lamp, at(TOWER.x, TOWER.y), 0.6, 4.0)
	# The rocks at the water's edge, and the cave.
	set_out.put("lake_cave", at(-0.35, 2.25), at(-2.4, 6.0))
	var glow := Props.make("lantern", {}, {"lit": true})
	add_child(glow)
	glow.global_transform = Transform3D(planet_basis(at(-0.35, 2.25), at(-2.4, 6.0)), world.planet.ground_point(at(-0.35, 2.25))) * Transform3D(Basis(), Clay.mark("prop_lake_cave", "lantern"))
	set_out.put("cushion:cat", at(-0.42, 2.38), at(-2.4, 6.0), {"solid": false})
	set_out.put("lake_seal_rock", at(-2.55, 0.35), at(-7.0, -1.0))
	set_out.put("life_ring:post", at(-1.9, -1.75), at(-5.0, -5.0), {"size": 0.8})
	set_out.finish()
	for spot: Array in [["boulder_split", 2.75, -1.7, 0.42], ["stone", 3.05, -1.2, 0.9], ["stone", 2.5, 1.9, 1.1], ["stone", -1.9, 1.75, 0.8], ["stone", 0.6, 3.0, 0.7], ["stone", 0.9, -2.75, 0.6]]:
		Nature.put(plants, spot[0], at(spot[1], spot[2]), rng, {"size": spot[3]})
	Nature.put(plants, "pine", at(2.05, -0.55), rng, {"size": 0.56, "shape": "pine_crooked"})
	Nature.put(plants, "pine", at(1.95, 1.25), rng, {"size": 0.40, "shape": "pine"})
	for k in 26:
		var a := rng.randf() * TAU
		var r := rng.randf_range(1.2, 3.0)
		var spot := Vector2(cos(a), sin(a)) * r
		if spot.distance_to(TOWER) < 1.15 or spot.distance_to(DIG) < 0.85 or spot.distance_to(Vector2(-0.35, 2.25)) < 1.1 or spot.distance_to(Vector2(-2.55, 0.35)) < 0.8:
			continue
		Nature.put(plants, ["heather", "grass_tall", "lingonberry", "grass", "harebell"][k % 5], at(spot.x, spot.y), rng)
	side.later(_lay_seal)


func _lay_seal() -> void:
	seal = Seal.new()
	seal.world = world
	seal.marks = marks
	add_child(seal)
	seal.lie(at(-2.55, 0.35), at(-6.0, 0.6), Clay.mark("prop_lake_seal_rock", "top"))


func planet_basis(dir: Vector3, toward: Vector3) -> Basis:
	return world.planet.upright_basis(dir, toward)


# ---- the bell

func reach_distance(from: Vector3) -> float:
	var knot := _bell.global_position - _bell.global_position.normalized() * 0.65
	return from.distance_to(knot) if _rung > 1.4 else INF


func prompt() -> String:
	return "[E]  Soita kelloa"


func interact(_who: Node) -> void:
	_rung = 0.0
	_swinging = 7.5
	Sfx.play("bell", -7.0, 1.42)
	marks.ring(at(-4.2, -1.2) * float(world.planet.water_level), 1.6, 2.4)
	if gulls != null:
		gulls.scare()
	if boat != null:
		boat.come_to(at(-2.9, -3.0))
	get_tree().create_timer(1.1).timeout.connect(func() -> void:
		if seal != null:
			seal.answer())


func _process(delta: float) -> void:
	if _bell == null or not _bell.is_visible_in_tree():
		return
	_rung += delta
	if absf(_swing) + absf(_swinging) < 0.002:
		return
	var was := _swing
	_swinging += (-_swing * 34.0 - _swinging * 0.75) * delta
	_swing += _swinging * delta
	_bell.rotate_object_local(Vector3.FORWARD, _swing - was)
	if signf(was) != signf(_swing) and absf(_swinging) > 1.6 and _rung > 0.3:
		Sfx.play("bell", -13.0 - _rung * 2.2, 1.42 if _swinging > 0.0 else 1.38)
