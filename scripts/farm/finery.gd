extends RefCounted
## What she plaits into a pony's mane when she has brushed it: bows, daisies, a garland of roses, ribbons of all colours.
## (groom.gd puts them on, one after the other; the pony wears them until the next time.)

const Painted := preload("res://scripts/painted.gd")
const Pal := preload("res://scripts/pal.gd")

const LOOKS := 4
const RED := [Color("d9483f"), Color("9d2f36")]
const PINK := [Color("f2a3ac"), Color("c4707f")]
const CREAM := [Color("fff6e4"), Color("ddc9b0")]
const YELLOW := [Color("f6c945"), Color("c08f2c")]
const BLUE := [Color("7ba7cf"), Color("4b7299")]
const GREEN := [Color("7fb257"), Color("4f8447")]
const LILAC := [Color("b79ad3"), Color("8468a4")]


## Puts look `which` on the pony `own` (critters/pony.gd) and gives back what hangs on it. Places are those of the model.
static func dress(own: Node, which: int) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var bones := {}
	var pin := func(bone: String, make: Callable, at: Vector3, turn: Vector3, size: float) -> void:
		if not bones.has(bone):
			bones[bone] = Painted.new()
		make.call(bones[bone], Transform3D(Basis.from_euler(turn).scaled(Vector3.ONE * size), at))
	match posmod(which, LOOKS):
		0:
			pin.call("head", _bow.bind(RED), Vector3(0.0, 0.930, -0.400), Vector3(0.30, 0.0, 0.0), 1.6)
			for s: float in [-1.0, 1.0]:
				pin.call("neck2", _bow.bind(RED), Vector3(0.146 * s, 0.745, -0.285), Vector3(0.2, -PI * 0.5 * s, 0.0), 1.25)
			pin.call("tail2", _bow.bind(RED), Vector3(0.0, 0.468, 0.496), Vector3(0.15, PI, 0.0), 1.3)
		1:
			for it: Array in [["head", Vector3(0.062, 0.912, -0.375), 1.0], ["head", Vector3(-0.030, 0.925, -0.350), 0.85], ["neck2", Vector3(0.135, 0.790, -0.300), 1.1], ["neck2", Vector3(-0.130, 0.770, -0.290), 1.0], ["neck", Vector3(0.155, 0.660, -0.235), 1.0], ["neck", Vector3(-0.150, 0.640, -0.225), 1.1], ["neck2", Vector3(0.020, 0.845, -0.245), 0.9]]:
				var at: Vector3 = it[1]
				pin.call(it[0], _daisy, at, Vector3(0.45, -PI * 0.5 * signf(at.x) * (1.0 if absf(at.x) > 0.1 else 0.35), 0.0), it[2])
			pin.call("tail", _daisy, Vector3(0.0, 0.600, 0.425), Vector3(0.5, PI, 0.0), 1.1)
		2:
			# Round its neck, low on its breast.
			var middle := Vector3(0.0, 0.590, -0.245)
			var across := Basis(Vector3.RIGHT, -0.62)
			for i in 18:
				var a := i * TAU / 18.0
				var spot := middle + across * Vector3(cos(a) * 0.176, 0.0, sin(a) * 0.190)
				var out_way := (spot - middle).normalized()
				var turn := Basis.looking_at(out_way, Vector3.UP if absf(out_way.y) < 0.9 else Vector3.BACK).get_euler()
				pin.call("neck", (_rose.bind([PINK, CREAM, RED][i / 2 % 3]) if i % 2 == 0 else _leaves), spot, turn, 1.0)
		3:
			var colors := [YELLOW, BLUE, PINK, GREEN, LILAC]
			for i in 5:
				var side := 1.0 if i % 2 == 0 else -1.0
				var at: Vector3 = [Vector3(0.070, 0.905, -0.350), Vector3(-0.120, 0.800, -0.310), Vector3(0.140, 0.745, -0.285), Vector3(-0.150, 0.665, -0.240), Vector3(0.160, 0.610, -0.215)][i]
				pin.call(["head", "neck2", "neck2", "neck", "neck"][i], _bow.bind(colors[i]), at, Vector3(0.25, -PI * 0.5 * side, 0.0), 1.1)
			pin.call("tail2", _bow.bind(BLUE), Vector3(0.0, 0.468, 0.496), Vector3(0.15, PI, 0.0), 1.2)
	for bone: String in bones:
		var on: Node3D = own.hang_on(bone)
		on.add_child((bones[bone] as Painted).shown(true))
		out.append(on)
	return out


## A bow that looks toward -Z: two full loops, a knot, two tails.
static func _bow(p: Painted, at: Transform3D, color: Array) -> void:
	for s: float in [-1.0, 1.0]:
		var loop := at * Transform3D(Basis(Vector3.BACK, s * 0.22), Vector3(s * 0.036, 0.006, 0.0))
		p.add(Painted.ball(1.0, 11, 7), loop * Transform3D(Basis.from_scale(Vector3(0.036, 0.026, 0.017)), Vector3.ZERO), color)
		p.add(Painted.ball(1.0, 8, 5), loop * Transform3D(Basis.from_scale(Vector3(0.017, 0.011, 0.006)), Vector3(s * 0.006, 0.0, -0.0135)), [(color[1] as Color), (color[1] as Color).darkened(0.25)])
		p.add(Painted.bar([Vector3(s * 0.006, -0.006, 0.003), Vector3(s * 0.022, -0.045, -0.002), Vector3(s * 0.034, -0.088, 0.004)], [0.016, 0.023, 0.030], 0.006, Vector3.BACK, 0.002), at, color)
	p.add(Painted.ball(1.0, 9, 6), at * Transform3D(Basis.from_scale(Vector3(0.015, 0.017, 0.016)), Vector3(0.0, 0.004, -0.006)), color)


static func _daisy(p: Painted, at: Transform3D) -> void:
	for i in 9:
		var a := i * TAU / 9.0
		p.add(Painted.ball(1.0, 7, 4), at * Transform3D(Basis(Vector3.BACK, a) * Basis.from_scale(Vector3(0.020, 0.0095, 0.0055)), Vector3(cos(a) * 0.024, sin(a) * 0.024, 0.0)), CREAM)
	p.add(Painted.ball(1.0, 9, 5), at * Transform3D(Basis.from_scale(Vector3(0.0145, 0.0145, 0.0095)), Vector3(0.0, 0.0, -0.005)), YELLOW)


static func _rose(p: Painted, at: Transform3D, color: Array) -> void:
	p.add(Painted.ball(0.026, 9, 6), at, color)
	for i in 5:
		var a := i * TAU / 5.0
		p.add(Painted.ball(1.0, 7, 5), at * Transform3D(Basis(Vector3.BACK, a) * Basis(Vector3.UP, 0.5) * Basis.from_scale(Vector3(0.009, 0.021, 0.018)), Vector3(cos(a) * 0.021, sin(a) * 0.021, -0.006)), color)


static func _leaves(p: Painted, at: Transform3D) -> void:
	for s: float in [-1.0, 1.0]:
		p.add(Painted.ball(1.0, 7, 4), at * Transform3D(Basis(Vector3.BACK, s * 0.7) * Basis.from_scale(Vector3(0.012, 0.028, 0.007)), Vector3(s * 0.010, 0.010, 0.004)), GREEN)


## For the studio: --with=0/1/2/3
static func sample(list: String) -> Dictionary:
	var out := {}
	for word in list.split("/", false):
		var c := preload("res://scripts/critter.gd").new()
		c.species = "pony"
		c.variant = int(word) % 2
		c.ready.connect(func() -> void:
			c.own._seen.aabb = AABB(Vector3(0.0, 0.1, 0.0), Vector3.ONE * 0.01)
			dress(c.own, int(word)))
		out[word] = c
	return out
