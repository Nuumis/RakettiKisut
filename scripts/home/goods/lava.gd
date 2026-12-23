extends "res://scripts/home/goods/thing.gd"
## A lamp like a rocket, in which soft lumps rise and sink the whole time.

const LOW := 0.150
const TALL := 0.300

var _lumps: Array[Node3D] = []
var _time := 0.0


func set_up() -> void:
	part(paint)
	for k in 6:
		var one := joint()
		part(_paint_lump.bind(k), Transform3D.IDENTITY, one, false)
		_lumps.append(one)
	room.lamp(Vector3(0.0, 0.30, 0.22), Color(1.0, 0.66, 0.60), 0.5, 2.0, self)


func _process(delta: float) -> void:
	_time += delta
	for k in _lumps.size():
		var t := fposmod(_time * (0.050 + 0.012 * (k % 3)) + k * 0.371, 1.0)
		var up := 0.5 - 0.5 * cos(t * TAU)
		var room_there := lerpf(0.046, 0.022, up)
		var stretch := 1.0 + 0.45 * sin(t * TAU) * sin(t * TAU)
		_lumps[k].position = Vector3(sin(k * 2.1 + _time * 0.13) * room_there * 0.45, LOW + 0.02 + up * (TALL - 0.055), 0.0)
		_lumps[k].scale = Vector3(1.0 / sqrt(stretch), stretch, 1.0 / sqrt(stretch)) * minf(1.0, room_there * 1.9 / (0.026 + 0.004 * (k % 3)) * 0.55)


static func _glass(p: Paint) -> void:
	p.add(Paint.lathe([Vector2(0.0, LOW), Vector2(0.066, LOW), Vector2(0.072, LOW + 0.03), Vector2(0.060, LOW + 0.16), Vector2(0.038, LOW + TALL), Vector2(0.0, LOW + TALL)], 24), Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.45)), Vector3(0.0, 0.0, -0.030)), [Color("5d3f8f")])


static func paint_whole(p: Paint) -> void:
	paint(p)
	for k in 5:
		p.take(_paint_lump.bind(k), Transform3D(Basis(), Vector3([0.0, 0.018, -0.014, 0.008, -0.004][k], LOW + [0.035, 0.095, 0.150, 0.205, 0.260][k], 0.0)))


static func paint(p: Paint) -> void:
	# Three fins, a body of brass, the dark water behind and two ribs of glass before it, a nose with a red tip.
	for k in 3:
		var a := k * TAU / 3.0 + PI * 0.5
		var fin := Transform3D(Basis(Vector3.UP, -a), Vector3.ZERO)
		p.add(Paint.plate([Vector2(0.045, 0.145), Vector2(0.090, 0.085), Vector2(0.120, 0.0), Vector2(0.092, 0.0), Vector2(0.070, 0.045), Vector2(0.040, 0.060)], 0.016, 0.005), fin, Join.VELVET)
	p.add(Paint.lathe([Vector2(0.0, 0.045), Vector2(0.040, 0.045), Vector2(0.050, 0.060), Vector2(0.066, 0.130), Vector2(0.074, 0.150), Vector2(0.068, 0.158), Vector2(0.0, 0.158)], 24), Transform3D.IDENTITY, GOLD)
	_glass(p)
	p.add(Paint.lathe([Vector2(0.0, LOW + TALL - 0.004), Vector2(0.044, LOW + TALL - 0.004), Vector2(0.042, LOW + TALL + 0.020), Vector2(0.026, LOW + TALL + 0.070), Vector2(0.0, LOW + TALL + 0.100)], 20), Transform3D.IDENTITY, Join.VELVET)
	for k in 4:
		var a := PI * 0.25 + k * PI * 0.5
		p.add(Paint.tube([Vector3(cos(a) * 0.070, LOW, sin(a) * 0.070), Vector3(cos(a) * 0.073, LOW + 0.05, sin(a) * 0.073), Vector3(cos(a) * 0.061, LOW + 0.17, sin(a) * 0.061), Vector3(cos(a) * 0.040, LOW + TALL, sin(a) * 0.040)], 0.0045, 6, 2), Transform3D.IDENTITY, GOLD)


static func _paint_lump(p: Paint, k: int) -> void:
	p.add(Paint.ball(0.026 + 0.004 * (k % 3), 14, 9), Transform3D.IDENTITY, [[Color("ff9a6c")], [Color("ffb95e")], [Color("ff7f86")]][k % 3])
