extends Node3D
## A cat that goes its round over the square with something in its mouth: "basket" carries wares from shop to shop,
## "water" goes round the flower beds with a watering can and fills it at the fountain. It stops for her, talks to her
## and goes on; it can be walked through, so that it is never in the way.

const Props := preload("res://scripts/props.gd")
const WaterMarks := preload("res://scripts/water_marks.gd")

## [where it goes, what it looks at there, what it does there: "" goes on, "leave" another basket, "water", "fill"]
const WAYS := {
	"basket": [
		[Vector2(-7.4, 1.0), Vector2(-14.0, 1.0), "leave"],
		[Vector2(-7.0, -2.6), Vector2.ZERO, ""],
		[Vector2(-6.2, -5.0), Vector2(-12.0, -10.0), "leave"],
		[Vector2(-3.4, -7.0), Vector2.ZERO, ""],
		[Vector2(0.0, -8.4), Vector2(0.0, -15.0), "leave"],
		[Vector2(3.6, -6.8), Vector2.ZERO, ""],
		[Vector2(6.0, -5.0), Vector2(12.0, -10.0), "leave"],
		[Vector2(7.0, -2.0), Vector2.ZERO, ""],
		[Vector2(7.6, 0.8), Vector2(15.0, 1.0), "leave"],
		[Vector2(5.6, -2.4), Vector2.ZERO, ""],
		[Vector2(2.6, -5.4), Vector2.ZERO, ""],
		[Vector2(-2.6, -5.4), Vector2.ZERO, ""],
		[Vector2(-5.6, -2.4), Vector2.ZERO, ""]],
	"water": [
		[Vector2(-2.6, -0.6), Vector2.ZERO, "fill"],
		[Vector2(-5.0, 1.8), Vector2.ZERO, ""],
		[Vector2(-7.7, 3.1), Vector2(-9.0, 3.6), "water"],
		[Vector2(-7.9, -0.9), Vector2(-9.4, -1.4), "water"],
		[Vector2(-4.4, -4.6), Vector2.ZERO, ""],
		[Vector2(-3.5, -7.3), Vector2(-3.9, -8.7), "water"],
		[Vector2(-1.0, -4.6), Vector2.ZERO, ""]]}
const LOADS := ["basket:apples", "basket:bread", "basket:berries", "basket"]
const PACE := 0.85
## The can as it hangs from the mouth, and as it pours: its spout ahead.
const CAN := 0.62

var world
var cat: Node3D
var what := "basket"

var _marks: Node3D
var _place: Vector3
var _next := 1
var _load := 0
var _rest := 1.5
var _doing := ""
var _pour := 0.0
var _drop := 0.0


func _ready() -> void:
	_place = cat.position.normalized()
	cat.busy = true
	cat.body.sitting = false
	if what == "water":
		_marks = WaterMarks.new()
		world.add_child.call_deferred(_marks)
	_take()


func _take() -> void:
	var thing := Props.make("watering_can" if what == "water" else LOADS[_load])
	var box := AABB()
	for shown: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		box = shown.get_aabb() if box.size == Vector3.ZERO else box.merge(shown.get_aabb())
	# It holds it by the top of the handle.
	var big := CAN if what == "water" else 0.62
	var top := Vector3(0.0, box.end.y - 0.012, 0.06 if what == "water" else 0.0)
	var hold := Transform3D(Basis.IDENTITY, Vector3.ZERO)
	hold.basis = Basis.from_scale(Vector3.ONE * big)
	hold.origin = -(hold.basis * top)
	var hanging := Node3D.new()
	hanging.add_child(thing)
	thing.transform = hold
	cat.body.carry(hanging)


## The can tips over and back while it waters.
func _tip(delta: float) -> void:
	_pour = move_toward(_pour, 1.0 if _doing == "water" and _rest > 0.5 else 0.0, delta * 2.2)
	cat.body._in_mouth_how = Transform3D(Basis(Vector3.RIGHT, -0.62 * smoothstep(0.0, 1.0, _pour)), Vector3.ZERO)
	if _pour < 0.9 or _marks == null or not _marks.is_inside_tree() or cat.body._in_mouth == null:
		return
	_drop -= delta
	if _drop > 0.0:
		return
	_drop = 0.04
	var basis_now: Basis = cat.body._in_mouth.global_basis.orthonormalized()
	var from: Vector3 = cat.body._in_mouth.global_position + basis_now * Vector3(randf_range(-0.02, 0.02), -0.022, -0.24)
	for k in 3:
		_marks.drop(from, -cat.global_basis.z.normalized() * randf_range(0.45, 0.95) + cat.global_basis.x.normalized() * randf_range(-0.24, 0.24) + cat.global_basis.y.normalized() * randf_range(0.0, 0.35), randf_range(0.022, 0.036), 0.5)


func _physics_process(delta: float) -> void:
	if not cat.is_visible_in_tree():
		return
	if what == "water":
		_tip(delta)
	# While it talks to her, or is stroked, it is a cat like the others.
	if cat._doing != 0:
		cat.busy = false
		cat.body.pace = 0.0
		return
	var girl: Vector3 = world.player.global_position
	var away := girl.distance_to(cat.global_position)
	if away < 1.9 and _pour <= 0.0:
		# She may want to talk: it stands and looks at her.
		cat.busy = false
		cat.body.pace = 0.0
		cat.body.sitting = false
		return
	cat.busy = true
	var stop: Array = WAYS[what][_next]
	var goal: Vector3 = world.village(stop[0])
	if _rest > 0.0:
		_rest -= delta
		cat.body.pace = 0.0
		cat.body.sitting = false
		var here: Array = WAYS[what][posmod(_next - 1, WAYS[what].size())]
		if here[2] != "":
			_turn(world.village(here[1]), delta)
		if _rest <= 0.0:
			_leave()
		return
	var left: float = world.planet.arc(_place, goal)
	if left < 0.08:
		_doing = stop[2]
		_next = (_next + 1) % WAYS[what].size()
		_rest = {"": 0.0, "leave": 4.5, "water": 5.0, "fill": 2.5}[_doing]
		return
	var facing := _turn(goal, delta)
	var pace := PACE * clampf(facing, 0.0, 1.0)
	_place = _place.slerp(goal, minf(1.0, pace * delta / left)).normalized()
	cat.position = world.planet.ground_point(_place)
	cat.body.pace = pace


## What it has done at this stop before it goes on.
func _leave() -> void:
	if _doing == "leave":
		_load = (_load + 1) % LOADS.size()
		_take()
	_doing = ""


## Turns toward `to`; how well it looks there: 1 straight.
func _turn(to: Vector3, delta: float) -> float:
	var want: Basis = world.planet.upright_basis(_place, to)
	var now: Quaternion = cat.transform.basis.get_rotation_quaternion()
	var turned := now.slerp(want.get_rotation_quaternion(), minf(1.0, delta * 5.0))
	cat.transform.basis = Basis(turned).scaled(cat.transform.basis.get_scale())
	return maxf(0.0, (-cat.transform.basis.z.normalized()).dot(-want.z.normalized()) * 1.6 - 0.6)
