extends "res://scripts/walking_cat.gd"
## Mestari Tassu, the ninja master of the climbing planet: a lean dark cat with
## a red band round its head, whose ends flutter behind it.

var _ends: Array[Node3D] = []


func _init() -> void:
	build = "slim"
	fur = [Color("6a5f86"), Color("453c60")]
	belly = [Color("f4ead6"), Color("d3c3a4")]
	socks = [Color("f4ead6"), Color("d3c3a4")]
	sock_height = 0.4
	tail_tip = [Color("f4ead6"), Color("d3c3a4")]
	eyes_shine = true
	sitting = true
	voice = "Mestari Tassu"


func _ready() -> void:
	super()
	var red := Mat.pair(Pal.RED)
	# The band goes over the forehead and under the ears.
	var band := Build.lathe(_head, [Vector3(0.094, 0.013, 0.0), Vector3(0.099, 0.010, 0.0), Vector3(0.106, -0.009, 0.0), Vector3(0.104, -0.013, 0.0)], red, Vector3(0.0, 0.042, 0.0), Vector3(5.0, 0.0, 0.0))
	band.scale = Vector3(1.0, 1.0, 0.91)
	Build.sphere(_head, 0.017, red, Vector3(0.0, 0.036, 0.096), Vector3(1.2, 1.0, 0.9), 8)
	for side: float in [-1.0, 1.0]:
		var end := Build.pivot(_head, Vector3(0.008 * side, 0.034, 0.098))
		Build.rope(end, [Vector3.ZERO, Vector3(0.026 * side, -0.016, 0.050), Vector3(0.036 * side, -0.026, 0.105), Vector3(0.062 * side, -0.052, 0.160)], [0.009, 0.019, 0.021, 0.015], red, 6, 3, 0.35)
		_ends.append(end)


func _process(delta: float) -> void:
	super(delta)
	for k in _ends.size():
		_ends[k].rotation = Vector3(sin(_time * 3.1 + k) * 0.16, sin(_time * 2.3 + k * 1.7) * 0.2, 0.0)
