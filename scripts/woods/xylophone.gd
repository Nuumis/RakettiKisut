extends Node3D
## Seven birch logs in a row on two poles, each with a tone of its own: they sound when somebody steps or jumps on them.
## The cat Kaarna sits beside them with a stick. With the button it plays three tones, and she plays them after it; then four, then five.
## The logs lie along X, the row goes along Z from the longest (the lowest tone) to the shortest.

const Painted := preload("res://scripts/painted.gd")
const Nature := preload("res://scripts/nature.gd")
const BusyCat := preload("res://scripts/busy_cat.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Mat := preload("res://scripts/mat.gd")

const TONES := [0, 2, 4, 7, 9, 12, 14]
const EACH := 0.56
const HIGH := 0.30            # the top of a log above the ground
const THICK := 0.15
const BAND := [Color("da2c38"), Color("f08a3c"), Color("f3c84b"), Color("7dbb57"), Color("52aab4"), Color("5a78c0"), Color("9a68b4")]
const CAT := Vector3(1.55, 0.0, 0.0)

var world
var _logs: Array[Node3D] = []
var _swing := PackedFloat32Array()
var _on := -1
var _cat: Node3D
var _sticks: Node3D
var _tune: Array[int] = []
var _next := -1               # which tone of the tune she has to play now, or -1
var _long := 3
var _plays := false
var _dust := 0


static func half(i: int) -> float:
	return 0.92 - i * 0.07


func _ready() -> void:
	add_to_group("interactable")
	_swing.resize(7)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	var poles := Painted.new()
	for side: float in [-1.0, 1.0]:
		var line: Array[Vector3] = []
		for k in 5:
			line.append(Vector3(side * lerpf(0.60, 0.36, k / 4.0), 0.05, (k - 2) * EACH * 1.75))
		poles.add(Painted.tube(line, 0.075, 8, 2), Transform3D.IDENTITY, [Color("8a6243"), Color("5f4230")], 0.7)
	add_child(poles.shown())
	for i in 7:
		var log := Node3D.new()
		log.position = Vector3(0.0, HIGH - THICK, (3 - i) * EACH)
		log.add_child(_log(i, rng))
		add_child(log)
		_logs.append(log)
		var body := StaticBody3D.new()
		body.collision_mask = 0
		var part := CollisionShape3D.new()
		part.shape = BoxShape3D.new()
		part.shape.size = Vector3(half(i) * 2.0, HIGH, EACH + 0.02)
		part.position = Vector3(0.0, HIGH * 0.5, (3 - i) * EACH)
		body.add_child(part)
		add_child(body)
	var stump := Nature.shape("stump")
	stump.position = CAT
	stump.scale = Vector3(0.62, 0.45, 0.62)
	add_child(stump)
	var seat := Node3D.new()
	seat.position = CAT + Vector3.UP * 0.30
	seat.rotation.y = PI * 0.5
	add_child(seat)
	_cat = BusyCat.place(world, Vector3.ZERO, Vector3.ZERO, {"coat": "Kaarna", "on": seat, "also": ["sit"], "pet": false, "moves": true})
	# Its little stick.
	_sticks = Node3D.new()
	var stick := Painted.new()
	stick.add(Painted.tube([Vector3(0.0, 0.0, 0.05), Vector3(0.0, 0.0, -0.24)], [0.010, 0.007], 6, 1), Transform3D.IDENTITY, [Color("f3eadb"), Color("c2b3a2")])
	stick.put(Painted.ball(0.026, 8, 5), Vector3(0.0, 0.0, -0.25), [Color("da2c38"), Color("a31f33")])
	_sticks.add_child(stick.shown())
	add_child(_sticks)


## A birch log with a painted ring at each end.
func _log(i: int, rng: RandomNumberGenerator) -> Node3D:
	var paint := Painted.new()
	var h := half(i)
	var turn := Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO)
	paint.add(Painted.lathe([Vector2(0.0, -h), Vector2(THICK - 0.01, -h), Vector2(THICK, -h + 0.012), Vector2(THICK, h - 0.012), Vector2(THICK - 0.01, h), Vector2(0.0, h)], 14), turn, [Color("f6eee0"), Color("c8b9a8")], 0.15)
	for side: float in [-1.0, 1.0]:
		paint.add(Painted.lathe([Vector2(THICK - 0.01, -0.045), Vector2(THICK + 0.006, -0.04), Vector2(THICK + 0.006, 0.04), Vector2(THICK - 0.01, 0.045)], 14), Transform3D(turn.basis, Vector3(side * (h - 0.16), 0.0, 0.0)), [BAND[i], (BAND[i] as Color).darkened(0.25)])
		for ring: float in [0.8, 0.5, 0.2]:
			paint.add(Painted.lathe([Vector2(0.0, -0.002), Vector2(THICK * ring, -0.002), Vector2(THICK * ring, 0.002), Vector2(0.0, 0.002)], 12), Transform3D(turn.basis, Vector3(side * (h + 0.003 - ring * 0.002), 0.0, 0.0)), [Color("e6bf8c"), Color("b8895c")] if ring != 0.5 else [Color("cf9d68"), Color("a0713f")])
	for k in 9:  # the dark marks of birch bark
		var a := rng.randf() * TAU
		var x := rng.randf_range(-h + 0.26, h - 0.26)
		var out := Vector3(0.0, cos(a), sin(a))
		paint.add(Painted.block(Vector3(rng.randf_range(0.012, 0.022), 0.006, rng.randf_range(0.06, 0.13)), 0.002), Transform3D(Basis(Vector3.RIGHT, a), Vector3(x, 0.0, 0.0) + out * (THICK - 0.001)), [Color("5b4a40"), Color("43352f")])
	return paint.shown()


func reach_distance(from: Vector3) -> float:
	var at := to_local(from)
	var away := Vector2(at.x - CAT.x + 0.35, at.z).length()
	return away * 0.8 if away < 1.7 and not _plays and _next < 0 else INF


func prompt() -> String:
	return "[E]  Soita perässä"


func interact(_who: Node) -> void:
	_tune.clear()
	for k in _long:
		var one := randi() % 7
		while k > 0 and one == _tune[k - 1]:
			one = randi() % 7
		_tune.append(one)
	_play_it()


## Kaarna plays: it points with its stick, and the logs sound by themselves.
func _play_it() -> void:
	_plays = true
	_next = -1
	_cat.busy = true
	await get_tree().create_timer(0.5).timeout
	for one in _tune:
		if not is_inside_tree():
			return
		_sound(one, -4.0)
		Puffs.stars(self, _logs[one].global_position + global_basis.y * 0.35, global_basis.y)
		await get_tree().create_timer(0.52).timeout
	_plays = false
	_next = 0


func _physics_process(delta: float) -> void:
	var her: Node3D = world.player
	var at := to_local(her.global_position)
	var near := at.length() < 14.0
	if not near:
		_on = -1
		_next = -1
		_cat.busy = false
		_sticks.visible = false
		return
	for i in 7:
		if _swing[i] > 0.0:
			_swing[i] = maxf(_swing[i] - delta, 0.0)
			var t := 0.7 - _swing[i]
			_logs[i].position.y = HIGH - THICK - 0.055 * exp(-t * 6.0) * cos(t * 26.0)
	var on := -1
	if absf(at.z) < EACH * 3.5 and at.y > HIGH - 0.08 and at.y < HIGH + 0.10:
		var i := clampi(3 - roundi(at.z / EACH), 0, 6)
		if absf(at.x) < half(i) + 0.05:
			on = i
	if on >= 0 and on != _on and not _plays:
		_sound(on)
		_heard(on)
	_on = on
	# The stick beats time, or shows the log whose turn it is.
	var paw: Vector3 = _cat.global_position + global_basis * Vector3(-0.22, 0.44 + 0.03 * sin(Time.get_ticks_msec() * 0.005), 0.10)
	_sticks.visible = _plays or _next >= 0
	if _sticks.visible:
		var lit := 0
		for i in 7:
			if _swing[i] > _swing[lit]:
				lit = i
		var goal := _logs[lit].global_position if _plays else her.global_position + global_basis.y * 0.7
		_cat.body.reach(1, paw, global_basis * Vector3(-0.3, 0.0, -1.0))
		var way := (goal - paw).normalized()
		_sticks.global_transform = _sticks.global_transform.interpolate_with(Transform3D(Basis.looking_at(way, global_basis.y), paw), 1.0 - exp(-delta * 11.0))
		_cat.look_at_place(goal, 0.4)


func _sound(i: int, loud := -3.0) -> void:
	_swing[i] = 0.7
	Sfx.paws("mushroom", loud, pow(2.0, TONES[i] / 12.0))
	Sfx.play("wood", loud - 12.0, 0.9 + i * 0.08)


## Is it the tone that comes next?
func _heard(i: int) -> void:
	if _next < 0:
		return
	if i != _tune[_next]:
		# Not that one: Kaarna laughs, and plays it once more.
		_next = -1
		_plays = true
		_cat.body.wiggle()
		Sfx.play("meow2", -9.0, 1.25)
		await get_tree().create_timer(1.1).timeout
		_play_it()
		return
	_next += 1
	Puffs.ring(self, _logs[i].global_position + global_basis.y * 0.16, global_basis.y, 6, 0.4)
	if _next < _tune.size():
		return
	_next = -1
	_plays = true
	await get_tree().create_timer(0.6).timeout
	for k in 13:  # all of them, up and down again
		_sound(6 - absi(6 - k), -7.0)
		await get_tree().create_timer(0.09).timeout
	_cat.body.glad()
	world.player.girl.celebrate()
	Sfx.play("coin", -4.0)
	Game.coins += _long
	Game.changed.emit()
	_long = _long + 1 if _long < 5 else 3
	_cat.busy = false
	_plays = false
