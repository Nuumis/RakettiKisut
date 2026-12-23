extends Node3D
## A ringed seal (norppa) that suns itself on a rock: it breathes, dozes, turns its head to her when she comes, and waves
## a flipper when she says hello. Give it a fish and it claps, and slides into the water and comes up again with a ring of ripples.

const Props := preload("res://scripts/props.gd")
const Clay := preload("res://scripts/clay.gd")

var world
var marks: Node3D

var _body: Node3D
var _head: Node3D
var _fin: Node3D
var _dir := Vector3.UP
var _time := randf() * 9.0
var _wave := 0.0
var _turn := 0.0
var _lift := 0.0
var _awake := 0.0


func lie(dir: Vector3, toward: Vector3, on: Vector3) -> void:
	_dir = dir
	add_to_group("interactable")
	global_transform = Transform3D(world.planet.upright_basis(dir, toward), world.planet.ground_point(dir) + dir * on.y)
	_body = Props.make("lake_seal")
	add_child(_body)
	_head = Props.make("lake_seal_head")
	_head.position = Clay.mark("prop_lake_seal", "neck")
	_body.add_child(_head)
	_fin = Props.make("lake_seal_fin")
	_fin.position = Clay.mark("prop_lake_seal", "fin")
	_body.add_child(_fin)
	world.horizon.watch(self, dir, 0.8, 1.2, true)


func reach_distance(from: Vector3) -> float:
	return from.distance_to(global_position) - 0.3 if _wave <= 0.0 else INF


func prompt() -> String:
	return "[E]  Tervehdi norppaa"


func interact(_who: Node) -> void:
	_wave = 2.6
	Sfx.play("bark", -9.0, randf_range(0.62, 0.70))


## The bell has rung.
func answer() -> void:
	_wave = 2.0
	_awake = 6.0
	if world.player.global_position.distance_to(global_position) < 25.0:
		Sfx.play("bark", -14.0, 0.66)


func _process(delta: float) -> void:
	_time += delta
	_wave = maxf(_wave - delta, 0.0)
	_awake = maxf(_awake - delta, 0.0)
	var to: Vector3 = to_local(world.player.global_position)
	var near := to.length() < 5.5
	if near:
		_awake = maxf(_awake, 1.0)
	var k := 1.0 - exp(-3.2 * delta)
	var turn := clampf(atan2(-to.x, -to.z), -0.95, 0.95) if near else sin(_time * 0.21) * 0.5
	_turn = lerpf(_turn, turn, k)
	_lift = lerpf(_lift, 1.0 if _awake > 0.0 else 0.0, k)
	var breath := sin(_time * 1.35)
	_body.scale = Vector3(1.0 + breath * 0.010, 1.0 + breath * 0.022, 1.0)
	_head.rotation = Vector3(lerpf(-0.42, 0.10, _lift) + breath * 0.03, _turn * _lift, sin(_time * 0.9) * 0.05)
	var hello := smoothstep(0.0, 0.35, _wave) * smoothstep(0.0, 0.3, 2.6 - _wave)
	_fin.rotation = Vector3(0.0, 0.0, -hello * (1.15 + 0.42 * sin(_time * 11.0)) - 0.03 * breath)
