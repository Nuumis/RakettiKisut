extends RefCounted
## What a clothes shop is full of: garments on hangers, dress forms, spools of thread, buttons, ribbons, hat boxes, a
## sewing machine. Like the goods of wares.gd they are all painted into one mesh (`to`, a Painted), so that however many
## there are costs no draw. `at` is where a thing stands (its front toward -Z), or the hook it hangs from.
##
## Real garments of the game (clothes.gd) can be painted in as well: real(to, at, id) puts one there in its own shape and
## colours. Only those without a pattern look quite right (plain_ones() lists them); a patterned one is a node: piece().

const Pal := preload("res://scripts/pal.gd")
const Painted := preload("res://scripts/painted.gd")
const Parts := preload("res://scripts/building_parts.gd")
const Items := preload("res://scripts/items.gd")
const Outfit := preload("res://scripts/outfit.gd")

const LINEN := [Color("f3e6c4"), Color("cdb78c")]
const BONE := [Color("fbf4dc"), Color("d9cba6")]
const STEEL := [Color("dfe5dc"), Color("9fa8a4")]
const TAPE := [Color("f6d568"), Color("cfa23c")]
const INK := [Color("5a3a2c"), Color("43291f")]
## The colours of thread, cloth and ribbon, in the order of the rainbow.
const RAINBOW := [[Color("da2c38"), Color("a31f33")], [Color("ee7f5a"), Color("c25a42")], [Color("f0a94a"), Color("c27e34")], [Color("f2cf55"), Color("c9a132")],
		[Color("a9cf78"), Color("76a35c")], [Color("4f9d7c"), Color("2f7560")], [Color("6fb7bd"), Color("46898f")], [Color("6f93b0"), Color("4a6c88")],
		[Color("9a8cc4"), Color("6f6299")], [Color("c78ac0"), Color("995f94")], [Color("ee8a8a"), Color("c9606a")]]


static func _at(at: Transform3D, x: float, y: float, z := 0.0, turn := Vector3.ZERO, size := Vector3.ONE) -> Transform3D:
	return at * Transform3D(Basis.from_euler(turn * (PI / 180.0)).scaled_local(size), Vector3(x, y, z))


## A ring of points round the y axis, for Painted.sheet(): from the lower ring to the upper one it is seen from outside.
static func ring(rx: float, rz: float, y: float, many: int, folds := 0, deep := 0.0, turn := 0.0) -> Array:
	var it := []
	for i in many:
		var a := TAU * i / many + turn
		var k := 1.0 + deep * cos(a * folds)
		it.append(Vector3(sin(a) * rx * k, y, cos(a) * rz * k))
	return it


# ------------------------------------------------------------ on hangers

## A wooden hanger, its hook over the rail at `at`.
static func hanger(to: Painted, at: Transform3D, wood := Parts.TIMBER_PALE) -> void:
	to.add(Painted.tube([Vector3(-0.014, -0.012, 0), Vector3(0.0, 0.014, 0), Vector3(0.016, 0.0, 0), Vector3(0.0, -0.03, 0)], 0.004, 4, 1), at, STEEL)
	to.add(Painted.bar([Vector3(-0.115, -0.07, 0), Vector3(0.0, -0.032, 0), Vector3(0.115, -0.07, 0)], 0.022, 0.018, Vector3.UP, 0.0), at, wood)


## A garment on its hanger, about as big as the child wears it: "dress", "shirt", "coat", "skirt", "trousers", "knit" or
## "overall". `trim`: collar, cuffs and hem; `stripe`: colours of stripes across it, if it has some.
static func hung(to: Painted, at: Transform3D, what: String, colors: Array, trim: Array, stripe: Array = []) -> void:
	hanger(to, at)
	var it := _at(at, 0.0, -0.045)
	var rows: Array  # below the shoulders, half as wide, half as deep, its folds
	var sleeves := 0.0
	var fat := 0.036
	match what:
		"dress":
			rows = [[0.0, 0.055, 0.04, 0.0], [0.03, 0.118, 0.05, 0.0], [0.12, 0.112, 0.055, 0.0], [0.2, 0.098, 0.052, 0.02], [0.29, 0.142, 0.075, 0.1], [0.37, 0.182, 0.098, 0.14], [0.405, 0.196, 0.106, 0.15]]
			sleeves = 0.1
			fat = 0.042
		"shirt":
			rows = [[0.0, 0.055, 0.04, 0.0], [0.03, 0.122, 0.048, 0.0], [0.11, 0.118, 0.05, 0.0], [0.17, 0.118, 0.05, 0.03], [0.225, 0.122, 0.052, 0.05], [0.25, 0.124, 0.053, 0.05]]
			sleeves = 0.12
		"knit":
			rows = [[0.0, 0.06, 0.05, 0.0], [0.03, 0.13, 0.062, 0.0], [0.11, 0.132, 0.068, 0.0], [0.17, 0.134, 0.068, 0.0], [0.225, 0.13, 0.062, 0.04], [0.262, 0.118, 0.055, 0.04]]
			sleeves = 0.2
			fat = 0.045
		"coat":
			rows = [[0.0, 0.06, 0.05, 0.0], [0.03, 0.134, 0.065, 0.0], [0.13, 0.13, 0.07, 0.0], [0.22, 0.128, 0.07, 0.03], [0.31, 0.15, 0.08, 0.07], [0.37, 0.164, 0.088, 0.08], [0.395, 0.168, 0.09, 0.08]]
			sleeves = 0.2
			fat = 0.046
		"skirt":
			rows = [[0.03, 0.094, 0.05, 0.0], [0.06, 0.096, 0.052, 0.04], [0.13, 0.135, 0.075, 0.13], [0.21, 0.17, 0.095, 0.17], [0.25, 0.184, 0.102, 0.18]]
		"overall":
			rows = [[0.05, 0.058, 0.045, 0.0], [0.13, 0.085, 0.052, 0.0], [0.2, 0.108, 0.056, 0.0], [0.27, 0.112, 0.058, 0.0]]
		_:
			rows = [[0.03, 0.094, 0.048, 0.0], [0.06, 0.096, 0.05, 0.0], [0.13, 0.108, 0.056, 0.0]]
	var rings := []
	for row: Array in rows:
		rings.append(ring(row[1], row[2], -float(row[0]), 10, 5, row[3]))
	var last := rows.size() - 2
	for i in rows.size() - 1:
		var paint := colors
		if i == last and what in ["dress", "coat", "skirt", "knit"] or i == 0 and what in ["skirt", "trousers"]:
			paint = trim
		elif stripe.size() > 0 and i % 2 == 1:
			paint = stripe
		to.add(Painted.sheet([rings[i + 1], rings[i]], true), it, paint)
	if what in ["overall", "trousers"]:
		var top := -float(rows[-1][0])
		for s: float in [-1.0, 1.0]:
			var x := s * float(rows[-1][1]) * 0.52
			to.add(Painted.tube([Vector3(x * 0.95, top + 0.03, 0), Vector3(x * 1.08, top - 0.11, 0), Vector3(x * 1.12, top - 0.24, 0)], [0.06, 0.055, 0.06], 7, 1), it, colors)
			to.add(Painted.tube([Vector3(x * 1.11, top - 0.215, 0), Vector3(x * 1.12, top - 0.245, 0)], 0.064, 7, 1), it, trim)
			if what == "overall":
				to.add(Painted.bar([Vector3(s * 0.05, -0.06, -0.04), Vector3(s * 0.066, 0.0, 0.0), Vector3(s * 0.05, -0.1, 0.045)], 0.022, 0.006, Vector3.FORWARD, 0.0, 0), it, colors)
				to.add(Painted.ball(0.012, 6, 3), _at(it, s * 0.05, -0.072, -0.048), trim)
	else:
		to.add(Painted.lathe([Vector2(0.05, -0.012), Vector2(0.066, 0.002), Vector2(0.056, 0.02), Vector2(0.04, 0.008)], 8), _at(it, 0, 0, 0, Vector3.ZERO, Vector3(1.0, 1.0, 0.76)), trim)
	if sleeves > 0.0:
		for s: float in [-1.0, 1.0]:
			var a := Vector3(s * 0.108, -0.028, 0.0)
			var c := a + Vector3(s * 0.05, -sleeves * 0.92, 0.0)
			to.add(Painted.tube([a, a.lerp(c, 0.5) + Vector3(s * 0.012, 0.0, 0.0), c], [fat, fat * 0.95, fat * 1.02], 5, 1), it, colors if stripe.is_empty() else stripe)
			to.add(Painted.tube([a.lerp(c, 0.88), a.lerp(c, 1.04)], fat * 1.12, 5, 1), it, trim)
	if what == "coat":
		to.add(Painted.bar([Vector3(0.0, -0.02, -0.052), Vector3(0.0, -0.14, -0.071), Vector3(0.0, -0.38, -0.092)], 0.02, 0.006, Vector3.FORWARD, 0.0, 0, false), it, trim)
		for i in 3:
			to.add(Painted.ball(0.013, 6, 3), _at(it, 0.026, -0.1 - i * 0.075, -0.068 - i * 0.006), Parts.GILT)
	elif what == "dress":
		bow(to, _at(it, 0.0, -0.2, -0.06), 0.085, trim)


## A rail with garments from `a` to `b` (in the metres of `at`), each 0.15 m from the next, every one a little different.
static func rail(to: Painted, at: Transform3D, a: Vector3, b: Vector3, dice: RandomNumberGenerator, kinds: Array, colors: Array, each := 0.15, wood := Parts.GILT) -> void:
	to.add(Painted.tube([a, b], 0.014, 7, 1), at, wood)
	for end: Vector3 in [a, b]:
		to.add(Painted.ball(0.026, 8, 5), at * Transform3D(Basis.IDENTITY, end), wood)
	var way := (b - a).normalized()
	var long := a.distance_to(b)
	var many := int((long - 0.1) / each)
	var turn := atan2(-way.x, -way.z)
	for i in many:
		var p := a + way * (0.05 + (i + 0.5) * (long - 0.1) / many)
		var main: Array = colors[i % colors.size()]
		var other: Array = [BONE, Pal.CREAM, colors[(i * 3 + 2) % colors.size()], Parts.GILT][dice.randi() % 4]
		var striped: Array = Painted.tone(main, 0.24) if dice.randf() < 0.3 else []
		hung(to, at * Transform3D(Basis(Vector3.UP, turn + dice.randf_range(-0.2, 0.2)), p), kinds[(i * 5 + i / 3) % kinds.size()], main, other, striped)


# ------------------------------------------------------------ forms, hats, boxes

## A dress form on a turned foot. Its neck is `tall` metres over the floor: what is worn on the body hangs from there
## (piece() at the same height). A form as tall as the child: 0.645.
static func form(to: Painted, at: Transform3D, tall := 0.645, cloth := LINEN, wood := Parts.TIMBER) -> void:
	var it := _at(at, 0.0, tall - 0.645)
	# The torso: shoulders, waist and hips, a little narrower than the clothes.
	var rows := []
	for row: Array in [[0.37, 0.05, 0.045], [0.39, 0.085, 0.07], [0.43, 0.086, 0.072], [0.48, 0.074, 0.062], [0.54, 0.088, 0.066], [0.585, 0.094, 0.06], [0.615, 0.06, 0.046], [0.64, 0.036, 0.036], [0.675, 0.034, 0.034]]:
		rows.append(ring(row[1], row[2], row[0], 12))
	to.add(Painted.sheet(rows, true), it, cloth)
	to.put(Painted.lathe([Vector2(0.036, 0.0), Vector2(0.044, 0.006), Vector2(0.03, 0.02), Vector2(0.018, 0.035), Vector2(0.026, 0.055), Vector2(0.0, 0.075)], 9), it * Vector3(0, 0.675, 0), wood)
	to.add(Painted.lathe([Vector2(0.1, 0.0), Vector2(0.095, 0.012), Vector2(0.03, 0.03), Vector2(0.016, 0.06), Vector2(0.022, 0.1), Vector2(0.014, 0.14), Vector2(0.014, tall - 0.24)], 9), at, wood)
	for k in 3:
		var a := k * TAU / 3.0 + 0.5
		to.add(Painted.tube([Vector3(sin(a) * 0.05, 0.03, cos(a) * 0.05), Vector3(sin(a) * 0.15, 0.028, cos(a) * 0.15), Vector3(sin(a) * 0.19, 0.012, cos(a) * 0.19)], [0.016, 0.014, 0.018], 6, 1), at, wood)


## A real garment of the game as a node of its own, with its pattern; `keep`: how many of its triangles.
static func piece(id: String, keep := 0.38) -> Node3D:
	var it := Outfit.piece(id)
	if keep < 1.0:
		for shape: MeshInstance3D in it.find_children("*", "MeshInstance3D", true, false) + ([it] if it is MeshInstance3D else []):
			if shape.mesh is ArrayMesh:
				shape.mesh = Painted.light_mesh(shape.mesh, keep)
	return it


## A real garment painted in: its shape and its colours, without its pattern.
static func real(to: Painted, at: Transform3D, id: String, keep := 0.26) -> void:
	to.pour(Outfit.piece(id), at, 0.0, keep)


## A real hat on a stand `high` metres tall that stands at `at`: its middle over the stand, its rim a little lower
## than the top of it, wherever the hat has been made to sit on a head.
static func on_stand(to: Painted, at: Transform3D, high: float, id: String) -> void:
	var it := Outfit.piece(id)
	var box := _box_of(it, Transform3D.IDENTITY)
	var mid := box.get_center()
	to.pour(it, at * Transform3D(Basis.IDENTITY, Vector3(-mid.x, high - box.position.y - box.size.y * 0.36, -mid.z)), 0.0, 0.3)


static func _box_of(node: Node, at: Transform3D) -> AABB:
	var box := AABB()
	var here := at * (node as Node3D).transform if node is Node3D else at
	if node is MeshInstance3D and (node as MeshInstance3D).mesh:
		box = here * (node as MeshInstance3D).mesh.get_aabb()
	for it: Node in node.get_children():
		var more := _box_of(it, here)
		if more.size != Vector3.ZERO:
			box = more if box.size == Vector3.ZERO else box.merge(more)
	return box


static func has_pattern(id: String) -> bool:
	var it: Dictionary = Items.ITEMS[id]
	var style: Dictionary = Outfit.STYLES.get(it["wear"], {}).get(it.get("style", ""), {})
	return str(it.get("pattern", style.get("pattern", ""))) != ""


## What the shop sells for one part of the body. `who`: "girl" or "boy", or "" for what anybody may wear.
static func sold(part: String, who := "") -> Array:
	var list := []
	for id: String in Items.clothes_for(part):
		var it: Dictionary = Items.ITEMS[id]
		if not it.get("gift", false) and it.get("for", who) == who:
			list.append(id)
	return list


## `count` garments without a pattern, spread over all there are for that part.
static func plain_ones(part: String, count: int) -> Array:
	var all := []
	for id: String in Items.clothes_for(part):
		if not Items.ITEMS[id].get("gift", false) and not has_pattern(id):
			all.append(id)
	if all.size() <= count:
		return all
	var list := []
	for i in count:
		list.append(all[int((i + 0.5) * all.size() / count)])
	return list


## A little turned stand for a hat, its knob `h` metres up.
static func hat_stand(to: Painted, at: Transform3D, h := 0.2, wood := Parts.TIMBER_PALE) -> void:
	to.add(Painted.lathe([Vector2(0.062, 0.0), Vector2(0.058, 0.012), Vector2(0.02, 0.024), Vector2(0.011, 0.05), Vector2(0.016, h * 0.5), Vector2(0.011, h * 0.75), Vector2(0.03, h * 0.82), Vector2(0.05, h * 0.92), Vector2(0.03, h), Vector2(0.0, h)], 8), at, wood)


## A round hat box with stripes and a ribbon. `lid`: false leaves it open (for a kitten).
static func hat_box(to: Painted, at: Transform3D, r: float, h: float, a: Array, c: Array, ribbon := Pal.RED, lid := true) -> void:
	var many := 14
	for k in 2:
		for i in many / 2:
			var from := TAU * (i * 2 + k) / many
			var low := []
			var high := []
			for j in 2:
				var way := Vector3(sin(from + j * TAU / many), 0.0, cos(from + j * TAU / many))
				low.append(way * r)
				high.append(way * r + Vector3(0.0, h, 0.0))
			to.add(Painted.sheet([low, high]), at, a if k == 0 else c)
	if lid:
		to.add(Painted.lathe([Vector2(r * 1.05, h * 0.78), Vector2(r * 1.05, h * 0.99), Vector2(r * 1.0, h * 1.03), Vector2(0.0, h * 1.04)], many), at, a)
		to.add(Painted.lathe([Vector2(r * 1.062, h * 0.8), Vector2(r * 1.062, h * 0.88)], many), at, ribbon)
		bow(to, _at(at, 0.0, h * 1.06 + r * 0.2, 0.0), r * 0.85, ribbon)
	else:
		to.add(Painted.lathe([Vector2(r * 0.96, 0.02), Vector2(r * 0.97, h)], many), _at(at, 0, 0, 0, Vector3.ZERO, Vector3(-1, 1, 1)), Painted.tone(a, -0.1))
		to.add(Painted.lathe([Vector2(r * 1.03, h - 0.03), Vector2(r * 1.03, h), Vector2(r * 0.95, h)], many), at, ribbon)
		to.add(Painted.lathe([Vector2(r * 0.95, h * 0.45), Vector2(r * 0.6, h * 0.55), Vector2(0.0, h * 0.5)], many), at, BONE)


## A bow of ribbon, `size` metres from the knot to the end of a loop, its face toward -Z.
static func bow(to: Painted, at: Transform3D, size: float, colors: Array, tails := 1.0) -> void:
	if size < 0.21:
		for s: float in [-1.0, 1.0]:
			var small := []
			for p: Vector3 in [Vector3(0.0, 0.0, 0.0), Vector3(s * 0.62, 0.32, -0.12), Vector3(s * 1.0, 0.04, 0.02), Vector3(s * 0.55, -0.2, 0.1), Vector3(0.0, 0.0, 0.06)]:
				small.append(p * size)
			to.add(Painted.bar(small, [size * 0.2, size * 0.5, size * 0.54, size * 0.42, size * 0.2], size * 0.07, Vector3.BACK, 0.0, 0), at, colors)
			if tails > 0.0:
				to.add(Painted.bar([Vector3(s * 0.06, -0.06, -0.02) * size, Vector3(s * 0.42, -1.0 * tails, -0.05) * size], [size * 0.18, size * 0.36], size * 0.05, Vector3.FORWARD, 0.0), at, Painted.tone(colors, -0.07))
		to.add(Painted.ball(1.0, 6, 4), _at(at, 0.0, 0.0, -0.03 * size, Vector3.ZERO, Vector3(0.17, 0.2, 0.15) * size), Painted.tone(colors, 0.06))
		return
	for s: float in [-1.0, 1.0]:
		var loop := [Vector3(0.0, 0.0, 0.0), Vector3(s * 0.5, 0.3, -0.16), Vector3(s * 0.96, 0.32, -0.04), Vector3(s * 1.0, 0.0, 0.05), Vector3(s * 0.94, -0.24, 0.0), Vector3(s * 0.45, -0.14, 0.12), Vector3(0.0, 0.0, 0.06)]
		var line := []
		for p: Vector3 in loop:
			line.append(p * size)
		to.add(Painted.bar(line, [size * 0.2, size * 0.42, size * 0.56, size * 0.52, size * 0.5, size * 0.36, size * 0.2], size * 0.06, Vector3.BACK, size * 0.02, 0), at, colors)
		if tails > 0.0:
			to.add(Painted.bar([Vector3(s * 0.06, -0.06, -0.02) * size, Vector3(s * 0.3, -0.5 * tails, -0.08) * size, Vector3(s * 0.42, -1.0 * tails, -0.02) * size], [size * 0.16, size * 0.3, size * 0.36], size * 0.05, Vector3.FORWARD, size * 0.015), at, Painted.tone(colors, -0.07))
	to.add(Painted.ball(1.0, 8, 5), _at(at, 0.0, 0.0, -0.03 * size, Vector3.ZERO, Vector3(0.17, 0.2, 0.15) * size), Painted.tone(colors, 0.06))


# ------------------------------------------------------------ thread, buttons, cloth

## A spool of thread that stands on `at`.
static func spool(to: Painted, at: Transform3D, r: float, h: float, colors: Array, wood := Parts.LOG_END, sides := 8) -> void:
	if sides < 10:
		for y: float in [0.0, h * 0.86]:
			to.add(Painted.lathe([Vector2(0.0, y), Vector2(r, y), Vector2(r, y + h * 0.11), Vector2(0.0, y + h * 0.13)], sides), at, wood)
		to.add(Painted.lathe([Vector2(r * 0.78, h * 0.1), Vector2(r * 0.92, h * 0.5), Vector2(r * 0.78, h * 0.88)], sides), at, colors)
		return
	for y: float in [0.0, h * 0.86]:
		to.add(Painted.lathe([Vector2(0.0, y), Vector2(r, y), Vector2(r * 1.04, y + h * 0.05), Vector2(r, y + h * 0.1), Vector2(r * 0.5, y + h * 0.14), Vector2(0.0, y + h * 0.14)], sides), at, wood)
	var line := []
	var rows := 4 if sides < 12 else 9
	for i in rows * 2 + 1:
		line.append(Vector2(r * ((0.86 if i % 2 == 0 else 0.93) - 0.1 * absf(i / float(rows) - 1.0)), h * lerpf(0.12, 0.88, i / (rows * 2.0))))
	to.add(Painted.lathe(line, sides), at, colors)


## A big button in the XY plane, its face toward -Z, sewn on with a cross of thread.
static func button(to: Painted, at: Transform3D, r: float, colors: Array, thread := Pal.RED, sides := 20) -> void:
	var it := at * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO)
	to.add(Painted.lathe([Vector2(r * 0.96, 0.0), Vector2(r, r * 0.05), Vector2(r * 0.99, r * 0.12), Vector2(r * 0.9, r * 0.18), Vector2(r * 0.76, r * 0.17), Vector2(r * 0.7, r * 0.1), Vector2(0.0, r * 0.09)], sides), it, colors)
	var hole := Painted.round_edge(r * 0.13, 5 if sides < 14 else 8)
	for k in 4:
		var a := (k + 0.5) * PI * 0.5
		to.add(Painted.relief(hole, r * 0.006, 0.001), _at(at, cos(a) * r * 0.33, sin(a) * r * 0.33, -r * 0.092), Painted.tone(colors, -0.45))
	if thread.size() > 0:
		for k in 2:
			var a := (k + 0.5) * PI * 0.5
			var p := Vector3(cos(a), sin(a), 0.0) * r * 0.33
			to.add(Painted.tube([p + Vector3(0, 0, -r * 0.08), p * 0.75 + Vector3(0, 0, -r * 0.15), -p * 0.75 + Vector3(0, 0, -r * 0.15), -p + Vector3(0, 0, -r * 0.08)], r * 0.062, 4, 1), at, thread)


## Rolls of ribbon on rods against a wall, their ends hanging down: `wide` metres, `rows` rods, a rainbow from the left.
static func ribbons(to: Painted, at: Transform3D, wide: float, rows: int, dice: RandomNumberGenerator, wood := Parts.TIMBER_PALE) -> void:
	var side := Basis(Vector3.BACK, PI * 0.5)
	for j in rows:
		var y := 0.12 + j * 0.27
		to.add(Painted.tube([Vector3(-wide * 0.5, y, -0.1), Vector3(wide * 0.5, y, -0.1)], 0.012, 5, 1), at, wood)
		var many := int(wide / 0.115)
		for i in many:
			var r := dice.randf_range(0.068, 0.095)
			var color: Array = Painted.tone(RAINBOW[(int(float(many - 1 - i) / many * 11.0) + 11) % 11], [0.0, 0.16, -0.1][j % 3])
			var x := ((i + 0.5) / many - 0.5) * wide
			var w := dice.randf_range(0.055, 0.082)
			to.add(Painted.lathe([Vector2(0.026, -w * 0.5), Vector2(r, -w * 0.5), Vector2(r, w * 0.5), Vector2(0.026, w * 0.5)], 8), at * Transform3D(side, Vector3(x, y, -0.1)), color)
			var long := dice.randf_range(0.06, 0.17)
			to.add(Painted.bar([Vector3(x, y, -0.1 - r), Vector3(x + 0.006, y - long * 0.6, -0.106 - r), Vector3(x - 0.004, y - long, -0.09 - r)], w * 0.86, 0.006, Vector3.FORWARD, 0.0, 0, false), at, Painted.tone(color, 0.08))
	for s: float in [-1.0, 1.0]:
		to.add(Painted.block(Vector3(0.035, rows * 0.27 + 0.06, 0.16), 0.01), _at(at, s * (wide * 0.5 + 0.015), rows * 0.135, -0.07), wood, 0.6)


## A bolt of cloth lying on `at` along x, its end hanging `drop` metres down before it if `drop` is more than 0.
static func bolt(to: Painted, at: Transform3D, long: float, r: float, colors: Array, dots: Array = [], drop := 0.0) -> void:
	var side := Basis(Vector3.BACK, PI * 0.5)
	to.add(Painted.lathe([Vector2(0.0, -long * 0.5), Vector2(r * 0.96, -long * 0.5), Vector2(r, -long * 0.49), Vector2(r, long * 0.49), Vector2(r * 0.96, long * 0.5), Vector2(0.0, long * 0.5)], 10), at * Transform3D(side, Vector3(0, r, 0)), colors)
	for s: float in [-1.0, 1.0]:
		to.add(Painted.lathe([Vector2(0.0, -0.008), Vector2(r * 0.34, -0.008), Vector2(r * 0.34, 0.008), Vector2(0.0, 0.008)], 7), at * Transform3D(side, Vector3(s * long * 0.5, r, 0)), Parts.LOG_END)
	if dots.size() > 0:
		for i in 3:
			to.add(Painted.lathe([Vector2(r * 1.012, -0.014), Vector2(r * 1.012, 0.014)], 10), at * Transform3D(side, Vector3((i - 1) * long * 0.3, r, 0)), dots)
	if drop > 0.0:
		to.add(Painted.bar([Vector3(0, r * 2.0, 0), Vector3(0, r * 1.5, -r * 0.95), Vector3(0, 0.0, -r * 1.2), Vector3(0.01, -drop * 0.6, -r * 1.28), Vector3(-0.01, -drop, -r * 1.15)], long * 0.94, 0.012, Vector3.FORWARD, 0.004), at, Painted.tone(colors, 0.05))


## A measuring tape along `line`, `wide` metres broad, with its marks along one edge; its face is toward `up`.
static func tape(to: Painted, at: Transform3D, line: Array, wide := 0.03, marks := 14) -> void:
	to.add(Painted.bar(line, wide, 0.006, Vector3.UP, 0.002), at, TAPE)
	for i in marks:
		var f := (i + 0.5) / marks * (line.size() - 1)
		var k := mini(int(f), line.size() - 2)
		var p: Vector3 = (line[k] as Vector3).lerp(line[k + 1], f - k)
		var way := ((line[k + 1] as Vector3) - (line[k] as Vector3)).normalized()
		var side := way.cross(Vector3.UP).normalized()
		to.add(Painted.bar([p + side * wide * 0.48 + Vector3(0, 0.004, 0), p + side * wide * 0.1 + Vector3(0, 0.004, 0)], 0.004, 0.003, Vector3.UP, 0.001, 0), at, INK)


## Scissors lying on their side, `size` metres long, open a little.
static func scissors(to: Painted, at: Transform3D, size := 0.2, handles := Pal.RED) -> void:
	for s: float in [-1.0, 1.0]:
		var it := at * Transform3D(Basis(Vector3.UP, s * 0.2), Vector3(0, 0.008 + (0.006 if s > 0.0 else 0.0), 0))
		to.add(Painted.bar([Vector3(0, 0, 0.06 * size), Vector3(0, 0, -0.6 * size)], [size * 0.11, size * 0.03], 0.008, Vector3.UP, 0.002), it, STEEL)
		var loop := []
		for i in 9:
			var a := i * TAU / 8.0
			loop.append(Vector3(s * 0.1 + sin(a) * 0.1, 0, 0.26 + cos(a) * 0.15) * size)
		to.add(Painted.tube(loop, size * 0.032, 5, 1), it, handles)


## An old sewing machine on its table with iron legs and a treadle. The table is 0.52 m high, the cloth runs to -Z.
static func sewing_table(to: Painted, at: Transform3D, cloth := Pal.ROSE) -> void:
	var iron := [Color("4d4456"), Color("342d3d")]
	to.add(Painted.block(Vector3(0.86, 0.045, 0.42), 0.016), _at(at, 0, 0.5), Parts.TIMBER_PALE, 0.8)
	to.add(Painted.block(Vector3(0.3, 0.1, 0.36), 0.012), _at(at, -0.25, 0.43), Parts.TIMBER)
	to.add(Painted.ball(0.016, 7, 4), _at(at, -0.25, 0.43, -0.19), Parts.GILT)
	for s: float in [-1.0, 1.0]:
		var x := s * 0.36
		to.add(Painted.tube([Vector3(x, 0.48, -0.15), Vector3(x, 0.26, -0.03), Vector3(x, 0.03, -0.18)], 0.014, 5, 2), at, iron)
		to.add(Painted.tube([Vector3(x, 0.48, 0.15), Vector3(x, 0.26, 0.03), Vector3(x, 0.03, 0.18)], 0.014, 5, 2), at, iron)
		to.add(Painted.tube([Vector3(x, 0.02, -0.2), Vector3(x, 0.02, 0.2)], 0.016, 5, 1), at, iron)
	to.add(Painted.tube([Vector3(-0.36, 0.1, 0.0), Vector3(0.36, 0.1, 0.0)], 0.012, 5, 1), at, iron)
	to.add(Painted.block(Vector3(0.36, 0.02, 0.22), 0.008), _at(at, 0.0, 0.11, -0.02, Vector3(-10, 0, 0)), iron)
	# The wheel under the table, and its belt.
	to.add(Painted.lathe([Vector2(0.13, -0.014), Vector2(0.15, -0.014), Vector2(0.15, 0.014), Vector2(0.13, 0.014), Vector2(0.13, -0.014)], 14), at * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.31, 0.25, 0.0)), iron)
	for k in 3:
		var a := k * PI / 3.0
		to.add(Painted.tube([Vector3(0.31, 0.25 + sin(a) * 0.14, cos(a) * 0.14), Vector3(0.31, 0.25 - sin(a) * 0.14, -cos(a) * 0.14)], 0.008, 4, 1), at, iron)
	# The machine itself: a foot, a pillar, an arm that bends over, the head with its needle.
	var top := _at(at, 0.06, 0.522, 0.02)
	to.add(Painted.block(Vector3(0.44, 0.035, 0.17), 0.014), _at(top, 0.0, 0.018), iron)
	to.add(Painted.bar([Vector3(0.15, 0.03, 0.02), Vector3(0.15, 0.17, 0.02), Vector3(0.12, 0.225, 0.02), Vector3(0.0, 0.235, 0.02), Vector3(-0.13, 0.22, 0.02), Vector3(-0.165, 0.19, 0.02)], [0.13, 0.085, 0.085, 0.07, 0.075, 0.08], 0.085, Vector3.BACK, 0.02), top, iron)
	to.add(Painted.block(Vector3(0.065, 0.15, 0.075), 0.018), _at(top, -0.165, 0.165, 0.02), iron)
	to.add(Painted.tube([Vector3(-0.165, 0.1, 0.02), Vector3(-0.165, 0.035, 0.02)], [0.01, 0.004], 5, 1), top, STEEL)
	to.add(Painted.lathe([Vector2(0.0, -0.02), Vector2(0.062, -0.02), Vector2(0.066, 0.0), Vector2(0.062, 0.02), Vector2(0.0, 0.02)], 12), top * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.225, 0.2, 0.02)), Parts.GILT)
	for s: float in [-1.0, 1.0]:
		to.add(Painted.bar([Vector3(0.1, 0.215, 0.02 - s * 0.047), Vector3(0.0, 0.245, 0.02 - s * 0.043), Vector3(-0.12, 0.215, 0.02 - s * 0.045)], 0.014, 0.006, Vector3.FORWARD * s, 0.002, 0), top, Parts.GILT)
	spool(to, _at(top, 0.06, 0.265, 0.02), 0.022, 0.055, Pal.RED)
	# What is being sewn runs over the table and hangs down in front.
	to.add(Painted.bar([Vector3(-0.12, 0.532, 0.14), Vector3(-0.12, 0.556, 0.02), Vector3(-0.12, 0.535, -0.12), Vector3(-0.12, 0.52, -0.23), Vector3(-0.1, 0.4, -0.25), Vector3(-0.13, 0.27, -0.235)], [0.26, 0.24, 0.27, 0.3, 0.32, 0.35], 0.01, Vector3.UP, 0.003), at, cloth)


## A pincushion like a tomato, full of pins.
static func pincushion(to: Painted, at: Transform3D, r := 0.045) -> void:
	to.add(Painted.ball(r, 9, 6), _at(at, 0.0, r * 0.75, 0.0, Vector3.ZERO, Vector3(1.0, 0.78, 1.0)), Pal.RED)
	to.add(Painted.lathe([Vector2(r * 0.5, 0.0), Vector2(r * 0.2, r * 0.12), Vector2(0.0, r * 0.1)], 5), _at(at, 0.0, r * 1.48), Pal.LEAF)
	for k in 5:
		var a := k * 2.4
		var way := Vector3(sin(a) * 0.7, 0.75, cos(a) * 0.7).normalized()
		to.add(Painted.tube([way * r * 0.7 + Vector3(0, r * 0.7, 0), way * r * 1.7 + Vector3(0, r * 0.7, 0)], r * 0.035, 4, 1), at, STEEL)
		to.add(Painted.ball(r * 0.14, 6, 4), at * Transform3D(Basis.IDENTITY, way * r * 1.75 + Vector3(0, r * 0.7, 0)), RAINBOW[k * 2])


## For the studio: gd.sh studio talot wear --make=res://scripts/shop_wear.gd:sample --row --near
static func sample(a := "garments", c := "sewing", d := "hats") -> Dictionary:
	var made := {}
	var dice := RandomNumberGenerator.new()
	for word: String in [a, c, d]:
		var p := Painted.new()
		match word:
			"garments":
				var k := 0
				for kind: String in ["dress", "shirt", "coat", "skirt", "trousers", "knit", "overall"]:
					hung(p, Transform3D(Basis.IDENTITY, Vector3(-1.2 + k * 0.4, 0.62, 0)), kind, RAINBOW[k * 3 % 11], BONE, Painted.tone(RAINBOW[k * 3 % 11], 0.2) if k % 3 == 1 else [])
					k += 1
				rail(p, Transform3D.IDENTITY, Vector3(-1.2, 1.3, 0), Vector3(1.2, 1.3, 0), dice, ["dress", "shirt", "coat", "skirt", "knit", "overall"], RAINBOW)
			"sewing":
				sewing_table(p, Transform3D.IDENTITY)
				spool(p, Transform3D(Basis.IDENTITY, Vector3(0.75, 0, 0)), 0.12, 0.3, Pal.RED, Parts.LOG_END, 16)
				button(p, Transform3D(Basis.IDENTITY, Vector3(1.15, 0.2, 0)), 0.2, Pal.YELLOW)
				scissors(p, Transform3D(Basis.IDENTITY, Vector3(-0.7, 0, 0)))
				pincushion(p, Transform3D(Basis.IDENTITY, Vector3(-0.9, 0, 0)))
				ribbons(p, Transform3D(Basis.IDENTITY, Vector3(-1.8, 0, 0)), 1.2, 3, dice)
			"hats":
				form(p, Transform3D.IDENTITY)
				hat_box(p, Transform3D(Basis.IDENTITY, Vector3(0.5, 0, 0)), 0.17, 0.2, Pal.ROSE, BONE)
				hat_box(p, Transform3D(Basis.IDENTITY, Vector3(1.0, 0, 0)), 0.2, 0.16, Pal.DENIM, BONE, Pal.YELLOW, false)
				bolt(p, Transform3D(Basis.IDENTITY, Vector3(-0.7, 0.4, 0)), 0.6, 0.08, Pal.PLUM, BONE, 0.3)
				bow(p, Transform3D(Basis.IDENTITY, Vector3(-1.4, 0.3, 0)), 0.2, Pal.RED)
		var it := Node3D.new()
		it.add_child(p.shown())
		print("wear %s: %d triangles" % [word, p.triangles()])
		made[word] = it
	return made
