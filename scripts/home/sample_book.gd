extends Node3D
## A bunch of samples on a hook: five pieces of paper and cloth with zigzag edges. With □ she
## chooses another wallpaper, floor or curtains for the room (ui_samples.gd). room.sample_book() hangs it.

const Paint := preload("res://scripts/home/paint.gd")
const Join := preload("res://scripts/home/joinery.gd")

var _sway := 0.0
var _leaves: Array[Node3D] = []


func set_up(room: Node3D) -> void:
	for k in 5:
		var leaf := Node3D.new()
		leaf.position = Vector3(0.0, 0.0, 0.018 + k * 0.012)
		add_child(leaf)
		_leaves.append(leaf)
	# (One mesh for each side of the fan: the front two stir when she takes hold of them.)
	room.part(func(p: Paint) -> void:
		p.add(Paint.tube([Vector3(0.0, 0.012, -0.012), Vector3(0.0, -0.004, 0.05), Vector3(0.0, 0.0, 0.092), Vector3(0.0, 0.03, 0.100)], 0.009, 7, 3), Transform3D.IDENTITY, Join.BRASS)
		p.add(Paint.plate(Paint.round_edge(0.040, 14), 0.016, 0.005), Transform3D(Basis(), Vector3(0.0, 0.012, 0.002)), Join.BRASS)
		for k in 3:
			_leaf(p, k, Transform3D(Basis(Vector3.BACK, 0.62 - k * 0.31), Vector3(0.0, 0.0, 0.018 + k * 0.012))), Transform3D.IDENTITY, self)
	for k in [3, 4]:
		room.part(func(p: Paint) -> void: _leaf(p, k, Transform3D(Basis(Vector3.BACK, 0.62 - k * 0.31), Vector3.ZERO)), Transform3D.IDENTITY, _leaves[k])
	set_process(false)


func stir() -> void:
	_sway = 1.0
	set_process(true)


func _process(delta: float) -> void:
	_sway = move_toward(_sway, 0.0, delta * 0.7)
	for k in [3, 4]:
		_leaves[k].rotation.z = sin(_sway * 17.0 + k) * 0.13 * _sway
	if _sway == 0.0:
		set_process(false)


static func _leaf(p: Paint, k: int, at: Transform3D) -> void:
	var edge := []
	const WIDE := 0.088
	const LONG := 0.36
	const TEETH := 7
	edge.append_array([Vector2(-0.030, 0.030), Vector2(-WIDE * 0.9, -0.03)])
	for i in 14:
		edge.append(Vector2(-WIDE + (0.010 if i % 2 == 1 else 0.0), -0.05 - (LONG - 0.06) * i / 13.0))
	for i in range(1, TEETH * 2):
		edge.append(Vector2(-WIDE + WIDE * 2.0 * i / (TEETH * 2.0), -LONG + (0.012 if i % 2 == 0 else -0.004)))
	for i in 14:
		edge.append(Vector2(WIDE - (0.010 if i % 2 == 0 else 0.0), -LONG + 0.010 + (LONG - 0.06) * i / 13.0))
	edge.append_array([Vector2(WIDE * 0.9, -0.03), Vector2(0.030, 0.030)])
	var fill: Array = [[Color("5d79a8"), Color("415684")], [Color("f3c457"), Color("bd8b3f")], [Color("8cc3ab"), Color("5c9285")], [Color("f1e6c8"), Color("c9b492")], [Color("e8867c"), Color("b35a5e")]][k]
	p.add(Paint.plate(edge, 0.008, 0.002), at, fill)
	var mark: Array = [[Color("fbdf8c"), Color("cca663")], [Color("fff3da"), Color("d4b99c")], [Color("fff3da"), Color("d4b99c")], [Color("cf5a50"), Color("9b3f45")], [Color("fff3da"), Color("d4b99c")]][k]
	for i in 6:
		var spot := Vector3(-0.040 + 0.080 * (i % 2), -0.105 - 0.040 * i, 0.0052)
		var shape: Array = Paint.star(5, 0.026, 0.012) if k == 0 else (Paint.star(4, 0.027, 0.013) if k == 3 else Paint.round_edge(0.018, 10))
		p.add(Paint.plate(shape, 0.004, 0.001), at * Transform3D(Basis(Vector3.BACK, i * 0.4), spot), mark)
	p.add(Paint.hoop(0.014, 0.005, 10, 5), at * Transform3D(Basis(), Vector3(0.0, 0.004, 0.005)), Join.BRASS)
