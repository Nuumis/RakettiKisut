extends Node3D
## (talot) A wooden fish on a board on the wall ("[E]  Paina nappia"). It wakes up, blinks, flaps its tail and sings an
## old song with its big mouth, and at the end it squirts a drop of water. It knows two songs and sings them in turn:
## "Ukko Nooa" and "Tuiki tuiki tähtönen" (both are hundreds of years old and nobody's own).
##
##     var fish := SingingFish.new()     # its back on the wall (z = 0), looking toward -Z
##     fish.world = world

const Pal := preload("res://scripts/pal.gd")
const Painted := preload("res://scripts/painted.gd")
const Parts := preload("res://scripts/building_parts.gd")
const Sea := preload("res://scripts/shop_sea.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Mat := preload("res://scripts/mat.gd")

## Half tones from the C in the middle, and how many beats each is long.
const SONGS := [
	[[0, 1], [0, 1], [0, 1], [4, 1], [2, 1], [2, 1], [2, 1], [5, 1], [4, 1], [4, 1], [2, 1], [2, 1], [0, 3]],
	[[0, 1], [0, 1], [7, 1], [7, 1], [9, 1], [9, 1], [7, 2], [5, 1], [5, 1], [4, 1], [4, 1], [2, 1], [2, 1], [0, 3]],
]
const BEAT := 0.29
const SKIN := [Color("7fb7a4"), Color("548577")]
const BELLY := [Color("f8e6bd"), Color("d3b98c")]
const FIN := [Color("f08a4e"), Color("bd5d38")]

var world  # may be missing (in the studio)
## How many songs it has sung.
var sung := 0

var _head := Node3D.new()
var _jaw := Node3D.new()
var _tail := Node3D.new()
var _time := -1.0
var _note := -1
var _ends: Array = []
var _open := 0.0
var _woken := 0.0


func _ready() -> void:
	add_to_group("interactable")
	var board := Painted.new()
	var oval := []
	for i in 22:
		var a := -i * TAU / 22.0
		oval.append(Vector2(cos(a) * 0.62, sin(a) * 0.32))
	board.add(Painted.plate(oval, 0.05, 0.014), Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.025)), Parts.TIMBER, 0.8)
	var less := []
	for p: Vector2 in oval:
		less.append(p * Vector2(0.92, 0.86))
	board.add(Painted.relief(less, 0.012, 0.01), Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.05)), Parts.TIMBER_PALE, 0.8)
	# The button, and a plate with a note on it.
	board.add(Painted.lathe([Vector2(0.05, 0.0), Vector2(0.045, 0.012), Vector2(0.032, 0.014), Vector2(0.032, 0.03), Vector2(0.02, 0.038), Vector2(0.0, 0.04)], 12), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.12, -0.225, -0.055)), Pal.RED)
	board.add(Painted.ball(0.02, 7, 5), Transform3D(Basis.IDENTITY.scaled(Vector3(1.25, 0.9, 0.5)), Vector3(-0.06, -0.24, -0.07)), Pal.DARK)
	board.add(Painted.bar([Vector3(-0.076, -0.236, -0.068), Vector3(-0.076, -0.175, -0.068), Vector3(-0.11, -0.19, -0.068)], 0.008, 0.008, Vector3.FORWARD, 0.0), Transform3D.IDENTITY, Pal.DARK)
	# Its body, up to the gills, and the fin on its back. (Its nose is toward +X, to the left of who looks at it.)
	var side := Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(0, 0.03, -0.1))
	var flat := side.scaled_local(Vector3(1.0, 1.0, 0.62))
	board.add(Painted.lathe([Vector2(0.05, -0.27), Vector2(0.11, -0.12), Vector2(0.15, 0.04), Vector2(0.15, 0.13), Vector2(0.12, 0.16)], 12), flat, SKIN)
	board.add(Painted.lathe([Vector2(0.03, -0.24), Vector2(0.1, -0.1), Vector2(0.125, 0.04), Vector2(0.12, 0.14), Vector2(0.08, 0.16)], 12), flat.translated(Vector3(0, -0.035, -0.008)), BELLY)
	board.add(Painted.plate([Vector2(-0.12, 0.0), Vector2(-0.1, 0.1), Vector2(0.0, 0.14), Vector2(0.09, 0.08), Vector2(0.1, 0.0)], 0.025, 0.006), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.16, -0.1)), FIN)
	board.add(Painted.plate([Vector2(0.0, 0.03), Vector2(0.03, -0.03), Vector2(-0.07, -0.1), Vector2(-0.1, -0.05)], 0.02, 0.005), Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.05, -0.0, -0.205)), FIN)
	for spot: Array in [[-0.1, 0.09, 0.022], [-0.02, 0.12, 0.026], [0.07, 0.115, 0.02], [-0.17, 0.045, 0.016]]:
		board.add(Painted.ball(1.0, 7, 4), Transform3D(Basis.IDENTITY.scaled(Vector3(spot[2], spot[2], 0.012)), Vector3(spot[0], spot[1], -0.16 - 0.02 * (0.13 - float(spot[1])) * 8.0)), Painted.tone(SKIN, -0.25))
	add_child(board.shown(true))
	# Its head turns on the gills; the jaw hangs in the head.
	_head.position = Vector3(0.14, 0.03, -0.1)
	var head := Painted.new()
	var round_head := Transform3D(Basis(Vector3.BACK, -PI * 0.5).scaled_local(Vector3(1.0, 1.0, 0.7)), Vector3(0.0, 0.012, 0.0))
	head.add(Painted.lathe([Vector2(0.12, 0.0), Vector2(0.155, 0.02), Vector2(0.15, 0.08), Vector2(0.115, 0.16), Vector2(0.06, 0.215), Vector2(0.0, 0.225)], 12), round_head, SKIN)
	head.add(Painted.ball(1.0, 8, 5), Transform3D(Basis.IDENTITY.scaled(Vector3(0.1, 0.03, 0.062)), Vector3(0.1, -0.06, 0.0)), [Color("8c3a45"), Color("642a38")])
	for s: float in [-1.0, 1.0]:
		head.put(Painted.ball(0.05, 10, 6), Vector3(0.075, 0.085, s * 0.083), Pal.WHITE)
		head.put(Painted.ball(0.03, 8, 5), Vector3(0.09, 0.088, s * 0.108), Pal.DARK)
		head.put(Painted.ball(0.01, 5, 3), Vector3(0.1, 0.1, s * 0.133), [Color.WHITE])
	head.add(Painted.tube([Vector3(0.05, -0.045, -0.105), Vector3(0.15, -0.052, -0.075), Vector3(0.21, -0.045, 0.0), Vector3(0.15, -0.052, 0.075)], 0.016, 6, 3), Transform3D.IDENTITY, FIN)
	_head.add_child(head.shown(true))
	add_child(_head)
	_jaw.position = Vector3(0.03, -0.055, 0.0)
	var jaw := Painted.new()
	jaw.add(Painted.ball(1.0, 10, 6), Transform3D(Basis.IDENTITY.scaled(Vector3(0.1, 0.05, 0.075)), Vector3(0.075, -0.035, 0.0)), BELLY)
	jaw.add(Painted.tube([Vector3(0.02, -0.008, -0.085), Vector3(0.12, -0.012, -0.065), Vector3(0.17, -0.01, 0.0), Vector3(0.12, -0.012, 0.065)], 0.015, 6, 3), Transform3D.IDENTITY, FIN)
	_jaw.add_child(jaw.shown(true))
	_head.add_child(_jaw)
	_tail.position = Vector3(-0.25, 0.03, -0.1)
	var tail := Painted.new()
	tail.add(Painted.lathe([Vector2(0.03, -0.12), Vector2(0.052, 0.0), Vector2(0.06, 0.04)], 10), Transform3D(Basis(Vector3.BACK, -PI * 0.5).scaled_local(Vector3(1.0, 1.0, 0.62)), Vector3.ZERO), SKIN)
	tail.add(Painted.plate([Vector2(0.03, 0.0), Vector2(-0.12, 0.15), Vector2(-0.19, 0.15), Vector2(-0.13, 0.0), Vector2(-0.19, -0.15), Vector2(-0.12, -0.15)], 0.03, 0.007), Transform3D(Basis.IDENTITY, Vector3(-0.08, 0, 0)), FIN)
	_tail.add_child(tail.shown(true))
	add_child(_tail)


func reach_distance(from: Vector3) -> float:
	if _time >= 0.0:
		return INF
	var at := to_local(from)
	return INF if at.z > 0.0 or absf(at.y + 1.0) > 1.1 else Vector2(at.x, (at.z + 0.55) * 0.8).length() * 1.6


## Whether it sings just now, and how many beats of the song have gone by (0 while it wakes).
func singing() -> bool:
	return _time >= 0.0


func beats() -> float:
	return maxf(0.0, _time - 0.75) / BEAT


func prompt() -> String:
	return "[E]  Paina nappia"


func interact(_who: Node) -> void:
	_time = -0.0001
	_time = 0.0
	_note = -1
	var song: Array = SONGS[sung % SONGS.size()]
	sung += 1
	_ends.clear()
	var at := 0.75
	for note: Array in song:
		_ends.append([at, at + float(note[1]) * BEAT, int(note[0])])
		at += float(note[1]) * BEAT
	Sfx.play("blip", -8.0, 0.8)


func _process(delta: float) -> void:
	if _time < 0.0 and _woken <= 0.0:
		return
	var open := 0.0
	if _time >= 0.0:
		_time += delta
		_woken = move_toward(_woken, 1.0, delta * 4.0)
		for i in _ends.size():
			var it: Array = _ends[i]
			if _time >= float(it[0]) and i > _note:
				_note = i
				Sfx.play("blub", -5.0, pow(2.0, float(it[2]) / 12.0))
			if _time >= float(it[0]) and _time < float(it[1]):
				var long: float = float(it[1]) - float(it[0])
				var t := (_time - float(it[0])) / long
				open = clampf(sin(minf(t * 1.25, 1.0) * PI) * 1.35, 0.0, 1.0)
		var last: float = _ends[-1][1]
		if _time - delta < last + 0.25 and _time >= last + 0.25:
			_squirt()
		if _time > last + 0.25 and _time < last + 0.5:
			open = 0.5
		if _time > last + 1.0:
			_time = -1.0
	else:
		_woken = move_toward(_woken, 0.0, delta * 2.0)
	_open = lerpf(_open, open, 1.0 - exp(-delta * 26.0))
	var beat := _time / BEAT * PI if _time >= 0.75 else 0.0
	_jaw.rotation.z = -0.75 * _open
	# It comes a little out of its board and looks at who is there.
	_head.rotation = Vector3(0.0, 0.55 * _woken + 0.12 * sin(beat * 0.5) * _woken, 0.12 * _open + 0.07 * sin(beat) * _woken)
	_tail.rotation = Vector3(0.0, (-0.5 + 0.4 * sin(beat)) * _woken, 0.0)


func _squirt() -> void:
	var from := _head.to_global(Vector3(0.2, -0.05, 0.0))
	var up := global_basis.y.normalized()
	Sfx.play("pop", -6.0, 1.3)
	for i in 5:
		var way := (-global_basis.z * randf_range(0.5, 0.85) + global_basis.x * randf_range(0.1, 0.4) - up * randf_range(0.15, 0.6))
		Puffs._fly(self, from, from + way, randf_range(0.018, 0.034), Mat.pair(Sea.SEA), 0.55)
	Sfx.play("splash", -16.0, 1.8)


static func sample() -> Dictionary:
	var fish := preload("res://scripts/singing_fish.gd").new()
	var it := Node3D.new()
	it.add_child(fish)
	fish.position = Vector3(0, 0.5, 0)
	return {"fish": it}
