extends Node3D
## The five cases of the treasures in the kokoelmahuone, one for each family of treasures.gd: two places side by side,
## four over each other. What she has found lies on its cushion; what is still in the ground has left a hollow of its
## own shape in the velvet. When a family is whole, the picture over its case is of gold and little lamps are lit.
##
##     cases.place_of("king_cup") -> Transform3D     where its foot is, in the frame of this node (+Z into the room)
##     cases.take_out("king")                        those eight become things of their own that can be moved (ui_cases.gd)
##     cases.held["king_cup"]                        ...each of them: a Node3D whose origin is the middle of the treasure
##     cases.put_back()                              and they are one still picture again
##
## kokoelmahuone.gd builds it and calls show_found() when there is something new.

const Pal := preload("res://scripts/pal.gd")
const Paint := preload("res://scripts/home/paint.gd")
const Join := preload("res://scripts/home/joinery.gd")
const Treasures := preload("res://scripts/treasures.gd")
const Shapes := preload("res://scripts/home/goods/treasure_shapes.gd")

const ORDER := ["forest", "toys", "king", "sea", "space"]
## From the middle of one case to the next; its inside; the lowest shelf, and from one shelf to the next.
const APART := 0.632
const INSIDE := 0.560
const LOW := 0.605
const STEP := 0.372
const ACROSS := 0.137
const TOP := LOW + STEP * 4.0
const DEEP := 0.30
const WIDE := APART * 5.0
const WOOD := [Color("9a643f"), Color("6b432f")]
const PALE := [Color("c9955f"), Color("966642")]
const GOLD := [Color("f3c04a"), Color("c1852c")]
## The velvet of each: calmer than the colours of the family, so that the treasures shine on it.
const VELVET := {
	"king": [Color("ab2c3c"), Color("7c2034")],
	"space": [Color("6a5c9e"), Color("48406f")],
	"toys": [Color("d58a3a"), Color("a5632b")],
	"sea": [Color("3f8a9c"), Color("2c6478")],
	"forest": [Color("4f8357"), Color("375f46")],
}

var room
var held := {}

var _lying := {}         # family -> the still picture of what lies there
var _shown := {}         # family -> the ids it was painted with
var _out := ""


# ------------------------------------------------------------ the cases themselves

static func middle_of(family: String) -> float:
	return (ORDER.find(family) - 2) * APART


## The foot of a treasure on its cushion.
static func place_of(id: String) -> Transform3D:
	var family := Treasures.family_of(id)
	var k := Treasures.ids(family).find(id)
	return Transform3D(Basis(), Vector3(middle_of(family) + ACROSS * (1.0 if k % 2 == 1 else -1.0), LOW + STEP * (3 - k / 2) + 0.030, 0.165))


## The wood, the velvet and the shelves. `at`: the middle of the wall at the floor.
static func build(paint: Paint, at: Transform3D) -> void:
	Join.cupboard(paint, at, WIDE + 0.04, 0.56, 0.38, 5, PALE, WOOD, true, true)
	for family: String in ORDER:
		var x := middle_of(family)
		var velvet: Array = VELVET[family]
		var king := family == "king"
		paint.add(Paint.block(Vector3(INSIDE + 0.02, TOP - LOW + 0.02, 0.020), 0.003), at * Transform3D(Basis(), Vector3(x, (LOW + TOP) * 0.5, 0.012)), velvet)
		for k in 5:
			var up := LOW + k * STEP
			paint.add(Paint.block(Vector3(INSIDE + 0.02, 0.022, DEEP - 0.01), 0.006), at * Transform3D(Basis(), Vector3(x, up - 0.011, DEEP * 0.5)), PALE if king else WOOD, 0.8)
			if k < 4:
				# A thin lip of brass, so that nothing rolls off.
				paint.add(Paint.tube([at * Vector3(x - INSIDE * 0.5, up + 0.014, DEEP - 0.012), at * Vector3(x + INSIDE * 0.5, up + 0.014, DEEP - 0.012)], 0.0055, 5, 1), Transform3D.IDENTITY, Join.BRASS)
		# Its cornice, a step further out for the king.
		var out := 0.05 if king else 0.02
		paint.add(Paint.block(Vector3(APART + (0.05 if king else -0.012), 0.050, DEEP + out + 0.03), 0.014), at * Transform3D(Basis(), Vector3(x, TOP + 0.026, (DEEP + out + 0.03) * 0.5)), PALE if king else WOOD, 0.8)
		paint.add(Paint.block(Vector3(APART - (0.0 if king else 0.045), 0.022, DEEP + out), 0.007), at * Transform3D(Basis(), Vector3(x, TOP - 0.012, (DEEP + out) * 0.5)), velvet)
	for k in 6:
		# The posts: turned, with a foot and a knob.
		var x := (k - 2.5) * APART
		paint.add(Paint.block(Vector3(0.050, TOP - LOW + 0.05, DEEP - 0.02), 0.010), at * Transform3D(Basis(), Vector3(x, (LOW + TOP) * 0.5, (DEEP - 0.02) * 0.5)), WOOD, 0.7)
		var tall := TOP - LOW - 0.02
		paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.036, 0.0), Vector2(0.036, 0.05), Vector2(0.024, 0.07), Vector2(0.028, 0.10), Vector2(0.021, 0.14), Vector2(0.026, tall * 0.5), Vector2(0.021, tall - 0.14),
			Vector2(0.028, tall - 0.10), Vector2(0.024, tall - 0.07), Vector2(0.036, tall - 0.05), Vector2(0.036, tall), Vector2(0.0, tall)], 10), at * Transform3D(Basis(), Vector3(x, LOW, DEEP - 0.012)), PALE, 0.4)
		if k in [0, 5]:
			paint.add(Paint.ball(0.036, 10, 7), at * Transform3D(Basis(), Vector3(x, TOP + 0.082, DEEP - 0.03)), Join.BRASS)


# ------------------------------------------------------------ what lies in them

## Paints those cases anew where something has come. (`rest`: called between them, for a pause.)
func show_found(rest := Callable()) -> void:
	if _out != "":
		put_back()
	for family: String in ORDER:
		var found := Treasures.found(family)
		if _shown.get(family) == found:
			continue
		_shown[family] = found
		if _lying.has(family):
			_lying[family].queue_free()
		room.paint.group = 0
		_lying[family] = room.part(_paint_case.bind(family, found, Treasures.is_full(family)), Transform3D.IDENTITY, self)
		for id: String in found:
			_glass_of(id, _lying[family])
		if rest.is_valid():
			await rest.call()


func _paint_case(p: Paint, family: String, found: Array, full: bool) -> void:
	p.group = 0
	_crest(p, family, full)
	var velvet: Array = VELVET[family]
	for id: String in Treasures.ids(family):
		var at := place_of(id)
		var on := at * Transform3D(Basis(), Vector3(0.0, -0.030, 0.0))
		# A cushion, with a soft dent where nothing has lain yet.
		p.add(Paint.cushion(Vector3(0.226, 0.030, 0.205), 0.010, 0.012, 4), on * Transform3D(Basis(), Vector3(0.0, 0.015, 0.0)), Paint.tone(velvet, 0.20))
		if id in found:
			_lay(p, id, at)
			continue
		p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.060, 0.0), Vector2(0.076, 0.0012), Vector2(0.0, 0.0012)], 18), on * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.72)), Vector3(0.0, 0.0305, 0.0)), Paint.tone(velvet, -0.02))
		# The hollow in the velvet behind it: dark above, where its edge throws a shadow, and a light rim below.
		var wall := Transform3D(Basis(), Vector3(at.origin.x, at.origin.y + 0.012, 0.0))
		for line: Array in Shapes.SHAPES[id][5]:
			var edge := []
			for i in range(0, line.size(), 2):
				edge.append(Vector2(line[i], line[i + 1]))
			p.add(Paint.plate(edge, 0.003, 0.001), wall * Transform3D(Basis(), Vector3(0.0016, -0.0050, 0.0225)), Paint.tone(velvet, 0.26))
			p.add(Paint.plate(edge, 0.003, 0.001), wall * Transform3D(Basis(), Vector3(0.0, 0.0, 0.0245)), Paint.tone(velvet, -0.34))


static func _model_at(id: String) -> Transform3D:
	var how: Array = Shapes.SHAPES[id]
	return Transform3D(Basis().scaled(Vector3.ONE * float(how[0])), Vector3(-float(how[1]), -float(how[2]), -float(how[3])) * float(how[0])) * Transform3D(Basis(Vector3.UP, Shapes.TURN), Vector3.ZERO)


func _lay(p: Paint, id: String, at: Transform3D) -> void:
	var model := Treasures.make(id)
	# (Glass would be a hard shell in one skin with the rest: it is drawn for itself, see _glass_of.)
	for it: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if it.material_override is ShaderMaterial and it.material_override.shader == Treasures.GLASS:
			it.visible = false
	p.pour(model, at * _model_at(id))


## The glass of those few that have some.
func _glass_of(id: String, parent: Node3D) -> void:
	if not id in ["space_star_jar", "sea_bottle_ship", "forest_lantern"]:
		return
	var model := Treasures.make(id)
	model.transform = place_of(id) * _model_at(id)
	parent.add_child(model)
	for it: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		it.layers = 1 << room.layer_bit()
		it.visible = it.material_override is ShaderMaterial and it.material_override.shader == Treasures.GLASS


## The picture over a case.
static func _crest(p: Paint, family: String, full: bool) -> void:
	var at := Transform3D(Basis(), Vector3(middle_of(family), TOP + 0.050, DEEP - 0.02))
	var plate := func(line: Array, x: float, y: float, colors: Array, up: int, turn := 0.0) -> void:
		p.add(Paint.plate(line, 0.022, 0.006), at * Transform3D(Basis(Vector3.BACK, turn), Vector3(x, y, up * 0.012)), colors)
	var velvet: Array = VELVET[family]
	var board: Array = GOLD if full else (PALE if family == "king" else WOOD)
	var bright: Array = GOLD if full else Join.BRASS
	match family:
		"king":
			# A high arch with a crown.
			plate.call(_arch(0.30, 0.13, 0.33, 14), 0.0, 0.0, board, 0)
			plate.call(_arch(0.262, 0.115, 0.29, 14), 0.0, 0.012, velvet, 1)
			plate.call([Vector2(-0.105, 0.0), Vector2(0.105, 0.0), Vector2(0.140, 0.130), Vector2(0.070, 0.075), Vector2(0.0, 0.165), Vector2(-0.070, 0.075), Vector2(-0.140, 0.130)], 0.0, 0.088, bright, 2)
			plate.call(Paint.round_rect(0.23, 0.032, 0.012), 0.0, 0.080, Paint.tone(bright, 0.12), 3)
			for k in 3:
				plate.call(Paint.round_edge(0.019, 12), (k - 1) * 0.140, 0.222 if k != 1 else 0.262, [Pal.RED, Pal.CREAM, Pal.RED][k], 3)
				plate.call(Paint.round_edge(0.013, 10), (k - 1) * 0.062, 0.125, [Pal.CLOTH["SKY"], Pal.RED, Pal.LEAF][k], 3)
		"space":
			# Night, with the moon and a planet.
			plate.call(_arch(0.275, 0.05, 0.255, 14), 0.0, 0.0, board, 0)
			plate.call(_arch(0.240, 0.035, 0.222, 14), 0.0, 0.012, [Color("3b3a66"), Color("2a294a")], 1)
			var moon := []
			for k in 11:
				moon.append(Vector2.from_angle(lerpf(0.9, TAU - 0.9, k / 10.0)) * 0.070)
			for k in 7:
				moon.append(Vector2(0.040, 0.0) + Vector2.from_angle(lerpf(TAU - 1.55, 1.55, k / 6.0)) * 0.050)
			plate.call(moon, -0.062, 0.120, bright, 2, 0.35)
			plate.call(Paint.round_edge(0.038, 16), 0.098, 0.105, [Color("f08a6a"), Color("bd5b5e")], 2)
			plate.call(Paint.round_rect(0.130, 0.013, 0.006), 0.098, 0.105, bright, 3, 0.45)
			for k in 3:
				plate.call(Paint.star(5, 0.020, 0.009), [0.035, -0.150, 0.165][k], [0.180, 0.055, 0.045][k], [Color("ffe9a6"), Color("d9b368")], 2, k * 0.6)
		"toys":
			# The gable of a doll's house, with a ball.
			plate.call([Vector2(-0.285, 0.0), Vector2(0.285, 0.0), Vector2(0.285, 0.055), Vector2(0.0, 0.268), Vector2(-0.285, 0.055)], 0.0, 0.0, board, 0)
			plate.call([Vector2(-0.245, 0.016), Vector2(0.245, 0.016), Vector2(0.245, 0.042), Vector2(0.0, 0.222), Vector2(-0.245, 0.042)], 0.0, 0.0, Paint.tone(velvet, 0.10), 1)
			plate.call(Paint.round_edge(0.070, 22), 0.0, 0.098, Pal.WHITE, 2)
			for k in 3:
				var wedge := [Vector2.ZERO]
				for j in 5:
					wedge.append(Vector2.from_angle(k * TAU / 3.0 + j * 0.26) * 0.066)
				plate.call(wedge, 0.0, 0.098, [Pal.RED, Pal.CLOTH["SKY"], Pal.YELLOW][k], 3, 0.3)
			plate.call(Paint.round_edge(0.014, 10), 0.0, 0.098, Pal.WHITE, 4)
			for side: float in [-1.0, 1.0]:
				plate.call(Paint.heart(0.052), side * 0.140, 0.046, Pal.RED, 2)
				p.add(Paint.ball(0.024, 10, 7), at * Transform3D(Basis(), Vector3(side * 0.278, 0.074, 0.0)), bright)
			p.add(Paint.ball(0.028, 10, 7), at * Transform3D(Basis(), Vector3(0.0, 0.288, 0.0)), bright)
		"sea":
			# A scallop shell over two waves.
			var fan := [Vector2(-0.030, 0.0)]
			for k in 7:
				for j in 4:
					var a := PI - (k + (j + 0.5) / 4.0) * PI / 7.0
					fan.append(Vector2(cos(a) * 1.12, 0.10 + sin(a)) * (0.190 + 0.020 * sin((j + 0.5) / 4.0 * PI)))
			fan.append(Vector2(0.030, 0.0))
			plate.call(fan, 0.0, 0.024, GOLD if full else [Color("f6c9b4"), Color("d2958c")], 0)
			for k in 6:
				var a := PI - (k + 1) * PI / 7.0
				p.add(Paint.tube([at * Vector3(cos(a) * 0.03, 0.036, 0.013), at * Vector3(cos(a) * 0.200, 0.043 + sin(a) * 0.178, 0.013)], [0.003, 0.006], 5, 1), Transform3D.IDENTITY, [Color("c98a35"), Color("9a6428")] if full else [Color("dd9c90"), Color("b47470")])
			for row in 2:
				var wave := [Vector2(-0.290 + row * 0.016, 0.0)]
				for k in 21:
					var x := lerpf(-0.290 + row * 0.016, 0.290 - row * 0.016, k / 20.0)
					wave.append(Vector2(x, 0.052 - row * 0.020 + 0.016 * absf(sin(x * 27.0 + row * 1.3))))
				wave.append(Vector2(0.290 - row * 0.016, 0.0))
				plate.call(wave, 0.0, 0.0, [[Color("6fbcc8"), Color("4691a4")], [Color("4b9bb0"), Color("337589")]][row], 1 + row)
			p.add(Paint.ball(0.030, 12, 8), at * Transform3D(Basis(), Vector3(0.0, 0.054, 0.030)), [Color("fff6ea"), Color("d9c6c6")])
		"forest":
			# Leaves, and mushrooms among them.
			var green: Array = [Color("6d9c52"), Color("4a7446")]
			for k in 9:
				var x := (k - 4) * 0.066
				var up := 0.062 + 0.085 * cos((k - 4) / 4.0 * 1.35)
				plate.call(_leaf(0.105), x * 0.80, up * 0.62, GOLD if full else Paint.tone(green, [0.0, 0.14, -0.10][k % 3]), k % 2, -(k - 4) * 0.30)
			plate.call(_arch(0.285, 0.022, 0.085, 10), 0.0, 0.0, board, 1)
			for k in 3:
				var x: float = [0.0, -0.105, 0.110][k]
				var big: float = [1.0, 0.62, 0.72][k]
				plate.call([Vector2(-0.026, 0.0) * big, Vector2(0.026, 0.0) * big, Vector2(0.020, 0.100) * big, Vector2(-0.020, 0.100) * big], x, 0.020, Pal.CREAM, 2)
				var cap := []
				for j in 11:
					var a := PI - j * PI / 10.0
					cap.append(Vector2(cos(a) * 0.075, sin(a) * 0.078) * big)
				plate.call(cap, x, 0.020 + 0.088 * big, Pal.RED if k != 1 else [Color("d9975a"), Color("a86c42")], 3)
				if k != 1:
					for j in 3:
						plate.call(Paint.round_edge([0.011, 0.014, 0.010][j] * big, 9), x + (j - 1) * 0.036 * big, 0.020 + (0.088 + [0.020, 0.046, 0.022][j]) * big, Pal.WHITE, 4)
	# Little lamps along the cornice: they are lit when all eight are there.
	for k in 5:
		p.add(Paint.ball(0.0135, 8, 6), at * Transform3D(Basis(), Vector3((k - 2) * 0.118, -0.050, 0.058 + (0.035 if family == "king" else 0.0))), [Color("fff0b0")] if full else [Color("cdb48a"), Color("a0845f")])


## The outline of an arch: half as wide as `half`, straight up to `low`, its top at `high`.
static func _arch(half: float, low: float, high: float, steps: int) -> Array:
	var out := [Vector2(-half, 0.0), Vector2(half, 0.0)]
	for k in steps + 1:
		var a := PI * k / steps
		out.append(Vector2(cos(a) * half, low + sin(a) * (high - low)))
	return out


static func _leaf(tall: float) -> Array:
	var out := []
	for k in 12:
		var a := k * TAU / 12.0
		out.append(Vector2(sin(a) * tall * 0.36 * (1.0 - 0.45 * maxf(cos(a), 0.0)), tall * 0.5 + cos(a) * tall * 0.5))
	return out


# ------------------------------------------------------------ out of the case

## The treasures of this family become things of their own. `held[id]` has its origin in the middle of the treasure.
func take_out(family: String) -> void:
	if _out == family:
		return
	put_back()
	_out = family
	var found := Treasures.found(family)
	if found.is_empty():
		return
	_lying[family].visible = false
	_lying["bare"] = room.part(_paint_case.bind(family, [], Treasures.is_full(family)), Transform3D.IDENTITY, self)
	for id: String in found:
		var one := Node3D.new()
		var high: float = Shapes.SHAPES[id][4]
		one.transform = place_of(id) * Transform3D(Basis(), Vector3(0.0, high * 0.5, 0.0))
		one.set_meta("home", one.transform)
		add_child(one)
		var model := Treasures.make(id)
		model.transform = Transform3D(Basis(), Vector3(0.0, -high * 0.5, 0.0)) * _model_at(id)
		one.add_child(model)
		for it: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			it.layers = 1 << room.layer_bit()
		held[id] = one


func put_back() -> void:
	if _out == "":
		return
	if _lying.has("bare"):
		_lying["bare"].queue_free()
		_lying.erase("bare")
	for one: Node3D in held.values():
		one.queue_free()
	held.clear()
	_lying[_out].visible = true
	_out = ""
