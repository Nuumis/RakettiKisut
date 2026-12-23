extends RefCounted
## What the furniture shop makes and sells, painted into a Painted: chairs of every size, an armchair, a bed's frame and
## quilt, a chest of drawers whose drawers one can climb, clocks for the wall, lampshades, and the tools and boards of the
## workshop. `at` is the place on the floor (or on the wall) and the front is toward -Z, as everywhere.

const Pal := preload("res://scripts/pal.gd")
const Painted := preload("res://scripts/painted.gd")
const Parts := preload("res://scripts/building_parts.gd")

const OAK := [Color("d9a566"), Color("a97848")]
const PINE := [Color("edcb95"), Color("c39c69")]
const NUT := [Color("8f5c3d"), Color("64402d")]
const STEEL := [Color("cfd8d4"), Color("9aa8a9")]
const TEAL := [Color("58ada2"), Color("3b7f7e")]
const LINEN := [Color("fbf3dc"), Color("d8c8a6")]
const GLOW := [Color("ffe6a0")]
## The patches of a quilt.
const PATCHES := [[Color("e2574c"), Color("ad3b40")], [Color("f3c24d"), Color("c58f35")], [Color("5aa79c"), Color("3d7a79")], [Color("f6ead0"), Color("d3c09a")], [Color("7a9cc6"), Color("5573a1")], [Color("ef9f86"), Color("c06f60")]]


static func _at(at: Transform3D, x: float, y: float, z := 0.0, turn := Vector3.ZERO) -> Transform3D:
	return at * Transform3D(Basis.from_euler(turn * (PI / 180.0)), Vector3(x, y, z))


static func _wood(colors: Array, much := -0.12) -> Array:
	return Painted.tone(colors, much)


# ------------------------------------------------------------ chairs

## A chair, its seat `w` metres wide and `h` high. `back`: "heart", "cat", "slats", "round", "panel" (what its back looks like).
## `down`: how much longer its front and its hind legs are (for one that stands on a roof). `stout`: how thick its wood is.
static func chair(to: Painted, at: Transform3D, w: float, h: float, colors: Array, cushion: Array, back := "heart", tall := 1.0, down := Vector2.ZERO, stout := 1.0) -> void:
	var dark := _wood(colors)
	var x := w * 0.42
	var z := w * 0.4
	var top := h + w * 1.02 * tall
	var thick := w * 0.058 * stout
	for s: float in [-1.0, 1.0]:
		to.add(Painted.tube([Vector3(s * x * 1.07, -down.x, -z * 1.07), Vector3(s * x * 1.05, h * 0.35, -z * 1.05), Vector3(s * x, h, -z)], [thick * 0.8, thick * 1.15, thick * 1.1], 8, 1), at, colors, 0.7)
		to.add(Painted.tube([Vector3(s * x * 1.05, -down.y, z * 1.12), Vector3(s * x, h, z), Vector3(s * x * 0.98, h + (top - h) * 0.6, z + w * 0.07), Vector3(s * x * 0.96, top, z + w * 0.15)], [thick * 0.8, thick * 1.1, thick * 0.95, thick * 0.9], 8, 1), at, colors, 0.7)
		to.add(Painted.tube([Vector3(s * x * 1.03, h * 0.42, -z * 1.02), Vector3(s * x * 1.03, h * 0.42, z * 1.04)], thick * 0.55, 6, 1), at, dark)
		if back == "cat":
			to.add(Painted.plate([Vector2(-w * 0.1, 0.0), Vector2(w * 0.1, 0.0), Vector2(s * w * 0.03, w * 0.19)], thick * 1.2, thick * 0.3), _at(at, s * x * 0.82, top - w * 0.01, z + w * 0.15, Vector3(8.0, 0.0, 0.0)), colors)
		else:
			to.put(Painted.ball(thick * 1.45, 9, 6), at * Vector3(s * x * 0.96, top + thick, z + w * 0.155), cushion if back == "heart" or back == "panel" else colors)
	to.add(Painted.tube([Vector3(-x * 1.03, h * 0.42, 0.0), Vector3(x * 1.03, h * 0.42, 0.0)], thick * 0.55, 6, 1), at, dark)
	to.add(Painted.block(Vector3(w, w * 0.1, w * 0.95), w * 0.03), _at(at, 0.0, h), colors, 0.8)
	to.add(Painted.block(Vector3(w * 0.86, w * 0.1, w * 0.8), w * 0.045), _at(at, 0.0, h + w * 0.08, -w * 0.02), cushion)
	var middle := _at(at, 0.0, h + (top - h) * 0.6, z + w * 0.075, Vector3(8.0, 0.0, 0.0))
	match back:
		"heart":
			for y: float in [-0.3, 0.33]:
				to.add(Painted.bar([Vector3(-x, y * w, 0.0), Vector3(0.0, y * w + w * 0.03, w * 0.03), Vector3(x, y * w, 0.0)], w * 0.15 if y > 0.0 else w * 0.09, thick * 0.9, Vector3.FORWARD, thick * 0.25), middle, colors, 0.8)
			for flip: float in [0.0, 180.0]:
				to.add(Painted.relief(Parts.picture("heart", w * 0.4), thick * 1.3, thick * 0.5), _at(middle, 0.0, w * 0.0, w * 0.02 * (1.0 if flip > 0.0 else -1.0) + w * 0.015, Vector3(0.0, flip, 0.0)), cushion)
			to.add(Painted.tube([Vector3(0.0, -w * 0.3, w * 0.02), Vector3(0.0, w * 0.32, w * 0.02)], thick * 0.5, 6, 1), middle, dark)
		"cat":
			to.add(Painted.bar([Vector3(-x, -w * 0.02, 0.0), Vector3(0.0, w * 0.02, w * 0.03), Vector3(x, -w * 0.02, 0.0)], w * 0.72, thick * 0.9, Vector3.FORWARD, thick * 0.25), middle, colors, 0.8)
			for s: float in [-1.0, 1.0]:
				to.add(Painted.relief(Painted.round_edge(w * 0.05, 9), 0.02 * w, 0.005 * w), _at(middle, s * w * 0.16, w * 0.12, w * 0.02 - thick * 0.45), Pal.DARK)
				for k: float in [-1.0, 1.0]:
					to.add(Painted.bar([Vector3(s * w * 0.13, w * (-0.04 + k * 0.015), -thick * 0.5), Vector3(s * w * 0.32, w * (-0.03 + k * 0.05), -thick * 0.5)], w * 0.014, w * 0.01, Vector3.FORWARD, 0.0), middle, Pal.DARK)
			to.add(Painted.relief([Vector2(-w * 0.04, w * 0.03), Vector2(0.0, -w * 0.02), Vector2(w * 0.04, w * 0.03)], 0.03 * w, 0.005 * w), _at(middle, 0.0, 0.0, w * 0.02 - thick * 0.4), Pal.ROSE)
		"panel":
			var edge := [Vector2(-x, -w * 0.3), Vector2(x, -w * 0.3)]
			for i in 7:
				var u := 1.0 - i / 3.0
				edge.append(Vector2(u * x, w * (0.3 + 0.13 * (1.0 - u * u))))
			to.add(Painted.plate(edge, thick, thick * 0.25), middle, colors, 0.8)
			for flip: float in [0.0, 180.0]:
				to.add(Painted.relief(Parts.picture("heart", w * 0.5), 0.03 * w, 0.012 * w), _at(middle, 0.0, w * 0.04, thick * (0.45 if flip > 0.0 else -0.45), Vector3(0.0, flip, 0.0)), cushion)
		"round":
			for flip: float in [0.0, 180.0]:
				to.add(Painted.relief(Painted.round_edge(w * 0.36, 16), thick * 0.6, thick * 0.3), _at(middle, 0.0, 0.0, 0.0, Vector3(0.0, flip, 0.0)), colors)
			to.add(Painted.relief(Painted.round_edge(w * 0.25, 14), thick * 0.5, thick * 0.2), _at(middle, 0.0, 0.0, -thick * 0.6), cushion)
		_:
			to.add(Painted.bar([Vector3(-x, w * 0.36, 0.0), Vector3(0.0, w * 0.4, w * 0.03), Vector3(x, w * 0.36, 0.0)], w * 0.17, thick * 0.9, Vector3.FORWARD, thick * 0.25), middle, colors, 0.8)
			for k in 4:
				var px := (k - 1.5) * w * 0.2
				to.add(Painted.tube([Vector3(px, -w * 0.6, -w * 0.02), Vector3(px, w * 0.35, w * 0.02)], thick * 0.5, 6, 1), middle, dark)


## A fat armchair with wings, `w` wide.
static func armchair(to: Painted, at: Transform3D, w: float, colors: Array, cushion: Array, wood := NUT) -> void:
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			to.add(Painted.tube([Vector3(x * w * 0.4, 0.0, z * w * 0.34), Vector3(x * w * 0.37, w * 0.16, z * w * 0.31)], [w * 0.03, w * 0.045], 7, 1), at, wood)
		to.add(Painted.block(Vector3(w * 0.21, w * 0.42, w * 0.82), w * 0.08), _at(at, x * w * 0.41, w * 0.36, -w * 0.02), colors, 0.4)
		to.add(Painted.lathe([Vector2(0.0, -0.012), Vector2(w * 0.1, -0.008), Vector2(w * 0.075, 0.012), Vector2(0.0, 0.016)], 12), at * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(x * w * 0.41, w * 0.48, -w * 0.435)), _wood(colors, 0.1))
		to.add(Painted.block(Vector3(w * 0.13, w * 0.52, w * 0.32), w * 0.06), _at(at, x * w * 0.4, w * 0.8, w * 0.24, Vector3(-7.0, x * 9.0, 0.0)), colors, 0.4)
	to.add(Painted.block(Vector3(w * 0.8, w * 0.24, w * 0.78), w * 0.05), _at(at, 0.0, w * 0.27), _wood(colors, -0.06), 0.4)
	to.add(Painted.block(Vector3(w * 0.64, w * 0.16, w * 0.64), w * 0.07), _at(at, 0.0, w * 0.43, -w * 0.07), cushion, 0.4)
	to.add(Painted.block(Vector3(w * 0.78, w * 0.86, w * 0.2), w * 0.09), _at(at, 0.0, w * 0.74, w * 0.34, Vector3(-9.0, 0.0, 0.0)), colors, 0.4)
	for i in 5:
		to.put(Painted.ball(w * 0.022, 6, 4), at * Vector3((i % 3 - 1) * w * 0.19 + (w * 0.095 if i > 2 else 0.0), w * (0.94 if i < 3 else 0.8), w * (0.265 if i < 3 else 0.245)), cushion)


## A little stool with a round seat.
static func stool(to: Painted, at: Transform3D, r: float, h: float, colors: Array, seat: Array) -> void:
	for k in 3:
		var a := k * TAU / 3.0 + 0.5
		to.add(Painted.tube([Vector3(cos(a) * r * 1.05, 0.0, sin(a) * r * 1.05), Vector3(cos(a) * r * 0.6, h, sin(a) * r * 0.6)], [r * 0.12, r * 0.17], 7, 1), at, colors)
	to.add(Painted.lathe([Vector2(0.0, h - r * 0.12), Vector2(r * 0.92, h - r * 0.12), Vector2(r, h), Vector2(r * 0.9, h + r * 0.16), Vector2(0.0, h + r * 0.2)], 14), at, seat)


# ------------------------------------------------------------ bed, drawers

## The frame of a bed whose head is at +Z. The mattress is separate, so that one can bounce on it.
static func bed_frame(to: Painted, at: Transform3D, wide: float, long: float, colors: Array, trim: Array) -> void:
	for z: float in [-1.0, 1.0]:
		var h := 0.72 if z < 0.0 else 1.28
		var edge := []
		for i in 9:
			var u := i / 8.0 * 2.0 - 1.0
			edge.append(Vector2(u * (wide * 0.5 - 0.03), h - 0.2 + 0.2 * (1.0 - u * u)))
		edge.append(Vector2(wide * 0.5 - 0.03, 0.14))
		edge.append(Vector2(-wide * 0.5 + 0.03, 0.14))
		edge.reverse()
		to.add(Painted.plate(edge, 0.07, 0.02), _at(at, 0.0, 0.0, z * long * 0.5), colors, 0.8)
		for x: float in [-1.0, 1.0]:
			to.add(Painted.lathe([Vector2(0.045, 0.0), Vector2(0.06, 0.1), Vector2(0.05, 0.16), Vector2(0.055, h - 0.1), Vector2(0.075, h - 0.04), Vector2(0.045, h), Vector2(0.08, h + 0.07), Vector2(0.06, h + 0.14), Vector2(0.0, h + 0.17)], 9), _at(at, x * wide * 0.5, 0.0, z * long * 0.5), colors, 0.7)
		to.add(Painted.relief(Parts.picture("moon" if z > 0.0 else "heart", 0.42 if z > 0.0 else 0.3), 0.02, 0.006), _at(at, 0.0, h - 0.27 if z > 0.0 else h - 0.26, z * long * 0.5 - 0.035), trim)
	for x: float in [-1.0, 1.0]:
		to.add(Painted.block(Vector3(0.05, 0.2, long), 0.014), _at(at, x * wide * 0.5, 0.26), colors, 0.8)


## Mattress, patchwork quilt and two pillows for it: its foot is at y 0, its top `h` high.
static func bedding(to: Painted, at: Transform3D, wide: float, long: float, h: float) -> void:
	to.add(Painted.block(Vector3(wide - 0.08, h * 0.62, long - 0.08), 0.06), _at(at, 0.0, h * 0.42), LINEN, 0.3)
	var nx := 5
	var nz := 5
	var from := -long * 0.5 + 0.02
	var to_z := long * 0.24
	var sx := (wide - 0.02) / nx
	var sz := (to_z - from) / nz
	for i in nx:
		for j in nz:
			var up := h * 0.76 + 0.035 * sin((i + 0.5) / nx * PI)
			to.add(Painted.block(Vector3(sx * 0.99, 0.075, sz * 0.99), 0.03), _at(at, -wide * 0.5 + 0.01 + (i + 0.5) * sx, up, from + (j + 0.5) * sz), PATCHES[(i * 2 + j * 3 + (i * j) % 3) % PATCHES.size()])
	for s: float in [-1.0, 1.0]:
		for j in nz:
			to.add(Painted.block(Vector3(0.05, h * 0.42, sz * 0.97), 0.018), _at(at, s * (wide * 0.5 - 0.002), h * 0.58, from + (j + 0.5) * sz, Vector3(0.0, 0.0, s * 4.0)), PATCHES[(j * 3 + (1 if s > 0.0 else 4)) % PATCHES.size()])
	to.add(Painted.bar([Vector3(-wide * 0.5, h * 0.84, to_z + 0.03), Vector3(0.0, h * 0.84 + 0.05, to_z + 0.03), Vector3(wide * 0.5, h * 0.84, to_z + 0.03)], 0.17, 0.06, Vector3.UP, 0.025, 3), at, LINEN)
	for s: float in [-1.0, 1.0]:
		to.add(Painted.block(Vector3(wide * 0.42, 0.17, 0.38), 0.08), _at(at, s * wide * 0.23, h * 0.86, long * 0.36, Vector3(-20.0, s * -4.0, 0.0)), LINEN if s < 0.0 else PATCHES[5])


## A chest of drawers `size` big. `open`: how far each drawer stands out, from the lowest up; each is a step.
static func drawers(to: Painted, at: Transform3D, size: Vector3, open: Array, colors: Array, front: Array, knob: Array) -> void:
	var foot := 0.08
	var n := open.size()
	var h := (size.y - foot - 0.09) / n
	to.add(Painted.block(Vector3(size.x, size.y - foot - 0.05, size.z), 0.025), _at(at, 0.0, foot + (size.y - foot - 0.05) * 0.5), colors, 0.7)
	to.add(Painted.block(Vector3(size.x + 0.12, 0.07, size.z + 0.1), 0.02), _at(at, 0.0, size.y - 0.035), _wood(colors, 0.06), 0.7)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			to.put(Painted.ball(0.075, 8, 5), at * Vector3(x * (size.x * 0.5 - 0.08), 0.05, z * (size.z * 0.5 - 0.08)), _wood(colors))
	for i in n:
		var y := foot + 0.03 + (i + 0.5) * h
		var far: float = open[i]
		var z := -size.z * 0.5 - far
		to.add(Painted.block(Vector3(size.x - 0.1, h - 0.04, 0.06), 0.02), _at(at, 0.0, y, z - 0.01), front, 0.6)
		for s: float in [-1.0, 1.0]:
			to.add(Painted.relief(Parts.picture("heart", h * 0.34), 0.012, 0.004), _at(at, s * size.x * 0.12, y, z - 0.04), knob)
			to.put(Painted.ball(0.05, 9, 6), at * Vector3(s * size.x * 0.3, y, z - 0.075), knob)
			if far > 0.05:
				to.add(Painted.block(Vector3(0.035, h - 0.08, far), 0.008), _at(at, s * (size.x * 0.5 - 0.08), y, -size.z * 0.5 - far * 0.5), PINE, 0.6)
		if far > 0.05:
			to.add(Painted.block(Vector3(size.x - 0.16, 0.03, far), 0.006), _at(at, 0.0, y - h * 0.5 + 0.05, -size.z * 0.5 - far * 0.5), PINE, 0.6)


## Clothes that lie in an open drawer: folded, in all colours.
static func folded(to: Painted, at: Transform3D, wide: float, deep: float, count: int, first := 0) -> void:
	for i in count:
		to.add(Painted.block(Vector3(wide / count * 0.94, 0.14, deep), 0.045), _at(at, (i + 0.5) / count * wide - wide * 0.5, 0.07, 0.0, Vector3(0.0, 3.0 * (i % 3 - 1), 0.0)), PATCHES[(i * 2 + first) % PATCHES.size()])


# ------------------------------------------------------------ clocks

## A clock for the wall with a door for its cuckoo: "house", "sun", "mushroom", "tower", "heart". Its middle is the middle of its
## face. Gives where things that move are: {"r": radius of the face, "door": where the cuckoo waits, "swing": where the pendulum hangs}.
static func clock(to: Painted, at: Transform3D, what: String, s: float, colors: Array, top: Array) -> Dictionary:
	var dark := [Color("4a3230"), Color("33242a")]
	var r := 0.15 * s
	var door := Vector3(0.0, 0.29, -0.1) * s
	var swing := Vector3(0.0, -0.2, -0.05) * s
	match what:
		"house":
			to.add(Painted.block(Vector3(0.44, 0.5, 0.2) * s, 0.02 * s), _at(at, 0.0, 0.04 * s, -0.1 * s), colors, 0.7)
			to.add(Painted.plate([Vector2(-0.22, 0.0) * s, Vector2(0.22, 0.0) * s, Vector2(0.0, 0.26) * s], 0.2 * s, 0.01), _at(at, 0.0, 0.28 * s, -0.1 * s), colors, 0.7)
			for k: float in [-1.0, 1.0]:
				to.add(Painted.bar([Vector3(k * 0.0, 0.58, 0.0) * s, Vector3(k * 0.2, 0.36, 0.0) * s, Vector3(k * 0.36, 0.23, 0.0) * s], 0.27 * s, 0.045 * s, Vector3(k * 0.7, 0.7, 0.0), 0.012 * s), _at(at, 0.0, 0.0, -0.11 * s), top, 0.7)
				to.add(Painted.relief(Parts.picture("heart", 0.09 * s), 0.02 * s, 0.006), _at(at, k * 0.16 * s, -0.16 * s, -0.2 * s), top)
			to.add(Painted.block(Vector3(0.54, 0.05, 0.25) * s, 0.012), _at(at, 0.0, -0.22 * s, -0.1 * s), top, 0.7)
			door = Vector3(0.0, 0.24, -0.2) * s
		"sun":
			for k in 10:
				var a := k * TAU / 10.0
				to.add(Painted.plate([Vector2(-0.075, 0.0) * s, Vector2(0.075, 0.0) * s, Vector2(0.0, 0.17) * s], 0.05 * s, 0.012), at * Transform3D(Basis(Vector3.BACK, a), Vector3(-sin(a) * 0.24, cos(a) * 0.24, -0.05) * s), top if k % 2 == 0 else Pal.GINGER)
			to.add(Painted.lathe([Vector2(0.27, 0.0) * s, Vector2(0.27, 0.12) * s, Vector2(0.22, 0.17) * s, Vector2(0.0, 0.17) * s], 18), at * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO), colors)
			to.add(Painted.block(Vector3(0.18, 0.2, 0.15) * s, 0.02 * s), _at(at, 0.0, 0.33 * s, -0.08 * s), colors)
			for k: float in [-1.0, 1.0]:
				to.add(Painted.bar([Vector3(0.0, 0.5, 0.0) * s, Vector3(k * 0.15, 0.38, 0.0) * s], 0.2 * s, 0.03 * s, Vector3(k * 0.6, 0.8, 0.0), 0.008), _at(at, 0.0, 0.0, -0.09 * s), top)
			door = Vector3(0.0, 0.33, -0.155) * s
			swing = Vector3(0.0, -0.25, -0.05) * s
		"mushroom":
			to.add(Painted.lathe([Vector2(0.17, -0.24) * s, Vector2(0.2, -0.1) * s, Vector2(0.17, 0.1) * s, Vector2(0.16, 0.2) * s], 14), _at(at, 0.0, 0.0, -0.04 * s), colors)
			to.add(Painted.lathe([Vector2(0.0, 0.14) * s, Vector2(0.3, 0.15) * s, Vector2(0.33, 0.21) * s, Vector2(0.27, 0.36) * s, Vector2(0.14, 0.47) * s, Vector2(0.0, 0.5) * s], 16), _at(at, 0.0, 0.0, -0.04 * s), top)
			for it: Array in [[-0.6, 0.27, 0.05], [0.65, 0.26, 0.055], [-1.2, 0.3, 0.05], [1.25, 0.3, 0.05], [0.25, 0.42, 0.04], [-0.3, 0.43, 0.035]]:
				var a: float = it[0]
				var wide := lerpf(0.31, 0.16, clampf((float(it[1]) - 0.24) / 0.2, 0.0, 1.0)) * s
				to.put(Painted.ball(1.0, 8, 5), at * (Vector3(sin(a) * wide, float(it[1]) * s, -cos(a) * wide - 0.04 * s)), Pal.WHITE, Vector3.ZERO, float(it[2]) * s)
			to.add(Painted.relief(Painted.round_edge(r * 1.18, 16), 0.05 * s, 0.01), _at(at, 0.0, 0.0, -0.2 * s), top)
			door = Vector3(0.0, 0.3, -0.3) * s
			swing = Vector3(0.0, -0.2, -0.06) * s
		"tower":
			to.add(Painted.block(Vector3(0.32, 0.8, 0.2) * s, 0.02 * s), _at(at, 0.0, 0.1 * s, -0.1 * s), colors, 0.7)
			to.add(Painted.lathe([Vector2(0.27, 0.48) * s, Vector2(0.25, 0.52) * s, Vector2(0.12, 0.74) * s, Vector2(0.03, 1.0) * s, Vector2(0.0, 1.02) * s], 4), at * Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3(0.0, 0.0, -0.1) * s), top)
			to.put(Painted.ball(0.04 * s, 8, 5), at * (Vector3(0.0, 1.04, -0.1) * s), Parts.GILT)
			to.add(Painted.block(Vector3(0.38, 0.05, 0.25) * s, 0.012), _at(at, 0.0, -0.3 * s, -0.1 * s), top)
			r = 0.125 * s
			door = Vector3(0.0, 0.31, -0.2) * s
			swing = Vector3(0.0, -0.3, -0.05) * s
		_:
			to.add(Painted.plate(Parts.picture("heart", 0.74 * s), 0.16 * s, 0.03 * s), _at(at, 0.0, -0.03 * s, -0.08 * s), colors, 0.5)
			to.add(Painted.relief(Painted.round_edge(r * 1.2, 16), 0.03 * s, 0.01), _at(at, 0.0, 0.0, -0.16 * s), top)
			to.add(Painted.block(Vector3(0.18, 0.2, 0.14) * s, 0.02 * s), _at(at, 0.0, 0.33 * s, -0.08 * s), top)
			for k: float in [-1.0, 1.0]:
				to.add(Painted.bar([Vector3(0.0, 0.5, 0.0) * s, Vector3(k * 0.15, 0.38, 0.0) * s], 0.2 * s, 0.03 * s, Vector3(k * 0.6, 0.8, 0.0), 0.008), _at(at, 0.0, 0.0, -0.09 * s), colors)
			door = Vector3(0.0, 0.33, -0.15) * s
			swing = Vector3(0.0, -0.32, -0.05) * s
	var front: float = {"house": -0.202, "sun": -0.172, "mushroom": -0.25, "tower": -0.202}.get(what, -0.188) * s
	face(to, _at(at, 0.0, 0.0, front), r)
	# The hole of the cuckoo, with its perch.
	to.add(Painted.relief(_arch(0.058 * s, 0.13 * s), 0.008, 0.0), _at(at, door.x, door.y - 0.07 * s, door.z - 0.002), dark)
	to.add(Painted.block(Vector3(0.15, 0.022, 0.06) * s, 0.005), _at(at, 0.0, door.y - 0.08 * s, door.z - 0.025 * s), top)
	# Two weights on chains.
	for k: float in [-1.0, 1.0]:
		var long := (0.36 if k < 0.0 else 0.5) * s
		to.add(Painted.tube([Vector3(k * 0.075 * s, swing.y + 0.02, -0.12 * s), Vector3(k * 0.075 * s, swing.y - long, -0.12 * s)], 0.006 * s, 4, 1), at, Parts.GILT)
		to.add(Painted.lathe([Vector2(0.0, -0.13) * s, Vector2(0.03, -0.09) * s, Vector2(0.036, -0.04) * s, Vector2(0.015, 0.0) * s], 7), _at(at, k * 0.075 * s, swing.y - long, -0.12 * s), NUT)
	return {"r": r, "door": door, "swing": swing, "face": front - 0.16 * r}


## The face of a clock without its hands: white, with a ring and a mark for each hour.
static func face(to: Painted, at: Transform3D, r: float, ring := Parts.GILT) -> void:
	to.add(Painted.relief(Painted.round_edge(r * 1.1, 18), r * 0.1, r * 0.05), at, ring)
	to.add(Painted.relief(Painted.round_edge(r * 0.96, 18), r * 0.14, 0.0), at, Pal.WHITE)
	for k in 12:
		var a := k * TAU / 12.0
		var long := 0.2 if k % 3 == 0 else 0.1
		to.add(Painted.bar([Vector3(sin(a) * r * 0.88, cos(a) * r * 0.88, -r * 0.145), Vector3(sin(a) * r * (0.88 - long), cos(a) * r * (0.88 - long), -r * 0.145)], r * (0.08 if k % 3 == 0 else 0.05), 0.003, Vector3.FORWARD, 0.0), at, Pal.DARK)


static func _arch(half: float, high: float) -> Array:
	var edge := [Vector2(-half, 0.0), Vector2(half, 0.0)]
	for i in 7:
		var a := i * PI / 6.0
		edge.append(Vector2(cos(a) * half, high - half + sin(a) * half))
	return edge


## The bird of a clock, about 9 cm: it looks along -Z.
static func cuckoo(to: Painted) -> void:
	to.add(Painted.ball(1.0, 9, 6), Transform3D(Basis.IDENTITY.scaled(Vector3(0.032, 0.036, 0.046)), Vector3(0.0, 0.0, 0.0)), Pal.YELLOW)
	to.put(Painted.ball(0.031, 9, 6), Vector3(0.0, 0.037, -0.028), Pal.YELLOW)
	to.add(Painted.lathe([Vector2(0.015, 0.0), Vector2(0.0, 0.032)], 6), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.034, -0.055)), Pal.RED)
	to.add(Painted.plate([Vector2(-0.016, 0.0), Vector2(0.016, 0.0), Vector2(0.018, 0.022), Vector2(0.004, 0.014), Vector2(-0.006, 0.026), Vector2(-0.014, 0.014)], 0.01, 0.002), Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.0, 0.064, -0.026)), Pal.RED)
	to.add(Painted.plate([Vector2(-0.018, 0.0), Vector2(0.018, 0.0), Vector2(0.028, 0.05), Vector2(-0.028, 0.05)], 0.012, 0.003), Transform3D(Basis(Vector3.RIGHT, 1.1), Vector3(0.0, 0.0, 0.036)), Pal.GINGER)
	for s: float in [-1.0, 1.0]:
		to.put(Painted.ball(0.007, 5, 3), Vector3(s * 0.021, 0.045, -0.05), Pal.DARK)
		to.add(Painted.ball(1.0, 7, 4), Transform3D(Basis(Vector3.UP, s * 0.16).scaled_local(Vector3(0.009, 0.022, 0.034)), Vector3(s * 0.031, 0.0, 0.006)), Pal.GINGER)


## A pendulum, 1 long, that hangs from its place.
static func pendulum(to: Painted) -> void:
	to.add(Painted.bar([Vector3(0.0, 0.0, 0.0), Vector3(0.0, -0.86, 0.0)], 0.035, 0.012, Vector3.FORWARD, 0.0), Transform3D.IDENTITY, NUT)
	to.add(Painted.lathe([Vector2(0.0, -0.02), Vector2(0.11, -0.012), Vector2(0.13, 0.0), Vector2(0.11, 0.022), Vector2(0.0, 0.034)], 14), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, -0.88, 0.0)), Parts.GILT)


## A hand of a clock, 1 long.
static func hand(to: Painted, wide: float) -> void:
	to.add(Painted.relief([Vector2(-wide * 0.3, -0.12), Vector2(wide * 0.3, -0.12), Vector2(wide * 0.5, 0.6), Vector2(0.0, 1.0), Vector2(-wide * 0.5, 0.6)], 0.04, 0.0), Transform3D.IDENTITY, Pal.DARK)
	to.add(Painted.relief(Painted.round_edge(wide * 0.7, 8), 0.06, 0.02), Transform3D.IDENTITY, Pal.RED)


## A clock as tall as a grown cat, `h` metres; its door is separate. Gives the same as clock().
static func tall_clock(to: Painted, at: Transform3D, h: float, colors: Array, trim: Array) -> Dictionary:
	var w := h * 0.25
	var dark := [Color("4a3230"), Color("33242a")]
	to.add(Painted.block(Vector3(w * 1.3, h * 0.2, w * 0.95), 0.02), _at(at, 0.0, h * 0.1, -w * 0.45), colors, 0.7)
	to.add(Painted.block(Vector3(w, h * 0.5, w * 0.12), 0.012), _at(at, 0.0, h * 0.43, -w * 0.08), dark)
	for s: float in [-1.0, 1.0]:
		to.add(Painted.block(Vector3(w * 0.14, h * 0.52, w * 0.78), 0.016), _at(at, s * w * 0.48, h * 0.45, -w * 0.4), colors, 0.7)
		to.add(Painted.lathe([Vector2(0.05, 0.0) * w, Vector2(0.07, 0.03) * w, Vector2(0.05, 0.1) * w, Vector2(0.05, 0.9) * w, Vector2(0.08, 0.96) * w, Vector2(0.0, 1.06) * w], 7), _at(at, s * w * 0.62, h * 0.7, -w * 0.86), trim)
	to.add(Painted.block(Vector3(w * 1.36, h * 0.035, w * 1.0), 0.014), _at(at, 0.0, h * 0.21, -w * 0.46), trim, 0.7)
	to.add(Painted.block(Vector3(w * 1.24, h * 0.26, w * 0.86), 0.02), _at(at, 0.0, h * 0.82, -w * 0.42), colors, 0.7)
	to.add(Painted.block(Vector3(w * 1.46, h * 0.035, w * 1.08), 0.014), _at(at, 0.0, h * 0.705, -w * 0.46), trim, 0.7)
	# A round top with the ears of a cat.
	var crown := [Vector2(-w * 0.72, 0.0), Vector2(w * 0.72, 0.0)]
	for i in 7:
		var a := i * PI / 6.0
		crown.append(Vector2(cos(a) * w * 0.62, sin(a) * w * 0.34 + 0.02))
	to.add(Painted.plate(crown, w * 0.95, 0.02), _at(at, 0.0, h * 0.95, -w * 0.44), trim, 0.6)
	for s: float in [-1.0, 1.0]:
		to.add(Painted.plate([Vector2(-w * 0.16, 0.0), Vector2(w * 0.16, 0.0), Vector2(s * w * 0.05, w * 0.34)], w * 0.2, 0.014), _at(at, s * w * 0.42, h * 0.95 + w * 0.2, -w * 0.5), trim)
	face(to, _at(at, 0.0, h * 0.83, -w * 0.855), w * 0.44)
	return {"r": w * 0.44, "door": Vector3(0.0, h * 0.2, -w * 0.8), "swing": Vector3(0.0, h * 0.68, -w * 0.3), "face": -w * 0.855 - 0.02, "up": h * 0.83, "wide": w, "high": h * 0.47}


# ------------------------------------------------------------ lamps, pictures

## A lampshade on its cord, hung from `at`: "cone", "bell", "drum", "tulip". It shines.
static func lamp(to: Painted, at: Transform3D, cord: float, r: float, what: String, colors: Array, trim: Array) -> void:
	to.add(Painted.tube([Vector3.ZERO, Vector3(0.0, -cord, 0.0)], 0.01, 4, 1), at, Pal.DARK)
	var there := _at(at, 0.0, -cord)
	var shape := []
	match what:
		"cone": shape = [Vector2(1.0, -0.85), Vector2(0.98, -0.8), Vector2(0.2, 0.0), Vector2(0.0, 0.02)]
		"bell": shape = [Vector2(1.0, -0.95), Vector2(0.86, -0.8), Vector2(0.68, -0.4), Vector2(0.45, -0.1), Vector2(0.15, 0.0), Vector2(0.0, 0.02)]
		"drum": shape = [Vector2(0.92, -0.95), Vector2(0.9, -0.9), Vector2(0.76, -0.12), Vector2(0.7, -0.08), Vector2(0.0, -0.02)]
		_: shape = [Vector2(0.7, -1.05), Vector2(0.92, -0.8), Vector2(0.95, -0.5), Vector2(0.6, -0.14), Vector2(0.15, 0.0), Vector2(0.0, 0.02)]
	var line := []
	for p: Vector2 in shape:
		line.append(p * r)
	to.add(Painted.lathe(line, 14), there, colors)
	var low: Vector2 = shape[0]
	to.add(Painted.lathe([Vector2(0.0, low.y * r + 0.012), Vector2(low.x * r * 0.97, low.y * r + 0.012)], 14), there, GLOW)
	var hem := []
	for i in 13:
		var a := i * TAU / 12.0
		hem.append(Vector3(sin(a) * low.x * r, low.y * r, cos(a) * low.x * r))
	to.add(Painted.tube(hem, 0.016, 5, 1), there, trim)
	to.put(Painted.ball(r * 0.2, 9, 6), there * Vector3(0.0, low.y * r - r * 0.04, 0.0), GLOW)


## A picture in its frame, `w` wide: "cat", "heart", "fish", "moon", "star".
static func framed(to: Painted, at: Transform3D, w: float, h: float, wood: Array, ground: Array, what: String, colors: Array) -> void:
	to.add(Painted.block(Vector3(w, h, 0.035), 0.012), _at(at, 0.0, 0.0, -0.018), wood, 0.6)
	to.add(Painted.relief([Vector2(-w * 0.41, -h * 0.4), Vector2(w * 0.41, -h * 0.4), Vector2(w * 0.41, h * 0.4), Vector2(-w * 0.41, h * 0.4)], 0.008, 0.0), _at(at, 0.0, 0.0, -0.034), ground)
	to.add(Painted.relief(Parts.picture(what, minf(w, h) * 0.6), 0.012, 0.003), _at(at, 0.0, 0.0, -0.038), colors)


# ------------------------------------------------------------ the workshop

## A saw as long as a boat, for a sign: `long` metres, `high` at its handle. Its middle is at `at`, its teeth are below.
static func great_saw(to: Painted, at: Transform3D, long: float, high: float) -> void:
	var edge := []
	var teeth := roundi(long / 0.17)
	for i in teeth:
		var x := lerpf(-long * 0.5, long * 0.5, float(i) / teeth)
		var low := -high * 0.5
		edge.append(Vector2(x, low))
		edge.append(Vector2(x + long / teeth * 0.32, low - 0.085))
	edge.append(Vector2(long * 0.5, -high * 0.5))
	edge.append(Vector2(long * 0.5, high * 0.3))
	edge.append(Vector2(long * 0.44, high * 0.4))
	edge.append(Vector2(-long * 0.5, high * 0.52))
	to.add(Painted.plate(edge, 0.05, 0.006), at, STEEL, 0.4)
	# Its handle is of red wood, with a hole for the hand, and three rivets.
	var grip := _at(at, -long * 0.5 - 0.18, 0.02, 0.0)
	var ring := []
	for p: Vector2 in [Vector2(0.34, 0.33), Vector2(0.02, 0.42), Vector2(-0.3, 0.36), Vector2(-0.36, 0.05), Vector2(-0.3, -0.27), Vector2(-0.02, -0.36), Vector2(0.34, -0.34), Vector2(0.36, 0.0), Vector2(0.34, 0.33)]:
		ring.append(Vector3(p.x, p.y, 0.0) * high * 1.05)
	to.add(Painted.tube(ring, high * 0.13, 8, 2), grip, Pal.RED, 0.6)
	for y: float in [-0.24, 0.0, 0.24]:
		to.add(Painted.lathe([Vector2(0.045, 0.0), Vector2(0.035, 0.02), Vector2(0.0, 0.025)], 8), at * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(-long * 0.5 + 0.02, y * high, -high * 0.12)), Parts.GILT)


## A saw for one hand, `long` metres, its teeth toward -Y, its handle at -X.
static func saw(to: Painted, at: Transform3D, long: float, handle := Pal.RED) -> void:
	var edge := []
	for i in 9:
		var x := i / 9.0 * long
		edge.append(Vector2(x, -0.07 * long / 0.5 + x * 0.09))
		edge.append(Vector2(x + long / 27.0, -0.07 * long / 0.5 - 0.014 + x * 0.09))
	edge.append(Vector2(long, -0.02))
	edge.append(Vector2(long, 0.02))
	edge.append(Vector2(0.0, 0.07 * long / 0.5))
	to.add(Painted.plate(edge, 0.008, 0.001), at, STEEL)
	var ring := []
	for p: Vector2 in [Vector2(0.02, 0.14), Vector2(-0.16, 0.12), Vector2(-0.17, -0.12), Vector2(0.02, -0.14), Vector2(0.02, 0.14)]:
		ring.append(Vector3(p.x, p.y, 0.0) * long)
	to.add(Painted.tube(ring, 0.035 * long, 6, 1), at, handle)


static func hammer(to: Painted, at: Transform3D, h: float) -> void:
	to.add(Painted.tube([Vector3.ZERO, Vector3(0.0, h, 0.0)], [h * 0.05, h * 0.04], 6, 1), at, OAK)
	to.add(Painted.block(Vector3(h * 0.42, h * 0.15, h * 0.13), h * 0.03), _at(at, 0.0, h), Parts.IRON)


## A plane for smoothing boards.
static func plane(to: Painted, at: Transform3D, long: float) -> void:
	to.add(Painted.block(Vector3(long, long * 0.2, long * 0.24), long * 0.03), _at(at, 0.0, long * 0.1), OAK, 0.7)
	to.add(Painted.plate([Vector2(-0.05, 0.0) * long, Vector2(0.05, 0.0) * long, Vector2(-0.04, 0.24) * long, Vector2(-0.1, 0.24) * long], long * 0.15, 0.004), _at(at, 0.0, long * 0.16), STEEL)
	to.put(Painted.ball(long * 0.075, 8, 5), at * Vector3(long * 0.34, long * 0.27, 0.0), Pal.RED)


## Curls of shaved wood lying about within `r`.
static func shavings(to: Painted, at: Transform3D, r: float, count: int, dice: RandomNumberGenerator) -> void:
	for i in count:
		var a := dice.randf() * TAU
		var far := sqrt(dice.randf()) * r
		var size := dice.randf_range(0.03, 0.055)
		var line := []
		for k in 8:
			var t := k / 7.0
			var turn := t * TAU * 1.25
			line.append(Vector3((t - 0.5) * size * 1.6, size * (1.0 - 0.45 * t) * cos(turn), size * (1.0 - 0.45 * t) * sin(turn)))
		to.add(Painted.bar(line, size * 0.8, 0.004, Vector3.RIGHT, 0.0, 0), at * Transform3D(Basis(Vector3.UP, dice.randf() * TAU), Vector3(cos(a) * far, size * 0.9, sin(a) * far)), [PINE, LINEN, OAK][i % 3])


## A stack of boards.
static func boards(to: Painted, at: Transform3D, long: float, wide: float, rows: int, dice: RandomNumberGenerator) -> void:
	for j in rows:
		if j % 2 == 0:
			for x: float in [-0.36, 0.36]:
				to.add(Painted._box(Vector3(0.06, 0.04, wide)), _at(at, x * long, 0.02 + j * 0.09), NUT)
		for i in 3:
			to.add(Painted.block(Vector3(long * dice.randf_range(0.92, 1.05), 0.045, wide / 3.0 * 0.94), 0.01), _at(at, dice.randf_range(-0.04, 0.04), 0.065 + j * 0.09, (i - 1) * wide / 3.0, Vector3(0.0, dice.randf_range(-1.5, 1.5), 0.0)), Painted.tone([PINE, OAK][(i + j) % 2], dice.randf_range(-0.05, 0.05)), 0.8)


## A log lying along X, its rings to be seen at both ends.
static func log_of(to: Painted, at: Transform3D, long: float, r: float, bark := NUT, sides := 10) -> void:
	var lying := at * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO)
	to.add(Painted.lathe([Vector2(r, -long * 0.5), Vector2(r * 0.97, 0.0), Vector2(r, long * 0.5)], sides), lying, bark, 0.8)
	for s: float in [-1.0, 1.0]:
		var end := at * Transform3D(Basis(Vector3.UP, -s * PI * 0.5), Vector3(s * long * 0.5, 0.0, 0.0))
		to.add(Painted.relief(Painted.round_edge(r, sides), 0.012, 0.004), end, PINE)
		to.add(Painted.relief(Painted.round_edge(r * 0.62, sides), 0.017, 0.002), end, OAK)
		to.add(Painted.relief(Painted.round_edge(r * 0.45, sides), 0.021, 0.002), end, PINE)


## A trestle: `wide` along X.
static func trestle(to: Painted, at: Transform3D, wide: float, high: float, colors := OAK) -> void:
	to.add(Painted.block(Vector3(wide, 0.08, 0.09), 0.015), _at(at, 0.0, high - 0.04), colors, 0.7)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			to.add(Painted.bar([Vector3(x * wide * 0.42, 0.0, z * 0.2), Vector3(x * wide * 0.38, high - 0.03, z * 0.03)], 0.07, 0.045, Vector3.RIGHT, 0.0, 0), at, colors)


## A pot of paint with a drip of its colour down its side.
static func paint_pot(to: Painted, at: Transform3D, r: float, colors: Array) -> void:
	to.add(Painted.lathe([Vector2(r * 0.95, 0.0), Vector2(r, r * 0.1), Vector2(r, r * 1.7), Vector2(r * 1.06, r * 1.75), Vector2(r * 0.9, r * 1.8), Vector2(r * 0.88, r * 1.6)], 10), at, STEEL)
	to.add(Painted.lathe([Vector2(r * 0.9, r * 1.62), Vector2(0.0, r * 1.66)], 10), at, colors)
	to.add(Painted.relief([Vector2(-0.5, 0.95) * r, Vector2(-0.35, 0.3) * r, Vector2(-0.15, 0.9) * r, Vector2(0.05, 0.55) * r, Vector2(0.25, 0.95) * r, Vector2(0.55, 1.75) * r, Vector2(-0.6, 1.75) * r], r * 0.1, 0.002), _at(at, 0.0, 0.0, -r * 0.97), colors)


static func sample(a := "chairs", c := "clocks", d := "tools") -> Dictionary:
	var them := {}
	var dice := RandomNumberGenerator.new()
	for what: String in [a, c, d]:
		var it := Painted.new()
		var at := func(x: float, y := 0.0, z := 0.0, turn := 0.0) -> Transform3D: return Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), Vector3(x, y, z))
		match what:
			"chairs":
				chair(it, at.call(-1.0, 0.0, 0.0, 20.0), 0.4, 0.36, Pal.RED, Pal.CREAM, "heart")
				chair(it, at.call(-0.4, 0.0, 0.0, 20.0), 0.4, 0.36, TEAL, Pal.YELLOW, "cat")
				chair(it, at.call(0.2, 0.0, 0.0, 20.0), 0.4, 0.36, OAK, Pal.RED, "slats")
				chair(it, at.call(0.8, 0.0, 0.0, 200.0), 0.4, 0.36, Pal.YELLOW, TEAL, "round")
				armchair(it, at.call(1.7, 0.0, 0.0, 20.0), 0.95, TEAL, Pal.YELLOW)
				stool(it, at.call(2.5), 0.2, 0.4, OAK, Pal.RED)
			"clocks":
				var kinds := ["house", "sun", "mushroom", "tower", "heart"]
				for i in 5:
					clock(it, at.call(i * 0.75 - 1.5, 1.2), kinds[i], 1.0, [OAK, Pal.YELLOW, Pal.CREAM, TEAL, Pal.RED][i], [Pal.RED, Pal.YELLOW, Pal.RED, NUT, Pal.CREAM][i])
				tall_clock(it, at.call(2.4), 1.9, NUT, OAK)
				cuckoo(it)
			"bed":
				bed_frame(it, at.call(0.0), 1.45, 2.0, TEAL, Pal.YELLOW)
				bedding(it, at.call(0.0, 0.1), 1.4, 1.95, 0.55)
				drawers(it, at.call(2.2), Vector3(1.3, 1.62, 0.55), [0.95, 0.65, 0.35, 0.1], TEAL, Pal.CREAM, Pal.YELLOW)
			_:
				great_saw(it, at.call(0.0, 1.8), 4.0, 0.7)
				saw(it, at.call(-1.6, 0.9), 0.5)
				hammer(it, at.call(-0.8, 0.7), 0.3)
				plane(it, at.call(-0.3, 0.7), 0.3)
				shavings(it, at.call(0.2, 0.0), 0.5, 14, dice)
				boards(it, at.call(1.6), 1.6, 0.5, 4, dice)
				log_of(it, at.call(-1.4, 0.2), 1.2, 0.18)
				trestle(it, at.call(0.3, 0.0, 0.6), 1.0, 0.6)
				paint_pot(it, at.call(0.6, 0.0, -0.2), 0.09, Pal.RED)
				lamp(it, at.call(0.6, 1.4), 0.2, 0.22, "bell", TEAL, Pal.YELLOW)
				framed(it, at.call(1.2, 1.1), 0.4, 0.5, OAK, Pal.CREAM, "cat", Pal.DARK)
		them[what] = it.shown()
	return them
