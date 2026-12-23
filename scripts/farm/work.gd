extends "res://scripts/playground/act.gd"
## What she does with her hands on the farm. More than act.gd: crouching down with her feet where they are, taking hold
## of something, and things that fly in a bow from one place to another.

const Props := preload("res://scripts/props.gd")
const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Puffs := preload("res://scripts/puffs.gd")

var _empty: Node3D
var _flying: Array = []  # [node, from, to, how high, seconds, clock, what then, turns]


## What she carries about (a carrot in her hand) is put away while she works.
func begin() -> void:
	super()
	_empty = Node3D.new()
	world.player.girl.hold_thing(_empty)


func let_go(speed: Vector3, soft := 0.24) -> void:
	_hands_back()
	super(speed, soft)


func _hands_back() -> void:
	if is_instance_valid(_empty) and world.player.girl._own_thing == _empty:
		world.player.girl.hold_thing(null)
	_empty = null


## Down on her heels, `deep` from 0 to 1, bent forward by `lean`; her feet stay where they stand.
func crouch(deep: float, lean := 0.35) -> void:
	body.want([lerpf(0.0, 2.0, deep), lerpf(0.0, 2.0, deep), lerpf(0.05, 2.3, deep), lerpf(0.05, 2.3, deep), 0.5, 0.5, 0.2, 0.2, 0.4, 0.4, 0.12 * deep, -lean])
	body.up_goal = -0.17 * deep
	body.head_goal = Vector3(lean * 0.35 - 0.1, 0.0, 0.0)
	for s: float in [-1.0, 1.0]:
		body.step_on(s, Vector3(0.085 * s, 0.0, 0.03 * s))


## Both hands at a place in the toy's own metres, `apart` from each other.
func hands(at: Vector3, apart := 0.05) -> void:
	var side: Vector3 = seat.transform.basis.x
	hold(1.0, at + side * apart)
	hold(-1.0, at - side * apart)


## Lets a thing (a child of this node) fly from where it is to `to`, `high` metres up on its way; then `after` is called.
func fly(thing: Node3D, to: Vector3, high: float, seconds: float, after := Callable(), turns := 0.0) -> void:
	_flying.append([thing, thing.position, to, high, seconds, 0.0, after, turns, thing.basis])


func _process(delta: float) -> void:
	if _empty != null and not busy:
		_hands_back()
	for it: Array in _flying.duplicate():
		if not is_instance_valid(it[0]):
			_flying.erase(it)
			continue
		it[5] += delta
		var k := clampf(it[5] / it[4], 0.0, 1.0)
		var thing: Node3D = it[0]
		thing.position = (it[1] as Vector3).lerp(it[2], k) + Vector3(0.0, sin(k * PI) * float(it[3]), 0.0)
		if it[7] != 0.0:
			thing.basis = Basis(Vector3.RIGHT, k * TAU * float(it[7])) * (it[8] as Basis)
		if k >= 1.0:
			_flying.erase(it)
			if (it[6] as Callable).is_valid():
				it[6].call()


## In front of her chest, in the toy's own metres: `up` over her feet, `ahead` of her.
func before_her(up: float, ahead: float) -> Vector3:
	return seat.transform * Vector3(0.0, up, -ahead)


func puff(at: Vector3, color: Array, many := 5, wide := 0.25, seconds := 0.45) -> void:
	var home := global_transform
	for i in many:
		var a := i * TAU / many + randf() * 0.7
		var from := home * at
		var to := home * (at + Vector3(cos(a) * wide, randf_range(0.1, 0.3), sin(a) * wide))
		Puffs._fly(world, from, to, randf_range(0.02, 0.045), Mat.pair(color), seconds)
