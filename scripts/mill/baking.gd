extends "res://scripts/farm/work.gd"
## Baking at the table of the mill, as a game of doing. She chooses what to bake from five that lie on the table (left
## and right, □), stirs the bowl (□, or round and round with the stick), rolls the dough, and then lays every berry
## herself, where she wants it. Into the oven, a cloud, ping: golden, and just as she made it. Two for her bag, and what
## she made stays on the table until the next one. What is missing from her bag Jauho lends without a word.
##
## This node stands on the floor in the middle of the table; she is on its +Z side, between the table and the oven.

const Painted := preload("res://scripts/painted.gd")
const TableSet := preload("res://scripts/mill/table_set.gd")
const Treats := preload("res://scripts/treat_models.gd")
const Items := preload("res://scripts/items.gd")

const TOP := 0.45
const WORK := Vector3(0.0, 0.473, 0.06)
const STANDS := Vector3(0.0, 0.0, 0.66)
const AT_OVEN := Vector3(0.60, 0.0, 1.13)
const MOUTH := Vector3(0.60, 0.70, 1.80)
const STIRS := 8
const ROLLS := 5
const MOST := 9

const DOUGH := [Color("fbe9c8"), Color("d9bb92")]
const CREAM := [Color("fffaf0"), Color("e2d4c4")]
const GOLD := [Color("e3a552"), Color("ad6b38")]
const WOOD := [Color("d2a271"), Color("9a6c49")]
const PEARL := [Color("ffffff"), Color("ddd5dc")]
const BLUE := [Color("5f6cb0"), Color("3b437a")]
const ORANGE := [Color("f08a3c"), Color("c25c2a")]
const RED := [Color("dc5342"), Color("9c3335")]
const OLIVE := [Color("4d4a55"), Color("302d3a")]
const LEAF := [Color("7fb257"), Color("4f8447")]

## What can be baked: what goes into the bowl, how wide it is, and what is laid on it.
const BAKES := {
	"bun": {"needs": ["flour", "milk", "egg"], "wide": 0.16, "lay": "Laita rae"},
	"cinnamon_bun": {"needs": ["flour", "milk", "egg"], "wide": 0.16, "lay": "Laita rae"},
	"blueberry_pie": {"needs": ["flour", "egg", "blueberry"], "wide": 0.20, "lay": "Laita marja"},
	"carrot_cake": {"needs": ["flour", "egg", "carrot"], "wide": 0.18, "lay": "Laita porkkana"},
	"pizza": {"needs": ["flour", "milk", "pea"], "wide": 0.22, "lay": "Laita täyte"},
}
const ORDER := ["bun", "cinnamon_bun", "blueberry_pie", "carrot_cake", "pizza"]
const TINT := {"flour": [Color("fffaf0"), Color("ddd0c0")], "milk": [Color("fffdf2"), Color("dfe0e6")], "egg": [Color("f6cf5e"), Color("d19a3c")], "blueberry": BLUE, "carrot": ORANGE, "pea": RED}

static var last := 0

var mill: Node3D
var stage := ""       # choose, stir, roll, lay, oven, show
var _clock := 0.0
var _picked := 0
var _samples: Array[Node3D] = []
var _bowl: Node3D
var _spoon: Node3D
var _mix: Node3D
var _pin: Node3D
var _tray: Node3D        # what is being made: `raw` and `done` are its two looks
var _raw: Node3D
var _done: Node3D
var _next_bit: Node3D
var _set: Node3D          # the things round the dough
var _count := 0
var _wound := 0.0       # how far the spoon has gone, and where it is going
var _wind := 0.0
var _way := Vector2.ZERO
var _cursor := Vector2.ZERO
var _held := false
var _stick_was := 0.0
var _long := 0.5
var _puff := 0.0


func _ready() -> void:
	add_to_group("interactable")
	_set = TableSet.new()
	_set.position.y = TOP
	add_child(_set)


func reach_distance(from: Vector3) -> float:
	if busy:
		return -1.0
	var at := to_local(from)
	if absf(at.y - 0.1) > 0.8:
		return INF
	var away := Vector2(maxf(0.0, absf(at.x) - 0.85), maxf(0.0, absf(at.z) - 0.42)).length()
	return away if away < 0.8 else INF


func prompt() -> String:
	if not busy:
		return "[E]  Leivo"
	match stage:
		"choose": return "[E]  " + str(Items.ITEMS[ORDER[_picked]]["name"])
		"stir": return "[E]  Sekoita" if _count < 3 else ""
		"roll": return "[E]  Kauli" if _count < 2 else ""
		"lay": return "[E]  " + str(BAKES[ORDER[_picked]]["lay"]) if _count < 3 else ""
	return ""


func interact(_who: Node) -> void:
	if not busy:
		begin()
		_long = walk_time(STANDS) + 0.25
		_stage("come")
		if is_instance_valid(_tray):
			_tray.queue_free()
		_picked = last
		_show_again(1.2)
		return
	if _clock < 0.12:
		return
	match stage:
		"choose":
			last = _picked
			_begin_bowl()
		"stir":
			_wind += TAU * 0.8
			_stirred()
		"roll": _rolled()
		"lay": _lay()


func _stage(called: String) -> void:
	stage = called
	_clock = 0.0
	_count = 0


## The camera's place changes with the stage: softly, by moving what it is asked for.
func _show_again(seconds: float) -> void:
	show_round(func() -> Array:
		match stage:
			"oven": return [Vector3(0.45, 0.0, 1.1), 306.0, 2.0, 1.15, Vector3(0.05, 0.55, 0.2)]
			"roll", "lay": return [Vector3(0.0, 0.0, WORK.z), 0.0, 0.60, 1.18, Vector3(0.0, 0.52, 0.10)]
		return [Vector3.ZERO, 0.0, 1.38, 1.18, Vector3(0.0, 0.52, 0.16)], seconds)


# ------------------------------------------------------------ each frame

func _act(delta: float) -> void:
	_clock += delta
	var here := Transform3D(Basis.IDENTITY, STANDS)
	if stage == "come":
		# Round the end of the table, not through it.
		if _from.origin.z < 0.3:
			var corner := Vector3(1.15 * (1.0 if _from.origin.x > 0.0 else -1.0), 0.0, 0.15)
			var k := clampf(_clock / (_long * 1.5), 0.0, 1.0)
			var was := seat.position
			seat.position = _from.origin.lerp(corner, k * 2.0) if k < 0.5 else corner.lerp(STANDS, k * 2.0 - 1.0)
			step_along(was, here.basis, k, delta)
			if k >= 1.0:
				_choose()
		else:
			walk_to(here, _clock / _long, delta)
			if _clock >= _long:
				_choose()
		return
	if stage != "oven":
		seat.transform = seat.transform.interpolate_with(here, 1.0 - exp(-10.0 * delta))
	var stick := Vector2.ZERO
	if not Game.input_blocked():
		stick = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		if Input.is_action_just_pressed("jump") and stage in ["choose", "stir", "roll"]:
			let_go(global_basis * Vector3(0.0, 0.0, 0.2))
			return
	match stage:
		"choose": _choosing(delta, stick)
		"stir": _stirring(delta, stick)
		"roll": _rolling(delta)
		"lay": _laying(delta, stick)
		"oven": _baking(delta)
		"show": _showing_it()


func _choose() -> void:
	_stage("choose")
	_set.visible = false
	for i in ORDER.size():
		var it := Treats.stand(ORDER[i])
		add_child(it)
		it.position = Vector3(lerpf(0.64, -0.64, i / 4.0), TOP, -0.14)
		it.rotation.y = PI
		_samples.append(it)
	Sfx.play("pop", -10.0)


func _choosing(delta: float, stick: Vector2) -> void:
	var way := 0
	if absf(stick.x) > 0.5 and _stick_was <= 0.5:
		way = 1 if stick.x > 0.0 else -1
	_stick_was = absf(stick.x)
	if way != 0:
		_picked = posmod(_picked + way, ORDER.size())
		Sfx.play("blip", -10.0, 0.9 + 0.08 * _picked)
	for i in _samples.size():
		var mine := i == _picked
		var it := _samples[i]
		it.position.y = lerpf(it.position.y, TOP + (0.10 + 0.012 * sin(time * 4.0) if mine else 0.0), 1.0 - exp(-12.0 * delta))
		it.scale = it.scale.lerp(Vector3.ONE * (1.7 if mine else 1.15), 1.0 - exp(-12.0 * delta))
		if mine:
			it.rotation.y += delta * 0.9
	var x := _samples[_picked].position.x
	body.want([0.0, 0.0, 0.03, 0.03, 0.9, 0.9, 0.15, 0.15, 0.6, 0.6, 0.04, -0.10])
	hold(1.0 if x > 0.0 else -1.0, Vector3(clampf(x, -0.34, 0.34), TOP + 0.03, 0.22))
	body.head_goal = Vector3(-0.25, -x * 0.5, 0.0)


# ------------------------------------------------------------ the bowl

func _painted(make: Callable) -> Node3D:
	var p := Painted.new()
	make.call(p)
	var it := p.shown(true)
	add_child(it)
	return it


func _begin_bowl() -> void:
	for it in _samples:
		it.queue_free()
	_samples.clear()
	_stage("stir")
	_wound = 0.0
	_wind = 0.0
	Sfx.play("page", -10.0)
	_set.visible = true
	_set.fill(_bit, ORDER[_picked])
	_bowl = _painted(func(p: Painted) -> void:
		p.add(Painted.lathe([Vector2(0.09, 0.0), Vector2(0.10, 0.015), Vector2(0.17, 0.07), Vector2(0.205, 0.145), Vector2(0.215, 0.15), Vector2(0.20, 0.14), Vector2(0.16, 0.075), Vector2(0.0, 0.045)], 22), Transform3D.IDENTITY, [Color("7fa9c4"), Color("4f7596")])
		p.add(Painted.lathe([Vector2(0.183, 0.088), Vector2(0.196, 0.094), Vector2(0.199, 0.112), Vector2(0.196, 0.114)], 22), Transform3D.IDENTITY, CREAM))
	_bowl.position = WORK
	_mix = _painted(func(p: Painted) -> void: p.add(Painted.lathe([Vector2(0.155, 0.0), Vector2(0.15, 0.022), Vector2(0.08, 0.030), Vector2(0.0, 0.022)], 16), Transform3D.IDENTITY, DOUGH))
	_mix.position = WORK + Vector3(0.0, 0.055, 0.0)
	_mix.scale = Vector3.ONE * 0.3
	_spoon = _painted(func(p: Painted) -> void:
		p.add(Painted.tube([Vector3(0.0, 0.0, 0.0), Vector3(0.0, 0.34, 0.0)], 0.011, 7, 1), Transform3D.IDENTITY, WOOD)
		p.add(Painted.ball(0.032, 9, 6), Transform3D(Basis.from_scale(Vector3(1.0, 1.3, 0.5)), Vector3.ZERO), WOOD))
	var needs: Array = BAKES[ORDER[_picked]]["needs"]
	for i in needs.size():
		if Game.count(needs[i]) > 0:
			Game.counts[needs[i]] = Game.count(needs[i]) - 1
		get_tree().create_timer(0.25 + 0.38 * i).timeout.connect(_pour.bind(needs[i], i))


## Something goes into the bowl.
func _pour(what: String, i: int) -> void:
	if not busy or not is_instance_valid(_bowl):
		return
	var tint: Array = TINT[what]
	for k in 6:
		var it := _painted(func(p: Painted) -> void: p.add(Painted.ball(0.028 if what != "flour" else 0.036, 8, 5), Transform3D.IDENTITY, tint))
		it.position = Vector3((0.45 - 0.45 * i) + randf_range(-0.05, 0.05), TOP + 0.38 + 0.05 * k, 0.0)
		fly(it, WORK + Vector3(randf_range(-0.07, 0.07), 0.09, randf_range(-0.07, 0.07)), 0.05, 0.30 + 0.04 * k, it.queue_free)
	Sfx.play("plop", -9.0, 0.9 + 0.15 * i)
	if what == "flour":
		puff(WORK + Vector3(0.0, 0.14, 0.0), tint, 7, 0.28, 0.7)


func _stirred() -> void:
	_count += 1
	Sfx.play("wood", -14.0, 0.8 + 0.05 * _count)
	if _count >= STIRS:
		get_tree().create_timer(0.55).timeout.connect(func() -> void:
			if busy and stage == "stir":
				_begin_dough())


func _stirring(delta: float, stick: Vector2) -> void:
	# Round and round with the stick is as good as the button.
	if stick.length() > 0.6:
		if _way.length() > 0.6:
			_wind += absf(_way.angle_to(stick)) * 0.9
			_puff += absf(_way.angle_to(stick))
			if _puff > TAU * 0.8:
				_puff = 0.0
				_stirred()
	_way = stick
	_wound = lerpf(_wound, _wind, 1.0 - exp(-6.0 * delta))
	var foot := WORK + Vector3(cos(_wound) * 0.075, 0.085, sin(_wound) * 0.075)
	var head := WORK + Vector3(cos(_wound) * 0.12, 0.40, sin(_wound) * 0.09 + 0.10)
	var up := (head - foot).normalized()
	_spoon.transform = Transform3D(Basis(Vector3.RIGHT.slide(up).normalized(), up, Vector3.RIGHT.slide(up).normalized().cross(up)), foot)
	_mix.scale = _mix.scale.lerp(Vector3.ONE * lerpf(0.45, 1.0, clampf(_count / 4.0, 0.0, 1.0)), 1.0 - exp(-5.0 * delta))
	_mix.rotation.y = -_wound
	body.want([0.0, 0.0, 0.03, 0.03, null, null, 0.2, 0.2, 0.4, 0.4, 0.05, -0.16])
	hold(1.0, foot.lerp(head, 0.72))
	hold(-1.0, WORK + Vector3(-0.19, 0.12, 0.10))
	body.head_goal = Vector3(-0.32, 0.0, 0.05 * sin(_wound))
	body.laugh = _count > 5


# ------------------------------------------------------------ the dough

func _begin_dough() -> void:
	_stage("roll")
	for it: Node3D in [_bowl, _spoon]:
		fly(it, it.position + Vector3(0.95, 0.1, 0.0), 0.15, 0.4, it.queue_free)
	_mix.queue_free()
	_show_again(0.8)
	Sfx.play("plop", -6.0, 0.7)
	puff(WORK, CREAM, 9, 0.35, 0.7)
	_tray = Node3D.new()
	add_child(_tray)
	_tray.position = WORK
	_raw = Node3D.new()
	_tray.add_child(_raw)
	var p := Painted.new()
	p.add(Painted.lathe([Vector2(0.10, 0.0), Vector2(0.135, 0.03), Vector2(0.12, 0.09), Vector2(0.06, 0.13), Vector2(0.0, 0.135)], 18), Transform3D.IDENTITY, DOUGH)
	_raw.add_child(p.shown(true))
	_pin = _painted(func(q: Painted) -> void:
		q.add(Painted.tube([Vector3(-0.17, 0.0, 0.0), Vector3(0.17, 0.0, 0.0)], 0.034, 12, 1), Transform3D.IDENTITY, WOOD)
		q.add(Painted.tube([Vector3(-0.25, 0.0, 0.0), Vector3(0.25, 0.0, 0.0)], 0.014, 8, 1), Transform3D.IDENTITY, RED))
	_wound = 0.0
	_wind = 0.0


func _rolled() -> void:
	_count += 1
	_wind += 1.0
	Sfx.play("cloth", -9.0, 0.8 + 0.07 * _count)
	if _count >= ROLLS:
		get_tree().create_timer(0.5).timeout.connect(func() -> void:
			if busy and stage == "roll":
				_begin_laying())


func _rolling(delta: float) -> void:
	_wound = lerpf(_wound, _wind, 1.0 - exp(-7.0 * delta))
	var flat := clampf(_wound / ROLLS, 0.0, 1.0)
	var spread := lerpf(1.0, 1.55, flat)
	_raw.scale = Vector3(spread, lerpf(1.0, 0.28, flat), spread)
	var z := 0.12 * cos(_wound * PI)
	_pin.position = WORK + Vector3(0.0, lerpf(0.165, 0.07, flat), z)
	_pin.rotation.x = z * 28.0
	body.want([0.0, 0.0, 0.03, 0.03, null, null, 0.2, 0.2, 0.4, 0.4, 0.05, -0.16 - z * 0.4])
	for s: float in [-1.0, 1.0]:
		hold(s, _pin.position + Vector3(s * 0.21, 0.02, 0.0))
	body.head_goal = Vector3(-0.35, 0.0, 0.0)


## The thing itself, before the oven and after it.
func _form(id: String, baked: bool) -> Node3D:
	var p := Painted.new()
	var crust: Array = GOLD if baked else DOUGH
	match id:
		"bun":
			p.add(Painted.lathe([Vector2(0.13, 0.0), Vector2(0.16, 0.03), Vector2(0.145, 0.08), Vector2(0.08, 0.115), Vector2(0.0, 0.125)], 22), Transform3D.IDENTITY, crust)
		"cinnamon_bun":
			var line := []
			for i in 31:
				var a := i / 30.0 * TAU * 2.6
				var r := 0.018 + 0.125 * i / 30.0
				line.append(Vector3(cos(a) * r, 0.045 - 0.012 * i / 30.0, sin(a) * r))
			p.add(Painted.bar(line, 0.046, 0.085, Vector3.UP, 0.014), Transform3D.IDENTITY, crust)
			p.add(Painted.lathe([Vector2(0.14, 0.0), Vector2(0.14, 0.045), Vector2(0.0, 0.05)], 20), Transform3D.IDENTITY, [Color("8a5232"), Color("5f3524")])
		"blueberry_pie":
			p.add(Painted.lathe([Vector2(0.17, 0.0), Vector2(0.205, 0.05), Vector2(0.20, 0.066), Vector2(0.175, 0.052), Vector2(0.0, 0.050)], 24), Transform3D.IDENTITY, crust)
			p.add(Painted.lathe([Vector2(0.172, 0.05), Vector2(0.165, 0.060), Vector2(0.0, 0.062)], 24), Transform3D.IDENTITY, [Color("a88fc0"), Color("7a6599")] if baked else CREAM)
			for i in 18:
				var a := i * TAU / 18.0
				p.add(Painted.ball(0.019, 7, 5), Transform3D(Basis.IDENTITY, Vector3(cos(a) * 0.194, 0.060, sin(a) * 0.194)), crust)
		"carrot_cake":
			p.add(Painted.lathe([Vector2(0.175, 0.0), Vector2(0.18, 0.02), Vector2(0.18, 0.09)], 24), Transform3D.IDENTITY, [Color("d08a4c"), Color("985a35")] if baked else [Color("f3c78e"), Color("cb965f")])
			p.add(Painted.lathe([Vector2(0.186, 0.078), Vector2(0.19, 0.095), Vector2(0.175, 0.112), Vector2(0.0, 0.114)], 24), Transform3D.IDENTITY, CREAM)
		"pizza":
			p.add(Painted.lathe([Vector2(0.20, 0.0), Vector2(0.225, 0.018), Vector2(0.215, 0.040), Vector2(0.19, 0.030), Vector2(0.0, 0.026)], 24), Transform3D.IDENTITY, crust)
			p.add(Painted.lathe([Vector2(0.192, 0.028), Vector2(0.186, 0.034), Vector2(0.0, 0.035)], 24), Transform3D.IDENTITY, RED)
			for i in 11:
				var a := i * 2.4
				var r := 0.052 * sqrt(i)
				p.add(Painted.lathe([Vector2(0.045, 0.0), Vector2(0.04, 0.008), Vector2(0.0, 0.010)], 9), Transform3D(Basis.from_scale(Vector3(1.0 + 0.3 * (i % 2), 1.0, 1.0)), Vector3(cos(a) * r, 0.033, sin(a) * r)), [Color("f9d777"), Color("dba648")] if baked else [Color("fff0bd"), Color("e6cb8c")])
	return p.shown(true)


func _top_at(id: String, r: float) -> float:
	match id:
		"bun": return 0.125 * sqrt(maxf(0.05, 1.0 - pow(r / 0.17, 2.0)))
		"cinnamon_bun": return 0.088
		"blueberry_pie": return 0.064
		"carrot_cake": return 0.114
	return 0.042


## One berry, sugar pearl, little carrot or olive.
func _bit(id: String, i: int) -> Node3D:
	var p := Painted.new()
	match id:
		"blueberry_pie":
			p.add(Painted.ball(0.026, 10, 7), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.018, 0.0)), BLUE)
			p.add(Painted.lathe([Vector2(0.011, 0.0), Vector2(0.012, 0.004), Vector2(0.0, 0.002)], 6), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.042, 0.0)), OLIVE)
		"carrot_cake":
			p.add(Painted.tube([Vector3(0.0, 0.012, 0.035), Vector3(0.0, 0.014, -0.005), Vector3(0.0, 0.015, -0.032)], [0.004, 0.011, 0.014], 7, 1), Transform3D(Basis(Vector3.UP, i * 1.9), Vector3.ZERO), ORANGE)
			for s: float in [-1.0, 0.0, 1.0]:
				p.add(Painted.tube([Vector3(0.0, 0.016, -0.036), Vector3(s * 0.014, 0.026, -0.062)], [0.005, 0.003], 5, 1), Transform3D(Basis(Vector3.UP, i * 1.9), Vector3.ZERO), LEAF)
		"pizza":
			match i % 3:
				0: p.add(Painted.lathe([Vector2(0.034, 0.0), Vector2(0.034, 0.010), Vector2(0.026, 0.013), Vector2(0.0, 0.011)], 12), Transform3D.IDENTITY, [Color("f0705c"), Color("bb4643")])
				1: p.add(Painted.lathe([Vector2(0.008, 0.012), Vector2(0.010, 0.016), Vector2(0.018, 0.016), Vector2(0.021, 0.008), Vector2(0.018, 0.0)], 10), Transform3D.IDENTITY, OLIVE)
				2:
					for s: float in [-0.6, 0.6]:
						p.add(Painted.ball(0.024, 8, 5), Transform3D(Basis(Vector3.UP, s + i) * Basis.from_scale(Vector3(0.6, 0.25, 1.2)), Vector3(sin(s + i) * 0.018, 0.010, cos(s + i) * 0.018)), LEAF)
		_:
			for k in 3:
				var a := k * TAU / 3.0 + i
				p.add(Painted.ball(0.0125, 6, 4), Transform3D(Basis.IDENTITY, Vector3(cos(a) * 0.014, 0.008, sin(a) * 0.014)), PEARL)
	return p.shown(false)


# ------------------------------------------------------------ berry by berry

func _begin_laying() -> void:
	_stage("lay")
	var id: String = ORDER[_picked]
	fly(_pin, _pin.position + Vector3(0.95, 0.05, 0.0), 0.2, 0.4, _pin.queue_free)
	_raw.queue_free()
	_raw = _form(id, false)
	_done = _form(id, true)
	_done.visible = false
	_tray.add_child(_raw)
	_tray.add_child(_done)
	_raw.scale = Vector3(1.25, 0.4, 1.25)
	var spring := create_tween()
	spring.tween_property(_raw, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("pop", -6.0, 0.9)
	_cursor = Vector2.ZERO
	_new_bit()


func _new_bit() -> void:
	_next_bit = _bit(ORDER[_picked], _count)
	add_child(_next_bit)
	_next_bit.position = Vector3(-0.50, TOP + 0.10, 0.17)


func _laying(delta: float, stick: Vector2) -> void:
	var id: String = ORDER[_picked]
	var wide: float = float(BAKES[id]["wide"]) * 0.86
	# (She is seen from the front: right on the stick is her left.)
	_cursor += Vector2(-stick.x, -stick.y) * delta * 0.42
	if _cursor.length() > wide:
		_cursor = _cursor.normalized() * wide
	var over := WORK + Vector3(_cursor.x, _top_at(id, _cursor.length()) + 0.055 + 0.006 * sin(time * 5.0), _cursor.y)
	if is_instance_valid(_next_bit):
		_next_bit.position = _next_bit.position.lerp(over, 1.0 - exp(-16.0 * delta))
		hold(1.0, _next_bit.position + Vector3(0.012, 0.045, 0.030))
	body.want([0.0, 0.0, 0.03, 0.03, null, null, 0.2, 0.2, 0.4, 0.4, 0.05, -0.14])
	hold(-1.0, WORK + Vector3(-0.27, 0.02, 0.16))
	body.head_goal = Vector3(-0.32, -_cursor.x * 0.8, 0.0)
	if _count > 0 and _clock > 0.4 and not Game.input_blocked() and Input.is_action_just_pressed("jump"):
		_begin_oven()


func _lay() -> void:
	if not is_instance_valid(_next_bit) or _clock < 0.25:
		return
	var id: String = ORDER[_picked]
	var it := _next_bit
	_next_bit = null
	remove_child(it)
	_tray.add_child(it)
	it.position = Vector3(_cursor.x, _top_at(id, _cursor.length()) + 0.05, _cursor.y)
	if id == "bun":
		it.basis = Basis(Vector3(_cursor.y, 0.0, -_cursor.x).normalized() if _cursor.length() > 0.01 else Vector3.RIGHT, _cursor.length() * 5.0)
	var down := create_tween()
	down.tween_property(it, "position:y", _top_at(id, _cursor.length()) - 0.003, 0.10)
	Sfx.play("plop", -10.0, 1.1 + 0.07 * _count)
	_count += 1
	if _count >= MOST:
		get_tree().create_timer(0.45).timeout.connect(func() -> void:
			if busy and stage == "lay":
				_begin_oven())
	else:
		# The next one lies ready a little further on, so that pressing alone makes a pretty ring.
		if Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() < 0.1:
			var a := _count * TAU / (MOST - 1.0) - PI * 0.5
			_cursor = Vector2(cos(a), sin(a)) * float(BAKES[id]["wide"]) * 0.58
		_new_bit()


# ------------------------------------------------------------ the oven

func _begin_oven() -> void:
	_stage("oven")
	_from = seat.transform
	if is_instance_valid(_next_bit):
		_next_bit.queue_free()
	_show_again(1.0)


func _baking(delta: float) -> void:
	var t := _clock
	var there := Transform3D(Basis(Vector3.UP, PI), AT_OVEN)
	var inside := smoothstep(1.0, 1.4, t) * (1.0 - smoothstep(4.0, 4.35, t))
	if t < 0.9:
		walk_to(there, t / 0.9, delta)
	elif t < 4.5:
		seat.transform = seat.transform.interpolate_with(there, 1.0 - exp(-10.0 * delta))
		body.want([0.0, 0.0, 0.03, 0.03, null, null, 0.2, 0.2, 0.3, 0.3, 0.05, -0.12 * inside])
		body.head_goal = Vector3(-0.15, 0.0, 0.12 * sin(t * 3.0) * inside)
		_from = seat.transform
	else:
		walk_to(Transform3D(Basis.IDENTITY, STANDS), (t - 4.5) / 0.9, delta)
	var held := before_her(0.52, 0.30)
	var at := held.lerp(MOUTH, inside)
	if t > 5.0:
		at = held.lerp(WORK, smoothstep(5.2, 5.6, t))
	_tray.position = _tray.position.lerp(at, 1.0 - exp(-16.0 * delta))
	if inside < 0.5 and t < 5.3:
		hands(_tray.position + Vector3(0.0, 0.0, 0.0), 0.19)
	elif t < 4.2:
		# She waits with her hands behind her back, on her toes.
		body.want([0.0, 0.0, 0.03, 0.03, -0.5, -0.5, 0.1, 0.1, 0.7, 0.7, 0.05, 0.02])
		body.up_goal = 0.02 * absf(sin(t * 5.0))
	# It rises, and smells.
	var glow: Node3D = mill.glow
	if glow != null:
		glow.scale = Vector3.ONE * (1.0 + 0.9 * inside)
	_puff -= delta
	if t > 1.6 and t < 4.0 and _puff <= 0.0:
		_puff = 0.16
		var from := MOUTH + Vector3(randf_range(-0.15, 0.15), 0.25, -0.12)
		Puffs._fly(world, to_global(from), to_global(from + Vector3(randf_range(-0.2, 0.2), 0.7, -0.35)), randf_range(0.05, 0.09), Mat.pair([Color("fff6e6"), Color("eadccb")]), 1.1)
	if _count == 0 or _done.visible == false:
		if t > 2.8:
			_done.visible = true
			_raw.visible = false
	if t > 1.4 and t < 4.0:
		var rise := 1.0 + 0.10 * smoothstep(1.4, 3.6, t)
		_tray.scale = Vector3.ONE * rise
	if t > 3.8 and _held != true:
		_held = true
		Sfx.play("bell", -5.0, 1.5)
	if t > 5.6:
		_held = false
		_stage("show")
		_show_again(0.9)


func _showing_it() -> void:
	body.want([0.0, 0.0, 0.03, 0.03, 2.3, 2.3, 0.45, 0.45, 0.5, 0.5, 0.05, 0.05])
	body.head_goal = Vector3(-0.1, 0.0, 0.0)
	body.laugh = true
	_tray.rotation.y = lerpf(_tray.rotation.y, TAU, 0.05)
	if _count == 0:
		_count = 1
		Game.add(ORDER[_picked], 2)
		Game.save_game()
		Sfx.play("sparkle", -6.0, 1.1)
		puff(WORK + Vector3(0.0, 0.1, 0.0), [Color("ffe9a8"), Color("f0c564")], 9, 0.4, 0.8)
	if _clock > 1.7:
		let_go(global_basis * Vector3(0.0, 0.0, 0.2))


func _stopped() -> void:
	for it in _samples:
		it.queue_free()
	_samples.clear()
	_set.visible = true
	for it in [_bowl, _spoon, _mix, _pin, _next_bit]:
		if is_instance_valid(it):
			it.queue_free()
	if stage != "show" and is_instance_valid(_tray):
		_tray.queue_free()
	if mill != null and mill.glow != null:
		mill.glow.scale = Vector3.ONE
	stage = ""
	_held = false
	body.up_goal = 0.0
	body.laugh = false
