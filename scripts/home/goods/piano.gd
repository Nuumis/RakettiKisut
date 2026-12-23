extends "res://scripts/home/goods/thing.gd"
## A small piano that is a cat: it smiles with all its keys. She sits down at it, and each time she
## presses the button her hand strikes the next note of a tune, so that it always sounds right; where
## a bar begins the other hand strikes too. She gets up by walking away.

## The seventeen white keys begin at the C in the middle. A bar begins with its chord, then come its
## notes: "c" to "b" are the upper row of the keyboard, "G" the g below them.
const TUNES := [
	"C c c|C g g|F a a|C g|F f f|C e e|G d d|C c|C g g|F f f|C e e|G d|C g g|F f f|C e e|G d|C c c|C g g|F a a|C g|F f f|C e e|G d d|C c",
	"C c d e c|C c d e c|C e f g|C e f g|C g a g f e c|C g a g f e c|C c|G G|C c|C c|G G|C c",
	"C c c c e|G d d d f|C e e|G d d|C c|C e e e e|C g f|G d d d d|C f e|C c c c e|G d d d f|C e e|G d d|C c",
	"C e d c d|C e e e|G d d d|C e g g|C e d c d|C e e e e|G d d e d|C c",
]
const WIDE := 0.070            # of one key
const KEY := Vector3(0.063, 0.024, 0.185)
const FUR := [Color("f6ecd4"), Color("cfbb98")]

var _keys: MultiMesh
var _down := PackedFloat32Array()
var _tune := 0
var _line: Array = []          # what is still to come: [the note's key, the bass key or -1]
var _hit := [0.0, 0.0]         # her hands, 1 when they have just struck
var _reach := [0.0, 0.0]       # ...and how far to the side each is
var _notes: Node3D
var _rod: Node3D
var _since := 9.0
var _time := 0.0


func set_up() -> void:
	part(paint)
	_keys = MultiMesh.new()
	_keys.transform_format = MultiMesh.TRANSFORM_3D
	var p := Paint.new()
	p.add(Paint.block(KEY, 0.005), Transform3D.IDENTITY, Pal.WHITE)
	_keys.mesh = p.mesh()
	_keys.instance_count = 17
	var row := MultiMeshInstance3D.new()
	row.multimesh = _keys
	row.material_override = Paint.coat()
	row.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	row.layers = 1 << room.layer_bit()
	add_child(row)
	_down.resize(17)
	for k in 17:
		_set_key(k)
	_rod = joint(Vector3(0.46, 1.045, 0.225))
	part(func(p2: Paint) -> void:
		p2.add(Paint.bar([Vector3.ZERO, Vector3(0.0, 0.17, 0.0)], 0.007, 0.004, Vector3.BACK, 0.001), Transform3D.IDENTITY, Join.BRASS)
		p2.add(Paint.block(Vector3(0.026, 0.020, 0.012), 0.003), Transform3D(Basis(), Vector3(0.0, 0.115, 0.0)), Join.BRASS), Transform3D.IDENTITY, _rod, false)
	var rest := Bath.new()
	rest.asks = "Soita pianoa"
	rest.plays = "Soita"
	rest.does = _play
	rest.seats = [[Vector3(0.0, 0.325, 0.735), 0.0]]
	add_child(rest)
	rest.sat.connect(func(_seat: int) -> void: her.girl.pose_as(_playing, 0.35))
	rest.rose.connect(func(_seat: int) -> void: her.girl.pose_as(Callable(), 0.25))
	_notes = Rising.of("note")
	add_child(_notes)
	stands(Vector3(1.36, 1.0, 0.46), Vector3(0.0, 0.0, 0.25))
	room.solid_round(0.16, 0.3, in_room(Transform3D(Basis(), Vector3(0.0, 0.0, 0.735))).origin)
	set_process(true)


func _set_key(k: int) -> void:
	var press := smoothstep(0.0, 1.0, _down[k])
	_keys.set_instance_transform(k, Transform3D(Basis(Vector3.RIGHT, press * 0.085), Vector3((k - 8) * WIDE, 0.4685 - press * 0.008, 0.425)))


func _read(tune: String) -> void:
	for bar in tune.split("|"):
		var notes := bar.split(" ")
		for k in range(1, notes.size()):
			var key := 7 + "cdefgab".find(notes[k]) if notes[k] == notes[k].to_lower() else "CDEFGAB".find(notes[k])
			_line.append([key, {"C": 0, "F": 3, "G": 4}[notes[0]] if k == 1 else -1])


func _play() -> void:
	if _line.is_empty():
		_read(TUNES[_tune % TUNES.size()])
	var now: Array = _line.pop_front()
	_strike(now[0], 1, -9.0)
	if now[1] >= 0:
		_strike(now[1], 0, -15.0, -12.0)
		Tones.play("home_piano", -17.0, Tones.up(_half_tones(now[1]) + 7.0 - 12.0))
	_since = 0.0
	if _line.is_empty():
		# The end of the tune: a last chord, and her cats at home have heard it.
		_tune += 1
		for step: int in [4, 7, 12]:
			Tones.play("home_piano", -14.0, Tones.up(step))
		for k in 5:
			_notes.fling(Vector3(randf_range(-0.5, 0.5), 1.0, 0.35), 1.25)


func _half_tones(key: int) -> float:
	return [0.0, 2.0, 4.0, 5.0, 7.0, 9.0, 11.0][key % 7] + 12.0 * (key / 7)


func _strike(key: int, hand: int, loud: float, lower := 0.0) -> void:
	Tones.play("home_piano", loud, Tones.up(_half_tones(key) + lower) * randf_range(0.998, 1.002))
	_down[key] = 1.0
	_hit[hand] = 1.0
	_reach[hand] = (key - 8) * WIDE
	if hand == 1:
		_notes.fling(Vector3((key - 8) * WIDE, 0.62, 0.40))


## Her hands go to the keys that sound, and she sways with what she plays.
func _playing(t: float, _girl: Node3D) -> Dictionary:
	var left: float = 1.02 + 0.20 * sin(_hit[0] * PI * 0.5) * (1.0 - _hit[0]) * 2.0 - _hit[0] * 0.10
	var right: float = 1.02 + 0.20 * sin(_hit[1] * PI * 0.5) * (1.0 - _hit[1]) * 2.0 - _hit[1] * 0.10
	var warm := clampf(1.0 - _since * 0.25, 0.0, 1.0)
	return {"pose": [1.32, 1.32, 1.20, 1.20, left, right, clampf(-0.10 - _reach[0] * 0.9, -0.25, 0.55), clampf(-0.10 + _reach[1] * 0.9, -0.25, 0.55), 0.30, 0.30, 0.0, -0.06],
			"up": -0.29, "turn": Vector3.ZERO, "head": Vector3(-0.10 + 0.05 * warm * sin(_time * 2.4), 0.10 * _reach[1], 0.07 * warm * sin(_time * 1.2)),
			"eyes": 0.75 * warm if sin(_time * 0.6) > 0.55 else 0.0, "laugh": warm > 0.5 and sin(t * 0.8) > 0.0, "tail": warm}


func _process(delta: float) -> void:
	_time += delta
	_since += delta
	for hand in 2:
		_hit[hand] = move_toward(_hit[hand], 0.0, delta * 4.2)
	for k in 17:
		if _down[k] > 0.0:
			_down[k] = move_toward(_down[k], 0.0, delta * 3.4)
			_set_key(k)
	_rod.rotation.z = 0.42 * sin(_time * 4.4) * clampf(2.0 - _since * 0.4, 0.0, 1.0)


# ------------------------------------------------------------ what it looks like

static func paint_whole(p: Paint) -> void:
	paint(p)
	for k in 17:
		p.add(Paint.block(KEY, 0.005), Transform3D(Basis(), Vector3((k - 8) * WIDE, 0.4685, 0.425)), Pal.WHITE)


static func paint(p: Paint) -> void:
	var deep := Paint.tone(FUR, -0.10)
	# The cheeks at both ends, sawn in one curve from the lid down to the floor.
	var cheek := [Vector2(0.03, 0.0), Vector2(0.13, 0.0), Vector2(0.17, 0.035), Vector2(0.29, 0.035), Vector2(0.33, 0.0), Vector2(0.45, 0.0), Vector2(0.46, 0.05), Vector2(0.38, 0.11), Vector2(0.325, 0.21), Vector2(0.325, 0.32),
			Vector2(0.38, 0.39), Vector2(0.52, 0.415), Vector2(0.548, 0.45), Vector2(0.545, 0.50), Vector2(0.50, 0.530), Vector2(0.40, 0.545), Vector2(0.335, 0.61), Vector2(0.315, 0.72), Vector2(0.315, 0.99), Vector2(0.03, 0.99)]
	for side: float in [-1.0, 1.0]:
		p.add(Paint.plate(cheek, 0.056, 0.016), Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(side * 0.655, 0.0, 0.0)), FUR)
		p.add(Paint.plate(Paint.heart(0.12), 0.012, 0.004), Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3(side * 0.686, 0.80, 0.18)), ROSE)
	# The body, its belly with a patch, and the bed of the keys.
	p.add(Paint.block(Vector3(1.28, 0.92, 0.25), 0.012), Transform3D(Basis(), Vector3(0.0, 0.53, 0.165)), FUR)
	p.add(Paint.plate(Paint.round_rect(1.12, 0.26, 0.10, 6), 0.016, 0.005), Transform3D(Basis(), Vector3(0.0, 0.215, 0.291)), deep)
	p.add(Paint.plate(Paint.round_rect(1.04, 0.19, 0.075, 6), 0.016, 0.005), Transform3D(Basis(), Vector3(0.0, 0.215, 0.299)), ROSE)
	for k in 3:
		p.add(Paint.plate(Paint.star(5, 0.045 if k == 1 else 0.032, 0.020 if k == 1 else 0.014), 0.012, 0.003), Transform3D(Basis(), Vector3((k - 1) * 0.30, 0.215, 0.308)), GOLD)
	p.add(Paint.block(Vector3(1.27, 0.062, 0.235), 0.012), Transform3D(Basis(), Vector3(0.0, 0.421, 0.41)), FUR)
	p.add(Paint.block(Vector3(1.27, 0.040, 0.026), 0.010), Transform3D(Basis(), Vector3(0.0, 0.450, 0.531)), GOLD)
	p.add(Paint.block(Vector3(1.24, 0.014, 0.020), 0.004), Transform3D(Basis(), Vector3(0.0, 0.489, 0.325)), Join.VELVET)
	for k in 16:
		if k % 7 != 2 and k % 7 != 6:
			p.add(Paint.block(Vector3(0.034, 0.030, 0.112), 0.006), Transform3D(Basis(), Vector3((k - 7.5) * WIDE, 0.492, 0.388)), Pal.DARK)
	# The face: it plays with its eyes closed.
	var face := Transform3D(Basis(Vector3.RIGHT, -0.07), Vector3(0.0, 0.755, 0.302))
	p.add(Paint.plate(Paint.round_rect(1.22, 0.42, 0.06, 5), 0.030, 0.010), face, FUR)
	for side: float in [-1.0, 1.0]:
		var lid := []
		for k in 7:
			var a := PI + PI * k / 6.0
			lid.append(Vector3(side * 0.33 + cos(a) * 0.085, 0.060 + sin(a) * 0.050, 0.020))
		p.add(Paint.tube(lid, [0.006, 0.010, 0.012, 0.0125, 0.012, 0.010, 0.006], 6, 1), face, Pal.DARK)
		for k in 3:
			var a := PI + PI * (0.30 * k + (0.62 if side > 0.0 else -0.22) * 0.5 + 0.12)
			var from := Vector3(side * 0.33 + cos(a) * 0.090, 0.060 + sin(a) * 0.053, 0.020)
			p.add(Paint.tube([from, from + Vector3(cos(a) * 0.024, sin(a) * 0.022 - 0.004, 0.0)], [0.006, 0.002], 5, 1), face, Pal.DARK)
		p.add(Paint.plate(Paint.round_edge(0.062, 18), 0.010, 0.004), face * Transform3D(Basis.from_scale(Vector3(1.25, 0.8, 1.0)), Vector3(side * 0.40, -0.070, 0.014)), [Color("f3b9a6"), Color("d6968a")])
		for k in 2:
			p.add(Paint.tube([Vector3(side * 0.16, -0.045 - 0.045 * k, 0.022), Vector3(side * 0.24, -0.038 - 0.055 * k, 0.026), Vector3(side * 0.31, -0.045 - 0.072 * k, 0.022)], [0.0045, 0.004, 0.002], 5, 2), face, NUT)
		# Half of its mouth on each side of the nose.
		var smile := []
		for k in 5:
			var a := PI + PI * k / 4.0
			smile.append(Vector3(side * 0.036 + cos(a) * 0.036, -0.078 + sin(a) * 0.030, 0.021))
		p.add(Paint.tube(smile, 0.0055, 5, 1), face, Pal.DARK)
	p.add(Paint.plate([Vector2(-0.034, 0.018), Vector2(0.034, 0.018), Vector2(0.0, -0.026)], 0.026, 0.009), face * Transform3D(Basis(), Vector3(0.0, -0.040, 0.020)), ROSE)
	# The lid with two ears.
	p.add(Paint.block(Vector3(1.40, 0.046, 0.355), 0.016), Transform3D(Basis(), Vector3(0.0, 1.010, 0.180)), OAK, 0.7)
	for side: float in [-1.0, 1.0]:
		var ear := Transform3D(Basis(Vector3.BACK, side * -0.16), Vector3(side * 0.46, 1.025, 0.075))
		p.add(Paint.plate([Vector2(-0.135, 0.0), Vector2(0.135, 0.0), Vector2(0.115, 0.08), Vector2(0.035, 0.185), Vector2(0.0, 0.205), Vector2(-0.035, 0.185), Vector2(-0.115, 0.08)], 0.055, 0.020), ear, FUR)
		p.add(Paint.plate([Vector2(-0.080, 0.012), Vector2(0.080, 0.012), Vector2(0.015, 0.130), Vector2(-0.015, 0.130)], 0.012, 0.005), ear * Transform3D(Basis(), Vector3(0.0, 0.0, 0.028)), ROSE)
	# On the lid: the case of the metronome, a jar with a flower, two books.
	var case := Transform3D(Basis(), Vector3(0.46, 1.033, 0.225))
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.072, 0.0), Vector2(0.072, 0.022), Vector2(0.062, 0.026), Vector2(0.036, 0.190), Vector2(0.0, 0.200)], 4), case * Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3(0.0, 0.0, -0.045)), NUT, 0.6)
	var books := Transform3D(Basis(Vector3.UP, 0.2), Vector3(-0.42, 1.033, 0.235))
	for k in 2:
		p.add(Paint.block(Vector3(0.21 - k * 0.03, 0.030, 0.150), 0.006), books * Transform3D(Basis(Vector3.UP, k * 0.35), Vector3(0.0, 0.015 + k * 0.031, 0.0)), [Pal.DENIM, Pal.YELLOW][k])
	var jar := books * Transform3D(Basis(), Vector3(-0.015, 0.062, 0.0))
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.030, 0.0), Vector2(0.040, 0.035), Vector2(0.022, 0.075), Vector2(0.030, 0.090), Vector2(0.018, 0.088), Vector2(0.0, 0.070)], 12), jar, TEAL)
	for k in 3:
		var tip := Vector3(sin(k * 2.1) * 0.050, 0.185 + 0.025 * k, cos(k * 2.1) * 0.030)
		p.add(Paint.tube([Vector3(0.0, 0.075, 0.0), Vector3(tip.x * 0.4, 0.14, tip.z * 0.4), tip], 0.004, 5, 2), jar, Pal.LEAF)
		for j in 6:
			var a := j * TAU / 6.0
			p.add(Paint.ball(0.017, 6, 4), jar * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.6)), tip + Vector3(cos(a) * 0.020, sin(a) * 0.020, 0.004)), [Join.VELVET, Pal.CLOTH["LEMON"], ROSE][k])
		p.add(Paint.ball(0.012, 6, 4), jar * Transform3D(Basis(), tip + Vector3(0.0, 0.0, 0.014)), GOLD)
	# Two pedals like paws, and the stool.
	for side: float in [-1.0, 1.0]:
		p.add(Paint.block(Vector3(0.038, 0.016, 0.10), 0.006), Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(side * 0.055, 0.038, 0.34)), GOLD)
	var stool := Transform3D(Basis(), Vector3(0.0, 0.0, 0.735))
	for k in 4:
		var a := k * PI * 0.5 + PI * 0.25
		p.add(Paint.tube([Vector3(cos(a) * 0.155, 0.012, sin(a) * 0.155), Vector3(cos(a) * 0.105, 0.075, sin(a) * 0.105), Vector3(cos(a) * 0.030, 0.105, sin(a) * 0.030)], [0.016, 0.017, 0.020], 7, 2), stool, OAK)
	p.add(Paint.lathe([Vector2(0.0, 0.08), Vector2(0.032, 0.08), Vector2(0.026, 0.13), Vector2(0.040, 0.17), Vector2(0.026, 0.21), Vector2(0.045, 0.245), Vector2(0.150, 0.250), Vector2(0.158, 0.262), Vector2(0.150, 0.275), Vector2(0.0, 0.275)], 18), stool, OAK, 0.6)
	p.add(Paint.lathe([Vector2(0.0, 0.272), Vector2(0.142, 0.272), Vector2(0.158, 0.290), Vector2(0.148, 0.312), Vector2(0.090, 0.326), Vector2(0.0, 0.330)], 18), stool, Join.VELVET)
	p.add(Paint.hoop(0.155, 0.006, 24, 5), stool * Transform3D(Basis(), Vector3(0.0, 0.281, 0.0)), GOLD)
