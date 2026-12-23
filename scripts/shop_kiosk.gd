extends "res://scripts/shop_house.gd"
## Kioski: a carousel of sweets on the square. Eight posts striped like candy canes carry a tent of red and cream, and
## out of the top of the tent grows a giant ice cream. In front one walks straight in to the round counter; to both
## sides of the entrance there are counters with jars, and stools outside to sit on. Inside: jars up to the roof, tubs of
## ice cream, a small table, a machine with balls of gum. Beside the house stand a bouncy jelly and the bicycle
## that sells ice cream.

const Sweets := preload("res://scripts/sweets.gd")
const GumMachine := preload("res://scripts/gum_machine.gd")
const Touchable := preload("res://scripts/touchable.gd")
const Puffs := preload("res://scripts/puffs.gd")

## The posts stand on a circle this wide; the walls between them are this far from the middle, and each this long.
const R := 3.4
const FAR := 3.141
const LONG := 2.602
const FLOOR_Y := 0.25
const TOP := 2.72
## The tent: how wide it is at the bottom and at the top, and how high.
const EAVE := 4.15
const EAVE_Y := 2.86
const NECK := 0.5
const NECK_Y := 4.95
const STRIPES := 16

const RED := Pal.RED
const CREAM := Building.CORNER
const ROSE := [Color("f2b3a5"), Color("cb8580")]
const ROSE_PALE := [Color("f8d6c0"), Color("d9ab98")]
const MINT := [Color("b4dcc0"), Color("82b098")]
const LEMON := [Color("f8dc72"), Color("d2a843")]
const TOP_BOARD := [Color("fff6dc"), Color("dfcfa8")]
const BROWN := [Color("7d5340"), Color("56382c")]

## The middle of the round counter, and how far from it the counter's outer edge is.
const BAR := Vector3(0.0, 0.0, 1.5)
const BAR_R := 1.36

## Which side of the house each of the eight walls belongs to, from the front to the right (+x) and round.
const SIDE := ["front", "front", "right", "porch", "back", "up", "left", "front"]
## How far the counters and flower boxes reach out from the walls.
const COUNTER := 0.45

var dice := RandomNumberGenerator.new()
var _licks := 0


func _build() -> void:
	dice.seed = 5
	b = Building.new(21)
	b.crook = Vector4(0.004, 0.006, 0.003, 0.004)
	b.damp = 0.4
	b.room(FAR * 2.0, FAR * 2.0, FLOOR_Y, TOP)
	_platform()
	_posts()
	_tent()
	_sign()
	_walls_low()
	_walls_back()
	_bar()
	_ice_bar()
	_table()
	_outside()
	keeper_at(Vector3(0.0, 0.83, 1.38))
	spots = [Vector3(0.0, 0.35, -0.5)]
	for s: float in [-1.0, 1.0]:
		spots.append(_dir(s * 45.0) * (FAR + 0.78) + Vector3(0.0, 0.05, 0.0))
	room = AABB(Vector3(-FAR, 0.0, -FAR), Vector3(FAR * 2.0, 5.0, FAR * 2.0))
	room_camera = 3.6
	for k in 8:
		var part: int = Building.PART[SIDE[k]]
		cuts.append([_dir(k * 45.0), FAR - 0.15, [part], [], COUNTER + 0.15])
	lamps = [[Vector3(0.0, 2.3, 0.2), 3.3]]
	plot = Rect2(-R - 0.4, -R - 0.4, R * 2.0 + 0.8, R * 2.0 + 0.8)
	yard = [Vector2(4.8, 0.5), Vector2(-4.7, 0.3), Vector2(-4.8, 1.3), Vector2(1.9, -4.3), Vector2(-1.9, -4.3), Vector2(-2.7, -4.4)]


## The way out through a wall `turn` degrees from the front.
static func _dir(turn: float) -> Vector3:
	var a := deg_to_rad(turn)
	return Vector3(sin(a), 0.0, -cos(a))


## A frame on the wall number `k` (0 is the front), its -Z outward.
func _face(k: float, up := 0.0, forward := 0.0) -> Transform3D:
	return b.on_round(k * 45.0, up, FAR + forward)


## The same seen from inside: -Z into the room.
func _back_of(k: float, up := 0.0, forward := 0.0) -> Transform3D:
	var at := _face(k, up, -0.08 - forward)
	return Transform3D(at.basis * Basis(Vector3.UP, PI), at.origin)


# ------------------------------------------------------------ the floor and the posts

func _platform() -> void:
	b.part("middle")
	var turn := Basis(Vector3.UP, deg_to_rad(22.5))
	b.both(Painted.lathe([Vector2(R * 1.03, -0.5), Vector2(R * 1.02, FLOOR_Y - 0.02), Vector2(R * 1.02, FLOOR_Y - 0.02), Vector2(0.0, FLOOR_Y - 0.02)], 8), Transform3D(turn, Vector3.ZERO), Building.MORTAR)
	for k in 8:
		var at := _face(k, 0.0, 0.1)
		b.stones(at, -LONG * 0.5 - 0.05, LONG * 0.5 + 0.05, -0.36, FLOOR_Y - 0.08, 0.36)
		var h := LONG * 0.5 + 0.09
		b.out.add(Painted.bar([Vector3(-h, FLOOR_Y - 0.045, 0.0), Vector3(0.0, FLOOR_Y - 0.045, 0.0), Vector3(h, FLOOR_Y - 0.045, 0.0)], 0.12, 0.17, Vector3.FORWARD, 0.03), at, BROWN, 0.8)
	for k in 4:
		b.solid(_face(k), Vector3(LONG, 0.8, FAR * 2.0 + 0.24), Vector3(0.0, FLOOR_Y - 0.4, FAR), "floor")
	# The floor is a peppermint with bent stripes.
	var arms := 16
	for k in arms:
		var rows := []
		for j in 6:
			var row := []
			for i in 3:
				var out_by := j / 5.0
				var t := 360.0 / arms * (k + i * 0.5) + 34.0 * out_by
				var edge := (FAR + 0.02) / cos(deg_to_rad(fposmod(t + 22.5, 45.0) - 22.5))
				row.append(_dir(t) * edge * out_by + Vector3(0.0, FLOOR_Y, 0.0))
			rows.append(row)
		b.inner.add(Painted.sheet(rows), Transform3D.IDENTITY, [ROSE_PALE, CREAM][k % 2], 0.0)
	# A round red mat with a paw before the counter.
	b.inner.put(Painted.lathe([Vector2(0.62, 0.004), Vector2(0.6, 0.022), Vector2(0.5, 0.024), Vector2(0.5, 0.024), Vector2(0.0, 0.024)], 26), Vector3(0.0, FLOOR_Y, -0.75), RED)
	b.inner.put(Painted.lathe([Vector2(0.56, 0.02), Vector2(0.555, 0.03), Vector2(0.515, 0.03), Vector2(0.51, 0.02)], 26), Vector3(0.0, FLOOR_Y, -0.75), CREAM)
	b.paw(Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.BACK, PI), Vector3(0.0, FLOOR_Y + 0.026, -0.78)), 0.5, CREAM, b.inner, 0.01)
	# One steps up on a biscuit.
	var step := Vector3(0.0, Building.ground(0.0, 3.5) - 0.04, -FAR - 0.42)
	Sweets.biscuit(b.out, Transform3D(Basis.IDENTITY, step), 1.02, 0.2)
	b.caster.put(Painted.drum(1.02, 1.02, 0.2, 14), step, BROWN)
	b.solid_mound(Transform3D(Basis.IDENTITY, step - Vector3(0.0, 0.06, 0.0)), 1.6, 0.97, 0.27)
	# From the biscuit up to the floor.
	b.solid(Transform3D(Basis(Vector3.RIGHT, -0.36), Vector3(0.0, 0.155, -FAR - 0.32)), Vector3(2.2, 0.2, 0.7), Vector3(0.0, -0.1, 0.0), "floor")


func _posts() -> void:
	for k in 8:
		var turn := 22.5 + 45.0 * k
		# The posts beside an open wall go together with it: one of them could be right before the camera.
		var side: String = ["front", "right", "right", "middle", "middle", "left", "left", "front"][k]
		b.part(side)
		var at := Transform3D(Basis(Vector3.UP, -deg_to_rad(turn)), _dir(turn) * R + Vector3(0.0, FLOOR_Y, 0.0))
		var tall := TOP - FLOOR_Y
		Sweets.cane(b.out, _up(at, 0.12), 0.095, tall - 0.12, RED, CREAM, 1.35 if k % 2 == 0 else -1.35)
		b.caster.add(Painted.drum(0.095, 0.095, tall, 6), at, RED)
		b.out.add(Painted.lathe([Vector2(0.17, -0.02), Vector2(0.17, 0.05), Vector2(0.13, 0.09), Vector2(0.14, 0.13), Vector2(0.11, 0.17), Vector2(0.09, 0.17)], 10), at, Building.GILT)
		b.out.add(Painted.lathe([Vector2(0.09, -0.36), Vector2(0.13, -0.33), Vector2(0.1, -0.29), Vector2(0.12, -0.1), Vector2(0.17, -0.04), Vector2(0.17, 0.02)], 10), _up(at, tall), Building.GILT)
		b.solid_post(at, 0.13, tall, "thing")
		# Two bent canes from each post to the ring above.
		b.part(side if side != "middle" else "roof")
		for s: float in [-1.0, 1.0]:
			var turned := Transform3D(Basis(Vector3.UP, -s * deg_to_rad(22.5)), Vector3.ZERO)
			b.out.add(Painted.tube([Vector3(s * 0.05, tall - 0.62, 0.0), turned * Vector3(s * 0.2, tall - 0.42, 0.0), turned * Vector3(s * 0.34, tall - 0.18, 0.0), turned * Vector3(s * 0.52, tall - 0.03, 0.0)], [0.03, 0.034, 0.034, 0.03], 6, 2), at, CREAM)
	# The ring the tent rests on, and a string of lamps under it.
	b.part("roof")
	for k in 8:
		var at := _face(k)
		var h := LONG * 0.5 + 0.06
		b.out.add(Painted.bar([Vector3(-h, TOP + 0.05, 0.0), Vector3(h, TOP + 0.05, 0.0)], 0.17, 0.16, Vector3.FORWARD, 0.03, 0), at, ROSE, 0.6)
		var line := []
		for i in 5:
			line.append(Vector3(lerpf(-h, h, i / 4.0), TOP - 0.05 - 0.12 * (1.0 if i % 2 == 1 else 0.0), -0.12))
		b.out.add(Painted.tube(line, 0.007, 3, 2), at, Building.IRON)
		for i in 5:
			var x := (i - 2) * LONG * 0.2
			b.out.add(Painted.ball(0.042, 7, 5), Building.shift(at, x, TOP - 0.17 - 0.03 * (i % 2), 0.12), [[Color("fff0a8")], [Color("ffd3b0")]][i % 2])


static func _up(at: Transform3D, y: float) -> Transform3D:
	return Building.shift(at, 0.0, y)


# ------------------------------------------------------------ the tent and what grows out of it

## How high the tent is, `v` from its top (0) to its edge (1).
static func _tent_y(v: float) -> float:
	return EAVE_Y + (NECK_Y - EAVE_Y) * (0.2 * (1.0 - v) + 0.8 * pow(1.0 - v, 2.4))


## The same, `r` metres from the middle.
static func tent_over(r: float) -> float:
	return _tent_y(clampf((r - NECK) / (EAVE - NECK), 0.0, 1.0))


func _tent() -> void:
	b.part("roof")
	var step := 360.0 / STRIPES
	var rows := 8
	for k in STRIPES:
		var above := []
		var below := []
		for j in rows + 1:
			var v := 1.0 - float(j) / rows
			var row := []
			var low := []
			for i in 5:
				# Between two seams the cloth hangs a little.
				var hang := 0.075 * sin(i * PI / 4.0) * sin(PI * minf(1.0, v * 1.15 + 0.05))
				var t := step * (k + 0.5 - i / 4.0)
				var p := _dir(t) * lerpf(NECK, EAVE, v)
				row.append(p + Vector3(0.0, _tent_y(v) - hang, 0.0))
				low.append(p + Vector3(0.0, _tent_y(v) - hang - 0.03, 0.0))
			above.append(row)
			below.append(low)
		var pair: Array = RED if k % 2 == 0 else CREAM
		b.out.add(Painted.sheet(above), Transform3D.IDENTITY, pair)
		b.out.add(Painted.sheet(below, false, true), Transform3D.IDENTITY, Painted.tone(pair, -0.04))
		# The seam: a cord over it, with a golden ball at its end.
		var seam := []
		for i in 6:
			var v := i / 5.0
			seam.append(_dir(step * (k + 0.5)) * lerpf(NECK, EAVE + 0.02, v) + Vector3(0.0, _tent_y(v) + 0.012, 0.0))
		b.out.add(Painted.tube(seam, 0.022, 4, 1), Transform3D.IDENTITY, Building.GILT)
		b.out.put(Painted.ball(0.055, 8, 5), seam[5] + Vector3(0.0, -0.01, 0.0), Building.GILT)
	var hat := []
	for j in 5:
		var row := []
		for i in STRIPES:
			row.append(_dir(-i * step) * lerpf(EAVE, NECK, j / 4.0) + Vector3(0.0, _tent_y(1.0 - j / 4.0), 0.0))
		hat.append(row)
	b.caster.add(Painted.sheet(hat, true), Transform3D.IDENTITY, RED)
	b.caster.add(Painted.sheet(hat, true, true), Transform3D.IDENTITY, RED)
	# The edge: tongues of cloth that move in the wind, under a rope.
	var rope := []
	for i in 49:
		rope.append(_dir(i * 7.5) * (EAVE + 0.015) + Vector3(0.0, EAVE_Y - 0.02, 0.0))
	b.out.add(Painted.tube(rope, 0.03, 5, 1), Transform3D.IDENTITY, Building.GILT)
	var tongues := 32
	var wide := TAU * EAVE / tongues
	for k in tongues:
		var at := b.on_round((k + 0.5) * 360.0 / tongues, EAVE_Y - 0.03, EAVE + 0.012)
		for turned in 2:
			var points := PackedVector3Array()
			var normals := PackedVector3Array()
			var weights := []
			for j in 3:
				for i in 7:
					var a := i / 6.0
					var down := 0.4 * (0.36 + 0.64 * sin(a * PI)) * j / 2.0
					points.append(Vector3((a - 0.5) * wide, -down, 0.02 * (0.5 - absf(a - 0.5))))
					normals.append(Vector3((a - 0.5) * 0.4, 0.1, -1.0).normalized() * (1.0 if turned == 0 else -1.0))
					weights.append(j * 0.45)
			b._cloth_piece(points, normals, weights, 3, 7, Painted.tone([CREAM, RED][k % 2], -0.06 * turned), at, turned == 0)
	# What is solid: two slanting boards on each of the eight sides. The lower one gives way like the cloth of a tent,
	# up by the crown one can stand.
	for k in 8:
		var way := _dir(k * 45.0)
		for piece: Array in [[1.0, 0.52], [0.52, 0.08]]:
			var p := way * lerpf(NECK, EAVE, piece[0]) + Vector3(0.0, _tent_y(piece[0]), 0.0)
			var q := way * lerpf(NECK, EAVE, piece[1]) + Vector3(0.0, _tent_y(piece[1]), 0.0)
			var up := (q - p).normalized()
			var across := up.cross(Vector3.UP).normalized()
			var turn := Basis(across, across.cross(-up).normalized(), -up).orthonormalized()
			if turn.y.y < 0.0:
				turn = Basis(-across, -turn.y, -up).orthonormalized()
			b.solids.append([Vector3(2.0 * tan(PI / 8.0) * lerpf(NECK, EAVE, piece[0]), 0.14, p.distance_to(q) + 0.1), Transform3D(turn, (p + q) * 0.5 - turn.y * 0.1), "tent" if piece[0] == 1.0 else "wall"])
	_crown()


## A golden crown, and the ice cream that stands in it.
func _crown() -> void:
	b.out.add(Painted.lathe([Vector2(0.52, -0.1), Vector2(0.62, -0.06), Vector2(0.58, 0.02), Vector2(0.56, 0.16), Vector2(0.64, 0.22), Vector2(0.62, 0.28), Vector2(0.5, 0.28), Vector2(0.42, 0.1)], 18), Transform3D(Basis.IDENTITY, Vector3(0.0, NECK_Y, 0.0)), Building.GILT)
	for k in 8:
		b.out.put(Painted.ball(0.075, 8, 5), _dir(k * 45.0 + 22.5) * 0.61 + Vector3(0.0, NECK_Y + 0.33, 0.0), [RED, CREAM][k % 2])
	var stands := Transform3D(Basis.from_euler(Vector3(0.05, 0.3, -0.07)), Vector3(0.0, NECK_Y - 0.4, 0.0))
	Sweets.ice_cream(b.out, stands, 0.6, [Sweets.STRAWBERRY, Sweets.MINT], true, 1.75)
	b.caster.add(Painted.lathe([Vector2(0.1, 0.0), Vector2(0.56, 1.05), Vector2(0.64, 1.25), Vector2(0.55, 1.85), Vector2(0.44, 2.4), Vector2(0.0, 2.65)], 9), stands, RED)
	b.solid_post(stands, 0.55, 2.6)


# ------------------------------------------------------------ the sign: a big sweet in its paper

func _sign() -> void:
	b.part("roof")
	var at := Transform3D(Basis.from_euler(Vector3(0.05, 0.0, 0.0)), Vector3(0.0, 3.42, -EAVE + 0.06))
	var h := 0.47
	var w := 1.72
	var outline := []
	for i in 9:
		var a := -PI * 0.5 + i * PI / 8.0
		outline.append(Vector2(w - h + cos(a) * h * 1.1, sin(a) * h))
	for i in 9:
		var a := PI * 0.5 + i * PI / 8.0
		outline.append(Vector2(-w + h + cos(a) * h * 1.1, sin(a) * h))
	b.both(Painted.plate(outline, 0.16, 0.05), at, LEMON)
	# Stripes at both ends of the sweet, and a rim.
	for s: float in [-1.0, 1.0]:
		for i in 2:
			var x := s * (w - 0.17 - i * 0.24)
			var top := h * ([0.8, 0.985][i] as float)
			b.out.add(Painted.bar([Vector3(x + s * 0.03, -top, -0.08), Vector3(x + s * (0.1 - i * 0.03), 0.0, -0.092), Vector3(x + s * 0.03, top, -0.08)], 0.085, 0.02, Vector3.FORWARD, 0.007, 0), at, RED)
		# The twisted paper: folds that open like a fan.
		for i in 5:
			var a0 := lerpf(-0.62, 0.62, i / 5.0)
			var a1 := lerpf(-0.62, 0.62, (i + 1) / 5.0)
			var tip := 0.86 + 0.07 * (i % 2)
			var fold := [Vector2(s * (w - 0.02), sin(a0) * 0.22), Vector2(s * (w + tip * cos(a0)), sin(a0) * tip), Vector2(s * (w + (tip - 0.1) * cos((a0 + a1) * 0.5)), sin((a0 + a1) * 0.5) * (tip - 0.1)), Vector2(s * (w + tip * cos(a1)), sin(a1) * tip), Vector2(s * (w - 0.02), sin(a1) * 0.22)]
			b.both(Painted.plate(fold, 0.05, 0.012), at * Transform3D(Basis(Vector3.UP, 0.0), Vector3(0.0, 0.0, 0.03 * (i % 2) - 0.01)), [RED, CREAM][i % 2])
		b.out.add(Painted.lathe([Vector2(0.16, -0.05), Vector2(0.21, 0.0), Vector2(0.16, 0.05)], 10), at * Transform3D(Basis(Vector3.BACK, PI * 0.5).scaled_local(Vector3(1.05, 1.0, 0.62)), Vector3(s * (w + 0.04), 0.0, 0.0)), Building.GILT)
		# What carries it.
		b.out.add(Painted.tube([Vector3(s * 1.05, -0.3, 0.06), Vector3(s * 1.05, -0.52, 0.25), Vector3(s * 1.05, -0.5, 0.6)], 0.035, 6, 2), at, Building.GILT)
	var shape := Painted.letters("KIOSKI", 0.52, 0.06)
	var low := INF
	var top := -INF
	for p: Vector3 in (shape[0] as PackedVector3Array):
		low = minf(low, p.y)
		top = maxf(top, p.y)
	b.out.add(shape, Building.shift(at, 0.0, -(low + top) * 0.5, 0.075), RED)
	b.solid(at, Vector3(4.6, h * 2.0, 0.2), Vector3.ZERO)


# ------------------------------------------------------------ the walls

## Upright boards on the wall `at` from y0 to y1, one colour after the other.
func _slats(to: Painted, at: Transform3D, y0: float, y1: float, colors: Array, many := 11, long := LONG - 0.14) -> void:
	var w := long / many
	for i in many:
		to.add(Building.slat_shape(), Building.sized(Building.shift(at, (i - (many - 1) * 0.5) * w, y0), Vector3(w - 0.008, y1 - y0, 0.05)), colors[i % colors.size()], 0.5)


## The boards of the wall `k` inside, and a plain one right behind them: a deep crack between two would be drawn in ink.
func _lining(k: int, top: float, colors: Array, many: int) -> void:
	var at := _back_of(k, 0.0, -0.05)
	_slats(b.inner, at, FLOOR_Y, top, colors, many)
	b.inner.add(Painted._box(Vector3(LONG - 0.16, top - FLOOR_Y - 0.02, 0.03)), Building.shift(at, 0.0, (top + FLOOR_Y) * 0.5, 0.002), Painted.tone(MINT, -0.12))


## The walls one sees over: a counter to each side of the entrance, and a half wall with flowers on the left and right.
func _walls_low() -> void:
	for k: int in [1, 7, 2, 6]:
		b.part(SIDE[k])
		var bar := k == 1 or k == 7
		var at := _face(k)
		var top := 0.98 if bar else 0.92
		b.caster.add(Painted._box(Vector3(LONG, top - FLOOR_Y, 0.08)), Building.shift(at, 0.0, (top + FLOOR_Y) * 0.5), CREAM)
		_slats(b.out, at, FLOOR_Y, top, [RED, CREAM] if bar else [ROSE, CREAM])
		_lining(k, top, [MINT], 8)
		b.solid(at, Vector3(LONG, top, 0.16), Vector3(0.0, top * 0.5, 0.0), "thing")
		b.out.add(Painted.bar([Vector3(-LONG * 0.5, FLOOR_Y + 0.07, -0.05), Vector3(LONG * 0.5, FLOOR_Y + 0.07, -0.05)], 0.12, 0.05, Vector3.FORWARD, 0.015, 0), at, BROWN, 0.8)
		if bar:
			# A broad board to eat at, on brackets.
			b.both(Painted.bar([Vector3(-1.22, top + 0.03, 0.0), Vector3(0.0, top + 0.03, -0.02), Vector3(1.22, top + 0.03, 0.0)], 0.62, 0.065, Vector3.UP, 0.025), Building.shift(at, 0.0, 0.0, 0.08), TOP_BOARD)
			b.out.add(Painted.bar([Vector3(-1.21, top + 0.03, -0.4), Vector3(0.0, top + 0.03, -0.42), Vector3(1.21, top + 0.03, -0.4)], 0.05, 0.03, Vector3.FORWARD, 0.01, 0), at, RED)
			for s: float in [-0.85, 0.0, 0.85]:
				b.out.add(Painted.tube([Vector3(s, top - 0.4, -0.05), Vector3(s, top - 0.2, -0.12), Vector3(s, top - 0.02, -0.33)], 0.025, 5, 2), at, Building.GILT)
			# Solid down to the ground: walking up on the doorstep she would wedge her head under the board.
			b.solid(at, Vector3(2.44, top + 0.57, 0.62), Vector3(0.0, (top - 0.43) * 0.5, -0.08), "thing")
			_on_the_bar(k, top + 0.065)
		else:
			b.out.add(Painted.bar([Vector3(-LONG * 0.5 + 0.05, top + 0.02, 0.0), Vector3(LONG * 0.5 - 0.05, top + 0.02, 0.0)], 0.3, 0.06, Vector3.UP, 0.02), at, TOP_BOARD)
			b.flower_box(Building.shift(at, 0.0, top - 0.02, 0.05), 1.75, RED, [1, 2, 3])


## Jars as big as a cat, buns and a glass on the counters beside the entrance, and the stools outside.
func _on_the_bar(k: int, y: float) -> void:
	var at := _face(k, y)
	var first := k == 1
	var put := func(x: float, forward: float) -> Transform3D: return Building.shift(at, x, 0.0, forward)
	Sweets.jar(b.out, put.call(-0.92, -0.05), 0.19, 0.5, Sweets.CANDY[0] if first else Sweets.CANDY[1], dice, RED, first)
	Sweets.jar(b.out, put.call(0.92, -0.05), 0.19, 0.44, Sweets.CANDY[2] if first else Sweets.CANDY[4], dice, [LEMON, MINT][k % 2], not first)
	Sweets.jar(b.out, put.call(0.52, -0.1), 0.13, 0.34, Sweets.CANDY[6] if first else Sweets.CANDY[3], dice, CREAM)
	Sweets.cake_stand(b.out, put.call(-0.28, 0.0), 0.24, 0.24, "donut" if first else "cupcake", [Sweets.STRAWBERRY, Sweets.CHOC, Sweets.VANILLA] if first else [Sweets.STRAWBERRY, Sweets.MINT, Sweets.LEMON])
	Sweets.sundae(b.out, put.call(0.56 if first else -0.56, 0.26), 0.3, Sweets.STRAWBERRY if first else Sweets.BLUEBERRY)
	# The stools are low and stay when the counter goes.
	b.part("middle")
	for x: float in [-0.6, 0.6]:
		var foot := _face(k, 0.0, 0.72)
		foot = Building.shift(foot, x, Building.ground(foot.origin.x, foot.origin.z))
		Sweets.cane(b.out, _up(foot, 0.05), 0.05, 0.4, RED, CREAM, 0.6)
		b.out.add(Painted.lathe([Vector2(0.0, -0.06), Vector2(0.21, -0.06), Vector2(0.2, 0.02), Vector2(0.08, 0.07), Vector2(0.05, 0.09)], 12), foot, Building.GILT)
		b.solid_post(foot, 0.2, 0.46, "thing")
		# She looks at the counter.
		var seat := a_seat(Transform3D(foot.basis * Basis(Vector3.UP, PI), foot.origin), 0.54)
		seat.turns = true
		seat.off = Vector3(0.0, 0.0, 0.62)
		var cushion := Painted.new()
		_cushion(cushion, 0.45, RED if first else LEMON)
		seat.moving.add_child(cushion.shown(true))


## The round top of a stool, `y` high, with a button in its middle.
static func _cushion(to: Painted, y: float, colors: Array, at := Transform3D.IDENTITY) -> void:
	to.add(Painted.lathe([Vector2(0.0, 0.0), Vector2(0.2, 0.0), Vector2(0.21, 0.03), Vector2(0.21, 0.03)], 16), _up(at, y - 0.02), Building.GILT)
	to.add(Painted.lathe([Vector2(0.2, 0.0), Vector2(0.235, 0.03), Vector2(0.225, 0.075), Vector2(0.15, 0.1), Vector2(0.0, 0.095)], 16), _up(at, y), colors)
	to.add(Painted.cap(0.03, 7, 2, 90.0), _up(at, y + 0.09), CREAM)


## The three closed walls: boards and round windows outside, shelves full of jars inside.
func _walls_back() -> void:
	for k: int in [3, 4, 5]:
		b.part(SIDE[k])
		var at := _face(k)
		b.caster.add(Painted._box(Vector3(LONG, TOP - FLOOR_Y, 0.06)), Building.shift(at, 0.0, (TOP + FLOOR_Y) * 0.5), CREAM)
		_slats(b.out, at, FLOOR_Y, 0.95, [ROSE, CREAM], 11)
		_slats(b.out, at, 0.95, TOP, [Building.PLASTER, Painted.tone(Building.PLASTER, 0.03)], 9)
		b.out.add(Painted.bar([Vector3(-LONG * 0.5, 0.97, -0.06), Vector3(LONG * 0.5, 0.97, -0.06)], 0.1, 0.05, Vector3.FORWARD, 0.018, 0), at, RED)
		b.out.add(Painted.bar([Vector3(-LONG * 0.5, FLOOR_Y + 0.07, -0.05), Vector3(LONG * 0.5, FLOOR_Y + 0.07, -0.05)], 0.12, 0.05, Vector3.FORWARD, 0.015, 0), at, BROWN, 0.8)
		b.solid(at, Vector3(LONG, 3.0, 0.16), Vector3(0.0, 1.4, 0.0))
		_lining(k, TOP, [MINT, Painted.tone(MINT, 0.025)], 9)
		if k == 4:
			# The door to the back yard, with a hatch for cats.
			b.casing(Building.shift(at, 0.0, 0.0, 0.05), {"x": 0.0, "y": FLOOR_Y, "wide": 0.86, "high": 1.6, "arch": 1.0}, 0.12, 0.07, CREAM, false)
			b.door_leaf(Building.shift(at, -0.43, FLOOR_Y, 0.075), 0.86, 1.6, RED, 1.0, 0.86, "heart")
			b.steps(at, FLOOR_Y, 1.1)
			b.lamp(Building.shift(at, 0.82, 1.85, 0.04), 0.26, 0.8)
		else:
			# A round window like a peppermint.
			var it := {"x": 0.0, "y": 1.36, "wide": 0.84, "high": 0.84, "arch": 1.0, "low": 1.0}
			b.casing(Building.shift(at, 0.0, 0.0, 0.05), it, 0.13, 0.07, RED, false)
			for i in 8:
				var a0 := i * TAU / 8.0
				var pie := [Vector2.ZERO]
				for j in 4:
					var a := a0 + j * TAU / 24.0
					pie.append(Vector2(sin(a), cos(a)) * 0.4)
				b.out.add(Painted.relief(pie, 0.004, 0.012), Building.shift(at, 0.0, 1.78, 0.056), [[Color("ffd9cf")], [Color("fff3c4")]][i % 2])
			b.greens(Building.shift(at, 0.0, -0.1, 0.2), 1.7, 0.3, [1, 2, 3], 0.3)
		_shelves(k)


## Shelves from the floor to the roof on the wall `k`, full of sweets.
func _shelves(k: int) -> void:
	var to := b.fine
	var at := _back_of(k)
	var w := 2.06
	var deep := 0.28
	var levels := [FLOOR_Y + 0.02, 0.78, 1.22, 1.66]
	var wood := CREAM
	for s: float in [-1.0, 1.0]:
		to.add(Painted.block(Vector3(0.06, 1.95, deep + 0.03), 0.015), Building.shift(at, s * w * 0.5, FLOOR_Y + 0.97, deep * 0.5), wood)
		to.add(Painted.ball(0.06, 8, 5), Building.shift(at, s * w * 0.5, FLOOR_Y + 2.0, deep * 0.5), RED)
	for y: float in levels + [2.1]:
		to.add(Painted.block(Vector3(w, 0.045, deep), 0.012), Building.shift(at, 0.0, y - 0.022, deep * 0.5), wood)
		to.add(Painted.bar([Vector3(-w * 0.5, y - 0.03, -deep - 0.008), Vector3(w * 0.5, y - 0.03, -deep - 0.008)], 0.055, 0.016, Vector3.FORWARD, 0.006, 0), at, RED)
	b.solid(at, Vector3(w + 0.06, 2.1, deep), Vector3(0.0, FLOOR_Y + 1.05, -deep * 0.5), "thing")
	var put := func(level: int, x: float, turn := 0.0) -> Transform3D:
		return Building.shift(at, x * w * 0.5, 2.1 if level == 4 else float(levels[level]), deep * 0.5, Vector3(0.0, turn, 0.0))
	var lids := [RED, LEMON, MINT, CREAM]
	# The jars in the middle, where one looks; other things round them.
	for level: int in [1, 2]:
		for i in 5:
			var h := 0.31 - 0.05 * ((i + level) % 2)
			Sweets.jar(to, put.call(level, -0.8 + i * 0.4), 0.115, h, Sweets.CANDY[(i * 2 + level * 3 + k) % 7], dice, lids[(i + k + level) % 4], (i + k + level) % 4 == 0)
	match k:
		3:
			Sweets.lollipop_stand(to, put.call(3, -0.62), 0.42, dice)
			Sweets.tin(to, put.call(3, -0.16), 0.11, 0.24, RED, "heart")
			Sweets.tin(to, put.call(3, 0.18), 0.09, 0.18, Pal.DENIM, "star")
			Sweets.box(to, put.call(3, 0.64, 8.0), Vector3(0.36, 0.2, 0.22), ROSE, RED)
			for i in 4:
				Sweets.bottle(to, put.call(0, -0.74 + i * 0.3), 0.36, [[Color("f0a04e"), Color("c2743a")], [Color("e8606a"), Color("b43f52")], [Color("9bd0a0"), Color("649f7c")], [Color("f0a04e"), Color("c2743a")]][i])
			Sweets.sack(to, put.call(0, 0.62), 0.16, 0.36, Sweets.LINEN, [], 0.03, dice, "heart")
			Sweets.box(to, put.call(4, -0.4, 5.0), Vector3(0.42, 0.24, 0.24), LEMON, RED)
			Sweets.plant(to, put.call(4, 0.5), 0.34, "leafy", RED, dice)
		4:
			Sweets.cake_stand(to, put.call(3, -0.6), 0.18, 0.2, "cupcake", [Sweets.STRAWBERRY, Sweets.LEMON, Sweets.MINT])
			Sweets.teapot(to, put.call(3, 0.62), 0.11, RED, 20.0)
			for i in 3:
				Sweets.sack(to, put.call(0, -0.62 + i * 0.62), 0.17, 0.38, [Sweets.LINEN, Sweets.JUTE, Sweets.LINEN][i], [Sweets.CANDY[[0, 1, 2][i]]], 0.045, dice)
			_board(at)
		_:
			for i in 4:
				Sweets.sundae(to, put.call(3, -0.75 + i * 0.3), 0.3, [Sweets.STRAWBERRY, Sweets.LEMON, Sweets.BLUEBERRY, Sweets.MINT][i], [RED, Pal.DENIM][i % 2])
			Sweets.tin(to, put.call(3, 0.66), 0.13, 0.28, LEMON, "paw")
			Sweets.box(to, put.call(0, -0.55, -6.0), Vector3(0.46, 0.3, 0.24), MINT, RED)
			Sweets.box(to, put.call(0, 0.1, 6.0), Vector3(0.34, 0.22, 0.24), LEMON, CREAM)
			Sweets.basket(to, put.call(0, 0.68), 0.17, 0.2, Sweets.STRAW, Sweets.CANDY, 0.05, dice)
			Sweets.tin(to, put.call(4, -0.55), 0.13, 0.26, RED, "moon")
			Sweets.box(to, put.call(4, 0.3, -5.0), Vector3(0.46, 0.2, 0.24), ROSE, CREAM)


## The board over the shelves behind the counter, with a picture of everything that is sold.
func _board(at: Transform3D) -> void:
	var here := Building.shift(at, 0.0, 2.36, 0.16)
	b.inner.add(Painted.plate([Vector2(-1.0, -0.2), Vector2(-1.0, 0.2), Vector2(-0.5, 0.27), Vector2(0.0, 0.3), Vector2(0.5, 0.27), Vector2(1.0, 0.2), Vector2(1.0, -0.2)], 0.05, 0.015), here, [Color("4c6a5c"), Color("35503f")])
	var ring := [Vector3(-1.0, -0.2, -0.03), Vector3(-1.0, 0.2, -0.03), Vector3(-0.5, 0.27, -0.03), Vector3(0.0, 0.3, -0.03), Vector3(0.5, 0.27, -0.03), Vector3(1.0, 0.2, -0.03), Vector3(1.0, -0.2, -0.03), Vector3(-1.0, -0.2, -0.03)]
	b.inner.add(Painted.bar(ring, 0.05, 0.03, Vector3.FORWARD, 0.01, 0), here, RED)
	Sweets.ice_cream(b.inner, Building.shift(here, 0.72, -0.17, 0.05), 0.05, [Sweets.STRAWBERRY, Sweets.VANILLA], false, 2.2)
	Building.emblem(b.inner, Building.shift(here, 0.25, 0.0, 0.03), "lollipop", 0.32)
	Building.emblem(b.inner, Building.shift(here, -0.24, 0.0, 0.03), "cup", 0.26)
	Sweets.wrapped(b.inner, Building.shift(here, -0.7, 0.0, 0.05, Vector3(0.0, 0.0, 18.0)), 0.075, LEMON, RED)


# ------------------------------------------------------------ inside

## The round counter, its striped front toward whoever comes in.
func _bar() -> void:
	b.part("middle")
	var to := b.fine
	var half := 78.0
	var top := FLOOR_Y + 0.72
	var many := 21
	var at := func(turn: float, r: float, y := 0.0) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, -deg_to_rad(turn)), BAR + _dir(turn) * r + Vector3(0.0, y, 0.0))
	var w := deg_to_rad(half * 2.0) * BAR_R / many
	for i in many:
		var turn := lerpf(-half, half, (i + 0.5) / many)
		to.add(Building.slat_shape(), Building.sized(at.call(turn, BAR_R - 0.05, FLOOR_Y), Vector3(w + 0.004, top - FLOOR_Y, 0.055)), [RED, CREAM][i % 2])
	var edge := []
	var foot := []
	var rail := []
	var mid := []
	var behind := [[], []]
	for i in 19:
		var turn := lerpf(-half - 1.5, half + 1.5, i / 18.0)
		for j in 2:
			behind[j].append(BAR + _dir(turn) * (BAR_R - 0.055) + Vector3(0.0, [FLOOR_Y, top][j], 0.0))
		edge.append(BAR + _dir(turn) * (BAR_R - 0.27) + Vector3(0.0, top + 0.03, 0.0))
		rail.append(BAR + _dir(turn) * (BAR_R + 0.05) + Vector3(0.0, top + 0.03, 0.0))
		foot.append(BAR + _dir(turn * 0.985) * (BAR_R + 0.0) + Vector3(0.0, FLOOR_Y + 0.045, 0.0))
		mid.append(BAR + _dir(turn) * (BAR_R - 0.27) + Vector3(0.0, FLOOR_Y + 0.33, 0.0))
	to.add(Painted.bar(edge, 0.62, 0.06, Vector3.UP, 0.02), Transform3D.IDENTITY, TOP_BOARD)
	to.add(Painted.tube(rail, 0.03, 6, 1), Transform3D.IDENTITY, Building.GILT)
	to.add(Painted.tube(foot, 0.05, 6, 1), Transform3D.IDENTITY, BROWN)
	# Its back: a shelf with boxes and tins, for whoever goes round to see.
	to.add(Painted.sheet(behind), Transform3D.IDENTITY, Painted.tone(ROSE, -0.05))
	to.add(Painted.bar(mid, 0.46, 0.04, Vector3.UP, 0.015), Transform3D.IDENTITY, CREAM)
	for it: Array in [[-58.0, ROSE, 0.24], [-36.0, MINT, 0.18], [30.0, LEMON, 0.22], [55.0, RED, 0.17]]:
		Sweets.box(to, (at.call(it[0], BAR_R - 0.27, FLOOR_Y + 0.35) as Transform3D), Vector3(0.3, it[2], 0.24), it[1], CREAM)
	Sweets.tin(to, at.call(-14.0, BAR_R - 0.27, FLOOR_Y + 0.35), 0.1, 0.22, Pal.DENIM, "star")
	Sweets.tin(to, at.call(8.0, BAR_R - 0.27, FLOOR_Y + 0.35), 0.12, 0.17, LEMON, "heart")
	for s: float in [-1.0, 1.0]:
		to.add(Painted.block(Vector3(0.5, top - FLOOR_Y, 0.05), 0.015), (at.call(s * half, BAR_R - 0.28, (top + FLOOR_Y) * 0.5) as Transform3D) * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO), ROSE)
	for i in 7:
		var turn := lerpf(-half, half, (i + 0.5) / 7.0)
		b.solid(at.call(turn, BAR_R - 0.27), Vector3(deg_to_rad(half * 2.0) * BAR_R / 7.0 + 0.05, top + 0.06, 0.62), Vector3(0.0, (top + 0.06) * 0.5, 0.0), "thing")
	var on := func(turn: float, r := 1.1, more := 0.0) -> Transform3D:
		return (at.call(turn, r, top + 0.06) as Transform3D) * Transform3D(Basis(Vector3.UP, deg_to_rad(more)), Vector3.ZERO)
	Sweets.till(to, on.call(58.0, 1.08), 0.34, RED)
	Sweets.lollipop_stand(to, on.call(34.0, 1.14), 0.4, dice)
	Sweets.bell(to, on.call(9.0, 1.25), 0.055)
	Sweets.cake_stand(to, on.call(-31.0, 1.1), 0.2, 0.2, "donut", [Sweets.CHOC, Sweets.STRAWBERRY, Sweets.LEMON])
	Sweets.jar(to, on.call(-52.0, 1.12), 0.12, 0.31, Sweets.CANDY[1], dice, RED, true)
	Sweets.jar(to, on.call(-67.0, 1.1), 0.1, 0.25, Sweets.CANDY[4], dice, MINT)
	# The keeper's stool.
	to.put(Painted.lathe([Vector2(0.0, 0.0), Vector2(0.21, 0.0), Vector2(0.18, 0.06), Vector2(0.09, 0.14), Vector2(0.08, 0.36), Vector2(0.2, 0.46), Vector2(0.27, 0.5), Vector2(0.27, 0.54), Vector2(0.0, 0.58)], 12), Vector3(0.0, FLOOR_Y, 1.38), RED)
	# Sweets that turn slowly under the roof.
	b.part("roof")
	var ring := []
	for i in 17:
		ring.append(_dir(i * 22.5) * 0.78)
	var hung := Painted.new()
	hung.put(Painted.tube(ring, 0.025, 5, 1), Vector3.ZERO, Building.GILT)
	for k in 4:
		hung.put(Painted.tube([_dir(k * 90.0) * 0.78, Vector3(0.0, 0.55, 0.0)], 0.007, 3, 1), Vector3.ZERO, Building.IRON)
	for k in 8:
		var p := _dir(k * 45.0) * 0.78
		var down := 0.24 + 0.12 * (k % 2)
		hung.put(Painted.tube([p, p - Vector3(0.0, down, 0.0)], 0.005, 3, 1), Vector3.ZERO, CREAM)
		var here := Transform3D(Basis(Vector3.UP, -deg_to_rad(k * 45.0)), p - Vector3(0.0, down + 0.1, 0.0))
		if k % 2 == 0:
			Sweets.swirl(hung, here, 0.13, 0.07, [RED, Sweets.CANDY[2], Pal.DENIM, Sweets.CANDY[4]][k / 2], CREAM, 8)
		else:
			Sweets.wrapped(hung, Building.shift(here, 0.0, 0.0, 0.0, Vector3(0.0, 0.0, 20.0)), 0.085, [LEMON, RED, Sweets.CANDY[2], ROSE][k / 2], [RED, CREAM, CREAM, RED][k / 2])
	b.extra(Building.turning(hung, Vector3(0.0, 3.25, 0.0), Vector3.UP, 1.6, 0.16, false))
	b.out.add(Painted.tube([Vector3(0.0, 3.8, 0.0), Vector3(0.0, NECK_Y, 0.0)], 0.012, 4, 1), Transform3D.IDENTITY, Building.IRON)


## Eight tubs of ice cream along the wall on the right hand of whoever comes in.
func _ice_bar() -> void:
	b.part("left")
	var to := b.fine
	var at := _back_of(6)
	var top := FLOOR_Y + 0.56
	to.add(Painted.block(Vector3(1.9, top - FLOOR_Y, 0.56), 0.04), Building.shift(at, 0.0, (top + FLOOR_Y) * 0.5, 0.3), CREAM)
	_slats(to, Building.shift(at, 0.0, 0.0, 0.57), FLOOR_Y + 0.06, top - 0.06, [MINT, CREAM], 9, 1.86)
	to.add(Painted.block(Vector3(2.0, 0.05, 0.66), 0.02), Building.shift(at, 0.0, top, 0.32), TOP_BOARD)
	b.solid(at, Vector3(2.0, top + 0.1, 0.66), Vector3(0.0, (top + 0.1) * 0.5, -0.32), "thing")
	for i in 8:
		var row := i / 4
		Sweets.tub(to, Building.shift(at, (i % 4 - 1.9) * 0.36, top + 0.02, 0.17 + row * 0.29), 0.145, [Sweets.STRAWBERRY, Sweets.CHOC, Sweets.LEMON, Sweets.MINT, Sweets.VANILLA, Sweets.BLUEBERRY, Sweets.RASPBERRY, Sweets.STRAWBERRY][i], i * 1.7)
	# Cones in a stand, and the scoop in a glass.
	to.add(Painted.block(Vector3(0.36, 0.025, 0.2), 0.01), Building.shift(at, 0.76, top + 0.2, 0.2), RED)
	for s: float in [-1.0, 1.0]:
		to.add(Painted.block(Vector3(0.025, 0.2, 0.18), 0.008), Building.shift(at, 0.76 + s * 0.17, top + 0.11, 0.2), RED)
	for i in 3:
		Sweets.waffle_cone(to, Building.shift(at, 0.66 + i * 0.1, top + 0.09, 0.2 + 0.03 * (i % 2)), 0.05, 0.2, 3)
	to.add(Painted.lathe([Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.058, 0.13), Vector2(0.05, 0.13)], 9), Building.shift(at, 0.76, top + 0.025, 0.46), Sweets.GLASS)
	to.add(Painted.tube([Vector3(0.0, 0.03, 0.0), Vector3(0.04, 0.27, 0.0)], 0.013, 5, 1), Building.shift(at, 0.76, top + 0.025, 0.46), Building.IRON)


## A small round table with two stools on the other side, and somebody who has been waiting for a long time.
func _table() -> void:
	b.part("middle")
	var to := b.fine
	var mid := _dir(90.0) * 2.05 + Vector3(0.0, FLOOR_Y, 0.12)
	to.put(Painted.lathe([Vector2(0.0, 0.0), Vector2(0.2, 0.0), Vector2(0.17, 0.05), Vector2(0.045, 0.1), Vector2(0.045, 0.46), Vector2(0.12, 0.5)], 12), mid, RED)
	to.put(Painted.lathe([Vector2(0.0, 0.0), Vector2(0.37, 0.0), Vector2(0.4, 0.025), Vector2(0.38, 0.05), Vector2(0.0, 0.05)], 20), mid + Vector3(0.0, 0.49, 0.0), TOP_BOARD)
	to.put(Painted.lathe([Vector2(0.395, 0.0), Vector2(0.41, 0.02), Vector2(0.395, 0.04)], 20), mid + Vector3(0.0, 0.495, 0.0), RED)
	b.solid_post(Transform3D(Basis.IDENTITY, mid), 0.34, 0.54, "thing")
	Sweets.sundae(to, Transform3D(Basis(Vector3.UP, 0.8), mid + Vector3(-0.06, 0.54, -0.08)), 0.36, Sweets.VANILLA)
	Sweets.cupcake(to, Transform3D(Basis.IDENTITY, mid + Vector3(0.1, 0.54, 0.16)), 0.075, Sweets.STRAWBERRY, MINT)
	for k in 2:
		var foot := mid + Vector3([-0.12, 0.05][k], 0.0, [-0.66, 0.68][k])
		var look := (mid - foot) * Vector3(1.0, 0.0, 1.0)
		var at := Transform3D(Basis.looking_at(look.normalized()), foot)
		to.add(Painted.lathe([Vector2(0.0, 0.0), Vector2(0.18, 0.0), Vector2(0.16, 0.04), Vector2(0.05, 0.08), Vector2(0.05, 0.24)], 10), at, Building.GILT)
		b.solid_post(at, 0.17, 0.3, "thing")
		if k == 0:
			var seat := a_seat(at, 0.33)
			seat.turns = true
			seat.near = 0.95
			seat.off = Vector3(-0.62, 0.0, 0.0)
			var cushion := Painted.new()
			_cushion(cushion, 0.24, MINT)
			seat.moving.add_child(cushion.shown(false))
		else:
			_cushion(to, 0.24, MINT, at)
			a_cat(foot + Vector3(0.0, 0.33, 0.0), rad_to_deg(at.basis.get_euler().y), {"build": "kitten", "fur": Pal.GINGER, "belly": Pal.WHITE, "stripes": Cast.TABBY, "socks": Pal.WHITE}, "sit")


# ------------------------------------------------------------ outside

func _outside() -> void:
	b.part("middle")
	# Two giant lollipops beside the way in.
	for s: float in [-1.0, 1.0]:
		var x := s * 1.86
		var z := -4.3
		var lean := Transform3D(Basis.from_euler(Vector3(0.03, -s * 0.16, -s * 0.05)), Vector3(x, Building.ground(x, z) - 0.1, z))
		if s > 0.0:
			Sweets.lollipop(b.out, lean, 0.56, 2.25, RED, CREAM)
		else:
			Sweets.lollipop(b.out, lean, 0.52, 1.95, Sweets.STRAWBERRY, LEMON, true)
		b.caster.add(Painted.tube([Vector3.ZERO, Vector3(0.0, 1.7, 0.0)], 0.045, 5, 1), lean, CREAM)
		b.caster.add(Painted.lathe([Vector2(0.0, -0.08), Vector2(0.54, 0.0), Vector2(0.0, 0.08)], 12), lean * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 2.25 if s > 0.0 else 1.95, 0.0)), CREAM)
		b.solid_post(lean, 0.08, 1.7, "thing")
		for i in 5:
			var a := i * TAU / 5.0 + s
			b.out.add(Building.stone_shape(i % 6), Building.sized(Transform3D(Basis(Vector3.UP, a), Vector3(x + sin(a) * 0.17, Building.ground(x, z) + 0.02, z + cos(a) * 0.17)), Vector3(0.2, 0.17, 0.16)), [Building.STONE, Building.STONE_WARM][i % 2])
	_jelly()
	_bicycle()
	_behind()
	var gum := GumMachine.new()
	gum.world = world
	gum.transform = Transform3D(Basis.looking_at(Vector3(-0.8, 0.0, -0.35).normalized()), b.crooked(Vector3(1.72, FLOOR_Y, -1.72)))
	gum.name = "GumMachine"
	add_child(gum)
	_cats()
	# Whoever has bounced up to the giant ice cream may taste it.
	var taste := Touchable.new()
	taste.word = "Maista"
	taste.near = 1.7
	taste.rest = 0.6
	taste.position = b.crooked(Vector3(0.0, NECK_Y - 0.35, 0.0))
	var ball := b.crooked(Vector3(0.0, NECK_Y + 0.9, 0.0)) as Vector3
	taste.done = func() -> void:
		_licks += 1
		Sfx.play("eat", -4.0, 1.0 + 0.06 * (_licks % 5))
		var up := global_basis.y.normalized()
		var top := to_global(ball)
		Puffs.ring(self, top, up, 7, 0.7)
		if _licks % 5 == 0:
			Sfx.play("meow", -9.0, 1.15)
			Puffs.stars(self, top + up * 0.6, up)
	add_child(taste)


## A jelly on a plate of biscuit, to bounce on.
func _jelly() -> void:
	var at := Transform3D(Basis.IDENTITY, Vector3(4.78, Building.ground(4.78, 0.5) - 0.03, 0.5))
	Sweets.biscuit(b.out, at, 0.98, 0.17, Sweets.WAFFLE, CREAM, 14)
	b.caster.add(Painted.drum(0.95, 0.95, 0.15, 12), at, BROWN)
	b.solid_mound(_up(at, -0.04), 1.4, 0.93, 0.21)
	var wobbly := Painted.new()
	Sweets.jelly(wobbly, Transform3D.IDENTITY, 0.68, 0.62, Sweets.RASPBERRY)
	var it := a_springy(_up(at, 0.16), Vector3(1.1, 0.62, 1.1), wobbly)
	it.name = "Jelly"
	it.stiff = 230.0
	it.still = 3.6
	it.give = 1.15
	it.bounce = 0.95
	it.sound = "boing"


## The bicycle with a box of ice cream on it, parked by the wall.
func _bicycle() -> void:
	var at := Transform3D(Basis(Vector3.UP, 0.32), Vector3(-4.75, Building.ground(4.75, 0.6), 0.75))
	var to := b.out
	var frame_red := RED
	for s: float in [-1.0, 1.0]:
		Sweets.wheel(to, Building.shift(at, s * 0.43, 0.27, 0.42), 0.27, CREAM, 7)
	Sweets.wheel(to, Building.shift(at, 0.0, 0.27, -0.62), 0.27, CREAM, 7)
	to.add(Painted.tube([Vector3(-0.46, 0.27, -0.42), Vector3(0.46, 0.27, -0.42)], 0.025, 6, 1), at, Building.IRON)
	# The box: stripes, a lid, a cone painted on its front.
	to.add(Painted.block(Vector3(0.74, 0.46, 0.62), 0.03), Building.shift(at, 0.0, 0.52, 0.42), CREAM)
	_slats(to, Building.shift(at, 0.0, 0.0, 0.73), 0.33, 0.72, [ROSE, CREAM], 7, 0.7)
	to.add(Painted.block(Vector3(0.8, 0.06, 0.68), 0.025), Building.shift(at, 0.0, 0.78, 0.42), RED)
	Sweets.ice_cream(to, Building.shift(at, 0.2, 0.8, 0.36, Vector3(0.0, 0.0, 0.0)), 0.075, [Sweets.STRAWBERRY, Sweets.VANILLA], false, 2.0)
	to.add(Painted.lathe([Vector2(0.0, 0.0), Vector2(0.09, 0.0), Vector2(0.07, 0.02), Vector2(0.03, 0.08)], 9), Building.shift(at, 0.2, 0.805, 0.36), Building.GILT)
	Sweets.wrapped(to, Building.shift(at, 0.0, 0.53, 0.77), 0.1, LEMON, RED)
	# A striped shade over it.
	to.add(Painted.tube([Vector3(-0.2, 0.8, -0.3), Vector3(-0.2, 1.75, -0.3)], 0.02, 6, 1), at, CREAM)
	for i in 10:
		var rows := []
		for j in 4:
			var row := []
			for c in 3:
				var a := TAU * (i + 1.0 - c * 0.5) / 10.0
				var v := 1.0 - j / 3.0
				row.append(Vector3(sin(a) * 0.74 * v, 1.42 + 0.36 * (1.0 - v * v) + 0.02, -cos(a) * 0.74 * v))
			rows.append(row)
		var shade := at * Transform3D(Basis.from_euler(Vector3(0.0, 0.0, 0.1)), Vector3(-0.06, 0.0, -0.3))
		to.add(Painted.sheet(rows), shade, [RED, CREAM][i % 2])
		to.add(Painted.sheet(rows, false, true), shade, Painted.tone([RED, CREAM][i % 2], -0.1))
	b.caster.add(Painted.lathe([Vector2(0.74, 1.42), Vector2(0.4, 1.7), Vector2(0.0, 1.78)], 10), Building.shift(at, -0.06, 0.0, 0.3), RED)
	b.caster.add(Painted._box(Vector3(0.76, 0.5, 0.64)), Building.shift(at, 0.0, 0.52, 0.42), RED)
	# The frame, the saddle, the pedals and the handle.
	to.add(Painted.tube([Vector3(0.0, 0.42, -0.1), Vector3(0.0, 0.36, 0.14), Vector3(0.0, 0.27, 0.62)], 0.028, 6, 2), at, frame_red)
	to.add(Painted.tube([Vector3(0.0, 0.36, 0.14), Vector3(0.0, 0.66, 0.36)], 0.026, 6, 1), at, frame_red)
	to.add(Painted.tube([Vector3(0.0, 0.52, 0.27), Vector3(0.0, 0.27, 0.62)], 0.02, 6, 1), at, frame_red)
	to.add(Painted.block(Vector3(0.2, 0.07, 0.28), 0.03), Building.shift(at, 0.0, 0.69, -0.38), BROWN)
	to.add(Painted.tube([Vector3(-0.3, 0.86, 0.14), Vector3(-0.2, 0.9, 0.02), Vector3(0.0, 0.82, -0.08), Vector3(0.2, 0.9, 0.02), Vector3(0.3, 0.86, 0.14)], 0.018, 6, 2), at, Building.IRON)
	for s: float in [-1.0, 1.0]:
		to.add(Painted.tube([Vector3(s * 0.28, 0.865, 0.11), Vector3(s * 0.32, 0.85, 0.19)], 0.028, 6, 1), at, frame_red)
	to.add(Painted.lathe([Vector2(0.0, 0.0), Vector2(0.045, 0.0), Vector2(0.04, 0.03), Vector2(0.0, 0.045)], 9), Building.shift(at, -0.2, 0.9, 0.0), Building.GILT)
	var ring := Touchable.new()
	ring.word = "Soita"
	ring.near = 1.25
	ring.position = b.crooked(at * Vector3(0.0, 0.1, 0.1))
	ring.done = func() -> void:
		Sfx.play("bell", -6.0, 1.5)
		get_tree().create_timer(0.16).timeout.connect(func() -> void: Sfx.play("bell", -8.0, 1.5))
	add_child(ring)
	b.solid(at, Vector3(0.95, 0.85, 0.8), Vector3(0.0, 0.42, -0.42), "thing")
	b.solid(at, Vector3(0.3, 0.8, 1.0), Vector3(0.0, 0.4, 0.4), "thing")


## Behind: crates with bottles by the back door, sacks of sugar, and a jar that fell over.
func _behind() -> void:
	b.part("back")
	var back := _face(4)
	var low := Building.ground(1.3, 3.6)
	Sweets.crate(b.out, Building.shift(back, 1.35, low, 0.5, Vector3(0.0, 8.0, 0.0)), Vector3(0.62, 0.3, 0.44), RED)
	for i in 6:
		Sweets.bottle(b.out, Building.shift(back, 1.17 + (i % 3) * 0.18, low + 0.06, 0.4 + (i / 3) * 0.18), 0.4, [[Color("f0a04e"), Color("c2743a")], [Color("9bd0a0"), Color("649f7c")]][(i + i / 3) % 2])
	Sweets.sack(b.out, Building.shift(back, -1.02, low, 0.36), 0.22, 0.5, Sweets.LINEN, [], 0.03, dice, "heart")
	Sweets.sack(b.out, Building.shift(back, -1.44, low - 0.02, 0.42, Vector3(0.0, 20.0, 0.0)), 0.2, 0.42, Sweets.JUTE, [], 0.03, dice, "paw")
	b.solid(back, Vector3(0.7, 0.6, 0.5), Vector3(1.35, 0.2, -0.45), "thing")
	b.solid(back, Vector3(0.95, 0.6, 0.45), Vector3(-1.22, 0.2, -0.38), "thing")


## Somebody sits on the sign and cannot take their eyes off the big ice cream, and somebody has dropped a small one.
func _cats() -> void:
	a_cat(Vector3(0.98, 3.87, -EAVE + 0.04), 112.0, {"build": "cat", "fur": Cast.SOOT, "belly": Pal.WHITE, "socks": Pal.WHITE, "tail_tip": Pal.WHITE, "bib": 0.9, "blaze": 0.7, "eyes_shine": true}, "sit", "roof")
	var at := Vector3(-2.75, Building.ground(2.75, 4.25), -4.25)
	var fallen := Transform3D(Basis.from_euler(Vector3(1.35, 0.7, 0.0)), at + Vector3(0.0, 0.04, 0.0))
	Sweets.waffle_cone(b.out, fallen * Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0.0, 0.25, 0.0)), 0.085, 0.22, 4)
	Sweets.scoop(b.out, Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 0.62, 1.0)), at + Vector3(0.02, 0.05, -0.12)), 0.12, Sweets.STRAWBERRY, 0.0, 12)
	b.out.put(Painted.relief(Painted.round_edge(0.21, 18, 5, 0.03), 0.012, 0.006), at + Vector3(0.02, 0.0, -0.13), Sweets.STRAWBERRY, Vector3(90.0, 0.0, 0.0))
	a_cat(at + Vector3(0.34, 0.0, -0.42), 135.0, {"build": "kitten", "fur": Pal.WHITE, "belly": Pal.WHITE, "patches": [Pal.GINGER, Cast.SOOT]}, "loaf")
	cat_places = {
		"stool": Transform3D(_face(7).basis * Basis(Vector3.UP, PI), _face(7, 0.0, 0.72) * Vector3(0.6, 0.5, 0.0)),
		"counter": Transform3D(Basis(Vector3.UP, PI), Vector3(-0.95, FLOOR_Y, -0.55)),
		"ice": Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-1.75, FLOOR_Y, -0.35)),
		"lollipop": Transform3D(Basis(Vector3.UP, 0.4), Vector3(2.6, Building.ground(2.6, 4.9), -4.9)),
	}


# ------------------------------------------------------------ inside and outside

func covers(at: Vector2) -> bool:
	return at.length() < R + 0.3


## Inside is what the eight walls enclose, not a box.
func _within(at: Vector3) -> bool:
	if at.y < 0.0 or at.y > TOP:
		return false
	for k in 8:
		if at.dot(_dir(k * 45.0)) > FAR - (0.25 if not inside else 0.0):
			return false
	return true


## Over a counter, among the jars, the camera is as good as inside.
func _through_the_room(at: Vector3, eye: Vector3) -> bool:
	var farthest := 0.0
	for k in 8:
		farthest = maxf(farthest, eye.dot(_dir(k * 45.0)))
	return super(at, eye) or eye.y < TOP and farthest < FAR + COUNTER


## The tent goes when it is anywhere between her and the camera.
func _more_cuts(want: Array, at: Vector3, eye: Vector3) -> void:
	var under := at.y < tent_over(Vector2(at.x, at.z).length())
	for i in 9:
		var p := at.lerp(eye, i / 8.0)
		var r := Vector2(p.x, p.z).length()
		if r < EAVE + 0.1 and (p.y < tent_over(r) - 0.1) != under:
			want[Building.PART["roof"]] = 1.0
			return
	# Through the tongues at its edge.
	if under and Vector2(eye.x, eye.z).length() > EAVE:
		var flat := Vector2(at.x, at.z)
		var way := Vector2(eye.x, eye.z) - flat
		var k := flat.dot(way)
		var t := (-k + sqrt(maxf(0.0, k * k - way.length_squared() * (flat.length_squared() - EAVE * EAVE)))) / way.length_squared()
		var y := lerpf(at.y, eye.y, clampf(t, 0.0, 1.0))
		if y > EAVE_Y - 0.5:
			want[Building.PART["roof"]] = 1.0
