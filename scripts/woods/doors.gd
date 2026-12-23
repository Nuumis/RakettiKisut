extends Node3D
## A little house in a trunk, with a mushroom for a roof and a round door. When one knocks the door opens, and behind each something
## different happens. `who`: "baker", "frog", "lights", "sleeper", "giggler". Its door is toward -Z.

const Nature := preload("res://scripts/nature.gd")
const Painted := preload("res://scripts/painted.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Critter := preload("res://scripts/critter.gd")
const Decor := preload("res://scripts/decor.gd")
const Gesture := preload("res://scripts/woods/gesture.gd")

const CAPS := {"baker": [Color("e0607a"), Color("a83a62")], "frog": [Color("7cc47a"), Color("4b8c6a")], "lights": [Color("f0c052"), Color("c0843a")], "sleeper": [Color("7a86d8"), Color("4d55a4")], "giggler": [Color("e58a4e"), Color("b0573c")]}
const LEAVES := {"baker": [Color("6fb8b0"), Color("468a88")], "frog": [Color("e8695e"), Color("b34248")], "lights": [Color("8a62a8"), Color("5f4180")], "sleeper": [Color("eebc4d"), Color("bb8432")], "giggler": [Color("4f78b8"), Color("35528c")]}
const CAKE_REST := 200.0

var world
var who := "baker"
var sisters: Array[Node3D] = []      # the other houses: the giggler looks out of one of them
var _leaf: Node3D
var _room: Node3D                      # what one sees through the open door
var _open := 0.0
var _wants := 0.0
var _guest: Node3D
var _busy := 0.0
var _cake := 0.0
var _door := Vector3.ZERO


func _ready() -> void:
	add_to_group("interactable")
	add_child(Nature.shape("woods_home", {"cap": CAPS[who]}))
	Gesture.solid(self, 0.52, 1.7)
	_door = Nature.mark("woods_home", "door")
	_leaf = Node3D.new()
	_leaf.position = _door + Vector3(-0.205, 0.0, -0.045)
	add_child(_leaf)
	var paint := Painted.new()
	for part: Array in [[1.0, 0.030, LEAVES[who], 0.0], [0.74, 0.012, LEAVES[who], -0.020]]:
		var edge: Array[Vector2] = []
		for k in 18:
			edge.append(Vector2(cos(TAU * k / 18.0) * 0.200, sin(TAU * k / 18.0) * 0.285) * float(part[0]))
		paint.put(Painted.plate(edge, part[1]), Vector3(0.205, 0.0, part[3]), part[2], Vector3.ZERO, 0.6)
	paint.put(Painted.ball(0.022, 8, 6), Vector3(0.335, 0.0, -0.045), [Color("f3d08b"), Color("cda05c")])
	_leaf.add_child(paint.shown())
	_room = _furnish()
	_room.position = _door + Vector3(0.0, 0.0, -0.036)
	_room.visible = false
	add_child(_room)


## A room by lamplight, painted in thin layers one before the other: a wall, a floor and what this one has at home.
## [middle x, y, half width, half height, colour, corners (0: round)]
func _furnish() -> Node3D:
	const ROOMS := {
		"baker": ["ffc765", "c98246", [[0.0, 0.10, 0.135, 0.010, "8a5234", 4], [-0.075, 0.138, 0.034, 0.027, "f2a04c", 0], [0.0, 0.138, 0.034, 0.027, "e98f3e", 0], [0.072, 0.138, 0.034, 0.027, "f2a04c", 0],
				[0.02, -0.095, 0.085, 0.085, "a5503c", 6], [0.02, -0.105, 0.052, 0.045, "ffef9a", 0], [0.02, -0.120, 0.034, 0.028, "ff9a3c", 0]]],
		"frog": ["9fe0c8", "4aa3b4", [[-0.02, -0.15, 0.120, 0.030, "8fe0e6", 0], [0.075, 0.02, 0.008, 0.150, "4d9a5c", 4], [0.100, -0.01, 0.007, 0.120, "4d9a5c", 4], [0.075, 0.13, 0.016, 0.045, "8a5a3c", 0], [-0.055, 0.14, 0.050, 0.050, "fff6c0", 0]]],
		"lights": ["3d3f8c", "33306e", [[-0.08, 0.13, 0.030, 0.030, "ffe98a", 5], [0.07, 0.17, 0.022, 0.022, "fff6cf", 5], [0.02, 0.05, 0.044, 0.044, "ffd95e", 5], [-0.10, -0.03, 0.022, 0.022, "fff6cf", 5], [0.10, -0.04, 0.030, 0.030, "ffe98a", 5], [-0.02, -0.12, 0.030, 0.030, "ffd95e", 5]]],
		"sleeper": ["f0a85a", "a5633e", [[0.05, -0.12, 0.120, 0.055, "6a7fd0", 0], [-0.075, -0.085, 0.045, 0.030, "fff4e0", 0], [0.03, 0.14, 0.032, 0.045, "ffe98a", 0], [0.03, 0.21, 0.004, 0.040, "7a4a34", 4]]],
		"giggler": ["f7b7c4", "b0607e", [[-0.09, 0.0, 0.018, 0.230, "fbe0d8", 4], [0.0, 0.0, 0.018, 0.290, "fbe0d8", 4], [0.09, 0.0, 0.018, 0.230, "fbe0d8", 4], [0.0, 0.05, 0.062, 0.075, "8a5a4c", 0], [0.0, 0.05, 0.050, 0.062, "fff0c2", 0]]]}
	var room: Array = ROOMS[who]
	var paint := Painted.new()
	var wall: Array[Vector2] = []
	var ground: Array[Vector2] = []
	for k in 22:
		var a := TAU * k / 22.0
		wall.append(Vector2(cos(a) * 0.200, sin(a) * 0.284))
		ground.append(Vector2(cos(a) * 0.198, minf(sin(a) * 0.282, -0.135)))
	paint.put(Painted.plate(wall, 0.004), Vector3.ZERO, [Color(room[0])])
	paint.put(Painted.plate(ground, 0.004), Vector3(0.0, 0.0, -0.003), [Color(room[1])])
	var layer := 1
	for it: Array in room[2]:
		layer += 1
		var edge: Array[Vector2] = []
		var corners: int = it[5]
		var many := 14 if corners == 0 else 10 if corners == 5 else corners
		for k in many:
			var a := TAU * (k + (0.5 if corners in [4, 6] else 0.0)) / many + (PI * 0.5 if corners == 5 else 0.0)
			var out := (0.45 if k % 2 == 1 else 1.0) if corners == 5 else 1.4142 if corners == 4 else 1.0
			edge.append(Vector2(cos(a) * float(it[2]) * out, sin(a) * float(it[3]) * out))
		paint.put(Painted.plate(edge, 0.003), Vector3(it[0], it[1], -0.0028 * layer), [Color(it[4])])
	return paint.shown()


func reach_distance(from: Vector3) -> float:
	var away := from.distance_to(to_global(Vector3(0.0, 0.0, -0.85)))
	return away if away < 1.35 and _busy <= 0.0 else INF


func prompt() -> String:
	return "[E]  Koputa"


func interact(_who: Node) -> void:
	_busy = 5.0
	Gesture.look_on(world.player, self, Vector3(1.75, 1.05, -2.35), Vector3(-0.12, 0.62, -0.75), 2.4 if who == "giggler" else 4.1)
	world.player.face_toward(global_position.normalized())
	Gesture.gesture(world.player, func(t: float, _girl: Node3D) -> Dictionary:
		return {"pose": [0.55, 0.55, 1.0, 1.0, 0.1, 1.25 + 0.2 * sin(t * 37.0) * float(t < 0.6), 0.17, 0.05, 0.3, 0.45, 0.05, -0.18], "up": -0.07, "head": Vector3(-0.15, 0.0, 0.10 * sin(t * 3.0))}, 1.7)
	for k in 3:
		get_tree().create_timer(k * 0.17).timeout.connect(func() -> void: Sfx.paws("cat_knock", -6.0, 1.25 + 0.06 * k))
	await get_tree().create_timer(1.0).timeout
	match who:
		"baker":
			_baker()
		"frog":
			_peek("frog", "plop")
		"lights":
			_lights()
		"sleeper":
			_sleeper()
		"giggler":
			_giggler()


func _swing(to: float) -> void:
	_wants = to
	Sfx.play("creak", -13.0, 1.7 if to > 0.0 else 1.5)


## Somebody bakes here, but it is too busy to come out: a bun flies out of the door.
func _baker() -> void:
	_swing(1.0)
	await get_tree().create_timer(0.5).timeout
	Puffs.ring(self, to_global(_door + Vector3(0.0, 0.0, -0.2)), global_basis.y, 6, 0.3)
	if _cake <= 0.0:
		_cake = CAKE_REST
		var bun: Node3D = Decor.held("bun")
		add_child(bun)
		var from := _door + Vector3(0.0, 0.0, 0.05)
		var to := to_local(world.player.global_position + global_basis.y * 0.55)
		var fly := create_tween()
		fly.tween_method(func(k: float) -> void: bun.position = from.lerp(to, k) + Vector3.UP * 0.55 * 4.0 * k * (1.0 - k), 0.0, 1.0, 0.6)
		fly.tween_callback(func() -> void:
			bun.queue_free()
			Game.add("bun")
			Game.changed.emit()
			Sfx.play("pop", -7.0)
			world.player.girl.celebrate())
	else:
		Sfx.play("sizzle", -12.0)
	await get_tree().create_timer(1.6).timeout
	_swing(0.0)


## Somebody looks out, looks her up and down, says something and goes in again.
func _peek(species: String, sound: String, in_house: Node3D = self) -> void:
	var house := in_house
	house._swing(1.0)
	await get_tree().create_timer(0.35).timeout
	var one := Critter.new()
	one.species = species
	house.add_child(one)
	var inside: Vector3 = house._door + Vector3(0.0, -0.30, 0.10)
	one.position = inside
	one.scale = Vector3.ONE * 0.75
	one.watching = true
	one.watch_point = world.player.global_position + global_basis.y * 0.8
	var go := one.create_tween()
	go.tween_property(one, "position", inside + Vector3(0.0, 0.0, -0.34), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	go.tween_callback(func() -> void:
		Sfx.play(sound, -7.0, 0.8)
		one.wiggle())
	go.tween_interval(1.7)
	go.tween_property(one, "position", inside + Vector3(0.0, 0.0, 0.15), 0.25)
	go.tween_callback(func() -> void:
		one.queue_free()
		house._swing(0.0))


## A cupboard full of stars.
func _lights() -> void:
	_swing(1.0)
	await get_tree().create_timer(0.4).timeout
	Sfx.play("sparkle", -6.0, 1.15)
	for k in 5:
		Puffs.stars(self, to_global(_door + Vector3(0.12 * (k % 3 - 1), 0.1 + 0.25 * k, -0.25 - 0.12 * k)), global_basis.y)
		await get_tree().create_timer(0.22).timeout
	_swing(0.0)


## Sh! It is asleep. The door opens a little, somebody snores, and it shuts very softly.
func _sleeper() -> void:
	_swing(0.35)
	for k in 2:
		Sfx.paws("bear_snore", -10.0, 1.9)
		Puffs.ring(self, to_global(_door + Vector3(0.1, 0.35 + 0.2 * k, -0.2)), global_basis.y, 3, 0.2)
		await get_tree().create_timer(1.2).timeout
	_wants = 0.0


## The door opens: nobody. But somebody giggles at another house.
func _giggler() -> void:
	_swing(1.0)
	await get_tree().create_timer(0.9).timeout
	Sfx.paws("gnome_giggle", -6.0, 1.1)
	if not sisters.is_empty():
		var other: Node3D = sisters[randi() % sisters.size()]
		_peek("rabbit", "squeak", other)
	await get_tree().create_timer(1.4).timeout
	_swing(0.0)


func _process(delta: float) -> void:
	_busy = maxf(_busy - delta, 0.0)
	_cake = maxf(_cake - delta, 0.0)
	if is_equal_approx(_open, _wants):
		return
	_open = move_toward(_open, _wants, delta * 3.4)
	_leaf.rotation.y = 1.95 * smoothstep(0.0, 1.0, _open)
	_room.visible = _open > 0.08
