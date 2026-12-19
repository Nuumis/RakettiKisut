extends "res://scripts/walking_cat.gd"
## Mestari Tassu, the ninja master of the climbing planet: a dark cat with a red
## band round its head, whose ends flutter behind it.

var _ends: Array[Node3D] = []


func _init() -> void:
	fur = [Color("6a5f86"), Color("453c60")]
	belly = [Color("f4ead6"), Color("d3c3a4")]
	socks = [Color("f4ead6"), Color("d3c3a4")]
	tail_tip = [Color("f4ead6"), Color("d3c3a4")]
	eyes_shine = true
	sitting = true
	voice = "Mestari Tassu"


func _ready() -> void:
	super()
	var red := Mat.pair(Pal.RED)
	Build.lathe(_head, [Vector3(0.103, 0.084, 0.0), Vector3(0.112, 0.078, 0.0), Vector3(0.115, 0.056, 0.0), Vector3(0.108, 0.05, 0.0)], red, Vector3(0.0, 0.022, -0.07), Vector3(8.0, 0.0, 0.0))
	Build.sphere(_head, 0.024, red, Vector3(0.0, 0.1, 0.045), Vector3(1.2, 1.0, 1.0), 8)
	for side: float in [-1.0, 1.0]:
		var end := Build.pivot(_head, Vector3(0.012 * side, 0.1, 0.05))
		Build.rope(end, [Vector3.ZERO, Vector3(0.03 * side, -0.03, 0.06), Vector3(0.045 * side, -0.035, 0.13), Vector3(0.07 * side, -0.06, 0.2)], [0.012, 0.024, 0.026, 0.02], red, 6, 3, 0.35)
		_ends.append(end)


func _process(delta: float) -> void:
	super(delta)
	for k in _ends.size():
		_ends[k].rotation = Vector3(sin(_time * 3.1 + k) * 0.16, sin(_time * 2.3 + k * 1.7) * 0.2, 0.0)
