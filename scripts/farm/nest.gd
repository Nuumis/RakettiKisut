extends "res://scripts/farm/work.gd"
## A nest with eggs in it: in the boxes of the hen house a hen sits on them and looks the other way while they are taken;
## the others are hidden about the farm. She takes one, holds it to her cheek (it is still warm) and lays it in her basket.
##
## The nests know of each other: three of the hidden ones have eggs at a time, and when one is emptied another gets some
## after a while, never the one she stands at.
## The node is at the nest, and she stands on its -Z side; `high` is how far above her feet the nest is.

const News := preload("res://scripts/farm/news.gd")
const Critter := preload("res://scripts/critter.gd")
const Build := preload("res://scripts/build.gd")

const SHELL := [[Color("fff3dc"), Color("dcc3a4")], [Color("e9b98e"), Color("bd835f")], [Color("fffaf0"), Color("d8cdc4")]]
const HAY := [Color("eccb6b"), Color("bd9440")]
const REFILL := 140.0

static var basket_eggs := 0

var high := 0.0
## The variant of the hen that sits here, or -1.
var hen_kind := -1
var hidden := true
var stands := 0.55      # how far before the nest she stands
var eggs := 0
var hen: Critter

var _shells: Array[MeshInstance3D] = []
var _walk := 0.3
var _side := Vector3.FORWARD
var _taken := 0
var _basket: Node3D
var _in_hand: Node3D
var _again := 0.0
static var _egg_mesh: SphereMesh


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("farm_nests")
	if hen_kind < 0:
		_straw()
	else:
		hen = Critter.new()
		hen.species = "hen"
		hen.variant = hen_kind
		hen.mood = "sit"
		add_child(hen)
	for i in 3:
		var shell := _egg(SHELL[(i + maxi(hen_kind, 0)) % 3])
		shell.position = Vector3([-0.055, 0.05, 0.0][i], 0.045, [-0.02, -0.035, 0.05][i]) if hen_kind < 0 else Vector3([-0.10, 0.10, 0.02][i], 0.03, -0.11)
		shell.rotation = Vector3(1.2, i * 2.0, 0.0)
		add_child(shell)
		_shells.append(shell)
	_show()


## A ring of straw for those that lie on the ground.
func _straw() -> void:
	var it := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.085
	ring.outer_radius = 0.185
	ring.rings = 14
	ring.ring_segments = 6
	it.mesh = ring
	it.scale = Vector3(1.0, 0.75, 1.0)
	it.material_override = Mat.pair(HAY)
	it.position.y = 0.035
	it.visibility_range_end = 32.0
	add_child(it)
	for i in 9:
		var a := i * 0.698
		var straw := Build.box(self, Vector3(0.012, 0.010, 0.17), Mat.pair(HAY), Vector3(cos(a) * 0.14, 0.06 + 0.012 * (i % 3), sin(a) * 0.14), Vector3(12.0 * (i % 3 - 1), rad_to_deg(-a) + 24.0 * (i % 2), 0.0))
		straw.visibility_range_end = 20.0
		straw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _egg(colors: Array) -> MeshInstance3D:
	if _egg_mesh == null:
		_egg_mesh = SphereMesh.new()
		_egg_mesh.radius = 0.036
		_egg_mesh.height = 0.094
		_egg_mesh.radial_segments = 10
		_egg_mesh.rings = 6
	var it := MeshInstance3D.new()
	it.mesh = _egg_mesh
	it.material_override = Mat.pair(colors)
	it.visibility_range_end = 30.0
	return it


func fill() -> void:
	eggs = 1 + randi() % 3
	_show()


func _show() -> void:
	for i in 3:
		_shells[i].visible = i < eggs


func reach_distance(from: Vector3) -> float:
	if busy:
		return -1.0
	var at := to_local(from)
	if eggs <= 0 or absf(at.y + high) > 0.9 or (hen_kind >= 0 and at.z > 0.0):
		return INF
	var away := Vector2(at.x, at.z).length()
	return away if away < 1.35 else INF


func prompt() -> String:
	return "" if busy else ("[E]  Ota munat" if eggs > 1 else "[E]  Ota muna")


func interact(_who: Node) -> void:
	if busy:
		return
	begin()
	_taken = 0
	if hen_kind < 0:
		# From the side she happens to be on.
		var from := seat.position
		var out := Vector3(from.x, 0.0, from.z)
		_side = out.normalized() if out.length() > 0.05 else Vector3.FORWARD
	else:
		_side = Vector3.FORWARD
	_walk = walk_time(_place()) + 0.05
	_basket = Props.make("basket", {}, {"rests": false, "solid": false})
	_basket.scale = Vector3.ONE * 0.62
	add_child(_basket)
	for i in mini(basket_eggs, 6):
		_lay(i)
	var turn := rad_to_deg(atan2(_side.x, -_side.z))
	show_round(func() -> Array: return [Vector3(0.0, -high + 0.05, 0.0) + _side * 0.25, turn - 56.0, 1.75, 0.95, Vector3(0.0, 0.52 if high > 0.3 else 0.32, 0.0)], 0.9)


func _place() -> Vector3:
	return _side * stands - Vector3(0.0, high, 0.0)


## Egg number `i` in the basket.
func _lay(i: int) -> void:
	var it := _egg(SHELL[i % 3])
	it.scale = Vector3.ONE * 1.5
	it.position = Vector3([-0.08, 0.07, 0.0, 0.03, -0.05, 0.10][i], 0.11 + 0.02 * int(i / 3.0), [0.0, -0.05, 0.07, -0.01, 0.05, 0.04][i])
	it.rotation = Vector3(1.3, i * 1.7, 0.0)
	_basket.add_child(it)


func _act(delta: float) -> void:
	const EACH := 0.95
	var here := Transform3D(Basis.looking_at(-_side, Vector3.UP), _place())
	if time < _walk:
		walk_to(here, time / _walk, delta)
		_basket.visible = time > _walk * 0.5
		_carry()
		return
	var t := time - _walk
	seat.transform = seat.transform.interpolate_with(here, 1.0 - exp(-10.0 * delta))
	if hen != null:
		# She sees nothing at all.
		hen.watching = true
		hen.watch_point = global_transform * Vector3(2.0, 0.9, 0.4)
	var i := mini(int(t / EACH), eggs)
	if i >= eggs:
		var e := t - eggs * EACH
		body.want([0.0, 0.0, 0.03, 0.03, 0.4, null, 0.2, 0.2, 0.4, 0.5, 0.04, 0.05])
		body.up_goal = 0.0
		body.head_goal = Vector3(-0.1, 0.0, 0.0)
		body.laugh = true
		_carry()
		if e > 0.45:
			let_go(global_basis * _side * 0.2)
		return
	var k := t / EACH - i
	var shell := _shells[eggs - 1 - i]
	var low := high < 0.3
	if low:
		crouch(0.75 if k < 0.45 else 0.35, 0.42 if k < 0.45 else 0.15)
	else:
		body.want([0.0, 0.0, 0.03, 0.03, null, null, 0.2, 0.2, 0.4, 0.4, 0.05, -0.14 if k < 0.42 else 0.02])
		body.up_goal = 0.0
	_carry()
	if k < 0.36:
		hold(1.0, shell.position + _side * 0.05 + Vector3(0.0, 0.03, 0.0))
		return
	if _taken <= i:
		_taken = i + 1
		_in_hand = _egg(SHELL[(eggs - 1 - i + maxi(hen_kind, 0)) % 3])
		_in_hand.scale = Vector3.ONE * 1.1
		add_child(_in_hand)
		_in_hand.position = shell.position
		shell.visible = false
		Sfx.play("pop", -12.0, 1.1 + 0.15 * i)
	if is_instance_valid(_in_hand):
		# Up to her cheek, and down into the basket.
		var cheek := seat.transform * Vector3(0.12, 0.60 + body.up, -0.20)
		var into := _basket.position + Vector3(0.0, 0.14, 0.0)
		var to := cheek if k < 0.74 else into
		_in_hand.position = _in_hand.position.lerp(to, 1.0 - exp(-13.0 * delta))
		hold(1.0, _in_hand.position + (seat.basis.z * 0.02))
		body.head_goal = Vector3(0.05, 0.0, -0.28) if k < 0.74 else Vector3(-0.3, 0.2, 0.0)
		body.eyes_goal = 1.0 if k < 0.74 else 0.0
		if k > 0.93:
			_in_hand.queue_free()
			_in_hand = null
			body.eyes_goal = 0.0
			if basket_eggs < 6:
				_lay(basket_eggs)
			basket_eggs += 1
			Game.add("egg", 1)
			News.helped("eggs")
			Sfx.play("plop", -11.0, 1.2 + 0.12 * i)


## The basket hangs from her left hand.
func _carry() -> void:
	var at := seat.transform * Vector3(-0.21, 0.27 + body.up, -0.10)
	_basket.transform = Transform3D(seat.basis.scaled(Vector3.ONE * 0.62), at - Vector3(0.0, 0.10, 0.0))
	hold(-1.0, at + Vector3(0.0, 0.055, 0.0))


func _stopped() -> void:
	if is_instance_valid(_basket):
		_basket.queue_free()
	if is_instance_valid(_in_hand):
		_in_hand.queue_free()
	_in_hand = null
	body.up_goal = 0.0
	body.eyes_goal = 0.0
	eggs = maxi(0, eggs - _taken)
	_show()
	if _taken > 0:
		Game.save_game()
		_again = REFILL
	if hen != null:
		hen.watching = false
		hen.own.joy()
	if basket_eggs >= 12:
		basket_eggs = 0


func _process(delta: float) -> void:
	super._process(delta)
	if _again <= 0.0 or busy:
		return
	_again -= delta
	if _again > 0.0:
		return
	if not hidden:
		fill()
		return
	# Another hidden nest gets the next eggs.
	var free := get_tree().get_nodes_in_group("farm_nests").filter(func(nest: Node) -> bool: return nest.hidden and nest.eggs == 0 and nest != self and world.player.global_position.distance_to(nest.global_position) > 6.0)
	if free.is_empty():
		fill()
	else:
		free.pick_random().fill()
