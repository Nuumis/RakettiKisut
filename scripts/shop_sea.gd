extends RefCounted
## (talot) What belongs to the fish shop and to a boathouse, painted into one mesh (painted.gd) like wares.gd: fish,
## boats of lapped boards, nets, buoys, life rings, anchors, oars, rods, lobster pots, waves of paper.
## Look at it: gd.sh studio talot sea --make=res://scripts/shop_sea.gd:sample

const Pal := preload("res://scripts/pal.gd")
const Painted := preload("res://scripts/painted.gd")
const Parts := preload("res://scripts/building_parts.gd")

const WHITE := Parts.CORNER
const NAVY := [Color("4f7699"), Color("37557a")]
const SEA := [Color("6db4c6"), Color("4688a2")]
const FOAM := [Color("dff1ee"), Color("a9cfd6")]
const DEEP := [Color("4f94b0"), Color("356c8c")]
const ICE := [Color("e9f5f5"), Color("bcd6de")]
const NET := [Color("c9b48a"), Color("97825f")]
const ROPE := [Color("e2c894"), Color("ad8f60")]
const HULL := [Color("dc5a4e"), Color("a83f45")]
const BRASS := Parts.GILT
const WOOD := Parts.TIMBER_PALE
## Fish by their colours: back, belly, fins and stripes ([] for none).
const FISH := [
	[[Color("7fae6b"), Color("55804f")], [Color("f3e7b6"), Color("cdb988")], [Color("e8704a"), Color("b24e3a")], [Color("4f7a4e"), Color("395a40")]],
	[[Color("8fb9d2"), Color("6189a8")], [Color("f6f1e2"), Color("cfc9ba")], [Color("d9534f"), Color("a53a42")], []],
	[[Color("f0a24a"), Color("bf7232")], [Color("ffe9b8"), Color("dcbf86")], [Color("fdf3d8"), Color("d8c8a0")], [Color("fdf3d8"), Color("d8c8a0")]],
	[[Color("ee9aa6"), Color("bd6a7c")], [Color("fbe3da"), Color("d9b3ac")], [Color("c9607a"), Color("944560")], []],
	[[Color("8f8fc4"), Color("62629a")], [Color("e4e0f2"), Color("b5afd0")], [Color("f2cf6b"), Color("c09a42")], [Color("f2cf6b"), Color("c09a42")]],
	[[Color("5fb0a4"), Color("3f8079")], [Color("eef3da"), Color("c3c8a8")], [Color("48698a"), Color("32486a")], []],
]


static func _at(at: Transform3D, x: float, y: float, z := 0.0, turn := Vector3.ZERO, size := Vector3.ONE) -> Transform3D:
	return at * Transform3D(Basis.from_euler(turn * (PI / 180.0)).scaled_local(size), Vector3(x, y, z))


# ------------------------------------------------------------ boats

## A point of the skin of a boat that lies along x, its gunwale at y = 0 in the middle: `size` is half its length, its
## depth and half its breadth; `t` goes from -1 to 1 along it, `s` from the gunwale (0) to the keel (1), `off` metres out
## of it. `side`: -1 for the one toward -Z, 1 for the other. The bigger `full`, the blunter its ends.
static func hull(size: Vector3, t: float, s: float, side := -1.0, off := 0.0, full := 4.0) -> Vector3:
	var k := absf(t)
	var a := s * PI * 0.5
	var beam := size.z * pow(maxf(0.0, 1.0 - pow(k, full)), 0.6)
	var rise := size.y * 0.28 * k * k * k
	var deep := size.y * (1.0 - 0.5 * pow(k, 2.6))
	return Vector3(t * size.x, rise - deep * pow(sin(a), 0.9) - off * sin(a), side * (beam * pow(cos(a), 0.85) + off * cos(a)))


## A boat of lapped boards. `boards`: from the gunwale down [how far down it begins, where it ends (0 to 1), colours].
## With `inside` one sees into it. Between `t0` and `t1` only.
static func boat(to: Painted, at: Transform3D, size: Vector3, boards: Array, rail: Array, inside: Array = [], full := 4.0, many := 18, sides := [-1.0, 1.0], t0 := -1.0, t1 := 1.0) -> void:
	var lap := clampf(size.y * 0.022, 0.012, 0.05)
	for side: float in sides:
		for it: Array in boards:
			var low := []
			var high := []
			var lip := []
			for i in many + 1:
				# More of them where it curves, at the ends.
				var k := lerpf(t0, t1, float(i) / many)
				var t := sin(k * PI * 0.5) if full > 2.5 else k
				low.append(hull(size, t, it[1], side, 0.004, full))
				high.append(hull(size, t, it[0], side, lap, full))
				lip.append(hull(size, t, it[0], side, 0.0, full))
			# (Rows go to the right for who looks at that side; high is over low.)
			to.add(Painted.sheet([low, high], false, side < 0.0), at, it[2], 0.7)
			to.add(Painted.sheet([high, lip], false, side < 0.0), at, Painted.tone(it[2], -0.12))
		if inside.size() > 0:
			var rows := []
			for j in 5:
				var row := []
				for i in many + 1:
					var k := lerpf(t0, t1, float(i) / many)
					row.append(hull(size, sin(k * PI * 0.5) if full > 2.5 else k, j / 4.0, side, -lap * 0.6, full))
				rows.append(row)
			to.add(Painted.sheet(rows, false, side < 0.0), at, inside, 0.7)
		# The rail round it.
		var edge := []
		for i in many + 1:
			var k := lerpf(t0, t1, float(i) / many)
			edge.append(hull(size, sin(k * PI * 0.5) if full > 2.5 else k, 0.0, side, lap * 0.6, full))
		to.add(Painted.bar(edge, size.y * 0.055 + 0.03, size.y * 0.035 + 0.02, Vector3.UP, 0.008, 0), at, rail, 0.7)


# ------------------------------------------------------------ fish

## A fish `long` metres long, its nose toward -Z and its back up; `which` of FISH.
static func fish(to: Painted, at: Transform3D, long: float, which: int, sides := 8) -> void:
	var look: Array = FISH[which % FISH.size()]
	var s := long
	var body := Basis(Vector3.RIGHT, -PI * 0.5).scaled_local(Vector3(0.52, 1.0, 1.0))
	to.add(Painted.lathe([Vector2(0.02, -0.36), Vector2(0.07, -0.26), Vector2(0.15, -0.08), Vector2(0.18, 0.12), Vector2(0.15, 0.29), Vector2(0.08, 0.42), Vector2(0.0, 0.46)], sides), at * Transform3D(body.scaled(Vector3.ONE * s), Vector3.ZERO), look[0])
	to.add(Painted.lathe([Vector2(0.02, -0.3), Vector2(0.12, -0.08), Vector2(0.145, 0.12), Vector2(0.11, 0.3), Vector2(0.0, 0.4)], sides), at * Transform3D(body.scaled(Vector3.ONE * s), Vector3(0, -0.045 * s, -0.005 * s)), look[1])
	if (look[3] as Array).size() > 0:
		for k in 3:
			var z := [0.13, 0.0, -0.13][k] as float
			var r := [0.158, 0.181, 0.176][k] as float
			to.add(Painted.lathe([Vector2(r, -0.018), Vector2(r * 1.03, 0.0), Vector2(r, 0.018)], sides), at * Transform3D(body.scaled(Vector3.ONE * s), Vector3(0, 0.004, z) * s), look[3])
	var tail := [Vector2(-0.02, 0.0), Vector2(0.17, 0.17), Vector2(0.23, 0.16), Vector2(0.15, 0.0), Vector2(0.23, -0.16), Vector2(0.17, -0.17)]
	var fin := [Vector2(-0.12, 0.0), Vector2(0.0, 0.1), Vector2(0.13, 0.075), Vector2(0.14, 0.0)]
	var turn := Basis(Vector3.UP, -PI * 0.5)
	to.add(Painted.plate(_big(tail, s), 0.02 * s, 0.004 * s), at * Transform3D(turn, Vector3(0, 0, 0.33) * s), look[2])
	to.add(Painted.plate(_big(fin, s), 0.018 * s, 0.004 * s), at * Transform3D(turn, Vector3(0, 0.155, -0.02) * s), look[2])
	for e: float in [-1.0, 1.0]:
		to.put(Painted.ball(0.034 * s, 6, 4), at * (Vector3(e * 0.062, 0.035, -0.3) * s), WHITE)
		to.put(Painted.ball(0.021 * s, 5, 4), at * (Vector3(e * 0.081, 0.037, -0.31) * s), Pal.DARK)


static func _big(points: Array, size: float) -> Array:
	var list := []
	for p: Vector2 in points:
		list.append(p * size)
	return list


## A heap of ice on a tray, its fish side by side on it: `wide` and `deep` metres, sloping toward -Z if `at` does.
static func on_ice(to: Painted, at: Transform3D, wide: float, deep: float, count: int, long: float, dice: RandomNumberGenerator, first := 0) -> void:
	var rows := []
	for j in 4:
		var row := []
		for i in 9:
			var edge := i == 0 or i == 8 or j == 0 or j == 3
			row.append(Vector3((0.5 - i / 8.0) * wide, 0.0 if edge else dice.randf_range(0.03, 0.065), (j / 3.0 - 0.5) * deep))
		rows.append(row)
	to.add(Painted.sheet(rows), at, ICE)
	for i in 7:
		to.add(Painted.block(Vector3(0.07, 0.05, 0.06), 0.012), _at(at, dice.randf_range(-0.46, 0.46) * wide, 0.05, dice.randf_range(-0.42, 0.42) * deep, Vector3(dice.randf() * 40.0, dice.randf() * 180.0, 20.0)), WHITE)
	for i in count:
		var x := ((i + 0.5) / count - 0.5) * wide * 0.94
		fish(to, _at(at, x, 0.085, 0.0, Vector3(-4.0, dice.randf_range(-9.0, 9.0), 78.0 if i % 2 == 0 else -80.0)), long * dice.randf_range(0.9, 1.06), first + i, 7)


# ------------------------------------------------------------ nets, ropes, rings

## A fishing net in the XY plane, its upper edge from (-wide/2, 0) to (wide/2, 0), hanging `high` metres. `sag`: how much
## its upper edge hangs through, `belly`: how far its middle comes out toward -Z.
static func net(to: Painted, at: Transform3D, wide: float, high: float, cell := 0.17, sag := 0.18, belly := 0.12, colors := NET) -> void:
	var where := func(x: float, y: float) -> Vector3:
		var u := x / wide * 2.0
		return Vector3(x, -y - sag * (1.0 - u * u) * (1.0 - y / high * 0.4), -belly * sin(clampf(y / high, 0.0, 1.0) * PI * 0.8) * (1.0 - u * u * 0.7))
	var many := int((wide + high) / cell)
	for way: float in [-1.0, 1.0]:
		for i in range(1, many):
			var c := -wide * 0.5 - high + (wide + 2.0 * high) * i / many
			# A slanting line: x = c + y.
			var y0 := clampf(-wide * 0.5 - c, 0.0, high)
			var y1 := clampf(wide * 0.5 - c, 0.0, high)
			if y1 - y0 < 0.05:
				continue
			var line := []
			for k in 4:
				var y := lerpf(y0, y1, k / 3.0)
				line.append(where.call(way * (c + y), y))
			to.add(Painted.tube(line, 0.007, 3, 1), at, colors)
	for y: float in [0.0, high]:
		var line := []
		for k in 9:
			line.append(where.call((k / 8.0 - 0.5) * wide, y))
		to.add(Painted.tube(line, 0.016, 5, 1), at, ROPE)
	for k in 7:
		to.put(Painted.ball(0.05, 7, 5), at * (where.call(((k + 0.5) / 7.0 - 0.5) * wide, 0.0) as Vector3), [Pal.RED, WHITE][k % 2])


static func loop(r: float, y := 0.0, sides := 12) -> Array:
	var line := []
	for i in sides + 1:
		var a := i * TAU / sides
		line.append(Vector3(sin(a) * r, y, cos(a) * r))
	return line


## A life ring in the XY plane, red and white, with its rope.
static func life_ring(to: Painted, at: Transform3D, r := 0.32) -> void:
	for k in 8:
		var line := []
		for i in 4:
			var a := (k + i / 3.0) * TAU / 8.0
			line.append(Vector3(sin(a) * r, cos(a) * r, 0.0))
		to.add(Painted.tube(line, r * 0.23, 7, 1), at, Pal.RED if k % 2 == 0 else WHITE)
	var rope := []
	for i in 17:
		var a := i * TAU / 16.0
		rope.append(Vector3(sin(a), cos(a), 0.0) * r * (1.32 if i % 4 == 2 else 1.2) + Vector3(0, 0, -0.02))
	to.add(Painted.tube(rope, 0.014, 4, 1), at, ROPE)


## A buoy of cork on a rope: it hangs from `at`.
static func buoy(to: Painted, at: Transform3D, r: float, a: Array, c: Array) -> void:
	to.add(Painted.tube([Vector3.ZERO, Vector3(0, -r * 1.2, 0)], 0.01, 4, 1), at, ROPE)
	to.add(Painted.lathe([Vector2(0.0, -r * 3.7), Vector2(r * 0.6, -r * 3.5), Vector2(r, -r * 2.9)], 9), at, a)
	to.add(Painted.lathe([Vector2(r, -r * 2.9), Vector2(r * 1.02, -r * 2.1)], 9), at, c)
	to.add(Painted.lathe([Vector2(r * 1.02, -r * 2.1), Vector2(r * 0.7, -r * 1.4), Vector2(0.0, -r * 1.1)], 9), at, a)


## An anchor standing on its arms, `size` metres high, in the XY plane.
static func anchor(to: Painted, at: Transform3D, size: float, colors := NAVY) -> void:
	to.add(Painted.bar([Vector3(0, 0.08, 0), Vector3(0, 0.84, 0)], [0.1, 0.075], 0.07, Vector3.FORWARD, 0.015), at.scaled_local(Vector3.ONE * size), colors)
	to.add(Painted.bar([Vector3(-0.22, 0.74, 0), Vector3(0.22, 0.74, 0)], 0.07, 0.07, Vector3.FORWARD, 0.015), at.scaled_local(Vector3.ONE * size), WOOD)
	var arms := []
	for i in 9:
		var a := lerpf(-1.15, 1.15, i / 8.0)
		arms.append(Vector3(sin(a) * 0.4, 0.46 - cos(a) * 0.4, 0.0))
	to.add(Painted.bar(arms, [0.05, 0.065, 0.08, 0.09, 0.1, 0.09, 0.08, 0.065, 0.05], 0.07, Vector3.FORWARD, 0.015), at.scaled_local(Vector3.ONE * size), colors)
	for s: float in [-1.0, 1.0]:
		to.add(Painted.plate([Vector2(0.0, 0.14), Vector2(0.09, -0.04), Vector2(0.0, 0.0), Vector2(-0.09, -0.04)], 0.05, 0.01), _at(at.scaled_local(Vector3.ONE * size), s * 0.37, 0.31, 0.0, Vector3(0, 0, -s * 14.0)), colors)
	var ring := []
	for i in 11:
		var a := i * TAU / 10.0
		ring.append(Vector3(sin(a) * 0.07, 0.9 + cos(a) * 0.07, 0.0))
	to.add(Painted.tube(ring, 0.017, 5, 1), at.scaled_local(Vector3.ONE * size), colors)


## An oar, its handle at `at` and its blade `long` metres up.
static func oar(to: Painted, at: Transform3D, long: float, colors := WHITE, tip := Pal.RED) -> void:
	to.add(Painted.tube([Vector3.ZERO, Vector3(0, long * 0.68, 0)], 0.026, 6, 1), at, WOOD, 0.6)
	to.add(Painted.bar([Vector3(0, long * 0.62, 0), Vector3(0, long * 0.74, 0), Vector3(0, long * 0.88, 0)], [0.05, 0.15, 0.17], 0.035, Vector3.FORWARD, 0.008), at, colors)
	to.add(Painted.bar([Vector3(0, long * 0.88, 0), Vector3(0, long, 0)], [0.17, 0.13], 0.034, Vector3.FORWARD, 0.008), at, tip)


## A fishing rod standing on `at`, `long` metres high, bending a little toward -Z at its tip.
static func rod(to: Painted, at: Transform3D, long: float, stick: Array, grip: Array, reel: Array) -> void:
	to.add(Painted.tube([Vector3(0, 0, 0), Vector3(0, long * 0.24, 0)], [0.022, 0.018], 6, 1), at, grip)
	to.add(Painted.tube([Vector3(0, long * 0.24, 0), Vector3(0, long * 0.6, -0.01), Vector3(0, long * 0.85, -0.05), Vector3(0, long, -0.12)], [0.013, 0.01, 0.007, 0.005], 5, 1), at, stick)
	to.add(Painted.lathe([Vector2(0.0, -0.028), Vector2(0.055, -0.028), Vector2(0.055, -0.016), Vector2(0.03, -0.012), Vector2(0.03, 0.012), Vector2(0.055, 0.016), Vector2(0.055, 0.028), Vector2(0.0, 0.028)], 9), at * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, long * 0.2, -0.07)), reel)
	to.put(Painted.ball(0.014, 5, 3), at * Vector3(0.05, long * 0.2 + 0.035, -0.07), WHITE)
	for k in 3:
		var y := long * (0.42 + k * 0.19)
		to.put(Painted.ball(0.012, 5, 3), at * Vector3(0, y, -0.03 - 0.03 * k), BRASS)


## A lobster pot: a cage with a round back, `size` metres long, on the ground.
static func pot(to: Painted, at: Transform3D, size := 0.62) -> void:
	var w := size * 0.36
	to.add(Painted.block(Vector3(size, 0.035, w * 2.0), 0.008), _at(at, 0.0, 0.02), WOOD, 0.6)
	for x: float in [-0.48, 0.0, 0.48]:
		var bow := []
		for i in 7:
			var a := lerpf(-PI * 0.5, PI * 0.5, i / 6.0)
			bow.append(Vector3(x * size, 0.03 + cos(a) * w * 1.15, sin(a) * w))
		to.add(Painted.tube(bow, 0.014, 5, 1), at, WOOD)
	for i in 6:
		var a := lerpf(-1.35, 1.35, i / 5.0)
		to.add(Painted.bar([Vector3(-size * 0.5, 0.03 + cos(a) * w * 1.17, sin(a) * w * 1.02), Vector3(size * 0.5, 0.03 + cos(a) * w * 1.17, sin(a) * w * 1.02)], 0.03, 0.014, Vector3(0, cos(a), sin(a)), 0.0), at, WOOD, 0.6)
	for x: float in [-0.5, 0.5]:
		for k in 5:
			var a := lerpf(-1.1, 1.1, k / 4.0)
			to.add(Painted.tube([Vector3(x * size, 0.04, 0.0), Vector3(x * size, 0.03 + cos(a) * w * 1.1, sin(a) * w)], 0.006, 3, 1), at, NET)


## A row of paper waves in the XY plane, `wide` metres, their tops round y = 0.
static func waves(to: Painted, at: Transform3D, wide: float, high: float, size: float, colors: Array, foam: Array) -> void:
	var many := maxi(2, roundi(wide / size))
	var step := wide / many
	for i in many:
		var x0 := -wide * 0.5 + i * step
		var line := []
		for k in 7:
			var u := k / 6.0
			line.append(Vector2(x0 + u * step, high * (0.5 - 0.5 * cos(u * TAU)) * (1.0 if u < 0.5 else 0.92)))
		var top := []
		var low := []
		var cap := []
		for p: Vector2 in line:
			top.append(Vector3(p.x, p.y, 0.0))
			low.append(Vector3(p.x, -0.4, 0.0))
			cap.append(Vector3(p.x, p.y + high * 0.16, -0.002))
		to.add(Painted.sheet([low, top], false, true), at, colors)
		to.add(Painted.sheet([top, cap], false, true), at, foam)


## A sea of paper in a round hole of radius `r`, as high as `level` at its waves' feet: for a row of them one behind the
## other. Its middle is that of the hole, so it can roll.
static func round_sea(to: Painted, at: Transform3D, r: float, level: float, high: float, waves_in_it: float, colors: Array, foam: Array) -> void:
	var low := []
	var top := []
	var cap := []
	for i in 29:
		var x := lerpf(-r, r, i / 28.0) * 0.998
		var edge := sqrt(r * r - x * x)
		var y := clampf(level + high * (0.5 - 0.5 * cos(i / 28.0 * TAU * waves_in_it)), -edge, edge)
		low.append(Vector3(x, -edge, 0.0))
		top.append(Vector3(x, y, 0.0))
		cap.append(Vector3(x, minf(y + high * 0.2, edge), -0.002))
	to.add(Painted.sheet([low, top], false, true), at, colors)
	to.add(Painted.sheet([top, cap], false, true), at, foam)


# ------------------------------------------------------------ to look at

static func sample(a := "fish", b := "boat", c := "gear") -> Dictionary:
	var all := {}
	var dice := RandomNumberGenerator.new()
	dice.seed = 4
	for word: String in [a, b, c]:
		var to := Painted.new()
		var I := Transform3D.IDENTITY
		match word:
			"fish":
				for i in 6:
					fish(to, _at(I, i * 0.3 - 0.75, 0.35, 0, Vector3(0, 60, 0)), 0.42, i)
				on_ice(to, _at(I, 0, 0.05, -0.6, Vector3(-14, 0, 0)), 1.5, 0.5, 6, 0.44, dice)
			"boat":
				boat(to, _at(I, 0, 0.72, 0), Vector3(1.35, 0.6, 0.55), [[0.0, 0.22, WHITE], [0.22, 0.45, NAVY], [0.45, 0.72, HULL], [0.72, 1.0, HULL]], WOOD, WOOD, 2.4, 14)
				anchor(to, _at(I, -1.0, 0, -0.9), 0.8)
				life_ring(to, _at(I, 1.0, 0.45, -0.9))
			"gear":
				net(to, _at(I, 0, 1.3, 0.2), 1.6, 0.9)
				for i in 3:
					rod(to, _at(I, -0.7 + i * 0.2, 0, 0), 1.45, [Pal.WOOD, Pal.DENIM, Pal.YELLOW][i], Pal.SAND, [Pal.WOOD, Pal.RED, Pal.YELLOW][i])
				pot(to, _at(I, 0.35, 0, -0.5))
				oar(to, _at(I, 0.8, 0, 0), 1.5)
				buoy(to, _at(I, -0.9, 1.2, -0.3), 0.1, Pal.RED, WHITE)
				waves(to, _at(I, 0.2, 0.12, -1.0), 1.4, 0.12, 0.3, SEA, FOAM)
		print("SEA ", word, " ", to.triangles())
		var it := Node3D.new()
		it.add_child(to.shown(true))
		all[word] = it
	return all
