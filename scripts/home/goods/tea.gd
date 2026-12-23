extends "res://scripts/home/goods/thing.gd"
## A tea party on a low round table: a bear, a bunny and a kitten of cloth sit at it already, and one stool
## is hers. While she sits, the button lifts her cup; the guests nod and drink with her. (She looks toward -Z.)

var _guests: Array[Node3D] = []
var _cups: Array[Node3D] = []
var _rest: Bath
var _hearts: Node3D
var _sip := 9.0
var _time := 0.0


func set_up() -> void:
	part(paint_table)
	for k in 3:
		var guest := joint(_seat(k))
		guest.rotation.y = _facing(k)
		part(paint_guest.bind(k), Transform3D.IDENTITY, guest)
		_guests.append(guest)
		var cup := joint(_cup_at(k))
		part(_paint_cup.bind(k), Transform3D.IDENTITY, cup)
		_cups.append(cup)
	_hearts = Rising.of("heart")
	add_child(_hearts)
	_rest = Bath.new()
	_rest.pose = "sit"
	_rest.seats = [[Vector3(0.0, 0.235, 0.50), 0.0]]
	_rest.asks = "Istu teelle"
	_rest.plays = "Juo teetä"
	_rest.does = _drink
	add_child(_rest)
	_rest.sat.connect(func(_seat_: int) -> void:
		_sip = 9.0
		her.girl.pose_as(_tea_time, 0.4)
		her.girl.hold_thing(_own_cup()))
	_rest.rose.connect(func(_seat_: int) -> void:
		her.girl.hold_thing(null)
		her.girl.pose_as(Callable(), 0.25))
	room.solid_round(0.36, 0.32, in_room().origin)
	for k in 3:
		room.solid_round(0.17, 0.35, in_room(Transform3D(Basis(), _seat(k))).origin)
	shades(Vector2(1.15, 1.15), Vector3(0.0, 0.0, 0.0))


static func _seat(k: int) -> Vector3:
	var a: float = [PI, -PI * 0.5, 0.0][k]
	return Vector3(cos(a) * 0.52, 0.0, sin(a) * 0.50)


static func _facing(k: int) -> float:
	return [-PI * 0.5, PI, PI * 0.5][k]


static func _cup_at(k: int) -> Vector3:
	return _seat(k) * 0.52 + Vector3(0.0, 0.322, 0.0)


func _own_cup() -> Node3D:
	return in_hand(_paint_cup.bind(3), Transform3D(Basis(), Vector3(0.0, -0.030, -0.035)))


func _drink() -> void:
	if _sip > 2.2:
		_sip = 0.0
		Sfx.play("gulp", -18.0, 1.3)


func _tea_time(t: float, _girl: Node3D) -> Dictionary:
	var up := smoothstep(0.0, 0.5, _sip) * (1.0 - smoothstep(1.4, 2.0, _sip))
	return {"pose": [1.44, 1.44, 1.05, 1.05, 0.45, 0.72 + 0.72 * up, 0.12, 0.10 - 0.36 * up, 0.55, 0.95 + 0.45 * up, 0.06, 0.02 + 0.05 * up], "up": -0.29, "turn": Vector3.ZERO,
			"head": Vector3(0.16 * up, (0.45 * sin(t * 0.7)) * (1.0 - up), 0.0), "eyes": 0.9 * up, "laugh": _sip > 2.0 and _sip < 4.0, "tail": 0.5}


func _process(delta: float) -> void:
	_time += delta
	var before := _sip
	_sip += delta
	for k in 3:
		var own := _sip - 0.35 - 0.22 * k
		var up := smoothstep(0.0, 0.45, own) * (1.0 - smoothstep(1.2, 1.7, own))
		_guests[k].rotation = Vector3(0.06 * up + 0.012 * sin(_time * 1.1 + k), _facing(k), 0.02 * sin(_time * 0.8 + k * 2.0))
		var to := _seat(k) * 0.80 + Vector3(0.0, 0.485, 0.0)
		_cups[k].position = _cup_at(k).lerp(to, up)
		_cups[k].rotation = Vector3(0.0, _facing(k), 0.0) + Vector3(0.0, 0.0, 0.0)
	if before < 2.0 and _sip >= 2.0:
		for k in 3:
			_hearts.fling(_seat(k) + Vector3(0.0, 0.72, 0.0), 0.7)


static func paint_whole(p: Paint) -> void:
	paint_table(p)
	for k in 3:
		p.take(paint_guest.bind(k), Transform3D(Basis(Vector3.UP, _facing(k)), _seat(k)))
		p.take(_paint_cup.bind(k), Transform3D(Basis(), _cup_at(k)))


static func paint_guest(p: Paint, k: int) -> void:
	_stool(p, Vector3.ZERO, [TEAL, Pal.YELLOW, ROSE][k])
	var at := Transform3D(Basis(), Vector3(0.0, 0.215, 0.02))
	match k:
		0:
			Plush.bear(p, at, 0.40)
		1:
			Plush.bunny(p, at, 0.42)
		_:
			Plush.kitten(p, at, 0.40, {}, TEAL)


static func _stool(p: Paint, at: Vector3, seat: Array) -> void:
	for k in 3:
		var a := k * TAU / 3.0 + 0.5
		p.add(Paint.tube([at + Vector3(cos(a) * 0.130, 0.0, sin(a) * 0.130), at + Vector3(cos(a) * 0.085, 0.175, sin(a) * 0.085)], [0.012, 0.018], 7, 1), Transform3D.IDENTITY, OAK, 0.4)
	p.add(Paint.lathe([Vector2(0.0, 0.170), Vector2(0.135, 0.170), Vector2(0.148, 0.184), Vector2(0.138, 0.206), Vector2(0.080, 0.218), Vector2(0.0, 0.220)], 20), Transform3D(Basis(), at), seat, 0.5)


static func paint_table(p: Paint) -> void:
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.17, 0.0), Vector2(0.16, 0.022), Vector2(0.045, 0.045), Vector2(0.034, 0.14), Vector2(0.046, 0.24), Vector2(0.10, 0.285), Vector2(0.0, 0.285)], 20), Transform3D.IDENTITY, OAK, 0.6)
	p.add(Paint.lathe([Vector2(0.0, 0.285), Vector2(0.345, 0.285), Vector2(0.360, 0.300), Vector2(0.345, 0.316), Vector2(0.0, 0.317)], 34), Transform3D.IDENTITY, CREAM, 0.6)
	p.add(Paint.plate(Paint.round_edge(0.275, 90, 15, 0.014), 0.006, 0.002), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.320, 0.0)), ROSE)
	_stool(p, Vector3(0.0, 0.0, 0.50), Join.VELVET)
	# The pot with a cat's ears, a cake on a high dish.
	var pot := Transform3D(Basis(Vector3.UP, 0.5), Vector3(-0.055, 0.322, 0.03))
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.038, 0.0), Vector2(0.062, 0.030), Vector2(0.060, 0.064), Vector2(0.034, 0.088), Vector2(0.0, 0.094)], 20), pot, TEAL)
	p.add(Paint.ball(0.010, 8, 5), pot * Transform3D(Basis(), Vector3(0.0, 0.100, 0.0)), GOLD)
	p.add(Paint.tube([Vector3(0.050, 0.030, 0.0), Vector3(0.082, 0.045, 0.0), Vector3(0.092, 0.078, 0.0)], [0.014, 0.010, 0.008], 8, 3), pot, TEAL)
	p.add(Paint.tube([Vector3(-0.045, 0.070, 0.0), Vector3(-0.092, 0.072, 0.0), Vector3(-0.092, 0.030, 0.0), Vector3(-0.056, 0.024, 0.0)], 0.007, 7, 4), pot, TEAL)
	for side: float in [-1.0, 1.0]:
		p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.015, 0.0), Vector2(0.0, 0.028)], 8), pot * Transform3D(Basis(Vector3.RIGHT, side * 0.35), Vector3(0.0, 0.078, side * 0.030)), TEAL)
	var cake := Vector3(0.090, 0.322, -0.035)
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.034, 0.0), Vector2(0.010, 0.012), Vector2(0.010, 0.040), Vector2(0.074, 0.050), Vector2(0.076, 0.056), Vector2(0.0, 0.054)], 20), Transform3D(Basis(), cake), Pal.WHITE)
	p.add(Paint.drum(0.056, 0.054, 0.046, 20, 0.010), Transform3D(Basis(), cake + Vector3(0.0, 0.055, 0.0)), Pal.CLOTH["BLUSH"])
	for k in 6:
		var a := k * TAU / 6.0
		p.add(Paint.ball(0.012, 8, 5), Transform3D(Basis(), cake + Vector3(cos(a) * 0.038, 0.106, sin(a) * 0.038)), Pal.WHITE if k % 2 == 0 else Join.VELVET)


static func _paint_cup(p: Paint, k: int) -> void:
	var paints: Array = [Pal.CLOTH["SKY"], CREAM, Pal.YELLOW, Join.VELVET][k]
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.018, 0.0), Vector2(0.030, 0.014), Vector2(0.034, 0.042), Vector2(0.030, 0.042), Vector2(0.026, 0.030), Vector2(0.0, 0.030)], 16), Transform3D.IDENTITY, paints)
	p.add(Paint.lathe([Vector2(0.0, 0.033), Vector2(0.029, 0.033), Vector2(0.0, 0.0335)], 14), Transform3D.IDENTITY, [Color("b9763f"), Color("8c5430")])
	p.add(Paint.tube([Vector3(0.031, 0.034, 0.0), Vector3(0.050, 0.032, 0.0), Vector3(0.048, 0.014, 0.0), Vector3(0.027, 0.011, 0.0)], 0.004, 6, 3), Transform3D.IDENTITY, paints)
