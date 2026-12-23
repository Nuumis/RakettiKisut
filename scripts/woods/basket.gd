extends "res://scripts/playground/act.gd"
## The basket of the tree house, on a rope over a wheel. She pulls it up hand over hand, and somebody has put something
## in it, or is sitting in it. It sinks down again when she has left it alone.

const Painted := preload("res://scripts/painted.gd")
const Props := preload("res://scripts/props.gd")
const Pal := preload("res://scripts/pal.gd")
const Critter := preload("res://scripts/critter.gd")
const TreeHouse := preload("res://scripts/woods/tree_house.gd")
const Puffs := preload("res://scripts/puffs.gd")
const GIFTS := ["bun", "blueberry", "cookie", "apple"]
const PULL := 2.6
const GIFT_REST := 240.0     # seconds before there is something for her again

var high := 5.0
var out := 2.4               # how far from the trunk it hangs (toward -X)

var _basket: Node3D
var _rope: Node3D
var _wheel: Vector3
var _low := 0.0
var _y := 0.0
var _swing := 0.0
var _stay := 0.0
var _turn := 0
var _gift := 0.0
var _guest: Node3D
var _walk := 0.3
var _hands := 0


func _ready() -> void:
	add_to_group("interactable")
	_wheel = Vector3(-out, high + 1.62, 0.0)
	_low = to_local(world.planet.ground_point(to_global(Vector3(-out, 0.0, 0.0)).normalized())).y + 0.03
	_y = _low
	var paint := Painted.new()
	var foot := Vector3(-out + 0.42, high - 0.1, 0.48)
	paint.add(Painted.tube([foot, foot + Vector3(0.0, 0.95, 0.0), foot + Vector3(-0.12, 1.62, -0.10), _wheel + Vector3(-0.06, 0.18, -0.06)], [0.062, 0.055, 0.050, 0.036], 7, 3), Transform3D.IDENTITY, TreeHouse.POLE, 0.6)
	paint.add(Painted.lathe([Vector2(0.0, -0.03), Vector2(0.09, -0.03), Vector2(0.07, 0.0), Vector2(0.09, 0.03), Vector2(0.0, 0.03)], 12), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), _wheel + Vector3(0.0, 0.03, 0.0)), TreeHouse.WOOD[2], 0.4)
	add_child(paint.shown())
	_basket = Node3D.new()
	var it := Props.make("basket")
	it.scale = Vector3.ONE * 1.25
	it.find_children("*", "StaticBody3D", true, false).map(func(body_: Node) -> void: body_.queue_free())
	_basket.add_child(it)
	add_child(_basket)
	_rope = Node3D.new()
	var line := Painted.new()
	line.add(Painted.tube([Vector3.ZERO, Vector3.DOWN], 0.015, 5, 1), Transform3D.IDENTITY, TreeHouse.ROPE)
	_rope.add_child(line.shown())
	add_child(_rope)
	_place()


func _place() -> void:
	_basket.position = Vector3(-out, _y, 0.0) + Vector3(0.0, 0.0, sin(_swing) * (_wheel.y - _y) * 0.10)
	_basket.rotation.x = sin(_swing) * 0.10
	_rope.position = _wheel
	var way := _basket.position + Vector3.UP * 0.42 - _wheel
	_rope.basis = Basis(Quaternion(Vector3.DOWN, way.normalized())).scaled_local(Vector3(1.0, maxf(way.length(), 0.1), 1.0))


func _spot() -> Vector3:
	return Vector3(-out + 0.85, high, 0.0)


func reach_distance(from: Vector3) -> float:
	if busy:
		return -1.0
	var away := to_local(from).distance_to(_spot())
	return away if away < 1.0 and _y < high - 1.0 else INF


func prompt() -> String:
	return "" if busy else "[E]  Vedä kori ylös"


func interact(_who: Node) -> void:
	if busy:
		return
	begin()
	_walk = walk_time(_spot())
	_stay = 0.0
	_hands = 0
	show_round(func() -> Array: return [Vector3(-out + 0.4, high, 0.0), -128.0, 2.7, 1.15, Vector3(-0.15, 0.45, 0.0)], 0.9)


func _act(delta: float) -> void:
	var t := time - _walk
	if t < 0.0:
		walk_to(Transform3D(Basis.looking_at(Vector3.LEFT, Vector3.UP), _spot()), time / _walk, delta)
		return
	var part := clampf(t / PULL, 0.0, 1.0)
	# Hand over hand: each pull lifts it a little, with a rest between.
	var beat := t * 2.9
	var pulled := (floorf(beat) + smoothstep(0.0, 0.7, beat - floorf(beat))) / (PULL * 2.9)
	_y = lerpf(_low, high + 0.12, clampf(pulled, 0.0, 1.0))
	_swing += delta * 3.0
	var bend := sin((beat - floorf(beat)) * PI)
	seat.transform = Transform3D(Basis.looking_at(Vector3.LEFT, Vector3.UP), _spot())
	body.want([0.12, -0.22, 0.25 + 0.2 * bend, 0.2, 1.7, 1.7, 0.2, 0.2, 0.7, 0.7, 0.06, 0.06 + 0.16 * bend])
	body.up_goal = -0.025 - 0.03 * bend
	body.head_goal = Vector3(-0.35 + 0.35 * part, 0.0, 0.0)
	var hanging := Vector3(-out + 0.52, 0.0, 0.0)
	for side: float in [-1.0, 1.0]:
		var phase := fmod(beat + (0.0 if side < 0.0 else 1.0), 2.0)
		var y := lerpf(1.02, 0.52, smoothstep(0.0, 1.0, phase)) if phase < 1.0 else lerpf(0.52, 1.02, smoothstep(0.0, 1.0, phase - 1.0))
		hold(side, hanging + Vector3(0.0, high + y, side * 0.03))
	if floori(beat) != _hands and part < 1.0:
		_hands = floori(beat)
		Sfx.play("creak", -17.0, 1.3 + 0.1 * (_hands % 3))
	if part >= 1.0:
		if _stay <= 0.0:
			_stay = 9.0
			_surprise()
		body.want([0.0, 0.0, 0.05, 0.05, 0.5, 0.5, 0.35, 0.35, 0.9, 0.9, 0.0, 0.0])
		body.laugh = true
		if t > PULL + 2.0 or t > PULL + 0.4 and Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() > 0.3:
			let_go(Vector3.ZERO)
		return


func _surprise() -> void:
	_turn += 1
	var top := to_global(_basket.position + Vector3.UP * 0.35)
	Sfx.play("pop", -8.0, 1.1)
	if _gift <= 0.0 and _turn % 2 == 1:
		_gift = GIFT_REST
		var id: String = GIFTS[randi() % GIFTS.size()]
		Game.add(id, 3 if id == "blueberry" else 1)
		Game.changed.emit()
		Puffs.stars(self, top, top.normalized())
		player().girl.celebrate()
		return
	# A squirrel has come up for the ride. It looks about, and off it goes along the rail.
	if is_instance_valid(_guest):
		_guest.queue_free()
	_guest = Critter.new()
	_guest.species = "squirrel" if ResourceLoader.exists("res://scripts/critters/squirrel.gd") else "bird"  # (elaimet1 makes it)
	add_child(_guest)
	_guest.position = _basket.position + Vector3.UP * 0.12
	_guest.rotation.y = -PI * 0.5
	_guest.scale = Vector3.ONE * 0.2
	Puffs.ring(self, top, top.normalized(), 6, 0.4)
	var who := _guest
	var hop := create_tween()
	hop.tween_property(who, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	hop.parallel().tween_property(who, "position:y", _basket.position.y + 0.30, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	hop.tween_interval(1.6)
	hop.tween_callback(func() -> void: Sfx.play("squeak", -12.0, 1.4))
	var rail := Vector3(-out + 0.42, high + 0.80, 0.0)
	var trunk := Vector3(-0.62, high + 2.1, 0.1)
	hop.tween_callback(func() -> void: who.pace = 3.0)
	hop.tween_method(func(k: float) -> void: _leap(who, _basket.position + Vector3.UP * 0.30, rail, k, 0.35), 0.0, 1.0, 0.32)
	hop.tween_interval(0.35)
	hop.tween_method(func(k: float) -> void: _leap(who, rail, trunk, k, 0.5), 0.0, 1.0, 0.5)
	hop.tween_method(func(k: float) -> void: _climb(who, trunk, k), 0.0, 1.0, 1.3)
	hop.tween_callback(who.queue_free)


func _leap(who: Node3D, a: Vector3, b: Vector3, k: float, lift: float) -> void:
	if is_instance_valid(who):
		who.position = a.lerp(b, k) + Vector3.UP * lift * 4.0 * k * (1.0 - k)
		who.basis = Basis.looking_at(Vector3(b.x - a.x, 0.0, b.z - a.z).normalized(), Vector3.UP)


## Round and up the trunk, head first, and into the green.
func _climb(who: Node3D, from: Vector3, k: float) -> void:
	if is_instance_valid(who):
		var a := atan2(from.x, from.z) + k * 2.6
		var way := Vector3(sin(a), 0.0, cos(a))
		who.position = way * 0.56 + Vector3.UP * (from.y + k * 1.6)
		who.basis = Basis.looking_at((Vector3.UP + Vector3(cos(a), 0.0, -sin(a)) * 0.8).normalized(), way)


func _process(delta: float) -> void:
	_gift = maxf(0.0, _gift - delta)
	if busy:
		player().girl.visible = true  # (the camera of its own sees her, though the other one is pressed against the trunk)
		_place()
		return
	if _y <= _low:
		return
	_stay -= delta
	if _stay < 0.0:
		_y = move_toward(_y, _low, delta * 1.6)
	_swing += delta * 2.2
	_place()
